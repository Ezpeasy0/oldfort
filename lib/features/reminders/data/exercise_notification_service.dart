import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'exercise_storage_service.dart';

class ExerciseNotificationService {
  ExerciseNotificationService._();

  static final ExerciseNotificationService instance =
      ExerciseNotificationService._();

  static const _channelId = 'exercise_reminder_channel';
  static const _channelName = 'แจ้งเตือนการออกกำลังกาย';
  static const _channelDesc = 'แจ้งเตือนให้ออกกำลังกายตามเวลาที่กำหนดทุกวัน';
  static const _baseNotificationId = 4000;
  static const _slotsPerExercise = 20;
  static const _maxExercises = 50;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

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

  Future<void> syncForUser(String? userId) async {
    final exercises = await ExerciseStorageService.instance.loadExercises(
      userId: userId,
    );
    await syncAllExercises(exercises);
  }

  Future<void> syncAllExercises(List<ExerciseRecord> exercises) async {
    await requestPermissions();

    for (var e = 0; e < _maxExercises; e++) {
      for (var s = 0; s < _slotsPerExercise; s++) {
        await _plugin.cancel(_notificationIdFor(e, s));
      }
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

    final exerciseCount = exercises.length < _maxExercises
        ? exercises.length
        : _maxExercises;

    for (var e = 0; e < exerciseCount; e++) {
      final exercise = exercises[e];
      final timeCount = exercise.times.length < _slotsPerExercise
          ? exercise.times.length
          : _slotsPerExercise;

      for (var s = 0; s < timeCount; s++) {
        final time = exercise.times[s];
        final scheduledDate = _nextDailyInstance(time);

        try {
          await _plugin.zonedSchedule(
            _notificationIdFor(e, s),
            'ถึงเวลาออกกำลังกาย',
            'ถึงเวลาออกกำลังกาย',
            scheduledDate,
            details,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: DateTimeComponents.time,
          );
        } catch (_) {
          await _plugin.zonedSchedule(
            _notificationIdFor(e, s),
            'ถึงเวลาออกกำลังกาย',
            'ถึงเวลาออกกำลังกาย',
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
  }

  int _notificationIdFor(int exerciseIndex, int timeIndex) =>
      _baseNotificationId + (exerciseIndex * _slotsPerExercise) + timeIndex;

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
}
