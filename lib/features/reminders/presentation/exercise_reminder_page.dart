import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../user/data/user_repository.dart';
import '../data/exercise_notification_service.dart';
import '../data/exercise_storage_service.dart';
import 'add_exercise_page.dart';
import 'bmi_page.dart';

class ExerciseProfile {
  const ExerciseProfile({
    required this.id,
    required this.name,
    this.imageUrl,
    this.times = const [],
  });

  final String id;
  final String name;
  final String? imageUrl;
  final List<TimeOfDay> times;

  ExerciseProfile copyWith({
    String? id,
    String? name,
    String? imageUrl,
    bool clearImage = false,
    List<TimeOfDay>? times,
  }) {
    return ExerciseProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      imageUrl: clearImage ? null : (imageUrl ?? this.imageUrl),
      times: times ?? this.times,
    );
  }

  ExerciseRecord toRecord() =>
      ExerciseRecord(id: id, name: name, imageUrl: imageUrl, times: times);

  factory ExerciseProfile.fromRecord(ExerciseRecord record) => ExerciseProfile(
    id: record.id,
    name: record.name,
    imageUrl: record.imageUrl,
    times: record.times,
  );
}

class ExerciseReminderPage extends ConsumerStatefulWidget {
  const ExerciseReminderPage({
    super.key,
    this.initialExercises = const [],
    this.onAddTap,
    this.onExerciseTap,
    this.onBmiTap,
    this.bmiImageAsset = 'assets/images/reminder/bmi.png',
  });

  /// เริ่มต้นเป็นลิสต์ว่าง [] เพื่อให้มีเฉพาะปุ่ม + เพิ่มการแจ้งเตือน กับ คำนวณค่า BMI
  final List<ExerciseProfile> initialExercises;
  final VoidCallback? onAddTap;
  final ValueChanged<ExerciseProfile>? onExerciseTap;
  final VoidCallback? onBmiTap;
  final String? bmiImageAsset;

  @override
  ConsumerState<ExerciseReminderPage> createState() =>
      _ExerciseReminderPageState();
}

class _ExerciseReminderPageState extends ConsumerState<ExerciseReminderPage> {
  late final List<ExerciseProfile> _exercises = List.of(
    widget.initialExercises,
  );
  String? _activeUserId;
  bool _hasLoadedInitialUser = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => _switchUser(ref.read(currentUserProfileProvider).value?.uid),
    );
  }

  Future<void> _switchUser(String? userId, {bool syncAlerts = false}) async {
    _activeUserId = userId;
    final loaded = await ExerciseStorageService.instance.loadExercises(
      userId: userId,
    );
    if (!mounted || _activeUserId != userId) return;
    final profiles = loaded.map(ExerciseProfile.fromRecord).toList();
    setState(() {
      _exercises
        ..clear()
        ..addAll(profiles);
    });

    if (syncAlerts) {
      try {
        await ExerciseNotificationService.instance.syncAllExercises(loaded);
      } catch (_) {}
    }
  }

  Future<void> _persistAndSync() async {
    final userId = _activeUserId;
    final records = _exercises.map((e) => e.toRecord()).toList();
    await ExerciseStorageService.instance.saveExercises(
      records,
      userId: userId,
    );
    await ExerciseNotificationService.instance.syncAllExercises(records);
  }

  Future<void> _applyAutoEdit(int index, ExerciseFormResult result) async {
    if (index < 0 || index >= _exercises.length || result.deleted) return;
    final current = _exercises[index];
    final updated = current.copyWith(
      name: result.name,
      imageUrl: result.imagePath,
      clearImage: result.imagePath == null,
      times: result.times,
    );

    if (!mounted) return;
    setState(() {
      _exercises[index] = updated;
    });

    try {
      await _persistAndSync();
    } catch (_) {}
  }

  Future<void> _handleAdd() async {
    if (widget.onAddTap != null) {
      widget.onAddTap!();
      return;
    }

    final result = await Navigator.of(context).push<ExerciseFormResult>(
      MaterialPageRoute(builder: (_) => const AddExercisePage()),
    );
    if (result == null || result.deleted || !mounted) return;

    final nextIndex = _exercises.length + 1;
    final profile = ExerciseProfile(
      id: 'ex_${DateTime.now().millisecondsSinceEpoch}_$nextIndex',
      name: result.name,
      imageUrl: result.imagePath,
      times: result.times,
    );

    setState(() {
      _exercises.add(profile);
    });

    try {
      await _persistAndSync();
      if (!mounted) return;
      showAppSnack(context, 'เพิ่มและตั้งแจ้งเตือน "${profile.name}" แล้ว');
    } catch (e) {
      if (!mounted) return;
      showAppSnack(
        context,
        'บันทึกแล้ว แต่ตั้งการแจ้งเตือนไม่สำเร็จ: $e',
        isError: true,
      );
    }
  }

  Future<void> _handleExerciseTap(int index, ExerciseProfile item) async {
    if (widget.onExerciseTap != null) {
      widget.onExerciseTap!(item);
      return;
    }

    final result = await Navigator.of(context).push<ExerciseFormResult>(
      MaterialPageRoute(
        builder: (_) => AddExercisePage(
          initialName: item.name,
          initialTimes: item.times,
          initialImagePath: item.imageUrl,
          isEditing: true,
          onChanged: (changed) => _applyAutoEdit(index, changed),
        ),
      ),
    );
    if (result == null || !mounted) return;

    if (result.deleted) {
      setState(() {
        _exercises.removeAt(index);
      });
      try {
        await _persistAndSync();
        if (!mounted) return;
        showAppSnack(context, 'ลบการแจ้งเตือน "${item.name}" แล้ว');
      } catch (e) {
        if (!mounted) return;
        showAppSnack(context, 'ลบไม่สำเร็จ: $e', isError: true);
      }
    }
  }

  void _handleBmiTap() {
    if (widget.onBmiTap != null) {
      widget.onBmiTap!();
      return;
    }
    Navigator.of(context)
        .push<void>(MaterialPageRoute(builder: (_) => const BmiPage()));
  }

  Widget _buildExerciseAvatar(BuildContext context, ExerciseProfile item) {
    final scheme = Theme.of(context).colorScheme;
    final path = item.imageUrl;
    if (path == null || path.isEmpty) {
      return Icon(
        Icons.directions_run_rounded,
        size: 36,
        color: scheme.tertiary,
      );
    }

    if (path.startsWith('http://') || path.startsWith('https://')) {
      return Image.network(
        path,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Icon(
          Icons.directions_run_rounded,
          size: 36,
          color: scheme.tertiary,
        ),
      );
    }

    final file = File(path);
    return Image.file(
      file,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) =>
          Icon(Icons.directions_run_rounded, size: 36, color: scheme.tertiary),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final userId = ref.watch(currentUserProfileProvider).value?.uid;

    if (!_hasLoadedInitialUser || userId != _activeUserId) {
      _hasLoadedInitialUser = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && userId != _activeUserId) {
          _switchUser(userId, syncAlerts: true);
        }
      });
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          children: [
            const BackTextButton(),
            const PageTitle('การออกกำลังกาย'),
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _ExerciseCircleSlot(
                    size: 104,
                    label: 'เพิ่มการแจ้งเตือน',
                    onTap: _handleAdd,
                    child: Icon(
                      Icons.add_rounded,
                      size: 38,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _ExerciseCircleSlot(
                    size: 104,
                    label: 'คำนวณค่า BMI',
                    onTap: _handleBmiTap,
                    child: _BmiBadge(imageAsset: widget.bmiImageAsset),
                  ),
                ),
              ],
            ),
            if (_exercises.isNotEmpty) ...[
              const SizedBox(height: 36),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _exercises.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 24,
                  childAspectRatio: 0.78,
                ),
                itemBuilder: (context, index) {
                  final item = _exercises[index];
                  return _ExerciseCircleSlot(
                    size: 92,
                    label: item.name,
                    onTap: () => _handleExerciseTap(index, item),
                    child: _buildExerciseAvatar(context, item),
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

class _BmiBadge extends StatelessWidget {
  const _BmiBadge({this.imageAsset});

  final String? imageAsset;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final assetPath = imageAsset?.trim();

    if (assetPath != null && assetPath.isNotEmpty) {
      return Image.asset(
        assetPath,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, _, _) => _FallbackBmiBadge(scheme: scheme),
      );
    }

    return _FallbackBmiBadge(scheme: scheme);
  }
}

class _FallbackBmiBadge extends StatelessWidget {
  const _FallbackBmiBadge({required this.scheme});

  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: scheme.surfaceContainerHighest,
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.speed_rounded, size: 42, color: scheme.secondary),
          const SizedBox(height: 2),
          Text(
            'BMI',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              fontFamily: AppTheme.fontFamily,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExerciseCircleSlot extends StatelessWidget {
  const _ExerciseCircleSlot({
    required this.size,
    required this.label,
    required this.onTap,
    this.child,
  });

  final double size;
  final String label;
  final VoidCallback onTap;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: scheme.surface,
          shape: CircleBorder(
            side: BorderSide(color: scheme.tertiary, width: 1.5),
          ),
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
      ],
    );
  }
}
