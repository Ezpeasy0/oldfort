import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_widgets.dart';
import '../data/article_repository.dart';
import 'articles_page.dart';

class ArticleDetailPage extends ConsumerWidget {
  const ArticleDetailPage({super.key, required this.articleId});

  final String articleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final article = ref.watch(articleProvider(articleId));

    Widget message(String text) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 60),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, color: scheme.onSurfaceVariant),
          ),
        );

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          children: [
            const BackTextButton(),
            article.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => message('ไม่พบบทความนี้\nบทความอาจถูกซ่อนแล้ว'),
              data: (a) {
                if (a == null) return message('ไม่พบบทความนี้\nบทความอาจถูกซ่อนแล้ว');
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    Text(
                      a.title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        height: 1.35,
                        color: scheme.tertiary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: AspectRatio(
                        aspectRatio: 2,
                        child: ArticleCover(url: a.coverUrl, iconSize: 72),
                      ),
                    ),
                    const SizedBox(height: 24),
                    for (final paragraph in a.paragraphs)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: Text(
                          paragraph,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 20, height: 1.6, color: scheme.onSurface),
                        ),
                      ),
                    if (a.source != null) ...[
                      const SizedBox(height: 8),
                      Divider(color: scheme.outlineVariant),
                      const SizedBox(height: 8),
                      SelectableText(
                        'ที่มา: ${a.source}',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 16, color: scheme.onSurfaceVariant),
                      ),
                    ],
                    const SizedBox(height: 24),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
