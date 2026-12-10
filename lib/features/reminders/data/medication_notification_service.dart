import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'medication_storage_service.dart';

class MedicationNotificationService {
  MedicationNotificationService._();

  static final MedicationNotificationService instance =
      MedicationNotificationService._();

  static const _channelId = 'medication_intake_channel';
  static const _channelName = 'แจ้งเตือนการรับประทานยา';
  static const _channelDesc = 'แจ้งเตือนให้รับประทานยาตามเวลาที่กำหนดทุกวัน';
  static const _baseNotificationId = 3000;
  static const _slotsPerMedication = 20;
  static const _maxMedications = 50;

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
    final medications = await MedicationStorageService.instance.loadMedications(
      userId: userId,
    );
    await syncAllMedications(medications);
  }

  Future<void> syncAllMedications(List<MedicationRecord> medications) async {
    await requestPermissions();

    for (var m = 0; m < _maxMedications; m++) {
      for (var s = 0; s < _slotsPerMedication; s++) {
        await _plugin.cancel(_notificationIdFor(m, s));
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

    final medCount = medications.length < _maxMedications
        ? medications.length
        : _maxMedications;

    for (var m = 0; m < medCount; m++) {
      final med = medications[m];
      final timeCount = med.times.length < _slotsPerMedication
          ? med.times.length
          : _slotsPerMedication;

      for (var s = 0; s < timeCount; s++) {
        final time = med.times[s];
        final scheduledDate = _nextDailyInstance(time);

        try {
          await _plugin.zonedSchedule(
            _notificationIdFor(m, s),
            'ถึงเวลารับประทานยา',
            'ถึงเวลารับประทานยา',
            scheduledDate,
            details,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: DateTimeComponents.time,
          );
        } catch (_) {
          await _plugin.zonedSchedule(
            _notificationIdFor(m, s),
            'ถึงเวลารับประทานยา',
            'ถึงเวลารับประทานยา',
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

  int _notificationIdFor(int medIndex, int timeIndex) =>
      _baseNotificationId + (medIndex * _slotsPerMedication) + timeIndex;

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
