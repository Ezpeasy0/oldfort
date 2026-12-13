import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';

enum _BmiCategory {
  underweight(
    label: 'น้ำหนักต่ำกว่าเกณฑ์',
    min: 0,
    max: 18.5,
    badgeColor: Color(0xFF1F4E1F),
    arcColor: Color(0xFF00B81C),
  ),
  normal(
    label: 'สภาวะสมส่วน',
    min: 18.5,
    max: 23.0,
    badgeColor: Color(0xFF455A16),
    arcColor: Color(0xFF8BC34A),
  ),
  overweight(
    label: 'สภาวะเกินมาตรฐาน',
    min: 23.0,
    max: 25.0,
    badgeColor: Color(0xFF8A6D08),
    arcColor: Color(0xFFFFC107),
  ),
  obese1(
    label: 'สภาวะอ้วน',
    min: 25.0,
    max: 30.0,
    badgeColor: Color(0xFFB34700),
    arcColor: Color(0xFFFF6D00),
  ),
  obese2(
    label: 'สภาวะอ้วนมาก',
    min: 30.0,
    max: 50.0,
    badgeColor: Color(0xFF8E0000),
    arcColor: Color(0xFFFF0000),
  );

  const _BmiCategory({
    required this.label,
    required this.min,
    required this.max,
    required this.badgeColor,
    required this.arcColor,
  });

  final String label;
  final double min;
  final double max;
  final Color badgeColor;
  final Color arcColor;

  static _BmiCategory fromBmi(double bmi) {
    if (bmi < 18.5) return _BmiCategory.underweight;
    if (bmi < 23.0) return _BmiCategory.normal;
    if (bmi < 25.0) return _BmiCategory.overweight;
    if (bmi < 30.0) return _BmiCategory.obese1;
    return _BmiCategory.obese2;
  }
}

class BmiPage extends StatefulWidget {
  const BmiPage({super.key});

  @override
  State<BmiPage> createState() => _BmiPageState();
}

class _BmiPageState extends State<BmiPage> {
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();

  double? _bmi;
  _BmiCategory? _category;

  @override
  void dispose() {
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  void _resetResultOnInput(String _) {
    if (_bmi != null || _category != null) {
      setState(() {
        _bmi = null;
        _category = null;
      });
    }
  }

  void _calculateBmi() {
    final heightCm = double.tryParse(_heightController.text.trim());
    final weightKg = double.tryParse(_weightController.text.trim());

    if (heightCm == null ||
        heightCm <= 0 ||
        weightKg == null ||
        weightKg <= 0) {
      showAppSnack(
        context,
        'กรุณากรอกส่วนสูงและน้ำหนักให้ถูกต้อง',
        isError: true,
      );
      return;
    }

    final heightM = heightCm / 100;
    final computed = weightKg / (heightM * heightM);

    setState(() {
      _bmi = computed;
      _category = _BmiCategory.fromBmi(computed);
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          children: [
            const BackTextButton(),
            const SizedBox(height: 6),
            Text(
              'BMI',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.bold,
                fontFamily: AppTheme.fontFamily,
                color: scheme.tertiary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'ส่วนสูง (cm)',
              style: TextStyle(
                fontSize: 20,
                fontFamily: AppTheme.fontFamily,
                color: scheme.tertiary,
              ),
            ),
            const SizedBox(height: 10),
            Material(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(18),
              elevation: 2,
              shadowColor: scheme.shadow,
              child: TextField(
                controller: _heightController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.next,
                onChanged: _resetResultOnInput,
                style: TextStyle(
                  fontSize: 20,
                  fontFamily: AppTheme.fontFamily,
                  color: scheme.onSurface,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: scheme.surface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: scheme.secondary, width: 2),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'น้ำหนัก (kg)',
              style: TextStyle(
                fontSize: 20,
                fontFamily: AppTheme.fontFamily,
                color: scheme.tertiary,
              ),
            ),
            const SizedBox(height: 10),
            Material(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(18),
              elevation: 2,
              shadowColor: scheme.shadow,
              child: TextField(
                controller: _weightController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.done,
                onChanged: _resetResultOnInput,
                onSubmitted: (_) => _calculateBmi(),
                style: TextStyle(
                  fontSize: 20,
                  fontFamily: AppTheme.fontFamily,
                  color: scheme.onSurface,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: scheme.surface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: scheme.secondary, width: 2),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
            Center(
              child: SizedBox(
                width: 210,
                height: 56,
                child: ElevatedButton(
                  onPressed: _calculateBmi,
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
                    'คำนวณ',
                    style: TextStyle(
                      fontSize: 20,
                      fontFamily: AppTheme.fontFamily,
                    ),
                  ),
                ),
              ),
            ),
            if (_bmi != null && _category != null) ...[
              const SizedBox(height: 28),
              _BmiGaugeResult(bmi: _bmi!, category: _category!),
              const SizedBox(height: 12),
              Text(
                '${_bmi!.toStringAsFixed(2)} kg/m²',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontFamily: AppTheme.fontFamily,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _category!.label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  fontFamily: AppTheme.fontFamily,
                  color: scheme.onSurface,
                ),
              ),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _BmiGaugeResult extends StatelessWidget {
  const _BmiGaugeResult({required this.bmi, required this.category});

  final double bmi;
  final _BmiCategory category;

  double _pointerAngle() {
    const categories = _BmiCategory.values;
    final index = categories.indexOf(category);
    const segmentSweep = math.pi / 5;

    final double localFraction;
    if (bmi < category.min) {
      localFraction = 0.2;
    } else if (bmi >= category.max) {
      localFraction = 0.8;
    } else {
      localFraction = ((bmi - category.min) / (category.max - category.min))
          .clamp(0.0, 1.0);
    }

    return math.pi + (index + localFraction) * segmentSweep;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: 250,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _BmiGaugePainter(
                pointerAngle: _pointerAngle(),
                ringBackgroundColor: scheme.surface,
                pointerColor: scheme.onSurface,
                lineColor: scheme.outlineVariant,
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 112,
            child: _CategoryPill(
              text: _BmiCategory.underweight.label,
              color: _BmiCategory.underweight.badgeColor,
              highlighted: category == _BmiCategory.underweight,
            ),
          ),
          Positioned(
            left: 24,
            top: 42,
            child: _CategoryPill(
              text: _BmiCategory.normal.label,
              color: _BmiCategory.normal.badgeColor,
              highlighted: category == _BmiCategory.normal,
            ),
          ),
          Positioned(
            top: 0,
            child: _CategoryPill(
              text: _BmiCategory.overweight.label,
              color: _BmiCategory.overweight.badgeColor,
              highlighted: category == _BmiCategory.overweight,
            ),
          ),
          Positioned(
            right: 24,
            top: 42,
            child: _CategoryPill(
              text: _BmiCategory.obese1.label,
              color: _BmiCategory.obese1.badgeColor,
              highlighted: category == _BmiCategory.obese1,
            ),
          ),
          Positioned(
            right: 0,
            top: 112,
            child: _CategoryPill(
              text: _BmiCategory.obese2.label,
              color: _BmiCategory.obese2.badgeColor,
              highlighted: category == _BmiCategory.obese2,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({
    required this.text,
    required this.color,
    required this.highlighted,
  });

  final String text;
  final Color color;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
        boxShadow: highlighted
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.45),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontFamily: AppTheme.fontFamily,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _BmiGaugePainter extends CustomPainter {
  const _BmiGaugePainter({
    required this.pointerAngle,
    required this.ringBackgroundColor,
    required this.pointerColor,
    required this.lineColor,
  });

  final double pointerAngle;
  final Color ringBackgroundColor;
  final Color pointerColor;
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height - 28);
    const outerRadius = 96.0;
    const strokeWidth = 30.0;
    const gapAngle = 0.035;
    const segmentSweep = (math.pi - gapAngle * 4) / 5;

    final rect = Rect.fromCircle(center: center, radius: outerRadius);

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.5;

    final calloutTargets = [
      (Offset(center.dx - outerRadius - 6, center.dy - 14), Offset(56, 126)),
      (
        Offset(center.dx - outerRadius * 0.72, center.dy - outerRadius * 0.72),
        Offset(74, 62),
      ),
      (Offset(center.dx, center.dy - outerRadius - 6), Offset(center.dx, 22)),
      (
        Offset(center.dx + outerRadius * 0.72, center.dy - outerRadius * 0.72),
        Offset(size.width - 74, 62),
      ),
      (
        Offset(center.dx + outerRadius + 6, center.dy - 14),
        Offset(size.width - 56, 126),
      ),
    ];

    for (final (start, end) in calloutTargets) {
      canvas.drawLine(start, end, linePaint);
      canvas.drawCircle(start, 4, Paint()..color = lineColor);
    }

    canvas.drawArc(
      rect.inflate(4),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = ringBackgroundColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 8
        ..strokeCap = StrokeCap.round,
    );

    const categories = _BmiCategory.values;
    for (var i = 0; i < categories.length; i++) {
      final startAngle = math.pi + i * (segmentSweep + gapAngle);
      canvas.drawArc(
        rect,
        startAngle,
        segmentSweep,
        false,
        Paint()
          ..color = categories[i].arcColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.butt,
      );
    }

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(pointerAngle);

    final pointerPath = Path()
      ..moveTo(outerRadius - 42, -9)
      ..lineTo(outerRadius - 22, 0)
      ..lineTo(outerRadius - 42, 9)
      ..close();

    canvas.drawPath(pointerPath, Paint()..color = pointerColor);
    canvas.drawCircle(Offset.zero, 18, Paint()..color = pointerColor);
    canvas.drawCircle(Offset.zero, 7, Paint()..color = ringBackgroundColor);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BmiGaugePainter oldDelegate) {
    return oldDelegate.pointerAngle != pointerAngle ||
        oldDelegate.ringBackgroundColor != ringBackgroundColor ||
        oldDelegate.pointerColor != pointerColor ||
        oldDelegate.lineColor != lineColor;
  }
}
