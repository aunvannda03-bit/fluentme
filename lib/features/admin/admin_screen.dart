import 'dart:math';

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide LaunchMode;
import 'package:url_launcher/url_launcher.dart';

import '../../core/services/account.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/dates.dart';
import '../../shared/widgets/common.dart';

final _learnersProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final rows = await Supabase.instance.client.rpc('admin_list_learners');
  return [for (final r in rows as List) Map<String, dynamic>.from(r as Map)];
});

final _requestsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final rows = await Supabase.instance.client
      .from('password_reset_requests')
      .select()
      .eq('status', 'pending')
      .order('requested_at', ascending: false);
  return [for (final r in rows) Map<String, dynamic>.from(r)];
});

DateTime? _date(Object? v) => v is String ? DateTime.tryParse(v)?.toLocal() : null;
String _when(Object? v) {
  final d = _date(v);
  if (d == null) return '—';
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} h ago';
  if (diff.inDays < 7) return '${diff.inDays} d ago';
  return shortDate(d);
}

class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});
  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final admin = ref.watch(isAdminProvider);
    if (admin.value != true) {
      return Scaffold(
        appBar: AppBar(title: const Text('Admin')),
        body: Center(
          child: admin.isLoading
              ? const CircularProgressIndicator()
              : const Padding(padding: EdgeInsets.all(24), child: Text('Administrator access only. Sign in with the administrator Google account.')),
        ),
      );
    }
    final requests = ref.watch(_requestsProvider);
    final pending = requests.value?.length ?? 0;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin dashboard'),
          actions: [
            IconButton(
              tooltip: 'Refresh',
              onPressed: () {
                ref.invalidate(_learnersProvider);
                ref.invalidate(_requestsProvider);
              },
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
          bottom: TabBar(tabs: [
            const Tab(text: 'Learners'),
            Tab(child: Badge(isLabelVisible: pending > 0, label: Text('$pending'), child: const Padding(padding: EdgeInsets.only(right: 8), child: Text('Password requests')))),
          ]),
        ),
        body: TabBarView(children: [_learners(), _requests(requests)]),
      ),
    );
  }

  Widget _learners() {
    final learners = ref.watch(_learnersProvider);
    return learners.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('Could not load learners. $e'))),
      data: (rows) {
        final now = DateTime.now();
        final active7 = rows.where((r) => (_date(r['last_active']) ?? DateTime(2000)).isAfter(now.subtract(const Duration(days: 7)))).length;
        final google = rows.where((r) => r['provider'] == 'google').length;
        final q = _query.toLowerCase();
        final list = rows.where((r) => q.isEmpty || '${r['email']} ${r['display_name'] ?? ''}'.toLowerCase().contains(q)).toList();
        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(_learnersProvider),
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 24), children: [
            Row(children: [
              _stat('Learners', '${rows.length}', Icons.groups_rounded, AppColors.blue),
              const SizedBox(width: 10),
              _stat('Active 7 days', '$active7', Icons.bolt_rounded, AppColors.english),
              const SizedBox(width: 10),
              _stat('Google', '$google', Icons.g_mobiledata_rounded, AppColors.chinese),
            ]),
            const SizedBox(height: 14),
            TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'Search name or email'),
            ),
            const SizedBox(height: 10),
            if (list.isEmpty) Padding(padding: const EdgeInsets.all(20), child: Text('No learners found.', style: TextStyle(color: mutedText(context)))),
            for (final r in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  onTap: () => _detail(r),
                  child: Row(children: [
                    CircleAvatar(
                      backgroundColor: AppColors.blue.withValues(alpha: 0.12),
                      child: Text(_initial(r), style: const TextStyle(color: AppColors.blue, fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${r['display_name'] ?? r['email']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text('${r['email']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: mutedText(context))),
                        Text('EN ${r['en_minutes_total']} min · 中文 ${r['zh_minutes_total']} min · active ${_when(r['last_active'])}',
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: mutedText(context))),
                      ]),
                    ),
                    Icon(r['provider'] == 'google' ? Icons.g_mobiledata_rounded : Icons.mail_outline_rounded, color: mutedText(context)),
                  ]),
                ),
              ),
          ]),
        );
      },
    );
  }

  String _initial(Map r) {
    final n = '${r['display_name'] ?? r['email'] ?? '?'}'.trim();
    return n.isEmpty ? '?' : n.characters.first.toUpperCase();
  }

  Widget _stat(String label, String value, IconData icon, Color color) => Expanded(
        child: AppCard(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: color),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: mutedText(context))),
          ]),
        ),
      );

  void _detail(Map<String, dynamic> r) {
    String band(Object? v) => v is num ? v.toStringAsFixed(1) : '—';
    final rows = [
      ('Email', '${r['email']}'),
      ('Sign-in method', r['provider'] == 'google' ? 'Google' : 'Email and password'),
      ('Joined', _when(r['created_at'])),
      ('Last sign-in', _when(r['last_sign_in_at'])),
      ('Last activity', _when(r['last_active'])),
      ('English level', '${r['en_level'] ?? '—'}'),
      ('IELTS target', band(r['ielts_target'])),
      ('HSK target', r['hsk_target'] == null ? '—' : 'HSK ${r['hsk_target']}'),
      ('Daily goal', r['daily_goal'] == null ? '—' : '${r['daily_goal']} min'),
      ('English time', '${r['en_minutes_total']} min · ${r['en_activities']} activities'),
      ('Chinese time', '${r['zh_minutes_total']} min · ${r['zh_activities']} activities'),
      ('Streak', '${r['streak']} days'),
      ('Words known', 'EN ${r['words_known_en']} · 中文 ${r['words_known_zh']}'),
      ('Writing (AI estimate)', band(r['writing_band'])),
      ('Speaking (AI estimate)', band(r['speaking_band'])),
      ('App version', '${r['app_version'] ?? '—'}'),
    ];
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), children: [
          Text('${r['display_name'] ?? r['email']}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          for (final (k, v) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 150, child: Text(k, style: TextStyle(color: mutedText(context)))),
                Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w600))),
              ]),
            ),
          const SizedBox(height: 8),
          Text('Progress is uploaded by the learner\'s app when they are signed in.', style: TextStyle(fontSize: 12, color: mutedText(context))),
        ]),
      ),
    );
  }

  Widget _requests(AsyncValue<List<Map<String, dynamic>>> requests) => requests.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Could not load requests. $e')),
        data: (rows) => RefreshIndicator(
          onRefresh: () async => ref.invalidate(_requestsProvider),
          child: ListView(padding: const EdgeInsets.all(16), children: [
            if (rows.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(children: [
                  const Icon(Icons.task_alt_rounded, size: 56, color: AppColors.success),
                  const SizedBox(height: 8),
                  Text('No pending password requests.', style: TextStyle(color: mutedText(context))),
                ]),
              ),
            for (final r in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      const Icon(Icons.lock_reset_rounded, color: AppColors.amber),
                      const SizedBox(width: 8),
                      Expanded(child: Text('${r['email']}', style: const TextStyle(fontWeight: FontWeight.w700))),
                      Text(_when(r['requested_at']), style: TextStyle(fontSize: 12.5, color: mutedText(context))),
                    ]),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(child: FilledButton(onPressed: () => _setPassword(r), child: const Text('Set new password'))),
                      const SizedBox(width: 8),
                      OutlinedButton(onPressed: () => _dismiss(r), child: const Text('Dismiss')),
                    ]),
                  ]),
                ),
              ),
          ]),
        ),
      );

  Future<void> _dismiss(Map r) async {
    try {
      await Supabase.instance.client
          .from('password_reset_requests')
          .update({'status': 'dismissed', 'handled_at': DateTime.now().toUtc().toIso8601String()})
          .eq('id', r['id'] as Object);
      ref.invalidate(_requestsProvider);
    } catch (_) {
      if (mounted) showMessage(context, 'Could not update the request.');
    }
  }

  String _suggestPassword() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789';
    final r = Random.secure();
    return 'Fm-${List.generate(10, (_) => chars[r.nextInt(chars.length)]).join()}';
  }

  Future<void> _setPassword(Map r) async {
    final ctrl = TextEditingController(text: _suggestPassword());
    final password = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Set a new password'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('For ${r['email']}'),
          const SizedBox(height: 12),
          TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'New password (8+ characters)')),
          const SizedBox(height: 8),
          Text('Ask the learner to change it in Profile after signing in.', style: TextStyle(fontSize: 12.5, color: mutedText(c))),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, ctrl.text.trim()), child: const Text('Set password')),
        ],
      ),
    );
    ctrl.dispose();
    if (password == null || !mounted) return;
    if (password.length < 8) return showMessage(context, 'The password must be at least 8 characters.');
    try {
      await Supabase.instance.client.functions.invoke('admin-users', body: {'action': 'set_password', 'user_id': r['user_id'], 'password': password});
    } catch (_) {
      if (mounted) showMessage(context, 'Could not set the password. Please try again.');
      return;
    }
    ref.invalidate(_requestsProvider);
    if (!mounted) return;
    final email = '${r['email']}';
    final body = 'Hello,\n\nYour FluentMe password has been reset.\n\nEmail: $email\nNew password: $password\n\n'
        'Please sign in and change your password in Profile > Change password.\n\nFluentMe';
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 40),
        title: const Text('Password updated'),
        content: Text('Send the new password to $email.'),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: body));
              showMessage(context, 'Message copied.');
            },
            child: const Text('Copy message'),
          ),
          FilledButton.icon(
            onPressed: () async {
              final uri = Uri(scheme: 'mailto', path: email, query: 'subject=${Uri.encodeComponent('Your new FluentMe password')}&body=${Uri.encodeComponent(body)}');
              final ok = await launchUrl(uri);
              if (!ok && c.mounted) showMessage(context, 'No email app found. Use Copy message instead.');
            },
            icon: const Icon(Icons.send_rounded),
            label: const Text('Email it'),
          ),
        ],
      ),
    );
  }
}
