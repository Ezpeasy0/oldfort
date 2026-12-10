import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/reminder_repository.dart';
import '../data/reminder_scheduler.dart';

class ReminderSyncer extends ConsumerStatefulWidget {
  const ReminderSyncer({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ReminderSyncer> createState() => _ReminderSyncerState();
}

class _ReminderSyncerState extends ConsumerState<ReminderSyncer> {
  @override
  void initState() {
    super.initState();
    ref.listenManual<AsyncValue<List<Reminder>>>(
      myRemindersProvider,
      (previous, next) {
        final list = next.value;
        if (list != null) ReminderScheduler.instance.sync(list);
      },
      fireImmediately: true,
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}