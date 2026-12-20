import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/services/ai_service.dart';
import '../../core/services/backend.dart';
import '../../core/services/voice_services.dart';
import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/models.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/premium.dart';

/// Raw score → band, using the commonly published IELTS conversion tables.
/// Official conversions vary slightly by test version, so this is an estimate.
double bandFromRaw(int raw, {required bool listening}) {
  final table = listening
      ? const [(39, 9.0), (37, 8.5), (35, 8.0), (32, 7.5), (30, 7.0), (26, 6.5), (23, 6.0), (18, 5.5), (16, 5.0), (13, 4.5), (11, 4.0), (8, 3.5), (6, 3.0), (4, 2.5)]
      : const [(39, 9.0), (37, 8.5), (35, 8.0), (33, 7.5), (30, 7.0), (27, 6.5), (23, 6.0), (19, 5.5), (15, 5.0), (13, 4.5), (10, 4.0), (8, 3.5), (6, 3.0), (4, 2.5)];
  for (final (min, band) in table) {
    if (raw >= min) return band;
  }
  return raw > 0 ? 2.0 : 0;
}

String _norm(String s) => s.toLowerCase().replaceAll(RegExp(r"[^a-z0-9£$%.\s-]"), '').replaceAll(RegExp(r'\s+'), ' ').trim();

/// Whether a typed or chosen answer matches the key.
bool answerMatches(String given, String answer, List<String> accept) {
  final g = _norm(given);
  if (g.isEmpty) return false;
  for (final a in [answer, ...accept]) {
    final k = _norm(a);
    if (k.isEmpty) continue;
    if (g == k) return true;
    // "the market" vs "market"
    if (g.replaceFirst(RegExp(r'^(the|a|an) '), '') == k.replaceFirst(RegExp(r'^(the|a|an) '), '')) return true;
  }
  return false;
}

class ExamQ {
  ExamQ(this.number, this.type, this.q, this.options, this.answer, this.accept);
  final int number;
  final String type;
  final String q;
  final List<String> options;
  final String answer;
  final List<String> accept;
}

class ExamGroup {
  ExamGroup(this.type, this.instructions, this.questions);
  final String type;
  final String instructions;
  final List<ExamQ> questions;
}

class ExamSection {
  ExamSection({required this.title, required this.body, required this.groups, this.context = '', this.script = const []});
  final String title;
  final String body;
  final String context;
  final List<(String, String)> script;
  final List<ExamGroup> groups;
  List<ExamQ> get questions => [for (final g in groups) ...g.questions];
}

ExamSection parseSection(Map<String, dynamic> j, int startNumber, {required bool listening}) {
  var n = startNumber;
  final groups = <ExamGroup>[];
  for (final g in (j['groups'] as List? ?? const [])) {
    if (g is! Map) continue;
    final type = '${g['type'] ?? 'completion'}';
    final qs = <ExamQ>[];
    for (final q in (g['questions'] as List? ?? const [])) {
      if (q is! Map) continue;
      qs.add(ExamQ(
        n++,
        type,
        '${q['q'] ?? ''}',
        [for (final o in (q['options'] as List? ?? const [])) '$o'],
        '${q['answer'] ?? ''}',
        [for (final a in (q['accept'] as List? ?? const [])) '$a'],
      ));
    }
    groups.add(ExamGroup(type, '${g['instructions'] ?? ''}', qs));
  }
  return ExamSection(
    title: '${j['title'] ?? ''}',
    body: '${j['passage'] ?? ''}',
    context: '${j['context'] ?? ''}',
    script: [
      for (final l in (j['script'] as List? ?? const []))
        if (l is Map) ('${l['speaker'] ?? 'A'}', '${l['text'] ?? ''}'),
    ],
    groups: groups,
  );
}

/// Full IELTS Academic Reading (3 passages, 40 questions, 60 minutes) or
/// Listening (4 parts, 40 questions, about 30 minutes, played once).
class IeltsExamScreen extends ConsumerStatefulWidget {
  const IeltsExamScreen({super.key, required this.skill});
  final String skill;
  @override
  ConsumerState<IeltsExamScreen> createState() => _IeltsExamScreenState();
}

enum _Stage { intro, loading, test, result }

class _IeltsExamScreenState extends ConsumerState<IeltsExamScreen> {
  bool get _listening => widget.skill == 'listening';
  int get _parts => _listening ? 4 : 3;
  int get _minutes => _listening ? 30 : 60;

  _Stage _stage = _Stage.intro;
  final List<ExamSection> _sections = [];
  String _loadMsg = '';
  int _tab = 0;
  final Map<int, String> _ans = {};
  final Map<int, TextEditingController> _boxes = {};
  Timer? _timer;
  int _left = 0;
  bool _practice = false;
  final Set<int> _played = {};
  bool _playing = false;
  bool _stop = false;
  DateTime _start = DateTime.now();
  late final TtsService _tts;

  @override
  void initState() {
    super.initState();
    _tts = ref.read(ttsProvider);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _stop = true;
    _tts.stop();
    for (final c in _boxes.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _build() async {
    setState(() {
      _stage = _Stage.loading;
      _sections.clear();
      _ans.clear();
      _played.clear();
      _tab = 0;
    });
    final ai = ref.read(aiServiceProvider);
    final ctrl = ref.read(appProvider.notifier);
    final avoid = ctrl.data.seen['ielts.exam.topics'] ?? const [];
    final refs = await _styleReferences();
    var next = 1;
    try {
      for (var p = 1; p <= _parts; p++) {
        if (!mounted) return;
        setState(() => _loadMsg = 'Preparing ${_listening ? 'Part' : 'Passage'} $p of $_parts… (about 30 seconds each)');
        final expected = _listening ? 10 : (p == 3 ? 14 : 13);
        final r = await ai.run(
          _listening ? AiTask.ieltsListeningPart : AiTask.ieltsReadingSection,
          {
            if (_listening) 'part': p else 'section': p,
            if (!_listening) 'avoid': [...avoid.reversed.take(10)],
            if (refs.isNotEmpty) 'style_reference': refs[Random().nextInt(refs.length)],
          },
          validate: (j) => parseSection(j, 1, listening: _listening).questions.length == expected,
        );
        final s = parseSection(r, next, listening: _listening);
        next += s.questions.length;
        _sections.add(s);
        if (!_listening && r['topic'] is String) ctrl.markSeen('ielts.exam.topics', ['${r['topic']}']);
      }
    } on AiException catch (e) {
      if (!mounted) return;
      setState(() => _stage = _Stage.intro);
      showMessage(context, e.message);
      return;
    }
    if (!mounted) return;
    _start = DateTime.now();
    _left = _minutes * 60;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _left--);
      if (_left <= 0) {
        t.cancel();
        _finish(auto: true);
      }
    });
    setState(() => _stage = _Stage.test);
  }

  /// Excerpts from IELTS tests the administrator published in the Library
  /// (same skill), used only as a format and difficulty reference.
  Future<List<String>> _styleReferences() async {
    if (!Backend.signedIn) return const [];
    try {
      final rows = await Supabase.instance.client
          .from('library_items')
          .select('content_text')
          .eq('category', 'ielts')
          .eq('subcategory', widget.skill)
          .eq('published', true)
          .eq('status', 'ready')
          .limit(10);
      final r = Random();
      return [
        for (final row in rows)
          if ('${row['content_text'] ?? ''}'.length > 400)
            () {
              final t = '${row['content_text']}';
              final start = t.length > 2500 ? r.nextInt(t.length - 2500) : 0;
              return t.substring(start, min(t.length, start + 2500));
            }(),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> _play(int i) async {
    final s = _sections[i];
    if (_playing || (!_practice && _played.contains(i))) return;
    setState(() {
      _playing = true;
      _played.add(i);
    });
    final p = ref.read(appProvider).data.profile;
    final ok = await _tts.speakDialogue(s.script, Lang.en, rate: min(p.speechRate, 1.0), accent: 'en-GB', cancelled: () => _stop);
    if (!mounted) return;
    setState(() => _playing = false);
    if (!ok) showVoiceHelp(context, Lang.en);
  }

  int get _total => _sections.fold(0, (a, s) => a + s.questions.length);
  int get _raw => [
        for (final s in _sections)
          for (final q in s.questions)
            if (answerMatches(_ans[q.number] ?? '', q.answer, q.accept)) q.number,
      ].length;

  Future<void> _finish({bool auto = false}) async {
    if (!auto) {
      final unanswered = _total - _ans.values.where((v) => v.trim().isNotEmpty).length;
      final ok = await showDialog<bool>(
        context: context,
        builder: (d) => AlertDialog(
          title: const Text('Finish the test?'),
          content: Text(unanswered > 0 ? 'You have $unanswered unanswered questions.' : 'All questions are answered.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Keep going')),
            FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Submit')),
          ],
        ),
      );
      if (ok != true) return;
    }
    _timer?.cancel();
    _stop = true;
    await _tts.stop();
    if (!mounted) return;
    setState(() => _stage = _Stage.result);
    ref.read(appProvider.notifier).completeActivity(
          lang: Lang.en,
          skill: widget.skill,
          label: 'IELTS ${_listening ? 'Listening' : 'Reading'} full test',
          start: _start,
          score: _raw.toDouble(),
          max: _total.toDouble(),
          source: ScoreSource.objective,
        );
  }

  @override
  Widget build(BuildContext context) => switch (_stage) {
        _Stage.intro => _intro(),
        _Stage.loading => PremiumPage(title: _title, children: [LoadingRow(_loadMsg)]),
        _Stage.test => _test(),
        _Stage.result => _result(),
      };

  String get _title => 'IELTS ${_listening ? 'Listening' : 'Reading'} Test';

  Widget _intro() {
    final ai = ref.watch(aiServiceProvider);
    final rules = _listening
        ? const [
            ('4 parts · 40 questions', 'Part 1 everyday conversation, Part 2 everyday monologue, Part 3 academic discussion, Part 4 academic lecture.'),
            ('About 30 minutes', 'You answer while you listen. The timer covers the whole test.'),
            ('Each recording is played ONCE', 'Read the questions before you press play, as in the real test.'),
            ('Spelling counts', 'Follow the word limit, e.g. "NO MORE THAN TWO WORDS AND/OR A NUMBER".'),
          ]
        : const [
            ('3 passages · 40 questions', 'Passages get longer and harder. 13 + 13 + 14 questions.'),
            ('60 minutes', 'No extra time to transfer answers. About 20 minutes per passage.'),
            ('Question types', 'TRUE/FALSE/NOT GIVEN, YES/NO/NOT GIVEN, multiple choice, matching information and sentence or summary completion.'),
            ('Spelling counts', 'Copy words exactly from the passage and follow the word limit.'),
          ];
    return PremiumPage(
      title: _title,
      subtitle: 'Academic · exam format',
      children: [
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final (h, t) in rules)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(h, style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text(t, style: TextStyle(color: mutedText(context), height: 1.35)),
                    ]),
                  ),
                ]),
              ),
          ]),
        ),
        if (_listening) ...[
          const SizedBox(height: 10),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            child: SwitchListTile(
              value: _practice,
              onChanged: (v) => setState(() => _practice = v),
              title: const Text('Practice mode'),
              subtitle: const Text('Allow replaying recordings (not allowed in the real test)'),
            ),
          ),
        ],
        const SizedBox(height: 14),
        if (!ai.available)
          AiUnavailableCard(ai.unavailableReason ?? '')
        else
          GradientButton(label: 'Start the test', icon: Icons.play_arrow_rounded, onPressed: _build),
        const SizedBox(height: 8),
        Text(
          'Test material is written by AI in the IELTS format for practice. Your band is estimated from your raw score with commonly published conversion tables; it is not an official IELTS score.'
          '${_listening ? ' Recordings use your phone\'s British English voice.' : ''}',
          style: TextStyle(fontSize: 12, color: mutedText(context)),
        ),
      ],
    );
  }

  Widget _test() {
    final s = _sections[_tab];
    final answered = _ans.values.where((v) => v.trim().isNotEmpty).length;
    final mm = (_left ~/ 60).toString().padLeft(2, '0'), ss = (_left % 60).toString().padLeft(2, '0');
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _finish();
      },
      child: PremiumPage(
        title: _title,
        back: false,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 4),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: _left < 300 ? AppColors.error : Colors.white24, borderRadius: BorderRadius.circular(16)),
            child: Text('$mm:$ss', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          ),
        ],
        header: Row(children: [
          for (var i = 0; i < _sections.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _tab = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    gradient: i == _tab ? Premium.button : null,
                    color: i == _tab ? null : Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text('${_listening ? 'Part' : 'Passage'} ${i + 1}',
                      textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                ),
              ),
            ),
        ]),
        bottom: Row(children: [
          Expanded(child: OutlinedButton(onPressed: _sheet, child: Text('Answers $answered/$_total'))),
          const SizedBox(width: 10),
          Expanded(child: FilledButton(onPressed: () => _finish(), child: const Text('Finish test'))),
        ]),
        children: [
          if (_listening) ...[
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('Part ${_tab + 1}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                if (s.context.isNotEmpty) Text(s.context, style: TextStyle(color: mutedText(context))),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: _playing || (!_practice && _played.contains(_tab)) ? null : () => _play(_tab),
                  icon: Icon(_playing ? Icons.graphic_eq_rounded : Icons.play_arrow_rounded),
                  label: Text(_playing ? 'Playing…' : (_played.contains(_tab) ? (_practice ? 'Play again' : 'Played (once only)') : 'Play recording')),
                ),
              ]),
            ),
          ] else ...[
            Text('READING PASSAGE ${_tab + 1}', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.blue, letterSpacing: 1)),
            Text('You should spend about 20 minutes on Questions ${s.questions.first.number}–${s.questions.last.number}.', style: TextStyle(color: mutedText(context), fontSize: 13)),
            const SizedBox(height: 8),
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                SelectableText(s.body, style: const TextStyle(fontSize: 15.5, height: 1.6)),
              ]),
            ),
          ],
          for (final g in s.groups) ..._group(g),
          const SizedBox(height: 8),
          if (_tab < _sections.length - 1)
            OutlinedButton.icon(onPressed: () => setState(() => _tab++), icon: const Icon(Icons.arrow_forward_rounded), label: Text('Go to ${_listening ? 'Part' : 'Passage'} ${_tab + 2}')),
        ],
      ),
    );
  }

  List<Widget> _group(ExamGroup g, {bool review = false}) {
    final qs = g.questions;
    if (qs.isEmpty) return const [];
    return [
      const SizedBox(height: 14),
      Text('Questions ${qs.first.number}–${qs.last.number}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      if (g.instructions.isNotEmpty) Text(g.instructions, style: TextStyle(color: mutedText(context), fontStyle: FontStyle.italic, height: 1.35)),
      const SizedBox(height: 6),
      for (final q in qs) _question(q, review),
    ];
  }

  Widget _question(ExamQ q, bool review) {
    final given = _ans[q.number] ?? '';
    final ok = answerMatches(given, q.answer, q.accept);
    Widget head = Text.rich(TextSpan(children: [
      TextSpan(text: '${q.number}  ', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.blue)),
      TextSpan(text: q.q),
    ]), style: const TextStyle(fontSize: 15, height: 1.35));
    Widget input;
    final choices = switch (q.type) {
      'tfng' => const ['TRUE', 'FALSE', 'NOT GIVEN'],
      'ynng' => const ['YES', 'NO', 'NOT GIVEN'],
      'mcq' => [for (var i = 0; i < q.options.length; i++) String.fromCharCode(65 + i)],
      'matching' => const ['A', 'B', 'C', 'D', 'E', 'F'],
      _ => const <String>[],
    };
    if (choices.isNotEmpty) {
      input = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (q.type == 'mcq')
          for (var i = 0; i < q.options.length; i++)
            Padding(padding: const EdgeInsets.only(top: 2), child: Text('${String.fromCharCode(65 + i)}   ${q.options[i]}', style: const TextStyle(height: 1.35))),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final c in choices)
            ChoiceChip(
              label: Text(c),
              selected: given == c,
              onSelected: review ? null : (_) => setState(() => _ans[q.number] = c),
            ),
        ]),
      ]);
    } else {
      final box = _boxes.putIfAbsent(q.number, () => TextEditingController(text: given));
      input = TextField(
        controller: box,
        enabled: !review,
        onChanged: (v) => _ans[q.number] = v,
        onEditingComplete: () => setState(() {}),
        decoration: const InputDecoration(isDense: true, hintText: 'Your answer'),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          head,
          const SizedBox(height: 6),
          input,
          if (review)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                ok ? '✓ Correct' : '✗ Answer: ${q.answer}${q.accept.isEmpty ? '' : ' (also: ${q.accept.join(', ')})'}${given.isEmpty ? '' : ' · yours: $given'}',
                style: TextStyle(fontWeight: FontWeight.w700, color: ok ? AppColors.success : AppColors.error),
              ),
            ),
        ]),
      ),
    );
  }

  void _sheet() => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (c) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Answer sheet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final (i, s) in _sections.indexed)
                  for (final q in s.questions)
                    InkWell(
                      onTap: () {
                        Navigator.pop(c);
                        setState(() => _tab = i);
                      },
                      child: Container(
                        width: 40,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: (_ans[q.number] ?? '').trim().isNotEmpty ? AppColors.blue : Colors.transparent,
                          border: Border.all(color: AppColors.blue),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text('${q.number}', style: TextStyle(fontWeight: FontWeight.w700, color: (_ans[q.number] ?? '').trim().isNotEmpty ? Colors.white : AppColors.blue)),
                      ),
                    ),
              ]),
            ]),
          ),
        ),
      );

  Widget _result() {
    final raw = _raw, total = _total;
    final band = total == 40 ? bandFromRaw(raw, listening: _listening) : null;
    return PremiumPage(
      title: '$_title · Results',
      children: [
        AppCard(
          gradient: Premium.gradient,
          child: Column(children: [
            Text('$raw / $total', style: const TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.w800)),
            const Text('correct answers', style: TextStyle(color: Colors.white70)),
            if (band != null) ...[
              const SizedBox(height: 10),
              Text('Estimated band ${band.toStringAsFixed(1)}', style: const TextStyle(color: AppColors.amber, fontSize: 22, fontWeight: FontWeight.w800)),
            ],
          ]),
        ),
        const SizedBox(height: 6),
        const Align(alignment: Alignment.centerLeft, child: SourceBadge(ScoreSource.objective)),
        Text('The raw score is counted objectively. The band is estimated from commonly published conversion tables and is not an official IELTS result.',
            style: TextStyle(fontSize: 12, color: mutedText(context))),
        for (final (i, s) in _sections.indexed) ...[
          const SizedBox(height: 14),
          Text('${_listening ? 'Part' : 'Passage'} ${i + 1}: ${s.title}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          if (_listening && s.script.isNotEmpty)
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text('Transcript', style: TextStyle(fontWeight: FontWeight.w700)),
                children: [for (final (sp, t) in s.script) Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('$sp: $t')))],
              ),
            ),
          for (final g in s.groups) ..._group(g, review: true),
        ],
        const SizedBox(height: 12),
        GradientButton(label: 'Take another test', icon: Icons.replay_rounded, onPressed: () => setState(() => _stage = _Stage.intro)),
      ],
    );
  }
}
