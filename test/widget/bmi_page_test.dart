import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oldfort/features/reminders/presentation/bmi_page.dart';

Future<void> pumpBmiPage(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MaterialApp(home: BmiPage()));
  await tester.pumpAndSettle();
}

Future<void> enterAndCalculate(
  WidgetTester tester, {
  required String height,
  required String weight,
}) async {
  final fields = find.byType(TextField);
  await tester.enterText(fields.at(0), height);
  await tester.enterText(fields.at(1), weight);
  final button = find.text('คำนวณ');
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  group('BmiPage', () {
    testWidgets('UT-11 ส่วนสูง 170 cm น้ำหนัก 65 kg', (tester) async {
      await pumpBmiPage(tester);
      await enterAndCalculate(tester, height: '170', weight: '65');
      expect(find.text('22.49 kg/m²'), findsOneWidget);
      expect(find.text('สภาวะสมส่วน'), findsWidgets);
    });

    testWidgets('UT-12 ส่วนสูง 0 cm น้ำหนัก 65 kg', (tester) async {
      await pumpBmiPage(tester);
      await enterAndCalculate(tester, height: '0', weight: '65');
      expect(find.text('กรุณากรอกส่วนสูงและน้ำหนักให้ถูกต้อง'), findsOneWidget);
      expect(find.textContaining('kg/m²'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
    });
  });
}
