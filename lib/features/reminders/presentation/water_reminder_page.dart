import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../user/data/user_repository.dart';
import '../data/reminder_repository.dart';
import '../data/reminder_scheduler.dart';

class WaterReminderPage extends ConsumerStatefulWidget {
  const WaterReminderPage({super.key});

  @override
  ConsumerState<WaterReminderPage> createState() => _WaterReminderPageState();
}

class _WaterReminderPageState extends ConsumerState<WaterReminderPage> {
  final List<TimeOfDay> _times = [];
  bool _loaded = false;
  bool _isSaving = false;

  Reminder? _water(List<Reminder>? list) {
    for (final r in list ?? const <Reminder>[]) {
      if (r.kind == ReminderKind.water) return r;
    }
    return null;
  }

  Future<void> _pickAndSetTime({int? editIndex}) async {
    final baseTime = editIndex != null
        ? _times[editIndex]
        : (_times.isNotEmpty ? _times.last : const TimeOfDay(hour: 8, minute: 0));

    final picked = await showTimePicker(
      context: context,
      initialTime: baseTime,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    final next = [..._times];
    if (editIndex != null) next.removeAt(editIndex);
    next.add(picked);
    setState(() {
      _times
        ..clear()
        ..addAll(sortedTimes(next));
    });
  }

  void _removeTimeAt(int index) {
    setState(() => _times.removeAt(index));
  }

  Future<void> _saveReminders() async {
    final uid = ref.read(authUserProvider).value?.uid;
    if (_isSaving || uid == null) return;
    setState(() => _isSaving = true);
    try {
      if (_times.isNotEmpty) await ReminderScheduler.instance.requestPermissionOnce();
      final existing = _water(ref.read(myRemindersProvider).value);
      final repo = ref.read(reminderRepositoryProvider);
      if (_times.isEmpty && existing != null) {
        await repo.delete(uid, existing);
      } else if (_times.isNotEmpty) {
        await repo.save(
          uid: uid,
          kind: ReminderKind.water,
          name: 'ดื่มน้ำ',
          times: _times,
          existing: existing,
        );
      }
      if (!mounted) return;
      showAppSnack(
        context,
        _times.isEmpty
            ? 'บันทึกแล้ว (ยกเลิกการแจ้งเตือนการดื่มน้ำทั้งหมด)'
            : 'บันทึกและตั้งแจ้งเตือนการดื่มน้ำ ${_times.length} เวลาแล้ว',
      );
    } on FirebaseException catch (e) {
      if (mounted) showAppSnack(context, 'บันทึกไม่สำเร็จ (${e.code})', isError: true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final reminders = ref.watch(myRemindersProvider);

    if (!_loaded && reminders.hasValue) {
      _loaded = true;
      _times.addAll(sortedTimes(_water(reminders.value)?.times ?? const []));
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          children: [
            const BackTextButton(),
            const PageTitle('การดื่มน้ำ'),
            const SizedBox(height: 24),
            Text(
              'เวลาในการดื่มน้ำ',
              style: TextStyle(
                fontSize: 20,
                fontFamily: AppTheme.fontFamily,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 16),
            if (!_loaded)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              if (_times.length < ReminderRepository.maxTimes)
                Center(
                  child: _RoundActionButton(
                    size: 56,
                    icon: Icons.add_rounded,
                    iconSize: 30,
                    onTap: () => _pickAndSetTime(),
                  ),
                ),
              const SizedBox(height: 24),
              for (var i = 0; i < _times.length; i++) ...[
                _TimeRowItem(
                  time: _times[i],
                  onEditTap: () => _pickAndSetTime(editIndex: i),
                  onRemoveTap: () => _removeTimeAt(i),
                ),
                const SizedBox(height: 14),
              ],
              const SizedBox(height: 20),
              Center(
                child: SizedBox(
                  width: 210,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveReminders,
                    child: _isSaving
                        ? SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: scheme.onPrimary,
                            ),
                          )
                        : const Text('บันทึก'),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TimeRowItem extends StatelessWidget {
  const _TimeRowItem({
    required this.time,
    required this.onEditTap,
    required this.onRemoveTap,
  });

  final TimeOfDay time;
  final VoidCallback onEditTap;
  final VoidCallback onRemoveTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final formatted = formatTime(time);

    return Row(
      children: [
        Expanded(
          child: Material(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(14),
            elevation: 2,
            shadowColor: scheme.shadow,
            child: InkWell(
              onTap: onEditTap,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      formatted,
                      style: TextStyle(
                        fontSize: 20,
                        fontFamily: AppTheme.fontFamily,
                        color: scheme.onSurface,
                      ),
                    ),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 26,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        _RoundActionButton(
          size: 46,
          icon: Icons.remove_rounded,
          iconSize: 24,
          onTap: onRemoveTap,
        ),
      ],
    );
  }
}

class _RoundActionButton extends StatelessWidget {
  const _RoundActionButton({
    required this.size,
    required this.icon,
    required this.iconSize,
    required this.onTap,
  });

  final double size;
  final IconData icon;
  final double iconSize;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Material(
      color: scheme.surface,
      shape: CircleBorder(side: BorderSide(color: scheme.tertiary, width: 1.5)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Center(
            child: Icon(icon, size: iconSize, color: scheme.onSurface),
          ),
        ),
      ),
    );
  }
}
