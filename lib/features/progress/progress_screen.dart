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
import '../../shared/widgets/premium.dart';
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
    final goal = _lang == Lang.en ? d.profile.enMinutes : d.profile.zhMinutes;
    final skills = _lang == Lang.en
        ? const ['speaking', 'listening', 'reading', 'writing', 'grammar', 'vocabulary']
        : const ['speaking', 'listening', 'reading', 'pinyin', 'vocabulary', 'characters', 'grammar'];
    final log = d.of(_lang).log;

    final ieltsNow = d.ielts.official.isNotEmpty
        ? (d.ielts.official.last, ScoreSource.official)
        : null;
    final writing = st.writingBand(), speaking = st.speakingBand();

    List<int> weekly(Lang l) => [for (var w = 3; w >= 0; w--) [for (var i = 0; i < 7; i++) st.minutesOn(now.subtract(Duration(days: w * 7 + i)), l)].fold(0, (a, b) => a + b)];
    Widget pill(Lang l, String label) => Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _lang = l),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                gradient: _lang == l ? Premium.button : null,
                color: _lang == l ? null : Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            ),
          ),
        );

    return PremiumPage(
      title: 'Progress',
      back: false,
      header: Row(children: [pill(Lang.en, 'English'), const SizedBox(width: 10), pill(Lang.zh, 'Chinese'), const SizedBox(width: 8)]),
      children: [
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
        const SectionTitle('Your progress (last 4 weeks)'),
        AppCard(child: _TrendChart(en: weekly(Lang.en), zh: weekly(Lang.zh))),
        SectionTitle('Weekly Activity', trailing: 'goal $goal min/day'),
        AppCard(child: WeekBars(values: week, labels: [for (final d in days) weekdayShort(d)], goal: goal)),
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
      ],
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

/// Two-line chart of weekly minutes for English and Chinese.
class _TrendChart extends StatelessWidget {
  const _TrendChart({required this.en, required this.zh});
  final List<int> en, zh;
  @override
  Widget build(BuildContext context) => Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          _legend(const Color(0xFF2F7BFF), 'English'),
          const SizedBox(width: 14),
          _legend(AppColors.amber, 'Chinese'),
        ]),
        const SizedBox(height: 8),
        SizedBox(height: 150, child: CustomPaint(painter: _TrendPainter(en, zh, mutedText(context)), child: const SizedBox.expand())),
        const SizedBox(height: 4),
        Row(children: [
          for (final l in const ['3 wk ago', '2 wk ago', 'Last wk', 'This wk']) Expanded(child: Text(l, textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: mutedText(context)))),
        ]),
      ]);

  Widget _legend(Color c, String t) => Row(children: [
        Container(width: 14, height: 3, color: c),
        const SizedBox(width: 4),
        Text(t, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      ]);
}

class _TrendPainter extends CustomPainter {
  _TrendPainter(this.en, this.zh, this.muted);
  final List<int> en, zh;
  final Color muted;
  @override
  void paint(Canvas canvas, Size size) {
    final mx = [...en, ...zh, 10].reduce((a, b) => a > b ? a : b).toDouble();
    final grid = Paint()
      ..color = muted.withValues(alpha: 0.2)
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    void line(List<int> v, Color c) {
      final pts = [for (var i = 0; i < v.length; i++) Offset(size.width * (i + 0.5) / v.length, size.height - size.height * v[i] / mx * 0.92)];
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (final p in pts.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, Paint()
        ..color = c
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round);
      for (final p in pts) {
        canvas.drawCircle(p, 5, Paint()..color = Colors.white);
        canvas.drawCircle(p, 4, Paint()..color = c);
      }
    }

    line(en, const Color(0xFF2F7BFF));
    line(zh, AppColors.amber);
  }

  @override
  bool shouldRepaint(covariant _TrendPainter old) => old.en != en || old.zh != zh;
}
