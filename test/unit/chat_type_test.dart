import 'package:flutter_test/flutter_test.dart';
import 'package:oldfort/features/chat/data/chat_repository.dart';
import 'package:oldfort/features/friends/data/friend_repository.dart';

void main() {
  group('chatTypeOf', () {
    test('UT-17 รหัสห้อง community_cooking เป็นแชทชุมชน', () {
      expect(chatTypeOf('community_cooking'), ChatType.community);
    });

    test('UT-18 รหัสห้อง p_uidA_uidB เป็นแชทส่วนตัว', () {
      expect(chatTypeOf('p_uidA_uidB'), ChatType.private);
    });

    test('UT-19 รหัสห้องจาก supportChatId เป็นแชทช่วยเหลือ', () {
      final chatId = supportChatId('uidA');
      expect(chatId, 'support_uidA');
      expect(chatTypeOf(chatId), ChatType.support);
    });

    test('UT-20 รหัสห้องอื่น เป็นแชทกลุ่ม', () {
      expect(chatTypeOf('Xy12AbCd34'), ChatType.group);
    });
  });

  group('friendPairId', () {
    test('UT-21 สลับลำดับผู้ใช้แล้วได้รหัสเดียวกัน', () {
      expect(friendPairId('uidB', 'uidA'), 'uidA_uidB');
      expect(friendPairId('uidA', 'uidB'), 'uidA_uidB');
    });
  });
}
