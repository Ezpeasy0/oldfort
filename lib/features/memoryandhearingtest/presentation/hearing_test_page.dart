import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../data/hearing_score_repository.dart';
import 'hearing_test_play.dart';

class HearingTestPage extends StatelessWidget {
  const HearingTestPage({super.key, this.onSelectLevel, this.onOpenStats});

  final void Function(int level)? onSelectLevel;
  final VoidCallback? onOpenStats;

  void _handleSelectLevel(BuildContext context, int level) {
    if (onSelectLevel != null) {
      onSelectLevel!(level);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HearingTestPlayPage(level: level),
      ),
    );
  }

  void _handleOpenStats(BuildContext context) {
    if (onOpenStats != null) {
      onOpenStats!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const HearingScoreStatsPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? scheme.primaryContainer : AppColors.brown;
    final cardTextColor = isDark ? scheme.onSurface : scheme.onTertiary;
    final statsButtonColor = isDark ? scheme.primaryContainer : scheme.primary;
    final statsTextColor = isDark ? scheme.onSurface : scheme.onPrimary;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(32, 20, 32, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: BackTextButton(),
              ),
              const SizedBox(height: 16),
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
              const SizedBox(height: 36),
              Expanded(
                child: Column(
                  children: [
                    Expanded(
                      child: _HearingLevelCard(
                        level: 1,
                        backgroundColor: cardColor,
                        foregroundColor: cardTextColor,
                        onTap: () => _handleSelectLevel(context, 1),
                      ),
                    ),
                    const SizedBox(height: 28),
                    Expanded(
                      child: _HearingLevelCard(
                        level: 2,
                        backgroundColor: cardColor,
                        foregroundColor: cardTextColor,
                        onTap: () => _handleSelectLevel(context, 2),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 36),
              Center(
                child: SizedBox(
                  width: 210,
                  height: 54,
                  child: Material(
                    color: statsButtonColor,
                    borderRadius: BorderRadius.circular(14),
                    elevation: 3,
                    shadowColor: scheme.shadow,
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => _handleOpenStats(context),
                      child: Center(
                        child: Text(
                          'สถิติคะแนน',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            fontFamily: AppTheme.fontFamily,
                            color: statsTextColor,
                          ),
                        ),
                      ),
                    ),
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

class _HearingLevelCard extends StatelessWidget {
  const _HearingLevelCard({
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
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: double.infinity,
      child: Material(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(18),
        elevation: 3,
        shadowColor: scheme.shadow,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: Text(
              '$level',
              style: TextStyle(
                fontSize: 82,
                height: 1.0,
                fontWeight: FontWeight.w500,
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
