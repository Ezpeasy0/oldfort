import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/firestore_streams.dart';
import '../../chat/data/chat_repository.dart';
import '../../user/data/user_repository.dart';

enum ReminderKind { medication, water, exercise }

class Reminder {
  const Reminder({
    required this.id,
    required this.kind,
    required this.name,
    required this.times,
    this.imageUrl,
    this.createdAt,
  });

  final String id;
  final ReminderKind kind;
  final String name;
  final List<TimeOfDay> times;
  final String? imageUrl;
  final DateTime? createdAt;

  static ReminderKind? _kindOf(Object? raw) {
    for (final kind in ReminderKind.values) {
      if (kind.name == raw) return kind;
    }
    return null;
  }

  static Reminder? fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final kind = _kindOf(data?['type']);
    if (data == null || kind == null) return null;
    return Reminder(
      id: doc.id,
      kind: kind,
      name: data['name'] as String? ?? '',
      times: [
        for (final raw in (data['times'] as List?) ?? const [])
          ?parseTime(raw),
      ],
      imageUrl: data['imageUrl'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}

TimeOfDay? parseTime(Object? raw) {
  if (raw is! String) return null;
  final parts = raw.split(':');
  if (parts.length != 2) return null;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return null;
  if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
  return TimeOfDay(hour: hour, minute: minute);
}

String formatTime(TimeOfDay time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

List<TimeOfDay> sortedTimes(Iterable<TimeOfDay> times) {
  final unique = <String, TimeOfDay>{for (final t in times) formatTime(t): t};
  final keys = unique.keys.toList()..sort();
  return [for (final k in keys) unique[k]!];
}

class ReminderRepository {
  ReminderRepository(this._db, this._storage);

  final FirebaseFirestore _db;
  final FirebaseStorage _storage;

  static const waterId = 'water';
  static const maxNameLength = 60;
  static const maxTimes = 20;

  CollectionReference<Map<String, dynamic>> _reminders(String uid) =>
      _db.collection('users').doc(uid).collection('reminders');

  Stream<List<Reminder>> watch(String uid) => _reminders(uid).serverReadySnapshots().map((snap) {
        final list = [
          for (final doc in snap.docs)
            ?Reminder.fromDoc(doc),
        ];
        final now = DateTime.now();
        list.sort((a, b) => (a.createdAt ?? now).compareTo(b.createdAt ?? now));
        return list;
      });

  Future<void> save({
    required String uid,
    required ReminderKind kind,
    required String name,
    required List<TimeOfDay> times,
    Reminder? existing,
    PickedImage? newImage,
    bool removeImage = false,
  }) async {
    final ref = existing != null
        ? _reminders(uid).doc(existing.id)
        : kind == ReminderKind.water
            ? _reminders(uid).doc(waterId)
            : _reminders(uid).doc();

    String? newUrl;
    if (newImage != null) {
      final file = _storage.ref(
        'users/$uid/reminders/${ref.id}_${DateTime.now().millisecondsSinceEpoch}.${newImage.extension}',
      );
      await file.putData(newImage.bytes, SettableMetadata(contentType: newImage.contentType));
      newUrl = await file.getDownloadURL();
    }

    final timeList = [for (final t in sortedTimes(times)) formatTime(t)];
    if (existing == null) {
      await ref.set({
        'type': kind.name,
        'name': name,
        'times': timeList,
        'imageUrl': ?newUrl,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return;
    }

    await ref.update({
      'name': name,
      'times': timeList,
      'updatedAt': FieldValue.serverTimestamp(),
      if (newUrl != null)
        'imageUrl': newUrl
      else if (removeImage)
        'imageUrl': FieldValue.delete(),
    });
    if (newUrl != null || removeImage) await _deleteFile(existing.imageUrl);
  }

  Future<void> delete(String uid, Reminder reminder) async {
    await _reminders(uid).doc(reminder.id).delete();
    await _deleteFile(reminder.imageUrl);
  }

  Future<void> _deleteFile(String? url) async {
    if (url == null) return;
    try {
      await _storage.refFromURL(url).delete();
    } catch (_) {}
  }
}

final reminderRepositoryProvider = Provider<ReminderRepository>(
  (ref) => ReminderRepository(FirebaseFirestore.instance, FirebaseStorage.instance),
);

final myRemindersProvider = StreamProvider<List<Reminder>>((ref) {
  final uid = ref.watch(authUserProvider).value?.uid;
  if (uid == null) return Stream.value(const <Reminder>[]);
  return ref.watch(reminderRepositoryProvider).watch(uid);
});
