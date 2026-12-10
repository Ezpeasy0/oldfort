import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/net_image.dart';
import '../../user/data/user_repository.dart';
import '../data/reminder_repository.dart';
import '../data/reminder_scheduler.dart';
import 'bmi_page.dart';
import 'reminder_form_page.dart';

class ReminderListPage extends ConsumerStatefulWidget {
  const ReminderListPage({super.key, required this.kind});

  final ReminderKind kind;

  @override
  ConsumerState<ReminderListPage> createState() => _ReminderListPageState();
}

class _ReminderListPageState extends ConsumerState<ReminderListPage> {
  bool _busy = false;

  bool get _isExercise => widget.kind == ReminderKind.exercise;

  ReminderFormConfig get _config =>
      _isExercise ? ReminderFormConfig.exercise : ReminderFormConfig.medication;

  IconData get _icon => _isExercise ? Icons.directions_run_rounded : Icons.medication_rounded;

  Future<void> _run(Future<void> Function(String uid) task, String done) async {
    final uid = ref.read(authUserProvider).value?.uid;
    if (uid == null) return;
    setState(() => _busy = true);
    try {
      await task(uid);
      if (mounted) showAppSnack(context, done);
    } on FirebaseException catch (e) {
      if (mounted) showAppSnack(context, 'บันทึกไม่สำเร็จ (${e.code})', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _add() async {
    final result = await Navigator.of(context).push<ReminderFormResult>(
      MaterialPageRoute(builder: (_) => ReminderFormPage(config: _config)),
    );
    if (result == null || !mounted) return;
    await ReminderScheduler.instance.requestPermissionOnce();
    await _run(
      (uid) => ref.read(reminderRepositoryProvider).save(
            uid: uid,
            kind: widget.kind,
            name: result.name,
            times: result.times,
            newImage: result.newImage,
          ),
      'เพิ่มและตั้งแจ้งเตือน "${result.name}" แล้ว',
    );
  }

  Future<void> _open(Reminder item) async {
    final result = await Navigator.of(context).push<ReminderFormResult>(
      MaterialPageRoute(builder: (_) => ReminderFormPage(config: _config, existing: item)),
    );
    if (result == null || !mounted) return;
    final repo = ref.read(reminderRepositoryProvider);
    if (result.deleted) {
      await _run((uid) => repo.delete(uid, item), 'ลบการแจ้งเตือน "${item.name}" แล้ว');
      return;
    }
    await _run(
      (uid) => repo.save(
        uid: uid,
        kind: widget.kind,
        name: result.name,
        times: result.times,
        existing: item,
        newImage: result.newImage,
        removeImage: result.removeImage,
      ),
      'บันทึกการแก้ไขแล้ว',
    );
  }

  Widget _avatar(Reminder item) {
    final scheme = Theme.of(context).colorScheme;
    final icon = Icon(_icon, size: 36, color: scheme.tertiary);
    final url = item.imageUrl;
    if (url == null) return icon;
    return NetImage(
      url: url,
      width: 92,
      height: 92,
      placeholder: icon,
      fallback: icon,
      showRetry: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final reminders = ref.watch(myRemindersProvider);
    final items = (reminders.value ?? const <Reminder>[])
        .where((r) => r.kind == widget.kind)
        .toList();

    final addSlot = CircleSlot(
      size: _isExercise ? 104 : 112,
      label: 'เพิ่มการแจ้งเตือน',
      onTap: _busy ? null : _add,
      child: Icon(Icons.add_rounded, size: 40, color: scheme.onSurface),
    );

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          children: [
            const BackTextButton(),
            PageTitle(_config.title),
            const SizedBox(height: 28),
            if (_isExercise)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: addSlot),
                  const SizedBox(width: 16),
                  Expanded(
                    child: CircleSlot(
                      size: 104,
                      label: 'คำนวณค่า BMI',
                      onTap: () => Navigator.of(context).push<void>(
                        MaterialPageRoute(builder: (_) => const BmiPage()),
                      ),
                      child: Image.asset(
                        'assets/images/reminder/bmi.png',
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        errorBuilder: (_, _, _) =>
                            Icon(Icons.speed_rounded, size: 42, color: scheme.secondary),
                      ),
                    ),
                  ),
                ],
              )
            else
              Center(child: addSlot),
            if (_busy)
              const Padding(
                padding: EdgeInsets.only(top: 24),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (reminders.isLoading && reminders.value == null)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (items.isNotEmpty) ...[
              const SizedBox(height: 36),
              LayoutBuilder(
                builder: (context, constraints) {
                  final width = (constraints.maxWidth - 32) / 3;
                  return Wrap(
                    spacing: 16,
                    runSpacing: 24,
                    children: [
                      for (final item in items)
                        SizedBox(
                          width: width,
                          child: CircleSlot(
                            size: 92,
                            label: item.name,
                            caption: item.times.map(formatTime).join(', '),
                            onTap: _busy ? null : () => _open(item),
                            child: _avatar(item),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class CircleSlot extends StatelessWidget {
  const CircleSlot({
    super.key,
    required this.size,
    required this.label,
    required this.onTap,
    this.caption,
    this.child,
  });

  final double size;
  final String label;
  final String? caption;
  final VoidCallback? onTap;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: scheme.surface,
          shape: CircleBorder(side: BorderSide(color: scheme.tertiary, width: 1.5)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size,
              child: child == null ? null : Center(child: child),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 18,
            fontFamily: AppTheme.fontFamily,
            color: scheme.onSurface,
          ),
        ),
        if (caption != null && caption!.isNotEmpty)
          Text(
            caption!,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
          ),
      ],
    );
  }
}
