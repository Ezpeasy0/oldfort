import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';

class MemoryScoreRecord {
  const MemoryScoreRecord({
    required this.userId,
    required this.level,
    required this.categoryName,
    required this.moves,
    required this.seconds,
    required this.score,
    required this.playedAt,
  });

  final String userId;
  final int level;
  final String categoryName;
  final int moves;
  final int seconds;
  final int score;
  final DateTime playedAt;

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'level': level,
    'categoryName': categoryName,
    'moves': moves,
    'seconds': seconds,
    'score': score,
    'playedAt': playedAt.toIso8601String(),
  };

  factory MemoryScoreRecord.fromJson(Map<String, dynamic> json) {
    return MemoryScoreRecord(
      userId: (json['userId'] as String?)?.trim().isNotEmpty == true
          ? json['userId'] as String
          : 'guest',
      level: (json['level'] as num?)?.toInt() ?? 1,
      categoryName: json['categoryName'] as String? ?? '',
      moves: (json['moves'] as num?)?.toInt() ?? 10,
      seconds: (json['seconds'] as num?)?.toInt() ?? 0,
      score: (json['score'] as num?)?.toInt() ?? 0,
      playedAt:
          DateTime.tryParse(json['playedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class MemoryScoreRepository {
  MemoryScoreRepository._();

  static const String _storageKey = 'oldfort_memory_score_records_by_user_v1';
  static final List<MemoryScoreRecord> _allRecords = <MemoryScoreRecord>[];
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);
  static String? _overrideUserId;
  static bool _initialized = false;
  static Future<void>? _initFuture;

  static String get currentUserId {
    final custom = _overrideUserId?.trim();
    if (custom != null && custom.isNotEmpty) return custom;
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid.trim();
      if (uid != null && uid.isNotEmpty) return uid;
    } catch (_) {}
    return 'guest';
  }

  static void setCurrentUserId(String? userId) {
    final normalized = userId?.trim();
    _overrideUserId = (normalized != null && normalized.isNotEmpty)
        ? normalized
        : null;
    revision.value++;
  }

  static List<MemoryScoreRecord> recordsForUser(String? userId) {
    if (!_initialized) {
      unawaited(init());
    }
    final targetId = (userId?.trim().isNotEmpty == true)
        ? userId!.trim()
        : currentUserId;
    return List<MemoryScoreRecord>.unmodifiable(
      _allRecords.where((r) => r.userId == targetId),
    );
  }

  static List<MemoryScoreRecord> get records => recordsForUser(currentUserId);

  static Future<void> init() {
    if (_initialized) return Future<void>.value();
    if (_initFuture != null) return _initFuture!;
    _initFuture = _loadFromPrefs();
    return _initFuture!;
  }

  static Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) {
        _initialized = true;
        return;
      }

      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        _initialized = true;
        return;
      }

      _allRecords
        ..clear()
        ..addAll(
          decoded.whereType().map(
            (e) => MemoryScoreRecord.fromJson(Map<String, dynamic>.from(e)),
          ),
        );
      _initialized = true;
      revision.value++;
    } catch (_) {
      _initialized = true;
    }
  }

  static Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = jsonEncode(_allRecords.map((r) => r.toJson()).toList());
      await prefs.setString(_storageKey, payload);
    } catch (_) {}
  }

  static Future<void> add(MemoryScoreRecord record) async {
    await init();
    final effectiveUserId = record.userId.trim().isNotEmpty
        ? record.userId.trim()
        : currentUserId;
    _allRecords.add(
      MemoryScoreRecord(
        userId: effectiveUserId,
        level: record.level,
        categoryName: record.categoryName,
        moves: record.moves,
        seconds: record.seconds,
        score: record.score,
        playedAt: record.playedAt,
      ),
    );
    revision.value++;
    await _persist();
  }

  static Future<void> clearForUser([String? userId]) async {
    await init();
    final targetId = (userId?.trim().isNotEmpty == true)
        ? userId!.trim()
        : currentUserId;
    _allRecords.removeWhere((r) => r.userId == targetId);
    revision.value++;
    await _persist();
  }
}

enum _StatsFilter { all, week, month }

class MemoryScoreStatsPage extends StatefulWidget {
  const MemoryScoreStatsPage({super.key});

  @override
  State<MemoryScoreStatsPage> createState() => _MemoryScoreStatsPageState();
}

class _MemoryScoreStatsPageState extends State<MemoryScoreStatsPage> {
  static const Color _correctBarColor = Color(0xFF43B02A);
  static const Color _wrongBarColor = Color(0xFF9E2A00);

  _StatsFilter _filter = _StatsFilter.all;

  @override
  void initState() {
    super.initState();
    unawaited(MemoryScoreRepository.init());
  }

  List<MemoryScoreRecord> _filteredRecords() {
    final all = MemoryScoreRepository.records.reversed.toList();
    final now = DateTime.now();
    switch (_filter) {
      case _StatsFilter.all:
        return all;
      case _StatsFilter.week:
        final cutoff = now.subtract(const Duration(days: 7));
        return all.where((r) => r.playedAt.isAfter(cutoff)).toList();
      case _StatsFilter.month:
        final cutoff = now.subtract(const Duration(days: 30));
        return all.where((r) => r.playedAt.isAfter(cutoff)).toList();
    }
  }

  String _filterLabel(_StatsFilter filter) {
    switch (filter) {
      case _StatsFilter.all:
        return 'ทุกครั้ง';
      case _StatsFilter.week:
        return 'สัปดาห์';
      case _StatsFilter.month:
        return 'เดือน';
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: ValueListenableBuilder<int>(
          valueListenable: MemoryScoreRepository.revision,
          builder: (context, _, _) {
            final records = _filteredRecords();

            return Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: BackTextButton(),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'สถิติคะแนน',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 38,
                      height: 1.2,
                      fontWeight: FontWeight.bold,
                      fontFamily: AppTheme.fontFamily,
                      color: scheme.tertiary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: scheme.onSurface, width: 1.5),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<_StatsFilter>(
                          value: _filter,
                          icon: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: scheme.onSurface,
                          ),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                            fontFamily: AppTheme.fontFamily,
                            color: scheme.onSurface,
                          ),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _filter = value);
                            }
                          },
                          items: _StatsFilter.values
                              .map(
                                (f) => DropdownMenuItem<_StatsFilter>(
                                  value: f,
                                  child: Text(_filterLabel(f)),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: records.isEmpty
                        ? Center(
                            child: Text(
                              'ยังไม่มีประวัติการเล่น\nลองเล่นเกมฝึกความจำเพื่อดูสถิติคะแนน',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 20,
                                fontFamily: AppTheme.fontFamily,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          )
                        : SingleChildScrollView(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 24,
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 32),
                                    child: RotatedBox(
                                      quarterTurns: 1,
                                      child: Text(
                                        'ครั้งที่',
                                        maxLines: 1,
                                        softWrap: false,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontFamily: AppTheme.fontFamily,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: Text(
                                          'คะแนน',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontFamily: AppTheme.fontFamily,
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Container(
                                        decoration: BoxDecoration(
                                          border: Border(
                                            top: BorderSide(
                                              color: scheme.outlineVariant,
                                              width: 2,
                                            ),
                                            left: BorderSide(
                                              color: scheme.outlineVariant,
                                              width: 2,
                                            ),
                                          ),
                                        ),
                                        padding: const EdgeInsets.fromLTRB(
                                          4,
                                          14,
                                          6,
                                          24,
                                        ),
                                        child: Column(
                                          children: [
                                            for (
                                              var i = 0;
                                              i < records.length;
                                              i++
                                            )
                                              Padding(
                                                padding: EdgeInsets.only(
                                                  bottom:
                                                      i == records.length - 1
                                                      ? 0
                                                      : 16,
                                                ),
                                                child: _AttemptBarRow(
                                                  attemptNumber: i + 1,
                                                  record: records[i],
                                                  correctColor:
                                                      _correctBarColor,
                                                  wrongColor: _wrongBarColor,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                  const SizedBox(height: 16),
                  const _LegendItem(
                    color: _correctBarColor,
                    label: 'จำนวนข้อที่ตอบถูก',
                  ),
                  const SizedBox(height: 12),
                  const _LegendItem(
                    color: _wrongBarColor,
                    label: 'จำนวนข้อที่ตอบผิด',
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AttemptBarRow extends StatelessWidget {
  const _AttemptBarRow({
    required this.attemptNumber,
    required this.record,
    required this.correctColor,
    required this.wrongColor,
  });

  final int attemptNumber;
  final MemoryScoreRecord record;
  final Color correctColor;
  final Color wrongColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final total = max(1, record.moves);
    final correct = record.score.clamp(0, total);
    final wrong = (total - correct).clamp(0, total);

    return Row(
      children: [
        SizedBox(
          width: 26,
          child: RotatedBox(
            quarterTurns: 1,
            child: Text(
              '$attemptNumber',
              maxLines: 1,
              softWrap: false,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                fontFamily: AppTheme.fontFamily,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Container(
            height: 36,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: scheme.onSurface, width: 1.8),
            ),
            clipBehavior: Clip.antiAlias,
            child: Row(
              children: [
                if (correct > 0)
                  Expanded(
                    flex: correct,
                    child: Container(
                      color: correctColor,
                      alignment: Alignment.center,
                      child: Text(
                        '$correct',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          fontFamily: AppTheme.fontFamily,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                if (wrong > 0)
                  Expanded(
                    flex: wrong,
                    child: Container(
                      color: wrongColor,
                      alignment: Alignment.center,
                      child: Text(
                        '$wrong',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          fontFamily: AppTheme.fontFamily,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: scheme.onSurface, width: 1.8),
          ),
        ),
        const SizedBox(width: 14),
        Text(
          label,
          style: TextStyle(
            fontSize: 20,
            fontFamily: AppTheme.fontFamily,
            color: scheme.onSurface,
          ),
        ),
      ],
    );
  }
}
