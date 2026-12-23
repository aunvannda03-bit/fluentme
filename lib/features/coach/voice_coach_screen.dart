import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/ai_service.dart';
import '../../core/services/screen_awake.dart';
import '../../core/services/voice_services.dart';
import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/content/fluency_content.dart';
import '../../data/models.dart';
import '../../data/stats.dart';
import '../../shared/widgets/art.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/premium.dart';
import '../diplomacy/diplomacy_hub.dart';
import '../fluency/fluency_session_screen.dart';

/// Hands-free AI Speaking Coach: tap to speak, the teacher answers aloud.
class VoiceCoachScreen extends ConsumerStatefulWidget {
  const VoiceCoachScreen({super.key, required this.config});
  final FluencyConfig config;
  @override
  ConsumerState<VoiceCoachScreen> createState() => _VoiceCoachScreenState();
}

class _VoiceCoachScreenState extends ConsumerState<VoiceCoachScreen> with SingleTickerProviderStateMixin {
  late final AppController _ctrl;
  late final TtsService _tts;
  late final NaturalVoice _natural;
  late final SpeechService _speech;
  late final AnimationController _pulse;
  late ChatSession _session;
  final _start = DateTime.now();
  bool _listening = false;
  bool _busy = false;
  String _live = '';
  String? _tip;
  int _turns = 0;
  final _awake = ScreenAwake();

  FluencyConfig get _cfg => widget.config;

  @override
  void initState() {
    super.initState();
    _ctrl = ref.read(appProvider.notifier);
    _tts = ref.read(ttsProvider);
    _natural = ref.read(naturalVoiceProvider);
    _speech = ref.read(speechProvider);
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();
    _session = ChatSession(
      id: DateTime.now().microsecondsSinceEpoch.toRadixString(36),
      title: '${_cfg.topic.title} · Voice',
      scenario: _cfg.scenario ?? 'Topic: ${_cfg.topic.title}.',
      updated: DateTime.now(),
    );
    if (ref.read(aiServiceProvider).available) WidgetsBinding.instance.addPostFrameCallback((_) => _ask());
  }

  @override
  void dispose() {
    _awake.release();
    _pulse.dispose();
    _tts.stop();
    _natural.stop();
    _speech.stop();
    if (_turns >= 2) {
      final ctrl = _ctrl, start = _start, title = _cfg.topic.title;
      final dip = _cfg.topic.category == 'diplomacy';
      Future.microtask(() => ctrl.completeActivity(
            planKey: dip ? 'en-dip-speaking' : null,
            lang: Lang.en,
            skill: 'speaking',
            label: dip ? '$dipLabel · Speaking · $title (voice)' : 'Voice coach · $title',
            start: start,
          ));
    }
    super.dispose();
  }

  String get _lastLearner => _session.messages.where((m) => m.fromLearner).map((m) => m.text).lastOrNull ?? '';

  String get _lastReply => _session.messages.where((m) => !m.fromLearner).map((m) => m.text).lastOrNull ?? '';

  Future<void> _speak(String text) async {
    _awake.activity();
    final d = _ctrl.data;
    final mode = voiceMode(d);
    if (mode != 'device') {
      if (await _natural.speak(text, male: mode == 'male', speed: d.profile.speechRate)) return;
      if (mounted && _natural.lastError != null) unawaited(alertVoiceProblem(context, ref));
    }
    if (!mounted) return;
    final ok = await _tts.speak(text, Lang.en, rate: d.profile.speechRate, accent: _cfg.accent);
    if (!ok && mounted) showVoiceHelp(context, Lang.en);
  }

  Future<void> _mic() async {
    if (_busy) return;
    _awake.activity();
    if (_listening) {
      final text = (await _speech.stop()).trim();
      setState(() => _listening = false);
      if (text.isEmpty) {
        if (mounted) showMessage(context, "I didn't catch that. Tap the microphone and try again.");
        return;
      }
      final msg = ChatMessage(fromLearner: true, text: text.length > 800 ? text.substring(0, 800) : text);
      setState(() {
        _session.messages.add(msg);
        _turns++;
        _live = '';
      });
      await _ask(learner: msg);
      return;
    }
    await _tts.stop();
    await _natural.stop();
    final ok = await _speech.start(Lang.en, (t) {
      _awake.activity();
      if (mounted) setState(() => _live = t);
    }, accent: _cfg.accent);
    if (!mounted) return;
    if (!ok) {
      showMessage(context, 'Speech recognition is not available on this phone. Try the chat mode instead.');
      return;
    }
    setState(() {
      _listening = true;
      _live = '';
    });
  }

  Future<void> _ask({ChatMessage? learner}) async {
    setState(() => _busy = true);
    final d = _ctrl.data;
    try {
      final r = await ref.read(aiServiceProvider).run(
        AiTask.chatEnglish,
        {
          'scenario': {'title': _session.title, 'description': _session.scenario},
          'fluency': _cfg.toJson(),
          'history': [
            for (final m in _session.messages.reversed.take(14).toList().reversed) {'role': m.fromLearner ? 'learner' : 'teacher', 'text': m.text},
          ],
          'en_level': d.profile.enLevel,
          'ielts_target': d.profile.ieltsTarget,
          'recurring_mistakes': [for (final w in Stats(d).topWeak(Lang.en, 5)) w.key],
        },
        validate: (j) => j['reply'] is String && (j['reply'] as String).isNotEmpty,
      );
      if (learner != null) {
        final cs = [for (final c in (r['corrections'] as List? ?? const [])) ?Correction.fromAi(c, from: _session.title)].take(3).toList();
        learner.corrections.addAll(cs);
        _ctrl.addCorrections(Lang.en, cs);
        _tip = cs.isEmpty ? null : '“${cs.first.original}” → “${cs.first.corrected}”${cs.first.explanation.isEmpty ? '' : '. ${cs.first.explanation}'}';
      }
      final reply = ChatMessage(fromLearner: false, text: r['reply'] as String);
      if (!mounted) return;
      setState(() => _session.messages.add(reply));
      _ctrl.saveSession(Lang.en, _session);
      unawaited(_speak(reply.text));
    } on AiException catch (e) {
      if (learner != null && mounted) {
        setState(() {
          _session.messages.remove(learner);
          _turns--;
        });
      }
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _settings() => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (c) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
              leading: const Icon(Icons.chat_rounded),
              title: const Text('Switch to chat (see corrections)'),
              onTap: () {
                Navigator.pop(c);
                context.pushReplacement('/fluency/session', extra: _cfg);
              },
            ),
            ListTile(
              leading: const Icon(Icons.fact_check_rounded),
              title: const Text('Get session feedback'),
              onTap: () {
                Navigator.pop(c);
                _feedback();
              },
            ),
            ListTile(
              leading: const Icon(Icons.record_voice_over_rounded),
              title: Text('Voice: ${_cfg.accent == 'en-US' ? 'American' : 'British'} English'),
              subtitle: const Text('Uses the voices installed on your phone'),
            ),
          ]),
        ),
      );

  void _feedback() => showSessionFeedback(
        context,
        ref,
        topicId: _cfg.topicId,
        scenario: _cfg.scenario,
        learnerTurns: [for (final m in _session.messages) if (m.fromLearner) m.text],
        spoken: true,
      );

  @override
  Widget build(BuildContext context) {
    final ai = ref.watch(aiServiceProvider);
    final bubble = _listening ? (_live.isEmpty ? 'Listening…' : _live) : (_busy ? 'Thinking…' : (_lastReply.isEmpty ? 'Tap the microphone to start.' : _lastReply));
    return Scaffold(
      body: PremiumBackdrop(
        child: SafeArea(
          child: Column(children: [
            Row(children: [
              IconButton(onPressed: () => context.pop(), icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20)),
              Expanded(
                child: Text(_cfg.topic.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
              ),
              SessionTimer(light: true, minutes: _cfg.minutes, onDone: () => showTimeUp(context, onFinish: () => Navigator.of(context).maybePop())),
              const SizedBox(width: 6),
            ]),
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 12), children: [
                if (!ai.available) AiUnavailableCard(ai.unavailableReason ?? ''),
                // Who is speaking
                Row(children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.9),
                      border: Border.all(color: const Color(0xFF7CC4FF), width: 2),
                    ),
                    child: const ClipOval(child: ExaminerArt()),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(teacherRoleNames[_cfg.topicId] ?? 'AI Speaking Coach',
                          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                      Text(
                        _cfg.mode == FluencyMode.roleplay && _cfg.topic.role.isNotEmpty ? 'Playing: ${_cfg.topic.role}' : _cfg.topic.blurb,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12.5),
                      ),
                    ]),
                  ),
                ]),
                const SizedBox(height: 12),
                // The full reply, easy to read and scrollable
                Container(
                  constraints: BoxConstraints(minHeight: 90, maxHeight: MediaQuery.of(context).size.height * 0.36),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 16, offset: const Offset(0, 6))],
                  ),
                  child: Scrollbar(
                    child: SingleChildScrollView(
                      reverse: _listening,
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                      child: Text(
                        bubble,
                        style: TextStyle(color: _listening ? AppColors.blue : AppColors.navy, fontSize: 17, height: 1.55, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
                ),
                if (!_listening && _lastLearner.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 10, 6, 0),
                    child: Text('You: $_lastLearner', maxLines: 3, overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13.5, height: 1.4)),
                  ),
                const SizedBox(height: 18),
                Center(
                  child: GestureDetector(
                    onTap: ai.available ? _mic : null,
                    child: AnimatedBuilder(
                      animation: _pulse,
                      builder: (context, _) => CustomPaint(
                        painter: _MicGlow(_pulse.value, _listening),
                        child: SizedBox(
                          width: 300,
                          height: 140,
                          child: Center(
                            child: Container(
                              width: 108,
                              height: 108,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const RadialGradient(colors: [Color(0xFF2E7BFF), Color(0xFF0B3FB8)]),
                                border: Border.all(color: const Color(0xFF7CC4FF), width: 3),
                                boxShadow: [BoxShadow(color: const Color(0xFF3D9BFF).withValues(alpha: _listening ? 0.8 : 0.45), blurRadius: _listening ? 36 : 22)],
                              ),
                              child: _busy
                                  ? const Padding(padding: EdgeInsets.all(36), child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                                  : Icon(_listening ? Icons.stop_rounded : Icons.mic_rounded, color: Colors.white, size: 52),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(_listening ? 'Tap to send' : 'Tap to speak', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.93), borderRadius: BorderRadius.circular(18)),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Icon(Icons.lightbulb_rounded, color: AppColors.amber, size: 28),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(_tip == null ? 'Conversation tips:' : 'Correction:', style: const TextStyle(color: AppColors.navy, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text(
                          _tip ?? (_cfg.topic.category == 'diplomacy'
                              ? 'Use formal phrases such as "My delegation believes…" and give reasons for your position.'
                              : 'Answer in full sentences and add a reason or an example.'),
                          style: const TextStyle(color: Color(0xFF34405A), fontSize: 13.5, height: 1.35),
                        ),
                      ]),
                    ),
                  ]),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                _round(Icons.replay_rounded, 'Repeat', _lastReply.isEmpty ? null : () => _speak(_lastReply)),
                _round(Icons.stop_rounded, 'Stop', () async {
                  await _tts.stop();
                  await _natural.stop();
                  if (_listening) {
                    await _speech.stop();
                    if (mounted) setState(() => _listening = false);
                  }
                }),
                _round(Icons.fact_check_rounded, 'Feedback', _feedback),
                _round(Icons.settings_rounded, 'Settings', _settings),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _round(IconData icon, String label, VoidCallback? onTap) => Column(mainAxisSize: MainAxisSize.min, children: [
        Material(
          color: Colors.white.withValues(alpha: 0.12),
          shape: const CircleBorder(side: BorderSide(color: Colors.white24)),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(width: 58, height: 58, child: Icon(icon, color: onTap == null ? Colors.white38 : Colors.white, size: 26)),
          ),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
      ]);
}

/// Glowing rings and sound bars around the microphone.
class _MicGlow extends CustomPainter {
  _MicGlow(this.t, this.active);
  final double t;
  final bool active;
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    for (var i = 0; i < 2; i++) {
      final p = (t + i / 2) % 1;
      canvas.drawCircle(
        c,
        56 + p * (active ? 34 : 18),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFF7CC4FF).withValues(alpha: (1 - p) * (active ? 0.7 : 0.35)),
      );
    }
    final bar = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4
      ..color = const Color(0xFF5DB2FF);
    for (final side in [-1, 1]) {
      for (var k = 0; k < 9; k++) {
        final x = c.dx + side * (74 + k * 8.5);
        final amp = active ? (0.35 + 0.65 * (0.5 + 0.5 * math.sin(t * math.pi * 2 * 2 + k * 0.9))) : 0.25 + 0.15 * math.sin(k * 1.3);
        final h = (28 - k * 2.2).clamp(6, 28) * amp * 1.6;
        canvas.drawLine(Offset(x, c.dy - h), Offset(x, c.dy + h), bar..color = const Color(0xFF5DB2FF).withValues(alpha: 1 - k / 11));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MicGlow old) => old.t != t || old.active != active;
}
