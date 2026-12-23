import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/routing/app_router.dart';
import 'core/services/account.dart';
import 'core/services/notifications.dart';
import 'core/services/voice_services.dart';
import 'core/theme/app_theme.dart';
import 'data/app_controller.dart';
import 'shared/widgets/intro_animation.dart';

final scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

class FluentMeApp extends ConsumerWidget {
  const FluentMeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final mode = ref.watch(appProvider.select((s) => s.data.profile.darkMode));
    ref.watch(summarySyncProvider);
    ref.watch(backupSyncProvider);
    ref.watch(notifySyncProvider);
    ref.read(naturalVoiceProvider).fast = ref.watch(appProvider.select((s) => voiceStyle(s.data) == 'fast'));

    // Smooth sign-in: when a learner signs in (password or Google), adopt
    // their name, skip onboarding if needed and go straight to Home.
    ref.listen<AsyncValue<User?>>(authUserProvider, (prev, next) {
      final before = prev?.value, user = next.value;
      if (user == null || before?.id == user.id) return;
      final meta = user.userMetadata ?? const {};
      final name = '${meta['display_name'] ?? meta['full_name'] ?? meta['name'] ?? ''}'.trim();
      ref.read(appProvider.notifier).updateProfile((p) {
        if (p.name.isEmpty && name.isNotEmpty) p.name = name.length > 40 ? name.substring(0, 40) : name;
        p.onboarded = true;
      });
      final config = router.routerDelegate.currentConfiguration;
      final locations = {config.uri.path, for (final m in config.matches) m.matchedLocation};
      if (locations.any(const {'/sign-in', '/splash', '/onboarding', '/choose'}.contains)) router.go('/home');
      if (before == null) {
        scaffoldMessengerKey.currentState?.showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Welcome${name.isEmpty ? '' : ', ${name.split(' ').first}'}! You are signed in.'),
        ));
      }
    });

    return MaterialApp.router(
      title: 'FluentMe',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: scaffoldMessengerKey,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: switch (mode) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      },
      routerConfig: router,
      builder: (context, child) => IntroOverlay(child: child ?? const SizedBox.shrink()),
    );
  }
}
