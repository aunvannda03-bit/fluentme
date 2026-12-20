import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
import '../../core/services/backend.dart';
import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../shared/widgets/common.dart';
import '../onboarding/onboarding_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late final _name = TextEditingController(text: ref.read(appProvider).data.profile.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _deleteAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete all your data?'),
        content: Text(
          'This permanently removes your progress, conversations, corrections and settings from this phone. It cannot be undone.'
          '${Backend.signedIn ? '\n\nTo delete your online account as well, use "Delete my account" below.' : ''}',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: AppColors.error), onPressed: () => Navigator.pop(c, true), child: const Text('Delete everything')),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(appProvider.notifier).deleteEverything();
    if (mounted) context.go('/splash');
  }

  Future<void> _deleteAccount() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete your account?'),
        content: const Text('Your FluentMe account and everything stored with it on the server will be permanently deleted. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: AppColors.error), onPressed: () => Navigator.pop(c, true), child: const Text('Delete account')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Supabase.instance.client.functions.invoke('delete-account', body: {'confirm': 'DELETE'});
      await Supabase.instance.client.auth.signOut();
      await ref.read(appProvider.notifier).deleteEverything();
      if (mounted) context.go('/splash');
    } catch (_) {
      if (mounted) showMessage(context, 'Account deletion failed. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(appProvider).data.profile;
    final ctrl = ref.read(appProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Personal information', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            TextField(
              controller: _name,
              maxLength: 40,
              decoration: const InputDecoration(labelText: 'Name'),
              onSubmitted: (v) => ctrl.updateProfile((x) => x.name = v.trim()),
              onTapOutside: (_) {
                FocusScope.of(context).unfocus();
                if (_name.text.trim() != p.name) ctrl.updateProfile((x) => x.name = _name.text.trim());
              },
            ),
          ]),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Learning preferences', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            const Text('English level', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            SegmentedButton<String>(
              segments: [for (final l in levelChoices) ButtonSegment(value: l, label: Text(l))],
              selected: {levelChoices.contains(p.enLevel) ? p.enLevel : 'B1–B2'},
              onSelectionChanged: (s) => ctrl.updateProfile((x) => x.enLevel = s.first),
            ),
            const SizedBox(height: 12),
            Row(children: [
              const Expanded(child: Text('IELTS target band', style: TextStyle(fontWeight: FontWeight.w600))),
              DropdownButton<double>(
                value: p.ieltsTarget,
                items: [for (var i = 2; i <= 18; i++) DropdownMenuItem(value: i / 2, child: Text((i / 2).toStringAsFixed(1)))],
                onChanged: (v) => ctrl.updateProfile((x) => x.ieltsTarget = v ?? x.ieltsTarget),
              ),
            ]),
            ListTile(contentPadding: EdgeInsets.zero, title: const Text('Chinese level'), subtitle: const Text('Complete beginner · HSK 3.0 pathway')),
          ]),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Daily learning goal', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            Text('${p.dailyGoal} minutes a day. FluentMe never raises it without asking you.', style: TextStyle(color: mutedText(context))),
            const SizedBox(height: 8),
            Text('English: ${p.enMinutes} min'),
            Slider(
              value: p.enMinutes.toDouble(),
              min: 0,
              max: 90,
              divisions: 18,
              activeColor: AppColors.english,
              onChanged: (v) {
                if (v + p.zhMinutes >= 10) ctrl.updateProfile((x) => x.enMinutes = v.round());
              },
            ),
            Text('Chinese: ${p.zhMinutes} min'),
            Slider(
              value: p.zhMinutes.toDouble(),
              min: 0,
              max: 90,
              divisions: 18,
              activeColor: AppColors.chinese,
              onChanged: (v) {
                if (v + p.enMinutes >= 10) ctrl.updateProfile((x) => x.zhMinutes = v.round());
              },
            ),
          ]),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Voice and display', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text('Show Chinese as', style: TextStyle(fontWeight: FontWeight.w600)),
            RadioGroup<String>(
              groupValue: p.zhDisplay,
              onChanged: (v) => ctrl.updateProfile((x) => x.zhDisplay = v ?? 'full'),
              child: const Column(children: [
                RadioListTile(value: 'full', title: Text('Characters + pinyin + English'), contentPadding: EdgeInsets.zero),
                RadioListTile(value: 'py', title: Text('Characters + pinyin'), contentPadding: EdgeInsets.zero),
                RadioListTile(value: 'hz', title: Text('Characters only'), contentPadding: EdgeInsets.zero),
              ]),
            ),
            Row(children: [
              const Expanded(child: Text('Speech speed', style: TextStyle(fontWeight: FontWeight.w600))),
              SegmentedButton<double>(
                segments: const [
                  ButtonSegment(value: 0.8, label: Text('Slower')),
                  ButtonSegment(value: 1.0, label: Text('Normal')),
                  ButtonSegment(value: 1.2, label: Text('Faster')),
                ],
                selected: {const [0.8, 1.0, 1.2].contains(p.speechRate) ? p.speechRate : 1.0},
                onSelectionChanged: (s) => ctrl.updateProfile((x) => x.speechRate = s.first),
              ),
            ]),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Read teacher replies aloud'),
              value: p.autoSpeak,
              onChanged: (v) => ctrl.updateProfile((x) => x.autoSpeak = v),
            ),
            Row(children: [
              const Expanded(child: Text('Theme', style: TextStyle(fontWeight: FontWeight.w600))),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'system', label: Text('Auto')),
                  ButtonSegment(value: 'light', label: Text('Light')),
                  ButtonSegment(value: 'dark', label: Text('Dark')),
                ],
                selected: {p.darkMode},
                onSelectionChanged: (s) => ctrl.updateProfile((x) => x.darkMode = s.first),
              ),
            ]),
            const SizedBox(height: 6),
            Text('Voices come from your phone. For the best British and Mandarin voices, install the "English (United Kingdom)" and "Chinese (China)" voice data in your phone\'s text-to-speech settings.',
                style: TextStyle(fontSize: 12.5, color: mutedText(context))),
          ]),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Account and AI usage', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            if (!AppConfig.backendConfigured)
              Text('This build is not connected to a FluentMe server. Your progress is saved on this phone, and AI teachers and AI feedback are turned off.',
                  style: TextStyle(color: mutedText(context)))
            else if (Backend.signedIn) ...[
              Text('Signed in as ${Backend.user?.email ?? 'learner'}. AI use is subject to a daily limit set on the server.', style: TextStyle(color: mutedText(context))),
              TextButton(
                onPressed: () async {
                  await Supabase.instance.client.auth.signOut();
                  if (mounted) setState(() {});
                },
                child: const Text('Sign out'),
              ),
              TextButton(style: TextButton.styleFrom(foregroundColor: AppColors.error), onPressed: _deleteAccount, child: const Text('Delete my account')),
            ] else
              FilledButton(onPressed: () => context.push('/sign-in'), child: const Text('Sign in to use AI features')),
          ]),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Privacy', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('Your learning records stay on this phone, with English and Chinese kept separately. When AI features are used, the text you submit is sent to the FluentMe server for feedback. Notifications and reminders are not used in this version.',
                style: TextStyle(color: mutedText(context))),
            const SizedBox(height: 8),
            OutlinedButton(
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
              onPressed: _deleteAll,
              child: const Text('Delete all my data on this phone'),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        Text(
          'FluentMe uses original practice material. AI scores are estimates and are not official IELTS or HSK results. '
          'FluentMe is not affiliated with IELTS, the British Council, IDP, Cambridge University Press & Assessment, or the Center for Language Education and Cooperation.',
          style: TextStyle(fontSize: 12, color: mutedText(context)),
        ),
      ]),
    );
  }
}
