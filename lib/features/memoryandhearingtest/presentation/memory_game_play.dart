import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../data/memory_game_data.dart';
import '../data/memory_score_repository.dart';

class _MemorySoundEffect {
  _MemorySoundEffect._();

  static final AudioPlayer _countdownPlayer = AudioPlayer();
  static final AudioPlayer _correctPlayer = AudioPlayer();

  static Future<void> playCountdownStart() async {
    try {
      await _countdownPlayer.stop();
      await _countdownPlayer.setVolume(1.0);
      await _countdownPlayer.setAsset('assets/sounds/memory/countdown.mp3');
      await _countdownPlayer.seek(Duration.zero);
      await _countdownPlayer.play();
    } catch (_) {}
  }

  static Future<void> stopCountdown() async {
    try {
      await _countdownPlayer.stop();
      await _countdownPlayer.seek(Duration.zero);
    } catch (_) {}
  }

  static Future<void> playCorrectAnswer() async {
    try {
      await _correctPlayer.stop();
      await _correctPlayer.setVolume(1.0);
      await _correctPlayer.setAsset('assets/sounds/memory/correct.mp3');
      await _correctPlayer.seek(Duration.zero);
      await _correctPlayer.play();
      await HapticFeedback.lightImpact();
    } catch (_) {}
  }
}

class _SequenceStep {
  const _SequenceStep({required this.item, required this.isSameAsPrevious});

  final MemoryQuestionItem item;
  final bool isSameAsPrevious;
}

class MemorySequencePlayPage extends StatefulWidget {
  const MemorySequencePlayPage({
    super.key,
    required this.levelSpec,
    this.questionCount = 10,
  });

  final MemoryLevelSpec levelSpec;
  final int questionCount;

  @override
  State<MemorySequencePlayPage> createState() => _MemorySequencePlayPageState();
}

class _MemorySequencePlayPageState extends State<MemorySequencePlayPage> {
  final Random _random = Random();
  late List<_SequenceStep> _sequence;
  Timer? _memorizeTimer;
  Timer? _elapsedTimer;

  int _stepIndex = 0;
  int _memorizeLeft = 0;
  int _correctCount = 0;
  int _wrongCount = 0;
  int _elapsedSeconds = 0;

  @override
  void initState() {
    super.initState();
    _startNewGame();
  }

  @override
  void dispose() {
    _memorizeTimer?.cancel();
    _elapsedTimer?.cancel();
    unawaited(_MemorySoundEffect.stopCountdown());
    super.dispose();
  }

  void _enterQuestionPhase() {
    _memorizeTimer?.cancel();
    unawaited(_MemorySoundEffect.stopCountdown());
    setState(() {
      _memorizeLeft = 0;
      _stepIndex = 1;
    });
  }

  void _startNewGame() {
    _memorizeTimer?.cancel();
    _elapsedTimer?.cancel();
    unawaited(_MemorySoundEffect.stopCountdown());

    final pool = widget.levelSpec.items;
    final steps = <_SequenceStep>[];

    final firstItem = pool[_random.nextInt(pool.length)];
    steps.add(_SequenceStep(item: firstItem, isSameAsPrevious: false));

    for (var i = 1; i <= widget.questionCount; i++) {
      final prev = steps[i - 1].item;
      final shouldBeSame = _random.nextBool();
      if (shouldBeSame || pool.length == 1) {
        steps.add(_SequenceStep(item: prev, isSameAsPrevious: true));
      } else {
        final candidates = pool.where((e) => e.id != prev.id).toList();
        final nextItem = candidates[_random.nextInt(candidates.length)];
        steps.add(_SequenceStep(item: nextItem, isSameAsPrevious: false));
      }
    }

    setState(() {
      _sequence = steps;
      _stepIndex = 0;
      _memorizeLeft = widget.levelSpec.memorizeSeconds;
      _correctCount = 0;
      _wrongCount = 0;
      _elapsedSeconds = 0;
    });

    unawaited(_MemorySoundEffect.playCountdownStart());

    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _elapsedSeconds++);
    });

    _memorizeTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_memorizeLeft <= 1) {
        timer.cancel();
        _enterQuestionPhase();
      } else {
        setState(() => _memorizeLeft--);
      }
    });
  }

  void _submitAnswer(bool userSaidSame) {
    final currentStep = _sequence[_stepIndex];
    if (userSaidSame == currentStep.isSameAsPrevious) {
      _correctCount++;
      unawaited(_MemorySoundEffect.playCorrectAnswer());
    } else {
      _wrongCount++;
    }

    if (_stepIndex >= widget.questionCount) {
      _finishGame();
      return;
    }

    setState(() {
      _stepIndex++;
    });
  }

  void _finishGame() {
    _memorizeTimer?.cancel();
    _elapsedTimer?.cancel();
    unawaited(_MemorySoundEffect.stopCountdown());

    MemoryScoreRepository.add(
      MemoryScoreRecord(
        userId: MemoryScoreRepository.currentUserId,
        level: widget.levelSpec.level,
        categoryName: widget.levelSpec.categoryName,
        moves: widget.questionCount,
        seconds: _elapsedSeconds,
        score: _correctCount,
        playedAt: DateTime.now(),
      ),
    );

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: Text(
            'เสร็จสิ้นระดับ ${widget.levelSpec.level}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: scheme.tertiary,
            ),
          ),
          content: Text(
            'หมวด: ${widget.levelSpec.categoryName}\n'
            'ถูก $_correctCount ข้อ\n'
            'ผิด $_wrongCount ข้อ',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                Navigator.of(context).pop();
              },
              child: const Text('เลือกระดับ'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _startNewGame();
              },
              child: const Text('เล่นอีกครั้ง'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isMemorizeFirstStep = _stepIndex == 0;
    final currentStep = _sequence[_stepIndex];

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const BackTextButton(),
                  Text(
                    isMemorizeFirstStep
                        ? 'เตรียมจำภาพ'
                        : 'ข้อที่ $_stepIndex / ${widget.questionCount}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      fontFamily: AppTheme.fontFamily,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'โจทย์\nทดสอบความจำ',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 38,
                  height: 1.25,
                  fontWeight: FontWeight.bold,
                  fontFamily: AppTheme.fontFamily,
                  color: scheme.tertiary,
                ),
              ),
              if (!isMemorizeFirstStep) ...[
                const SizedBox(height: 15),
                Text(
                  'รูปนี้ เหมือนกับรูปก่อนหน้านี้\nทุกประการหรือไม่?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    fontFamily: AppTheme.fontFamily,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 0.88,
                    child: Container(
                      decoration: BoxDecoration(
                        color: widget.levelSpec.monochromeBlue
                            ? const Color(0xFFE3F0FF)
                            : scheme.surface,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: scheme.shadow.withValues(alpha: 0.14),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: _QuestionImageView(
                        key: ValueKey(
                          'step_${_stepIndex}_${currentStep.item.id}',
                        ),
                        item: currentStep.item,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              if (isMemorizeFirstStep)
                GestureDetector(
                  onTap: _enterQuestionPhase,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'กรุณาจดจำรูปดังกล่าวไว้ ($_memorizeLeft วิ)',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        fontFamily: AppTheme.fontFamily,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              else
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _ChoiceMarkButton(
                      icon: Icons.close_rounded,
                      iconColor: scheme.error,
                      backgroundColor: scheme.surface,
                      onTap: () => _submitAnswer(false),
                    ),
                    const SizedBox(width: 48),
                    _ChoiceMarkButton(
                      icon: Icons.check_rounded,
                      iconColor: AppColors.green,
                      backgroundColor: scheme.surface,
                      onTap: () => _submitAnswer(true),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChoiceMarkButton extends StatelessWidget {
  const _ChoiceMarkButton({
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      height: 72,
      child: Material(
        color: backgroundColor,
        shape: const CircleBorder(),
        elevation: 3,
        shadowColor: Colors.black26,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Center(child: Icon(icon, size: 40, color: iconColor)),
        ),
      ),
    );
  }
}

class _QuestionImageView extends StatelessWidget {
  const _QuestionImageView({super.key, required this.item});

  final MemoryQuestionItem item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fallback = Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(item.fallbackIcon, size: 84, color: item.accentColor),
          const SizedBox(height: 12),
          Text(
            item.label,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );

    final asset = item.imageAsset;
    if (asset == null) return fallback;

    final isPng = asset.toLowerCase().endsWith('.png');
    final effectiveFit = item.fit ?? (isPng ? BoxFit.contain : BoxFit.cover);

    return ColoredBox(
      color: isPng ? Colors.white : Colors.transparent,
      child: Padding(
        padding: EdgeInsets.all(effectiveFit == BoxFit.contain ? 12 : 0),
        child: Image.asset(
          asset,
          width: double.infinity,
          height: double.infinity,
          fit: effectiveFit,
          errorBuilder: (_, _, _) => fallback,
        ),
      ),
    );
  }
}
