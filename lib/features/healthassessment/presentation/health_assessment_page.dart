import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import 'health_assessment_questions.dart';

class HealthAssessmentPage extends StatelessWidget {
  const HealthAssessmentPage({super.key, this.onStartAssessment});

  final VoidCallback? onStartAssessment;

  void _handleStart(BuildContext context) {
    if (onStartAssessment != null) {
      onStartAssessment!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const HealthAssessmentQuestionsPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: BackTextButton(),
              ),
              const SizedBox(height: 16),
              Text(
                'แบบสอบถาม\nสุขภาพทั่วไป',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 38,
                  height: 1.25,
                  fontWeight: FontWeight.bold,
                  fontFamily: AppTheme.fontFamily,
                  color: scheme.tertiary,
                ),
              ),
              const Spacer(flex: 1),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  'แบบประเมินเบื้องต้นจำนวน 12 ข้อ (คะแนนเต็ม 12)\nเลือกคำตอบที่ตรงกับความรู้สึกในช่วงที่ผ่านมา\nคะแนนยิ่งสูง หมายถึงมีแนวโน้มความเครียดหรืออาการที่ควรดูแลมากขึ้น\n* ผลลัพธ์ที่ได้ใช้คัดกรองเบื้องต้น ไม่ใช่การวินิจฉัยทางการแพทย์',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.45,
                    fontFamily: AppTheme.fontFamily,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'คุณพร้อมจะทำ\nแบบทดสอบ\nแล้วหรือยัง',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 28,
                  height: 1.35,
                  fontWeight: FontWeight.bold,
                  fontFamily: AppTheme.fontFamily,
                  color: scheme.onSurface,
                ),
              ),
              const Spacer(flex: 1),
              Center(
                child: SizedBox(
                  width: 210,
                  height: 58,
                  child: ElevatedButton(
                    onPressed: () => _handleStart(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: scheme.primary,
                      foregroundColor: scheme.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 4,
                      shadowColor: scheme.shadow,
                    ),
                    child: const Text(
                      'ทำแบบทดสอบ',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        fontFamily: AppTheme.fontFamily,
                      ),
                    ),
                  ),
                ),
              ),
              const Spacer(flex: 1),
            ],
          ),
        ),
      ),
    );
  }
}
