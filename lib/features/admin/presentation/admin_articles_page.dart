import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../articles/data/article_repository.dart';
import '../../articles/presentation/articles_page.dart';
import 'admin_widgets.dart';
import 'article_tags_sheet.dart';

class AdminArticlesPage extends ConsumerStatefulWidget {
  const AdminArticlesPage({super.key});

  @override
  ConsumerState<AdminArticlesPage> createState() => _AdminArticlesPageState();
}

class _AdminArticlesPageState extends ConsumerState<AdminArticlesPage> {
  String? _tagId;

  Future<void> _setPublished(Article article, bool published) async {
    try {
      await ref.read(articleRepositoryProvider).setPublished(article.id, published);
    } on FirebaseException catch (e) {
      if (mounted) showAppSnack(context, 'เปลี่ยนสถานะไม่สำเร็จ (${e.code})', isError: true);
    }
  }

  Widget _chip(String label, String? id) {
    final scheme = Theme.of(context).colorScheme;
    final selected = _tagId == id;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        onSelected: (_) => setState(() => _tagId = id),
        labelStyle: TextStyle(fontSize: 16, color: selected ? Colors.white : scheme.tertiary),
        selectedColor: AppColors.brown,
        backgroundColor: scheme.surface,
        side: BorderSide(color: selected ? AppColors.brown : scheme.outlineVariant),
        shape: const StadiumBorder(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final articles = ref.watch(allArticlesProvider);
    final tags = ref.watch(articleTagsProvider).value ?? const <ArticleTag>[];
    final tagId = tags.any((t) => t.id == _tagId) ? _tagId : null;

    return AdminGuard(
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
                  children: [
                    const BackTextButton(),
                    const PageTitle('บทความสุขภาพ'),
                    const SizedBox(height: 6),
                    Center(
                      child: Text(
                        'แตะที่บทความเพื่อแก้ไข · บทความที่ซ่อนสมาชิกจะมองไม่เห็น',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 16, color: scheme.onSurfaceVariant),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _chip('ทั้งหมด', null),
                                for (final tag in tags) _chip(tag.name, tag.id),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: scheme.tertiary,
                            backgroundColor: scheme.surface,
                            side: BorderSide(color: scheme.outlineVariant),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () => showArticleTagsSheet(context),
                          icon: const Icon(Icons.tune_rounded),
                          label: const Text('หมวด', style: TextStyle(fontSize: 16)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    articles.when(
                      loading: () => const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (e, _) => Text('โหลดบทความไม่สำเร็จ\n$e'),
                      data: (list) {
                        final shown = tagId == null
                            ? list
                            : list.where((a) => a.tagIds.contains(tagId)).toList();
                        if (shown.isEmpty) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 40),
                            child: Text(
                              list.isEmpty ? 'ยังไม่มีบทความ กด "เขียนบทความ" เพื่อเริ่ม' : 'ไม่มีบทความในหมวดนี้',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 18, color: scheme.onSurfaceVariant),
                            ),
                          );
                        }
                        return Column(
                          children: [
                            for (final article in shown)
                              AdminCard(
                                onTap: () => context.push(AppRoutes.adminArticleEditPath(article.id)),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: SizedBox(
                                        width: 88,
                                        height: 56,
                                        child: ArticleCover(
                                          url: article.coverUrl,
                                          dimmed: !article.published,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            article.title,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(fontSize: 18, height: 1.3, color: scheme.onSurface),
                                          ),
                                          Text(
                                            'หมวด: ${tagNames(article.tagIds, tags)}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
                                          ),
                                          Text(
                                            article.published ? 'แสดงอยู่' : 'ซ่อนอยู่',
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: article.published
                                                  ? const Color(0xFF2F6B58)
                                                  : scheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Switch(
                                      value: article.published,
                                      onChanged: (v) => _setPublished(article, v),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 24, top: 8),
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => context.push(AppRoutes.adminArticleNew),
                  icon: const Icon(Icons.add),
                  label: const Text('เขียนบทความ'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
