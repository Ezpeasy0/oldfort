import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../data/memory_game_data.dart';
import '../data/memory_score_repository.dart';
import 'memory_game_play.dart';

class MemoryGamePage extends StatelessWidget {
  const MemoryGamePage({
    super.key,
    this.onSelectLevel,
    this.onOpenStats,
    this.onOpenHowToPlay,
  });

  final void Function(int level)? onSelectLevel;
  final VoidCallback? onOpenStats;
  final VoidCallback? onOpenHowToPlay;

  void _handleLevelTap(BuildContext context, int level) {
    if (onSelectLevel != null) {
      onSelectLevel!(level);
      return;
    }
    final spec = memoryGameLevels[level - 1];
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MemorySequencePlayPage(levelSpec: spec),
      ),
    );
  }

  void _handleStatsTap(BuildContext context) {
    if (onOpenStats != null) {
      onOpenStats!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const MemoryScoreStatsPage()),
    );
  }

  void _handleHowToPlayTap(BuildContext context) {
    if (onOpenHowToPlay != null) {
      onOpenHowToPlay!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const MemoryHowToPlayPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final levelCardColor = isDark ? scheme.primaryContainer : AppColors.brown;
    final levelTextColor = isDark ? scheme.onSurface : scheme.onPrimary;
    final actionButtonColor = scheme.primary;
    final actionTextColor = scheme.onPrimary;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 20, 28, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: BackTextButton(),
              ),
              const SizedBox(height: 12),
              Text(
                'ระดับความยาก',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 38,
                  height: 1.2,
                  fontWeight: FontWeight.bold,
                  fontFamily: AppTheme.fontFamily,
                  color: scheme.tertiary,
                ),
              ),
              const SizedBox(height: 28),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 6,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 28,
                  mainAxisSpacing: 22,
                  childAspectRatio: 1.05,
                ),
                itemBuilder: (context, index) {
                  final level = index + 1;
                  return _LevelTileButton(
                    level: level,
                    backgroundColor: levelCardColor,
                    foregroundColor: levelTextColor,
                    onTap: () => _handleLevelTap(context, level),
                  );
                },
              ),
              const SizedBox(height: 36),
              Row(
                children: [
                  Expanded(
                    child: _BottomActionButton(
                      label: 'สถิติคะแนน',
                      backgroundColor: actionButtonColor,
                      foregroundColor: actionTextColor,
                      onTap: () => _handleStatsTap(context),
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: _BottomActionButton(
                      label: 'วิธีการเล่น',
                      backgroundColor: actionButtonColor,
                      foregroundColor: actionTextColor,
                      onTap: () => _handleHowToPlayTap(context),
                    ),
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

class _LevelTileButton extends StatelessWidget {
  const _LevelTileButton({
    required this.level,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onTap,
  });

  final int level;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(18),
      elevation: 3,
      shadowColor: Colors.black26,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Center(
          child: Text(
            '$level',
            style: TextStyle(
              fontSize: 78,
              height: 1.0,
              fontWeight: FontWeight.w500,
              fontFamily: AppTheme.fontFamily,
              color: foregroundColor,
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomActionButton extends StatelessWidget {
  const _BottomActionButton({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onTap,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: Material(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
        elevation: 3,
        shadowColor: Colors.black26,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w600,
                fontFamily: AppTheme.fontFamily,
                color: foregroundColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MemoryHowToPlayPage extends StatelessWidget {
  const MemoryHowToPlayPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: BackTextButton(),
            ),
            const SizedBox(height: 12),
            Text(
              'วิธีการเล่น',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.bold,
                color: scheme.tertiary,
              ),
            ),
            const SizedBox(height: 24),
            const _HowToStepCard(
              step: '1',
              title: 'จดจำภาพแรก',
              description: 'เมื่อเริ่มเกม ระบบจะแสดงภาพแรกและขึ้นข้อความ "กรุณาจดจำรูปดังกล่าวไว้" ให้สังเกตและจำภาพให้ดี',
            ),
            const SizedBox(height: 14),
            const _HowToStepCard(
              step: '2',
              title: 'ตอบว่าเหมือนภาพก่อนหน้าไหม',
              description: 'ในแต่ละข้อ ให้กดปุ่มกากบาท (✗) หากไม่เหมือนภาพก่อนหน้า หรือติ๊กถูก (✓) หากเหมือนภาพก่อนหน้า',
            ),
            const SizedBox(height: 14),
            const _HowToStepCard(
              step: '3',
              title: 'ทำต่อเนื่องจนครบ 10 ข้อ',
              description:
                  'ตอบคำถามวนไปจนครบ 10 ข้อ ระบบจะสรุปจำนวนข้อที่ถูกและผิดให้',
            ),
          ],
        ),
      ),
    );
  }
}

class _HowToStepCard extends StatelessWidget {
  const _HowToStepCard({
    required this.step,
    required this.title,
    required this.description,
  });

  final String step;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.brown,
            child: Text(
              step,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 17,
                    height: 1.4,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
