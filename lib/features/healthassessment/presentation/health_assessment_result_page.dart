import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../data/ghq12_data.dart';

class HealthAssessmentResultPage extends StatelessWidget {
  const HealthAssessmentResultPage({
    super.key,
    required this.score,
    this.answers = const {},
  });

  final int score;
  final Map<int, int> answers;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final summary = Ghq12Data.evaluate(score);
    final accentColor = summary.isAbnormal ? scheme.error : scheme.secondary;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 52,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: BackTextButton(),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 8),
                        Text(
                          'ผลลัพธ์',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 38,
                            fontWeight: FontWeight.bold,
                            fontFamily: AppTheme.fontFamily,
                            color: scheme.tertiary,
                          ),
                        ),
                        const SizedBox(height: 20),
                        RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w600,
                              fontFamily: AppTheme.fontFamily,
                              color: scheme.onSurface,
                            ),
                            children: [
                              const TextSpan(text: 'คุณได้ '),
                              TextSpan(
                                text: '${summary.score}',
                                style: TextStyle(
                                  fontSize: 30,
                                  fontWeight: FontWeight.bold,
                                  color: accentColor,
                                ),
                              ),
                              const TextSpan(text: ' / 12 คะแนน'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '(คะแนนยิ่งสูง ยิ่งสะท้อนภาวะที่ควรดูแลเพิ่มเติม)',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            fontFamily: AppTheme.fontFamily,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 22),
                        Text(
                          'ผลการทดสอบ :',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                            fontFamily: AppTheme.fontFamily,
                            color: scheme.tertiary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          summary.statusText,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 24,
                            height: 1.35,
                            fontWeight: FontWeight.w600,
                            fontFamily: AppTheme.fontFamily,
                            color: accentColor,
                          ),
                        ),
                        const SizedBox(height: 22),
                        Text(
                          'ข้อแนะนำ:',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                            fontFamily: AppTheme.fontFamily,
                            color: scheme.tertiary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          summary.adviceText,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 19,
                            height: 1.45,
                            fontWeight: FontWeight.w500,
                            fontFamily: AppTheme.fontFamily,
                            color: accentColor,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            'หมายเหตุ: ผลนี้เป็นการคัดกรองเบื้องต้น ไม่ใช่การวินิจฉัยทางการแพทย์\nหากต้องการพูดคุยหรือขอคำปรึกษา ติดต่อสายด่วนสุขภาพจิต 1323 ได้ตลอด 24 ชั่วโมง',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              height: 1.45,
                              fontFamily: AppTheme.fontFamily,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: Center(
                        child: Icon(
                          summary.isAbnormal
                              ? Icons.sentiment_dissatisfied_rounded
                              : Icons.sentiment_satisfied_alt_rounded,
                          size: 112,
                          color: const Color(0xFFF6C21E),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
