import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/models.dart';
import '../../data/stats.dart';
import '../../shared/widgets/art.dart';
import '../../shared/widgets/common.dart';
import 'flashcards_card.dart';
import '../chinese/course_card.dart';

class ChineseAcademyScreen extends ConsumerWidget {
  const ChineseAcademyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(appProvider).data;
    final st = Stats(d);
    final done = st.doneToday();
    final next = st.plan().where((e) => e.$1.lang == Lang.zh && !done.contains(e.$1.key)).firstOrNull;
    final tiles = [
      (Icons.mic_rounded, 'Speaking', const Color(0xFFE8505B), '/chat/zh'),
      (Icons.headphones_rounded, 'Listening', AppColors.listening, '/practice/zh-listening'),
      (Icons.menu_book_rounded, 'Reading Comprehension', AppColors.reading, '/practice/zh-reading'),
      (Icons.edit_rounded, 'Writing Practice', AppColors.vocabulary, '/chinese/characters'),
      (Icons.graphic_eq_rounded, 'Pinyin Trainer', AppColors.chinese, '/chinese/pinyin'),
      (Icons.abc_rounded, 'Mandarin Basics', const Color(0xFF0FA3B1), '/chinese/basics'),
      (Icons.rule_rounded, 'Grammar', AppColors.blue, '/practice/zh-grammar'),
      (Icons.workspace_premium_rounded, 'HSK Preparation', AppColors.navyLight, '/hsk'),
    ];
    return Scaffold(
      body: ListView(padding: EdgeInsets.zero, children: [
        SceneHeader(
          scene: const Scene(SceneKind.pagoda),
          title: 'Mandarin Chinese',
          subtitle: 'From Beginner to HSK 3.0',
          badge: const FlagBadge(FlagKind.china, size: 34),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const CourseCard(),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.45,
              children: [
                for (final (icon, label, color, route) in tiles.take(4))
                  SkillTile(icon: icon, label: label, color: color, big: true, onTap: () => context.push(route)),
              ],
            ),
            const SizedBox(height: 10),
            FlashcardsCard(lang: Lang.zh, studied: st.studied(Lang.zh), known: st.known(Lang.zh), custom: d.zh.custom.length),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.0,
              children: [
                for (final (icon, label, color, route) in tiles.skip(4))
                  SkillTile(icon: icon, label: label, color: color, onTap: () => context.push(route)),
              ],
            ),
            const SizedBox(height: 14),
            AppCard(
              color: AppColors.amber.withValues(alpha: 0.12),
              onTap: () => context.push(next?.$1.route ?? '/flashcards/zh'),
              child: Row(children: [
                const Icon(Icons.lightbulb_rounded, color: AppColors.amber, size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text("Today's Chinese Lesson", style: TextStyle(fontWeight: FontWeight.w800)),
                    Text(
                      next == null ? 'All Chinese plan items are done. Review flashcards for extra practice.' : '${next.$1.label}: ${next.$1.subtitle} · ${next.$2} min',
                      style: TextStyle(color: mutedText(context), fontSize: 13.5),
                    ),
                  ]),
                ),
                const Icon(Icons.chevron_right),
              ]),
            ),
            const SizedBox(height: 14),
            Text('${st.studied(Lang.zh)} words studied · ${st.known(Lang.zh)} known · today ${st.minutesToday(Lang.zh)} of ${d.profile.zhMinutes} min',
                textAlign: TextAlign.center, style: TextStyle(color: mutedText(context))),
          ]),
        ),
      ]),
    );
  }
}
