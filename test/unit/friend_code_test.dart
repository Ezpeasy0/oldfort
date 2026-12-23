import 'package:flutter_test/flutter_test.dart';
import 'package:oldfort/features/friends/data/friend_repository.dart';

void main() {
  group('FriendCode.isValid', () {
    test('UT-01 รหัสถูกรูปแบบ ABC234', () {
      expect(FriendCode.isValid('ABC234'), isTrue);
    });

    test('UT-02 รหัสตัวพิมพ์เล็ก abc234', () {
      expect(FriendCode.isValid('abc234'), isFalse);
    });

    test('UT-03 รหัสสั้นกว่า 6 ตัว ABC23', () {
      expect(FriendCode.isValid('ABC23'), isFalse);
    });

    test('UT-04 รหัสมีตัวอักษรที่ระบบไม่ใช้ ABCO10', () {
      expect(FriendCode.isValid('ABCO10'), isFalse);
    });
  });

  group('FriendCode.generate', () {
    test('UT-05 สร้างรหัส 100 ครั้ง ทุกรหัสต้องถูกรูปแบบ', () {
      for (var i = 0; i < 100; i++) {
        final code = FriendCode.generate();
        expect(code.length, FriendCode.length);
        expect(FriendCode.isValid(code), isTrue);
      }
    });
  });
}
