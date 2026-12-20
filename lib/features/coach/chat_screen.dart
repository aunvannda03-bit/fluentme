import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/ai_service.dart';
import '../../core/services/voice_services.dart';
import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/content/chinese_content.dart';
import '../../data/content/english_content.dart';
import '../../data/content/fluency_content.dart';
import '../../data/content/practice.dart';
import '../../data/models.dart';
import '../../data/stats.dart';
import '../../shared/widgets/common.dart';
import '../diplomacy/diplomacy_hub.dart';
import '../fluency/fluency_session_screen.dart';

/// Conversation with the English or Chinese AI teacher. The two teachers use
/// separate configurations and separate learning records.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.lang, this.scenarioIndex = 0, this.sessionId, this.fluency});
  final Lang lang;
  final FluencyConfig? fluency;
  final int scenarioIndex;
  final String? sessionId;
  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  late ChatSession _session;
  final _input = TextEditingController();
  final _scroll = ScrollController();
  bool _busy = false;
  bool _listening = false;
  int _learnerTurns = 0;
  final _start = DateTime.now();
  String get _accent => widget.fluency?.accent ?? _ctrl.data.profile.accent;
  late final AppController _ctrl;
  late final TtsService _tts;
  late final SpeechService _speech;

  bool get _zh => widget.lang == Lang.zh;

  @override
  void initState() {
    super.initState();
    _ctrl = ref.read(appProvider.notifier);
    _tts = ref.read(ttsProvider);
    _speech = ref.read(speechProvider);
    final rec = _ctrl.data.of(widget.lang);
    final existing = widget.sessionId == null ? null : rec.sessions.where((s) => s.id == widget.sessionId).firstOrNull;
    final scenarios = _zh ? chineseScenarios : englishScenarios;
    final sc = scenarios[widget.scenarioIndex.clamp(0, scenarios.length - 1)];
    final fl = widget.fluency;
    final id = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    _session = existing ??
        (fl != null
            ? ChatSession(
                id: id,
                title: '${fl.topic.title} · ${fl.mode.label}',
                scenario: fl.scenario ?? (fl.mode == FluencyMode.roleplay ? 'Role-play: ${fl.topic.role}.' : 'Topic: ${fl.topic.title}.'),
                updated: DateTime.now())
            : ChatSession(id: id, title: sc.title, scenario: sc.description, updated: DateTime.now()));
    // English Fluency: the AI teacher opens the conversation in its role.
    if (fl != null && _session.messages.isEmpty && ref.read(aiServiceProvider).available) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _ask());
    }
  }

  @override
  void dispose() {
    _tts.stop();
    _speech.stop();
    _input.dispose();
    _scroll.dispose();
    if (_learnerTurns >= 2) {
      final ctrl = _ctrl, lang = widget.lang, start = _start, title = _session.title;
      final dip = widget.fluency?.topic.category == 'diplomacy';
      Future.microtask(() => ctrl.completeActivity(
            planKey: lang == Lang.zh ? 'zh-speaking' : (dip ? 'en-dip-speaking' : null),
            lang: lang,
            skill: 'speaking',
            label: dip ? '$dipLabel · Speaking · $title' : '${lang.label} AI Teacher · $title',
            start: start,
          ));
    }
    super.dispose();
  }

  void _scrollDown() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      });

  Future<void> _toggleMic() async {
    if (_listening) {
      setState(() => _listening = false);
      await _speech.stop();
      return;
    }
    await _tts.stop();
    final ok = await _speech.start(widget.lang, (text) {
      if (mounted && _listening) setState(() => _input.text = text);
    }, initialText: _input.text, accent: _accent);
    if (!mounted) return;
    if (!ok) {
      showMessage(context, 'Speech recognition is not available on this phone. You can type instead.');
      return;
    }
    setState(() => _listening = true);
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _busy) return;
    // Stop listening first so late speech results cannot refill the box.
    if (_listening) {
      _listening = false;
      await _speech.stop();
    }
    _input.clear();
    final msg = ChatMessage(fromLearner: true, text: text.length > 800 ? text.substring(0, 800) : text);
    setState(() {
      _session.messages.add(msg);
      _learnerTurns++;
    });
    await _ask(learnerMessage: msg);
  }

  Future<void> _ask({ChatMessage? learnerMessage}) async {
    final d = _ctrl.data;
    final st = Stats(d);
    setState(() => _busy = true);
    _scrollDown();
    try {
      final history = [
        for (final m in _session.messages.reversed.take(14).toList().reversed) {'role': m.fromLearner ? 'learner' : 'teacher', 'text': m.text},
      ];
      final fl = widget.fluency;
      final r = await ref.read(aiServiceProvider).run(
        _zh ? AiTask.chatChinese : AiTask.chatEnglish,
        {
          'scenario': {'title': _session.title, 'description': _session.scenario},
          'fluency': ?fl?.toJson(),
          'history': history,
          'en_level': d.profile.enLevel,
          'ielts_target': d.profile.ieltsTarget,
          'words_studied': st.studied(Lang.zh),
          'recurring_mistakes': [for (final w in st.topWeak(widget.lang, 5)) w.key],
        },
        validate: (j) => _zh ? (j['hanzi'] is String && (j['hanzi'] as String).isNotEmpty) : (j['reply'] is String && (j['reply'] as String).isNotEmpty),
      );
      if (learnerMessage != null) {
        final corrections = [for (final c in (r['corrections'] as List? ?? const [])) ?Correction.fromAi(c, from: _session.title)].take(4).toList();
        learnerMessage.corrections.addAll(corrections);
        _ctrl.addCorrections(widget.lang, corrections);
      }
      final words = _zh
          ? [for (final w in (r['new_words'] as List? ?? const [])) if (w is Map) '${w['hanzi']} ${w['pinyin']} · ${w['english']}']
          : [for (final w in (r['vocab'] as List? ?? const [])) if (w is Map) '${w['word']} · ${w['meaning']}'];
      final reply = _zh
          ? ChatMessage(fromLearner: false, text: r['hanzi'] as String, pinyin: r['pinyin'] as String?, english: r['english'] as String?, words: words.take(2).toList())
          : ChatMessage(fromLearner: false, text: r['reply'] as String, words: words.take(2).toList());
      setState(() => _session.messages.add(reply));
      _ctrl.saveSession(widget.lang, _session);
      if (d.profile.autoSpeak) _tts.speak(reply.text, widget.lang, rate: d.profile.speechRate, accent: _accent);
    } on AiException catch (e) {
      if (learnerMessage != null) {
        setState(() {
          _session.messages.remove(learnerMessage);
          _input.text = learnerMessage.text;
          _learnerTurns--;
        });
      }
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
      _scrollDown();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ai = ref.watch(aiServiceProvider);
    final mode = ref.watch(appProvider.select((s) => s.data.profile.zhDisplay));
    final name = ref.watch(appProvider.select((s) => s.data.profile.name));
    final color = _zh ? AppColors.chinese : AppColors.english;
    return Scaffold(
      appBar: AppBar(
        title: Column(children: [
          Text(widget.fluency == null ? '${widget.lang.label} AI Teacher' : widget.fluency!.topic.title,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          Text(widget.fluency == null ? _session.title : '${widget.fluency!.mode.label} · ${_teacherLabel(widget.fluency!.teacher)}',
              maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: mutedText(context))),
        ]),
        actions: [
          if (widget.fluency != null && !_zh)
            IconButton(
              tooltip: 'Feedback',
              icon: const Icon(Icons.fact_check_rounded),
              onPressed: () => showSessionFeedback(
                context,
                ref,
                topicId: widget.fluency!.topicId,
                scenario: widget.fluency!.scenario,
                learnerTurns: [for (final m in _session.messages) if (m.fromLearner) m.text],
                spoken: false,
              ),
            ),
          if (widget.fluency != null)
            SessionTimer(minutes: widget.fluency!.minutes, onDone: () => showTimeUp(context, onFinish: () => Navigator.of(context).maybePop())),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: ListView(controller: _scroll, padding: const EdgeInsets.all(16), children: [
            if (!ai.available) ...[AiUnavailableCard(ai.unavailableReason ?? ''), const SizedBox(height: 12)],
            if (widget.fluency == null) _Bubble(
              learner: false,
              child: Text(_zh
                  ? '你好！(Nǐ hǎo!) ${_session.scenario} Write in Chinese, pinyin or English, and I will help you say it.'
                  : "Hello${name.isEmpty ? '' : ' $name'}! ${_session.scenario} Say hello to begin. I'll gently correct mistakes as we go."),
            ),
            for (final m in _session.messages) ...[
              _Bubble(
                learner: m.fromLearner,
                child: m.fromLearner
                    ? Text(m.text, style: const TextStyle(color: Colors.white, fontSize: 15.5))
                    : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if (_zh)
                          ZhLine(DialogueLine('', m.text, pinyin: m.pinyin, english: m.english), mode: mode, fontSize: 20)
                        else
                          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Expanded(child: Text(m.text, style: const TextStyle(fontSize: 15.5))),
                            SpeakButton(m.text, Lang.en, size: 34, accent: _accent),
                          ]),
                        if (_zh && mode != 'full' && m.english != null)
                          Theme(
                            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                            child: ExpansionTile(
                              tilePadding: EdgeInsets.zero,
                              title: Text('Show English', style: TextStyle(fontSize: 13, color: mutedText(context))),
                              children: [Align(alignment: Alignment.centerLeft, child: Text(m.english!))],
                            ),
                          ),
                        for (final w in m.words) Text(w, style: TextStyle(fontSize: 12.5, color: mutedText(context))),
                      ]),
              ),
              for (final c in m.corrections)
                Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8, left: 40),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.amber.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.amber.withValues(alpha: 0.5)),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text.rich(TextSpan(children: [
                        TextSpan(text: c.original, style: const TextStyle(color: AppColors.error, decoration: TextDecoration.lineThrough)),
                        const TextSpan(text: '  →  '),
                        TextSpan(text: c.corrected, style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w700)),
                        if (c.pinyin != null) TextSpan(text: '  ${c.pinyin}', style: const TextStyle(color: AppColors.chinese)),
                      ])),
                      if (c.explanation.isNotEmpty) Text(c.explanation, style: TextStyle(fontSize: 13, color: mutedText(context))),
                      if (c.natural != null) Text('Natural: “${c.natural}”', style: TextStyle(fontSize: 13, color: mutedText(context))),
                    ]),
                  ),
                ),
            ],
            if (_busy) LoadingRow(_zh ? '正在想… thinking' : 'Thinking…'),
          ]),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              IconButton.filledTonal(
                style: _listening ? IconButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white) : null,
                onPressed: ai.available ? _toggleMic : null,
                icon: Icon(_listening ? Icons.stop_rounded : Icons.mic_rounded),
                tooltip: 'Speak',
              ),
              const SizedBox(width: 6),
              Expanded(
                child: TextField(
                  controller: _input,
                  enabled: ai.available,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    hintText: _zh ? '用中文说… or ask in English' : 'Type or speak in English…',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: color),
                onPressed: ai.available && !_busy ? _send : null,
                icon: const Icon(Icons.send_rounded),
                tooltip: 'Send',
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

String _teacherLabel(String t) => switch (t) { 'professional' => 'Professional', 'ielts' => 'Strict IELTS Coach', _ => 'Friendly' };

class _Bubble extends StatelessWidget {
  const _Bubble({required this.learner, required this.child});
  final bool learner;
  final Widget child;
  @override
  Widget build(BuildContext context) => Align(
        alignment: learner ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.82),
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: learner ? AppColors.navyLight : Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(learner ? 18 : 4),
              bottomRight: Radius.circular(learner ? 4 : 18),
            ),
            border: learner ? null : Border.all(color: isDark(context) ? const Color(0xFF24324F) : const Color(0xFFE3EAF5)),
          ),
          child: child,
        ),
      );
}
