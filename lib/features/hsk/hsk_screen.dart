import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/dates.dart';
import '../../data/app_controller.dart';
import '../../data/models.dart';
import '../../data/stats.dart';
import '../../shared/widgets/common.dart';

/// HSK 3.0 pathway. Official requirements per level are not bundled, so the
/// app shows no figures it cannot verify; the syllabus structure (nine levels
/// in three bands) is shown, with practice questions labelled as unofficial.
class HskScreen extends ConsumerWidget {
  const HskScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(appProvider).data;
    final st = Stats(d);
    final chars = {for (final e in d.zh.log.where((e) => e.skill == 'characters')) e.label}.length;
    return Scaffold(
      appBar: AppBar(title: const Text('HSK 3.0 Centre')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
        AppCard(
          gradient: const LinearGradient(colors: [Color(0xFFE2481A), Color(0xFFA5280A)]),
          child: Row(children: [
            ProgressRing(
              value: st.known(Lang.zh) / 64,
              size: 76,
              color: AppColors.amber,
              child: Text('HSK\n${d.hsk.target}', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Your HSK pathway', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                Text('${st.studied(Lang.zh)} words studied · ${st.known(Lang.zh)} known · $chars characters written',
                    style: const TextStyle(color: Colors.white70)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Row(children: [
            const Expanded(child: Text('My target level', style: TextStyle(fontWeight: FontWeight.w700))),
            DropdownButton<int>(
              value: d.hsk.target,
              items: [for (var l = 1; l <= 9; l++) DropdownMenuItem(value: l, child: Text('HSK $l'))],
              onChanged: (v) => ref.read(appProvider.notifier).setHskTarget(v ?? 1),
            ),
          ]),
        ),
        for (final (band, levels) in const [('Elementary', [1, 2, 3]), ('Intermediate', [4, 5, 6]), ('Advanced', [7, 8, 9])]) ...[
          SectionTitle(band),
          Row(children: [
            for (final l in levels)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: AppCard(
                    onTap: () => context.push('/practice/hsk-$l'),
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
                    color: l == d.hsk.target ? AppColors.chinese.withValues(alpha: 0.12) : null,
                    child: Column(children: [
                      Text('Level $l', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      Text('Practice', style: TextStyle(fontSize: 12.5, color: mutedText(context))),
                    ]),
                  ),
                ),
              ),
          ]),
        ],
        const SectionTitle('Study for HSK'),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Column(children: [
            AreaRow(icon: Icons.style_rounded, color: AppColors.english, title: 'Vocabulary flashcards', onTap: () => context.push('/flashcards/zh')),
            AreaRow(icon: Icons.brush_rounded, color: AppColors.chinese, title: 'Characters and stroke order', onTap: () => context.push('/chinese/characters')),
            AreaRow(icon: Icons.headphones_rounded, color: AppColors.listening, title: 'Listening', onTap: () => context.push('/practice/zh-listening')),
            AreaRow(icon: Icons.menu_book_rounded, color: AppColors.reading, title: 'Reading', onTap: () => context.push('/practice/zh-reading')),
            AreaRow(icon: Icons.rule_rounded, color: AppColors.blue, title: 'Grammar', onTap: () => context.push('/practice/zh-grammar')),
          ]),
        ),
        const SectionTitle('About the syllabus'),
        AppCard(
          child: Text(
            'FluentMe follows the HSK 3.0 structure of nine levels in three bands. Official requirements for each level '
            '(word lists, character counts, test format) are not included in this version, so no unverified numbers are shown. '
            'Practice questions are original and AI-generated, not official HSK questions. Any HSK 2.0 material added later will be labelled separately.',
            style: TextStyle(color: mutedText(context)),
          ),
        ),
        const SectionTitle('Official results'),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (d.hsk.official.isEmpty) Text('Add results from real HSK tests to track them here.', style: TextStyle(color: mutedText(context))),
            for (final o in d.hsk.official)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('HSK ${o.level}: ${o.score}'),
                subtitle: Text(o.date),
                trailing: const SourceBadge(ScoreSource.official, short: true),
              ),
            OutlinedButton.icon(onPressed: () => _add(context, ref), icon: const Icon(Icons.add), label: const Text('Add an official result')),
          ]),
        ),
      ]),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    var level = 1;
    final score = TextEditingController();
    var date = DateTime.now();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: const Text('Official HSK result'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              const Expanded(child: Text('Level')),
              DropdownButton<int>(value: level, items: [for (var l = 1; l <= 9; l++) DropdownMenuItem(value: l, child: Text('HSK $l'))], onChanged: (v) => set(() => level = v ?? 1)),
            ]),
            TextField(controller: score, keyboardType: TextInputType.number, maxLength: 6, decoration: const InputDecoration(labelText: 'Total score')),
            Row(children: [
              Expanded(child: Text('Date: ${dateKey(date)}')),
              TextButton(
                onPressed: () async {
                  final p = await showDatePicker(context: c, firstDate: DateTime(2000), lastDate: DateTime.now(), initialDate: date);
                  if (p != null) set(() => date = p);
                },
                child: const Text('Change'),
              ),
            ]),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (ok == true && score.text.trim().isNotEmpty) {
      ref.read(appProvider.notifier).addOfficialHsk(OfficialHsk(level: level, score: score.text.trim(), date: dateKey(date)));
    }
    score.dispose();
  }
}
