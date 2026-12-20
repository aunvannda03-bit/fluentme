import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/ai_service.dart';
import '../../core/services/voice_services.dart';
import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/content/chinese_content.dart';
import '../../data/content/english_content.dart';
import '../../data/content/practice.dart';
import '../../data/models.dart';
import '../../data/stats.dart';
import '../../shared/widgets/common.dart';

/// Conversation with the English or Chinese AI teacher. The two teachers use
/// separate configurations and separate learning records.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.lang, this.scenarioIndex = 0, this.sessionId});
  final Lang lang;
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
  String _base = '';
  final _start = DateTime.now();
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
    _session = existing ??
        ChatSession(id: DateTime.now().microsecondsSinceEpoch.toRadixString(36), title: sc.title, scenario: sc.description, updated: DateTime.now());
  }

  @override
  void dispose() {
    _tts.stop();
    _speech.stop();
    _input.dispose();
    _scroll.dispose();
    if (_learnerTurns >= 2) {
      final ctrl = _ctrl, lang = widget.lang, start = _start, title = _session.title;
      Future.microtask(() => ctrl.completeActivity(
            planKey: lang == Lang.zh ? 'zh-speaking' : null,
            lang: lang,
            skill: 'speaking',
            label: '${lang.label} AI Teacher · $title',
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
      await _speech.stop();
      setState(() => _listening = false);
      return;
    }
    await _tts.stop();
    _base = _input.text.trim();
    final ok = await _speech.start(widget.lang, (text, isFinal) {
      if (!mounted) return;
      final combined = [_base, text].where((s) => s.isNotEmpty).join(' ');
      setState(() {
        _input.text = combined;
        if (isFinal) {
          _base = combined;
          _listening = false;
        }
      });
    });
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
    if (_listening) {
      await _speech.stop();
      _listening = false;
    }
    final d = _ctrl.data;
    final st = Stats(d);
    final msg = ChatMessage(fromLearner: true, text: text.length > 800 ? text.substring(0, 800) : text);
    setState(() {
      _session.messages.add(msg);
      _input.clear();
      _busy = true;
      _learnerTurns++;
    });
    _scrollDown();
    try {
      final history = [
        for (final m in _session.messages.reversed.take(14).toList().reversed) {'role': m.fromLearner ? 'learner' : 'teacher', 'text': m.text},
      ];
      final r = await ref.read(aiServiceProvider).run(
        _zh ? AiTask.chatChinese : AiTask.chatEnglish,
        {
          'scenario': {'title': _session.title, 'description': _session.scenario},
          'history': history,
          'en_level': d.profile.enLevel,
          'ielts_target': d.profile.ieltsTarget,
          'words_studied': st.studied(Lang.zh),
          'recurring_mistakes': [for (final w in st.topWeak(widget.lang, 5)) w.key],
        },
        validate: (j) => _zh ? (j['hanzi'] is String && (j['hanzi'] as String).isNotEmpty) : (j['reply'] is String && (j['reply'] as String).isNotEmpty),
      );
      final corrections = [for (final c in (r['corrections'] as List? ?? const [])) ?Correction.fromAi(c, from: _session.title)].take(4).toList();
      msg.corrections.addAll(corrections);
      _ctrl.addCorrections(widget.lang, corrections);
      final words = _zh
          ? [for (final w in (r['new_words'] as List? ?? const [])) if (w is Map) '${w['hanzi']} ${w['pinyin']} · ${w['english']}']
          : [for (final w in (r['vocab'] as List? ?? const [])) if (w is Map) '${w['word']} · ${w['meaning']}'];
      final reply = _zh
          ? ChatMessage(fromLearner: false, text: r['hanzi'] as String, pinyin: r['pinyin'] as String?, english: r['english'] as String?, words: words.take(2).toList())
          : ChatMessage(fromLearner: false, text: r['reply'] as String, words: words.take(2).toList());
      setState(() => _session.messages.add(reply));
      _ctrl.saveSession(widget.lang, _session);
      if (d.profile.autoSpeak) _tts.speak(reply.text, widget.lang, rate: d.profile.speechRate);
    } on AiException catch (e) {
      setState(() {
        _session.messages.remove(msg);
        _input.text = text;
        _learnerTurns--;
      });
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
          Text('${widget.lang.label} AI Teacher', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          Text(_session.title, style: TextStyle(fontSize: 12.5, color: mutedText(context))),
        ]),
      ),
      body: Column(children: [
        Expanded(
          child: ListView(controller: _scroll, padding: const EdgeInsets.all(16), children: [
            if (!ai.available) ...[AiUnavailableCard(ai.unavailableReason ?? ''), const SizedBox(height: 12)],
            _Bubble(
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
                            SpeakButton(m.text, Lang.en, size: 34),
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
