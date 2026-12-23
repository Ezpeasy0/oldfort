import 'package:flutter_test/flutter_test.dart';
import 'package:oldfort/features/healthassessment/data/ghq12_data.dart';

Map<int, int> answersWith({required int highCount}) {
  return {
    for (var i = 0; i < 12; i++) i: i < highCount ? 2 : 0,
  };
}

void main() {
  group('Ghq12Data.calculateScore', () {
    test('UT-06 ตอบตัวเลือกที่ 1-2 ทั้ง 12 ข้อ ได้ 0 คะแนน', () {
      final answers = {for (var i = 0; i < 12; i++) i: i.isEven ? 0 : 1};
      expect(Ghq12Data.calculateScore(answers), 0);
    });

    test('UT-07 ตอบตัวเลือกที่ 3-4 จำนวน 5 ข้อ ได้ 5 คะแนน', () {
      expect(Ghq12Data.calculateScore(answersWith(highCount: 5)), 5);
    });

    test('UT-08 ตอบตัวเลือกที่ 4 ทั้ง 12 ข้อ ได้ 12 คะแนน', () {
      final answers = {for (var i = 0; i < 12; i++) i: 3};
      expect(Ghq12Data.calculateScore(answers), 12);
    });
  });

  group('Ghq12Data.evaluate', () {
    test('UT-09 คะแนน 1 แปลผลเป็นภาวะสุขภาพทั่วไปปกติ', () {
      final result = Ghq12Data.evaluate(1);
      expect(result.isAbnormal, isFalse);
      expect(result.statusText, 'ภาวะสุขภาพทั่วไปปกติ');
    });

    test('UT-10 คะแนน 2 แปลผลเป็นเริ่มมีภาวะสุขภาพที่ผิดปกติ', () {
      final result = Ghq12Data.evaluate(2);
      expect(result.isAbnormal, isTrue);
      expect(result.statusText, 'คุณเริ่มมีภาวะสุขภาพที่ผิดปกติ');
    });
  });
}
