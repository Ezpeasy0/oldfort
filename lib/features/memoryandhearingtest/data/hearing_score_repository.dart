import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';

class HearingScoreRecord {
  const HearingScoreRecord({
    required this.userId,
    required this.level,
    required this.totalQuestions,
    required this.score,
    required this.playedAt,
  });

  final String userId;
  final int level;
  final int totalQuestions;
  final int score;
  final DateTime playedAt;

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'level': level,
    'totalQuestions': totalQuestions,
    'score': score,
    'playedAt': playedAt.toIso8601String(),
  };

  factory HearingScoreRecord.fromJson(Map<String, dynamic> json) {
    return HearingScoreRecord(
      userId: (json['userId'] as String?)?.trim().isNotEmpty == true
          ? json['userId'] as String
          : 'guest',
      level: (json['level'] as num?)?.toInt() ?? 1,
      totalQuestions: (json['totalQuestions'] as num?)?.toInt() ?? 5,
      score: (json['score'] as num?)?.toInt() ?? 0,
      playedAt:
          DateTime.tryParse(json['playedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class HearingScoreRepository {
  HearingScoreRepository._();

  static const String _storageKey = 'oldfort_hearing_score_records_by_user_v1';
  static final List<HearingScoreRecord> _allRecords = <HearingScoreRecord>[];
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

  static List<HearingScoreRecord> recordsForUser(String? userId) {
    if (!_initialized) {
      unawaited(init());
    }
    final targetId = (userId?.trim().isNotEmpty == true)
        ? userId!.trim()
        : currentUserId;
    return List<HearingScoreRecord>.unmodifiable(
      _allRecords.where((r) => r.userId == targetId),
    );
  }

  static List<HearingScoreRecord> get records => recordsForUser(currentUserId);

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
            (e) => HearingScoreRecord.fromJson(Map<String, dynamic>.from(e)),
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

  static Future<void> add(HearingScoreRecord record) async {
    await init();
    final effectiveUserId = record.userId.trim().isNotEmpty
        ? record.userId.trim()
        : currentUserId;
    _allRecords.add(
      HearingScoreRecord(
        userId: effectiveUserId,
        level: record.level,
        totalQuestions: record.totalQuestions,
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

enum _HearingStatsFilter { all, week, month }

class HearingScoreStatsPage extends StatefulWidget {
  const HearingScoreStatsPage({super.key});

  @override
  State<HearingScoreStatsPage> createState() => _HearingScoreStatsPageState();
}

class _HearingScoreStatsPageState extends State<HearingScoreStatsPage> {
  static const Color _correctBarColor = Color(0xFF43B02A);
  static const Color _wrongBarColor = Color(0xFF9E2A00);

  _HearingStatsFilter _filter = _HearingStatsFilter.all;

  @override
  void initState() {
    super.initState();
    unawaited(HearingScoreRepository.init());
  }

  List<HearingScoreRecord> _filteredRecords() {
    final all = HearingScoreRepository.records.reversed.toList();
    final now = DateTime.now();
    switch (_filter) {
      case _HearingStatsFilter.all:
        return all;
      case _HearingStatsFilter.week:
        final cutoff = now.subtract(const Duration(days: 7));
        return all.where((r) => r.playedAt.isAfter(cutoff)).toList();
      case _HearingStatsFilter.month:
        final cutoff = now.subtract(const Duration(days: 30));
        return all.where((r) => r.playedAt.isAfter(cutoff)).toList();
    }
  }

  String _filterLabel(_HearingStatsFilter filter) {
    switch (filter) {
      case _HearingStatsFilter.all:
        return 'ทุกครั้ง';
      case _HearingStatsFilter.week:
        return 'สัปดาห์';
      case _HearingStatsFilter.month:
        return 'เดือน';
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: ValueListenableBuilder<int>(
          valueListenable: HearingScoreRepository.revision,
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
                        child: DropdownButton<_HearingStatsFilter>(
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
                          items: _HearingStatsFilter.values
                              .map(
                                (f) => DropdownMenuItem<_HearingStatsFilter>(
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
                              'ยังไม่มีประวัติการทดสอบ\nลองเลือกระดับความยาก 1 หรือ 2 เพื่อเริ่มทดสอบการได้ยิน',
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
                                                child: _HearingBarRow(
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
                  const _HearingLegendItem(
                    color: _correctBarColor,
                    label: 'จำนวนข้อที่ตอบถูก',
                  ),
                  const SizedBox(height: 12),
                  const _HearingLegendItem(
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

class _HearingBarRow extends StatelessWidget {
  const _HearingBarRow({
    required this.attemptNumber,
    required this.record,
    required this.correctColor,
    required this.wrongColor,
  });

  final int attemptNumber;
  final HearingScoreRecord record;
  final Color correctColor;
  final Color wrongColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final total = max(1, record.totalQuestions);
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

class _HearingLegendItem extends StatelessWidget {
  const _HearingLegendItem({required this.color, required this.label});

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
