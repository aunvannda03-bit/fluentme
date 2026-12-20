import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/ielts.dart';
import '../../data/app_controller.dart';
import '../../data/models.dart';
import '../../data/stats.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/premium.dart';
import '../home/home_screen.dart';
import 'mock_test_screen.dart';

final _bands = [for (var i = 2; i <= 18; i++) i / 2];

class IeltsDashboardScreen extends ConsumerWidget {
  const IeltsDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(appProvider).data;
    final st = Stats(d);
    final we = st.writingBand(), se = st.speakingBand();
    final rp = st.percent(Lang.en, 'reading'), lp = st.percent(Lang.en, 'listening');
    final target = d.profile.ieltsTarget;
    final mock = d.ielts.mocks.isEmpty ? null : d.ielts.mocks.last;
    final practiceCount = d.en.log.where((e) => const {'reading', 'listening', 'writing', 'speaking'}.contains(e.skill)).length;

    Widget estimate(String skill, String value, ScoreSource? src, String note) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(skillIcon(skill), color: skillColor(skill)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(skill[0].toUpperCase() + skill.substring(1), style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(note, style: TextStyle(fontSize: 12.5, color: mutedText(context))),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              if (src != null && value != '—') SourceBadge(src, short: true),
            ]),
          ]),
        );

    final estParts = [if (we != null) 'Writing ${we.toStringAsFixed(1)}', if (se != null) 'Speaking ${se.toStringAsFixed(1)}'];
    final estProgress = [?we, ?se].isEmpty ? 0.0 : [?we, ?se].reduce((a, b) => a + b) / [?we, ?se].length / target;
    Widget skillTile(String skill, String label, String sub, Color bg, String route) => Material(
          color: bg.withValues(alpha: isDark(context) ? 0.22 : 0.16),
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => context.push(route),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(skillIcon(skill), color: bg, size: 34),
                const SizedBox(height: 6),
                Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(sub, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: mutedText(context))),
                ),
              ]),
            ),
          ),
        );

    return PremiumPage(
      title: 'IELTS Preparation',
      header: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF0A2463).withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
        ),
        child: Column(children: [
          Row(children: [
            const Icon(Icons.track_changes_rounded, color: Color(0xFFFF5A5F), size: 56),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Your Target Band', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                Text(target.toStringAsFixed(1), style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w800, height: 1.05)),
                Text(estParts.isEmpty ? 'Current estimate: complete Writing or Speaking practice' : 'Current AI estimate: ${estParts.join(' · ')}',
                    style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
              ]),
            ),
            PopupMenuButton<double>(
              tooltip: 'Change target',
              icon: const Icon(Icons.edit_rounded, color: Colors.white),
              itemBuilder: (_) => [for (final b in _bands) PopupMenuItem(value: b, child: Text(b.toStringAsFixed(1)))],
              onSelected: (v) => ref.read(appProvider.notifier).updateProfile((p) => p.ieltsTarget = v),
            ),
          ]),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 10,
              child: Stack(children: [
                const DecoratedBox(decoration: BoxDecoration(color: Colors.white24), child: SizedBox.expand()),
                FractionallySizedBox(
                  widthFactor: estProgress.clamp(0.0, 1.0),
                  child: const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF34C46E), Color(0xFFF5C518)]))),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 6),
          Text('$practiceCount practice activities · AI estimates are not official IELTS scores',
              style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
        ]),
      ),
      children: [
        const Text('Four Skills', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.2,
          children: [
            skillTile('listening', 'Listening', '4 parts · 40 Qs · 30 min', AppColors.listening, '/ielts/exam/listening'),
            skillTile('reading', 'Reading', '3 passages · 40 Qs · 60 min', AppColors.english, '/ielts/exam/reading'),
            skillTile('writing', 'Writing', 'Task 1 (20 min) · Task 2 (40 min)', AppColors.writing, '/ielts/writing'),
            skillTile('speaking', 'Speaking', 'Parts 1–3 · 11–14 min', AppColors.amber, '/ielts/speaking'),
          ],
        ),
        const SectionTitle('IELTS Tools'),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Column(children: [
            AreaRow(icon: Icons.assignment_rounded, color: AppColors.chinese, title: 'Full Mock Examination', subtitle: 'All four skills in one sitting', onTap: () => context.push('/ielts/mock')),
            AreaRow(icon: Icons.headphones_rounded, color: AppColors.listening, title: 'Quick listening practice', subtitle: 'One short recording with questions', onTap: () => context.push('/practice/en-listening')),
            AreaRow(icon: Icons.menu_book_rounded, color: AppColors.english, title: 'Quick reading practice', subtitle: 'One short passage with questions', onTap: () => context.push('/practice/en-reading')),
            AreaRow(icon: Icons.local_library_rounded, color: const Color(0xFF0E7C86), title: 'IELTS documents in the Library', subtitle: 'Reading, Writing, Speaking and Listening material', onTap: () => context.push('/library')),
            AreaRow(icon: Icons.record_voice_over_rounded, color: AppColors.blue, title: 'IELTS Academic Examiner', subtitle: 'Speaking practice with an AI examiner', onTap: () => context.push('/fluency?topic=ielts')),
            AreaRow(icon: Icons.public_rounded, color: AppColors.listening, title: 'International affairs themes', subtitle: 'Research Lab reading and policy writing', onTap: () => context.push('/diplomacy/lab')),
            AreaRow(icon: Icons.rule_rounded, color: AppColors.writing, title: 'Grammar from your mistakes', subtitle: '10 to 50 questions · score out of 100', onTap: () => context.push('/grammar/mistakes')),
          ]),
        ),
        const SectionTitle('Current estimates'),
        AppCard(
          child: Column(children: [
            estimate('listening', lp == null ? '—' : '$lp%', ScoreSource.objective, 'Average of recent practice sets (not converted to a band)'),
            estimate('reading', rp == null ? '—' : '$rp%', ScoreSource.objective, 'Average of recent practice sets (not converted to a band)'),
            estimate(
              'writing',
              we?.toStringAsFixed(1) ?? (d.ielts.task1 != null || d.ielts.task2 != null ? 'T1 ${d.ielts.task1?.toStringAsFixed(1) ?? '—'} · T2 ${d.ielts.task2?.toStringAsFixed(1) ?? '—'}' : '—'),
              ScoreSource.aiEstimate,
              we == null ? 'Complete Task 1 and Task 2 for a Writing estimate (Task 2 counts double)' : 'Task 2 counts twice as much as Task 1',
            ),
            estimate('speaking', se?.toStringAsFixed(1) ?? '—', ScoreSource.aiEstimate, 'Average of your last 3 sessions; pronunciation not assessed'),
            const Divider(),
            Text('FluentMe is not an official IELTS test centre. AI estimates are guidance only.', style: TextStyle(fontSize: 12.5, color: mutedText(context))),
          ]),
        ),
        if (mock != null) ...[
          SectionTitle('Latest mock test', trailing: shortDate(mock.date)),
          MockScoreRow(mock),
        ],
        const SectionTitle('Weakness analysis'),
        AppCard(
          child: st.topWeak(Lang.en).isEmpty
              ? Text('Patterns from your corrections will appear here.', style: TextStyle(color: mutedText(context)))
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (final w in st.topWeak(Lang.en))
                    Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [Expanded(child: Text(w.key)), Text('${w.value}×', style: const TextStyle(fontWeight: FontWeight.w700))])),
                  TextButton(onPressed: () => context.push('/grammar/mistakes'), child: const Text('Drill these')),
                ]),
        ),
        const SectionTitle('Official results'),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Add results from real IELTS tests to track them alongside your practice.', style: TextStyle(color: mutedText(context))),
            for (final o in d.ielts.official)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Overall ${overallBand(o.l, o.r, o.w, o.s).toStringAsFixed(1)}  ·  ${o.date}'),
                subtitle: Text('L ${o.l} · R ${o.r} · W ${o.w} · S ${o.s}'),
                trailing: const SourceBadge(ScoreSource.official, short: true),
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(onPressed: () => _addOfficial(context, ref), icon: const Icon(Icons.add), label: const Text('Add an official result')),
          ]),
        ),
      ],
    );
  }

  Future<void> _addOfficial(BuildContext context, WidgetRef ref) async {
    final scores = {'Listening': 6.5, 'Reading': 6.5, 'Writing': 6.5, 'Speaking': 6.5};
    DateTime date = DateTime.now();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: const Text('Official IELTS result'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (final k in scores.keys)
                Row(children: [
                  Expanded(child: Text(k)),
                  DropdownButton<double>(
                    value: scores[k],
                    items: [for (final b in [for (var i = 0; i <= 18; i++) i / 2]) DropdownMenuItem(value: b, child: Text(b.toStringAsFixed(1)))],
                    onChanged: (v) => set(() => scores[k] = v ?? 0),
                  ),
                ]),
              Row(children: [
                Expanded(child: Text('Test date: ${dateKey(date)}')),
                TextButton(
                  onPressed: () async {
                    final p = await showDatePicker(context: c, firstDate: DateTime(2000), lastDate: DateTime.now(), initialDate: date);
                    if (p != null) set(() => date = p);
                  },
                  child: const Text('Change'),
                ),
              ]),
              Text('Overall: ${overallBand(scores['Listening']!, scores['Reading']!, scores['Writing']!, scores['Speaking']!).toStringAsFixed(1)}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (ok == true) {
      ref.read(appProvider.notifier).addOfficialIelts(OfficialIelts(
            date: dateKey(date),
            l: scores['Listening']!,
            r: scores['Reading']!,
            w: scores['Writing']!,
            s: scores['Speaking']!,
          ));
    }
  }
}
