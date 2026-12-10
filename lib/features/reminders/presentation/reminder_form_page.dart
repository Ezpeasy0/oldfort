import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/net_image.dart';
import '../../chat/data/chat_repository.dart';
import '../../chat/presentation/image_picking.dart';
import '../data/reminder_repository.dart';

class ReminderFormConfig {
  const ReminderFormConfig({
    required this.title,
    required this.nameLabel,
    required this.nameHint,
    required this.timeLabel,
    required this.emptyNameMessage,
    required this.defaultTime,
  });

  final String title;
  final String nameLabel;
  final String nameHint;
  final String timeLabel;
  final String emptyNameMessage;
  final TimeOfDay defaultTime;

  static const medication = ReminderFormConfig(
    title: 'การรับประทานยา',
    nameLabel: 'ชื่อยา',
    nameHint: 'กรอกชื่อยา',
    timeLabel: 'เวลาในการรับประทานยา',
    emptyNameMessage: 'กรุณากรอกชื่อยา',
    defaultTime: TimeOfDay(hour: 8, minute: 0),
  );

  static const exercise = ReminderFormConfig(
    title: 'การออกกำลังกาย',
    nameLabel: 'การออกกำลังกาย',
    nameHint: 'เช่น วิ่ง, เดินเร็ว, โยคะ',
    timeLabel: 'เวลาในการออกกำลังกาย',
    emptyNameMessage: 'กรุณากรอกประเภทหรือชื่อการออกกำลังกาย',
    defaultTime: TimeOfDay(hour: 17, minute: 0),
  );
}

class ReminderFormResult {
  const ReminderFormResult({
    required this.name,
    required this.times,
    this.newImage,
    this.removeImage = false,
    this.deleted = false,
  });

  final String name;
  final List<TimeOfDay> times;
  final PickedImage? newImage;
  final bool removeImage;
  final bool deleted;
}

class ReminderFormPage extends StatefulWidget {
  const ReminderFormPage({super.key, required this.config, this.existing});

  final ReminderFormConfig config;
  final Reminder? existing;

  @override
  State<ReminderFormPage> createState() => _ReminderFormPageState();
}

class _ReminderFormPageState extends State<ReminderFormPage> {
  late final TextEditingController _name =
      TextEditingController(text: widget.existing?.name ?? '');
  late final List<TimeOfDay> _times = sortedTimes(widget.existing?.times ?? const []);
  PickedImage? _newImage;
  bool _removeImage = false;
  bool _closing = false;

  bool get _isEditing => widget.existing != null;

  String? get _currentUrl => _removeImage ? null : widget.existing?.imageUrl;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _changed {
    final e = widget.existing;
    if (e == null) return false;
    return _name.text.trim() != e.name ||
        _times.map(formatTime).join(',') != sortedTimes(e.times).map(formatTime).join(',') ||
        _newImage != null ||
        _removeImage;
  }

  ReminderFormResult _result({bool deleted = false}) => ReminderFormResult(
        name: _name.text.trim(),
        times: List.unmodifiable(_times),
        newImage: _newImage,
        removeImage: _removeImage,
        deleted: deleted,
      );

  void _close([ReminderFormResult? result]) {
    if (_closing) return;
    setState(() => _closing = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop(result);
    });
  }

  void _leave() {
    if (_isEditing && _changed) {
      if (_name.text.trim().isEmpty) {
        showAppSnack(context, widget.config.emptyNameMessage, isError: true);
        return;
      }
      _close(_result());
      return;
    }
    _close();
  }

  Future<void> _pickTime({int? editIndex}) async {
    final base = editIndex != null
        ? _times[editIndex]
        : (_times.isNotEmpty ? _times.last : widget.config.defaultTime);
    final picked = await showTimePicker(
      context: context,
      initialTime: base,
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

  Future<void> _pickImage() async {
    try {
      final picked = await pickChatImage(ImageSource.gallery, maxSize: 800);
      if (picked == null || !mounted) return;
      setState(() {
        _newImage = picked;
        _removeImage = false;
      });
    } catch (_) {
      if (mounted) {
        showAppSnack(
          context,
          'ไม่สามารถเปิดคลังรูปภาพได้ กรุณาตรวจสอบสิทธิ์การเข้าถึง',
          isError: true,
        );
      }
    }
  }

  void _clearImage() {
    setState(() {
      _newImage = null;
      _removeImage = widget.existing?.imageUrl != null;
    });
  }

  void _submit() {
    if (_name.text.trim().isEmpty) {
      showAppSnack(context, widget.config.emptyNameMessage, isError: true);
      return;
    }
    if (_times.isEmpty) {
      showAppSnack(context, 'กรุณาเพิ่มเวลาอย่างน้อย 1 เวลา', isError: true);
      return;
    }
    _close(_result());
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ลบการแจ้งเตือน', textAlign: TextAlign.center),
        content: Text(
          'ลบการแจ้งเตือน "${widget.existing?.name}" ใช่หรือไม่',
          style: const TextStyle(fontSize: 18),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('ยกเลิก'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('ลบ', style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) _close(_result(deleted: true));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return PopScope(
      canPop: _closing || !_isEditing || !_changed,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            children: [
              BackTextButton(onTap: _leave),
              PageTitle(widget.config.title),
              const SizedBox(height: 24),
              _FieldLabel(widget.config.nameLabel),
              const SizedBox(height: 10),
              Material(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(16),
                elevation: 2,
                shadowColor: scheme.shadow,
                child: TextField(
                  controller: _name,
                  maxLength: ReminderRepository.maxNameLength,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(
                    fontSize: 20,
                    fontFamily: AppTheme.fontFamily,
                    color: scheme.onSurface,
                  ),
                  decoration: InputDecoration(
                    hintText: widget.config.nameHint,
                    counterText: '',
                    filled: true,
                    fillColor: scheme.surface,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
              _FieldLabel(widget.config.timeLabel),
              const SizedBox(height: 14),
              if (_times.length < ReminderRepository.maxTimes)
                Center(
                  child: CircleActionButton(
                    size: 54,
                    icon: Icons.add_rounded,
                    iconSize: 28,
                    onTap: () => _pickTime(),
                  ),
                ),
              const SizedBox(height: 20),
              for (var i = 0; i < _times.length; i++) ...[
                TimeSelectorRow(
                  time: _times[i],
                  onTap: () => _pickTime(editIndex: i),
                  onRemove: () => setState(() => _times.removeAt(i)),
                ),
                const SizedBox(height: 16),
              ],
              const SizedBox(height: 12),
              const _FieldLabel('เลือกรูปโปรไฟล์'),
              const SizedBox(height: 14),
              _ImageCard(
                newImage: _newImage,
                url: _currentUrl,
                onTap: _pickImage,
                onClear: _clearImage,
              ),
              const SizedBox(height: 36),
              Center(
                child: SizedBox(
                  width: 210,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _closing ? null : (_isEditing ? _delete : _submit),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(210, 54),
                      backgroundColor: _isEditing ? scheme.error : scheme.primary,
                      foregroundColor: _isEditing ? scheme.onError : scheme.onPrimary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 4,
                      shadowColor: scheme.shadow,
                    ),
                    child: Text(
                      _isEditing ? 'ลบการแจ้งเตือน' : 'เพิ่มการแจ้งเตือน',
                      style: const TextStyle(fontSize: 20, fontFamily: AppTheme.fontFamily),
                    ),
                  ),
                ),
              ),
              if (_isEditing) ...[
                const SizedBox(height: 12),
                Text(
                  'การแก้ไขจะบันทึกให้อัตโนมัติเมื่อกดย้อนกลับ',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: scheme.onSurfaceVariant),
                ),
              ],
              const SizedBox(height: 16),
            ],
          ),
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
    return Text(
      text,
      style: TextStyle(
        fontSize: 20,
        fontFamily: AppTheme.fontFamily,
        color: Theme.of(context).colorScheme.tertiary,
      ),
    );
  }
}

class TimeSelectorRow extends StatelessWidget {
  const TimeSelectorRow({
    super.key,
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
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      formatTime(time),
                      style: TextStyle(
                        fontSize: 20,
                        fontFamily: AppTheme.fontFamily,
                        color: scheme.onSurface,
                      ),
                    ),
                    Icon(Icons.keyboard_arrow_down_rounded, size: 28, color: scheme.tertiary),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        CircleActionButton(size: 50, icon: Icons.remove_rounded, iconSize: 24, onTap: onRemove),
      ],
    );
  }
}

class CircleActionButton extends StatelessWidget {
  const CircleActionButton({
    super.key,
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
          child: Center(child: Icon(icon, size: iconSize, color: scheme.tertiary)),
        ),
      ),
    );
  }
}

class _ImageCard extends StatelessWidget {
  const _ImageCard({
    required this.newImage,
    required this.url,
    required this.onTap,
    required this.onClear,
  });

  final PickedImage? newImage;
  final String? url;
  final VoidCallback onTap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final picked = newImage;
    final link = url;
    final Widget? image = picked != null
        ? Image.memory(picked.bytes, fit: BoxFit.cover)
        : link != null
            ? NetImage(url: link)
            : null;

    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(20),
      elevation: 3,
      shadowColor: scheme.shadow,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 196,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (image != null)
                image
              else
                Center(
                  child: Container(
                    width: 112,
                    height: 112,
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.add_rounded, size: 40, color: scheme.onSurfaceVariant),
                  ),
                ),
              if (image != null)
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
                        child: Icon(Icons.close_rounded, size: 20, color: scheme.onPrimary),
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
