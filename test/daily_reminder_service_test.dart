import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/reminders/daily_reminder_service.dart';
import 'package:student_overview/data/reminders/reminder_settings_repository.dart';
import 'package:student_overview/data/repositories/schedule_repository.dart';
import 'package:student_overview/data/repositories/weather_repository.dart';
import 'package:student_overview/domain/reminder_settings.dart';
import 'package:student_overview/domain/timetable/course_parser.dart';
import 'package:student_overview/domain/timetable/period_times.dart';
import 'package:student_overview/domain/timetable/timetable_entry.dart';
import 'package:student_overview/domain/timetable/week_mask.dart';

import 'support/reminder_fakes.dart';

void main() {
  late AppDatabase db;
  late DateTime clockNow;
  late City city;
  late FakeReminderPlatform platform;
  late FakeCredentialStore credentials;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await db.customStatement('PRAGMA foreign_keys = ON');
    clockNow = mondayMorning();
    platform = FakeReminderPlatform();
    credentials = FakeCredentialStore();
    city = await seedProfileAndCity(db, now: clockNow);
    await seedDemoWardrobe(db);
  });

  tearDown(() => db.close());

  Future<void> seedMondayClasses() async {
    await ScheduleRepository(db).replaceAll(
      [
        ParsedCourse(
          weekday: clockNow.weekday,
          startMin: 480,
          endMin: 525,
          title: '高等数学',
          location: '综2-B401',
        ),
        ParsedCourse(
          weekday: clockNow.weekday,
          startMin: 605,
          endMin: 650,
          title: '大学英语',
          location: '外语楼203',
        ),
      ],
      periods: kDefaultPeriodTimes,
    );
  }

  DailyReminderService buildService({required http.Client client}) {
    final repo = weatherRepositoryFor(
      db,
      clock: () => clockNow,
      client: client,
    );
    return DailyReminderService(
      db: db,
      weatherRepository: repo,
      platform: platform,
      credentialStore: credentials,
      clock: () => clockNow,
    );
  }

  group('排程（内容在排程时写死）', () {
    test('syncFromCache：07:00 通知 + 06:40 预取；文案含课程/体感/主方案', () async {
      await seedMondayClasses();
      await seedWeatherSnapshot(
        db,
        city,
        observedFor: clockNow,
        fetchedAt: clockNow.subtract(const Duration(minutes: 20)),
      );
      final service = buildService(client: failingClient());

      await service.syncFromCache();

      expect(platform.scheduled, hasLength(1));
      final call = platform.last;
      expect(call.when, DateTime(2026, 12, 21, 7, 0));
      expect(call.title, '今天 2 节课 · 第 1 节 08:00 综2-B401');
      expect(call.body, contains('体感 -8℃ · 风 4 级'));
      expect(call.body, contains('主方案：'));
      expect(call.body, isNot(contains('旧数据')));
      expect(platform.workFirstRun, DateTime(2026, 12, 21, 6, 40));
      expect(platform.replaceWorkCalls, 1);
      expect(platform.pending, isTrue);
    });

    test('改时间后通知与预取都跟着变；已过点则排到明天', () async {
      await seedMondayClasses();
      await seedWeatherSnapshot(
        db,
        city,
        observedFor: clockNow,
        fetchedAt: clockNow,
      );
      final service = buildService(client: failingClient());
      await ReminderSettingsRepository(db).write(
        const ReminderSettings(enabled: true, hour: 8, minute: 30),
      );
      clockNow = DateTime(2026, 12, 21, 7, 10);

      await service.syncFromCache(forceWorkReschedule: true);
      expect(platform.last.when, DateTime(2026, 12, 21, 8, 30));
      expect(platform.workFirstRun, DateTime(2026, 12, 21, 8, 10));

      clockNow = DateTime(2026, 12, 21, 9, 0);
      await service.syncFromCache(forceWorkReschedule: true);
      expect(platform.last.when, DateTime(2026, 12, 22, 8, 30));
      expect(platform.workFirstRun, DateTime(2026, 12, 22, 8, 10));
    });

    test('目标日是明天时用明天的课表（周一晚排周二）：周二没课 → 今天没课', () async {
      await seedMondayClasses();
      clockNow = DateTime(2026, 12, 21, 20, 0);
      await seedWeatherSnapshot(
        db,
        city,
        observedFor: clockNow,
        fetchedAt: clockNow.subtract(const Duration(hours: 1)),
      );
      final service = buildService(client: failingClient());

      await service.syncFromCache();

      expect(platform.last.when, DateTime(2026, 12, 22, 7, 0));
      expect(platform.last.title, '今天没课');
      expect(platform.workFirstRun, DateTime(2026, 12, 22, 6, 40));
    });

    test('周次过滤：第 4 周有课、第 3 周没课；超出学期也算没课', () async {
      final repo = ScheduleRepository(db);
      await repo.replaceAllDetailed(
        slots: [
          TimetableSlotDraft(
            course: ParsedCourse(
              weekday: clockNow.weekday,
              startMin: 480,
              endMin: 525,
              title: '体育（篮球）',
              location: '操场',
            ),
            weeksMask: weeksToMask([4]),
            fromPeriod: 1,
            toPeriod: 2,
          ),
        ],
        semesterStart: dateToText(DateTime(2026, 11, 30)), // 12-21 是第 4 周
        maxWeek: 18,
      );
      await seedWeatherSnapshot(
        db,
        city,
        observedFor: clockNow,
        fetchedAt: clockNow,
      );
      final service = buildService(client: failingClient());

      await service.syncFromCache();
      expect(platform.last.title, '今天 1 节课 · 第 1 节 08:00 操场');

      await repo.saveSemester(
        start: dateToText(DateTime(2026, 12, 7)), // 12-21 是第 3 周
        maxWeek: 18,
      );
      await service.syncFromCache();
      expect(platform.last.title, '今天没课');
    });

    test('关闭提醒：取消通知与预取，不再排', () async {
      await seedMondayClasses();
      await seedWeatherSnapshot(
        db,
        city,
        observedFor: clockNow,
        fetchedAt: clockNow,
      );
      final service = buildService(client: failingClient());
      await service.saveSettings(const ReminderSettings(enabled: true));

      await service.syncFromCache();
      expect(platform.pending, isTrue);
      expect(platform.workScheduled, isTrue);
      expect(platform.scheduled, hasLength(1));

      await service.saveSettings(const ReminderSettings(enabled: false));
      await service.syncFromCache();

      expect(platform.pending, isFalse);
      expect(platform.workScheduled, isFalse);
      expect(platform.scheduled, hasLength(1), reason: '关开关后不应再排新通知');
      expect(platform.cancelDailyCalls, 1);
      expect(platform.cancelWorkCalls, 1);
    });

    test('精确闹钟被拒时平台降级返回 false，业务层仍完成排程不崩', () async {
      await seedMondayClasses();
      await seedWeatherSnapshot(
        db,
        city,
        observedFor: clockNow,
        fetchedAt: clockNow,
      );
      platform.scheduleExact = false;
      final service = buildService(client: failingClient());

      await service.syncFromCache();

      expect(platform.scheduled, hasLength(1));
      expect(platform.last.exact, isFalse);
      expect(platform.pending, isTrue);
    });
  });

  group('清晨预取', () {
    test('预取成功：拉新天气 → 写缓存 → 用新结果重排（旧内容被替换）', () async {
      await seedMondayClasses();
      await seedWeatherSnapshot(
        db,
        city,
        observedFor: clockNow,
        fetchedAt: clockNow.subtract(const Duration(hours: 1, minutes: 40)),
        feelsC: -8,
      );
      var refCalls = 0;
      final client = MockClient((_) async {
        refCalls++;
        return openMeteoOk(
          openMeteoResponse(
            day: clockNow,
            tempC: 3,
            feelsC: 2,
          ),
        );
      });
      final service = buildService(client: client);

      await service.syncFromCache();
      expect(platform.last.body, contains('体感 -8℃'));

      final outcome = await service.prefetchAndReschedule();

      expect(refCalls, 1);
      expect(outcome.disabled, isFalse);
      expect(outcome.stale, isFalse);
      expect(outcome.weatherStatus, WeatherLoadStatus.fresh);
      expect(platform.scheduled, hasLength(2), reason: '预取重排同一条通知');
      expect(platform.last.body, contains('体感 2℃ · 风 4 级'));
      expect(platform.last.body, isNot(contains('旧数据')));
      expect(platform.last.body, contains('主方案：'));
      expect(platform.last.title, platform.scheduled.first.title);
      expect(outcome.title, platform.last.title);
      expect(platform.pending, isTrue);
      expect(platform.replaceWorkCalls, 1, reason: '预取不重排 WorkManager 周期');

      final cache = await weatherRepositoryFor(
        db,
        clock: () => clockNow,
        client: client,
      ).readLatestCached(city);
      expect(cache!.result.weather!.feelsUsed, closeTo(2, 0.01));
    });

    test('预取失败：今天已有旧缓存 → 仍用旧缓存重排并标注「旧数据」，通知不会消失',
        () async {
      await seedMondayClasses();
      await seedWeatherSnapshot(
        db,
        city,
        observedFor: clockNow,
        fetchedAt: clockNow.subtract(const Duration(hours: 2, minutes: 40)),
        feelsC: -8,
      );
      final service = buildService(client: failingClient());

      final outcome = await service.prefetchAndReschedule();

      expect(outcome.stale, isTrue);
      expect(outcome.weatherStatus, WeatherLoadStatus.cachedStale);
      expect(platform.scheduled, hasLength(1));
      expect(platform.last.title, '今天 2 节课 · 第 1 节 08:00 综2-B401');
      expect(platform.last.body, contains('体感 -8℃ · 风 4 级（旧数据，'));
      expect(platform.pending, isTrue);
    });

    test('预取失败：今天没缓存但有昨天旧缓存 → 退到昨天缓存并标注旧数据', () async {
      await seedMondayClasses();
      final yesterday = clockNow.subtract(const Duration(days: 1));
      await seedWeatherSnapshot(
        db,
        city,
        observedFor: yesterday,
        fetchedAt: yesterday.subtract(const Duration(minutes: 30)),
        feelsC: -5,
      );
      final service = buildService(client: failingClient());

      final outcome = await service.prefetchAndReschedule();

      expect(outcome.stale, isTrue);
      expect(outcome.weatherStatus, WeatherLoadStatus.failed);
      expect(platform.last.body, contains('体感 -5℃ · 风 4 级（旧数据，'));
      expect(platform.last.body, contains('主方案：'));
      expect(platform.pending, isTrue);
    });

    test('预取被跳过时：已排通知保持待发（旧内容不动）', () async {
      await seedMondayClasses();
      await seedWeatherSnapshot(
        db,
        city,
        observedFor: clockNow,
        fetchedAt: clockNow,
      );
      final service = buildService(client: failingClient());
      await service.syncFromCache();
      final oldTitle = platform.last.title;
      final oldBody = platform.last.body;

      // 不调用 prefetchAndReschedule，模拟 EMUI 没跑 06:40 的后台任务。
      // 真实通知插件用 matchDateTimeComponents: time 每天重复，待发状态仍在。
      expect(platform.pending, isTrue);
      expect(platform.last.title, oldTitle);
      expect(platform.last.body, oldBody);
      expect(platform.scheduled, hasLength(1));
    });
  });

  group('打开 App 的缓存兜底', () {
    test('缓存是今天：不联网，直接重排；不需要刷新天气', () async {
      await seedMondayClasses();
      await seedWeatherSnapshot(
        db,
        city,
        observedFor: clockNow,
        fetchedAt: clockNow.subtract(const Duration(minutes: 10)),
      );
      final service = buildService(client: failingClient());

      final result = await service.onAppOpened();

      expect(result.needsWeatherRefresh, isFalse);
      expect(platform.scheduled, hasLength(1));
      expect(platform.last.when, DateTime(2026, 12, 21, 7, 0));
      expect(platform.ensureWorkCalls, 1);
      expect(platform.pending, isTrue);
    });

    test('缓存停在昨天 + 已有待发通知：保留旧内容，不覆盖；要求刷新天气', () async {
      await seedMondayClasses();
      final yesterday = clockNow.subtract(const Duration(days: 1));
      await seedWeatherSnapshot(
        db,
        city,
        observedFor: yesterday,
        fetchedAt: yesterday,
      );
      platform.pending = true;
      final service = buildService(client: failingClient());

      final result = await service.onAppOpened();

      expect(result.needsWeatherRefresh, isTrue);
      expect(platform.scheduled, isEmpty, reason: '待发通知要保留，等新天气回来再重排');
      expect(platform.pending, isTrue);
      expect(platform.ensureWorkCalls, 1);
    });

    test('缓存停在昨天 + 没有待发通知：先用昨天缓存排一条并标旧', () async {
      await seedMondayClasses();
      final yesterday = clockNow.subtract(const Duration(days: 1));
      await seedWeatherSnapshot(
        db,
        city,
        observedFor: yesterday,
        fetchedAt: yesterday,
        feelsC: -5,
      );
      final service = buildService(client: failingClient());

      final result = await service.onAppOpened();

      expect(result.needsWeatherRefresh, isTrue);
      expect(platform.scheduled, hasLength(1));
      expect(platform.last.body, contains('体感 -5℃ · 风 4 级（旧数据，'));
      expect(platform.pending, isTrue);
    });

    test('完全没缓存、没课表：仍给出最小通知内容', () async {
      final service = buildService(client: failingClient());

      final result = await service.onAppOpened();

      expect(result.needsWeatherRefresh, isTrue);
      expect(platform.scheduled, hasLength(1));
      expect(platform.last.title, '今日总览');
      expect(platform.last.body, '打开看看今天的安排');
    });

    test('天气加载完成回调：用新结果重排；失败时退到旧缓存并标旧', () async {
      await seedMondayClasses();
      await seedWeatherSnapshot(
        db,
        city,
        observedFor: clockNow,
        fetchedAt: clockNow.subtract(const Duration(hours: 2)),
        feelsC: -8,
      );
      final client = MockClient(
        (_) async => openMeteoOk(
          openMeteoResponse(day: clockNow, tempC: 4, feelsC: 5),
        ),
      );
      final repo = weatherRepositoryFor(
        db,
        clock: () => clockNow,
        client: client,
      );
      final service = DailyReminderService(
        db: db,
        weatherRepository: repo,
        platform: platform,
        credentialStore: credentials,
        clock: () => clockNow,
      );

      final fresh = await repo.load(city: city, forceRefresh: true);
      await service.onWeatherLoaded(fresh);
      expect(platform.last.body, contains('体感 5℃ · 风 4 级'));
      expect(platform.last.body, isNot(contains('旧数据')));

      // 模拟打开 App 时取数失败：onWeatherLoaded 收到 failed，回退旧缓存。
      clockNow = DateTime(2026, 12, 21, 6, 55);
      await service.onWeatherLoaded(
        const WeatherLoadResult(
          status: WeatherLoadStatus.failed,
          userMessage: '网络不可达',
        ),
      );
      expect(platform.last.body, contains('旧数据'));
      expect(platform.last.body, contains('体感 5℃'));
    });
  });
}
