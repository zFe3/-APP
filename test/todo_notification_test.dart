import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/reminders/daily_reminder_service.dart';
import 'package:student_overview/data/repositories/todo_repository.dart';
import 'package:student_overview/domain/todo.dart';

import 'support/reminder_fakes.dart';

/// W4：每日总览通知里的待办数（与首页「今天」卡同一口径）。
void main() {
  late AppDatabase db;
  late DateTime clockNow;
  late City city;
  late FakeReminderPlatform platform;
  late TodoRepository todos;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await db.customStatement('PRAGMA foreign_keys = ON');
    clockNow = mondayMorning(); // 2026-12-21 06:40
    platform = FakeReminderPlatform();
    city = await seedProfileAndCity(db, now: clockNow);
    await seedDemoWardrobe(db);
    todos = TodoRepository(db, clock: () => clockNow);
  });

  tearDown(() => db.close());

  Future<DailyReminderService> buildService() async {
    await seedWeatherSnapshot(
      db,
      city,
      observedFor: clockNow,
      fetchedAt: clockNow.subtract(const Duration(minutes: 20)),
    );
    return DailyReminderService(
      db: db,
      weatherRepository: weatherRepositoryFor(
        db,
        clock: () => clockNow,
        client: failingClient(),
      ),
      platform: platform,
      credentialStore: FakeCredentialStore(),
      clock: () => clockNow,
    );
  }

  test('正文加一行待办数：逾期 + 今天，含逾期括号；NULL 旧明天/旧无日期也计入，已完成不计', () async {
    await todos.add(title: '逾期作业', dueAt: todoMs(DateTime(2026, 12, 20, 8)));
    await todos.add(title: '今天作业', dueAt: todoMs(DateTime(2026, 12, 21)));
    await todos.add(title: '明天作业', dueAt: todoMs(DateTime(2026, 12, 22)));
    await todos.add(title: '无日期');
    final doneId = await todos.add(
      title: '已完成',
      dueAt: todoMs(DateTime(2026, 12, 21)),
    );
    await todos.setDone(doneId, true);

    final service = await buildService();
    await service.syncFromCache();

    final call = platform.last;
    final lines = call.body.split('\n');
    expect(call.title, '今日总览');
    expect(call.body, contains('体感 -8℃ · 风 4 级'));
    expect(call.body, contains('主方案：'));
    expect(lines.last, '待办 4 件（1 件逾期）');
    expect(call.body, isNot(contains('明天作业')));
  });

  test('没有今天/逾期待办时不出现待办行；只有未来才开始/已完成也一样', () async {
    await todos.add(
      title: '未来才开始',
      startAt: todoMs(DateTime(2026, 12, 22)),
      dueAt: todoMs(DateTime(2026, 12, 22, 8)),
    );
    await todos.add(
      title: '未来开始无截止',
      startAt: todoMs(DateTime(2026, 12, 22)),
    );
    final doneId = await todos.add(
      title: '完成',
      dueAt: todoMs(DateTime(2026, 12, 21)),
    );
    await todos.setDone(doneId, true);

    final service = await buildService();
    await service.syncFromCache();

    expect(platform.last.body, isNot(contains('待办')));
    expect(platform.last.body, isNot(contains('逾期')));
  });

  test('目标日是明天：今天未完成算逾期，明天到期算当天，NULL 旧后天到期也计入；未来才开始不计', () async {
    clockNow = DateTime(2026, 12, 21, 20, 0);
    await todos.add(title: '今晚没做完', dueAt: todoMs(DateTime(2026, 12, 21)));
    await todos.add(title: '明天要做', dueAt: todoMs(DateTime(2026, 12, 22)));
    await todos.add(title: '旧后天到期', dueAt: todoMs(DateTime(2026, 12, 23)));
    await todos.add(
      title: '未来才开始',
      startAt: todoMs(DateTime(2026, 12, 23)),
      dueAt: todoMs(DateTime(2026, 12, 23)),
    );
    await seedWeatherSnapshot(
      db,
      city,
      observedFor: clockNow,
      fetchedAt: clockNow.subtract(const Duration(minutes: 20)),
    );
    final service = DailyReminderService(
      db: db,
      weatherRepository: weatherRepositoryFor(
        db,
        clock: () => clockNow,
        client: failingClient(),
      ),
      platform: platform,
      credentialStore: FakeCredentialStore(),
      clock: () => clockNow,
    );

    await service.syncFromCache();

    expect(platform.last.when, DateTime(2026, 12, 22, 7, 0));
    expect(platform.last.body.split('\n').last, '待办 3 件（1 件逾期）');
  });

  test('06:40 预取用最新待办重排通知（晚加的待办也进当天通知）', () async {
    final service = await buildService();
    await service.syncFromCache();
    expect(platform.last.body, isNot(contains('待办')));

    await todos.add(title: '早上才想起来', dueAt: todoMs(DateTime(2026, 12, 21)));
    final outcome = await service.prefetchAndReschedule();

    expect(outcome.title, '今日总览');
    expect(platform.scheduled, hasLength(2));
    expect(platform.last.body, contains('待办 1 件'));
    expect(platform.last.body, isNot(contains('件逾期')));
    expect(platform.pending, isTrue);
  });

  test('R15：今天开始、截止在未来的长期任务计入通知，与首页「今天」卡同口径', () async {
    await todos.add(title: '逾期作业', dueAt: todoMs(DateTime(2026, 12, 20, 8)));
    await todos.add(
      title: '今天开始截止在后天',
      startAt: todoMs(DateTime(2026, 12, 21)),
      dueAt: todoMs(DateTime(2026, 12, 23, 8)),
    );
    await todos.add(
      title: '今天开始无截止',
      startAt: todoMs(DateTime(2026, 12, 21)),
    );
    await todos.add(
      title: '明天才开始',
      startAt: todoMs(DateTime(2026, 12, 22)),
      dueAt: todoMs(DateTime(2026, 12, 22, 8)),
    );
    await todos.add(title: '旧无日期');
    final doneId = await todos.add(
      title: '已完成',
      dueAt: todoMs(DateTime(2026, 12, 21)),
    );
    await todos.setDone(doneId, true);

    final service = await buildService();
    await service.syncFromCache();

    expect(platform.last.body.split('\n').last, '待办 4 件（1 件逾期）');
    final board = await todos.board(clockNow);
    expect(
      board.todayAndOverdue.map((t) => t.title),
      ['逾期作业', '今天开始截止在后天', '今天开始无截止', '旧无日期'],
      reason: '通知数必须与首页卡同源，不能只数「目标日到期」',
    );
  });
}
