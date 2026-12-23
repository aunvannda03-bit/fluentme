import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/ai_service.dart';
import '../../core/services/screen_awake.dart';
import '../../core/services/voice_services.dart';
import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/content/conference_content.dart';
import '../../data/models.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/premium.dart';
import 'diplomacy_hub.dart' show dipLabel, showSessionFeedback;

/// Settings for one multilateral conference simulation.
class ConferenceConfig {
  const ConferenceConfig({required this.type, required this.scenario, required this.me, required this.voice, required this.minutes, required this.level});
  final ConfType type;
  final ConfScenario scenario;
  final ConfRole me;
  final bool voice;
  final int minutes;
  final String level;

  String get brief =>
      '${type.title}: ${scenario.title}. ${scenario.setting} The learner plays ${me.name}. Other participants: ${[for (final r in scenario.roles) if (r.id != me.id) r.name].join('; ')}.';
}

class ConfTurn {
  ConfTurn(this.speaker, this.text, {this.to});
  final String speaker, text;
  final String? to;
}

const _female = ['Kore', 'Aoede', 'Leda', 'Zephyr'];
const _male = ['Charon', 'Puck', 'Fenrir', 'Orus'];
const _colors = [Color(0xFF7B4FE0), Color(0xFF0FA3B1), Color(0xFFE0442B), Color(0xFF1F9D57), Color(0xFFC98A3D), Color(0xFF2F7BFF), Color(0xFFD6336C)];

/// Distinct natural voices for each AI participant (by gender, in order).
Map<String, String> conferenceVoices(ConfScenario sc) {
  var f = 0, m = 0;
  return {
    for (final r in sc.roles) r.id: r.female ? _female[f++ % _female.length] : _male[m++ % _male.length],
  };
}

/// Short label for a seat, e.g. "A", "Chair".
String seatTag(ConfRole r) => r.moderator ? 'Chair' : r.id.toUpperCase();

class ConferenceScreen extends ConsumerStatefulWidget {
  const ConferenceScreen({super.key, required this.config});
  final ConferenceConfig config;
  @override
  ConsumerState<ConferenceScreen> createState() => _ConferenceScreenState();
}

class _ConferenceScreenState extends ConsumerState<ConferenceScreen> {
  late final AppController _ctrl;
  late final TtsService _tts;
  late final NaturalVoice _natural;
  late final SpeechService _speech;
  late final Map<String, String> _voices = conferenceVoices(_cfg.scenario);
  final _awake = ScreenAwake();
  final _scroll = ScrollController();
  final _input = TextEditingController();
  final _turns = <ConfTurn>[];
  final _start = DateTime.now();
  String _to = 'all';
  String _status = '';
  String? _speaking;
  bool _busy = false, _listening = false, _speakingNow = false, _voiceOn = true, _timeUp = false;
  String _live = '';
  Timer? _clock, _silence;
  int _secondsLeft = 0;
  int _learnerTurns = 0;

  ConferenceConfig get _cfg => widget.config;
  ConfScenario get _sc => _cfg.scenario;
  ConfRole _role(String id) => _sc.roles.firstWhere((r) => r.id == id, orElse: () => _sc.moderator);
  Color _color(String id) => _colors[_sc.roles.indexWhere((r) => r.id == id).clamp(0, _colors.length - 1)];

  @override
  void initState() {
    super.initState();
    _ctrl = ref.read(appProvider.notifier);
    _tts = ref.read(ttsProvider);
    _natural = ref.read(naturalVoiceProvider);
    _speech = ref.read(speechProvider);
    _voiceOn = _cfg.voice;
    _secondsLeft = _cfg.minutes * 60;
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _timeUp) return;
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) {
        setState(() => _timeUp = true);
        showMessage(context, 'Time is up. Finish your point, then tap Feedback for your report.');
      }
    });
    _awake.activity();
    if (ref.read(aiServiceProvider).available) WidgetsBinding.instance.addPostFrameCallback((_) => _ask());
  }

  @override
  void dispose() {
    _clock?.cancel();
    _silence?.cancel();
    _awake.release();
    _tts.stop();
    _natural.stop();
    _speech.stop();
    _scroll.dispose();
    _input.dispose();
    if (_learnerTurns >= 2) {
      final ctrl = _ctrl, start = _start, title = _sc.title;
      Future.microtask(() => ctrl.completeActivity(
            planKey: 'en-dip-speaking',
            lang: Lang.en,
            skill: 'speaking',
            label: '$dipLabel · Conference · $title',
            start: start,
          ));
    }
    super.dispose();
  }

  void _toBottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      });

  Future<void> _ask({String message = ''}) async {
    setState(() => _busy = true);
    _awake.activity();
    try {
      final history = _turns.length > 30 ? _turns.sublist(_turns.length - 30) : _turns;
      final r = await ref.read(aiServiceProvider).run(AiTask.conferenceTurn, {
        'scenario': {'title': _sc.title, 'setting': _sc.setting, 'objectives': _sc.objectives},
        'participants': [for (final p in _sc.roles) p.toJson()],
        'user_role': _cfg.me.id,
        'level': _cfg.level,
        'history': [for (final t in history) {'speaker': t.speaker, 'text': t.to == null || t.to == 'all' ? t.text : '(to ${_role(t.to!).name}) ${t.text}'}],
        'message': message,
        'addressed': _to,
      }, validate: (j) => j['turns'] is List && (j['turns'] as List).isNotEmpty);
      final ids = {for (final p in _sc.roles) p.id}..remove(_cfg.me.id);
      final fresh = [
        for (final t in (r['turns'] as List))
          if (t is Map && ids.contains('${t['speaker']}') && '${t['text']}'.trim().isNotEmpty) ConfTurn('${t['speaker']}', '${t['text']}'.trim()),
      ];
      if (!mounted) return;
      setState(() {
        _busy = false;
        if ('${r['status'] ?? ''}'.trim().isNotEmpty) _status = '${r['status']}'.trim();
      });
      for (final t in fresh) {
        if (!mounted) return;
        setState(() {
          _turns.add(t);
          _speaking = t.speaker;
        });
        _toBottom();
        if (_voiceOn) {
          await _say(t);
        } else {
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
      }
      if (!mounted) return;
      setState(() => _speaking = null);
      // In voice mode, listen again when the floor comes back to the learner.
      if (_voiceOn && _cfg.voice && !_timeUp && ('${r['next'] ?? _cfg.me.id}' == _cfg.me.id)) await _listen();
    } on AiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _say(ConfTurn t) async {
    _awake.activity();
    setState(() => _speakingNow = true);
    final d = _ctrl.data;
    final role = _role(t.speaker);
    try {
      if (voiceMode(d) != 'device') {
        if (await _natural.speak(t.text, male: !role.female, voice: _voices[t.speaker], speed: d.profile.speechRate)) return;
        if (mounted && _natural.lastError != null) unawaited(alertVoiceProblem(context, ref));
      }
      if (!mounted) return;
      await _tts.speakAs(t.text, locale: d.profile.accent, male: !role.female, rate: d.profile.speechRate);
    } finally {
      if (mounted) setState(() => _speakingNow = false);
    }
  }

  Future<void> _stopVoice() async {
    await _natural.stop();
    await _tts.stop();
    if (mounted) setState(() => _speakingNow = false);
  }

  Future<void> _send([String? spoken]) async {
    final text = (spoken ?? _input.text).trim();
    if (text.isEmpty || _busy) return;
    _input.clear();
    FocusScope.of(context).unfocus();
    await _stopVoice();
    setState(() {
      _turns.add(ConfTurn(_cfg.me.id, text.length > 1200 ? text.substring(0, 1200) : text, to: _to));
      _learnerTurns++;
    });
    _toBottom();
    await _ask(message: text);
    if (mounted) setState(() => _to = 'all');
  }

  Future<void> _listen() async {
    if (_listening || _busy) return;
    await _stopVoice();
    _awake.activity();
    final ok = await _speech.start(Lang.en, (t) {
      _awake.activity();
      if (!mounted) return;
      setState(() => _live = t);
      _silence?.cancel();
      // Speeches have pauses: wait a little longer than in casual chat.
      if (_cfg.voice && t.trim().isNotEmpty) _silence = Timer(const Duration(milliseconds: 2600), _finishListening);
    }, accent: _ctrl.data.profile.accent);
    if (!mounted) return;
    if (!ok) {
      showMessage(context, 'Speech recognition is not available on this phone. Type your statement instead.');
      return;
    }
    setState(() {
      _listening = true;
      _live = '';
    });
  }

  Future<void> _finishListening({bool send = true}) async {
    _silence?.cancel();
    if (!_listening) return;
    final text = (await _speech.stop()).trim();
    if (!mounted) return;
    setState(() {
      _listening = false;
      _live = '';
    });
    if (!send) return;
    if (text.isEmpty) {
      showMessage(context, "I didn't catch that. Tap the microphone and try again.");
      return;
    }
    if (_cfg.voice) {
      await _send(text);
    } else {
      _input.text = [_input.text.trim(), text].where((x) => x.isNotEmpty).join(' ');
    }
  }

  void _feedback() => showSessionFeedback(
        context,
        ref,
        topicId: 'dip_negotiation',
        scenario: _cfg.brief,
        learnerTurns: [for (final t in _turns) if (t.speaker == _cfg.me.id) t.text],
        spoken: _cfg.voice,
      );

  String get _clockText {
    final s = _secondsLeft.clamp(0, 99999);
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final ai = ref.watch(aiServiceProvider);
    return Scaffold(
      backgroundColor: isDark(context) ? const Color(0xFF0B1430) : Premium.sheet,
      body: Column(children: [
        _header(context),
        if (!ai.available) Padding(padding: const EdgeInsets.all(12), child: AiUnavailableCard(ai.unavailableReason ?? '')),
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            children: [
              _briefCard(context),
              for (final t in _turns) _bubble(context, t),
              if (_busy) const LoadingRow('Delegations are considering your statement…'),
              if (_listening && _live.isNotEmpty)
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(_live, textAlign: TextAlign.right, style: TextStyle(color: mutedText(context), fontStyle: FontStyle.italic)),
                  ),
                ),
            ],
          ),
        ),
        _composer(context),
      ]),
    );
  }

  Widget _header(BuildContext context) => Container(
        decoration: const BoxDecoration(gradient: Premium.gradient),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 8, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                IconButton(onPressed: () => context.pop(), icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20)),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_cfg.type.title, style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)),
                    Text(_sc.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                  ]),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: (_timeUp ? AppColors.error : Colors.white).withValues(alpha: 0.18), borderRadius: BorderRadius.circular(14)),
                  child: Row(children: [
                    const Icon(Icons.timer_rounded, color: Colors.white, size: 16),
                    const SizedBox(width: 4),
                    Text(_timeUp ? 'Time up' : _clockText, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                  ]),
                ),
                IconButton(
                  tooltip: _voiceOn ? 'Mute voices' : 'Read aloud',
                  onPressed: () {
                    setState(() => _voiceOn = !_voiceOn);
                    if (!_voiceOn) _stopVoice();
                  },
                  icon: Icon(_voiceOn ? Icons.volume_up_rounded : Icons.volume_off_rounded, color: Colors.white),
                ),
                TextButton(onPressed: _turns.isEmpty ? null : _feedback, child: const Text('Feedback', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800))),
              ]),
              const SizedBox(height: 6),
              SizedBox(
                height: 64,
                child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
                  for (final r in _sc.roles) _seat(r),
                ]),
              ),
              if (_status.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: Text('Where things stand: $_status', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 12.5, fontStyle: FontStyle.italic)),
                ),
            ]),
          ),
        ),
      );

  Widget _seat(ConfRole r) {
    final me = r.id == _cfg.me.id;
    final talking = _speaking == r.id;
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Column(children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: talking ? AppColors.amber : (me ? Colors.white : Colors.transparent), width: 2.5),
            boxShadow: talking ? [BoxShadow(color: AppColors.amber.withValues(alpha: 0.6), blurRadius: 12)] : null,
          ),
          child: CircleAvatar(
            radius: 18,
            backgroundColor: me ? Colors.white : _color(r.id),
            child: Text(me ? 'You' : seatTag(r), style: TextStyle(color: me ? AppColors.navy : Colors.white, fontWeight: FontWeight.w900, fontSize: me ? 11 : 13)),
          ),
        ),
        const SizedBox(height: 2),
        SizedBox(
          width: 64,
          child: Text(_shortName(r), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 10.5)),
        ),
      ]),
    );
  }

  static String _shortName(ConfRole r) {
    final m = RegExp(r'of ([A-Z][a-z]+)').firstMatch(r.name);
    if (m != null) return m.group(1)!;
    return r.name.split(' (').first;
  }

  Widget _briefCard(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_sc.setting, style: const TextStyle(height: 1.4)),
            const SizedBox(height: 8),
            Text.rich(TextSpan(children: [
              const TextSpan(text: 'You are: ', style: TextStyle(fontWeight: FontWeight.w800)),
              TextSpan(text: _cfg.me.name),
            ])),
            const SizedBox(height: 4),
            Text('Your brief: ${_cfg.me.position} Objectives: ${_cfg.me.objectives} Red line: ${_cfg.me.redLines}',
                style: TextStyle(color: mutedText(context), fontSize: 13, height: 1.4)),
            const SizedBox(height: 6),
            Text('Meeting objectives: ${_sc.objectives.join(' · ')}', style: TextStyle(color: mutedText(context), fontSize: 13, height: 1.4)),
            const SizedBox(height: 6),
            Text('A fictional training scenario. AI participants are simulations, not real governments.', style: TextStyle(color: mutedText(context), fontSize: 11.5, fontStyle: FontStyle.italic)),
          ]),
        ),
      );

  Widget _bubble(BuildContext context, ConfTurn t) {
    final mine = t.speaker == _cfg.me.id;
    final r = _role(t.speaker);
    final color = mine ? AppColors.blue : _color(t.speaker);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!mine) ...[
            CircleAvatar(radius: 15, backgroundColor: color, child: Text(seatTag(r), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11))),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
              decoration: BoxDecoration(
                color: mine ? AppColors.blue : (isDark(context) ? const Color(0xFF142039) : Colors.white),
                borderRadius: BorderRadius.circular(16),
                border: mine ? null : Border(left: BorderSide(color: color, width: 3)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  mine ? 'You${t.to != null && t.to != 'all' ? ' → ${_shortName(_role(t.to!))}' : ''}' : r.name,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: mine ? Colors.white70 : color),
                ),
                const SizedBox(height: 3),
                Text(t.text, style: TextStyle(fontSize: 15.5, height: 1.4, color: mine ? Colors.white : null)),
                if (!mine && !_cfg.voice)
                  Align(
                    alignment: Alignment.centerRight,
                    child: InkWell(
                      onTap: () => _say(t),
                      child: Padding(padding: const EdgeInsets.only(top: 4), child: Icon(Icons.volume_up_rounded, size: 18, color: color)),
                    ),
                  ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _composer(BuildContext context) {
    final others = [for (final r in _sc.roles) if (r.id != _cfg.me.id) r];
    return Container(
      decoration: BoxDecoration(
        color: isDark(context) ? const Color(0xFF101C3D) : Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 12, offset: const Offset(0, -2))],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(
              height: 36,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(label: const Text('To: everyone'), selected: _to == 'all', onSelected: (_) => setState(() => _to = 'all')),
                ),
                for (final r in others)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      avatar: CircleAvatar(backgroundColor: _color(r.id), child: Text(seatTag(r)[0], style: const TextStyle(color: Colors.white, fontSize: 10))),
                      label: Text(_shortName(r)),
                      selected: _to == r.id,
                      onSelected: (_) => setState(() => _to = r.id),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 8),
            if (_cfg.voice)
              Row(children: [
                Expanded(
                  child: Text(
                    _listening
                        ? 'Listening… pause to send, or tap the button.'
                        : _busy
                            ? 'Waiting for the delegations…'
                            : _speakingNow
                                ? 'A delegate is speaking. Tap the microphone to interrupt.'
                                : 'Tap the microphone and make your statement.',
                    style: TextStyle(color: mutedText(context)),
                  ),
                ),
                IconButton(tooltip: 'Type instead', onPressed: _busy ? null : _typeDialog, icon: const Icon(Icons.keyboard_rounded)),
                _micButton(),
              ])
            else
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 1200,
                    textInputAction: TextInputAction.newline,
                    decoration: const InputDecoration(hintText: 'Your statement…', counterText: '', isDense: true),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  tooltip: _listening ? 'Stop dictation' : 'Dictate',
                  onPressed: _busy ? null : () => _listening ? _finishListening() : _listen(),
                  icon: Icon(_listening ? Icons.stop_circle_rounded : Icons.mic_rounded, color: _listening ? AppColors.error : AppColors.blue),
                ),
                IconButton.filled(onPressed: _busy ? null : _send, icon: const Icon(Icons.send_rounded)),
              ]),
          ]),
        ),
      ),
    );
  }

  Widget _micButton() => GestureDetector(
        onTap: _busy ? null : () => _listening ? _finishListening() : _listen(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: _listening ? const LinearGradient(colors: [Color(0xFFFF5A5F), Color(0xFFE0442B)]) : Premium.button,
            boxShadow: [BoxShadow(color: (_listening ? AppColors.error : AppColors.blue).withValues(alpha: 0.4), blurRadius: _listening ? 18 : 8)],
          ),
          child: Icon(_listening ? Icons.send_rounded : Icons.mic_rounded, color: Colors.white, size: 28),
        ),
      );

  Future<void> _typeDialog() async {
    if (_listening) await _finishListening(send: false);
    if (!mounted) return;
    final c = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Your statement'),
        content: TextField(controller: c, autofocus: true, minLines: 2, maxLines: 6, maxLength: 1200),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(d, c.text), child: const Text('Send')),
        ],
      ),
    );
    c.dispose();
    if (text != null && text.trim().isNotEmpty) await _send(text);
  }
}
