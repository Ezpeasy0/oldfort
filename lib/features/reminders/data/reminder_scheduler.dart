import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'reminder_repository.dart';

class ReminderScheduler {
  ReminderScheduler._();

  static final ReminderScheduler instance = ReminderScheduler._();

  static const _exactAskedKey = 'reminder_exact_alarm_asked';
  static const _firstId = 1000;

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _init;
  Future<void> _queue = Future.value();
  String? _lastKey;

  Future<void> _ensureInit() => _init ??= _doInit();

  Future<void> _doInit() async {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Bangkok'));
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _plugin.initialize(settings);
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<void> requestPermissionOnce() async {
    await _ensureInit();
    final android = _android;
    if (android == null) return;
    await android.requestNotificationsPermission();
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_exactAskedKey) ?? false) return;
    await prefs.setBool(_exactAskedKey, true);
    await android.requestExactAlarmsPermission();
  }

  Future<void> sync(List<Reminder> reminders) {
    final key = [
      for (final r in reminders) '${r.kind.name}|${r.name}|${r.times.map(formatTime).join(',')}',
    ].join(';');
    if (key == _lastKey) return _queue;
    _lastKey = key;
    return _enqueue(() => _sync(reminders));
  }

  Future<void> clear() {
    _lastKey = null;
    return _enqueue(_cancelScheduled);
  }

  Future<void> _enqueue(Future<void> Function() task) {
    final next = _queue.then((_) => task()).catchError((Object _) {});
    _queue = next;
    return next;
  }

  Future<void> _cancelScheduled() async {
    await _ensureInit();
    final pending = await _plugin.pendingNotificationRequests();
    for (final p in pending) {
      await _plugin.cancel(p.id);
    }
  }

  Future<void> _sync(List<Reminder> reminders) async {
    await _cancelScheduled();
    var id = _firstId;
    for (final reminder in reminders) {
      final (title, body, channel) = _texts(reminder);
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          channel.$1,
          channel.$2,
          importance: Importance.max,
          priority: Priority.high,
        ),
      );
      for (final time in sortedTimes(reminder.times)) {
        await _schedule(id++, title, body, time.hour, time.minute, details);
      }
    }
  }

  (String, String, (String, String)) _texts(Reminder r) => switch (r.kind) {
        ReminderKind.medication => (
            'ถึงเวลารับประทานยา',
            r.name,
            ('medication_intake_channel', 'แจ้งเตือนการรับประทานยา'),
          ),
        ReminderKind.exercise => (
            'ถึงเวลาออกกำลังกาย',
            r.name,
            ('exercise_reminder_channel', 'แจ้งเตือนการออกกำลังกาย'),
          ),
        ReminderKind.water => (
            'ถึงเวลาดื่มน้ำ',
            'ดื่มน้ำสักแก้วนะ',
            ('water_intake_channel', 'แจ้งเตือนการดื่มน้ำ'),
          ),
      };

  Future<void> _schedule(
    int id,
    String title,
    String body,
    int hour,
    int minute,
    NotificationDetails details,
  ) async {
    final now = tz.TZDateTime.now(tz.local);
    var at = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!at.isAfter(now)) at = at.add(const Duration(days: 1));

    Future<void> run(AndroidScheduleMode mode) => _plugin.zonedSchedule(
          id,
          title,
          body,
          at,
          details,
          androidScheduleMode: mode,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );

    try {
      await run(AndroidScheduleMode.exactAllowWhileIdle);
    } catch (_) {
      await run(AndroidScheduleMode.inexactAllowWhileIdle);
    }
  }
}
