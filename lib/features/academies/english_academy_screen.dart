import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/models.dart';
import '../../data/stats.dart';
import '../../shared/widgets/art.dart';
import '../../shared/widgets/common.dart';
import '../home/home_screen.dart';
import 'flashcards_card.dart';

class EnglishAcademyScreen extends ConsumerWidget {
  const EnglishAcademyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(appProvider).data;
    final st = Stats(d);
    final areas = [
      ('English Fluency', 'speaking', 'Topics for life, career, IELTS and diplomacy', '/fluency'),
      ('Diplomatic English', 'writing', 'UN terms, geopolitics, trade, negotiation, policy briefs', '/diplomacy'),
      ('IELTS Speaking', 'speaking', 'Parts 1, 2 and 3 with new questions', '/ielts/speaking'),
      ('Listening', 'listening', 'British conversations and questions', '/practice/en-listening'),
      ('Reading', 'reading', 'Academic passages', '/practice/en-reading'),
      ('Writing', 'writing', 'Journal, IELTS Task 1 and Task 2', '/ielts/writing'),
      ('Grammar Test', 'grammar', '50 questions · 10 per page · score out of 100', '/grammar'),
      ('Grammar from your mistakes', 'grammar', '10 to 50 AI questions on your weak areas', '/grammar/mistakes'),
      ('Pronunciation', 'speaking', 'British sounds, stress and intonation · read-aloud test with AI coaching', '/pronunciation'),
      ('Learn & Play', 'vocabulary', 'Quiz and Hangman: vocabulary, diplomacy and general knowledge', '/games'),
    ];
    return Scaffold(
      body: ListView(padding: EdgeInsets.zero, children: [
        SceneHeader(
          scene: const Scene(SceneKind.london),
          title: 'English Mastery',
          subtitle: 'Fluency • IELTS Preparation',
          badge: const FlagBadge(FlagKind.uk, size: 34),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            AppCard(
              onTap: () => context.push('/ielts'),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      const Text('IELTS Preparation', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(color: AppColors.chinese.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                        child: Text('Target: ${d.profile.ieltsTarget.toStringAsFixed(1)}',
                            style: const TextStyle(color: AppColors.chinese, fontWeight: FontWeight.w700, fontSize: 12.5)),
                      ),
                    ]),
                    const SizedBox(height: 4),
                    Text('Practise all 4 skills with AI assessment and a mock test.', style: TextStyle(color: mutedText(context))),
                  ]),
                ),
                const Icon(Icons.chevron_right),
              ]),
            ),
            const SizedBox(height: 12),
            FlashcardsCard(lang: Lang.en, studied: st.studied(Lang.en), known: st.known(Lang.en), custom: d.en.custom.length),
            const SectionTitle('Other Learning Areas'),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Column(children: [
                for (final (t, skill, sub, route) in areas)
                  AreaRow(icon: skillIcon(skill), color: skillColor(skill), title: t, subtitle: sub, onTap: () => context.push(route)),
              ]),
            ),
            const SizedBox(height: 14),
            Text("Today: ${st.minutesToday(Lang.en)} of ${d.profile.enMinutes} English minutes · level ${d.profile.enLevel}",
                textAlign: TextAlign.center, style: TextStyle(color: mutedText(context))),
          ]),
        ),
      ]),
    );
  }
}
