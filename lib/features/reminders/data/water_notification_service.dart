import 'dart:convert';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class WaterNotificationService {
  WaterNotificationService._();

  static final WaterNotificationService instance = WaterNotificationService._();

  static const _storageKeyPrefix = 'water_reminder_times_v1';
  static const _channelId = 'water_intake_channel';
  static const _channelName = 'แจ้งเตือนการดื่มน้ำ';
  static const _channelDesc = 'แจ้งเตือนให้ดื่มน้ำตามเวลาที่กำหนดทุกวัน';
  static const _baseNotificationId = 2000;
  static const _maxSlots = 30;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  String _keyForUser(String? userId) {
    final normalized = userId?.trim();
    if (normalized == null || normalized.isEmpty) {
      return '${_storageKeyPrefix}_guest';
    }
    return '${_storageKeyPrefix}_$normalized';
  }

  Future<void> init() async {
    if (_initialized) return;

    tz.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Bangkok'));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('UTC'));
    }

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const settings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(settings);
    _initialized = true;
  }

  Future<bool> requestPermissions() async {
    await init();

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      await android.requestNotificationsPermission();
      await android.requestExactAlarmsPermission();
    }

    return true;
  }

  Future<List<TimeOfDay>> loadSavedTimes({String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_keyForUser(userId));
    if (raw == null || raw.isEmpty) return [];

    final result = <TimeOfDay>[];
    for (final item in raw) {
      try {
        final map = jsonDecode(item) as Map<String, dynamic>;
        final hour = map['hour'] as int?;
        final minute = map['minute'] as int?;
        if (hour != null &&
            minute != null &&
            hour >= 0 &&
            hour < 24 &&
            minute >= 0 &&
            minute < 60) {
          result.add(TimeOfDay(hour: hour, minute: minute));
        }
      } catch (_) {}
    }
    return result;
  }

  Future<List<TimeOfDay>> loadSavedTimesForUser({String? userId}) {
    return loadSavedTimes(userId: userId);
  }

  Future<void> syncForUser(String? userId) async {
    final times = await loadSavedTimes(userId: userId);
    await scheduleTimes(times);
  }

  Future<void> saveAndScheduleTimes(
    List<TimeOfDay> times, {
    String? userId,
  }) async {
    await requestPermissions();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _keyForUser(userId),
      times
          .map((t) => jsonEncode({'hour': t.hour, 'minute': t.minute}))
          .toList(),
    );
    await scheduleTimes(times);
  }

  Future<void> saveAndScheduleTimesForUser(
    List<TimeOfDay> times, {
    String? userId,
  }) {
    return saveAndScheduleTimes(times, userId: userId);
  }

  Future<void> scheduleTimes(List<TimeOfDay> times) async {
    await requestPermissions();

    for (var i = 0; i < _maxSlots; i++) {
      await _plugin.cancel(_baseNotificationId + i);
    }

    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );
    const details = NotificationDetails(android: androidDetails);

    final count = times.length < _maxSlots ? times.length : _maxSlots;
    for (var i = 0; i < count; i++) {
      final time = times[i];
      final scheduledDate = _nextDailyInstance(time);

      try {
        await _plugin.zonedSchedule(
          _baseNotificationId + i,
          'ถึงเวลาดื่มน้ำ',
          'ถึงเวลาดื่มน้ำ',
          scheduledDate,
          details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      } catch (_) {
        await _plugin.zonedSchedule(
          _baseNotificationId + i,
          'ถึงเวลาดื่มน้ำ',
          'ถึงเวลาดื่มน้ำ',
          scheduledDate,
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      }
    }
  }

  tz.TZDateTime _nextDailyInstance(TimeOfDay time) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  static String formatTimeOfDay(TimeOfDay time) {
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
}
