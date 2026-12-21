import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/app_controller.dart';
import '../../data/models.dart';
import '../../data/stats.dart';
import '../config/app_info.dart';
import 'backend.dart';

/// Where Google sign-in returns to (registered in AndroidManifest.xml and in
/// Supabase → Authentication → URL Configuration).
const authRedirect = 'com.fluentme.app://login-callback';

/// The signed-in user, updated live (sign in, sign out, token refresh).
final authUserProvider = StreamProvider<User?>((ref) {
  if (!Backend.ready) return Stream.value(null);
  final auth = Supabase.instance.client.auth;
  return auth.onAuthStateChange.map((e) => e.session?.user ?? auth.currentUser);
  // Errors (e.g. a failed Google return) arrive as stream errors and are
  // shown on the sign-in screen.
});

/// True only for the FluentMe administrator (checked by the server).
final isAdminProvider = FutureProvider<bool>((ref) async {
  final user = ref.watch(authUserProvider).value;
  if (user == null || !Backend.ready) return false;
  try {
    return await Supabase.instance.client.rpc('is_admin') == true;
  } catch (_) {
    return false;
  }
});

class AccountException implements Exception {
  AccountException(this.message);
  final String message;
  @override
  String toString() => message;
}

String friendlyAuthError(Object e) {
  if (e is AuthException) {
    final m = e.message.toLowerCase();
    if (m.contains('invalid login') || m.contains('invalid credentials')) return 'Wrong email or password.';
    if (m.contains('already registered') || m.contains('already been registered')) return 'An account with this email already exists. Sign in instead.';
    if (m.contains('only sign in with google')) return 'This email can only sign in with Google.';
    if (m.contains('password')) return e.message;
    if (m.contains('rate limit')) return 'Too many attempts. Please wait a minute and try again.';
    return e.message;
  }
  return 'Could not reach the server. Check your connection and try again.';
}

abstract final class Account {
  static GoTrueClient get _auth => Supabase.instance.client.auth;

  static Future<void> signInWithGoogle() async {
    final ok = await _auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: authRedirect,
      authScreenLaunchMode: LaunchMode.externalApplication,
    );
    if (!ok) throw AccountException('Could not open Google sign-in.');
  }

  static Future<void> signIn(String email, String password) => _auth.signInWithPassword(email: email.trim(), password: password);

  /// Creates the account and signs in straight away (email confirmation is
  /// turned off on the server). Returns false if the server still requires
  /// confirmation.
  static Future<bool> signUp(String name, String email, String password) async {
    final res = await _auth.signUp(email: email.trim(), password: password, data: {'display_name': name.trim()});
    return res.session != null;
  }

  static Future<void> requestPasswordReset(String email) async {
    await Supabase.instance.client.functions.invoke('account-help', body: {'action': 'reset_request', 'email': email.trim()});
  }

  static Future<void> changePassword(String password) => _auth.updateUser(UserAttributes(password: password));

  static Future<void> signOut() => _auth.signOut();

  static bool get signedIn => Backend.ready && _auth.currentSession != null;
}

/// Uploads a compact progress summary for the signed-in learner (visible to
/// them and the administrator). Debounced; runs only when signed in.
final summarySyncProvider = Provider<void>((ref) {
  if (!Backend.ready) return;
  Timer? timer;
  Future<void> push() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    final d = ref.read(appProvider).data;
    final st = Stats(d);
    DateTime? last;
    for (final e in [...d.en.log, ...d.zh.log]) {
      if (last == null || e.time.isAfter(last)) last = e.time;
    }
    try {
      await Supabase.instance.client.from('learner_summaries').upsert({
        'user_id': user.id,
        'display_name': d.profile.name.isEmpty ? null : d.profile.name,
        'en_level': d.profile.enLevel,
        'ielts_target': d.profile.ieltsTarget,
        'hsk_target': d.hsk.target,
        'daily_goal': d.profile.dailyGoal,
        'en_minutes_total': st.totalMinutes(Lang.en),
        'zh_minutes_total': st.totalMinutes(Lang.zh),
        'en_activities': st.activities(Lang.en),
        'zh_activities': st.activities(Lang.zh),
        'streak': st.streak(),
        'words_known_en': st.known(Lang.en),
        'words_known_zh': st.known(Lang.zh),
        'writing_band': st.writingBand(),
        'speaking_band': st.speakingBand(),
        'last_active': last?.toUtc().toIso8601String(),
        'app_version': appVersionLabel,
      });
    } catch (_) {
      // Offline or not allowed: try again on the next change.
    }
  }

  void schedule() {
    timer?.cancel();
    timer = Timer(const Duration(seconds: 4), push);
  }

  ref.listen(appProvider, (_, _) => schedule());
  ref.listen(authUserProvider, (prev, next) {
    if (next.value != null && prev?.value?.id != next.value?.id) schedule();
  }, fireImmediately: true);
  ref.onDispose(() => timer?.cancel());
});


/// Private cloud backup of everything on this phone, per account.
/// On sign-in the backup is restored when this phone has no history yet (a
/// new install) or the backup is newer; after that, changes are saved to the
/// cloud a few seconds after they happen. Only the owner can read it.
final backupSyncProvider = Provider<void>((ref) {
  if (!Backend.ready) return;
  Timer? timer;
  String? readyFor; // user id whose backup has been checked
  var busy = false;

  Future<void> push() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null || readyFor != user.id) return;
    try {
      await Supabase.instance.client.from('user_backups').upsert({
        'user_id': user.id,
        'data': ref.read(appProvider.notifier).exportAll(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (_) {
      // Offline: try again on the next change.
    }
  }

  Future<void> pull(String userId) async {
    if (busy) return;
    busy = true;
    try {
      final ctrl = ref.read(appProvider.notifier);
      final row = await Supabase.instance.client.from('user_backups').select('data').eq('user_id', userId).maybeSingle();
      final remote = row?['data'];
      final owner = ctrl.ownerId;
      final otherAccount = owner != null && owner != userId;
      if (remote is Map) {
        final r = Map<String, dynamic>.from(remote);
        final remoteUpdated = (r['_updated'] as num?)?.toInt() ?? 0;
        if (otherAccount || !ctrl.hasLocalHistory || remoteUpdated > ctrl.localUpdated) {
          await ctrl.restoreAll(r);
        }
      } else if (otherAccount && ctrl.hasLocalHistory) {
        // This phone holds another account's data: never copy it into this
        // account's backup.
        return;
      }
      await ctrl.setOwner(userId);
      readyFor = userId;
      await push();
    } catch (_) {
      // Could not reach the server: allow saving next time we can.
    } finally {
      busy = false;
    }
  }

  ref.listen(appProvider, (_, _) {
    timer?.cancel();
    timer = Timer(const Duration(seconds: 6), push);
  });
  ref.listen(authUserProvider, (prev, next) {
    final id = next.value?.id;
    if (id == null) {
      readyFor = null;
    } else if (prev?.value?.id != id) {
      pull(id);
    }
  }, fireImmediately: true);
  ref.onDispose(() => timer?.cancel());
});
