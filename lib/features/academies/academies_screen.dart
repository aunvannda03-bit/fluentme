import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/widgets/common.dart';
import '../home/home_screen.dart';
import '../onboarding/choose_academy_screen.dart';

class AcademiesScreen extends StatelessWidget {
  const AcademiesScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Academies')),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
          AcademyCard(
            english: true,
            onTap: () => context.push('/english'),
            footer: const Text('British English · IELTS Academic', style: TextStyle(color: AppColors.navy, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 10),
          _grid(context, const [
            ('English Fluency', 'speaking', '/chat/en'),
            ('IELTS Preparation', 'writing', '/ielts'),
            ('Speaking', 'speaking', '/ielts/speaking'),
            ('Listening', 'listening', '/practice/en-listening'),
            ('Reading', 'reading', '/practice/en-reading'),
            ('Writing', 'writing', '/ielts/writing'),
            ('Grammar', 'grammar', '/practice/en-grammar'),
            ('Vocabulary', 'vocabulary', '/flashcards/en'),
            ('English News', 'reading', '/practice/en-news'),
          ]),
          const SizedBox(height: 20),
          AcademyCard(
            english: false,
            onTap: () => context.push('/chinese'),
            footer: const Text('Mandarin Chinese · HSK 3.0', style: TextStyle(color: AppColors.navy, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 10),
          _grid(context, const [
            ('Mandarin Basics', 'pinyin', '/chinese/basics'),
            ('Pinyin and Pronunciation', 'pinyin', '/chinese/pinyin'),
            ('Speaking', 'speaking', '/chat/zh'),
            ('Listening', 'listening', '/practice/zh-listening'),
            ('Reading', 'reading', '/practice/zh-reading'),
            ('Writing', 'characters', '/chinese/characters'),
            ('Vocabulary', 'vocabulary', '/flashcards/zh'),
            ('Chinese Characters', 'characters', '/chinese/characters'),
            ('Grammar', 'grammar', '/practice/zh-grammar'),
            ('HSK Preparation', 'reading', '/hsk'),
          ]),
        ]),
      );

  Widget _grid(BuildContext context, List<(String, String, String)> items) => GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 0.95,
        children: [
          for (final (label, skill, route) in items)
            SkillTile(icon: skillIcon(skill), label: label, color: skillColor(skill), onTap: () => context.push(route)),
        ],
      );
}
