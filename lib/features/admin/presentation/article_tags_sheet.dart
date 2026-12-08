import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../articles/data/article_repository.dart';

Future<void> showArticleTagsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => const _ArticleTagsSheet(),
  );
}

class _ArticleTagsSheet extends ConsumerStatefulWidget {
  const _ArticleTagsSheet();

  @override
  ConsumerState<_ArticleTagsSheet> createState() => _ArticleTagsSheetState();
}

class _ArticleTagsSheetState extends ConsumerState<_ArticleTagsSheet> {
  final _name = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool _taken(String name, List<ArticleTag> tags, {String? exceptId}) =>
      tags.any((t) => t.id != exceptId && t.name.trim() == name);

  Future<void> _add(List<ArticleTag> tags) async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      showAppSnack(context, 'กรุณากรอกชื่อหมวด', isError: true);
      return;
    }
    if (_taken(name, tags)) {
      showAppSnack(context, 'มีหมวด "$name" อยู่แล้ว', isError: true);
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(articleRepositoryProvider).addTag(name);
      _name.clear();
      if (mounted) showAppSnack(context, 'เพิ่มหมวด "$name" แล้ว');
    } on FirebaseException catch (e) {
      if (mounted) showAppSnack(context, 'เพิ่มหมวดไม่สำเร็จ (${e.code})', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _rename(ArticleTag tag, List<ArticleTag> tags) async {
    final controller = TextEditingController(text: tag.name);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('แก้ชื่อหมวด', textAlign: TextAlign.center),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: ArticleRepository.maxTagNameLength,
          style: const TextStyle(fontSize: 20),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('ยกเลิก'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('บันทึก'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.isEmpty || name == tag.name || !mounted) return;
    if (_taken(name, tags, exceptId: tag.id)) {
      showAppSnack(context, 'มีหมวด "$name" อยู่แล้ว', isError: true);
      return;
    }
    try {
      await ref.read(articleRepositoryProvider).renameTag(tag.id, name);
      if (mounted) showAppSnack(context, 'บันทึกแล้ว');
    } on FirebaseException catch (e) {
      if (mounted) showAppSnack(context, 'แก้ชื่อไม่สำเร็จ (${e.code})', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tags = ref.watch(articleTagsProvider);
    final articles = ref.watch(allArticlesProvider).value ?? const <Article>[];
    final list = tags.value ?? const <ArticleTag>[];

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'หมวดบทความ',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: scheme.tertiary),
            ),
            const SizedBox(height: 4),
            Text(
              'หมวดเหล่านี้คือตัวเลือกในหน้าบทความของสมาชิก',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: tags.isLoading && list.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : list.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Text(
                            'ยังไม่มีหมวด เพิ่มหมวดแรกด้านล่าง',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 18, color: scheme.onSurfaceVariant),
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          itemCount: list.length,
                          separatorBuilder: (context, index) =>
                              Divider(height: 1, color: scheme.outlineVariant),
                          itemBuilder: (context, i) {
                            final tag = list[i];
                            final count = articles.where((a) => a.tagIds.contains(tag.id)).length;
                            return ListTile(
                              contentPadding: const EdgeInsets.only(left: 4),
                              title: Text(tag.name, style: const TextStyle(fontSize: 20)),
                              subtitle: Text(
                                count == 0 ? 'ยังไม่มีบทความ' : '$count บทความ',
                                style: TextStyle(fontSize: 15, color: scheme.onSurfaceVariant),
                              ),
                              trailing: IconButton(
                                tooltip: 'แก้ชื่อหมวด',
                                onPressed: () => _rename(tag, list),
                                icon: Icon(Icons.edit_outlined, color: scheme.tertiary),
                              ),
                            );
                          },
                        ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _name,
                    maxLength: ArticleRepository.maxTagNameLength,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _busy ? null : _add(list),
                    style: const TextStyle(fontSize: 20),
                    decoration: const InputDecoration(hintText: 'ชื่อหมวดใหม่', counterText: ''),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(96, 56),
                  ),
                  onPressed: _busy ? null : () => _add(list),
                  icon: const Icon(Icons.add),
                  label: const Text('เพิ่ม'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
