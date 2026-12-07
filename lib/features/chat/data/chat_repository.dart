import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/firestore_streams.dart';
import '../../friends/data/friend_repository.dart';

enum ChatType { community, private, group, support }

ChatType chatTypeOf(String chatId) {
  if (chatId.startsWith('community_')) return ChatType.community;
  if (chatId.startsWith('p_')) return ChatType.private;
  if (chatId.startsWith('support_')) return ChatType.support;
  return ChatType.group;
}

String supportChatId(String memberUid) => 'support_$memberUid';

DateTime? _toDate(Object? value) => value is Timestamp ? value.toDate() : null;

class ChatRoom {
  const ChatRoom({
    required this.id,
    required this.type,
    required this.name,
    required this.ownerId,
    required this.memberIds,
    required this.lastMessage,
    required this.lastMessageAt,
    required this.lastSenderId,
    required this.createdAt,
    required this.lastReadAt,
    this.photoUrl,
    this.status,
    this.lastAdminId,
    this.closedBy,
    this.hiddenAt = const {},
  });

  final String id;
  final ChatType type;
  final String name;
  final String? photoUrl;
  final String? ownerId;
  final List<String> memberIds;
  final String? lastMessage;
  final DateTime? lastMessageAt;
  final String? lastSenderId;
  final DateTime? createdAt;
  final Map<String, DateTime> lastReadAt;
  final String? status;
  final String? lastAdminId;
  final String? closedBy;
  final Map<String, DateTime> hiddenAt;

  bool isHiddenFor(String uid) {
    final hidden = hiddenAt[uid];
    if (hidden == null) return false;
    final last = lastMessageAt;
    return last == null || !last.isAfter(hidden);
  }

  bool get isClosed => status == 'closed';
  String get supportMemberUid => id.startsWith('support_') ? id.substring(8) : '';
  bool get waitingForAdmin =>
      type == ChatType.support && !isClosed && lastSenderId == supportMemberUid;

  factory ChatRoom.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final reads = <String, DateTime>{};
    final rawReads = data['lastReadAt'];
    if (rawReads is Map) {
      rawReads.forEach((key, value) {
        final at = _toDate(value);
        if (key is String && at != null) reads[key] = at;
      });
    }
    final hidden = <String, DateTime>{};
    final rawHidden = data['hiddenAt'];
    if (rawHidden is Map) {
      rawHidden.forEach((key, value) {
        final at = _toDate(value);
        if (key is String && at != null) hidden[key] = at;
      });
    }
    return ChatRoom(
      id: doc.id,
      type: chatTypeOf(doc.id),
      name: data['name'] as String? ?? '',
      ownerId: data['ownerId'] as String?,
      memberIds: List<String>.from(data['memberIds'] as List? ?? const []),
      lastMessage: data['lastMessage'] as String?,
      lastMessageAt: _toDate(data['lastMessageAt']),
      lastSenderId: data['lastSenderId'] as String?,
      createdAt: _toDate(data['createdAt']),
      lastReadAt: reads,
      photoUrl: data['photoUrl'] as String?,
      status: data['status'] as String?,
      lastAdminId: data['lastAdminId'] as String?,
      closedBy: data['closedBy'] as String?,
      hiddenAt: hidden,
    );
  }

  String otherMemberId(String myUid) =>
      memberIds.firstWhere((id) => id != myUid, orElse: () => '');

  bool isUnreadFor(String myUid) {
    final last = lastMessageAt;
    if (last == null || lastSenderId == myUid) return false;
    final read = lastReadAt[myUid];
    return read == null || read.isBefore(last);
  }

  int readersOf(DateTime sentAt, String senderId) {
    var count = 0;
    lastReadAt.forEach((uid, at) {
      if (uid == senderId || at.isBefore(sentAt)) return;
      if ((type == ChatType.private || type == ChatType.group) && !memberIds.contains(uid)) {
        return;
      }
      count++;
    });
    return count;
  }

  DateTime get sortTime => lastMessageAt ?? createdAt ?? DateTime(2000);
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.createdAt,
    required this.pending,
    this.type = 'text',
    this.mediaUrl,
    this.width,
    this.height,
    this.durationMs,
  });

  final String id;
  final String senderId;
  final String text;
  final DateTime? createdAt;
  final bool pending;
  final String type;
  final String? mediaUrl;
  final int? width;
  final int? height;
  final int? durationMs;

  bool get isImage => type == 'image' && mediaUrl != null;
  bool get isAudio => type == 'audio' && mediaUrl != null;
  bool get isVideo => type == 'video' && mediaUrl != null;
  bool get isSystem => type == 'system';

  factory ChatMessage.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return ChatMessage(
      id: doc.id,
      senderId: data['senderId'] as String? ?? '',
      text: data['text'] as String? ?? '',
      createdAt: _toDate(data['createdAt']),
      pending: doc.metadata.hasPendingWrites,
      type: data['type'] as String? ?? 'text',
      mediaUrl: data['mediaUrl'] as String?,
      width: (data['width'] as num?)?.toInt(),
      height: (data['height'] as num?)?.toInt(),
      durationMs: (data['durationMs'] as num?)?.toInt(),
    );
  }
}

class PickedImage {
  const PickedImage({
    required this.bytes,
    required this.contentType,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final String contentType;
  final int width;
  final int height;

  String get extension => switch (contentType) {
        'image/png' => 'png',
        'image/webp' => 'webp',
        _ => 'jpg',
      };
}

class ChatRepository {
  ChatRepository(this._db, this._storage);

  final FirebaseFirestore _db;
  final FirebaseStorage _storage;

  static const maxMessageLength = 1000;
  static const maxGroupMembers = 50;
  static const maxVoiceDuration = Duration(minutes: 2);
  static const maxVideoDuration = Duration(seconds: 60);
  static const maxVideoBytes = 100 * 1024 * 1024;

  CollectionReference<Map<String, dynamic>> get _chats => _db.collection('chats');

  DocumentReference<Map<String, dynamic>> _chat(String chatId) => _chats.doc(chatId);

  Stream<ChatRoom?> watchChat(String chatId) => _chat(chatId)
      .snapshots()
      .map((snap) => snap.exists ? ChatRoom.fromDoc(snap) : null);

  Stream<List<ChatMessage>> watchMessages(String chatId) => _chat(chatId)
      .collection('messages')
      .orderBy('createdAt', descending: true)
      .limit(200)
      .snapshots(includeMetadataChanges: true)
      .map((snap) => snap.docs.map(ChatMessage.fromDoc).toList());

  Stream<List<ChatRoom>> watchMyChats(String myUid) => _chats
      .where('memberIds', arrayContains: myUid)
      .serverReadySnapshots()
      .map((snap) {
        final rooms = snap.docs.map(ChatRoom.fromDoc).toList()
          ..sort((a, b) => b.sortTime.compareTo(a.sortTime));
        return rooms;
      });

  Stream<List<ChatRoom>> watchSupportChats() => _chats
      .where('type', isEqualTo: 'support')
      .serverReadySnapshots()
      .map((snap) {
        final rooms = snap.docs.map(ChatRoom.fromDoc).toList()
          ..sort((a, b) => b.sortTime.compareTo(a.sortTime));
        return rooms;
      });

  Future<void> startSupport(String memberUid, String actorUid) async {
    final chatId = supportChatId(memberUid);
    final ref = _chat(chatId);
    final snap = await ref.get();
    final batch = _db.batch();
    final common = <String, dynamic>{
      'status': 'open',
      'lastMessage': 'เริ่มการสนทนา',
      'lastMessageAt': FieldValue.serverTimestamp(),
      'lastSenderId': actorUid,
    };
    if (snap.exists) {
      batch.update(ref, {
        ...common,
        'lastAdminId': FieldValue.delete(),
        'closedBy': FieldValue.delete(),
        'lastReadAt.$actorUid': FieldValue.serverTimestamp(),
      });
    } else {
      batch.set(ref, {
        'type': 'support',
        ...common,
        'createdAt': FieldValue.serverTimestamp(),
        'lastReadAt': {actorUid: FieldValue.serverTimestamp()},
      });
    }
    batch.set(ref.collection('messages').doc(), {
      'senderId': actorUid,
      'type': 'system',
      'text': 'started',
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  Future<void> endSupport(String chatId, String adminUid) {
    final ref = _chat(chatId);
    final batch = _db.batch()
      ..update(ref, {
        'status': 'closed',
        'closedBy': adminUid,
        'lastMessage': 'จบการสนทนา',
        'lastMessageAt': FieldValue.serverTimestamp(),
        'lastSenderId': adminUid,
        'lastReadAt.$adminUid': FieldValue.serverTimestamp(),
      })
      ..set(ref.collection('messages').doc(), {
        'senderId': adminUid,
        'type': 'system',
        'text': 'closed',
        'createdAt': FieldValue.serverTimestamp(),
      });
    return batch.commit();
  }

  Future<void> hideChat(String chatId, String myUid) =>
      _chat(chatId).update({'hiddenAt.$myUid': FieldValue.serverTimestamp()});

  Future<String> ensurePrivateChat(String myUid, String friendUid) async {
    final chatId = 'p_${friendPairId(myUid, friendUid)}';
    final ref = _chat(chatId);
    final snap = await ref.get();
    if (!snap.exists) {
      await ref.set({
        'type': 'private',
        'memberIds': [myUid, friendUid]..sort(),
        'createdAt': FieldValue.serverTimestamp(),
        'lastReadAt': <String, dynamic>{},
      });
    }
    return chatId;
  }

  Future<String> createGroup({
    required String ownerUid,
    required List<String> memberUids,
    required String name,
  }) async {
    final ref = _chats.doc();
    await ref.set({
      'type': 'group',
      'name': name,
      'ownerId': ownerUid,
      'memberIds': {ownerUid, ...memberUids}.toList(),
      'createdAt': FieldValue.serverTimestamp(),
      'lastReadAt': <String, dynamic>{},
    });
    return ref.id;
  }

  Future<void> sendMessage(String chatId, String myUid, String text) {
    return _writeMessage(
      chatId,
      myUid,
      _chat(chatId).collection('messages').doc(),
      {'text': text},
      text.length > 100 ? '${text.substring(0, 100)}…' : text,
    );
  }

  Future<void> sendImage(String chatId, String myUid, PickedImage image) async {
    final messageRef = _chat(chatId).collection('messages').doc();
    final path = 'chats/$chatId/$myUid/${messageRef.id}.${image.extension}';
    final url = await _upload(path, image);
    await _writeMessage(
      chatId,
      myUid,
      messageRef,
      {
        'type': 'image',
        'mediaPath': path,
        'mediaUrl': url,
        'width': image.width,
        'height': image.height,
      },
      '📷 รูปภาพ',
    );
  }

  Future<void> sendAudio(
    String chatId,
    String myUid,
    String filePath,
    int durationMs,
  ) async {
    final messageRef = _chat(chatId).collection('messages').doc();
    final path = 'chats/$chatId/$myUid/${messageRef.id}.m4a';
    final url = await _uploadFile(path, filePath, 'audio/mp4');
    await _writeMessage(
      chatId,
      myUid,
      messageRef,
      {
        'type': 'audio',
        'mediaPath': path,
        'mediaUrl': url,
        'durationMs': durationMs,
      },
      '🎤 ข้อความเสียง',
    );
  }

  Future<void> sendVideo(
    String chatId,
    String myUid, {
    required String filePath,
    required int width,
    required int height,
    required int durationMs,
  }) async {
    final messageRef = _chat(chatId).collection('messages').doc();
    final path = 'chats/$chatId/$myUid/${messageRef.id}.mp4';
    final url = await _uploadFile(path, filePath, 'video/mp4');
    await _writeMessage(
      chatId,
      myUid,
      messageRef,
      {
        'type': 'video',
        'mediaPath': path,
        'mediaUrl': url,
        'width': width,
        'height': height,
        'durationMs': durationMs,
      },
      '🎬 วิดีโอ',
    );
  }

  Future<void> setGroupPhoto(String chatId, PickedImage image) async {
    final path =
        'groups/$chatId/${DateTime.now().millisecondsSinceEpoch}.${image.extension}';
    final url = await _upload(path, image);
    await _chat(chatId).update({'photoUrl': url});
  }

  Future<String> _upload(String path, PickedImage image) async {
    final ref = _storage.ref(path);
    await ref.putData(image.bytes, SettableMetadata(contentType: image.contentType));
    return ref.getDownloadURL();
  }

  Future<String> _uploadFile(String path, String filePath, String contentType) async {
    final ref = _storage.ref(path);
    await ref.putFile(File(filePath), SettableMetadata(contentType: contentType));
    return ref.getDownloadURL();
  }

  Future<void> _writeMessage(
    String chatId,
    String myUid,
    DocumentReference<Map<String, dynamic>> messageRef,
    Map<String, dynamic> content,
    String preview,
  ) async {
    try {
      await _commitMessage(chatId, myUid, messageRef, content, preview);
    } on FirebaseException catch (e) {

      if (e.code != 'permission-denied' || !await _messageSaved(messageRef, myUid)) {
        rethrow;
      }
    }
  }

  Future<bool> _messageSaved(
    DocumentReference<Map<String, dynamic>> messageRef,
    String myUid,
  ) async {
    try {
      final snap = await messageRef.get(const GetOptions(source: Source.server));
      return snap.exists && snap.data()?['senderId'] == myUid;
    } catch (_) {
      return false;
    }
  }

  Future<void> _commitMessage(
    String chatId,
    String myUid,
    DocumentReference<Map<String, dynamic>> messageRef,
    Map<String, dynamic> content,
    String preview,
  ) {
    final batch = _db.batch();
    batch.set(messageRef, {
      'senderId': myUid,
      ...content,
      'createdAt': FieldValue.serverTimestamp(),
    });
    final type = chatTypeOf(chatId);
    if (type != ChatType.community) {
      batch.update(_chat(chatId), {
        'lastMessage': preview,
        'lastMessageAt': FieldValue.serverTimestamp(),
        'lastSenderId': myUid,
        'lastReadAt.$myUid': FieldValue.serverTimestamp(),
        if (type == ChatType.support && chatId != supportChatId(myUid)) 'lastAdminId': myUid,
      });
    }
    return batch.commit();
  }

  Future<void> markRead(String chatId, String myUid) {
    if (chatTypeOf(chatId) == ChatType.community) {
      return _chat(chatId).set({
        'type': 'community',
        'lastReadAt': {myUid: FieldValue.serverTimestamp()},
      }, SetOptions(merge: true));
    }
    return _chat(chatId).update({'lastReadAt.$myUid': FieldValue.serverTimestamp()});
  }

  Future<void> renameGroup(String chatId, String name) =>
      _chat(chatId).update({'name': name});

  Future<void> addMembers(String chatId, List<String> uids) =>
      _chat(chatId).update({'memberIds': FieldValue.arrayUnion(uids)});

  Future<void> removeMember(String chatId, String uid) =>
      _chat(chatId).update({'memberIds': FieldValue.arrayRemove([uid])});

  Future<void> leaveGroup(String chatId, String myUid) =>
      _chat(chatId).update({'memberIds': FieldValue.arrayRemove([myUid])});

  Future<void> deleteGroup(String chatId) => _chat(chatId).delete();
}

final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => ChatRepository(FirebaseFirestore.instance, FirebaseStorage.instance),
);

final chatProvider = StreamProvider.autoDispose.family<ChatRoom?, String>(
  (ref, chatId) => ref.watch(chatRepositoryProvider).watchChat(chatId),
);

final messagesProvider =
    StreamProvider.autoDispose.family<List<ChatMessage>, String>(
  (ref, chatId) => ref.watch(chatRepositoryProvider).watchMessages(chatId),
);

final supportChatsProvider = StreamProvider.autoDispose<List<ChatRoom>>(
  (ref) => ref.watch(chatRepositoryProvider).watchSupportChats(),
);

final myChatsProvider = StreamProvider.autoDispose<List<ChatRoom>>((ref) {
  final uid = ref.watch(myUidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(chatRepositoryProvider).watchMyChats(uid);
});