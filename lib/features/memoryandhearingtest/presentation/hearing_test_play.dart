import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../data/hearing_score_repository.dart';
import '../data/hearing_test_data.dart';

class _HearingAudioPlayer {
  _HearingAudioPlayer._();

  static AudioPlayer? _activeQuestionPlayer;
  static final AudioPlayer _effectPlayer = AudioPlayer();
  static Timer? _maxDurationTimer;
  static int _playSeq = 0;

  static Future<void> playAsset(
    String assetPath, {
    Duration? maxDuration = const Duration(seconds: 3),
  }) async {
    final seq = ++_playSeq;
    _maxDurationTimer?.cancel();
    await stopQuestionAudio();

    if (seq != _playSeq) return;

    final player = AudioPlayer();
    _activeQuestionPlayer = player;

    try {
      await player.setVolume(1.0);
      await player.setAsset(assetPath);
      if (seq != _playSeq) {
        await player.dispose();
        return;
      }

      if (maxDuration != null) {
        _maxDurationTimer = Timer(maxDuration, () {
          if (seq == _playSeq) {
            unawaited(stopQuestionAudio());
          }
        });
      }

      await player.play();
    } catch (e, st) {
      if (_activeQuestionPlayer == player) {
        _activeQuestionPlayer = null;
      }
      _maxDurationTimer?.cancel();
      unawaited(player.dispose());
      debugPrint('Hearing playAsset error ($assetPath): $e');
      debugPrint('$st');
    }
  }

  static Future<void> playCorrect() async {
    try {
      await _effectPlayer.stop();
      await _effectPlayer.setVolume(1.0);
      await _effectPlayer.setAsset('assets/sounds/memory/correct.mp3');
      await _effectPlayer.seek(Duration.zero);
      unawaited(_effectPlayer.play());
      await HapticFeedback.lightImpact();
    } catch (e) {
      debugPrint('Hearing playCorrect error: $e');
    }
  }

  static Future<void> stopQuestionAudio() async {
    _maxDurationTimer?.cancel();
    final player = _activeQuestionPlayer;
    _activeQuestionPlayer = null;
    if (player == null) return;
    try {
      await player.stop();
    } catch (_) {}
    try {
      await player.dispose();
    } catch (_) {}
  }

  static Future<void> stopAll() async {
    _playSeq++;
    await stopQuestionAudio();
    try {
      await _effectPlayer.stop();
      await _effectPlayer.seek(Duration.zero);
    } catch (_) {}
  }
}

class HearingTestPlayPage extends StatefulWidget {
  const HearingTestPlayPage({
    super.key,
    required this.level,
    this.totalQuestions = 5,
  });

  final int level;
  final int totalQuestions;

  @override
  State<HearingTestPlayPage> createState() => _HearingTestPlayPageState();
}

class _HearingTestPlayPageState extends State<HearingTestPlayPage> {
  static const int _level2SecondsPerQuestion = 10;
  static const int _level2MaxReplays = 2;
  static const Duration _maxClipDuration = Duration(seconds: 3);

  final Random _random = Random();
  late List<HearingRound> _rounds;
  Timer? _questionTimer;

  int _currentIndex = 0;
  int _selectedIndex = -1;
  int _secondsLeft = _level2SecondsPerQuestion;
  int _replaysUsed = 0;
  bool _isAdvancing = false;
  int _correctCount = 0;
  int _wrongCount = 0;

  bool get _isChallengeLevel => widget.level == 2;

  int get _remainingReplays =>
      (_level2MaxReplays - _replaysUsed).clamp(0, _level2MaxReplays);

  bool get _canReplay => !_isChallengeLevel || _remainingReplays > 0;

  List<HearingChoiceSpec> get _pool =>
      widget.level == 1 ? hearingLevel1Choices : hearingLevel2Choices;

  @override
  void initState() {
    super.initState();
    _initRounds();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _playCurrentSound();
      _startQuestionTimer();
    });
  }

  @override
  void dispose() {
    _questionTimer?.cancel();
    unawaited(_HearingAudioPlayer.stopAll());
    super.dispose();
  }

  void _initRounds() {
    final rounds = <HearingRound>[];
    final targetQueue = <HearingChoiceSpec>[];
    String? previousTargetAsset;

    HearingChoiceSpec nextTarget() {
      if (targetQueue.isEmpty) {
        targetQueue.addAll(_pool);
        targetQueue.shuffle(_random);
        if (targetQueue.length > 1 &&
            targetQueue.first.soundAsset == previousTargetAsset) {
          final duplicate = targetQueue.removeAt(0);
          targetQueue.insert(1, duplicate);
        }
      }
      final picked = targetQueue.removeAt(0);
      previousTargetAsset = picked.soundAsset;
      return picked;
    }

    for (var i = 0; i < widget.totalQuestions; i++) {
      final target = nextTarget();
      final distractors =
          _pool.where((item) => item.soundAsset != target.soundAsset).toList()
            ..shuffle(_random);

      final options = <HearingChoiceSpec>[target, ...distractors.take(3)]
        ..shuffle(_random);

      final targetIndex = options.indexWhere(
        (item) => item.soundAsset == target.soundAsset,
      );

      rounds.add(HearingRound(targetIndex: targetIndex, options: options));
    }

    _rounds = rounds;
  }

  void _startQuestionTimer() {
    _questionTimer?.cancel();
    if (!_isChallengeLevel) return;

    setState(() => _secondsLeft = _level2SecondsPerQuestion);

    _questionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_isAdvancing) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        unawaited(_handleTimeout());
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  Future<void> _handleTimeout() async {
    if (_isAdvancing) return;
    unawaited(_HearingAudioPlayer.stopQuestionAudio());
    setState(() {
      _isAdvancing = true;
      _selectedIndex = -1;
      _wrongCount++;
    });

    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    await _advanceOrFinish();
  }

  void _startTest() {
    _questionTimer?.cancel();
    unawaited(_HearingAudioPlayer.stopQuestionAudio());
    _initRounds();

    setState(() {
      _currentIndex = 0;
      _selectedIndex = -1;
      _replaysUsed = 0;
      _isAdvancing = false;
      _correctCount = 0;
      _wrongCount = 0;
    });

    _playCurrentSound();
    _startQuestionTimer();
  }

  void _playCurrentSound() {
    final round = _rounds[_currentIndex];
    final target = round.options[round.targetIndex];
    unawaited(
      _HearingAudioPlayer.playAsset(
        target.soundAsset,
        maxDuration: _maxClipDuration,
      ),
    );
  }

  void _handleReplayTap() {
    if (_isAdvancing || !_canReplay) return;
    if (_isChallengeLevel) {
      setState(() => _replaysUsed++);
    }
    _playCurrentSound();
  }

  Future<void> _selectChoice(int index) async {
    if (_isAdvancing) return;
    _questionTimer?.cancel();
    unawaited(_HearingAudioPlayer.stopQuestionAudio());

    final round = _rounds[_currentIndex];
    final isCorrect = index == round.targetIndex;

    setState(() {
      _selectedIndex = index;
      _isAdvancing = true;
    });

    if (isCorrect) {
      _correctCount++;
      unawaited(_HearingAudioPlayer.playCorrect());
    } else {
      _wrongCount++;
    }

    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    await _advanceOrFinish();
  }

  Future<void> _advanceOrFinish() async {
    if (_currentIndex + 1 >= widget.totalQuestions) {
      _finishTest();
      return;
    }

    setState(() {
      _currentIndex++;
      _selectedIndex = -1;
      _replaysUsed = 0;
      _isAdvancing = false;
    });
    _playCurrentSound();
    _startQuestionTimer();
  }

  void _finishTest() {
    _questionTimer?.cancel();
    unawaited(_HearingAudioPlayer.stopQuestionAudio());
    unawaited(
      HearingScoreRepository.add(
        HearingScoreRecord(
          userId: HearingScoreRepository.currentUserId,
          level: widget.level,
          totalQuestions: widget.totalQuestions,
          score: _correctCount,
          playedAt: DateTime.now(),
        ),
      ),
    );

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: Text(
            'เสร็จสิ้นระดับ ${widget.level}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontFamily: AppTheme.fontFamily,
              color: scheme.tertiary,
            ),
          ),
          content: Text(
            'ถูก $_correctCount ข้อ\nผิด $_wrongCount ข้อ',
            style: TextStyle(fontFamily: AppTheme.fontFamily),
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
                _startTest();
              },
              child: const Text('ทดสอบอีกครั้ง'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final round = _rounds[_currentIndex];

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 16, 28, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const BackTextButton(),
                  Text(
                    _isChallengeLevel
                        ? 'เหลือเวลา $_secondsLeft วิ'
                        : 'ข้อที่ ${_currentIndex + 1} / ${widget.totalQuestions}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      fontFamily: AppTheme.fontFamily,
                      color: (_isChallengeLevel && _secondsLeft <= 3)
                          ? scheme.error
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'โจทย์ฝึกการฟัง',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 38,
                  height: 1.15,
                  fontWeight: FontWeight.bold,
                  fontFamily: AppTheme.fontFamily,
                  color: scheme.tertiary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'เสียงดังกล่าวคือเสียงอะไร',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w500,
                  fontFamily: AppTheme.fontFamily,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _isChallengeLevel
                    ? (_canReplay
                          ? 'ระดับ 2 • ฟังซ้ำได้อีก $_remainingReplays ครั้ง'
                          : 'ระดับ 2 • ครบจำนวนครั้งที่ฟังซ้ำแล้ว')
                    : 'ระดับ 1 • ฟังซ้ำได้ไม่จำกัด',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  fontFamily: AppTheme.fontFamily,
                  color: (_isChallengeLevel && !_canReplay)
                      ? scheme.error
                      : scheme.primary,
                ),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 255),
                    child: AspectRatio(
                      aspectRatio: 1.08,
                      child: Material(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(24),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: _canReplay ? _handleReplayTap : null,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: _canReplay
                                    ? scheme.onSurface
                                    : scheme.outlineVariant,
                                width: 2.2,
                              ),
                            ),
                            child: Center(
                              child: Icon(
                                Icons.play_circle_outline_rounded,
                                size: 112,
                                color: _canReplay
                                    ? scheme.onSurface
                                    : scheme.onSurfaceVariant.withValues(
                                        alpha: 0.4,
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              for (var i = 0; i < round.options.length; i++) ...[
                _HearingChoicePill(
                  label: round.options[i].label,
                  isSelected: _selectedIndex == i,
                  onTap: () => _selectChoice(i),
                ),
                if (i < round.options.length - 1) const SizedBox(height: 15),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _HearingChoicePill extends StatelessWidget {
  const _HearingChoicePill({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final selectedFill = scheme.secondary.withValues(alpha: 0.35);
    final unselectedFill = scheme.surfaceContainerHighest;
    final selectedDot = scheme.secondary;
    final unselectedDot = scheme.surface;

    return Material(
      color: isSelected ? selectedFill : unselectedFill,
      elevation: 2,
      shadowColor: scheme.shadow,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: isSelected ? scheme.secondary : scheme.outlineVariant,
              width: isSelected ? 1.8 : 1.0,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w500,
                    fontFamily: AppTheme.fontFamily,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? selectedDot : unselectedDot,
                  border: Border.all(
                    color: isSelected
                        ? scheme.onSurface
                        : scheme.onSurfaceVariant,
                    width: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
