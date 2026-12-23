import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:oldfort/features/reminders/data/reminder_repository.dart';

void main() {
  group('parseTime', () {
    test('UT-13 แปลงข้อความ 08:30 เป็นเวลา', () {
      expect(parseTime('08:30'), const TimeOfDay(hour: 8, minute: 30));
    });

    test('UT-14 ข้อความเวลาไม่ถูกต้อง 24:00, 8, 12:60', () {
      expect(parseTime('24:00'), isNull);
      expect(parseTime('8'), isNull);
      expect(parseTime('12:60'), isNull);
    });
  });

  group('formatTime', () {
    test('UT-15 แปลงเวลา 7:05 เป็นข้อความ 07:05', () {
      expect(formatTime(const TimeOfDay(hour: 7, minute: 5)), '07:05');
    });
  });

  group('sortedTimes', () {
    test('UT-16 เรียงเวลาและตัดเวลาที่ซ้ำกัน', () {
      final result = sortedTimes(const [
        TimeOfDay(hour: 18, minute: 0),
        TimeOfDay(hour: 8, minute: 0),
        TimeOfDay(hour: 12, minute: 30),
        TimeOfDay(hour: 8, minute: 0),
      ]);
      expect(result.map(formatTime).toList(), ['08:00', '12:30', '18:00']);
    });
  });
}
