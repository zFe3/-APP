import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/core/constants/guide_versions.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/focus_repository.dart';
import 'package:student_overview/data/repositories/outfit_repository.dart';
import 'package:student_overview/data/repositories/todo_repository.dart';
import 'package:student_overview/data/repositories/wardrobe_repository.dart';
import 'package:student_overview/domain/outfit_view.dart';
import 'package:student_overview/domain/todo.dart';

import 'generated/schema.dart';

/// 迁移验证：用真实的 v1 库跑一遍升级，而不是"我觉得 onUpgrade 写对了"。
///
/// 这是纯本地应用最重要的一道保险——用户手机上的库只升不降，
/// 迁移写错就是数据全丢。
void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  test('v1 → 最新：旧数据不丢，新表可用', () async {
    // 1. 从 v1 结构建库（等价于老版本用户升级前的状态）
    final connection = await verifier.startAt(1);
    final db = AppDatabase.forTesting(connection);

    // 2. 写入一条"老数据"（v1 就有 weather_snapshots）
    final cityId = await db.into(db.cities).insert(CitiesCompanion.insert(
          name: '大连',
          latitude: 38.95,
          longitude: 121.58,
          createdAt: DateTime(2026, 12, 7),
        ));
    await db.into(db.weatherSnapshots).insert(
          WeatherSnapshotsCompanion.insert(
            cityId: cityId,
            observedFor: DateTime(2026, 12, 7),
            fetchedAt: DateTime(2026, 12, 7, 7),
            source: WeatherSource.merged,
            feelsUsed: const Value(-12.0),
            hourlyJson: const Value('[]'),
          ),
        );

    // 3. 升级到最新结构并校验（原来这里验证到 v2；schema 升到 v10 后
    // 旧断言（老数据还在、新表可用）保持不变，只把目标版本换成最新）
    await verifier.migrateAndValidate(db, 10);

    // 4. 老数据还在，新表可用
    final snapshots = await db.select(db.weatherSnapshots).get();
    expect(snapshots, hasLength(1));
    expect(snapshots.single.feelsUsed, -12.0);

    await db.into(db.apiUsages).insert(ApiUsagesCompanion.insert(
          day: '2026-12-07',
          source: 'qweather',
          calls: const Value(3),
          updatedAt: DateTime(2026, 12, 7, 8),
        ));
    expect(await db.select(db.apiUsages).get(), hasLength(1));

    await db.close();
  });

  test('v2 全新建库结构正确', () async {
    final connection = await verifier.startAt(2);
    final db = AppDatabase.forTesting(connection);
    await verifier.migrateAndValidate(db, 2);
    await db.close();
  });

  test('v3 → v4：旧课表保留且周次位图归零，节次号留空', () async {
    final connection = await verifier.startAt(3);
    final db = AppDatabase.forTesting(connection);

    await db.customStatement(
      "INSERT INTO schedule_slots "
      "(weekday, start_min, end_min, title, activity, week_from, week_to, "
      "enabled) VALUES (2, 480, 635, '高等代数A1', 'lesson', 1, 18, 1)",
    );
    await db.customStatement(
      "INSERT INTO timetable_prefs (id, periods_json, updated_at) "
      "VALUES (1, '[]', 1)",
    );

    // 旧断言（旧课表保留、周次位图归零、节次号留空）不变；schema 升到 v10 后
    // 校验目标一并迁到最新。
    await verifier.migrateAndValidate(db, 10);

    final rows = await db.select(db.scheduleSlots).get();
    expect(rows, hasLength(1));
    expect(rows.single.title, '高等代数A1');
    expect(rows.single.weeksMask, 0);
    expect(rows.single.fromPeriod, equals(null));
    expect(rows.single.toPeriod, equals(null));

    await db.into(db.unscheduledCourses).insert(
          UnscheduledCoursesCompanion.insert(
            title: '军训',
            credits: const Value('48.0'),
          ),
        );
    expect(await db.select(db.unscheduledCourses).get(), hasLength(1));

    await db.into(db.timetablePrefs).insertOnConflictUpdate(
          TimetablePrefsCompanion.insert(
            id: const Value(1),
            semesterStart: const Value('2026-08-31'),
            maxWeek: const Value(19),
            updatedAt: DateTime(2026, 12, 18),
          ),
        );
    final pref = await db.select(db.timetablePrefs).getSingle();
    expect(pref.semesterStart, '2026-08-31');
    expect(pref.maxWeek, 19);

    await db.close();
  });

  test('v4 全新建库结构正确', () async {
    final connection = await verifier.startAt(4);
    final db = AppDatabase.forTesting(connection);
    await verifier.migrateAndValidate(db, 4);
    await db.close();
  });

  test('v4 → 最新：旧课表/衣柜/提醒设置都保留，todos 可用', () async {
    final schema = await verifier.schemaAt(4);
    final raw = schema.rawDatabase;
    raw.execute(
      'INSERT INTO cities '
      '(id, name, latitude, longitude, created_at) '
      "VALUES (1, '大连', 38.95, 121.58, 1797000000)",
    );
    raw.execute(
      'INSERT INTO user_profiles '
      '(id, default_city_id, notify_enabled, notify_hour, notify_minute, '
      'created_at, updated_at) '
      'VALUES (1, 1, 1, 7, 0, 1797000000, 1797000000)',
    );
    raw.execute(
      'INSERT INTO schedule_slots '
      '(id, weekday, start_min, end_min, title, activity, location_text, '
      'weeks_mask, from_period, to_period) '
      "VALUES (1, 1, 480, 525, '高等代数A1', 'lesson', '综2-B401', 4, 1, 2)",
    );
    raw.execute(
      'INSERT INTO timetable_prefs '
      '(id, periods_json, semester_start, max_week, updated_at) '
      "VALUES (1, '[]', '2026-08-31', 19, 1797000000)",
    );
    raw.execute(
      'INSERT INTO clothings '
      '(id, name, layer_role, warmth, created_at, updated_at) '
      "VALUES (1, '羽绒服', 'insulation', 9, 1797000000, 1797000000)",
    );

    final db = AppDatabase.forTesting(schema.newConnection());
    await verifier.migrateAndValidate(db, 10);

    final profile = await db.select(db.userProfiles).getSingle();
    expect(profile.notifyEnabled, isTrue, reason: '提醒设置不能因迁移丢失');
    expect(profile.notifyHour, 7);
    expect(profile.notifyMinute, 0);
    expect(profile.defaultCityId, 1);

    expect((await db.select(db.cities).getSingle()).name, '大连');
    expect((await db.select(db.clothings).getSingle()).name, '羽绒服');
    final slot = await db.select(db.scheduleSlots).getSingle();
    expect(slot.title, '高等代数A1');
    expect(slot.weeksMask, 4);
    final pref = await db.select(db.timetablePrefs).getSingle();
    expect(pref.semesterStart, '2026-08-31');
    expect(pref.maxWeek, 19);

    // v4 库原本没有 todos 表；升级后应可正常增查，且优先级默认中。
    final repo = TodoRepository(db, clock: () => DateTime(2026, 12, 21, 9));
    final id = await repo.add(title: '交高数作业', dueAt: 1797782400000);
    final row = (await repo.byId(id))!;
    expect(row.done, isFalse);
    expect(row.priority, TodoPriority.medium.value);
    expect((await repo.board(DateTime(2026, 12, 21, 9))).today, hasLength(1));

    await db.close();
  });

  test('v5 全新建库结构正确', () async {
    final connection = await verifier.startAt(5);
    final db = AppDatabase.forTesting(connection);
    await verifier.migrateAndValidate(db, 5);
    await db.close();
  });

  test('v5 → v6：旧表/待办都保留，focus_sessions 与 focus_prefs 可用', () async {
    final schema = await verifier.schemaAt(5);
    final raw = schema.rawDatabase;
    raw.execute(
      'INSERT INTO cities '
      '(id, name, latitude, longitude, created_at) '
      "VALUES (1, '大连', 38.95, 121.58, 1797000000)",
    );
    raw.execute(
      'INSERT INTO user_profiles '
      '(id, default_city_id, notify_enabled, notify_hour, notify_minute, '
      'created_at, updated_at) '
      'VALUES (1, 1, 1, 7, 0, 1797000000, 1797000000)',
    );
    raw.execute(
      'INSERT INTO schedule_slots '
      '(id, weekday, start_min, end_min, title, activity, location_text, '
      'weeks_mask, from_period, to_period) '
      "VALUES (1, 1, 480, 525, '高等代数A1', 'lesson', '综2-B401', 4, 1, 2)",
    );
    raw.execute(
      'INSERT INTO timetable_prefs '
      '(id, periods_json, semester_start, max_week, updated_at) '
      "VALUES (1, '[]', '2026-08-31', 19, 1797000000)",
    );
    raw.execute(
      'INSERT INTO clothings '
      '(id, name, layer_role, warmth, created_at, updated_at) '
      "VALUES (1, '羽绒服', 'insulation', 9, 1797000000, 1797000000)",
    );
    raw.execute(
      'INSERT INTO todos '
      '(id, title, due_at, priority, done, created_at) '
      "VALUES (1, '交高数作业', 1797782400000, 2, 0, 1797000000)",
    );

    final db = AppDatabase.forTesting(schema.newConnection());
    // v10 起 user_profiles 多了 guide_version；下面要按当前生成代码整行读
    // user_profiles，所以校验目标从 6 一并迁到最新 10（断言不变）。
    await verifier.migrateAndValidate(db, 10);

    // 旧表数据逐项保留。
    final profile = await db.select(db.userProfiles).getSingle();
    expect(profile.notifyEnabled, isTrue, reason: '提醒设置不能因迁移丢失');
    expect(profile.notifyHour, 7);
    expect(profile.notifyMinute, 0);
    expect(profile.defaultCityId, 1);
    expect((await db.select(db.cities).getSingle()).name, '大连');
    expect((await db.select(db.clothings).getSingle()).name, '羽绒服');
    final slot = await db.select(db.scheduleSlots).getSingle();
    expect(slot.title, '高等代数A1');
    expect(slot.weeksMask, 4);
    final pref = await db.select(db.timetablePrefs).getSingle();
    expect(pref.semesterStart, '2026-08-31');
    expect(pref.maxWeek, 19);
    final todo = await db.select(db.todos).getSingle();
    expect(todo.title, '交高数作业');
    expect(todo.priority, 2);

    // v5 库原本没有 focus_* 表：升级后偏好默认 25/5、可写可读；
    // 专注记录可增可查，今日汇总口径正确。
    final repo = FocusRepository(db, clock: () => DateTime(2026, 12, 21, 9));
    expect(await repo.readPrefs(), (focusMinutes: 25, restMinutes: 5));
    await repo.writePrefs(focusMinutes: 45, restMinutes: 10);
    expect(await repo.readPrefs(), (focusMinutes: 45, restMinutes: 10));

    final start = DateTime(2026, 12, 21, 8);
    final id = await repo.startSession(startedAt: start, plannedMinutes: 45);
    await repo.completeSession(id, endedAt: start.add(const Duration(minutes: 45)));
    final row = (await repo.byId(id))!;
    expect(row.completed, isTrue);
    expect(row.plannedMinutes, 45);
    expect(row.endedAt, start.add(const Duration(minutes: 45)).millisecondsSinceEpoch);
    final summary = await repo.todaySummary(DateTime(2026, 12, 21, 9));
    expect(summary.count, 1);
    expect(summary.minutes, 45);

    await db.close();
  });

  test('v6 全新建库结构正确', () async {
    final connection = await verifier.startAt(6);
    final db = AppDatabase.forTesting(connection);
    await verifier.migrateAndValidate(db, 6);
    await db.close();
  });

  test('v6 → v7：旧待办 start_at 留空不回填，NULL 视为立即生效；新起点可写', () async {
    final schema = await verifier.schemaAt(6);
    final raw = schema.rawDatabase;
    final now = DateTime(2026, 12, 21, 10);
    int ms(DateTime d) => d.millisecondsSinceEpoch;
    raw.execute(
      'INSERT INTO todos (id, title, due_at, priority, done, created_at) '
      "VALUES (1, '旧逾期', ${ms(DateTime(2026, 12, 20, 8))}, 1, 0, ${ms(now)})",
    );
    raw.execute(
      'INSERT INTO todos (id, title, due_at, priority, done, created_at) '
      "VALUES (2, '旧今天', ${ms(DateTime(2026, 12, 21, 8))}, 1, 0, ${ms(now)})",
    );
    raw.execute(
      'INSERT INTO todos (id, title, due_at, priority, done, created_at) '
      "VALUES (3, '旧明天', ${ms(DateTime(2026, 12, 22, 8))}, 1, 0, ${ms(now)})",
    );
    raw.execute(
      'INSERT INTO todos (id, title, due_at, priority, done, created_at) '
      "VALUES (4, '旧无日期', NULL, 1, 0, ${ms(now)})",
    );

    final db = AppDatabase.forTesting(schema.newConnection());
    await verifier.migrateAndValidate(db, 7);

    final rows = await db.select(db.todos).get();
    expect(rows, hasLength(4));
    expect(rows.every((t) => t.startAt == null), isTrue, reason: '旧数据不回填');
    final oldBoard = groupTodos(rows, now);
    expect(oldBoard.overdue.map((t) => t.title), ['旧逾期']);
    expect(oldBoard.today.map((t) => t.title), ['旧今天', '旧明天', '旧无日期']);
    expect(oldBoard.tomorrow, isEmpty);
    expect(oldBoard.noDate, isEmpty);

    // 升级后可写 start_at：从今天开始的长期任务留在今天；明天才开始的进以后。
    final repo = TodoRepository(db, clock: () => now);
    await repo.add(
      title: '新起点',
      startAt: todoMs(DateTime(2026, 12, 21)),
      dueAt: todoMs(DateTime(2026, 12, 23, 8)),
    );
    await repo.add(
      title: '未来开始',
      startAt: todoMs(DateTime(2026, 12, 22)),
      dueAt: todoMs(DateTime(2026, 12, 22, 8)),
    );
    final board = await repo.board(now);
    expect(board.today.map((t) => t.title), contains('新起点'));
    expect(board.later.map((t) => t.title), contains('未来开始'));

    await db.close();
  });

  test('v6 旧待办 start_at NULL：无截止/明天到期/已逾期进今天（逾期最前），已完成不进', () async {
    final schema = await verifier.schemaAt(6);
    final raw = schema.rawDatabase;
    final now = DateTime(2026, 12, 21, 10);
    int ms(DateTime d) => d.millisecondsSinceEpoch;
    raw.execute(
      'INSERT INTO todos (id, title, due_at, priority, done, created_at) '
      "VALUES (1, '旧无截止', NULL, 1, 0, ${ms(now)})",
    );
    raw.execute(
      'INSERT INTO todos (id, title, due_at, priority, done, created_at) '
      "VALUES (2, '旧明天到期', ${ms(DateTime(2026, 12, 22, 8))}, 1, 0, ${ms(now)})",
    );
    raw.execute(
      'INSERT INTO todos (id, title, due_at, priority, done, created_at) '
      "VALUES (3, '旧已逾期', ${ms(DateTime(2026, 12, 20, 8))}, 1, 0, ${ms(now)})",
    );
    raw.execute(
      'INSERT INTO todos (id, title, due_at, priority, done, created_at) '
      "VALUES (4, '旧已完成', ${ms(DateTime(2026, 12, 21, 8))}, 1, 1, ${ms(now)})",
    );

    final db = AppDatabase.forTesting(schema.newConnection());
    await verifier.migrateAndValidate(db, 7);

    final rows = await db.select(db.todos).get();
    expect(rows, hasLength(4));
    expect(rows.every((t) => t.startAt == null), isTrue, reason: '旧数据不回填');
    final board = groupTodos(rows, now);
    expect(board.overdue.map((t) => t.title), ['旧已逾期']);
    expect(board.today.map((t) => t.title), ['旧明天到期', '旧无截止']);
    expect(board.tomorrow, isEmpty);
    expect(board.noDate, isEmpty);
    expect(board.done.map((t) => t.title), ['旧已完成']);
    expect(
      board.todayAndOverdue.map((t) => t.title),
      ['旧已逾期', '旧明天到期', '旧无截止'],
      reason: 'NULL = 立即生效：未完成的前三种进今天/逾期，已完成不进',
    );

    await db.close();
  });

  test('v7 全新建库结构正确', () async {
    final connection = await verifier.startAt(7);
    final db = AppDatabase.forTesting(connection);
    await verifier.migrateAndValidate(db, 7);
    await db.close();
  });

  test('v7 → v8：旧衣柜/鞋数据保留，两个洗衣列均为 NULL；升级后可写入', () async {
    final schema = await verifier.schemaAt(7);
    final raw = schema.rawDatabase;
    raw.execute(
      'INSERT INTO clothings '
      '(id, name, layer_role, warmth, status, created_at, updated_at) '
      "VALUES (1, '羽绒服', 'insulation', 9, 'available', 1797000000, 1797000000)",
    );
    raw.execute(
      'INSERT INTO clothings '
      '(id, name, layer_role, warmth, status, created_at, updated_at) '
      "VALUES (2, '旧在洗外套', 'shell', 6, 'laundry', 1797000000, 1797000000)",
    );
    raw.execute(
      'INSERT INTO shoes '
      '(id, name, warmth, created_at, updated_at) '
      "VALUES (1, '运动鞋', 4, 1797000000, 1797000000)",
    );

    final db = AppDatabase.forTesting(schema.newConnection());
    await verifier.migrateAndValidate(db, 8);

    final clothings = await db.select(db.clothings).get();
    final shoes = await db.select(db.shoes).get();
    expect(clothings, hasLength(2));
    expect(shoes, hasLength(1));
    expect(clothings.map((c) => c.name), containsAll(['羽绒服', '旧在洗外套']));
    expect(clothings.any((c) => c.status == WearStatus.laundry), isTrue,
        reason: '旧 status 原样保留');
    expect(clothings.every((c) => c.laundryDoneAt == null), isTrue,
        reason: '旧数据 laundry_done_at 留空 = 清洗中');
    expect(clothings.every((c) => c.dryDays == null), isTrue,
        reason: '旧数据 dry_days 留空 = 默认 2 天');
    expect(shoes.single.laundryDoneAt, isNull);
    expect(shoes.single.dryDays, isNull);

    // 升级后新列可写：把旧的「在洗」外套一键洗完，记下洗完时刻。
    final now = DateTime(2026, 12, 21, 20);
    final repo = WardrobeRepository(db, clock: () => now);
    expect(await repo.washAll(), 1);
    final washed = await (db.select(db.clothings)
          ..where((t) => t.id.equals(2)))
        .getSingle();
    expect(washed.laundryDoneAt, now);
    expect(washed.dryDays, isNull);

    // 洗完日 +2 天当天可穿；提前一天仍在晾晒。
    expect(await repo.settleLaundry(DateTime(2026, 12, 22, 23, 59)), 0);
    expect(
      await (db.select(db.clothings)..where((t) => t.id.equals(2)))
          .getSingle()
          .then((c) => c.status),
      WearStatus.laundry,
    );
    expect(await repo.settleLaundry(DateTime(2026, 12, 23)), 1);
    final settled = await (db.select(db.clothings)
          ..where((t) => t.id.equals(2)))
        .getSingle();
    expect(settled.status, WearStatus.available);
    expect(settled.laundryDoneAt, isNull);
    expect(settled.dryDays, isNull);
    expect(await repo.rows(), hasLength(2));

    await db.close();
  });

  test('v8 全新建库结构正确', () async {
    final connection = await verifier.startAt(8);
    final db = AppDatabase.forTesting(connection);
    await verifier.migrateAndValidate(db, 8);
    await db.close();
  });

  test('v8 → v9：旧衣柜/鞋/今日穿搭原样保留；outfit_locks 可写可读且只认当天', () async {
    final schema = await verifier.schemaAt(8);
    final raw = schema.rawDatabase;
    raw.execute(
      'INSERT INTO clothings '
      '(id, name, layer_role, warmth, status, created_at, updated_at) '
      "VALUES (1, '羽绒服', 'insulation', 9, 'available', 1797000000, 1797000000)",
    );
    raw.execute(
      'INSERT INTO clothings '
      '(id, name, layer_role, warmth, status, created_at, updated_at) '
      "VALUES (2, '旧在洗外套', 'shell', 6, 'laundry', 1797000000, 1797000000)",
    );
    raw.execute(
      'INSERT INTO shoes (id, name, warmth, created_at, updated_at) '
      "VALUES (1, '运动鞋', 4, 1797000000, 1797000000)",
    );
    raw.execute(
      'INSERT INTO outfits '
      '(id, brief_date, city_name, r_need, r_wear, misfit, score, created_at) '
      "VALUES (1, '2026-12-21', '大连', 1.2, 1.1, -0.1, 80, 1797000000)",
    );
    raw.execute(
      'INSERT INTO outfit_items '
      '(outfit_id, slot, layer, clothing_id, name_snapshot, warmth_snapshot) '
      "VALUES (1, 'upper', 0, 1, '旧搭配内搭', 5)",
    );
    raw.execute(
      'INSERT INTO outfit_shoes '
      '(outfit_id, shoe_id, name_snapshot, category_snapshot) '
      "VALUES (1, 1, '运动鞋', 'running')",
    );

    final db = AppDatabase.forTesting(schema.newConnection());
    await verifier.migrateAndValidate(db, 9);

    // 旧表与旧数据原样保留（outfit_locks 是新表，不碰旧表）。
    final clothings = await db.select(db.clothings).get();
    final shoes = await db.select(db.shoes).get();
    expect(clothings, hasLength(2));
    expect(clothings.map((c) => c.name), containsAll(['羽绒服', '旧在洗外套']));
    expect(clothings.any((c) => c.status == WearStatus.laundry), isTrue);
    expect(shoes.single.name, '运动鞋');
    final outfit = await db.select(db.outfits).getSingle();
    expect(outfit.briefDate, '2026-12-21');
    expect(outfit.isManual, isFalse);
    expect((await db.select(db.outfitItems).getSingle()).nameSnapshot, '旧搭配内搭');
    expect((await db.select(db.outfitShoes).getSingle()).nameSnapshot, '运动鞋');

    // 新表可写可读：锁定快照能落库、能按当天取回；跨天自动失效。
    final repo = OutfitRepository(db);
    final view = OutfitView(
      parts: const [
        OutfitPartView(
          id: 'c1',
          name: '羽绒服',
          slot: OutfitPartSlot.upperOuter,
          category: 'coat',
          warmth: 9,
        ),
      ],
      fitLabel: '刚刚好',
      zoneLine: '上身 1.20/1.15',
      windScale: 2,
      precipProb: 0,
      isPe: false,
      feels: -5,
      showFeels: false,
      warnings: const ['注意保暖'],
    );
    final day = DateTime(2026, 12, 21, 20);
    await repo.saveLock(day: day, view: view);
    final lock = await repo.activeLock(day);
    expect(lock, isNotNull);
    expect(lock!.parts.single.id, 'c1');
    expect(lock.fitLabel, '刚刚好');
    expect(lock.warnings, ['注意保暖']);
    expect(await repo.activeLock(DateTime(2026, 12, 22, 0, 1)), isNull,
        reason: '锁定只认当天，跨天自动失效');
    expect(await repo.activeLock(day), isNotNull,
        reason: '其它日期读取不删除当天快照；跨天由日期键判断');

    // 锁定不改写当天的 outfits / 明细。
    expect((await db.select(db.outfitItems).getSingle()).nameSnapshot, '旧搭配内搭');
    expect((await repo.today('2026-12-21'))!.isManual, isFalse);

    await db.close();
  });

  test('v9 全新建库结构正确', () async {
    final connection = await verifier.startAt(9);
    final db = AppDatabase.forTesting(connection);
    await verifier.migrateAndValidate(db, 9);
    await db.close();
  });

  test('v9 → v10：旧档案/城市原样保留，guide_version 视为已看当前版本；新列可写；旧表数量不变',
      () async {
    final schema = await verifier.schemaAt(9);
    final raw = schema.rawDatabase;
    raw.execute(
      'INSERT INTO cities '
      '(id, name, adm_area, latitude, longitude, created_at) '
      "VALUES (1, '大连', '辽宁省', 38.95, 121.58, 1797000000)",
    );
    raw.execute(
      'INSERT INTO cities '
      '(id, name, latitude, longitude, created_at) '
      "VALUES (2, '北京', 39.90, 116.40, 1797000000)",
    );
    // v9 的旧 10 列（没有 guide_version），并带上非默认值：
    // 华氏、偏置 0.5、默认城市 1、提醒 06:30 开启、算法版本 v1。
    raw.execute(
      'INSERT INTO user_profiles '
      '(id, temp_unit, temp_bias_c, default_city_id, notify_enabled, '
      'notify_hour, notify_minute, algo_version, created_at, updated_at) '
      "VALUES (1, 'F', 0.5, 1, 1, 6, 30, 'v1', 1797000000, 1797000100)",
    );
    final tablesBefore = raw
        .select(
          "SELECT name FROM sqlite_master WHERE type = 'table' "
          "AND name NOT LIKE 'sqlite_%' ORDER BY name",
        )
        .map((row) => row['name'] as String)
        .toList();

    final db = AppDatabase.forTesting(schema.newConnection());
    await verifier.migrateAndValidate(db, 10);

    // 旧表旧数据原样保留（仅 user_profiles 加了一列）。
    final cities = await db.select(db.cities).get();
    expect(cities, hasLength(2));
    expect(cities.map((c) => c.name), containsAll(['大连', '北京']));

    final profile = await db.select(db.userProfiles).getSingle();
    expect(profile.id, 1);
    expect(profile.tempUnit, 'F');
    expect(profile.tempBiasC, 0.5);
    expect(profile.defaultCityId, 1);
    expect(profile.notifyEnabled, isTrue);
    expect(profile.notifyHour, 6);
    expect(profile.notifyMinute, 30);
    expect(profile.algoVersion, 'v1');
    expect(profile.createdAt.millisecondsSinceEpoch ~/ 1000, 1797000000);
    expect(profile.updatedAt.millisecondsSinceEpoch ~/ 1000, 1797000100);

    // 迁移写库：老用户视为已看过当前版本，不自动弹全屏。
    expect(kCurrentGuideVersion, 1);
    expect(profile.guideVersion, kCurrentGuideVersion,
        reason: '老用户迁移后视为已看当前版本，不自动弹全屏');

    // 新列可写可读：置 0（未看）再写回当前版本。
    await (db.update(db.userProfiles)..where((t) => t.id.equals(1)))
        .write(const UserProfilesCompanion(guideVersion: Value(0)));
    expect((await db.select(db.userProfiles).getSingle()).guideVersion, 0);
    await (db.update(db.userProfiles)..where((t) => t.id.equals(1)))
        .write(const UserProfilesCompanion(guideVersion: Value(1)));
    expect((await db.select(db.userProfiles).getSingle()).guideVersion, 1);

    // 旧表数量不变：迁移只加列，不新增/删除表。
    final tablesAfter = (await db
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type = 'table' "
              "AND name NOT LIKE 'sqlite_%' ORDER BY name",
            )
            .get())
        .map((row) => row.read<String>('name'))
        .toList();
    expect(tablesAfter, tablesBefore);

    await db.close();
  });

  test('v10 全新建库结构正确：guide_version 默认 0、可写可读', () async {
    final connection = await verifier.startAt(10);
    final db = AppDatabase.forTesting(connection);
    await verifier.migrateAndValidate(db, 10);

    // 默认值由表定义给：不带 guide_version 的插入应落 0（新用户未看过）。
    await db.customStatement(
      'INSERT INTO user_profiles (id, created_at, updated_at) '
      'VALUES (1, 1797000000, 1797000000)',
    );
    final fresh = await db.select(db.userProfiles).getSingle();
    expect(fresh.guideVersion, 0, reason: '新库默认 guide_version = 0');
    expect(fresh.tempUnit, 'C');
    expect(fresh.notifyHour, 7);

    // 与「首启引导完成」同路径写入：只改 guide_version + updated_at。
    await (db.update(db.userProfiles)..where((t) => t.id.equals(1))).write(
      UserProfilesCompanion(
        guideVersion: Value(kCurrentGuideVersion),
        updatedAt: Value(DateTime.fromMillisecondsSinceEpoch(1797000200 * 1000)),
      ),
    );
    final seen = await db.select(db.userProfiles).getSingle();
    expect(seen.guideVersion, kCurrentGuideVersion);
    expect(seen.updatedAt.millisecondsSinceEpoch ~/ 1000, 1797000200);

    await db.close();
  });
}
