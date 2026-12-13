import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../data/ghq12_data.dart';
import 'health_assessment_result_page.dart';

class HealthAssessmentQuestionsPage extends StatefulWidget {
  const HealthAssessmentQuestionsPage({super.key, this.onCompleted});

  final void Function(int score, Map<int, int> answers)? onCompleted;

  @override
  State<HealthAssessmentQuestionsPage> createState() =>
      _HealthAssessmentQuestionsPageState();
}

class _HealthAssessmentQuestionsPageState
    extends State<HealthAssessmentQuestionsPage> {
  int _currentIndex = 0;
  final Map<int, int> _answers = {};
  bool _isAdvancing = false;

  Future<void> _selectOption(int optionIndex) async {
    if (_isAdvancing) return;

    setState(() {
      _answers[_currentIndex] = optionIndex;
      _isAdvancing = true;
    });

    await Future<void>.delayed(const Duration(milliseconds: 280));
    if (!mounted) return;

    if (_currentIndex < Ghq12Data.items.length - 1) {
      setState(() {
        _currentIndex++;
        _isAdvancing = false;
      });
    } else {
      setState(() {
        _isAdvancing = false;
      });
      final score = Ghq12Data.calculateScore(_answers);
      final answersCopy = Map<int, int>.from(_answers);
      if (widget.onCompleted != null) {
        widget.onCompleted!(score, answersCopy);
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) =>
                HealthAssessmentResultPage(score: score, answers: answersCopy),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final question = Ghq12Data.items[_currentIndex];
    final selectedOption = _answers[_currentIndex];

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const BackTextButton(),
                  if (_currentIndex > 0)
                    TextButton(
                      onPressed: _isAdvancing
                          ? null
                          : () {
                              setState(() {
                                _currentIndex--;
                              });
                            },
                      child: Text(
                        'ข้อก่อนหน้า',
                        style: TextStyle(
                          fontSize: 16,
                          fontFamily: AppTheme.fontFamily,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'แบบสอบถาม\nสุขภาพทั่วไป',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 36,
                  height: 1.2,
                  fontWeight: FontWeight.bold,
                  fontFamily: AppTheme.fontFamily,
                  color: scheme.tertiary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'ข้อที่ ${question.number}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  fontFamily: AppTheme.fontFamily,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 200),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 22,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: scheme.onSurface, width: 1.8),
                  ),
                  child: Text(
                    question.question,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                      fontFamily: AppTheme.fontFamily,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              for (var i = 0; i < question.options.length; i++) ...[
                _OptionTile(
                  label: question.options[i],
                  selected: selectedOption == i,
                  onTap: () => _selectOption(i),
                ),
                if (i < question.options.length - 1) const SizedBox(height: 16),
              ],
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bgColor = selected ? scheme.secondary : scheme.surface;
    final textColor = selected ? scheme.onSecondary : scheme.onSurface;
    final dotColor = selected
        ? scheme.onSecondary
        : scheme.onSurfaceVariant.withValues(alpha: 0.35);

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(999),
      elevation: 3,
      shadowColor: scheme.shadow.withValues(alpha: 0.18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                    fontFamily: AppTheme.fontFamily,
                    color: textColor,
                  ),
                ),
              ),
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: dotColor,
                  border: Border.all(color: scheme.onSurface, width: 1.4),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
