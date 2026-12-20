import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/art.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Scene(
          SceneKind.globe,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(children: [
                const Spacer(flex: 2),
                const LogoMark(size: 120, withBackground: false),
                const SizedBox(height: 8),
                const Wordmark(size: 46, light: true),
                const SizedBox(height: 14),
                const Text(
                  'Learn languages.\nBuild fluency. Achieve your goals.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 17, height: 1.4, fontWeight: FontWeight.w500),
                ),
                const Spacer(flex: 3),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.amber, foregroundColor: AppColors.navy),
                    onPressed: () => context.go('/onboarding'),
                    child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text('Get Started'),
                      SizedBox(width: 8),
                      Icon(Icons.arrow_forward_rounded),
                    ]),
                  ),
                ),
                const SizedBox(height: 10),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: Colors.white, minimumSize: const Size(120, 48)),
                  onPressed: () {
                    if (AppConfig.backendConfigured) {
                      context.push('/sign-in');
                    } else {
                      showDialog<void>(
                        context: context,
                        builder: (c) => AlertDialog(
                          title: const Text('Accounts not set up yet'),
                          content: const Text(
                              'This build of FluentMe is not connected to a server, so there is nothing to sign in to. '
                              'Tap Get Started: your progress is saved on this phone.'),
                          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
                        ),
                      );
                    }
                  },
                  child: const Text('Sign In', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(height: 16),
              ]),
            ),
          ),
        ),
      );
}
