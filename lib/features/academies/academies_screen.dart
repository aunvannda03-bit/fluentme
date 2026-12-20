import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/widgets/art.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/premium.dart';

class AcademiesScreen extends StatelessWidget {
  const AcademiesScreen({super.key});

  @override
  Widget build(BuildContext context) => PremiumPage(
        title: 'Academies',
        subtitle: 'Choose your learning path',
        back: false,
        children: const [
          _AcademyPanel(
            english: true,
            title: 'English Academy',
            tagline: 'Fluency • IELTS • Professional English',
            route: '/english',
            items: [
              (Icons.record_voice_over_rounded, 'English Fluency', '/fluency'),
              (Icons.workspace_premium_rounded, 'IELTS Preparation', '/ielts'),
              (Icons.account_balance_rounded, 'Diplomatic & UN English', '/diplomacy'),
              (Icons.menu_book_rounded, 'Diplomatic Dictionary', '/diplomacy/vocab'),
              (Icons.travel_explore_rounded, 'Geopolitics & Trade', '/diplomacy/lab'),
              (Icons.style_rounded, 'Vocabulary Flashcards', '/flashcards/en'),
              (Icons.rule_rounded, 'Grammar (50-question test)', '/grammar'),
              (Icons.record_voice_over_rounded, 'Pronunciation', '/pronunciation'),
              (Icons.sports_esports_rounded, 'Games: Quiz & Hangman', '/games'),
            ],
          ),
          SizedBox(height: 16),
          _LibraryPanel(),
          SizedBox(height: 16),
          _AcademyPanel(
            english: false,
            title: 'Chinese Academy',
            tagline: 'Mandarin • HSK 3.0',
            route: '/chinese',
            items: [
              (Icons.school_rounded, 'Chinese from Zero (5 stages)', '/chinese/course'),
              (Icons.graphic_eq_rounded, 'Pinyin & Pronunciation', '/chinese/pinyin'),
              (Icons.mic_rounded, 'Speaking & Listening', '/chat/zh'),
              (Icons.menu_book_rounded, 'Reading & Writing', '/practice/zh-reading'),
              (Icons.style_rounded, 'Vocabulary Flashcards', '/flashcards/zh'),
              (Icons.brush_rounded, 'Characters', '/chinese/characters'),
              (Icons.workspace_premium_rounded, 'HSK Preparation', '/hsk'),
            ],
          ),
        ],
      );
}

class _AcademyPanel extends StatelessWidget {
  const _AcademyPanel({required this.english, required this.title, required this.tagline, required this.route, required this.items});
  final bool english;
  final String title;
  final String tagline;
  final String route;
  final List<(IconData, String, String)> items;

  @override
  Widget build(BuildContext context) {
    final dark = isDark(context);
    final accent = english ? AppColors.blue : AppColors.chinese;
    final bg = english
        ? (dark ? const [Color(0xFF16305F), Color(0xFF142039)] : const [Color(0xFFE6F0FF), Colors.white])
        : (dark ? const [Color(0xFF4A2A1C), Color(0xFF142039)] : const [Color(0xFFFFE9D6), Colors.white]);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: bg, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: const Color(0xFF0E2A5E).withValues(alpha: 0.08), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        Positioned(
          right: -10,
          bottom: 0,
          top: 70,
          width: 130,
          child: Opacity(
            opacity: dark ? 0.35 : 0.55,
            child: ShaderMask(
              shaderCallback: (r) => const LinearGradient(colors: [Colors.transparent, Colors.black], begin: Alignment.centerLeft, end: Alignment.center).createShader(r),
              blendMode: BlendMode.dstIn,
              child: Scene(english ? SceneKind.london : SceneKind.pagoda),
            ),
          ),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          InkWell(
            onTap: () => context.push(route),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 12, 8),
              child: Row(children: [
                FlagBadge(english ? FlagKind.uk : FlagKind.china, size: 52),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                    Text(tagline, style: TextStyle(fontSize: 12.5, color: accent, fontWeight: FontWeight.w600)),
                  ]),
                ),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: dark ? Colors.white12 : Colors.white, boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)]),
                  child: Icon(Icons.chevron_right_rounded, color: accent),
                ),
              ]),
            ),
          ),
          for (final (icon, label, r) in items)
            InkWell(
              onTap: () => context.push(r),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 9, 96, 9),
                child: Row(children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                    child: Icon(icon, color: Colors.white, size: 15),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500))),
                ]),
              ),
            ),
          const SizedBox(height: 10),
        ]),
      ]),
    );
  }
}

class _LibraryPanel extends StatelessWidget {
  const _LibraryPanel();
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF0E7C86), Color(0xFF0B4F7A)], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [BoxShadow(color: const Color(0xFF0E2A5E).withValues(alpha: 0.12), blurRadius: 16, offset: const Offset(0, 6))],
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () => context.push('/library'),
            child: const Padding(
              padding: EdgeInsets.all(18),
              child: Row(children: [
                Icon(Icons.local_library_rounded, color: Colors.white, size: 44),
                SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Library Resources', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                    SizedBox(height: 2),
                    Text('Real documents turned into lessons: notes verbales, press conferences, speeches and more',
                        style: TextStyle(color: Colors.white, fontSize: 13, height: 1.3)),
                  ]),
                ),
                Icon(Icons.chevron_right_rounded, color: Colors.white),
              ]),
            ),
          ),
        ),
      );
}
