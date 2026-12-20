import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/ielts.dart';
import '../../data/app_controller.dart';
import '../../data/content/chinese_content.dart';
import '../../data/models.dart';
import '../../data/stats.dart';
import '../../shared/widgets/common.dart';
import '../home/home_screen.dart';

class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});
  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  Lang _lang = Lang.en;

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(appProvider).data;
    final st = Stats(d);
    final now = DateTime.now();
    final days = [for (var i = 6; i >= 0; i--) now.subtract(Duration(days: i))];
    final week = st.lastDays(7, _lang);
    final weeks = [for (var w = 3; w >= 0; w--) [for (var i = 0; i < 7; i++) st.minutesOn(now.subtract(Duration(days: w * 7 + i)), _lang)].fold(0, (a, b) => a + b)];
    final goal = _lang == Lang.en ? d.profile.enMinutes : d.profile.zhMinutes;
    final skills = _lang == Lang.en
        ? const ['speaking', 'listening', 'reading', 'writing', 'grammar', 'vocabulary']
        : const ['speaking', 'listening', 'reading', 'pinyin', 'vocabulary', 'characters', 'grammar'];
    final log = d.of(_lang).log;

    final ieltsNow = d.ielts.official.isNotEmpty
        ? (d.ielts.official.last, ScoreSource.official)
        : null;
    final writing = st.writingBand(), speaking = st.speakingBand();

    return Scaffold(
      appBar: AppBar(title: const Text('Progress')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
        SegmentedButton<Lang>(
          segments: const [ButtonSegment(value: Lang.en, label: Text('English')), ButtonSegment(value: Lang.zh, label: Text('Chinese'))],
          selected: {_lang},
          onSelectionChanged: (s) => setState(() => _lang = s.first),
        ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: AppCard(
              onTap: () => context.push(_lang == Lang.en ? '/ielts' : '/hsk'),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_lang == Lang.en ? 'IELTS' : 'HSK', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    if (_lang == Lang.en) ...[
                      Text(
                        ieltsNow != null
                            ? '${overallBand(ieltsNow.$1.l, ieltsNow.$1.r, ieltsNow.$1.w, ieltsNow.$1.s).toStringAsFixed(1)} / ${d.profile.ieltsTarget.toStringAsFixed(1)}'
                            : '— / ${d.profile.ieltsTarget.toStringAsFixed(1)}',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                      Text(ieltsNow != null ? 'Latest official' : 'Target', style: TextStyle(fontSize: 12, color: mutedText(context))),
                    ] else ...[
                      Text('Level ${d.hsk.target}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                      Text('In progress', style: TextStyle(fontSize: 12, color: mutedText(context))),
                    ],
                  ]),
                ),
                ProgressRing(
                  size: 54,
                  value: _lang == Lang.en
                      ? ((speaking ?? writing ?? 0) / d.profile.ieltsTarget)
                      : st.known(Lang.zh) / chineseWords.length,
                  color: _lang == Lang.en ? AppColors.english : AppColors.amber,
                ),
              ]),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Row(children: [
                  Icon(Icons.local_fire_department_rounded, color: AppColors.amber),
                  SizedBox(width: 4),
                  Flexible(child: Text('Learning Streak', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13))),
                ]),
                Text('${st.streak()} days', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                Text('Longest: ${st.longestStreak()}', style: TextStyle(fontSize: 12, color: mutedText(context))),
              ]),
            ),
          ),
        ]),
        SectionTitle('Weekly Activity', trailing: 'goal $goal min/day'),
        AppCard(child: WeekBars(values: week, labels: [for (final d in days) weekdayShort(d)], goal: goal)),
        const SectionTitle('Last 4 weeks'),
        AppCard(
          child: Column(children: [
            for (var i = 0; i < 4; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(children: [
                  SizedBox(width: 92, child: Text(i == 3 ? 'This week' : '${3 - i} wk ago', style: TextStyle(color: mutedText(context)))),
                  Expanded(child: LinearBar(value: weeks[i] / [...weeks, 1].reduce((a, b) => a > b ? a : b), color: _lang == Lang.en ? AppColors.english : AppColors.chinese)),
                  SizedBox(width: 64, child: Text('${weeks[i]} min', textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700))),
                ]),
              ),
          ]),
        ),
        const SectionTitle('Skills'),
        AppCard(
          child: Column(children: [
            for (final s in skills)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(children: [
                  Icon(skillIcon(s), color: skillColor(s), size: 22),
                  const SizedBox(width: 10),
                  Expanded(child: Text(s == 'pinyin' ? 'Pinyin and tones' : s[0].toUpperCase() + s.substring(1), style: const TextStyle(fontWeight: FontWeight.w600))),
                  ..._skillFigures(st, s),
                ]),
              ),
            const Divider(),
            Wrap(spacing: 10, runSpacing: 6, children: const [
              SourceBadge(ScoreSource.objective),
              SourceBadge(ScoreSource.aiEstimate),
              SourceBadge(ScoreSource.official),
            ]),
          ]),
        ),
        if (_lang == Lang.en) ...[
          const SectionTitle('IELTS estimates'),
          AppCard(
            child: Column(children: [
              _kv('Writing (Task 2 counts double)', writing?.toStringAsFixed(1) ?? '—', ScoreSource.aiEstimate),
              _kv('Speaking (last 3 sessions)', speaking?.toStringAsFixed(1) ?? '—', ScoreSource.aiEstimate),
              _kv('Reading practice', st.percent(Lang.en, 'reading') == null ? '—' : '${st.percent(Lang.en, 'reading')}%', ScoreSource.objective),
              _kv('Listening practice', st.percent(Lang.en, 'listening') == null ? '—' : '${st.percent(Lang.en, 'listening')}%', ScoreSource.objective),
            ]),
          ),
        ] else ...[
          const SectionTitle('Vocabulary and characters'),
          AppCard(
            child: Column(children: [
              _kv('Words studied', '${st.studied(Lang.zh)} of ${chineseWords.length}', null),
              _kv('Words known', '${st.known(Lang.zh)}', null),
              _kv('Characters written', '${{for (final e in d.zh.log.where((e) => e.skill == 'characters')) e.label}.length}', null),
              _kv('Tone recognition', st.percent(Lang.zh, 'pinyin') == null ? '—' : '${st.percent(Lang.zh, 'pinyin')}%', ScoreSource.objective),
            ]),
          ),
        ],
        const SectionTitle('Personal weaknesses'),
        AppCard(
          child: st.topWeak(_lang).isEmpty
              ? Text('Recurring mistakes from your AI feedback will be listed here.', style: TextStyle(color: mutedText(context)))
              : Column(children: [for (final w in st.topWeak(_lang)) _kv(w.key, '${w.value}×', null)]),
        ),
        const SectionTitle('Learning history'),
        AppCard(
          child: log.isEmpty
              ? Text('Complete an activity to start your history.', style: TextStyle(color: mutedText(context)))
              : Column(children: [
                  for (final e in log.reversed.take(20))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(children: [
                        Expanded(child: Text('${shortDate(e.time)} · ${e.label}', overflow: TextOverflow.ellipsis)),
                        Text('${e.minutes} min', style: TextStyle(color: mutedText(context))),
                        if (e.score != null) ...[
                          const SizedBox(width: 8),
                          Text(e.source == ScoreSource.aiEstimate ? e.score!.toStringAsFixed(1) : '${e.score!.round()}/${e.max?.round()}',
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(width: 4),
                          SourceBadge(e.source!, short: true),
                        ],
                      ]),
                    ),
                ]),
        ),
      ]),
    );
  }

  List<Widget> _skillFigures(Stats st, String skill) {
    final n = st.d.of(_lang).log.where((e) => e.skill == skill).length;
    final pct = st.percent(_lang, skill);
    final ai = st.latestAi(_lang, skill);
    return [
      Text(n == 0 ? 'Not started' : '$n done', style: TextStyle(color: mutedText(context), fontSize: 13)),
      if (pct != null) ...[const SizedBox(width: 8), Text('$pct%', style: const TextStyle(fontWeight: FontWeight.w700)), const SizedBox(width: 4), const SourceBadge(ScoreSource.objective, short: true)],
      if (ai != null) ...[const SizedBox(width: 8), Text(ai.toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.w700)), const SizedBox(width: 4), const SourceBadge(ScoreSource.aiEstimate, short: true)],
    ];
  }

  Widget _kv(String k, String v, ScoreSource? src) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Expanded(child: Text(k)),
          Text(v, style: const TextStyle(fontWeight: FontWeight.w700)),
          if (src != null && v != '—') ...[const SizedBox(width: 6), SourceBadge(src, short: true)],
        ]),
      );
}
