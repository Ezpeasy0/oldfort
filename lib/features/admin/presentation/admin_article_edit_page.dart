import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/net_image.dart';
import '../../articles/data/article_repository.dart';
import '../../chat/data/chat_repository.dart';
import '../../chat/presentation/image_picking.dart';
import 'admin_widgets.dart';
import 'article_tags_sheet.dart';

class AdminArticleEditPage extends ConsumerWidget {
  const AdminArticleEditPage({super.key, this.articleId});

  final String? articleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = articleId;
    if (id == null) return const AdminGuard(child: _ArticleForm());

    final article = ref.watch(articleProvider(id));
    return AdminGuard(
      child: article.when(
        loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (e, _) => _Message('โหลดบทความไม่สำเร็จ\n$e'),
        data: (a) => a == null ? const _Message('ไม่พบบทความนี้') : _ArticleForm(article: a),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const BackTextButton(),
              const Spacer(),
              Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20)),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArticleForm extends ConsumerStatefulWidget {
  const _ArticleForm({this.article});

  final Article? article;

  @override
  ConsumerState<_ArticleForm> createState() => _ArticleFormState();
}

class _ArticleFormState extends ConsumerState<_ArticleForm> {
  late final TextEditingController _title =
      TextEditingController(text: widget.article?.title ?? '');
  late final TextEditingController _body = TextEditingController(text: widget.article?.body ?? '');
  late final TextEditingController _source =
      TextEditingController(text: widget.article?.source ?? '');
  late final Set<String> _tagIds = {...?widget.article?.tagIds};
  PickedImage? _cover;
  bool _removeCover = false;
  bool _saving = false;
  bool _closing = false;

  bool get _isNew => widget.article == null;

  @override
  void initState() {
    super.initState();
    for (final c in [_title, _body, _source]) {
      c.addListener(_refresh);
    }
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _source.dispose();
    super.dispose();
  }

  bool get _dirty {
    final a = widget.article;
    final sameTags = _tagIds.length == (a?.tagIds.length ?? 0) &&
        _tagIds.containsAll(a?.tagIds ?? const <String>[]);
    return _title.text != (a?.title ?? '') ||
        _body.text != (a?.body ?? '') ||
        _source.text != (a?.source ?? '') ||
        !sameTags ||
        _cover != null ||
        _removeCover;
  }

  String? get _currentCoverUrl => _removeCover ? null : widget.article?.coverUrl;

  Future<void> _leave() async {
    if (_saving || _closing) return;
    if (_dirty) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('ออกโดยไม่บันทึก?', textAlign: TextAlign.center),
          content: const Text('สิ่งที่แก้ไขไว้จะหายไป', style: TextStyle(fontSize: 18)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('เขียนต่อ'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text('ออก', style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          ],
        ),
      );
      if (discard != true) return;
    }
    _close();
  }

  void _close() {
    if (!mounted) return;
    setState(() => _closing = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.pop();
    });
  }

  Future<void> _pickCover() async {
    try {
      final picked = await pickChatImage(ImageSource.gallery, maxSize: 1600);
      if (picked != null && mounted) {
        setState(() {
          _cover = picked;
          _removeCover = false;
        });
      }
    } catch (_) {
      if (mounted) showAppSnack(context, 'เปิดรูปภาพไม่สำเร็จ', isError: true);
    }
  }

  Future<void> _openTags() async {
    final before = {for (final t in ref.read(articleTagsProvider).value ?? const <ArticleTag>[]) t.id};
    await showArticleTagsSheet(context);
    if (!mounted) return;
    final after = ref.read(articleTagsProvider).value ?? const <ArticleTag>[];
    final added = after.where((t) => !before.contains(t.id)).map((t) => t.id);
    if (added.isNotEmpty) setState(() => _tagIds.addAll(added));
  }

  Future<void> _save(List<ArticleTag> tags) async {
    final title = _title.text.trim();
    final body = _body.text.trim();
    final tagIds = [
      for (final tag in tags)
        if (_tagIds.contains(tag.id)) tag.id,
    ];
    if (title.isEmpty) {
      showAppSnack(context, 'กรุณากรอกหัวข้อ', isError: true);
      return;
    }
    if (tagIds.isEmpty) {
      showAppSnack(context, 'กรุณาเลือกหมวดอย่างน้อย 1 หมวด', isError: true);
      return;
    }
    if (tagIds.length > ArticleRepository.maxTags) {
      showAppSnack(context, 'เลือกหมวดได้ไม่เกิน ${ArticleRepository.maxTags} หมวด', isError: true);
      return;
    }
    if (body.isEmpty) {
      showAppSnack(context, 'กรุณากรอกเนื้อหา', isError: true);
      return;
    }

    setState(() => _saving = true);
    if (_cover != null) showAppSnack(context, 'กำลังบันทึกและอัปโหลดรูปปก...');
    try {
      await ref.read(articleRepositoryProvider).saveArticle(
            id: widget.article?.id,
            title: title,
            body: body,
            tagIds: tagIds,
            source: _source.text,
            cover: _cover,
            removeCover: _removeCover,
            oldCoverUrl: widget.article?.coverUrl,
          );
      if (!mounted) return;
      showAppSnack(context, _isNew ? 'เพิ่มบทความแล้ว สมาชิกเห็นบทความนี้แล้ว' : 'บันทึกแล้ว');
      _close();
    } on FirebaseException catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showAppSnack(context, 'บันทึกไม่สำเร็จ (${e.code})', isError: true);
      }
    }
  }

  Widget _label(String text, [String? hint]) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text.rich(
        TextSpan(
          text: text,
          style: TextStyle(fontSize: 18, color: scheme.tertiary),
          children: [
            if (hint != null)
              TextSpan(
                text: '  $hint',
                style: TextStyle(fontSize: 15, color: scheme.onSurfaceVariant),
              ),
          ],
        ),
      ),
    );
  }

  Widget _coverBox() {
    final picked = _cover;
    final url = _currentCoverUrl;
    final Widget image;
    if (picked != null) {
      image = Image.memory(picked.bytes, fit: BoxFit.cover);
    } else if (url != null) {
      image = NetImage(url: url);
    } else {
      image = const ColoredBox(
        color: AppColors.brown,
        child: Center(child: Icon(Icons.description_outlined, size: 64, color: Colors.white)),
      );
    }
    final hasCover = picked != null || url != null;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: AspectRatio(
        aspectRatio: 2,
        child: Stack(
          fit: StackFit.expand,
          children: [
            image,
            Positioned(
              right: 8,
              bottom: 8,
              child: Row(
                children: [
                  if (hasCover) ...[
                    _CoverButton(
                      icon: Icons.delete_outline,
                      label: 'ลบรูป',
                      onTap: () => setState(() {
                        _cover = null;
                        _removeCover = widget.article?.coverUrl != null;
                      }),
                    ),
                    const SizedBox(width: 8),
                  ],
                  _CoverButton(
                    icon: Icons.photo_library_outlined,
                    label: hasCover ? 'เปลี่ยนรูปปก' : 'เลือกรูปปก',
                    onTap: _pickCover,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tagChips(List<ArticleTag> tags) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final tag in tags)
          FilterChip(
            label: Text(tag.name),
            selected: _tagIds.contains(tag.id),
            onSelected: (v) => setState(() => v ? _tagIds.add(tag.id) : _tagIds.remove(tag.id)),
            labelStyle: TextStyle(
              fontSize: 16,
              color: _tagIds.contains(tag.id) ? Colors.white : scheme.tertiary,
            ),
            checkmarkColor: Colors.white,
            selectedColor: AppColors.brown,
            backgroundColor: scheme.surface,
            side: BorderSide(
              color: _tagIds.contains(tag.id) ? AppColors.brown : scheme.outlineVariant,
            ),
            shape: const StadiumBorder(),
          ),
        ActionChip(
          avatar: Icon(Icons.add, size: 18, color: scheme.tertiary),
          label: const Text('เพิ่มหมวด'),
          labelStyle: TextStyle(fontSize: 16, color: scheme.tertiary),
          backgroundColor: Colors.transparent,
          side: BorderSide(color: scheme.tertiary, width: 1.5),
          shape: const StadiumBorder(),
          onPressed: _openTags,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final tags = ref.watch(articleTagsProvider).value ?? const <ArticleTag>[];
    const fieldStyle = TextStyle(fontSize: 19);

    return PopScope(
      canPop: _closing || (!_dirty && !_saving),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                  children: [
                    BackTextButton(onTap: _leave),
                    PageTitle(_isNew ? 'เขียนบทความ' : 'แก้ไขบทความ'),
                    _label('รูปปก'),
                    _coverBox(),
                    _label('หัวข้อ'),
                    TextField(
                      controller: _title,
                      maxLength: ArticleRepository.maxTitleLength,
                      maxLines: null,
                      style: fieldStyle,
                      decoration: const InputDecoration(counterText: ''),
                    ),
                    _label('หมวด', '(เลือกได้หลายหมวด)'),
                    _tagChips(tags),
                    _label('เนื้อหา', '(เว้นบรรทัดเพื่อขึ้นย่อหน้าใหม่)'),
                    TextField(
                      controller: _body,
                      maxLength: ArticleRepository.maxBodyLength,
                      minLines: 8,
                      maxLines: null,
                      keyboardType: TextInputType.multiline,
                      style: fieldStyle.copyWith(height: 1.5),
                      decoration: const InputDecoration(counterText: ''),
                    ),
                    _label('ที่มา', '(ไม่บังคับ)'),
                    TextField(
                      controller: _source,
                      maxLength: ArticleRepository.maxSourceLength,
                      maxLines: null,
                      style: fieldStyle,
                      decoration: const InputDecoration(counterText: ''),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _saving ? null : _leave,
                        child: const Text('ยกเลิก'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _saving ? null : () => _save(tags),
                        child: _saving
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(strokeWidth: 3),
                              )
                            : const Text('บันทึก'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CoverButton extends StatelessWidget {
  const _CoverButton({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.7),
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: Colors.white),
              const SizedBox(width: 6),
              Text(label, style: const TextStyle(fontSize: 15, color: Colors.white)),
            ],
          ),
        ),
      ),
    );
  }
}
