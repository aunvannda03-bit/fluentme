import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/content/grammar_test.dart';
import '../../data/models.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/premium.dart';

/// Grammar test: 50 questions, 10 per page, scored out of 100.
class GrammarTestScreen extends ConsumerStatefulWidget {
  const GrammarTestScreen({super.key});
  @override
  ConsumerState<GrammarTestScreen> createState() => _GrammarTestScreenState();
}

class _GrammarTestScreenState extends ConsumerState<GrammarTestScreen> {
  static const _perPage = 10;
  late List<GQ> _qs;
  final Map<int, int> _a = {};
  int _page = 0;
  bool _submitted = false;
  DateTime _start = DateTime.now();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _shuffle();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _shuffle() {
    _qs = [...grammarTest]..shuffle(Random());
    _a.clear();
    _page = 0;
    _submitted = false;
    _start = DateTime.now();
  }

  int get _pages => (_qs.length / _perPage).ceil();
  int get _correct => [for (var i = 0; i < _qs.length; i++) if (_a[i] == _qs[i].answer) i].length;
  int get _score => (100 * _correct / _qs.length).round();

  void _goPage(int p) {
    setState(() => _page = p);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _submit() {
    setState(() {
      _submitted = true;
      _page = 0;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    final ctrl = ref.read(appProvider.notifier);
    ctrl.completeActivity(lang: Lang.en, skill: 'grammar', label: 'Grammar test (50 questions)', start: _start, score: _correct.toDouble(), max: _qs.length.toDouble(), source: ScoreSource.objective);
    final weak = <String, int>{};
    for (var i = 0; i < _qs.length; i++) {
      if (_a[i] != _qs[i].answer) weak[_qs[i].topic] = (weak[_qs[i].topic] ?? 0) + 1;
    }
    ctrl.noteWeaknesses(Lang.en, [for (final e in weak.entries) if (e.value >= 2) 'grammar: ${e.key.toLowerCase()}']);
    final best = int.tryParse(ctrl.data.drafts['grammar.best'] ?? '') ?? 0;
    if (_score > best) ctrl.setDraft('grammar.best', '$_score');
  }

  @override
  Widget build(BuildContext context) {
    final answered = _a.length;
    final first = _page * _perPage;
    final last = min(first + _perPage, _qs.length);
    final best = ref.watch(appProvider.select((s) => s.data.drafts['grammar.best']));
    final byTopic = <String, (int, int)>{};
    for (var i = 0; i < _qs.length; i++) {
      final (c, t) = byTopic[_qs[i].topic] ?? (0, 0);
      byTopic[_qs[i].topic] = (c + (_a[i] == _qs[i].answer ? 1 : 0), t + 1);
    }
    return PrimaryScrollController(
        controller: _scroll,
        child: PremiumPage(
          title: 'Grammar Test',
          subtitle: _submitted ? 'Your result' : '${_qs.length} questions · $_perPage per page · score out of 100',
          header: Row(children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(value: answered / _qs.length, minHeight: 10, backgroundColor: Colors.white24, color: const Color(0xFF34C46E)),
              ),
            ),
            const SizedBox(width: 10),
            Text('$answered/${_qs.length}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            const SizedBox(width: 8),
          ]),
          children: [
            if (_submitted) ...[
              AppCard(
                gradient: Premium.gradient,
                child: Column(children: [
                  Text('$_score / 100', style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w800)),
                  Text('$_correct of ${_qs.length} correct${best == null ? '' : ' · best $best/100'}', style: const TextStyle(color: Colors.white70)),
                ]),
              ),
              const SectionTitle('By topic'),
              AppCard(
                child: Column(children: [
                  for (final e in byTopic.entries)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(children: [
                        SizedBox(width: 150, child: Text(e.key, style: const TextStyle(fontWeight: FontWeight.w600))),
                        Expanded(child: LinearBar(value: e.value.$1 / e.value.$2, color: e.value.$1 == e.value.$2 ? AppColors.success : AppColors.blue)),
                        SizedBox(width: 44, child: Text('${e.value.$1}/${e.value.$2}', textAlign: TextAlign.right)),
                      ]),
                    ),
                ]),
              ),
              const SizedBox(height: 10),
              Text('Review each page below: correct answers are green, with explanations.', style: TextStyle(color: mutedText(context), fontSize: 13)),
            ],
            const SizedBox(height: 10),
            _pager(),
            const SizedBox(height: 6),
            for (var i = first; i < last; i++) _question(i),
            _pager(),
            const SizedBox(height: 10),
            if (!_submitted)
              GradientButton(
                label: answered < _qs.length ? 'Submit ($answered/${_qs.length} answered)' : 'Submit and see score',
                icon: Icons.fact_check_rounded,
                onPressed: answered == 0 ? null : _submit,
              )
            else
              Row(children: [
                Expanded(child: OutlinedButton.icon(onPressed: () => setState(_shuffle), icon: const Icon(Icons.replay_rounded), label: const Text('New attempt'))),
                const SizedBox(width: 10),
                Expanded(child: FilledButton.icon(onPressed: () => context.push('/practice/en-grammar'), icon: const Icon(Icons.auto_awesome_rounded), label: const Text('AI practice'))),
              ]),
          ],
        ),
    );
  }

  Widget _pager() => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(onPressed: _page > 0 ? () => _goPage(_page - 1) : null, icon: const Icon(Icons.chevron_left_rounded)),
        for (var p = 0; p < _pages; p++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: ChoiceChip(
              label: Text('${p * _perPage + 1}–${min((p + 1) * _perPage, _qs.length)}'),
              selected: p == _page,
              showCheckmark: false,
              visualDensity: VisualDensity.compact,
              onSelected: (_) => _goPage(p),
            ),
          ),
        IconButton(onPressed: _page < _pages - 1 ? () => _goPage(_page + 1) : null, icon: const Icon(Icons.chevron_right_rounded)),
      ]);

  Widget _question(int i) {
    final q = _qs[i];
    final picked = _a[i];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('${i + 1}.', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.blue)),
            const SizedBox(width: 6),
            TagPill(q.topic, filled: false),
          ]),
          const SizedBox(height: 6),
          Text(q.q, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.35)),
          const SizedBox(height: 4),
          for (var o = 0; o < q.options.length; o++)
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: _submitted ? null : () => setState(() => _a[i] = o),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
                child: Row(children: [
                  Icon(
                    _submitted && o == q.answer
                        ? Icons.check_circle_rounded
                        : (picked == o ? (_submitted ? Icons.cancel_rounded : Icons.radio_button_checked_rounded) : Icons.radio_button_off_rounded),
                    size: 21,
                    color: _submitted && o == q.answer ? AppColors.success : (_submitted && picked == o ? AppColors.error : AppColors.blue),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(q.options[o], style: const TextStyle(fontSize: 15))),
                ]),
              ),
            ),
          if (_submitted)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(picked == null ? 'Not answered. ${q.explain}' : q.explain, style: TextStyle(fontSize: 13, color: mutedText(context), height: 1.35)),
            ),
        ]),
      ),
    );
  }
}
