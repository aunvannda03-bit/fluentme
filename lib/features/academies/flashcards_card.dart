import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models.dart';

/// Vocabulary Flashcards entry inside each academy. English and Chinese
/// decks are separate.
class FlashcardsCard extends StatelessWidget {
  const FlashcardsCard({super.key, required this.lang, required this.studied, required this.known, required this.custom});
  final Lang lang;
  final int studied, known, custom;

  @override
  Widget build(BuildContext context) {
    final zh = lang == Lang.zh;
    final colors = zh ? const [Color(0xFFF26B3A), Color(0xFFD93A2B)] : const [Color(0xFF2F7BFF), Color(0xFF1450E0)];
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: colors.last.withValues(alpha: 0.3), blurRadius: 14, offset: const Offset(0, 6))],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => context.push('/flashcards/${zh ? 'zh' : 'en'}'),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              SizedBox(
                width: 56,
                height: 56,
                child: Stack(children: [
                  Positioned(left: 8, top: 0, child: _card(Colors.white.withValues(alpha: 0.45), '')),
                  Positioned(left: 0, top: 8, child: _card(Colors.white, zh ? '字' : 'Aa', color: colors.last)),
                ]),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(zh ? 'Chinese Vocabulary Flashcards' : 'English Vocabulary Flashcards',
                      style: const TextStyle(color: Colors.white, fontSize: 16.5, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text('$studied studied · $known known · $custom my words',
                      style: const TextStyle(color: Colors.white, fontSize: 12.5)),
                  const Text('Spaced repetition · search · add your own words', style: TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.white),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _card(Color bg, String text, {Color color = AppColors.navy}) => Container(
        width: 44,
        height: 48,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
        child: Center(child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 18))),
      );
}
