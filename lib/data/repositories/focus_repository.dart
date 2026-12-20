import 'package:drift/drift.dart';

import '../../domain/focus_summary.dart';
import '../../domain/focus_timer.dart' show kDefaultFocusMinutes, kDefaultRestMinutes,
    kMaxFocusMinutes, kMaxRestMinutes, kMinFocusMinutes, kMinRestMinutes;
import '../db/app_database.dart';

/// 专注钟的数据仓库：专注记录（`focus_sessions`）与时长偏好（`focus_prefs`）。
///
/// 时间字段统一以 epoch 毫秒落库；`createdAt` 用注入时钟，便于单测固定时间。
/// 口径：
/// - 专注开始插入一行 `completed=false`，到点写 `completed=true` + `ended_at`；
/// - 中途重置/退出写 `completed=false` + `ended_at`；
/// - 今日汇总只统计 `completed=true` 且 `started_at` 落在本地当天的记录，
///   分钟数取 `planned_minutes` 之和（休息段不入表、未完成不计数）。
class FocusRepository {
  FocusRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;

  /// 读时长偏好；没有行时回落到默认 25 / 5，越界值 clamp 到合法区间。
  Future<({int focusMinutes, int restMinutes})> readPrefs() async {
    final row = await (_db.select(_db.focusPrefs)
          ..where((t) => t.id.equals(1)))
        .getSingleOrNull();
    if (row == null) {
      return (focusMinutes: kDefaultFocusMinutes, restMinutes: kDefaultRestMinutes);
    }
    return (
      focusMinutes: row.focusMinutes.clamp(
        kMinFocusMinutes,
        kMaxFocusMinutes,
      ),
      restMinutes: row.restMinutes.clamp(kMinRestMinutes, kMaxRestMinutes),
    );
  }

  /// 写时长偏好（upsert 单行 id=1）。越界抛 [ArgumentError]。
  Future<void> writePrefs({
    required int focusMinutes,
    required int restMinutes,
  }) async {
    _checkFocusMinutes(focusMinutes);
    _checkRestMinutes(restMinutes);
    await _db.into(_db.focusPrefs).insertOnConflictUpdate(
          FocusPrefsCompanion.insert(
            id: const Value(1),
            focusMinutes: Value(focusMinutes),
            restMinutes: Value(restMinutes),
            updatedAt: _clock().millisecondsSinceEpoch,
          ),
        );
  }

  /// 开始一次专注：先把历史遗留的未结束记录（进程被杀等）按本次开始时间收口为
  /// 未完成，再插入新行。返回新行 id。
  Future<int> startSession({
    required DateTime startedAt,
    required int plannedMinutes,
  }) async {
    _checkFocusMinutes(plannedMinutes);
    final startedMs = startedAt.millisecondsSinceEpoch;
    await (_db.update(_db.focusSessions)
          ..where((t) => t.completed.equals(false) & t.endedAt.isNull()))
        .write(FocusSessionsCompanion(endedAt: Value<int?>(startedMs)));
    return _db.into(_db.focusSessions).insert(
          FocusSessionsCompanion.insert(
            startedAt: startedMs,
            plannedMinutes: plannedMinutes,
            completed: const Value(false),
            createdAt: _clock().millisecondsSinceEpoch,
          ),
        );
  }

  /// 专注到点：写完成标记与实际到点时间（不是写库时间）。
  Future<void> completeSession(int id, {required DateTime endedAt}) async {
    await (_db.update(_db.focusSessions)..where((t) => t.id.equals(id))).write(
      FocusSessionsCompanion(
        endedAt: Value<int?>(endedAt.millisecondsSinceEpoch),
        completed: const Value(true),
      ),
    );
  }

  /// 中途重置 / 退出：记为未完成（只更新尚未完成的记录，不会把已完成记录降级）。
  Future<void> abandonSession(int id, {required DateTime endedAt}) async {
    await (_db.update(_db.focusSessions)
          ..where((t) => t.id.equals(id) & t.completed.equals(false)))
        .write(
      FocusSessionsCompanion(
        endedAt: Value<int?>(endedAt.millisecondsSinceEpoch),
        completed: const Value(false),
      ),
    );
  }

  /// 今日汇总：`completed=true` 且 `started_at` 落在本地当天 `[00:00, 次日00:00)`。
  Future<FocusTodaySummary> todaySummary(DateTime now) async {
    final dayStart = DateTime(now.year, now.month, now.day);
    final dayEnd = DateTime(now.year, now.month, now.day + 1);
    final rows = await (_db.select(_db.focusSessions)
          ..where(
            (t) =>
                t.completed.equals(true) &
                t.startedAt.isBiggerOrEqualValue(
                  dayStart.millisecondsSinceEpoch,
                ) &
                t.startedAt.isSmallerThanValue(dayEnd.millisecondsSinceEpoch),
          ))
        .get();
    var minutes = 0;
    for (final row in rows) {
      minutes += row.plannedMinutes;
    }
    return FocusTodaySummary(count: rows.length, minutes: minutes);
  }

  /// 按 id 查一条记录（测试/核对用）。
  Future<FocusSession?> byId(int id) =>
      (_db.select(_db.focusSessions)..where((t) => t.id.equals(id)))
          .getSingleOrNull();

  /// 全部记录，按 id 升序（测试/核对用）。
  Future<List<FocusSession>> all() {
    final q = _db.select(_db.focusSessions)
      ..orderBy([(t) => OrderingTerm(expression: t.id)]);
    return q.get();
  }

  static void _checkFocusMinutes(int minutes) {
    if (minutes < kMinFocusMinutes || minutes > kMaxFocusMinutes) {
      throw ArgumentError.value(
        minutes,
        'focusMinutes',
        '专注时长只能是 $kMinFocusMinutes–$kMaxFocusMinutes 分钟',
      );
    }
  }

  static void _checkRestMinutes(int minutes) {
    if (minutes < kMinRestMinutes || minutes > kMaxRestMinutes) {
      throw ArgumentError.value(
        minutes,
        'restMinutes',
        '休息时长只能是 $kMinRestMinutes–$kMaxRestMinutes 分钟',
      );
    }
  }
}
