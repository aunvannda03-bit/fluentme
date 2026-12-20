import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/ai_service.dart';
import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/content/english_content.dart';
import '../../data/models.dart';
import '../../shared/widgets/common.dart';
import '../practice/practice_screen.dart';
import 'speaking_screen.dart';
import 'writing_screen.dart';

/// A FluentMe mock test: listening, reading, Writing Task 2 and speaking in
/// sequence. Listening and reading sections are short practice sets, so they
/// are reported as % correct rather than converted to IELTS bands.
class MockTestScreen extends ConsumerStatefulWidget {
  const MockTestScreen({super.key});
  @override
  ConsumerState<MockTestScreen> createState() => _MockTestScreenState();
}

class _MockTestScreenState extends ConsumerState<MockTestScreen> {
  int _step = 0;
  bool _sectionDone = false;
  int? _lPct, _rPct;
  double? _wBand, _sBand;
  final _strengths = <String>[], _weaknesses = <String>[];
  final _rnd = Random();
  late final _listening = englishListeningSets[_rnd.nextInt(englishListeningSets.length)];
  late final _reading = englishReadingSets[_rnd.nextInt(englishReadingSets.length)];
  DateTime _sectionStart = DateTime.now();
  MockResult? _saved;

  static const _titles = ['Mock test', 'Listening', 'Reading', 'Writing', 'Speaking', 'Results'];

  void _advance() => setState(() {
        _step++;
        _sectionDone = false;
        _sectionStart = DateTime.now();
        if (_step == 5) _saveResult();
      });

  void _saveResult() {
    _saved = MockResult(
      date: DateTime.now(),
      listeningPct: _lPct,
      readingPct: _rPct,
      writingBand: _wBand,
      speakingBand: _sBand,
      strengths: _strengths.take(4).toList(),
      weaknesses: _weaknesses.take(4).toList(),
    );
    ref.read(appProvider.notifier).addMockResult(_saved!);
  }

  void _objective(String skill, String planKey, int score, int max) {
    final pct = (100 * score / max).round();
    if (skill == 'listening') {
      _lPct = pct;
    } else {
      _rPct = pct;
    }
    ref.read(appProvider.notifier).completeActivity(
          planKey: planKey,
          lang: Lang.en,
          skill: skill,
          label: 'Mock test: $skill',
          start: _sectionStart,
          score: score.toDouble(),
          max: max.toDouble(),
          source: ScoreSource.objective,
        );
    setState(() => _sectionDone = true);
  }

  void _ai(double? band, List<String> s, List<String> w, bool writing) {
    if (writing) {
      _wBand = band;
    } else {
      _sBand = band;
    }
    _strengths.addAll(s);
    _weaknesses.addAll(w);
    setState(() => _sectionDone = true);
  }

  Future<bool> _confirmLeave() async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Leave the mock test?'),
          content: const Text('Sections you have finished are saved to your progress, but this mock test will not get a results report.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Stay')),
            TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Leave')),
          ],
        ),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    final inProgress = _step > 0 && _step < 5;
    return PopScope(
      canPop: !inProgress,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmLeave() && context.mounted) context.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_step == 0 || _step == 5 ? 'IELTS Mock Test' : 'Mock test · ${_titles[_step]}'),
          bottom: inProgress ? PreferredSize(preferredSize: const Size.fromHeight(6), child: LinearBar(value: _step / 4, height: 6)) : null,
        ),
        body: switch (_step) {
          0 => _intro(),
          1 => _section(PracticeView(set: _listening, maxPlays: 1, finishLabel: 'Submit listening', onFinished: (s, m) => _objective('listening', 'en-listening', s, m))),
          2 => _section(PracticeView(set: _reading, finishLabel: 'Submit reading', onFinished: (s, m) => _objective('reading', 'en-reading', s, m))),
          3 => Column(children: [
              Expanded(child: WritingView(mockMode: true, onFinished: (b, s, w) => _ai(b, s, w, true))),
              if (_sectionDone) _continueBar(),
            ]),
          4 => Column(children: [
              Expanded(child: SpeakingView(fullTestOnly: true, onFinished: (b, s, w) => _ai(b, s, w, false))),
              if (_sectionDone) _continueBar(),
            ]),
          _ => _results(),
        },
      ),
    );
  }

  Widget _continueBar() => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
          child: SizedBox(width: double.infinity, child: FilledButton(onPressed: _advance, child: Text(_step == 4 ? 'See results' : 'Continue to ${_titles[_step + 1]}'))),
        ),
      );

  Widget _section(Widget child) => ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
        child,
        if (_sectionDone) ...[const SizedBox(height: 12), FilledButton(onPressed: _advance, child: Text('Continue to ${_titles[_step + 1]}'))],
      ]);

  Widget _intro() {
    final ai = ref.watch(aiServiceProvider);
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Four sections, one sitting', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      Text('Allow about 70 minutes. Find a quiet place and use headphones for listening.', style: TextStyle(color: mutedText(context))),
      const SizedBox(height: 14),
      for (final (icon, title, sub) in const [
        (Icons.headphones_rounded, 'Listening', 'One conversation, played once · 5 questions'),
        (Icons.menu_book_rounded, 'Reading', 'One academic passage · 6 questions'),
        (Icons.edit_rounded, 'Writing', 'Task 2 essay · 40 minutes'),
        (Icons.mic_rounded, 'Speaking', 'Parts 1, 2 and 3 with the AI examiner'),
      ])
        Padding(padding: const EdgeInsets.only(bottom: 8), child: AppCard(child: Row(children: [Icon(icon, color: AppColors.blue), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontWeight: FontWeight.w700)), Text(sub, style: TextStyle(color: mutedText(context), fontSize: 13))]))]))),
      const SizedBox(height: 8),
      Text(
        'This is a shortened practice test written for FluentMe, not an official IELTS paper. Listening and reading are reported as % correct. '
        'Writing and speaking get AI band estimates, which are not official IELTS scores.',
        style: TextStyle(fontSize: 13, color: mutedText(context)),
      ),
      if (!ai.available) ...[const SizedBox(height: 12), AiUnavailableCard('${ai.unavailableReason} Without AI, writing and speaking are saved without band estimates.')],
      const SizedBox(height: 16),
      FilledButton(onPressed: _advance, child: const Text('Start mock test')),
    ]);
  }

  Widget _results() {
    final m = _saved;
    return ListView(padding: const EdgeInsets.all(16), children: [
      AppCard(
        child: Row(children: [
          const Icon(Icons.emoji_events_rounded, size: 72, color: AppColors.amber),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Mock test complete', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(color: AppColors.english.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)),
                child: const Text('Good job!', style: TextStyle(color: AppColors.english, fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 12),
      MockScoreRow(m),
      const SizedBox(height: 12),
      if ((m?.strengths ?? []).isNotEmpty)
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Your strengths', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            for (final s in m!.strengths) Padding(padding: const EdgeInsets.only(top: 6), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 20), const SizedBox(width: 8), Expanded(child: Text(s))])),
          ]),
        ),
      if ((m?.weaknesses ?? []).isNotEmpty) ...[
        const SizedBox(height: 10),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('To work on', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            for (final s in m!.weaknesses) Padding(padding: const EdgeInsets.only(top: 6), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.flag_rounded, color: AppColors.amber, size: 20), const SizedBox(width: 8), Expanded(child: Text(s))])),
          ]),
        ),
      ],
      const SizedBox(height: 12),
      Text(
        'No overall band is shown: an overall IELTS band needs full-length listening and reading tests. Band estimates for writing and speaking come from AI and are not official IELTS scores.',
        style: TextStyle(fontSize: 13, color: mutedText(context)),
      ),
      const SizedBox(height: 16),
      FilledButton(onPressed: () => context.pushReplacement('/ielts'), child: const Text('View detailed report')),
    ]);
  }
}

/// Four skill circles, as on the mockup's results screen.
class MockScoreRow extends StatelessWidget {
  const MockScoreRow(this.m, {super.key});
  final MockResult? m;
  @override
  Widget build(BuildContext context) {
    Widget circle(IconData icon, Color color, String value, String label, ScoreSource? src) => Expanded(
          child: Column(children: [
            ProgressRing(
              value: value == '—' ? 0 : 1,
              size: 62,
              color: color,
              child: Icon(icon, color: color),
            ),
            const SizedBox(height: 6),
            Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            Text(label, style: TextStyle(fontSize: 12, color: mutedText(context))),
            if (src != null && value != '—') Padding(padding: const EdgeInsets.only(top: 4), child: SourceBadge(src, short: true)),
          ]),
        );
    return AppCard(
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        circle(Icons.headphones_rounded, AppColors.listening, m?.listeningPct == null ? '—' : '${m!.listeningPct}%', 'Listening', ScoreSource.objective),
        circle(Icons.menu_book_rounded, AppColors.reading, m?.readingPct == null ? '—' : '${m!.readingPct}%', 'Reading', ScoreSource.objective),
        circle(Icons.edit_rounded, AppColors.writing, m?.writingBand?.toStringAsFixed(1) ?? '—', 'Writing', ScoreSource.aiEstimate),
        circle(Icons.mic_rounded, AppColors.speaking, m?.speakingBand?.toStringAsFixed(1) ?? '—', 'Speaking', ScoreSource.aiEstimate),
      ]),
    );
  }
}
