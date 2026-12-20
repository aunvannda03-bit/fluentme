import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/ai_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/ielts.dart';
import '../../data/app_controller.dart';
import '../../data/content/english_content.dart';
import '../../data/fresh.dart';
import '../../data/models.dart';
import '../../shared/widgets/common.dart';

enum WritingMode { journal, task1, task2 }

const journalPrompts = [
  'Describe your plans for the upcoming weekend.',
  'Write about a skill you would like to learn and why.',
  'Describe a place in your city that visitors should see.',
  'Write an email to a colleague suggesting a new meeting time.',
  'Summarise something interesting you read or watched this week.',
  'Describe your ideal job and explain why it suits you.',
  'Write about a person who inspires you.',
  'Describe a meal you enjoyed recently.',
  'Write a short review of a film or series you watched.',
  'Describe how you usually spend a working day.',
  'Write an email to a hotel asking about facilities for a conference.',
  'Describe a problem in your community and suggest a solution.',
  'Write about the best piece of advice you have ever received.',
  'Describe a tradition in your family.',
  'Write about a goal you achieved and how you did it.',
];

class WritingScreen extends StatelessWidget {
  const WritingScreen({super.key, this.initialMode});
  final String? initialMode;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Writing Practice')),
        body: WritingView(
          initialMode: switch (initialMode) {
            'task1' => WritingMode.task1,
            'journal' => WritingMode.journal,
            _ => WritingMode.task2,
          },
        ),
      );
}

/// Writing editor with AI feedback. Reused by the mock test (locked to Task 2).
class WritingView extends ConsumerStatefulWidget {
  const WritingView({super.key, this.initialMode = WritingMode.task2, this.mockMode = false, this.onFinished});
  final WritingMode initialMode;
  final bool mockMode;
  final void Function(double? band, List<String> strengths, List<String> weaknesses)? onFinished;
  @override
  ConsumerState<WritingView> createState() => _WritingViewState();
}

class _WritingViewState extends ConsumerState<WritingView> {
  late WritingMode _mode = widget.initialMode;
  late WritingTask _task;
  final _text = TextEditingController();
  Timer? _timer, _saveTimer;
  int _left = 0;
  bool _running = false;
  bool _busy = false;
  bool _more = false;
  String? _error;
  Map<String, dynamic>? _result;
  double? _band;
  DateTime _start = DateTime.now();
  late final AppController _ctrl;

  String get _draftKey => 'writing.${_mode.name}';
  int get _minWords => switch (_mode) { WritingMode.task1 => 150, WritingMode.task2 => 250, WritingMode.journal => 60 };
  int get _minutes => switch (_mode) { WritingMode.task1 => 20, WritingMode.task2 => 40, WritingMode.journal => 15 };
  int get _words => RegExp(r'\S+').allMatches(_text.text).length;

  @override
  void initState() {
    super.initState();
    _ctrl = ref.read(appProvider.notifier);
    _loadMode();
    if (widget.mockMode) _toggleTimer();
  }

  void _loadMode() {
    final seen = _ctrl.data.seen;
    switch (_mode) {
      case WritingMode.task1:
        _task = task1Sample;
      case WritingMode.task2:
        final (pick, exhausted) = pickFresh(task2Prompts, seen['writing.t2'] ?? const [], (t) => textId(t.prompt));
        _task = pick.first;
        _ctrl.markSeen('writing.t2', [textId(_task.prompt)]);
        // All bank prompts used: ask the AI for a brand-new one.
        if (exhausted && ref.read(aiServiceProvider).available) WidgetsBinding.instance.addPostFrameCallback((_) => _newTask2());
      case WritingMode.journal:
        final (pick, _) = pickFresh(journalPrompts, seen['writing.journal'] ?? const [], textId);
        _task = WritingTask('Daily journal', pick.first);
        _ctrl.markSeen('writing.journal', [textId(pick.first)]);
    }
    _text.text = widget.mockMode ? '' : (_ctrl.data.drafts[_draftKey] ?? '');
    _left = _minutes * 60;
    _result = null;
    _band = null;
    _error = null;
    _start = DateTime.now();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _saveTimer?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _toggleTimer() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
      return;
    }
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _left--);
      if (_left <= 0) {
        t.cancel();
        setState(() => _running = false);
        showMessage(context, widget.mockMode ? "Time's up. Submit your response now." : "Time's up. You can still finish and submit.");
      }
    });
  }

  void _onChanged(String _) {
    setState(() {});
    if (widget.mockMode) return;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 800), () => _ctrl.setDraft(_draftKey, _text.text));
  }

  Future<void> _newTask2() async {
    setState(() => _busy = true);
    try {
      final r = await ref.read(aiServiceProvider).run(
        AiTask.generateTask2,
        {'avoid': (_ctrl.data.seen['writing.t2.topics'] ?? const <String>[]).reversed.take(20).toList()},
        validate: (j) => j['prompt'] is String,
      );
      _ctrl.markSeen('writing.t2.topics', ['${r['topic'] ?? r['prompt']}']);
      if (mounted) setState(() => _task = WritingTask('${r['type'] ?? 'Essay'}', r['prompt'] as String));
    } on AiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _newTask1() async {
    setState(() => _busy = true);
    try {
      final r = await ref.read(aiServiceProvider).run(AiTask.generateTask1, {},
          validate: (j) => j['prompt'] is String && ChartData.fromAi(j['chart']) != null);
      setState(() {
        _task = WritingTask('Bar chart', r['prompt'] as String, chart: ChartData.fromAi(r['chart']));
        _result = null;
      });
    } on AiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool _validResult(Map<String, dynamic> j) {
    final crit = j['criteria'];
    if (crit is! List) return false;
    if (_mode != WritingMode.journal && (crit.length != 4 || !crit.every((c) => c is Map && c['name'] is String && isValidBand(c['band'])))) return false;
    return j['corrected_version'] is String || _mode != WritingMode.journal;
  }

  Future<void> _submit() async {
    if (_words < 40) {
      showMessage(context, 'Write a bit more first (at least 40 words).');
      return;
    }
    FocusScope.of(context).unfocus();
    final ai = ref.read(aiServiceProvider);
    if (!ai.available) {
      // Without AI: record the practice, no score.
      _ctrl.completeActivity(planKey: 'en-writing', lang: Lang.en, skill: 'writing', label: 'Writing: ${_task.type}', start: _start);
      setState(() => _result = {'offline': true});
      widget.onFinished?.call(null, const [], const []);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final d = _ctrl.data;
    try {
      final r = await ai.run(
        AiTask.assessWriting,
        {
          'mode': _mode.name,
          'prompt': _task.prompt,
          if (_task.chart != null)
            'chart': {
              'title': _task.chart!.title,
              'unit': _task.chart!.unit,
              'labels': _task.chart!.labels,
              'series': [for (final (n, v) in _task.chart!.series) {'name': n, 'values': v}],
            },
          'response': _text.text,
          'word_count': _words,
          'en_level': d.profile.enLevel,
          'ielts_target': d.profile.ieltsTarget,
        },
        validate: _validResult,
      );
      double? band;
      if (_mode != WritingMode.journal) {
        final crit = (r['criteria'] as List).cast<Map>();
        band = roundBand(crit.map((c) => parseBand(c['band'])).reduce((a, b) => a + b) / 4);
        _ctrl.setWritingBand(_mode == WritingMode.task1 ? 1 : 2, band);
      }
      final corrections = [for (final c in (r['corrections'] as List? ?? const [])) ?Correction.fromAi(c, from: 'Writing')];
      _ctrl.addCorrections(Lang.en, corrections);
      final weak = [for (final w in (r['weaknesses'] as List? ?? const [])) if (w is Map && w['category'] is String) w['category'] as String];
      _ctrl.noteWeaknesses(Lang.en, weak);
      _ctrl.completeActivity(
        planKey: 'en-writing',
        lang: Lang.en,
        skill: 'writing',
        label: _mode == WritingMode.journal ? 'Writing: journal' : 'IELTS Writing ${_mode == WritingMode.task1 ? 'Task 1' : 'Task 2'}',
        start: _start,
        score: band,
        max: band == null ? null : 9,
        source: ScoreSource.aiEstimate,
      );
      if (!widget.mockMode) _ctrl.setDraft(_draftKey, null);
      setState(() {
        _result = r;
        _band = band;
      });
      widget.onFinished?.call(
        band,
        [for (final s in (r['strengths'] as List? ?? const [])) '$s'],
        [for (final w in (r['weaknesses'] as List? ?? const [])) if (w is Map) '${w['category']}: ${w['detail']}'],
      );
    } on AiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ai = ref.watch(aiServiceProvider);
    final r = _result;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
      if (!widget.mockMode)
        SegmentedButton<WritingMode>(
          segments: const [
            ButtonSegment(value: WritingMode.journal, label: Text('Journal')),
            ButtonSegment(value: WritingMode.task1, label: Text('Task 1')),
            ButtonSegment(value: WritingMode.task2, label: Text('Task 2')),
          ],
          selected: {_mode},
          onSelectionChanged: (s) => setState(() {
            _timer?.cancel();
            _running = false;
            _mode = s.first;
            _loadMode();
          }),
        ),
      const SizedBox(height: 12),
      AppCard(
        color: AppColors.blue.withValues(alpha: isDark(context) ? 0.16 : 0.07),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(_mode == WritingMode.journal ? 'Daily journal' : 'Academic ${_mode == WritingMode.task1 ? 'Task 1' : 'Task 2'} · ${_task.type}',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: mutedText(context)))),
            if (_mode == WritingMode.task1 && ai.available && !widget.mockMode)
              TextButton(onPressed: _busy ? null : _newTask1, child: const Text('New chart')),
            if (_mode != WritingMode.task1 && !widget.mockMode)
              TextButton(onPressed: _busy ? null : () => setState(_loadMode), child: const Text('New prompt')),
            if (_mode == WritingMode.task2 && ai.available && !widget.mockMode)
              IconButton(tooltip: 'New AI prompt', onPressed: _busy ? null : _newTask2, icon: const Icon(Icons.auto_awesome_rounded, size: 20)),
          ]),
          Text(_task.prompt, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600, height: 1.4)),
          if (_task.chart != null) ...[const SizedBox(height: 12), BarChart(_task.chart!)],
          if (_task.chart != null) ...[
            const SizedBox(height: 6),
            PracticeLabel(_task.sample ? 'Sample data for practice' : 'AI-generated practice data'),
          ],
          const SizedBox(height: 6),
          Text('Write at least $_minWords words.', style: TextStyle(color: mutedText(context), fontSize: 13)),
        ]),
      ),
      const SizedBox(height: 14),
      Row(children: [
        const Text('Your Writing', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const Spacer(),
        Text(clock(_left), style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _left < 120 ? AppColors.error : null, fontFeatures: const [FontFeature.tabularFigures()])),
        IconButton(onPressed: widget.mockMode ? null : _toggleTimer, icon: Icon(_running ? Icons.pause_circle_rounded : Icons.play_circle_rounded), tooltip: 'Timer'),
      ]),
      const SizedBox(height: 6),
      TextField(
        controller: _text,
        onChanged: _onChanged,
        minLines: 10,
        maxLines: null,
        enabled: r == null,
        keyboardType: TextInputType.multiline,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(hintText: 'Start writing here…'),
      ),
      const SizedBox(height: 6),
      Row(children: [
        Text('$_words words${_words < _minWords ? ' · ${_minWords - _words} to go' : ''}', style: TextStyle(color: mutedText(context))),
        const Spacer(),
        if (!widget.mockMode) Text('Autosaved', style: TextStyle(color: mutedText(context), fontSize: 12.5)),
      ]),
      const SizedBox(height: 12),
      if (r == null) ...[
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.writing),
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? 'Assessing…' : 'Submit for feedback'),
        ),
        if (!ai.available) ...[const SizedBox(height: 10), AiUnavailableCard(ai.unavailableReason ?? '')],
      ],
      if (_busy) const LoadingRow('Your examiner is reading your response. This can take up to a minute.'),
      if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, style: const TextStyle(color: AppColors.error))),
      if (r != null && r['offline'] == true) _offlineFeedback(),
      if (r != null && r['offline'] != true) ..._feedback(r),
    ]);
  }

  Widget _offlineFeedback() => AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Practice saved', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text('$_words words. AI feedback is not available right now, so check your work against the four IELTS criteria:',
              style: TextStyle(color: mutedText(context))),
          const SizedBox(height: 8),
          for (final c in const [
            'Task response: did you answer every part of the question with a clear position?',
            'Coherence and cohesion: one main idea per paragraph, with linking words used naturally?',
            'Lexical resource: precise, varied vocabulary without repeating the same words?',
            'Grammar: a mix of simple and complex sentences, with few errors?',
          ])
            Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('•  '), Expanded(child: Text(c))])),
        ]),
      );

  List<Widget> _feedback(Map<String, dynamic> r) {
    final corrected = r['corrected_version'] as String?;
    final explanations = [for (final e in (r['explanations'] as List? ?? const [])) '$e'];
    final crit = [for (final c in (r['criteria'] as List? ?? const [])) if (c is Map) c];
    List<Map> listOf(String k) => [for (final x in (r[k] as List? ?? const [])) if (x is Map) x];
    return [
      if (_band != null)
        AppCard(
          child: Row(children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Estimated band', style: TextStyle(color: mutedText(context))),
              Text(_band!.toStringAsFixed(1), style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w800, color: AppColors.writing)),
            ]),
            const SizedBox(width: 12),
            const Expanded(child: Align(alignment: Alignment.centerRight, child: SourceBadge(ScoreSource.aiEstimate))),
          ]),
        ),
      const SizedBox(height: 10),
      if (corrected != null && corrected.trim().isNotEmpty)
        AppCard(
          color: AppColors.success.withValues(alpha: 0.1),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.check_circle_rounded, color: AppColors.success),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Corrected Version', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(corrected, style: const TextStyle(height: 1.5)),
              ]),
            ),
          ]),
        ),
      if (explanations.isNotEmpty) ...[
        const SizedBox(height: 10),
        AppCard(
          color: AppColors.amber.withValues(alpha: 0.1),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.lightbulb_rounded, color: AppColors.amber),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Explanation', style: TextStyle(fontWeight: FontWeight.w800)),
                for (final e in explanations) Padding(padding: const EdgeInsets.only(top: 4), child: Text(e)),
              ]),
            ),
          ]),
        ),
      ],
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: () => setState(() => _more = !_more),
        icon: Icon(_more ? Icons.expand_less_rounded : Icons.expand_more_rounded),
        label: Text(_more ? 'Hide detailed feedback' : 'See More Feedback'),
      ),
      if (_more) ...[
        const SizedBox(height: 12),
        if (crit.isNotEmpty)
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Assessment criteria', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              for (final c in crit) ...[
                const Divider(height: 22),
                Row(children: [
                  Expanded(child: Text('${c['name']}', style: const TextStyle(fontWeight: FontWeight.w700))),
                  if (isValidBand(c['band'])) Text(parseBand(c['band']).toStringAsFixed(1), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.writing)),
                ]),
                if (c['evidence'] is String && (c['evidence'] as String).isNotEmpty)
                  Text('“${c['evidence']}”', style: TextStyle(fontStyle: FontStyle.italic, color: mutedText(context))),
                Text('${c['feedback'] ?? ''}'),
              ],
            ]),
          ),
        for (final (title, key) in const [('Grammar corrections', 'corrections')])
          if (listOf(key).isNotEmpty) ...[
            const SizedBox(height: 10),
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                for (final c in listOf(key)) ...[
                  const Divider(height: 20),
                  Text('${c['original']}', style: const TextStyle(color: AppColors.error, decoration: TextDecoration.lineThrough)),
                  Text('${c['corrected']}', style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w700)),
                  Text('${c['explanation'] ?? ''}', style: TextStyle(color: mutedText(context), fontSize: 13.5)),
                ],
              ]),
            ),
          ],
        if (listOf('vocabulary').isNotEmpty) ...[
          const SizedBox(height: 10),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Vocabulary improvements', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              for (final v in listOf('vocabulary'))
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(children: [
                    Expanded(child: Text('${v['instead']}', style: TextStyle(color: mutedText(context)))),
                    const Icon(Icons.arrow_forward_rounded, size: 16),
                    const SizedBox(width: 6),
                    Expanded(child: Text('${v['try']}', style: const TextStyle(fontWeight: FontWeight.w700))),
                  ]),
                ),
            ]),
          ),
        ],
        if (listOf('paragraphs').isNotEmpty) ...[
          const SizedBox(height: 10),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Paragraph analysis', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              for (final p in listOf('paragraphs')) Padding(padding: const EdgeInsets.only(top: 6), child: Text('¶${p['n']}  ${p['comment']}')),
            ]),
          ),
        ],
        if (r['improved_sample'] is String) ...[
          const SizedBox(height: 10),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Improved sample response', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(r['improved_sample'] as String, style: const TextStyle(height: 1.55)),
            ]),
          ),
        ],
      ],
      if (!widget.mockMode) ...[
        const SizedBox(height: 14),
        OutlinedButton(onPressed: () => setState(_loadMode), child: const Text('Start a new response')),
      ],
    ];
  }
}

/// Grouped bar chart for Task 1 prompts.
class BarChart extends StatelessWidget {
  const BarChart(this.data, {super.key});
  final ChartData data;
  static const colors = [AppColors.listening, AppColors.english, AppColors.chinese, AppColors.writing, AppColors.amber];

  @override
  Widget build(BuildContext context) {
    final mx = data.series.expand((s) => s.$2).fold<double>(1, math.max);
    final raw = mx / 4;
    final mag = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
    final step = [1.0, 2.0, 2.5, 5.0, 10.0].map((x) => x * mag).firstWhere((x) => x >= raw);
    final top = step * 4;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(data.title, style: const TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      SizedBox(
        height: 180,
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (var t = 4; t >= 0; t--) Text(_fmt(step * t), style: TextStyle(fontSize: 10.5, color: mutedText(context))),
            const SizedBox(height: 14),
          ]),
          const SizedBox(width: 6),
          Expanded(
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (var i = 0; i < data.labels.length; i++)
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Expanded(
                      child: Row(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.center, children: [
                        for (var j = 0; j < data.series.length; j++)
                          Flexible(
                            child: FractionallySizedBox(
                              heightFactor: (data.series[j].$2[i] / top).clamp(0.0, 1.0),
                              child: Tooltip(
                                message: '${data.series[j].$1} ${data.labels[i]}: ${_fmt(data.series[j].$2[i])}${data.unit}',
                                child: Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                                  constraints: const BoxConstraints(maxWidth: 22),
                                  decoration: BoxDecoration(color: colors[j % colors.length], borderRadius: const BorderRadius.vertical(top: Radius.circular(3))),
                                ),
                              ),
                            ),
                          ),
                      ]),
                    ),
                    const SizedBox(height: 2),
                    Text(data.labels[i], style: TextStyle(fontSize: 11, color: mutedText(context)), overflow: TextOverflow.ellipsis),
                  ]),
                ),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 8),
      Wrap(spacing: 12, runSpacing: 4, children: [
        for (var j = 0; j < data.series.length; j++)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(color: colors[j % colors.length], borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: 5),
            Text(data.series[j].$1, style: const TextStyle(fontSize: 12.5)),
          ]),
      ]),
    ]);
  }

  String _fmt(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
}
