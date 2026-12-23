import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../data/app_controller.dart';
import '../../data/models.dart';
import '../../data/word_hour.dart';

/// Notification settings, kept in drafts (and so in the cloud backup).
class NotifySettings {
  const NotifySettings({required this.hourly, required this.from, required this.to, required this.daily, required this.dailyHour, required this.dailyMinute});
  final bool hourly, daily;
  final int from, to, dailyHour, dailyMinute;

  static NotifySettings of(AppData d) {
    final t = (d.drafts['notify.time'] ?? '19:00').split(':');
    return NotifySettings(
      hourly: d.drafts['notify.hourly'] == '1',
      from: int.tryParse(d.drafts['notify.from'] ?? '') ?? 7,
      to: int.tryParse(d.drafts['notify.to'] ?? '') ?? 22,
      daily: d.drafts['notify.daily'] == '1',
      dailyHour: int.tryParse(t.first) ?? 19,
      dailyMinute: int.tryParse(t.length > 1 ? t[1] : '') ?? 0,
    );
  }

  String get key => '$hourly $from $to $daily $dailyHour:$dailyMinute';
}

/// Local notifications: a new word every hour (within waking hours) and a
/// daily study reminder. Scheduled a few days ahead each time the app opens.
class Notifier {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  String? _lastKey;
  DateTime? _lastRun;

  Future<bool> _init() async {
    if (_ready) return true;
    try {
      tzdata.initializeTimeZones();
      await _plugin.initialize(settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')));
      _ready = true;
    } catch (_) {}
    return _ready;
  }

  /// Asks Android (13+) for permission to show notifications.
  Future<bool> requestPermission() async {
    if (!await _init()) return false;
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? true;
  }

  Future<void> _at(int id, DateTime when, String title, String body) => _plugin.zonedSchedule(
        id: id,
        scheduledDate: tz.TZDateTime.from(when, tz.UTC),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'fluentme_learning',
            'Learning reminders',
            channelDescription: 'Word of the hour and daily study reminders',
            styleInformation: BigTextStyleInformation(body),
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: title,
        body: body,
      );

  /// Replaces all scheduled notifications with ones matching [d].
  Future<void> reschedule(AppData d, {bool force = false}) async {
    final s = NotifySettings.of(d);
    final now = DateTime.now();
    if (!force && s.key == _lastKey && _lastRun != null && now.difference(_lastRun!).inHours < 6) return;
    if (!await _init()) return;
    _lastKey = s.key;
    _lastRun = now;
    try {
      await _plugin.cancelAll();
      var id = 1;
      if (s.hourly) {
        // Four days ahead, one notification at the start of each waking hour.
        for (var h = 1; h <= 96; h++) {
          final t = DateTime(now.year, now.month, now.day, now.hour + h);
          final awake = s.from <= s.to ? (t.hour >= s.from && t.hour <= s.to) : (t.hour >= s.from || t.hour <= s.to);
          if (!awake) continue;
          final w = wordForHour(t);
          final body = [
            '${w.pos.isEmpty ? '' : '(${w.pos}) '}${w.meaning}',
            if (w.example.isNotEmpty) 'Example: ${w.example}',
            if (w.km.isNotEmpty) 'ខ្មែរ: ${w.km}',
          ].join('\n');
          await _at(id++, t, 'Word of the hour: ${w.word}', body);
        }
      }
      if (s.daily) {
        final goal = d.profile.dailyGoal;
        for (var day = 0; day < 7; day++) {
          final t = DateTime(now.year, now.month, now.day + day, s.dailyHour, s.dailyMinute);
          if (!t.isAfter(now)) continue;
          await _at(1000 + day, t, 'Time to practise', 'Your daily goal is $goal minutes. Open FluentMe for today\'s plan.');
        }
      }
    } catch (_) {
      // Notifications are a convenience: never break the app over them.
    }
  }
}

final notifierProvider = Provider<Notifier>((ref) => Notifier());

/// Keeps notifications in step with the settings (and tops them up).
final notifySyncProvider = Provider<void>((ref) {
  ref.watch(appProvider.select((s) => NotifySettings.of(s.data).key));
  final n = ref.read(notifierProvider);
  Future.microtask(() => n.reschedule(ref.read(appProvider).data, force: true));
});
