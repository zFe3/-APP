import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/focus_repository.dart';

/// R14 专注钟数据层：`focus_sessions` 记录生命周期 + `focus_prefs` 时长偏好 +
/// 今日汇总口径（completed=true 且 started_at 落在本地当天）。
void main() {
  late AppDatabase db;
  late DateTime clock;
  late FocusRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    clock = DateTime(2026, 12, 21, 9);
    repo = FocusRepository(db, clock: () => clock);
  });

  tearDown(() => db.close());

  group('focus_prefs', () {
    test('没有行时回落默认 25/5；写入后读回；可覆盖更新', () async {
      expect(await repo.readPrefs(), (focusMinutes: 25, restMinutes: 5));

      await repo.writePrefs(focusMinutes: 45, restMinutes: 10);
      expect(await repo.readPrefs(), (focusMinutes: 45, restMinutes: 10));

      await repo.writePrefs(focusMinutes: 15, restMinutes: 1);
      expect(await repo.readPrefs(), (focusMinutes: 15, restMinutes: 1));

      clock = DateTime(2026, 12, 21, 10);
      await repo.writePrefs(focusMinutes: 120, restMinutes: 60);
      expect(await repo.readPrefs(), (focusMinutes: 120, restMinutes: 60));
      final rows = await db.select(db.focusPrefs).get();
      expect(rows, hasLength(1), reason: '单行表 id=1，不产生第二行');
      expect(rows.single.updatedAt, DateTime(2026, 12, 21, 10).millisecondsSinceEpoch);
    });

    test('越界抛 ArgumentError，不落库', () async {
      await expectLater(repo.writePrefs(focusMinutes: 0, restMinutes: 5), throwsArgumentError);
      await expectLater(repo.writePrefs(focusMinutes: 121, restMinutes: 5), throwsArgumentError);
      await expectLater(repo.writePrefs(focusMinutes: 25, restMinutes: 0), throwsArgumentError);
      await expectLater(repo.writePrefs(focusMinutes: 25, restMinutes: 61), throwsArgumentError);
      expect(await db.select(db.focusPrefs).get(), isEmpty);
    });
  });

  group('focus_sessions', () {
    test('startSession：插入 completed=false、ended_at 为空的记录，用注入时钟写 createdAt', () async {
      clock = DateTime(2026, 12, 21, 8, 30);
      final start = DateTime(2026, 12, 21, 8);
      final id = await repo.startSession(startedAt: start, plannedMinutes: 25);

      final row = (await repo.byId(id))!;
      expect(row.startedAt, start.millisecondsSinceEpoch);
      expect(row.endedAt, isNull);
      expect(row.plannedMinutes, 25);
      expect(row.completed, isFalse);
      expect(row.createdAt, clock.millisecondsSinceEpoch);
    });

    test('startSession：越界 plannedMinutes 抛 ArgumentError，不插入', () async {
      final start = DateTime(2026, 12, 21, 8);
      await expectLater(repo.startSession(startedAt: start, plannedMinutes: 0), throwsArgumentError);
      await expectLater(repo.startSession(startedAt: start, plannedMinutes: 121), throwsArgumentError);
      expect(await repo.all(), isEmpty);
    });

    test('startSession：历史遗留的 open 行（completed=false 且 ended_at 空）按新开始时间收口', () async {
      // 模拟进程被杀：只留下一行永远没结束的 open 记录。
      final staleId = await db.into(db.focusSessions).insert(
            FocusSessionsCompanion.insert(
              startedAt: DateTime(2026, 12, 21, 7).millisecondsSinceEpoch,
              plannedMinutes: 25,
              createdAt: DateTime(2026, 12, 21, 7).millisecondsSinceEpoch,
            ),
          );

      final secondStart = DateTime(2026, 12, 21, 9);
      final id = await repo.startSession(startedAt: secondStart, plannedMinutes: 45);

      final stale = (await repo.byId(staleId))!;
      expect(stale.completed, isFalse);
      expect(stale.endedAt, secondStart.millisecondsSinceEpoch, reason: '按新开始时间收口');
      final row = (await repo.byId(id))!;
      expect(row.completed, isFalse);
      expect(row.endedAt, isNull, reason: '新记录必须保持 open');
      expect(await repo.all(), hasLength(2));
    });

    test('completeSession：写 completed=true 与实际到点 ended_at；可重复调用幂等', () async {
      final start = DateTime(2026, 12, 21, 8);
      final id = await repo.startSession(startedAt: start, plannedMinutes: 25);
      final endedAt = start.add(const Duration(minutes: 25));

      await repo.completeSession(id, endedAt: endedAt);
      var row = (await repo.byId(id))!;
      expect(row.completed, isTrue);
      expect(row.endedAt, endedAt.millisecondsSinceEpoch);

      await repo.completeSession(id, endedAt: endedAt);
      row = (await repo.byId(id))!;
      expect(row.completed, isTrue);
      expect(row.endedAt, endedAt.millisecondsSinceEpoch);
    });

    test('abandonSession：写 completed=false + ended_at；不会把已完成的记录降级', () async {
      final start = DateTime(2026, 12, 21, 8);
      final openId = await repo.startSession(startedAt: start, plannedMinutes: 25);
      await repo.abandonSession(openId, endedAt: DateTime(2026, 12, 21, 8, 10));
      var openRow = (await repo.byId(openId))!;
      expect(openRow.completed, isFalse);
      expect(openRow.endedAt, DateTime(2026, 12, 21, 8, 10).millisecondsSinceEpoch);

      final doneId = await repo.startSession(
        startedAt: DateTime(2026, 12, 21, 10),
        plannedMinutes: 15,
      );
      final doneEnd = DateTime(2026, 12, 21, 10, 15);
      await repo.completeSession(doneId, endedAt: doneEnd);
      await repo.abandonSession(doneId, endedAt: DateTime(2026, 12, 21, 10, 30));
      final doneRow = (await repo.byId(doneId))!;
      expect(doneRow.completed, isTrue, reason: '已完成记录不能被退出/重置误降级');
      expect(doneRow.endedAt, doneEnd.millisecondsSinceEpoch);
    });
  });

  group('今日汇总', () {
    test('只统计 completed=true 且 started_at 在本地当天；分钟数累加', () async {
      final now = DateTime(2026, 12, 21, 20);
      // 今天完成 2 次：25 + 45 分钟。
      final a = await repo.startSession(startedAt: DateTime(2026, 12, 21, 8), plannedMinutes: 25);
      await repo.completeSession(a, endedAt: DateTime(2026, 12, 21, 8, 25));
      final b = await repo.startSession(startedAt: DateTime(2026, 12, 21, 14), plannedMinutes: 45);
      await repo.completeSession(b, endedAt: DateTime(2026, 12, 21, 14, 45));
      // 今天未完成 1 次：不计。
      final c = await repo.startSession(startedAt: DateTime(2026, 12, 21, 16), plannedMinutes: 25);
      await repo.abandonSession(c, endedAt: DateTime(2026, 12, 21, 16, 5));
      // 今天遗留 open 行：不计。
      await repo.startSession(startedAt: DateTime(2026, 12, 21, 17), plannedMinutes: 15);
      // 昨天完成 1 次：不计。
      final y = await repo.startSession(startedAt: DateTime(2026, 12, 20, 23), plannedMinutes: 60);
      await repo.completeSession(y, endedAt: DateTime(2026, 12, 20, 23, 60));
      // 明天完成 1 次：不计。
      final t = await repo.startSession(startedAt: DateTime(2026, 12, 22, 0), plannedMinutes: 30);
      await repo.completeSession(t, endedAt: DateTime(2026, 12, 22, 0, 30));

      final summary = await repo.todaySummary(now);
      expect(summary.count, 2);
      expect(summary.minutes, 70);
      expect(summary.pageLabel, '今天：2 次 · 共 70 分钟');
      expect(summary.cardLabel, '今天 2 次 · 共 70 分钟');
    });

    test('本地日边界：今天 00:00 计入、昨天 23:59 不计；次日 00:00 不计', () async {
      final now = DateTime(2026, 12, 21, 12);
      final midnight = await repo.startSession(startedAt: DateTime(2026, 12, 21), plannedMinutes: 15);
      await repo.completeSession(midnight, endedAt: DateTime(2026, 12, 21, 0, 15));
      final beforeMidnight = await repo.startSession(
        startedAt: DateTime(2026, 12, 20, 23, 59),
        plannedMinutes: 25,
      );
      await repo.completeSession(beforeMidnight, endedAt: DateTime(2026, 12, 21, 0, 24));
      final nextMidnight = await repo.startSession(
        startedAt: DateTime(2026, 12, 22),
        plannedMinutes: 20,
      );
      await repo.completeSession(nextMidnight, endedAt: DateTime(2026, 12, 22, 0, 20));

      final summary = await repo.todaySummary(now);
      expect(summary.count, 1, reason: '按 started_at 归日：跨午夜只算开始那天');
      expect(summary.minutes, 15);
    });

    test('没有记录时为空汇总', () async {
      final summary = await repo.todaySummary(DateTime(2026, 12, 21, 9));
      expect(summary.isEmpty, isTrue);
      expect(summary.pageLabel, '今天：0 次 · 共 0 分钟');
    });
  });
}
