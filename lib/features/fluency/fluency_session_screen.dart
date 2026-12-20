import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/ai_service.dart';
import '../../core/services/voice_services.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/dates.dart';
import '../../data/app_controller.dart';
import '../../data/content/english_content.dart';
import '../../data/content/fluency_content.dart';
import '../../data/content/practice.dart';
import '../../data/fresh.dart';
import '../../data/models.dart';
import '../../shared/widgets/common.dart';
import '../coach/chat_screen.dart';
import '../practice/practice_screen.dart';

/// Opens the right practice screen for the chosen mode.
class FluencySessionScreen extends StatelessWidget {
  const FluencySessionScreen({super.key, required this.config});
  final FluencyConfig config;
  @override
  Widget build(BuildContext context) => switch (config.mode) {
        FluencyMode.conversation || FluencyMode.roleplay => ChatScreen(lang: Lang.en, fluency: config),
        FluencyMode.vocabulary => _VocabularySession(config),
        FluencyMode.listening => _ListeningSession(config),
        FluencyMode.pronunciation => _PronunciationSession(config),
      };
}

/// Countdown shown in the app bar. Calls [onDone] once when time is up.
class SessionTimer extends StatefulWidget {
  const SessionTimer({super.key, required this.minutes, required this.onDone, this.light = false});
  final int minutes;
  final bool light;
  final VoidCallback onDone;
  @override
  State<SessionTimer> createState() => _SessionTimerState();
}

class _SessionTimerState extends State<SessionTimer> {
  late int _left = widget.minutes * 60;
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _left--);
      if (_left <= 0) {
        t.cancel();
        widget.onDone();
      }
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.light ? Colors.white : (_left <= 60 ? AppColors.error : AppColors.blue);
    return Container(
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: (widget.light && _left <= 60 ? AppColors.error : c).withValues(alpha: widget.light && _left <= 60 ? 0.8 : 0.14),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.timer_outlined, size: 16, color: c),
          const SizedBox(width: 4),
          Text(clock(max(0, _left)), style: TextStyle(fontWeight: FontWeight.w800, color: c, fontFeatures: const [FontFeature.tabularFigures()])),
        ]),
      );
  }
}

Future<void> showTimeUp(BuildContext context, {required VoidCallback onFinish}) => showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.emoji_events_rounded, color: AppColors.amber, size: 40),
        title: const Text("Time's up!"),
        content: const Text('Great work. You can finish now or keep practising.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Keep going')),
          FilledButton(
            onPressed: () {
              Navigator.pop(c);
              onFinish();
            },
            child: const Text('Finish'),
          ),
        ],
      ),
    );

AppBar _bar(BuildContext context, FluencyConfig cfg, String mode, VoidCallback onTimeUp) => AppBar(
      title: Column(children: [
        Text(mode, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        Text(cfg.topic.title, style: TextStyle(fontSize: 12.5, color: mutedText(context))),
      ]),
      actions: [SessionTimer(minutes: cfg.minutes, onDone: onTimeUp)],
    );

// --------------------------------------------------------------- vocabulary
class _VocabularySession extends ConsumerStatefulWidget {
  const _VocabularySession(this.cfg);
  final FluencyConfig cfg;
  @override
  ConsumerState<_VocabularySession> createState() => _VocabularySessionState();
}

class _VocabularySessionState extends ConsumerState<_VocabularySession> {
  List<Map<String, String>>? _items;
  String? _error;
  bool _added = false;
  // Quiz
  bool _quiz = false;
  int _q = 0, _right = 0;
  int? _picked;
  late List<int> _order;
  List<String> _options = [];
  final _start = DateTime.now();
  late final AppController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = ref.read(appProvider.notifier);
    _load();
  }

  Future<void> _load() async {
    final ai = ref.read(aiServiceProvider);
    if (!ai.available) return setState(() => _error = ai.unavailableReason);
    setState(() {
      _items = null;
      _error = null;
    });
    final pool = 'fluency.vocab.${widget.cfg.topicId}';
    try {
      final r = await ai.run(
        AiTask.topicVocab,
        {
          'topic_id': widget.cfg.topicId,
          'level': widget.cfg.level,
          'accent': widget.cfg.accent,
          'count': switch (widget.cfg.minutes) { 5 => 6, 10 => 10, 15 => 14, _ => 20 },
          'avoid': _ctrl.data.seen[pool] ?? const [],
        },
        validate: (j) => j['items'] is List && (j['items'] as List).length >= 3,
      );
      final items = [
        for (final i in r['items'] as List)
          if (i is Map && i['word'] is String && i['meaning'] is String)
            {'word': '${i['word']}', 'meaning': '${i['meaning']}', 'example': '${i['example'] ?? ''}'},
      ];
      _ctrl.markSeen(pool, items.map((e) => e['word']!.toLowerCase()));
      setState(() => _items = items);
    } on AiException catch (e) {
      setState(() => _error = e.message);
    }
  }

  void _addAll() {
    var n = 0;
    for (final i in _items!) {
      if (_ctrl.addCustomWord(Lang.en, CustomWord(word: i['word']!, meaning: i['meaning']!, example: i['example']!.isEmpty ? null : i['example']))) n++;
    }
    setState(() => _added = true);
    showMessage(context, n == 0 ? 'These words are already in your flashcards.' : 'Added $n words to your flashcards.');
  }

  void _startQuiz() {
    _order = List.generate(_items!.length, (i) => i)..shuffle();
    _q = 0;
    _right = 0;
    _quiz = true;
    _nextQuestion();
  }

  void _nextQuestion() {
    _picked = null;
    final correct = _items![_order[_q]]['meaning']!;
    final others = [for (final i in _items!) i['meaning']!]..remove(correct);
    others.shuffle();
    _options = [correct, ...others.take(3)]..shuffle();
    setState(() {});
  }

  void _finish() {
    _ctrl.completeActivity(
      lang: Lang.en,
      skill: 'vocabulary',
      label: 'Fluency vocabulary · ${widget.cfg.topic.title}',
      start: _start,
      score: _quiz ? _right.toDouble() : null,
      max: _quiz ? _items!.length.toDouble() : null,
      source: _quiz ? ScoreSource.objective : null,
    );
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final rate = ref.watch(appProvider.select((s) => s.data.profile.speechRate));
    return Scaffold(
      appBar: _bar(context, widget.cfg, 'Vocabulary', () => showTimeUp(context, onFinish: _finish)),
      body: _error != null
          ? Padding(padding: const EdgeInsets.all(16), child: Column(children: [AiUnavailableCard(_error!), TextButton(onPressed: _load, child: const Text('Try again'))]))
          : _items == null
              ? const Center(child: LoadingRow('Choosing useful words for this topic…'))
              : _quiz
                  ? _quizView()
                  : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
                      for (final i in _items!)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: AppCard(
                            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(i['word']!, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                                  Text(i['meaning']!, style: TextStyle(color: mutedText(context))),
                                  if (i['example']!.isNotEmpty) Text(i['example']!, style: const TextStyle(fontStyle: FontStyle.italic)),
                                ]),
                              ),
                              IconButton.filledTonal(
                                onPressed: () => ref.read(ttsProvider).speak('${i['word']}. ${i['example']}', Lang.en, rate: rate, accent: widget.cfg.accent),
                                icon: const Icon(Icons.volume_up_rounded),
                              ),
                            ]),
                          ),
                        ),
                      const SizedBox(height: 6),
                      OutlinedButton.icon(onPressed: _added ? null : _addAll, icon: const Icon(Icons.library_add_rounded), label: Text(_added ? 'Added to flashcards' : 'Add all to my flashcards')),
                      const SizedBox(height: 8),
                      FilledButton.icon(onPressed: () => setState(_startQuiz), icon: const Icon(Icons.quiz_rounded), label: const Text('Quiz me')),
                      TextButton(onPressed: _load, child: const Text('New words')),
                    ]),
    );
  }

  Widget _quizView() {
    final item = _items![_order[_q]];
    final done = _picked != null && _q == _items!.length - 1;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('Question ${_q + 1} of ${_items!.length}', style: TextStyle(color: mutedText(context))),
      const SizedBox(height: 6),
      LinearBar(value: (_q + 1) / _items!.length),
      const SizedBox(height: 16),
      Text('What does "${item['word']}" mean?', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
      const SizedBox(height: 12),
      for (final o in _options)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.all(14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              backgroundColor: _picked == null ? null : (o == item['meaning'] ? AppColors.success.withValues(alpha: 0.12) : (_options.indexOf(o) == _picked ? AppColors.error.withValues(alpha: 0.1) : null)),
              side: BorderSide(color: _picked == null ? const Color(0xFFDCE4F0) : (o == item['meaning'] ? AppColors.success : (_options.indexOf(o) == _picked ? AppColors.error : const Color(0xFFDCE4F0)))),
            ),
            onPressed: _picked != null
                ? null
                : () => setState(() {
                      _picked = _options.indexOf(o);
                      if (o == item['meaning']) _right++;
                    }),
            child: Text(o),
          ),
        ),
      if (_picked != null && !done)
        FilledButton(
          onPressed: () => setState(() {
            _q++;
            _nextQuestion();
          }),
          child: const Text('Next'),
        ),
      if (done) ...[
        AppCard(child: Row(children: [Text('$_right / ${_items!.length}', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)), const SizedBox(width: 10), const SourceBadge(ScoreSource.objective)])),
        const SizedBox(height: 10),
        FilledButton(onPressed: _finish, child: const Text('Finish')),
      ],
    ]);
  }
}

// ---------------------------------------------------------------- listening
class _ListeningSession extends ConsumerStatefulWidget {
  const _ListeningSession(this.cfg);
  final FluencyConfig cfg;
  @override
  ConsumerState<_ListeningSession> createState() => _ListeningSessionState();
}

class _ListeningSessionState extends ConsumerState<_ListeningSession> {
  PracticeSet? _set;
  String? _error;
  int _round = 0;
  DateTime _start = DateTime.now();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _set = null;
      _error = null;
    });
    final ai = ref.read(aiServiceProvider);
    if (!ai.available) {
      // Offline: rotate through the built-in listening sets.
      final ctrl = ref.read(appProvider.notifier);
      final (pick, _) = pickFresh(englishListeningSets, ctrl.data.seen['practice.en-listening'] ?? const [], (s) => s.title);
      setState(() => _set = pick.first);
      return;
    }
    try {
      final s = await generatePracticeSet(ref, PracticeKind.parse('en-listening'), topic: '${widget.cfg.topic.title}: a realistic situation', accent: widget.cfg.accent);
      setState(() {
        _set = s;
        _round++;
      });
    } on AiException catch (e) {
      setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: _bar(context, widget.cfg, 'Listening', () => showTimeUp(context, onFinish: () => Navigator.of(context).maybePop())),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
          if (_error != null) ...[Text(_error!, style: const TextStyle(color: AppColors.error)), TextButton(onPressed: _load, child: const Text('Try again'))],
          if (_set == null && _error == null) const LoadingRow('Writing a listening task for this topic…'),
          if (_set != null)
            PracticeView(
              key: ValueKey(_round),
              set: _set!,
              accent: widget.cfg.accent,
              onFinished: (score, max) {
                final ctrl = ref.read(appProvider.notifier);
                ctrl.markSeen('practice.en-listening', [_set!.title]);
                ctrl.completeActivity(
                  planKey: 'en-listening',
                  lang: Lang.en,
                  skill: 'listening',
                  label: 'Fluency listening · ${widget.cfg.topic.title}',
                  start: _start,
                  score: score.toDouble(),
                  max: max.toDouble(),
                  source: ScoreSource.objective,
                );
                _start = DateTime.now();
              },
            ),
          if (_set != null) ...[const SizedBox(height: 10), OutlinedButton(onPressed: _load, child: const Text('Another listening task'))],
        ]),
      );
}

// ------------------------------------------------------------ pronunciation
class _PronunciationSession extends ConsumerStatefulWidget {
  const _PronunciationSession(this.cfg);
  final FluencyConfig cfg;
  @override
  ConsumerState<_PronunciationSession> createState() => _PronunciationSessionState();
}

class _PronunciationSessionState extends ConsumerState<_PronunciationSession> {
  List<String>? _sentences;
  int _i = 0;
  String _heard = '';
  bool _listening = false;
  final List<double> _scores = [];
  final _start = DateTime.now();
  late final TtsService _tts;
  late final SpeechService _speech;
  late final AppController _ctrl;

  @override
  void initState() {
    super.initState();
    _tts = ref.read(ttsProvider);
    _speech = ref.read(speechProvider);
    _ctrl = ref.read(appProvider.notifier);
    _load();
  }

  @override
  void dispose() {
    _tts.stop();
    _speech.stop();
    if (_scores.isNotEmpty) {
      final ctrl = _ctrl, start = _start, avg = _scores.reduce((a, b) => a + b) / _scores.length, n = _scores.length, topic = widget.cfg.topic.title;
      Future.microtask(() => ctrl.completeActivity(
            planKey: 'en-speaking',
            lang: Lang.en,
            skill: 'speaking',
            label: 'Pronunciation · $topic ($n sentences)',
            start: start,
            score: (avg * 100).roundToDouble(),
            max: 100,
            source: ScoreSource.objective,
          ));
    }
    super.dispose();
  }

  Future<void> _load() async {
    final ai = ref.read(aiServiceProvider);
    final count = switch (widget.cfg.minutes) { 5 => 4, 10 => 6, 15 => 8, _ => 12 };
    if (ai.available) {
      try {
        final r = await ai.run(AiTask.pronunciationSentences,
            {'topic_id': widget.cfg.topicId, 'level': widget.cfg.level, 'accent': widget.cfg.accent, 'count': count},
            validate: (j) => j['sentences'] is List && (j['sentences'] as List).length >= 3);
        setState(() => _sentences = [for (final s in r['sentences'] as List) '$s']);
        return;
      } on AiException {
        // Fall back to built-in sentences.
      }
    }
    final pool = 'fluency.pron.${widget.cfg.topicId}';
    final (pick, _) = pickFresh(widget.cfg.topic.sentences, _ctrl.data.seen[pool] ?? const [], textId, n: widget.cfg.topic.sentences.length);
    _ctrl.markSeen(pool, pick.map(textId));
    setState(() => _sentences = pick);
  }

  static List<String> _words(String s) =>
      s.toLowerCase().replaceAll(RegExp(r"[’']"), "'").replaceAll(RegExp(r"[^a-z0-9' ]"), ' ').split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();

  Future<void> _toggleMic() async {
    if (_listening) {
      final text = await _speech.stop();
      setState(() {
        _listening = false;
        _heard = text;
      });
      _score();
      return;
    }
    await _tts.stop();
    setState(() => _heard = '');
    final ok = await _speech.start(Lang.en, (t) {
      if (mounted && _listening) setState(() => _heard = t);
    }, accent: widget.cfg.accent);
    if (!mounted) return;
    if (!ok) return showMessage(context, 'Speech recognition is not available on this phone.');
    setState(() => _listening = true);
  }

  void _score() {
    final target = _words(_sentences![_i]);
    final heard = _words(_heard).toSet();
    if (target.isEmpty || heard.isEmpty) return;
    final hit = target.where(heard.contains).length;
    setState(() {
      if (_scores.length > _i) {
        _scores[_i] = hit / target.length;
      } else {
        _scores.add(hit / target.length);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final rate = ref.watch(appProvider.select((s) => s.data.profile.speechRate));
    return Scaffold(
      appBar: _bar(context, widget.cfg, 'Pronunciation', () => showTimeUp(context, onFinish: () => Navigator.of(context).maybePop())),
      body: _sentences == null
          ? const Center(child: LoadingRow('Preparing sentences…'))
          : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
              Text('Sentence ${_i + 1} of ${_sentences!.length}', style: TextStyle(color: mutedText(context))),
              const SizedBox(height: 6),
              LinearBar(value: (_i + 1) / _sentences!.length),
              const SizedBox(height: 16),
              AppCard(
                child: Column(children: [
                  _highlighted(),
                  const SizedBox(height: 14),
                  FilledButton.tonalIcon(
                    onPressed: () => _tts.speak(_sentences![_i], Lang.en, rate: rate, accent: widget.cfg.accent),
                    icon: const Icon(Icons.volume_up_rounded),
                    label: Text('Listen (${widget.cfg.accent == 'en-US' ? 'American' : 'British'})'),
                  ),
                ]),
              ),
              const SizedBox(height: 18),
              Center(
                child: GestureDetector(
                  onTap: _toggleMic,
                  child: Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(color: _listening ? AppColors.error : AppColors.blue, shape: BoxShape.circle),
                    child: Icon(_listening ? Icons.stop_rounded : Icons.mic_rounded, color: Colors.white, size: 40),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(child: Text(_listening ? 'Listening… tap to stop' : 'Tap and read the sentence aloud', style: const TextStyle(fontWeight: FontWeight.w600))),
              if (_heard.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text('We heard: “$_heard”', style: TextStyle(color: mutedText(context))),
              ],
              if (_scores.length > _i) ...[
                const SizedBox(height: 10),
                Row(children: [
                  Text('${(_scores[_i] * 100).round()}% of words recognised', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                ]),
                Text('Speech-recognition match, not a full pronunciation score. Green words were recognised.', style: TextStyle(fontSize: 12, color: mutedText(context))),
              ],
              const SizedBox(height: 16),
              Row(children: [
                if (_i > 0) OutlinedButton(onPressed: () => setState(() { _i--; _heard = ''; }), child: const Text('Back')),
                const Spacer(),
                if (_i < _sentences!.length - 1)
                  FilledButton(onPressed: () => setState(() { _i++; _heard = ''; }), child: const Text('Next sentence'))
                else
                  FilledButton(onPressed: () => Navigator.of(context).maybePop(), child: const Text('Finish')),
              ]),
            ]),
    );
  }

  Widget _highlighted() {
    final heard = _words(_heard).toSet();
    final scored = _scores.length > _i;
    return Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 4, children: [
      for (final w in _sentences![_i].split(' '))
        Text(
          w,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: !scored ? null : (_words(w).every(heard.contains) ? AppColors.success : AppColors.error),
          ),
        ),
    ]);
  }
}
