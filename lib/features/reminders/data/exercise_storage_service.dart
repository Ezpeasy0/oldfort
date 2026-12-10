import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ExerciseRecord {
  const ExerciseRecord({
    required this.id,
    required this.name,
    this.imageUrl,
    this.times = const [],
  });

  final String id;
  final String name;
  final String? imageUrl;
  final List<TimeOfDay> times;

  ExerciseRecord copyWith({
    String? id,
    String? name,
    String? imageUrl,
    bool clearImage = false,
    List<TimeOfDay>? times,
  }) {
    return ExerciseRecord(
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

  factory ExerciseRecord.fromJson(Map<String, dynamic> json) {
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

    return ExerciseRecord(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      imageUrl: json['imageUrl'] as String?,
      times: parsedTimes,
    );
  }
}

class ExerciseStorageService {
  ExerciseStorageService._();

  static final ExerciseStorageService instance = ExerciseStorageService._();

  static const _storageKeyPrefix = 'exercise_profiles_v1';

  String _keyForUser(String? userId) {
    final normalized = userId?.trim();
    if (normalized == null || normalized.isEmpty) {
      return '${_storageKeyPrefix}_guest';
    }
    return '${_storageKeyPrefix}_$normalized';
  }

  Future<List<ExerciseRecord>> loadExercises({String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_keyForUser(userId));
    if (rawList == null) return <ExerciseRecord>[];

    final loaded = <ExerciseRecord>[];
    for (final raw in rawList) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final record = ExerciseRecord.fromJson(decoded);
        if (record.id.isNotEmpty && record.name.isNotEmpty) {
          loaded.add(record);
        }
      } catch (_) {}
    }
    return loaded;
  }

  Future<void> saveExercises(
    List<ExerciseRecord> exercises, {
    String? userId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = exercises.map((e) => jsonEncode(e.toJson())).toList();
    await prefs.setStringList(_keyForUser(userId), encoded);
  }
}
