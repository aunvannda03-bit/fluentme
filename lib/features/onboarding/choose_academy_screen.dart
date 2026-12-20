import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../shared/widgets/art.dart';
import '../../shared/widgets/common.dart';

class AcademyCard extends StatelessWidget {
  const AcademyCard({super.key, required this.english, required this.onTap, this.height = 170, this.footer, this.compact = false});
  final bool english;
  final bool compact;
  final VoidCallback onTap;
  final double height;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Material(
            child: InkWell(
              onTap: onTap,
              child: Stack(fit: StackFit.expand, children: [
                Scene(english ? SceneKind.london : SceneKind.pagoda),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      Colors.white.withValues(alpha: 0.88),
                      Colors.white.withValues(alpha: 0.0),
                    ], stops: const [0.3, 0.75]),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (compact) ...[
                      FlagBadge(english ? FlagKind.uk : FlagKind.china, size: 34),
                      const SizedBox(height: 6),
                      Text(english ? 'English' : 'Chinese',
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.navy)),
                      Text(english ? 'IELTS Academic' : 'HSK 3.0',
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5, color: AppColors.navy, fontWeight: FontWeight.w500)),
                    ] else
                      Row(children: [
                        FlagBadge(english ? FlagKind.uk : FlagKind.china, size: 52),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(english ? 'English' : 'Chinese',
                                maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.navy)),
                            Text(english ? 'Fluency + IELTS' : 'Mandarin + HSK',
                                maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 15, color: AppColors.navy, fontWeight: FontWeight.w500)),
                          ]),
                        ),
                      ]),
                    const Spacer(),
                    ?footer,
                  ]),
                ),
              ]),
            ),
          ),
        ),
      );
}

class ChooseAcademyScreen extends ConsumerWidget {
  const ChooseAcademyScreen({super.key});

  void _finish(BuildContext context, WidgetRef ref, String? academy) {
    ref.read(appProvider.notifier).updateProfile((p) => p.onboarded = true);
    context.go('/home');
    if (academy != null) context.push(academy);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 28, 20, 24), children: [
            const Text('Choose Your Academy',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('Select the language you want to learn first. You will study both every day.',
                textAlign: TextAlign.center, style: TextStyle(color: mutedText(context))),
            const SizedBox(height: 24),
            AcademyCard(english: true, height: 190, onTap: () => _finish(context, ref, '/english')),
            const SizedBox(height: 16),
            AcademyCard(english: false, height: 190, onTap: () => _finish(context, ref, '/chinese')),
            const SizedBox(height: 22),
            OutlinedButton(onPressed: () => _finish(context, ref, null), child: const Text('Go to my daily plan')),
          ]),
        ),
      );
}
