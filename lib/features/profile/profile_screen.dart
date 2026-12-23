import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
import '../../core/config/app_info.dart';
import '../../core/services/account.dart';
import '../../core/services/backend.dart';
import '../../core/services/voice_services.dart';
import '../../core/theme/app_colors.dart';
import '../../core/services/notifications.dart';
import '../../data/app_controller.dart';
import '../../data/models.dart';
import '../../data/stats.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/premium.dart';
import '../onboarding/onboarding_screen.dart';

const _displayLabels = {'full': 'Characters + pinyin + English', 'py': 'Characters + pinyin', 'hz': 'Characters only'};
const _themeLabels = {'system': 'Automatic', 'light': 'Light', 'dark': 'Dark'};
final _rateLabels = <double, String>{0.7: 'Very slow', 0.8: 'Slower', 1.0: 'Normal', 1.2: 'Faster'};
const _voiceLabels = {'female': 'Natural AI voice · female', 'male': 'Natural AI voice · male', 'device': 'Phone voice'};
String _hh(int h) => '${h.toString().padLeft(2, '0')}:00';
String _hm(int h, int m) => '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';

/// Turns a notification on (asking Android's permission first) or off.
Future<void> _setNotify(BuildContext context, WidgetRef ref, String key, bool on) async {
  final ctrl = ref.read(appProvider.notifier);
  if (on) {
    final ok = await ref.read(notifierProvider).requestPermission();
    if (!ok) {
      if (context.mounted) showMessage(context, 'Notifications are blocked. Allow them for FluentMe in Android Settings → Apps → FluentMe → Notifications.');
      return;
    }
  }
  ctrl.setDraft(key, on ? '1' : null);
  if (on && context.mounted) showMessage(context, key == 'notify.hourly' ? 'You will get a new word every hour.' : 'Daily reminder is on.');
}

const _styleLabels = {'fast': 'Fast: quickest replies (for conversation)', 'smooth': 'Smooth: cleanest sound, slower'};
const _accentLabels = {'en-GB': 'British English', 'en-US': 'American English'};

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(appProvider).data;
    final p = d.profile;
    final ns = NotifySettings.of(d);
    final ctrl = ref.read(appProvider.notifier);
    final st = Stats(d);
    final user = ref.watch(authUserProvider).value;
    final isAdmin = ref.watch(isAdminProvider).value == true;
    final avatarUrl = user?.userMetadata?['avatar_url'] as String?;
    final provider = user?.appMetadata['provider'] as String?;

    Future<T?> choose<T>(String title, Map<T, String> options, T current) => showModalBottomSheet<T>(
          context: context,
          showDragHandle: true,
          builder: (c) => SafeArea(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(padding: const EdgeInsets.fromLTRB(24, 0, 24, 8), child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
              for (final e in options.entries)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                  title: Text(e.value),
                  trailing: e.key == current ? const Icon(Icons.check_circle_rounded, color: AppColors.blue) : null,
                  onTap: () => Navigator.pop(c, e.key),
                ),
              const SizedBox(height: 8),
            ]),
          ),
        );

    return Scaffold(
      body: ListView(padding: EdgeInsets.zero, children: [
        // ------------------------------------------------------------ header
        Container(
          decoration: const BoxDecoration(
            gradient: Premium.gradient,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
              child: Column(children: [
                Row(children: [
                  const Text('Profile', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Edit name',
                    onPressed: () => _editName(context, ref, p.name),
                    icon: const Icon(Icons.edit_rounded, color: Colors.white),
                  ),
                ]),
                const SizedBox(height: 6),
                Row(children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [AppColors.amber, Color(0xFFFFD37A)])),
                    child: CircleAvatar(
                      radius: 34,
                      backgroundColor: Colors.white,
                      foregroundImage: avatarUrl != null && avatarUrl.startsWith('https://') ? NetworkImage(avatarUrl) : null,
                      child: Text(p.name.isEmpty ? '🙂' : p.name.characters.first.toUpperCase(),
                          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.navy)),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(p.name.isEmpty ? 'Learner' : p.name,
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                      Text(isAdmin ? 'FluentMe Admin' : 'FluentMe Learner', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                      Text(user?.email ?? 'Not signed in · progress saved on this phone',
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                      const SizedBox(height: 8),
                      Wrap(spacing: 6, runSpacing: 6, children: [
                        _pill('EN ${p.enLevel}'),
                        _pill('IELTS ${p.ieltsTarget.toStringAsFixed(1)}'),
                        _pill('HSK ${d.hsk.target}'),
                        if (isAdmin) _pill('Admin', color: AppColors.amber, dark: true),
                      ]),
                    ]),
                  ),
                ]),
                const SizedBox(height: 18),
                Row(children: [
                  _headerStat('${st.streak()}', 'day streak', Icons.local_fire_department_rounded),
                  _headerStat('${st.totalMinutes(Lang.en) + st.totalMinutes(Lang.zh)}', 'minutes', Icons.timer_rounded),
                  _headerStat('${st.known(Lang.en) + st.known(Lang.zh)}', 'words known', Icons.style_rounded),
                ]),
              ]),
            ),
          ),
        ),

        // ----------------------------------------------------------- account
        _Section('Account', [
          if (!AppConfig.backendConfigured || !Backend.ready)
            const _Tile(icon: Icons.cloud_off_rounded, color: Color(0xFF8A94A6), title: 'Server not connected', subtitle: 'AI features are off in this build')
          else if (user == null)
            _Tile(
              icon: Icons.login_rounded,
              color: AppColors.blue,
              title: 'Sign in or create account',
              subtitle: 'Google or email · unlocks the AI teachers',
              onTap: () => context.push('/sign-in'),
            )
          else ...[
            _Tile(
              icon: provider == 'google' ? Icons.g_mobiledata_rounded : Icons.mail_rounded,
              color: AppColors.english,
              title: 'Signed in',
              value: provider == 'google' ? 'Google' : 'Email',
            ),
            if (isAdmin)
              _Tile(icon: Icons.admin_panel_settings_rounded, color: AppColors.amber, title: 'Admin dashboard', subtitle: 'Learners and password requests', onTap: () => context.push('/admin')),
            if (provider != 'google')
              _Tile(icon: Icons.password_rounded, color: AppColors.writing, title: 'Change password', onTap: () => _changePassword(context)),
            _Tile(
              icon: Icons.logout_rounded,
              color: const Color(0xFF8A94A6),
              title: 'Sign out',
              onTap: () async {
                await Account.signOut();
                if (context.mounted) showMessage(context, 'Signed out. Your progress stays on this phone.');
              },
            ),
          ],
        ]),

        // ---------------------------------------------------------- learning
        _Section('Learning', [
          _Tile(
            icon: Icons.translate_rounded,
            color: AppColors.english,
            title: 'English level',
            value: p.enLevel,
            onTap: () async {
              final v = await choose('English level', {for (final l in levelChoices) l: l}, p.enLevel);
              if (v != null) ctrl.updateProfile((x) => x.enLevel = v);
            },
          ),
          _Tile(
            icon: Icons.workspace_premium_rounded,
            color: AppColors.chinese,
            title: 'IELTS target band',
            value: p.ieltsTarget.toStringAsFixed(1),
            onTap: () async {
              final v = await choose('IELTS target band', {for (var i = 8; i <= 18; i++) i / 2: (i / 2).toStringAsFixed(1)}, p.ieltsTarget);
              if (v != null) ctrl.updateProfile((x) => x.ieltsTarget = v);
            },
          ),
          _Tile(
            icon: Icons.flag_rounded,
            color: AppColors.amber,
            title: 'Daily goal',
            value: '${p.dailyGoal} min',
            onTap: () => _dailyGoal(context, ref),
          ),
          _Tile(
            icon: Icons.event_note_rounded,
            color: AppColors.writing,
            title: 'English focus',
            value: planFocusLabels[Stats(d).focus] ?? 'IELTS Academic',
            onTap: () => context.push('/diplomacy/plan'),
          ),
          _Tile(
            icon: Icons.text_fields_rounded,
            color: AppColors.listening,
            title: 'Show Chinese as',
            value: _displayLabels[p.zhDisplay]!.split(' +').first + (p.zhDisplay == 'hz' ? '' : ' +…'),
            onTap: () async {
              final v = await choose('Show Chinese as', _displayLabels, p.zhDisplay);
              if (v != null) ctrl.updateProfile((x) => x.zhDisplay = v);
            },
          ),
        ]),

        // ------------------------------------------------- voice & appearance
        _Section('Voice and appearance', [
          _Tile(
            icon: Icons.record_voice_over_rounded,
            color: AppColors.speaking,
            title: 'English accent',
            value: _accentLabels[p.accent],
            onTap: () async {
              final v = await choose('English accent', _accentLabels, p.accent);
              if (v != null) ctrl.updateProfile((x) => x.accent = v);
            },
          ),
          _Tile(
            icon: Icons.graphic_eq_rounded,
            color: AppColors.chinese,
            title: 'Teacher voice',
            value: _voiceLabels[voiceMode(d)],
            onTap: () async {
              final v = await choose('Teacher voice (natural voices are slower and clearer; they need sign-in and internet)', _voiceLabels, voiceMode(d));
              if (v == null) return;
              ctrl.setDraft('voice.mode', v == 'female' ? null : v);
              const sample = 'Hello! This is how I will sound when we practise together.';
              final ok = v != 'device' && await ref.read(naturalVoiceProvider).speak(sample, male: v == 'male', speed: p.speechRate);
              if (!ok) {
                await ref.read(ttsProvider).speak(sample, Lang.en, rate: p.speechRate, accent: p.accent);
                if (v != 'device' && context.mounted) await alertVoiceProblem(context, ref, always: true);
              }
            },
          ),
          if (voiceMode(d) != 'device')
            _Tile(
              icon: Icons.bolt_rounded,
              color: AppColors.amber,
              title: 'Natural voice style',
              value: _styleLabels[voiceStyle(d)],
              onTap: () async {
                final v = await choose('Natural voice style', _styleLabels, voiceStyle(d));
                if (v == null) return;
                ctrl.setDraft('voice.style', v == 'fast' ? null : v);
                ref.read(naturalVoiceProvider).fast = v == 'fast';
                const sample = 'Hello! This is how quickly I can answer you now.';
                final ok = await ref.read(naturalVoiceProvider).speak(sample, male: voiceMode(d) == 'male', speed: p.speechRate);
                if (!ok && context.mounted) await alertVoiceProblem(context, ref, always: true);
              },
            ),
          _Tile(
            icon: Icons.speed_rounded,
            color: AppColors.writing,
            title: 'Speech speed',
            value: _rateLabels[p.speechRate] ?? 'Normal',
            onTap: () async {
              final v = await choose('Speech speed', _rateLabels, p.speechRate);
              if (v != null) ctrl.updateProfile((x) => x.speechRate = v);
            },
          ),
          _Tile(
            icon: Icons.volume_up_rounded,
            color: AppColors.blue,
            title: 'Read teacher replies aloud',
            trailing: Switch(value: p.autoSpeak, onChanged: (v) => ctrl.updateProfile((x) => x.autoSpeak = v)),
          ),
          _Tile(
            icon: Icons.dark_mode_rounded,
            color: AppColors.navyLight,
            title: 'Theme',
            value: _themeLabels[p.darkMode],
            onTap: () async {
              final v = await choose('Theme', _themeLabels, p.darkMode);
              if (v != null) ctrl.updateProfile((x) => x.darkMode = v);
            },
          ),
        ]),

        // ------------------------------------------------------ notifications
        _Section('Notifications', [
          _Tile(
            icon: Icons.notifications_active_rounded,
            color: AppColors.english,
            title: 'Word of the hour',
            subtitle: ns.hourly ? 'A new word with its meaning every hour, ${_hh(ns.from)}–${_hh(ns.to)}' : 'Get a new word with its meaning every hour',
            trailing: Switch(value: ns.hourly, onChanged: (v) => _setNotify(context, ref, 'notify.hourly', v)),
          ),
          if (ns.hourly)
            _Tile(
              icon: Icons.bedtime_rounded,
              color: AppColors.writing,
              title: 'Waking hours',
              value: '${_hh(ns.from)}–${_hh(ns.to)}',
              onTap: () async {
                final from = await choose('First word at', {for (var h = 5; h <= 12; h++) h: _hh(h)}, ns.from);
                if (from == null || !context.mounted) return;
                final to = await choose('Last word at', {for (var h = 17; h <= 23; h++) h: _hh(h)}, ns.to);
                if (to == null) return;
                ctrl.setDraft('notify.from', '$from');
                ctrl.setDraft('notify.to', '$to');
              },
            ),
          _Tile(
            icon: Icons.alarm_rounded,
            color: AppColors.amber,
            title: 'Daily study reminder',
            subtitle: ns.daily ? 'Every day at ${_hm(ns.dailyHour, ns.dailyMinute)} · tap to change the time' : 'A reminder to reach your daily goal',
            onTap: ns.daily
                ? () async {
                    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: ns.dailyHour, minute: ns.dailyMinute));
                    if (t != null) ctrl.setDraft('notify.time', _hm(t.hour, t.minute));
                  }
                : null,
            trailing: Switch(value: ns.daily, onChanged: (v) => _setNotify(context, ref, 'notify.daily', v)),
          ),
        ]),

        // ----------------------------------------------------- privacy & data
        _Section('Privacy and data', [
          _Tile(icon: Icons.shield_rounded, color: AppColors.english, title: 'Privacy', onTap: () => _privacy(context)),
          _Tile(icon: Icons.delete_sweep_rounded, color: AppColors.error, title: 'Delete my data on this phone', onTap: () => _deleteLocal(context, ref)),
          if (user != null)
            _Tile(icon: Icons.person_remove_rounded, color: AppColors.error, title: 'Delete my account', onTap: () => _deleteAccount(context, ref)),
        ]),

        // -------------------------------------------------------------- about
        _Section('About', [
          _Tile(icon: Icons.info_rounded, color: AppColors.blue, title: 'About FluentMe', subtitle: 'Developed by $developerName', onTap: () => context.push('/about')),
          const _Tile(icon: Icons.verified_rounded, color: Color(0xFF8A94A6), title: 'Version', value: appVersionLabel),
        ]),
        const SizedBox(height: 28),
      ]),
    );
  }

  Widget _pill(String t, {Color color = Colors.white24, bool dark = false}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
        child: Text(t, style: TextStyle(color: dark ? AppColors.navy : Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
      );

  Widget _headerStat(String v, String label, IconData icon) => Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(16)),
          child: Column(children: [
            Icon(icon, color: AppColors.amber, size: 20),
            Text(v, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
          ]),
        ),
      );

  Future<void> _editName(BuildContext context, WidgetRef ref, String current) async {
    final c = TextEditingController(text: current);
    final v = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Your name'),
        content: TextField(controller: c, maxLength: 40, autofocus: true, textCapitalization: TextCapitalization.words),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(d, c.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    c.dispose();
    if (v != null) ref.read(appProvider.notifier).updateProfile((p) => p.name = v);
  }

  Future<void> _dailyGoal(BuildContext context, WidgetRef ref) => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (c) => Consumer(builder: (c, ref, _) {
          final p = ref.watch(appProvider).data.profile;
          final ctrl = ref.read(appProvider.notifier);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Daily goal · ${p.dailyGoal} min', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                Text('FluentMe never raises your goal without asking.', style: TextStyle(color: mutedText(c))),
                const SizedBox(height: 12),
                Text('English: ${p.enMinutes} min'),
                Slider(
                  value: p.enMinutes.toDouble(),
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
                  max: 90,
                  divisions: 18,
                  activeColor: AppColors.chinese,
                  onChanged: (v) {
                    if (v + p.enMinutes >= 10) ctrl.updateProfile((x) => x.zhMinutes = v.round());
                  },
                ),
              ]),
            ),
          );
        }),
      );

  Future<void> _changePassword(BuildContext context) async {
    final c = TextEditingController();
    final v = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Change password'),
        content: TextField(controller: c, obscureText: true, autofocus: true, decoration: const InputDecoration(labelText: 'New password (8+ characters)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(d, c.text), child: const Text('Save')),
        ],
      ),
    );
    c.dispose();
    if (v == null || !context.mounted) return;
    if (v.length < 8) return showMessage(context, 'Use at least 8 characters.');
    try {
      await Account.changePassword(v);
      if (context.mounted) showMessage(context, 'Password changed.');
    } catch (e) {
      if (context.mounted) showMessage(context, friendlyAuthError(e));
    }
  }

  void _privacy(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (c) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Privacy', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              for (final t in const [
                'Your learning records are saved on this phone. English and Chinese records are kept separately.',
                'When you are signed in, a progress summary (name, email, minutes, streak, levels and AI estimates) is shared with the FluentMe administrator so they can support you.',
                'Text you send to the AI teachers or for AI feedback is processed by the FluentMe server and its AI provider. On the free AI tier, the provider may use it to improve its products, so avoid sharing private information.',
                'Your voice is turned into text on your phone. Recordings for Record & Compare stay on your phone.',
              ])
                Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('•  '), Expanded(child: Text(t))])),
            ]),
          ),
        ),
      );

  Future<void> _deleteLocal(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete data on this phone?'),
        content: const Text('This permanently removes your progress, conversations, flashcards and settings from this phone. It cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: AppColors.error), onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(appProvider.notifier).deleteEverything();
    if (context.mounted) context.go('/splash');
  }

  Future<void> _deleteAccount(BuildContext context, WidgetRef ref) async {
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
      await Account.signOut();
      await ref.read(appProvider.notifier).deleteEverything();
      if (context.mounted) context.go('/splash');
    } catch (_) {
      if (context.mounted) showMessage(context, 'Account deletion failed. Please try again.');
    }
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.children);
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 8),
            child: Text(title.toUpperCase(), style: TextStyle(fontSize: 12, letterSpacing: 0.8, fontWeight: FontWeight.w800, color: mutedText(context))),
          ),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              for (var i = 0; i < children.length; i++) ...[
                children[i],
                if (i < children.length - 1) Divider(height: 1, indent: 64, color: isDark(context) ? const Color(0xFF24324F) : const Color(0xFFEDF1F7)),
              ],
            ]),
          ),
        ]),
      );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.color, required this.title, this.subtitle, this.value, this.trailing, this.onTap});
  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600)),
                if (subtitle != null)
                  Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: mutedText(context))),
              ]),
            ),
            if (value != null)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: Text(value!, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.right, style: TextStyle(color: mutedText(context))),
              ),
            ?trailing,
            if (onTap != null && trailing == null) Icon(Icons.chevron_right_rounded, color: mutedText(context)),
          ]),
        ),
      );
}
