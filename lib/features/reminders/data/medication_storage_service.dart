import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MedicationRecord {
  const MedicationRecord({
    required this.id,
    required this.name,
    this.imageUrl,
    this.times = const [],
  });

  final String id;
  final String name;
  final String? imageUrl;
  final List<TimeOfDay> times;

  MedicationRecord copyWith({
    String? id,
    String? name,
    String? imageUrl,
    bool clearImage = false,
    List<TimeOfDay>? times,
  }) {
    return MedicationRecord(
      id: id ?? this.id,
      name: name ?? this.name,
      imageUrl: clearImage ? null : (imageUrl ?? this.imageUrl),
      times: times ?? this.times,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'imageUrl': imageUrl,
    'times': times.map((t) => {'hour': t.hour, 'minute': t.minute}).toList(),
  };

  factory MedicationRecord.fromJson(Map<String, dynamic> json) {
    final rawTimes = json['times'] as List<dynamic>? ?? const [];
    final parsedTimes = <TimeOfDay>[];
    for (final item in rawTimes) {
      if (item is Map<String, dynamic>) {
        final hour = item['hour'] as int?;
        final minute = item['minute'] as int?;
        if (hour != null &&
            minute != null &&
            hour >= 0 &&
            hour < 24 &&
            minute >= 0 &&
            minute < 60) {
          parsedTimes.add(TimeOfDay(hour: hour, minute: minute));
        }
      }
    }

    return MedicationRecord(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      imageUrl: json['imageUrl'] as String?,
      times: parsedTimes,
    );
  }
}

class MedicationStorageService {
  MedicationStorageService._();

  static final MedicationStorageService instance = MedicationStorageService._();

  static const _storageKeyPrefix = 'medication_profiles_v1';

  String _keyForUser(String? userId) {
    final normalized = userId?.trim();
    if (normalized == null || normalized.isEmpty) {
      return '${_storageKeyPrefix}_guest';
    }
    return '${_storageKeyPrefix}_$normalized';
  }

  Future<List<MedicationRecord>> loadMedications({String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_keyForUser(userId));
    if (rawList == null) return <MedicationRecord>[];

    final loaded = <MedicationRecord>[];
    for (final raw in rawList) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final record = MedicationRecord.fromJson(decoded);
        if (record.id.isNotEmpty && record.name.isNotEmpty) {
          loaded.add(record);
        }
      } catch (_) {}
    }
    return loaded;
  }

  Future<void> saveMedications(
    List<MedicationRecord> medications, {
    String? userId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = medications.map((m) => jsonEncode(m.toJson())).toList();
    await prefs.setStringList(_keyForUser(userId), encoded);
  }
}
