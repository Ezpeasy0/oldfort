import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../data/water_notification_service.dart';

class ExerciseFormResult {
  const ExerciseFormResult({
    required this.name,
    required this.times,
    this.imagePath,
    this.deleted = false,
  });

  final String name;
  final List<TimeOfDay> times;
  final String? imagePath;
  final bool deleted;
}

class AddExercisePage extends StatefulWidget {
  const AddExercisePage({
    super.key,
    this.initialName = '',
    this.initialTimes = const [],
    this.initialImagePath,
    this.isEditing = false,
    this.onChanged,
  });

  final String initialName;
  final List<TimeOfDay> initialTimes;
  final String? initialImagePath;
  final bool isEditing;
  final ValueChanged<ExerciseFormResult>? onChanged;

  @override
  State<AddExercisePage> createState() => _AddExercisePageState();
}

class _AddExercisePageState extends State<AddExercisePage> {
  late final TextEditingController _nameController = TextEditingController(
    text: widget.initialName,
  );
  late final List<TimeOfDay> _times = List.of(widget.initialTimes);
  late String? _imagePath = widget.initialImagePath;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_emitAutoSaveIfEditing);
  }

  @override
  void dispose() {
    _nameController.removeListener(_emitAutoSaveIfEditing);
    _nameController.dispose();
    super.dispose();
  }

  void _emitAutoSaveIfEditing() {
    if (!widget.isEditing || widget.onChanged == null) return;
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    widget.onChanged!(
      ExerciseFormResult(
        name: name,
        times: List.unmodifiable(_times),
        imagePath: _imagePath,
      ),
    );
  }

  Future<void> _pickTime({int? editIndex}) async {
    final baseTime = editIndex != null
        ? _times[editIndex]
        : (_times.isNotEmpty
              ? _times.last
              : const TimeOfDay(hour: 17, minute: 0));

    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: baseTime.hour, minute: baseTime.minute),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );

    if (picked == null || !mounted) return;
    final nextTime = TimeOfDay(hour: picked.hour, minute: picked.minute);

    setState(() {
      if (editIndex != null) {
        _times[editIndex] = nextTime;
      } else {
        _times.add(nextTime);
      }
    });
    _emitAutoSaveIfEditing();
  }

  void _removeTimeAt(int index) {
    setState(() {
      _times.removeAt(index);
    });
    _emitAutoSaveIfEditing();
  }

  Future<void> _pickImage() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      setState(() {
        _imagePath = picked.path;
      });
      _emitAutoSaveIfEditing();
    } on PlatformException {
      if (!mounted) return;
      showAppSnack(
        context,
        'ไม่สามารถเปิดคลังรูปภาพได้ กรุณาตรวจสอบสิทธิ์การเข้าถึง',
        isError: true,
      );
    }
  }

  void _clearImage() {
    setState(() {
      _imagePath = null;
    });
    _emitAutoSaveIfEditing();
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      showAppSnack(
        context,
        'กรุณากรอกประเภทหรือชื่อการออกกำลังกาย',
        isError: true,
      );
      return;
    }

    Navigator.of(context).pop(
      ExerciseFormResult(
        name: name,
        times: List.unmodifiable(_times),
        imagePath: _imagePath,
      ),
    );
  }

  void _delete() {
    Navigator.of(context).pop(
      ExerciseFormResult(
        name: _nameController.text.trim().isEmpty
            ? widget.initialName
            : _nameController.text.trim(),
        times: List.unmodifiable(_times),
        imagePath: _imagePath,
        deleted: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          children: [
            const BackTextButton(),
            const PageTitle('การออกกำลังกาย'),
            const SizedBox(height: 24),
            _FieldLabel('การออกกำลังกาย'),
            const SizedBox(height: 10),
            Material(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(16),
              elevation: 2,
              shadowColor: scheme.shadow,
              child: TextField(
                controller: _nameController,
                textInputAction: TextInputAction.done,
                style: TextStyle(
                  fontSize: 20,
                  fontFamily: AppTheme.fontFamily,
                  color: scheme.onSurface,
                ),
                decoration: InputDecoration(
                  hintText: 'เช่น วิ่ง, เดินเร็ว, โยคะ',
                  filled: true,
                  fillColor: scheme.surface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: scheme.secondary, width: 2),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            _FieldLabel('เวลาในการออกกำลังกาย'),
            const SizedBox(height: 14),
            Center(
              child: _CircleActionButton(
                size: 54,
                icon: Icons.add_rounded,
                iconSize: 28,
                onTap: () => _pickTime(),
              ),
            ),
            const SizedBox(height: 20),
            for (var i = 0; i < _times.length; i++) ...[
              _TimeSelectorRow(
                time: _times[i],
                onTap: () => _pickTime(editIndex: i),
                onRemove: () => _removeTimeAt(i),
              ),
              const SizedBox(height: 16),
            ],
            const SizedBox(height: 12),
            _FieldLabel('เลือกรูปโปรไฟล์'),
            const SizedBox(height: 14),
            _ProfileImageCard(
              imagePath: _imagePath,
              onTap: _pickImage,
              onClear: _imagePath == null ? null : _clearImage,
            ),
            const SizedBox(height: 36),
            Center(
              child: SizedBox(
                width: 210,
                height: 54,
                child: ElevatedButton(
                  onPressed: widget.isEditing ? _delete : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.isEditing
                        ? scheme.error
                        : scheme.primary,
                    foregroundColor: widget.isEditing
                        ? scheme.onError
                        : scheme.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 4,
                    shadowColor: scheme.shadow,
                  ),
                  child: Text(
                    widget.isEditing ? 'ลบการแจ้งเตือน' : 'เพิ่มการแจ้งเตือน',
                    style: const TextStyle(
                      fontSize: 20,
                      fontFamily: AppTheme.fontFamily,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Text(
      text,
      style: TextStyle(
        fontSize: 20,
        fontFamily: AppTheme.fontFamily,
        color: scheme.tertiary,
      ),
    );
  }
}

class _TimeSelectorRow extends StatelessWidget {
  const _TimeSelectorRow({
    required this.time,
    required this.onTap,
    required this.onRemove,
  });

  final TimeOfDay time;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final formatted = WaterNotificationService.formatTimeOfDay(time);

    return Row(
      children: [
        Expanded(
          child: Material(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(16),
            elevation: 2,
            shadowColor: scheme.shadow,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 15,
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
                      size: 28,
                      color: scheme.tertiary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        _CircleActionButton(
          size: 50,
          icon: Icons.remove_rounded,
          iconSize: 24,
          onTap: onRemove,
        ),
      ],
    );
  }
}

class _ProfileImageCard extends StatelessWidget {
  const _ProfileImageCard({
    required this.imagePath,
    required this.onTap,
    this.onClear,
  });

  final String? imagePath;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final file = imagePath != null ? File(imagePath!) : null;
    final hasFile = file != null && file.existsSync();

    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(20),
      elevation: 3,
      shadowColor: scheme.shadow,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          height: 196,
          width: double.infinity,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (hasFile)
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.file(
                    file,
                    width: double.infinity,
                    height: double.infinity,
                    fit: BoxFit.cover,
                  ),
                )
              else
                Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.add_rounded,
                    size: 40,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              if (hasFile && onClear != null)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Material(
                    color: scheme.scrim.withValues(alpha: 0.6),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onClear,
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: scheme.onPrimary,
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

class _CircleActionButton extends StatelessWidget {
  const _CircleActionButton({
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
            child: Icon(icon, size: iconSize, color: scheme.tertiary),
          ),
        ),
      ),
    );
  }
}
