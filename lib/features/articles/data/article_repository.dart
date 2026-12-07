import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/firestore_streams.dart';
import '../../chat/data/chat_repository.dart';

class Article {
  const Article({
    required this.id,
    required this.title,
    required this.body,
    required this.tagIds,
    required this.published,
    this.coverUrl,
    this.source,
    this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final List<String> tagIds;
  final bool published;
  final String? coverUrl;
  final String? source;
  final DateTime? createdAt;

  List<String> get paragraphs => body
      .split(RegExp(r'\n\s*\n'))
      .map((p) => p.trim())
      .where((p) => p.isNotEmpty)
      .toList();

  factory Article.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return Article(
      id: doc.id,
      title: data['title'] as String? ?? '',
      body: data['body'] as String? ?? '',
      tagIds: (data['tagIds'] as List?)?.whereType<String>().toList() ?? const [],
      published: data['published'] as bool? ?? false,
      coverUrl: data['coverUrl'] as String?,
      source: data['source'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}

class ArticleTag {
  const ArticleTag({required this.id, required this.name, required this.order});

  final String id;
  final String name;
  final int order;

  factory ArticleTag.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return ArticleTag(
      id: doc.id,
      name: data['name'] as String? ?? '',
      order: (data['order'] as num?)?.toInt() ?? 0,
    );
  }
}

class ArticleRepository {
  ArticleRepository(this._db, this._storage);

  final FirebaseFirestore _db;
  final FirebaseStorage _storage;

  static const maxTitleLength = 150;
  static const maxBodyLength = 20000;
  static const maxSourceLength = 300;
  static const maxTagNameLength = 30;
  static const maxTags = 10;

  CollectionReference<Map<String, dynamic>> get _articles => _db.collection('articles');
  CollectionReference<Map<String, dynamic>> get _tags => _db.collection('articleTags');

  static List<Article> _newestFirst(QuerySnapshot<Map<String, dynamic>> snap) {
    final list = snap.docs.map(Article.fromDoc).toList();
    final now = DateTime.now();
    list.sort((a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now));
    return list;
  }

  Stream<List<Article>> watchPublished() => _articles
      .where('published', isEqualTo: true)
      .serverReadySnapshots()
      .map(_newestFirst);

  Stream<List<Article>> watchAll() => _articles.serverReadySnapshots().map(_newestFirst);

  Stream<Article?> watchArticle(String id) =>
      _articles.doc(id).snapshots().map((s) => s.exists ? Article.fromDoc(s) : null);

  Stream<List<ArticleTag>> watchTags() => _tags.snapshots().map((snap) {
        final tags = snap.docs.map(ArticleTag.fromDoc).toList()
          ..sort((a, b) => a.order.compareTo(b.order));
        return tags;
      });

  Future<void> saveArticle({
    String? id,
    required String title,
    required String body,
    required List<String> tagIds,
    String? source,
    PickedImage? cover,
    bool removeCover = false,
    String? oldCoverUrl,
  }) async {
    final ref = id == null ? _articles.doc() : _articles.doc(id);
    String? newUrl;
    if (cover != null) {
      final file = _storage.ref(
        'articles/${ref.id}/${DateTime.now().millisecondsSinceEpoch}.${cover.extension}',
      );
      await file.putData(cover.bytes, SettableMetadata(contentType: cover.contentType));
      newUrl = await file.getDownloadURL();
    }

    final cleanSource = source?.trim() ?? '';
    if (id == null) {
      await ref.set({
        'title': title,
        'body': body,
        'tagIds': tagIds,
        'published': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'coverUrl': ?newUrl,
        if (cleanSource.isNotEmpty) 'source': cleanSource,
      });
      return;
    }

    await ref.update({
      'title': title,
      'body': body,
      'tagIds': tagIds,
      'updatedAt': FieldValue.serverTimestamp(),
      'source': cleanSource.isEmpty ? FieldValue.delete() : cleanSource,
      if (newUrl != null)
        'coverUrl': newUrl
      else if (removeCover)
        'coverUrl': FieldValue.delete(),
    });
    if (newUrl != null || removeCover) await _deleteFile(oldCoverUrl);
  }

  Future<void> setPublished(String id, bool published) =>
      _articles.doc(id).update({'published': published});

  Future<String> addTag(String name) async {
    final snap = await _tags.get();
    var order = 0;
    for (final doc in snap.docs) {
      final o = (doc.data()['order'] as num?)?.toInt() ?? 0;
      if (o >= order) order = o + 1;
    }
    final ref = _tags.doc();
    await ref.set({
      'name': name,
      'order': order,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> renameTag(String id, String name) => _tags.doc(id).update({'name': name});

  Future<void> _deleteFile(String? url) async {
    if (url == null) return;
    try {
      await _storage.refFromURL(url).delete();
    } catch (_) {}
  }
}

final articleRepositoryProvider = Provider<ArticleRepository>(
  (ref) => ArticleRepository(FirebaseFirestore.instance, FirebaseStorage.instance),
);

final publishedArticlesProvider = StreamProvider.autoDispose<List<Article>>(
  (ref) => ref.watch(articleRepositoryProvider).watchPublished(),
);

final allArticlesProvider = StreamProvider.autoDispose<List<Article>>(
  (ref) => ref.watch(articleRepositoryProvider).watchAll(),
);

final articleProvider = StreamProvider.autoDispose.family<Article?, String>(
  (ref, id) => ref.watch(articleRepositoryProvider).watchArticle(id),
);

final articleTagsProvider = StreamProvider.autoDispose<List<ArticleTag>>(
  (ref) => ref.watch(articleRepositoryProvider).watchTags(),
);

String tagNames(List<String> tagIds, List<ArticleTag> tags) {
  final names = <String>[
    for (final tag in tags)
      if (tagIds.contains(tag.id)) tag.name,
  ];
  return names.join(', ');
}
