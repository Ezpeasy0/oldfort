import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/net_image.dart';
import '../data/article_repository.dart';

class ArticlesPage extends ConsumerStatefulWidget {
  const ArticlesPage({super.key});

  @override
  ConsumerState<ArticlesPage> createState() => _ArticlesPageState();
}

class _ArticlesPageState extends ConsumerState<ArticlesPage> {
  String? _tagId;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final articles = ref.watch(publishedArticlesProvider);
    final tags = ref.watch(articleTagsProvider).value ?? const <ArticleTag>[];

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          children: [
            const BackTextButton(),
            const PageTitle('บทความสุขภาพ'),
            const SizedBox(height: 16),
            ...articles.when(
              loading: () => const [
                Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
              error: (e, _) => [Text('โหลดบทความไม่สำเร็จ\n$e')],
              data: (list) {
                final used = {for (final a in list) ...a.tagIds};
                final usedTags = tags.where((t) => used.contains(t.id)).toList();
                final tagId = usedTags.any((t) => t.id == _tagId) ? _tagId : null;
                final shown =
                    tagId == null ? list : list.where((a) => a.tagIds.contains(tagId)).toList();
                return [
                  if (usedTags.isNotEmpty) ...[
                    _TagDropdown(
                      tags: usedTags,
                      value: tagId,
                      onChanged: (v) => setState(() => _tagId = v),
                    ),
                    const SizedBox(height: 20),
                  ],
                  if (shown.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Text(
                        'ยังไม่มีบทความ',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 18, color: scheme.onSurfaceVariant),
                      ),
                    )
                  else
                    for (final article in shown)
                      ArticleCard(
                        article: article,
                        onTap: () => context.push(AppRoutes.articlePath(article.id)),
                      ),
                ];
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _TagDropdown extends StatelessWidget {
  const _TagDropdown({required this.tags, required this.value, required this.onChanged});

  final List<ArticleTag> tags;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Text('หมวดหมู่', style: TextStyle(fontSize: 20, color: scheme.tertiary)),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: scheme.outlineVariant, width: 1.5),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: value ?? '',
                isExpanded: true,
                iconSize: 32,
                borderRadius: BorderRadius.circular(12),
                style: TextStyle(
                  fontSize: 20,
                  color: scheme.onSurface,
                  fontFamily: AppTheme.fontFamily,
                ),
                items: [
                  const DropdownMenuItem<String>(value: '', child: Text('ทั้งหมด')),
                  for (final tag in tags)
                    DropdownMenuItem<String>(value: tag.id, child: Text(tag.name)),
                ],
                onChanged: (v) => onChanged(v == null || v.isEmpty ? null : v),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class ArticleCard extends StatelessWidget {
  const ArticleCard({super.key, required this.article, required this.onTap});

  final Article article;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        children: [
          Material(
            elevation: 4,
            shadowColor: Colors.black26,
            color: AppColors.brown,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: AspectRatio(
                aspectRatio: 2,
                child: ArticleCover(url: article.coverUrl, iconSize: 72),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            article.title,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, color: scheme.onSurface),
          ),
        ],
      ),
    );
  }
}

class ArticleCover extends StatelessWidget {
  const ArticleCover({super.key, required this.url, this.iconSize = 30, this.dimmed = false});

  final String? url;
  final double iconSize;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final icon = ColoredBox(
      color: dimmed ? AppColors.grey : AppColors.brown,
      child: Center(
        child: Icon(Icons.description_outlined, size: iconSize, color: Colors.white),
      ),
    );
    final link = url;
    final Widget child = link == null
        ? icon
        : NetImage(url: link, placeholder: icon, fallback: icon, showRetry: iconSize > 40);
    return dimmed ? Opacity(opacity: 0.45, child: child) : child;
  }
}
