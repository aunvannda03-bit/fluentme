import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/ai_service.dart';
import '../../core/services/screen_awake.dart';
import '../../core/services/voice_services.dart';
import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/models.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/friend_art.dart';
import '../../shared/widgets/premium.dart';

const kFriendPersona = 'friend.persona';
const _kLang = 'friend.lang';
const _kMemory = 'friend.memory';
const _kHistory = 'friend.history';

class FriendPersona {
  const FriendPersona(this.id, this.name, this.male, this.blurb);
  final String id;
  final String name;
  final bool male;
  final String blurb;
}

const friendPersonas = [
  FriendPersona('vannda', 'Vannda', true, 'Calm, thoughtful and encouraging. A good listener who likes big ideas.'),
  FriendPersona('rose', 'Rose', false, 'Warm, cheerful and caring. Always curious about your day.'),
];

FriendPersona? personaOf(AppData d) => friendPersonas.where((p) => p.id == d.drafts[kFriendPersona]).firstOrNull;

class _Msg {
  _Msg(this.user, this.text, this.time);
  final bool user;
  final String text;
  final DateTime time;
  Map<String, dynamic> toJson() => {'u': user, 't': text, 'ts': time.millisecondsSinceEpoch};
  static _Msg? fromJson(Object? j) => j is Map && j['t'] is String
      ? _Msg(j['u'] == true, j['t'] as String, DateTime.fromMillisecondsSinceEpoch((j['ts'] as num?)?.toInt() ?? 0))
      : null;
}

enum _Phase { idle, listening, thinking, speaking }

/// Talk with AI: a personal AI friend (Vannda or Rose) for spoken,
/// hands-free conversation. It keeps the conversation and a short list of
/// things it has learnt about the learner, on this phone only.
class FriendScreen extends ConsumerStatefulWidget {
  const FriendScreen({super.key});
  @override
  ConsumerState<FriendScreen> createState() => _FriendScreenState();
}

class _FriendScreenState extends ConsumerState<FriendScreen> with SingleTickerProviderStateMixin {
  late final AppController _ctrl;
  late final TtsService _tts;
  late final NaturalVoice _natural;
  late final SpeechService _speech;
  late final AnimationController _anim;
  final List<_Msg> _history = [];
  List<String> _memory = [];
  bool _choosing = false;
  bool _live = false;
  _Phase _phase = _Phase.idle;
  String _heard = '';
  Timer? _silence;
  bool _typing = false;
  final _input = TextEditingController();
  final _start = DateTime.now();
  int _turns = 0;
  bool _warnedVoice = false;
  final _awake = ScreenAwake();

  void _reloadFromStore() {
    try {
      final h = jsonDecode(_ctrl.data.drafts[_kHistory] ?? '[]');
      final m = jsonDecode(_ctrl.data.drafts[_kMemory] ?? '[]');
      setState(() {
        _history
          ..clear()
          ..addAll([if (h is List) for (final x in h) ?_Msg.fromJson(x)]);
        _memory = [if (m is List) for (final x in m) if (x is String) x];
      });
    } catch (_) {}
  }

  FriendPersona? get _persona => personaOf(_ctrl.data);
  String get _lang => _ctrl.data.drafts[_kLang] == 'km' ? 'km' : 'en';

  @override
  void initState() {
    super.initState();
    _ctrl = ref.read(appProvider.notifier);
    _tts = ref.read(ttsProvider);
    _natural = ref.read(naturalVoiceProvider);
    _speech = ref.read(speechProvider);
    _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();
    try {
      final h = jsonDecode(_ctrl.data.drafts[_kHistory] ?? '[]');
      if (h is List) _history.addAll([for (final m in h) ?_Msg.fromJson(m)]);
      final m = jsonDecode(_ctrl.data.drafts[_kMemory] ?? '[]');
      if (m is List) _memory = [for (final x in m) if (x is String) x];
    } catch (_) {}
    _choosing = _persona == null;
  }

  @override
  void dispose() {
    _silence?.cancel();
    _awake.release();
    _anim.dispose();
    _tts.stop();
    _natural.stop();
    _speech.stop();
    _input.dispose();
    if (_turns >= 3 && _lang == 'en') {
      final ctrl = _ctrl, start = _start, name = _persona?.name ?? 'AI friend';
      Future.microtask(() => ctrl.completeActivity(lang: Lang.en, skill: 'speaking', label: 'Talk with AI · $name', start: start));
    }
    super.dispose();
  }

  void _save() {
    final keep = _history.length > 400 ? _history.sublist(_history.length - 400) : _history;
    _ctrl.setDraft(_kHistory, jsonEncode([for (final m in keep) m.toJson()]));
    _ctrl.setDraft(_kMemory, _memory.isEmpty ? null : jsonEncode(_memory));
  }

  // ------------------------------------------------------------ conversation

  Future<void> _toggleLive() async {
    if (_live) {
      await _stopAll();
      return;
    }
    setState(() => _live = true);
    _awake.activity();
    if (_history.isEmpty) {
      await _reply(null);
    } else {
      await _listen();
    }
  }

  Future<void> _stopAll() async {
    _silence?.cancel();
    _awake.release();
    setState(() {
      _live = false;
      _phase = _Phase.idle;
      _heard = '';
    });
    await _tts.stop();
    await _natural.stop();
    await _speech.stop();
  }

  Future<void> _listen() async {
    if (!_live || !mounted) return;
    final accent = _ctrl.data.profile.accent;
    setState(() {
      _phase = _Phase.listening;
      _heard = '';
    });
    final ok = await _speech.start(Lang.en, (t) {
      if (!mounted || _phase != _Phase.listening) return;
      _awake.activity();
      setState(() => _heard = t);
      // Send automatically after a short pause, like a real conversation.
      _silence?.cancel();
      if (t.trim().isNotEmpty) _silence = Timer(const Duration(milliseconds: 1300), _endOfTurn);
    }, accent: accent, localeId: _lang == 'km' ? 'km_KH' : null);
    if (!ok && mounted) {
      setState(() {
        _live = false;
        _phase = _Phase.idle;
      });
      showMessage(context, 'Speech recognition is not available on this phone. You can type instead.');
    }
  }

  Future<void> _endOfTurn() async {
    if (_phase != _Phase.listening) return;
    final text = (await _speech.stop()).trim();
    if (!mounted) return;
    if (text.isEmpty) {
      await _listen();
      return;
    }
    await _reply(text);
  }

  Future<void> _sendTyped() async {
    final text = _input.text.trim();
    if (text.isEmpty || _phase == _Phase.thinking) return;
    _awake.activity();
    _input.clear();
    _silence?.cancel();
    if (_phase == _Phase.listening) await _speech.stop();
    await _reply(text);
  }

  Future<void> _reply(String? userText) async {
    final p = _persona;
    if (p == null) return;
    if (userText != null) {
      _history.add(_Msg(true, userText.length > 1000 ? userText.substring(0, 1000) : userText, DateTime.now()));
      _turns++;
    }
    setState(() {
      _phase = _Phase.thinking;
      _heard = '';
    });
    final d = _ctrl.data;
    try {
      final r = await ref.read(aiServiceProvider).run(
        AiTask.friendChat,
        {
          'persona': p.id,
          'user_name': d.profile.name,
          'lang': _lang,
          'en_level': d.profile.enLevel,
          'memory': _memory.length > 40 ? _memory.sublist(_memory.length - 40) : _memory,
          'history': [
            for (final m in _history.reversed.take(16).toList().reversed)
              {'role': m.user ? 'learner' : 'friend', 'text': m.text.length > 400 ? m.text.substring(0, 400) : m.text},
          ],
          'days_known': _history.isEmpty ? 0 : DateTime.now().difference(_history.first.time).inDays,
        },
        validate: (j) => j['reply'] is String && (j['reply'] as String).trim().isNotEmpty,
      );
      final reply = (r['reply'] as String).trim();
      _history.add(_Msg(false, reply, DateTime.now()));
      for (final f in (r['forget'] as List? ?? const [])) {
        _memory.removeWhere((m) => m.toLowerCase() == '$f'.toLowerCase());
      }
      for (final f in (r['remember'] as List? ?? const [])) {
        final s = '$f'.trim();
        if (s.isNotEmpty && s.length <= 160 && !_memory.any((m) => m.toLowerCase() == s.toLowerCase())) _memory.add(s);
      }
      if (_memory.length > 80) _memory = _memory.sublist(_memory.length - 80);
      _save();
      if (!mounted) return;
      _awake.activity();
      setState(() => _phase = _Phase.speaking);
      var ok = _lang != 'km' && voiceMode(d) != 'device' && await _natural.speak(reply, male: p.male, speed: d.profile.speechRate);
      if (!ok && !_warnedVoice && voiceMode(d) != 'device' && _lang != 'km' && _natural.lastError != null && mounted) {
        _warnedVoice = true;
        showMessage(context, 'Natural voice unavailable (${_natural.lastError}). Using your phone\'s voice.');
      }
      if (!ok && mounted) ok = await _tts.speakAs(reply, locale: _lang == 'km' ? 'km-KH' : d.profile.accent, male: p.male, rate: d.profile.speechRate);
      if (!mounted) return;
      if (!ok) {
        showVoiceHelpFor(context, _lang == 'km' ? 'Khmer' : 'English');
        setState(() => _phase = _Phase.idle);
        return;
      }
      if (_live) {
        await _listen();
      } else {
        setState(() => _phase = _Phase.idle);
      }
    } on AiException catch (e) {
      if (userText != null && _history.isNotEmpty && _history.last.user) {
        _history.removeLast();
        _turns--;
      }
      if (!mounted) return;
      setState(() {
        _live = false;
        _phase = _Phase.idle;
      });
      showMessage(context, e.message);
    }
  }

  // ------------------------------------------------------------ settings

  void _choose(FriendPersona p) {
    _ctrl.setDraft(kFriendPersona, p.id);
    setState(() => _choosing = false);
  }

  void _menu() => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (c) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
              leading: const Icon(Icons.swap_horiz_rounded),
              title: const Text('Change friend'),
              subtitle: Text('Now talking with ${_persona?.name}'),
              onTap: () {
                Navigator.pop(c);
                _stopAll();
                setState(() => _choosing = true);
              },
            ),
            ListTile(
              leading: const Icon(Icons.translate_rounded),
              title: const Text('Language'),
              subtitle: Text(_lang == 'km' ? 'ខ្មែរ (Khmer)' : 'English'),
              onTap: () {
                Navigator.pop(c);
                _stopAll();
                _ctrl.setDraft(_kLang, _lang == 'km' ? null : 'km');
                setState(() {});
              },
            ),
            ListTile(
              leading: const Icon(Icons.psychology_rounded),
              title: Text('What ${_persona?.name} remembers'),
              subtitle: Text('${_memory.length} things'),
              onTap: () {
                Navigator.pop(c);
                _showMemory();
              },
            ),
            ListTile(
              leading: const Icon(Icons.history_rounded),
              title: const Text('Conversation history'),
              subtitle: Text('${_history.length} messages'),
              onTap: () {
                Navigator.pop(c);
                _showHistory();
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
              title: const Text('Delete conversation and memories'),
              onTap: () async {
                Navigator.pop(c);
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (d) => AlertDialog(
                    title: const Text('Start fresh?'),
                    content: Text('This permanently deletes your conversation and everything ${_persona?.name} remembers about you. It cannot be undone.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
                      FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Delete')),
                    ],
                  ),
                );
                if (ok == true) {
                  await _stopAll();
                  setState(() {
                    _history.clear();
                    _memory.clear();
                  });
                  _ctrl.setDraft(_kHistory, null);
                  _ctrl.setDraft(_kMemory, null);
                }
              },
            ),
          ]),
        ),
      );

  void _showMemory() => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (c) => StatefulBuilder(
          builder: (c, set) => SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(c).size.height * 0.75),
              child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), children: [
                Text('What ${_persona?.name} remembers', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text('Saved only on this phone. It is sent to the AI service with each message so your friend can remember you. '
                    'The admin cannot see it. Delete anything you do not want remembered.',
                    style: TextStyle(fontSize: 12.5, color: mutedText(c))),
                const SizedBox(height: 10),
                if (_memory.isEmpty) const Text('Nothing yet. Talk for a while and your friend will learn about you.'),
                for (final m in List<String>.of(_memory))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.bookmark_rounded, color: AppColors.amber),
                    title: Text(m),
                    trailing: IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _memory.remove(m);
                        _save();
                        set(() {});
                        setState(() {});
                      },
                    ),
                  ),
              ]),
            ),
          ),
        ),
      );

  void _showHistory() => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (c) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.8,
          builder: (c, scroll) => ListView(controller: scroll, padding: const EdgeInsets.fromLTRB(16, 0, 16, 20), children: [
            if (_history.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('No messages yet.')),
            for (final m in _history)
              Align(
                alignment: m.user ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  constraints: BoxConstraints(maxWidth: MediaQuery.of(c).size.width * 0.78),
                  decoration: BoxDecoration(
                    color: m.user ? AppColors.blue : (isDark(c) ? const Color(0xFF1E2B47) : const Color(0xFFEFF3FA)),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(m.text, style: TextStyle(color: m.user ? Colors.white : null)),
                ),
              ),
          ]),
        ),
      );

  // ------------------------------------------------------------ UI

  @override
  Widget build(BuildContext context) {
    final ai = ref.watch(aiServiceProvider);
    ref.watch(appProvider.select((s) => s.data.drafts[_kLang]));
    // A cloud backup restored after sign-in brings back earlier conversations.
    ref.listen(appProvider.select((s) => s.data.drafts[_kHistory]), (prev, next) {
      if (!_live && _phase == _Phase.idle && next != prev) _reloadFromStore();
    });
    if (_choosing || _persona == null) return _picker();
    final p = _persona!;
    final lastReply = _history.where((m) => !m.user).map((m) => m.text).lastOrNull;
    final status = switch (_phase) {
      _Phase.listening => 'Listening…',
      _Phase.thinking => 'Thinking…',
      _Phase.speaking => 'Speaking…',
      _Phase.idle => _live ? 'Ready' : 'Tap the button to talk',
    };
    return Scaffold(
      body: PremiumBackdrop(
        globe: false,
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
              child: Row(children: [
                IconButton(onPressed: () => context.pop(), icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20)),
                Expanded(
                  child: Column(children: [
                    Text(p.name, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                    Text(status, style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13)),
                  ]),
                ),
                IconButton(onPressed: _menu, icon: const Icon(Icons.more_vert_rounded, color: Colors.white)),
              ]),
            ),
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 8), children: [
                if (!ai.available) AiUnavailableCard(ai.unavailableReason ?? ''),
                const SizedBox(height: 10),
                Center(
                  child: AnimatedBuilder(
                    animation: _anim,
                    builder: (context, child) => CustomPaint(
                      painter: _Halo(_anim.value, _phase),
                      child: Padding(padding: const EdgeInsets.all(34), child: child),
                    ),
                    child: FriendAvatar(male: p.male, size: 170),
                  ),
                ),
                const SizedBox(height: 18),
                if (_phase == _Phase.listening)
                  _caption(_heard.isEmpty ? (_lang == 'km' ? 'និយាយមកចុះ…' : 'Go ahead, I\'m listening…') : _heard, you: true)
                else if (_phase == _Phase.thinking)
                  _caption(_history.isNotEmpty && _history.last.user ? _history.last.text : '…', you: true)
                else if (lastReply != null)
                  _caption(lastReply, you: false)
                else
                  _caption(_lang == 'km' ? 'សួស្តី! ខ្ញុំឈ្មោះ ${p.name}។ ចុចប៊ូតុងខាងក្រោម ដើម្បីចាប់ផ្តើមនិយាយ។' : "Hi, I'm ${p.name}. Tap the button below and just talk to me.", you: false),
                const SizedBox(height: 10),
                Text(
                  _live ? 'Speak naturally. I reply when you pause.' : 'Hands-free: no need to press send.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12.5),
                ),
              ]),
            ),
            if (_typing)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      autofocus: true,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendTyped(),
                      decoration: const InputDecoration(hintText: 'Type a message…', contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12)),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton.filled(onPressed: ai.available ? _sendTyped : null, icon: const Icon(Icons.send_rounded)),
                ]),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                _round(Icons.keyboard_rounded, 'Type', () => setState(() => _typing = !_typing)),
                GestureDetector(
                  onTap: ai.available ? _toggleLive : null,
                  child: Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: _live
                          ? const LinearGradient(colors: [Color(0xFFFF5A5F), Color(0xFFD93A3A)])
                          : const LinearGradient(colors: [Color(0xFF34C46E), Color(0xFF1F9D57)]),
                      boxShadow: [BoxShadow(color: (_live ? const Color(0xFFFF5A5F) : const Color(0xFF34C46E)).withValues(alpha: 0.5), blurRadius: 24)],
                    ),
                    child: Icon(_live ? Icons.call_end_rounded : Icons.call_rounded, color: Colors.white, size: 40),
                  ),
                ),
                _round(Icons.psychology_rounded, 'Memory', _showMemory),
              ]),
            ),
            Text(_live ? 'Tap to end the conversation' : 'Tap to start talking', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
          ]),
        ),
      ),
    );
  }

  Widget _caption(String text, {required bool you}) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: you ? Colors.white.withValues(alpha: 0.12) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: you ? Border.all(color: Colors.white24) : null,
        ),
        child: Text(text,
            textAlign: TextAlign.center,
            style: TextStyle(color: you ? Colors.white : AppColors.navy, fontSize: 16, height: 1.4, fontWeight: FontWeight.w500)),
      );

  Widget _round(IconData icon, String label, VoidCallback onTap) => Column(mainAxisSize: MainAxisSize.min, children: [
        Material(
          color: Colors.white.withValues(alpha: 0.12),
          shape: const CircleBorder(side: BorderSide(color: Colors.white24)),
          child: InkWell(customBorder: const CircleBorder(), onTap: onTap, child: SizedBox(width: 56, height: 56, child: Icon(icon, color: Colors.white))),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 12.5)),
      ]);

  Widget _picker() => PremiumPage(
        title: 'Talk with AI',
        subtitle: 'Choose your AI friend. You can change later.',
        back: true,
        children: [
          for (final p in friendPersonas)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: AppCard(
                onTap: () => _choose(p),
                child: Row(children: [
                  FriendAvatar(male: p.male, size: 86),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Text(p.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                        const SizedBox(width: 8),
                        TagPill(p.male ? 'Male voice' : 'Female voice', color: p.male ? AppColors.blue : const Color(0xFFD9488F), filled: false),
                      ]),
                      const SizedBox(height: 4),
                      Text(p.blurb, style: TextStyle(color: mutedText(context), height: 1.35)),
                      if (_persona?.id == p.id)
                        const Padding(padding: EdgeInsets.only(top: 4), child: Text('Current friend', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w700))),
                    ]),
                  ),
                ]),
              ),
            ),
          const SizedBox(height: 4),
          Text(
            'Your friend is an AI, not a person. It remembers your conversations on this phone so it can get to know you. '
            'For serious worries, please also talk to people you trust.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: mutedText(context), height: 1.4),
          ),
        ],
      );
}

class _Halo extends CustomPainter {
  _Halo(this.t, this.phase);
  final double t;
  final _Phase phase;
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final base = size.width / 2 - 34;
    final color = switch (phase) {
      _Phase.listening => const Color(0xFF34C46E),
      _Phase.speaking => const Color(0xFF7CC4FF),
      _Phase.thinking => const Color(0xFFF5C518),
      _Phase.idle => const Color(0xFF7CC4FF),
    };
    final active = phase != _Phase.idle;
    for (var i = 0; i < 3; i++) {
      final p = (t + i / 3) % 1;
      canvas.drawCircle(c, base + 6 + p * (active ? 30 : 14), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = color.withValues(alpha: (1 - p) * (active ? 0.8 : 0.3)));
    }
    if (phase == _Phase.speaking || phase == _Phase.listening) {
      final bar = Paint()
        ..color = color
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 4;
      for (var k = 0; k < 7; k++) {
        final x = c.dx - 36 + k * 12;
        final h = 6 + 10 * (0.5 + 0.5 * math.sin(t * math.pi * 6 + k));
        canvas.drawLine(Offset(x, size.height - 10 - h), Offset(x, size.height - 10 + h), bar);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Halo old) => old.t != t || old.phase != phase;
}
