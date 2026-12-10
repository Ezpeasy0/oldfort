import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';

enum ReminderType {
  medication(
    title: 'แจ้งเตือนการรับประทานยา',
    image: 'assets/images/reminder/reminder_medication.png',
    icon: Icons.medication_rounded,
  ),
  water(
    title: 'แจ้งเตือนการดื่มน้ำ',
    image: 'assets/images/reminder/reminder_water.png',
    icon: Icons.water_drop_rounded,
  ),
  exercise(
    title: 'แจ้งเตือนการออกกำลังกาย',
    image: 'assets/images/reminder/reminder_exercise.png',
    icon: Icons.fitness_center_rounded,
  );

  const ReminderType({
    required this.title,
    required this.image,
    required this.icon,
  });

  final String title;
  final String image;
  final IconData icon;
}

class ReminderHubPage extends StatelessWidget {
  const ReminderHubPage({super.key, this.onSelectType});

  /// หากไม่ส่ง callback เข้ามา จะนำทางผ่าน GoRouter ตามประเภทที่เลือก
  final ValueChanged<ReminderType>? onSelectType;

  void _handleSelect(BuildContext context, ReminderType type) {
    if (onSelectType != null) {
      onSelectType!(type);
      return;
    }

    switch (type) {
      case ReminderType.medication:
        context.push(AppRoutes.medicationReminder);
      case ReminderType.water:
        context.push(AppRoutes.waterReminder);
      case ReminderType.exercise:
        context.push(AppRoutes.exerciseReminder);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          children: [
            const BackTextButton(),
            const PageTitle('การแจ้งเตือน'),
            const SizedBox(height: 24),
            for (final type in ReminderType.values) ...[
              _ReminderTypeCard(
                type: type,
                onTap: () => _handleSelect(context, type),
              ),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReminderTypeCard extends StatelessWidget {
  const _ReminderTypeCard({required this.type, required this.onTap});

  final ReminderType type;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        children: [
          Material(
            elevation: 4,
            shadowColor: scheme.shadow,
            color: scheme.surface,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: AspectRatio(
                aspectRatio: 2.15,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  child: Image.asset(
                    type.image,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => ColoredBox(
                      color: scheme.surface,
                      child: Center(
                        child: Icon(
                          type.icon,
                          size: 64,
                          color: scheme.tertiary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            type.title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontFamily: AppTheme.fontFamily,
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
