import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../user/data/user_repository.dart';
import '../data/medication_notification_service.dart';
import '../data/medication_storage_service.dart';
import 'add_medication_page.dart';

class MedicationProfile {
  const MedicationProfile({
    required this.id,
    required this.name,
    this.imageUrl,
    this.times = const [],
  });

  final String id;
  final String name;
  final String? imageUrl;
  final List<TimeOfDay> times;

  MedicationProfile copyWith({
    String? id,
    String? name,
    String? imageUrl,
    bool clearImage = false,
    List<TimeOfDay>? times,
  }) {
    return MedicationProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      imageUrl: clearImage ? null : (imageUrl ?? this.imageUrl),
      times: times ?? this.times,
    );
  }

  MedicationRecord toRecord() =>
      MedicationRecord(id: id, name: name, imageUrl: imageUrl, times: times);

  factory MedicationProfile.fromRecord(MedicationRecord record) =>
      MedicationProfile(
        id: record.id,
        name: record.name,
        imageUrl: record.imageUrl,
        times: record.times,
      );
}

class MedicationReminderPage extends ConsumerStatefulWidget {
  const MedicationReminderPage({
    super.key,
    this.initialMedications = const [],
    this.onAddTap,
    this.onMedicationTap,
  });

  /// เริ่มต้นเป็นลิสต์ว่าง [] เพื่อให้มีเฉพาะปุ่ม + เพิ่มการแจ้งเตือน
  final List<MedicationProfile> initialMedications;
  final VoidCallback? onAddTap;
  final ValueChanged<MedicationProfile>? onMedicationTap;

  @override
  ConsumerState<MedicationReminderPage> createState() =>
      _MedicationReminderPageState();
}

class _MedicationReminderPageState
    extends ConsumerState<MedicationReminderPage> {
  late final List<MedicationProfile> _medications = List.of(
    widget.initialMedications,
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
    final loaded = await MedicationStorageService.instance.loadMedications(
      userId: userId,
    );
    if (!mounted || _activeUserId != userId) return;
    final profiles = loaded.map(MedicationProfile.fromRecord).toList();
    setState(() {
      _medications
        ..clear()
        ..addAll(profiles);
    });

    if (syncAlerts) {
      try {
        await MedicationNotificationService.instance.syncAllMedications(loaded);
      } catch (_) {}
    }
  }

  Future<void> _persistAndSync() async {
    final userId = _activeUserId;
    final records = _medications.map((m) => m.toRecord()).toList();
    await MedicationStorageService.instance.saveMedications(
      records,
      userId: userId,
    );
    await MedicationNotificationService.instance.syncAllMedications(records);
  }

  Future<void> _applyAutoEdit(int index, MedicationFormResult result) async {
    if (index < 0 || index >= _medications.length || result.deleted) return;
    final current = _medications[index];
    final updated = current.copyWith(
      name: result.name,
      imageUrl: result.imagePath,
      clearImage: result.imagePath == null,
      times: result.times,
    );

    if (!mounted) return;
    setState(() {
      _medications[index] = updated;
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

    final result = await Navigator.of(context).push<MedicationFormResult>(
      MaterialPageRoute(builder: (_) => const AddMedicationPage()),
    );
    if (result == null || result.deleted || !mounted) return;

    final nextIndex = _medications.length + 1;
    final profile = MedicationProfile(
      id: 'med_${DateTime.now().millisecondsSinceEpoch}_$nextIndex',
      name: result.name,
      imageUrl: result.imagePath,
      times: result.times,
    );

    setState(() {
      _medications.add(profile);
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

  Future<void> _handleMedicationTap(int index, MedicationProfile item) async {
    if (widget.onMedicationTap != null) {
      widget.onMedicationTap!(item);
      return;
    }

    final result = await Navigator.of(context).push<MedicationFormResult>(
      MaterialPageRoute(
        builder: (_) => AddMedicationPage(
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
        _medications.removeAt(index);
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

  Widget _buildMedicationAvatar(BuildContext context, MedicationProfile med) {
    final scheme = Theme.of(context).colorScheme;
    final path = med.imageUrl;
    if (path == null || path.isEmpty) {
      return Icon(Icons.medication_rounded, size: 36, color: scheme.tertiary);
    }

    if (path.startsWith('http://') || path.startsWith('https://')) {
      return Image.network(
        path,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            Icon(Icons.medication_rounded, size: 36, color: scheme.tertiary),
      );
    }

    final file = File(path);
    return Image.file(
      file,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) =>
          Icon(Icons.medication_rounded, size: 36, color: scheme.tertiary),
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
            const PageTitle('การรับประทานยา'),
            const SizedBox(height: 28),
            Center(
              child: _CircleSlot(
                size: 112,
                label: 'เพิ่มการแจ้งเตือน',
                onTap: _handleAdd,
                child: Icon(
                  Icons.add_rounded,
                  size: 40,
                  color: scheme.onSurface,
                ),
              ),
            ),
            if (_medications.isNotEmpty) ...[
              const SizedBox(height: 36),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _medications.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 24,
                  childAspectRatio: 0.78,
                ),
                itemBuilder: (context, index) {
                  final med = _medications[index];
                  return _CircleSlot(
                    size: 92,
                    label: med.name,
                    onTap: () => _handleMedicationTap(index, med),
                    child: _buildMedicationAvatar(context, med),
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

class _CircleSlot extends StatelessWidget {
  const _CircleSlot({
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
