import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/focus_repository.dart';
import 'package:student_overview/domain/focus_summary.dart';
import 'package:student_overview/domain/focus_timer.dart';
import 'package:student_overview/features/focus/focus_controller.dart';

import 'support/focus_fakes.dart';

void main() {
  final base = DateTime(2026, 12, 21, 9);
  const focus25 = Duration(minutes: 25);
  const rest5 = Duration(minutes: 5);

  // 通知文案（与 focus_channels.dart 对齐；这里写字面量，改文案时测试会提醒）。
  const focusEndTitle = '专注完成';
  const restEndTitle = '休息结束';
  const restEndBody = '准备好了就开始下一轮专注。';
  String focusEndBody(int restMinutes) => '休息 $restMinutes 分钟，起来活动一下。';
  const focusEndNotice = '专注完成，休息 5 分钟';
  const restEndNotice = '休息结束，准备专注';
  const skipRestNotice = '已跳过休息，准备专注';

  late AppDatabase db;
  late FakeFocusAlertPlatform fake;
  late DateTime now;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    fake = FakeFocusAlertPlatform();
    now = base;
  });

  tearDown(() async {
    await db.close();
  });

  ProviderContainer createContainer({
    AppDatabase? database,
    FakeFocusAlertPlatform? alert,
  }) {
    final container = ProviderContainer(
      overrides: [
        dbProvider.overrideWithValue(database ?? db),
        focusClockProvider.overrideWithValue(() => now),
        focusAlertPlatformProvider.overrideWithValue(alert ?? fake),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  FocusController ctrlOf(ProviderContainer c) =>
      c.read(focusControllerProvider.notifier);

  FocusTimerState stateOf(ProviderContainer c) =>
      c.read(focusControllerProvider);

  FocusRepository repoOf(ProviderContainer c) =>
      c.read(focusRepositoryProvider);

  /// 轮询等待条件成立（给 ticker / 异步偏好读取用）；超时直接让测试失败。
  Future<void> waitFor(
    bool Function() condition, {
    String reason = '条件未满足',
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (!condition()) {
      if (DateTime.now().isAfter(deadline)) {
        fail('等待超时：$reason');
      }
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  group('初始态与时长偏好', () {
    test('初始：ready、默认 25/5、无记录、无预约；at 取注入时钟', () async {
      final c = createContainer();
      final s = stateOf(c);

      expect(s.status, FocusStatus.ready);
      expect(s.phase, FocusPhase.focus);
      expect(s.focusMinutes, 25);
      expect(s.restMinutes, 5);
      expect(s.at, base);
      expect(s.endAt, isNull);
      expect(s.pausedRemaining, isNull);
      expect(s.sessionId, isNull);
      expect(s.notice, isNull);
      expect(formatFocusClock(s.remaining), '25:00');
      expect(s.statusLabel, '准备专注');
      expect(s.canEditDurations, isTrue);

      expect(await repoOf(c).all(), isEmpty);
      expect(fake.scheduled, isEmpty);
      expect(fake.shown, isEmpty);
      expect(fake.pending, isEmpty);
      expect(fake.vibrationCues, 0);
      expect(await c.read(focusTodaySummaryProvider.future), FocusTodaySummary.empty);
    });

    test('启动时异步读取 focus_prefs：新 controller 套用已保存的 45/10', () async {
      await FocusRepository(db).writePrefs(focusMinutes: 45, restMinutes: 10);
      final c = createContainer();

      await waitFor(
        () => stateOf(c).focusMinutes == 45,
        reason: '偏好 45 应被异步套用',
      );
      final s = stateOf(c);
      expect(s.restMinutes, 10);
      expect(s.status, FocusStatus.ready);
      expect(s.phase, FocusPhase.focus);
      expect(formatFocusClock(s.remaining), '45:00');
      expect(s.endAt, isNull);
      expect(await repoOf(c).all(), isEmpty, reason: '读偏好不写专注记录');
      expect(fake.scheduled, isEmpty);
    });

    test('偏好读取完成前就离开页面（尚未开始）：偏好仍会套用到 ready，重进页面显示保存的 45/10', () async {
      await FocusRepository(db).writePrefs(focusMinutes: 45, restMinutes: 10);
      final c = createContainer();
      final ctrl = ctrlOf(c);

      // 还没开始就退出页面（dispose 会调 leave）：不应阻塞偏好读取。
      await ctrl.leave();
      await waitFor(
        () => stateOf(c).focusMinutes == 45,
        reason: '未开始就离开，偏好仍应生效',
      );
      final s = stateOf(c);
      expect(s.status, FocusStatus.ready);
      expect(s.restMinutes, 10);
      expect(formatFocusClock(s.remaining), '45:00');
      expect(s.at, base);
      expect(s.notice, isNull);
      expect(await repoOf(c).all(), isEmpty);
    });

    test('用户已操作后，迟到的偏好读取不覆盖当前状态', () async {
      await FocusRepository(db).writePrefs(focusMinutes: 45, restMinutes: 10);
      final c = createContainer();
      final ctrl = ctrlOf(c);

      // 不等偏好读取，立刻改时长（用户操作优先）。
      await ctrl.applyDurations(focusMinutes: 15, restMinutes: 5);
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(stateOf(c).focusMinutes, 15);
      expect(stateOf(c).restMinutes, 5);
      expect(formatFocusClock(stateOf(c).remaining), '15:00');
      expect(await repoOf(c).readPrefs(), (focusMinutes: 15, restMinutes: 5));
    });

    test('用户已开始后，迟到的偏好不会改写运行中的时长（按开始时的 25/5）', () async {
      await FocusRepository(db).writePrefs(focusMinutes: 45, restMinutes: 10);
      final c = createContainer();
      final ctrl = ctrlOf(c);

      await ctrl.start();
      await Future<void>.delayed(const Duration(milliseconds: 80));
      final s = stateOf(c);
      expect(s.status, FocusStatus.running);
      expect(s.focusMinutes, 25, reason: '用户已开始，不再被偏好覆盖');
      expect(s.restMinutes, 5);
      expect(s.endAt, base.add(focus25));
      final row = (await repoOf(c).all()).single;
      expect(row.plannedMinutes, 25);
    });
  });

  group('开始与预约 4201/4202', () {
    test('start：落库 + running + 预约 4201/4202（时间/标题/正文）；权限已开不申请', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);

      await ctrl.start();

      final s = stateOf(c);
      expect(s.status, FocusStatus.running);
      expect(s.phase, FocusPhase.focus);
      expect(s.at, base);
      expect(s.endAt, base.add(focus25));
      expect(formatFocusClock(s.remaining), '25:00');
      expect(s.sessionId, isNotNull);
      expect(s.notice, isNull);
      expect(s.pausedRemaining, isNull);
      expect(s.canEditDurations, isFalse);

      // 数据库：开始即插入 completed=false 的 open 行。
      final rows = await repoOf(c).all();
      expect(rows, hasLength(1));
      final row = rows.single;
      expect(row.id, s.sessionId);
      expect(row.startedAt, base.millisecondsSinceEpoch);
      expect(row.endedAt, isNull);
      expect(row.plannedMinutes, 25);
      expect(row.completed, isFalse);
      expect(row.createdAt, base.millisecondsSinceEpoch);

      // 预约：4201 专注结束、4202 休息结束，时间精确到毫秒（带实际秒）。
      expect(fake.scheduled, hasLength(2));
      final focusAlarm = fake.scheduled[0];
      expect(focusAlarm.id, 4201);
      expect(focusAlarm.at, base.add(focus25));
      expect(focusAlarm.title, focusEndTitle);
      expect(focusAlarm.body, focusEndBody(5));
      expect(focusAlarm.exact, isTrue);

      final restAlarm = fake.scheduled[1];
      expect(restAlarm.id, 4202);
      expect(restAlarm.at, base.add(focus25 + rest5));
      expect(restAlarm.title, restEndTitle);
      expect(restAlarm.body, restEndBody);
      expect(restAlarm.exact, isTrue);

      expect(fake.pending, {4201, 4202});
      expect(fake.shown, isEmpty);
      expect(fake.vibrationCues, 0);
      expect(fake.requestNotificationCalls, 0, reason: '权限已开不主动申请');
      expect(fake.ensureReadyCalls, greaterThanOrEqualTo(1));

      // 收尾：停止 ticker，避免测试挂起。
      await ctrl.leave();
    });

    test('连点两次 / 运行中再 start：只开一条记录、只预约一次', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);

      await Future.wait([ctrl.start(), ctrl.start()]);
      await ctrl.start();

      final s = stateOf(c);
      expect(s.status, FocusStatus.running);
      expect(s.endAt, base.add(focus25));
      expect(await repoOf(c).all(), hasLength(1));
      expect(fake.scheduled, hasLength(2));
      expect(fake.pending, {4201, 4202});
      expect(stateOf(c).sessionId, s.sessionId);

      await ctrl.leave();
    });

    test('自定义 45/10 后开始：预约时间与休息文案随设置变化', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);
      await ctrl.applyDurations(focusMinutes: 45, restMinutes: 10);
      expect(formatFocusClock(stateOf(c).remaining), '45:00');

      await ctrl.start();
      final s = stateOf(c);
      expect(s.endAt, base.add(const Duration(minutes: 45)));
      expect(s.focusMinutes, 45);
      expect(s.restMinutes, 10);
      expect(fake.scheduled, hasLength(2));
      expect(fake.scheduled[0].id, 4201);
      expect(fake.scheduled[0].at, base.add(const Duration(minutes: 45)));
      expect(fake.scheduled[0].body, focusEndBody(10));
      expect(fake.scheduled[1].id, 4202);
      expect(fake.scheduled[1].at, base.add(const Duration(minutes: 55)));
      expect((await repoOf(c).all()).single.plannedMinutes, 45);

      await ctrl.leave();
    });
  });

  group('暂停 / 继续', () {
    test('暂停：取消 4201/4202、冻结剩余、停 ticker 不再推进', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);
      await ctrl.start();
      final sessionId = stateOf(c).sessionId!;

      now = base.add(const Duration(minutes: 10));
      await ctrl.pause();

      final paused = stateOf(c);
      expect(paused.status, FocusStatus.paused);
      expect(paused.phase, FocusPhase.focus);
      expect(paused.pausedRemaining, const Duration(minutes: 15));
      expect(paused.endAt, isNull);
      expect(paused.at, base.add(const Duration(minutes: 10)));
      expect(formatFocusClock(paused.remaining), '15:00');
      expect(paused.sessionId, sessionId);
      expect(paused.notice, isNull);

      expect(fake.pending, isEmpty);
      expect(fake.cancelledPending, [4201, 4202]);
      expect(fake.shown, isEmpty);
      expect(fake.vibrationCues, 0);

      // 暂停期间数据库仍是 open 行（未完成、无 ended_at）。
      var row = (await repoOf(c).byId(sessionId))!;
      expect(row.completed, isFalse);
      expect(row.endedAt, isNull);

      // 暂停后即使时钟越过原到点时间，ticker 不再推进、不落库、不提示。
      now = base.add(const Duration(minutes: 40));
      await Future<void>.delayed(const Duration(milliseconds: 600));
      final still = stateOf(c);
      expect(still.status, FocusStatus.paused);
      expect(still.remaining, const Duration(minutes: 15));
      expect(still.at, base.add(const Duration(minutes: 10)));
      expect(still.notice, isNull);
      expect(fake.shown, isEmpty);
      expect(fake.vibrationCues, 0);
      row = (await repoOf(c).byId(sessionId))!;
      expect(row.completed, isFalse);
      expect(row.endedAt, isNull);

      await ctrl.leave();
    });

    test('继续（专注阶段）：按剩余重排 4201（新 endAt）与 4202（新 endAt+休息），剩余不丢秒', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);
      await ctrl.start();

      now = base.add(const Duration(minutes: 10));
      await ctrl.pause();
      // 暂停 10 分钟后再继续：剩余仍 15:00，新结束时间 = 继续时刻 + 15 分钟。
      now = base.add(const Duration(minutes: 20));
      await ctrl.resume();

      final resumed = stateOf(c);
      expect(resumed.status, FocusStatus.running);
      expect(resumed.phase, FocusPhase.focus);
      expect(resumed.endAt, base.add(const Duration(minutes: 35)));
      expect(resumed.pausedRemaining, isNull);
      expect(resumed.at, base.add(const Duration(minutes: 20)));
      expect(formatFocusClock(resumed.remaining), '15:00');

      // 新增的两次预约：4201 新 endAt、4202 = 新 endAt + 休息 5 分钟。
      expect(fake.scheduled, hasLength(4));
      expect(fake.scheduled[2].id, 4201);
      expect(fake.scheduled[2].at, base.add(const Duration(minutes: 35)));
      expect(fake.scheduled[2].title, focusEndTitle);
      expect(fake.scheduled[2].body, focusEndBody(5));
      expect(fake.scheduled[3].id, 4202);
      expect(fake.scheduled[3].at, base.add(const Duration(minutes: 40)));
      expect(fake.scheduled[3].title, restEndTitle);
      expect(fake.scheduled[3].body, restEndBody);
      expect(fake.pending, {4201, 4202});

      // 继续后正常走时：又过 30 秒，剩余正好少 30 秒（ticker 用 endAt 重算）。
      now = base.add(const Duration(minutes: 20, seconds: 30));
      await waitFor(
        () => stateOf(c).remaining == const Duration(minutes: 14, seconds: 30),
        reason: '继续后 ticker 应按新 endAt 重算剩余',
      );
      expect(stateOf(c).endAt, base.add(const Duration(minutes: 35)));
      expect(formatFocusClock(stateOf(c).remaining), '14:30');

      await ctrl.leave();
    });

    test('休息阶段暂停/继续：只重排 4202，不重排 4201', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);
      await ctrl.start();

      // 专注到点 → 自动进休息（前台：取消 4201 并立即弹）。
      now = base.add(focus25);
      await ctrl.onAppResumed();
      expect(stateOf(c).phase, FocusPhase.rest);
      expect(fake.pending, {4202});
      expect(fake.shown.map((s) => s.id), [4201]);

      // 休息 2 分钟后暂停：剩余 3:00，取消 4202。
      now = base.add(const Duration(minutes: 27));
      await ctrl.pause();
      expect(stateOf(c).status, FocusStatus.paused);
      expect(stateOf(c).phase, FocusPhase.rest);
      expect(stateOf(c).pausedRemaining, const Duration(minutes: 3));
      expect(fake.pending, isEmpty);
      expect(fake.cancelledPending, [4201, 4202]);

      // 暂停 8 分钟后继续：只重排 4202，时间 = 继续时刻 + 3 分钟。
      now = base.add(const Duration(minutes: 35));
      await ctrl.resume();
      final resumed = stateOf(c);
      expect(resumed.status, FocusStatus.running);
      expect(resumed.phase, FocusPhase.rest);
      expect(resumed.endAt, base.add(const Duration(minutes: 38)));
      expect(formatFocusClock(resumed.remaining), '03:00');
      expect(fake.scheduled, hasLength(3), reason: '休息阶段继续只新增 4202 一条预约');
      expect(fake.scheduled.last.id, 4202);
      expect(fake.scheduled.last.at, base.add(const Duration(minutes: 38)));
      expect(fake.scheduled.last.title, restEndTitle);
      expect(fake.scheduled.last.body, restEndBody);
      expect(fake.pending, {4202});

      // 休息到点：4202 前台提示一次，进入 done。
      now = base.add(const Duration(minutes: 38));
      await ctrl.onAppResumed();
      expect(stateOf(c).status, FocusStatus.done);
      expect(stateOf(c).phase, FocusPhase.focus);
      expect(stateOf(c).notice, restEndNotice);
      expect(fake.shown.map((s) => s.id), [4201, 4202]);
      expect(fake.shown.last.title, restEndTitle);
      expect(fake.shown.last.body, restEndBody);
      expect(fake.vibrationCues, 2);
      expect(fake.pending, isEmpty);
      final row = (await repoOf(c).all()).single;
      expect(row.completed, isTrue);
      expect(row.endedAt, base.add(focus25).millisecondsSinceEpoch);
    });
  });

  group('到点收口：前台 / 后台 / ticker', () {
    test('前台专注到点：showNow 4201 + cueVibration + notice，写 completed 并刷新今日统计', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);

      // 先把「今日统计」读出来缓存住，验证到点后确实被 invalidate 重算。
      expect(await c.read(focusTodaySummaryProvider.future), FocusTodaySummary.empty);

      await ctrl.start();
      final sessionId = stateOf(c).sessionId!;

      now = base.add(focus25);
      await ctrl.onAppResumed();

      final s = stateOf(c);
      expect(s.phase, FocusPhase.rest);
      expect(s.status, FocusStatus.running);
      expect(s.endAt, base.add(focus25 + rest5));
      expect(s.remaining, rest5);
      expect(formatFocusClock(s.remaining), '05:00');
      expect(s.notice, focusEndNotice);
      expect(s.sessionId, isNull, reason: '完成后清 sessionId，避免 reset/leave 再 abandon');
      expect(s.at, base.add(focus25));

      // 前台到点：原生预约尚未触发 → 取消预约 + 立即弹 + 震动；4202 仍留给休息结束。
      expect(fake.shown, hasLength(1));
      expect(fake.shown.single.id, 4201);
      expect(fake.shown.single.title, focusEndTitle);
      expect(fake.shown.single.body, focusEndBody(5));
      expect(fake.vibrationCues, 1);
      expect(fake.cancelledPending, [4201]);
      expect(fake.pending, {4202});

      // 完成记录：completed=true，ended_at = 实际到点时间（不是写库时间）。
      final row = (await repoOf(c).byId(sessionId))!;
      expect(row.completed, isTrue);
      expect(row.endedAt, base.add(focus25).millisecondsSinceEpoch);
      expect(row.plannedMinutes, 25);
      expect(row.startedAt, base.millisecondsSinceEpoch);

      // 今日统计刷新：1 次 / 25 分钟。
      expect(
        await c.read(focusTodaySummaryProvider.future),
        const FocusTodaySummary(count: 1, minutes: 25),
      );
      expect(
        await repoOf(c).todaySummary(base.add(focus25)),
        const FocusTodaySummary(count: 1, minutes: 25),
      );

      await ctrl.leave();
    });

    test('休息到点：showNow 4202 + cueVibration + notice，done 后不自动开下一轮', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);
      await ctrl.start();

      now = base.add(focus25);
      await ctrl.onAppResumed();
      now = base.add(focus25 + rest5);
      await ctrl.onAppResumed();

      final done = stateOf(c);
      expect(done.status, FocusStatus.done);
      expect(done.phase, FocusPhase.focus);
      expect(done.endAt, isNull);
      expect(done.pausedRemaining, isNull);
      expect(done.sessionId, isNull);
      expect(done.remaining, Duration.zero);
      expect(formatFocusClock(done.remaining), '00:00');
      expect(done.notice, restEndNotice);
      expect(done.canEditDurations, isTrue);
      expect(done.at, base.add(focus25 + rest5));

      expect(fake.shown.map((s) => s.id), [4201, 4202]);
      expect(fake.shown.last.title, restEndTitle);
      expect(fake.shown.last.body, restEndBody);
      expect(fake.vibrationCues, 2);
      expect(fake.pending, isEmpty);
      expect(fake.cancelledPending, [4201, 4202]);

      final rows = await repoOf(c).all();
      expect(rows, hasLength(1), reason: '休息段不入表');
      expect(rows.single.completed, isTrue);
      expect(rows.single.endedAt, base.add(focus25).millisecondsSinceEpoch);
      expect(
        await c.read(focusTodaySummaryProvider.future),
        const FocusTodaySummary(count: 1, minutes: 25),
      );

      // 完成后再等很久：停住，不自动开下一轮，也不再多发通知/震动。
      now = base.add(const Duration(hours: 3));
      await Future<void>.delayed(const Duration(milliseconds: 600));
      final idle = stateOf(c);
      expect(idle.status, FocusStatus.done);
      expect(idle.phase, FocusPhase.focus);
      expect(idle.endAt, isNull);
      expect(idle.sessionId, isNull);
      expect(idle.notice, restEndNotice);
      expect(fake.shown, hasLength(2));
      expect(fake.vibrationCues, 2);
      expect(await repoOf(c).all(), hasLength(1));
    });

    test('ticker 自动驱动：改 now 后无需手动调用，250ms 内进休息、再休息到点完成', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);
      await ctrl.start();

      now = base.add(focus25);
      await waitFor(
        () => stateOf(c).phase == FocusPhase.rest && stateOf(c).notice != null,
        reason: 'ticker 应自动检测专注到点并进入休息',
      );
      var s = stateOf(c);
      expect(s.status, FocusStatus.running);
      expect(s.endAt, base.add(focus25 + rest5));
      expect(s.notice, focusEndNotice);
      expect(fake.shown.map((x) => x.id), [4201]);
      expect(fake.vibrationCues, 1);
      expect(fake.pending, {4202});
      expect((await repoOf(c).all()).single.completed, isTrue);

      now = base.add(focus25 + rest5);
      await waitFor(
        () => stateOf(c).status == FocusStatus.done &&
            stateOf(c).notice == restEndNotice,
        reason: 'ticker 应自动检测休息到点并完成',
      );
      s = stateOf(c);
      expect(s.phase, FocusPhase.focus);
      expect(s.endAt, isNull);
      expect(s.sessionId, isNull);
      expect(s.remaining, Duration.zero);
      expect(fake.shown.map((x) => x.id), [4201, 4202]);
      expect(fake.vibrationCues, 2);
      expect(fake.pending, isEmpty);
      expect(await repoOf(c).all(), hasLength(1));
      expect(
        await c.read(focusTodaySummaryProvider.future),
        const FocusTodaySummary(count: 1, minutes: 25),
      );
    });

    test('后台到点（原生已触发 2 秒后回前台）：不重复 showNow，仍写完成 + notice，无多余 pending', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);
      await ctrl.start();
      final sessionId = stateOf(c).sessionId!;

      // 后台期间原生闹钟到点：4201 已触发移出 pending；4202（休息结束）还没到。
      now = base.add(focus25).add(const Duration(seconds: 2));
      await fake.fireDue(now);
      expect(fake.pending, {4202});
      expect(fake.shown, isEmpty);

      await ctrl.onAppResumed();

      final s = stateOf(c);
      expect(s.phase, FocusPhase.rest);
      expect(s.status, FocusStatus.running);
      expect(s.endAt, base.add(focus25 + rest5));
      expect(s.notice, focusEndNotice);
      expect(s.sessionId, isNull);
      expect(fake.shown, isEmpty, reason: '原生已弹过，不重复 showNow');
      expect(fake.vibrationCues, 1, reason: '刚跨过 <5s 仍补震动');
      expect(fake.pending, {4202}, reason: '只保留休息结束预约，不残留 4201');
      expect(fake.cancelledPending, isEmpty);

      final row = (await repoOf(c).byId(sessionId))!;
      expect(row.completed, isTrue);
      expect(row.endedAt, base.add(focus25).millisecondsSinceEpoch);
      expect(
        await c.read(focusTodaySummaryProvider.future),
        const FocusTodaySummary(count: 1, minutes: 25),
      );
    });

    test('后台很久回来（超过休息结束，原生已触发）：不 showNow、不震动、无残留 pending，直接 done', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);
      await ctrl.start();

      now = base.add(const Duration(minutes: 40));
      await fake.fireDue(now);
      expect(fake.pending, isEmpty, reason: '4201/4202 都已到点触发');

      await ctrl.onAppResumed();

      final s = stateOf(c);
      expect(s.status, FocusStatus.done);
      expect(s.phase, FocusPhase.focus);
      expect(s.notice, restEndNotice);
      expect(s.endAt, isNull);
      expect(s.sessionId, isNull);
      expect(s.remaining, Duration.zero);
      expect(fake.shown, isEmpty);
      expect(fake.vibrationCues, 0);
      expect(fake.pending, isEmpty);
      expect(fake.cancelledPending, isEmpty);

      // 仍然补写完成记录（ended_at 用专注实际到点时间），并计入今日统计。
      final row = (await repoOf(c).all()).single;
      expect(row.completed, isTrue);
      expect(row.endedAt, base.add(focus25).millisecondsSinceEpoch);
      expect(
        await c.read(focusTodaySummaryProvider.future),
        const FocusTodaySummary(count: 1, minutes: 25),
      );
    });

    test('后台很久回来（原生未触发）：只取消残留预约、不 showNow、不震动，仍写完成', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);
      await ctrl.start();

      now = base.add(const Duration(minutes: 40));
      await ctrl.onAppResumed();

      final s = stateOf(c);
      expect(s.status, FocusStatus.done);
      expect(s.notice, restEndNotice);
      expect(fake.shown, isEmpty);
      expect(fake.vibrationCues, 0);
      expect(fake.pending, isEmpty);
      expect(fake.cancelledPending, [4201, 4202]);
      final row = (await repoOf(c).all()).single;
      expect(row.completed, isTrue);
      expect(row.endedAt, base.add(focus25).millisecondsSinceEpoch);
    });

    test('后台 1 分钟回来（专注已过点、休息未到点，原生未触发）：取消过期 4201、保留 4202，不 showNow', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);
      await ctrl.start();

      now = base.add(const Duration(minutes: 26));
      await ctrl.onAppResumed();

      final s = stateOf(c);
      expect(s.phase, FocusPhase.rest);
      expect(s.status, FocusStatus.running);
      expect(s.endAt, base.add(focus25 + rest5));
      expect(formatFocusClock(s.remaining), '04:00');
      expect(s.notice, focusEndNotice);
      expect(fake.shown, isEmpty, reason: '距到点 1 分钟，不算刚跨过');
      expect(fake.vibrationCues, 0);
      expect(fake.cancelledPending, [4201], reason: '只清过期 4201');
      expect(fake.pending, {4202}, reason: '4202 仍准点提醒休息结束');
      final row = (await repoOf(c).all()).single;
      expect(row.completed, isTrue);
      expect(row.endedAt, base.add(focus25).millisecondsSinceEpoch);
    });

    test('「刚跨过」边界：距到点 4 秒仍补弹 4201，距到点 5 秒整只清预约不弹', () async {
      // 4 秒：算刚跨过 → 预约还在就取消并 showNow + 震动。
      final c1 = createContainer();
      final ctrl1 = ctrlOf(c1);
      await ctrl1.start();
      now = base.add(focus25).add(const Duration(seconds: 4));
      await ctrl1.onAppResumed();
      expect(stateOf(c1).phase, FocusPhase.rest);
      expect(stateOf(c1).notice, focusEndNotice);
      expect(fake.shown.map((s) => s.id), [4201]);
      expect(fake.vibrationCues, 1);
      expect(fake.cancelledPending, [4201]);
      expect(fake.pending, {4202});
      await ctrl1.leave();

      // 5 秒整：不再算刚跨过 → 只取消过期预约，不 showNow、不震动，notice 仍给。
      // 用独立内存库，避免复用上面已留下一条未完成记录的 db。
      final db2 = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db2.close);
      final fake2 = FakeFocusAlertPlatform();
      final c2 = createContainer(alert: fake2, database: db2);
      final ctrl2 = ctrlOf(c2);
      now = base;
      await ctrl2.start();
      now = base.add(focus25).add(const Duration(seconds: 5));
      await ctrl2.onAppResumed();
      final s2 = stateOf(c2);
      expect(s2.phase, FocusPhase.rest);
      expect(s2.notice, focusEndNotice);
      expect(fake2.shown, isEmpty);
      expect(fake2.vibrationCues, 0);
      expect(fake2.cancelledPending, [4201]);
      expect(fake2.pending, {4202});
      expect((await repoOf(c2).all()).single.completed, isTrue);
    });

    test('同一拍同时跨过专注与休息：只为 4202 提示一次，4201 预约清掉，只写一条 completed', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);
      await ctrl.start();
      final sessionId = stateOf(c).sessionId!;

      // 恰好在休息终点回前台：专注与休息在同一拍里都跨过。
      now = base.add(focus25 + rest5);
      await ctrl.onAppResumed();

      final s = stateOf(c);
      expect(s.status, FocusStatus.done);
      expect(s.phase, FocusPhase.focus);
      expect(s.notice, restEndNotice, reason: '同时跨过用「休息结束」文案');
      expect(s.endAt, isNull);
      expect(s.sessionId, isNull);
      expect(s.remaining, Duration.zero);

      expect(fake.shown, hasLength(1), reason: '只提示一次');
      expect(fake.shown.single.id, 4202);
      expect(fake.shown.single.title, restEndTitle);
      expect(fake.shown.single.body, restEndBody);
      expect(fake.vibrationCues, 1);
      expect(fake.pending, isEmpty, reason: '4201 残留预约也被清掉');
      expect(fake.cancelledPending, [4201, 4202]);

      final rows = await repoOf(c).all();
      expect(rows, hasLength(1));
      expect(rows.single.id, sessionId);
      expect(rows.single.completed, isTrue);
      expect(rows.single.endedAt, base.add(focus25).millisecondsSinceEpoch);
      expect(
        await c.read(focusTodaySummaryProvider.future),
        const FocusTodaySummary(count: 1, minutes: 25),
      );
    });

    test('同时跨过且原生已触发（1 秒后回前台）：不重复弹、通知 4202、仍震动一次并完成', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);
      await ctrl.start();

      now = base.add(focus25 + rest5).add(const Duration(seconds: 1));
      await fake.fireDue(now);
      expect(fake.pending, isEmpty);

      await ctrl.onAppResumed();

      final s = stateOf(c);
      expect(s.status, FocusStatus.done);
      expect(s.notice, restEndNotice);
      expect(fake.shown, isEmpty);
      expect(fake.vibrationCues, 1);
      expect(fake.pending, isEmpty);
      expect(fake.cancelledPending, isEmpty);
      expect((await repoOf(c).all()).single.completed, isTrue);
    });
  });

  group('跳过休息', () {
    test('休息中跳过：取消 4202、done + notice、ticker 停、统计仍计 1 次；之后可再开新一轮', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);
      await ctrl.start();
      now = base.add(focus25);
      await ctrl.onAppResumed();
      // 先确认已进入休息，4202 在预约中。
      expect(stateOf(c).phase, FocusPhase.rest);
      expect(fake.pending, {4202});

      now = base.add(const Duration(minutes: 27));
      await ctrl.skipRest();

      final s = stateOf(c);
      expect(s.phase, FocusPhase.focus);
      expect(s.status, FocusStatus.done);
      expect(s.notice, skipRestNotice);
      expect(s.endAt, isNull);
      expect(s.pausedRemaining, isNull);
      expect(s.sessionId, isNull);
      expect(s.remaining, Duration.zero);
      expect(s.at, base.add(const Duration(minutes: 27)));
      expect(s.canEditDurations, isTrue);

      expect(fake.pending, isEmpty);
      expect(fake.cancelledPending, [4201, 4202]);
      expect(fake.shown.map((x) => x.id), [4201], reason: '跳过休息不额外弹通知');
      expect(fake.vibrationCues, 1);
      final row = (await repoOf(c).all()).single;
      expect(row.completed, isTrue);
      expect(row.endedAt, base.add(focus25).millisecondsSinceEpoch);
      expect(
        await c.read(focusTodaySummaryProvider.future),
        const FocusTodaySummary(count: 1, minutes: 25),
      );

      // 跳过之后停住：不再自动开，也不自动恢复休息。
      now = base.add(const Duration(hours: 2));
      await Future<void>.delayed(const Duration(milliseconds: 500));
      expect(stateOf(c).status, FocusStatus.done);
      expect(stateOf(c).notice, skipRestNotice);
      expect(fake.shown, hasLength(1));
      expect(await repoOf(c).all(), hasLength(1));

      // done 后可直接开始下一轮：新 sessionId、notice 清空、新 endAt。
      final nextStart = base.add(const Duration(hours: 2));
      await ctrl.start();
      final next = stateOf(c);
      expect(next.status, FocusStatus.running);
      expect(next.phase, FocusPhase.focus);
      expect(next.notice, isNull);
      expect(next.sessionId, isNotNull);
      expect(next.sessionId, isNot(row.id));
      expect(next.endAt, nextStart.add(focus25));
      expect(await repoOf(c).all(), hasLength(2));

      await ctrl.leave();
    });

    test('休息暂停中也能跳过：取消 4202、done + notice、写完成记录', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);
      await ctrl.start();
      now = base.add(focus25);
      await ctrl.onAppResumed();

      now = base.add(const Duration(minutes: 26));
      await ctrl.pause();
      expect(stateOf(c).status, FocusStatus.paused);
      expect(stateOf(c).phase, FocusPhase.rest);

      now = base.add(const Duration(minutes: 28));
      await ctrl.skipRest();

      final s = stateOf(c);
      expect(s.status, FocusStatus.done);
      expect(s.phase, FocusPhase.focus);
      expect(s.notice, skipRestNotice);
      expect(s.pausedRemaining, isNull);
      expect(s.endAt, isNull);
      expect(s.remaining, Duration.zero);
      expect(fake.pending, isEmpty);
      expect(fake.cancelledPending, [4201, 4202]);
      final row = (await repoOf(c).all()).single;
      expect(row.completed, isTrue);
      expect(row.endedAt, base.add(focus25).millisecondsSinceEpoch);
    });

    test('非休息阶段 skipRest 无操作：ready / 专注 running 均不改状态、不取消预约', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);

      await ctrl.skipRest();
      expect(stateOf(c).status, FocusStatus.ready);
      expect(fake.scheduled, isEmpty);
      expect(fake.cancelledPending, isEmpty);

      await ctrl.start();
      final before = stateOf(c);
      await ctrl.skipRest();
      final after = stateOf(c);
      expect(after.status, FocusStatus.running);
      expect(after.phase, FocusPhase.focus);
      expect(after.endAt, before.endAt);
      expect(after.notice, isNull);
      expect(fake.pending, {4201, 4202});
      expect(fake.scheduled, hasLength(2));

      await ctrl.leave();
    });
  });

  group('重置 / 离开：未完成收口', () {
    test('专注中重置：取消 4201/4202、写 completed=false + ended_at、回 ready 保留时长、统计仍 0', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);
      await ctrl.applyDurations(focusMinutes: 45, restMinutes: 10);
      await ctrl.start();
      final sessionId = stateOf(c).sessionId!;

      now = base.add(const Duration(minutes: 10));
      await ctrl.reset();

      final s = stateOf(c);
      expect(s.status, FocusStatus.ready);
      expect(s.phase, FocusPhase.focus);
      expect(s.focusMinutes, 45);
      expect(s.restMinutes, 10);
      expect(formatFocusClock(s.remaining), '45:00');
      expect(s.at, base.add(const Duration(minutes: 10)));
      expect(s.endAt, isNull);
      expect(s.pausedRemaining, isNull);
      expect(s.sessionId, isNull);
      expect(s.notice, isNull);

      expect(fake.pending, isEmpty);
      expect(fake.cancelledPending, [4201, 4202]);
      expect(fake.shown, isEmpty);

      final row = (await repoOf(c).byId(sessionId))!;
      expect(row.completed, isFalse);
      expect(row.endedAt, base.add(const Duration(minutes: 10)).millisecondsSinceEpoch);
      expect(row.plannedMinutes, 45);
      expect(await repoOf(c).todaySummary(base.add(const Duration(minutes: 10))), FocusTodaySummary.empty);
      expect(
        await c.read(focusTodaySummaryProvider.future),
        FocusTodaySummary.empty,
        reason: '未完成不计数',
      );

      // 重置后停住：时钟再走也不推进。
      now = base.add(const Duration(hours: 2));
      await Future<void>.delayed(const Duration(milliseconds: 500));
      expect(stateOf(c).status, FocusStatus.ready);
      expect(stateOf(c).at, base.add(const Duration(minutes: 10)));
      expect(await repoOf(c).all(), hasLength(1));
    });

    test('暂停中重置：写未完成（ended_at = 重置时刻）、回 ready 保留时长', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);
      await ctrl.applyDurations(focusMinutes: 30, restMinutes: 8);
      await ctrl.start();
      final sessionId = stateOf(c).sessionId!;

      now = base.add(const Duration(minutes: 5));
      await ctrl.pause();
      now = base.add(const Duration(minutes: 12));
      await ctrl.reset();

      final s = stateOf(c);
      expect(s.status, FocusStatus.ready);
      expect(s.focusMinutes, 30);
      expect(s.restMinutes, 8);
      expect(formatFocusClock(s.remaining), '30:00');
      expect(s.at, base.add(const Duration(minutes: 12)));
      expect(fake.pending, isEmpty);
      expect(fake.cancelledPending, [4201, 4202]);
      final row = (await repoOf(c).byId(sessionId))!;
      expect(row.completed, isFalse);
      expect(row.endedAt, base.add(const Duration(minutes: 12)).millisecondsSinceEpoch);
    });

    test('离开：取消预约、写未完成、回 ready 保留时长、notice 清空；leave() 幂等', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);
      await ctrl.applyDurations(focusMinutes: 45, restMinutes: 10);
      await ctrl.start();
      final sessionId = stateOf(c).sessionId!;

      final leaveAt = base.add(const Duration(minutes: 7));
      now = leaveAt;
      await ctrl.leave();

      var s = stateOf(c);
      expect(s.status, FocusStatus.ready);
      expect(s.phase, FocusPhase.focus);
      expect(s.focusMinutes, 45);
      expect(s.restMinutes, 10);
      expect(formatFocusClock(s.remaining), '45:00');
      expect(s.at, leaveAt);
      expect(s.endAt, isNull);
      expect(s.pausedRemaining, isNull);
      expect(s.sessionId, isNull);
      expect(s.notice, isNull);

      expect(fake.pending, isEmpty);
      expect(fake.cancelledPending, [4201, 4202]);
      expect(fake.shown, isEmpty);
      var row = (await repoOf(c).byId(sessionId))!;
      expect(row.completed, isFalse);
      expect(row.endedAt, leaveAt.millisecondsSinceEpoch);
      expect(
        await c.read(focusTodaySummaryProvider.future),
        FocusTodaySummary.empty,
      );

      // 第二次 leave（例如页面 dispose 与测试收尾重复调用）：不再改 ended_at、不重复取消。
      now = base.add(const Duration(minutes: 15));
      await ctrl.leave();
      s = stateOf(c);
      expect(s.status, FocusStatus.ready);
      expect(s.at, base.add(const Duration(minutes: 15)));
      expect(s.focusMinutes, 45);
      expect(s.restMinutes, 10);
      row = (await repoOf(c).byId(sessionId))!;
      expect(row.completed, isFalse);
      expect(row.endedAt, leaveAt.millisecondsSinceEpoch, reason: '幂等：第二次 leave 不改 ended_at');
      expect(fake.cancelledPending, [4201, 4202], reason: '没有 pending 可取消');
      expect(await repoOf(c).all(), hasLength(1));

      // 离开后 ticker 已停：即使时钟越过原到点时间，也不会补写完成。
      now = base.add(const Duration(hours: 3));
      await Future<void>.delayed(const Duration(milliseconds: 500));
      expect(stateOf(c).status, FocusStatus.ready);
      expect(stateOf(c).at, base.add(const Duration(minutes: 15)));
      expect((await repoOf(c).byId(sessionId))!.completed, isFalse);
      expect(fake.shown, isEmpty);
      expect(fake.vibrationCues, 0);
    });

    test('完成后 reset / leave：不把已完成记录降级；只把下一轮未完成记录收口', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);
      await ctrl.start();
      final firstId = stateOf(c).sessionId!;

      now = base.add(focus25);
      await ctrl.onAppResumed();
      now = base.add(focus25 + rest5);
      await ctrl.onAppResumed();
      expect(stateOf(c).status, FocusStatus.done);
      expect(stateOf(c).sessionId, isNull);

      // 完成后 reset：completed 记录保持不变。
      now = base.add(const Duration(minutes: 31));
      await ctrl.reset();
      expect(stateOf(c).status, FocusStatus.ready);
      expect(stateOf(c).sessionId, isNull);
      var rows = await repoOf(c).all();
      expect(rows, hasLength(1));
      expect(rows.single.id, firstId);
      expect(rows.single.completed, isTrue);
      expect(rows.single.endedAt, base.add(focus25).millisecondsSinceEpoch);

      // 第二轮开始后离开：只收口第二轮。
      final secondStart = base.add(const Duration(minutes: 33));
      now = secondStart;
      await ctrl.start();
      final secondId = stateOf(c).sessionId!;
      expect(secondId, isNot(firstId));

      final leaveAt = secondStart.add(const Duration(minutes: 4));
      now = leaveAt;
      await ctrl.leave();

      rows = await repoOf(c).all();
      expect(rows, hasLength(2));
      expect(rows[0].completed, isTrue);
      expect(rows[0].endedAt, base.add(focus25).millisecondsSinceEpoch);
      expect(rows[1].id, secondId);
      expect(rows[1].completed, isFalse);
      expect(rows[1].endedAt, leaveAt.millisecondsSinceEpoch);
      expect(
        await c.read(focusTodaySummaryProvider.future),
        const FocusTodaySummary(count: 1, minutes: 25),
      );
    });

    test('ready 状态 reset / leave：不写库、不崩、at 更新、时长保留', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);
      await ctrl.applyDurations(focusMinutes: 15, restMinutes: 5);

      now = base.add(const Duration(minutes: 5));
      await ctrl.reset();
      expect(stateOf(c).status, FocusStatus.ready);
      expect(stateOf(c).at, base.add(const Duration(minutes: 5)));
      expect(formatFocusClock(stateOf(c).remaining), '15:00');

      now = base.add(const Duration(minutes: 8));
      await ctrl.leave();
      final s = stateOf(c);
      expect(s.status, FocusStatus.ready);
      expect(s.focusMinutes, 15);
      expect(s.restMinutes, 5);
      expect(s.at, base.add(const Duration(minutes: 8)));
      expect(s.notice, isNull);
      expect(await repoOf(c).all(), isEmpty);
      expect(fake.scheduled, isEmpty);
      expect(fake.cancelledPending, isEmpty);
      expect(fake.shown, isEmpty);
      expect(fake.vibrationCues, 0);
    });
  });

  group('通知权限与诊断', () {
    test('通知权限未开且申请被拒：仍能开始、到点、完成，记录与统计正常、不崩', () async {
      fake.notificationsEnabled = false;
      fake.requestNotificationsResult = false;
      final c = createContainer();
      final ctrl = ctrlOf(c);

      await ctrl.start();
      expect(stateOf(c).status, FocusStatus.running);
      expect(fake.requestNotificationCalls, 1, reason: '未开权限时开始自动申请一次');
      expect(fake.notificationsEnabled, isFalse);
      expect(fake.scheduled, hasLength(2), reason: '权限未开不拦着预约');
      expect(fake.pending, {4201, 4202});
      final sessionId = stateOf(c).sessionId!;
      expect((await repoOf(c).byId(sessionId))!.completed, isFalse);

      // 专注到点：仍有页内提示与震动，记录照写。
      now = base.add(focus25);
      await ctrl.onAppResumed();
      expect(stateOf(c).phase, FocusPhase.rest);
      expect(stateOf(c).notice, focusEndNotice);
      expect(fake.shown.map((x) => x.id), [4201]);
      expect(fake.vibrationCues, 1);
      expect(fake.pending, {4202});
      expect((await repoOf(c).byId(sessionId))!.completed, isTrue);

      // 休息到点：完成，统计 1 次 / 25 分钟。
      now = base.add(focus25 + rest5);
      await ctrl.onAppResumed();
      expect(stateOf(c).status, FocusStatus.done);
      expect(stateOf(c).notice, restEndNotice);
      expect(fake.shown.map((x) => x.id), [4201, 4202]);
      expect(fake.vibrationCues, 2);
      expect(fake.pending, isEmpty);
      expect(
        await c.read(focusTodaySummaryProvider.future),
        const FocusTodaySummary(count: 1, minutes: 25),
      );

      // 诊断如实反映权限未开（申请被拒），不崩。
      final diag = await c.read(focusAlertDiagnosticsProvider.future);
      expect(diag.notificationsEnabled, isFalse);
      expect(diag.channelAvailable, isTrue);
      expect(diag.channelMuted, isFalse);
      expect(diag.notificationsReady, isFalse);
      expect(fake.requestNotificationCalls, 1);
    });

    test('通知权限未开但申请成功：start 自动申请一次，诊断刷新为已开启', () async {
      fake.notificationsEnabled = false;
      fake.requestNotificationsResult = true;
      final c = createContainer();
      final ctrl = ctrlOf(c);

      await ctrl.start();

      expect(stateOf(c).status, FocusStatus.running);
      expect(fake.requestNotificationCalls, 1);
      expect(fake.notificationsEnabled, isTrue);
      expect(fake.scheduled, hasLength(2));
      expect(fake.pending, {4201, 4202});

      final diag = await c.read(focusAlertDiagnosticsProvider.future);
      expect(diag.notificationsEnabled, isTrue);
      expect(diag.notificationsReady, isTrue);

      await ctrl.leave();
    });

    test('requestNotificationsPermission / openNotificationSettings：调平台、刷新诊断、失败不崩', () async {
      fake.notificationsEnabled = false;
      fake.requestNotificationsResult = false;
      fake.openSettingsResult = false;
      final c = createContainer();
      final ctrl = ctrlOf(c);

      await ctrl.requestNotificationsPermission();
      expect(fake.requestNotificationCalls, 1);
      await ctrl.openNotificationSettings();
      expect(fake.openSettingsCalls, 1);

      final diag = await c.read(focusAlertDiagnosticsProvider.future);
      expect(diag.notificationsEnabled, isFalse, reason: '申请被拒，诊断仍为未开');
      expect(fake.ensureReadyCalls, greaterThanOrEqualTo(1));

      // 申请成功 → invalidate 后诊断重算为已开启。
      fake.requestNotificationsResult = true;
      await ctrl.requestNotificationsPermission();
      expect(fake.requestNotificationCalls, 2);
      final diag2 = await c.read(focusAlertDiagnosticsProvider.future);
      expect(diag2.notificationsEnabled, isTrue);
      expect(diag2.notificationsReady, isTrue);

      // 打开设置成功路径也不崩。
      fake.openSettingsResult = true;
      await ctrl.openNotificationSettings();
      expect(fake.openSettingsCalls, 2);
    });

    test('onAppResumed 刷新通知诊断：用户在系统设置里改了权限/静音，回来能读到新状态', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);

      final before = await c.read(focusAlertDiagnosticsProvider.future);
      expect(before.notificationsEnabled, isTrue);
      expect(before.channelMuted, isFalse);
      final ensureCallsBefore = fake.ensureReadyCalls;

      // 模拟用户去系统设置关了通知并静音渠道。
      fake.notificationsEnabled = false;
      fake.channelMuted = true;

      await ctrl.onAppResumed();
      final after = await c.read(focusAlertDiagnosticsProvider.future);
      expect(after.notificationsEnabled, isFalse);
      expect(after.channelMuted, isTrue);
      expect(after.notificationsReady, isFalse);
      expect(fake.ensureReadyCalls, ensureCallsBefore + 1);
      expect(stateOf(c).status, FocusStatus.ready, reason: 'ready 时 onAppResumed 不改计时状态');
    });
  });

  group('时长设置与持久化', () {
    test('applyDurations：合法值写 prefs + 更新 state；越界抛 ArgumentError 且不写库', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);

      // 越界：抛 ArgumentError，state 与 prefs 都不变。
      await expectLater(
        ctrl.applyDurations(focusMinutes: 0, restMinutes: 5),
        throwsArgumentError,
      );
      await expectLater(
        ctrl.applyDurations(focusMinutes: 121, restMinutes: 5),
        throwsArgumentError,
      );
      await expectLater(
        ctrl.applyDurations(focusMinutes: 25, restMinutes: 0),
        throwsArgumentError,
      );
      await expectLater(
        ctrl.applyDurations(focusMinutes: 25, restMinutes: 61),
        throwsArgumentError,
      );
      expect(stateOf(c).focusMinutes, 25);
      expect(stateOf(c).restMinutes, 5);
      expect(stateOf(c).status, FocusStatus.ready);
      expect(await repoOf(c).readPrefs(), (focusMinutes: 25, restMinutes: 5));

      // 合法：45/10 → 写库 + state 更新，remaining 跟着变。
      await ctrl.applyDurations(focusMinutes: 45, restMinutes: 10);
      var s = stateOf(c);
      expect(s.focusMinutes, 45);
      expect(s.restMinutes, 10);
      expect(s.status, FocusStatus.ready);
      expect(formatFocusClock(s.remaining), '45:00');
      expect(s.at, base);
      expect(await repoOf(c).readPrefs(), (focusMinutes: 45, restMinutes: 10));

      // 边界值 120/60 也合法。
      await ctrl.applyDurations(focusMinutes: 120, restMinutes: 60);
      s = stateOf(c);
      expect(s.focusMinutes, 120);
      expect(s.restMinutes, 60);
      expect(formatFocusClock(s.remaining), '120:00');
      expect(await repoOf(c).readPrefs(), (focusMinutes: 120, restMinutes: 60));

      // 活动状态调用：不写库、不改 state、不动 endAt/预约。
      await ctrl.applyDurations(focusMinutes: 45, restMinutes: 10);
      await ctrl.start();
      final before = stateOf(c);
      await ctrl.applyDurations(focusMinutes: 15, restMinutes: 5);
      final after = stateOf(c);
      expect(after.focusMinutes, 45);
      expect(after.restMinutes, 10);
      expect(after.endAt, before.endAt);
      expect(after.status, FocusStatus.running);
      expect(await repoOf(c).readPrefs(), (focusMinutes: 45, restMinutes: 10));
      expect(fake.scheduled, hasLength(2));
      expect(fake.scheduled[0].body, focusEndBody(10));

      await ctrl.leave();
      expect(stateOf(c).focusMinutes, 45);
      expect(stateOf(c).restMinutes, 10);
    });

    test('done 状态可改时长（remaining 仍 0），再开始按新时长预约与落库', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);
      await ctrl.start();
      now = base.add(focus25);
      await ctrl.onAppResumed();
      now = base.add(focus25 + rest5);
      await ctrl.onAppResumed();
      expect(stateOf(c).status, FocusStatus.done);

      await ctrl.applyDurations(focusMinutes: 15, restMinutes: 5);
      final done = stateOf(c);
      expect(done.status, FocusStatus.done);
      expect(done.focusMinutes, 15);
      expect(done.restMinutes, 5);
      expect(done.remaining, Duration.zero);
      expect(formatFocusClock(done.remaining), '00:00');
      expect(done.canEditDurations, isTrue);
      expect(await repoOf(c).readPrefs(), (focusMinutes: 15, restMinutes: 5));

      // 再开始：按 15 分钟排程与落库。
      final startAt = base.add(const Duration(minutes: 32));
      now = startAt;
      await ctrl.start();
      final s = stateOf(c);
      expect(s.status, FocusStatus.running);
      expect(s.endAt, startAt.add(const Duration(minutes: 15)));
      expect(formatFocusClock(s.remaining), '15:00');
      expect(fake.scheduled.last.at, startAt.add(const Duration(minutes: 20)));
      expect(fake.scheduled.last.body, restEndBody);
      final rows = await repoOf(c).all();
      expect(rows, hasLength(2));
      expect(rows.last.plannedMinutes, 15);

      await ctrl.leave();
    });

    test('时长持久化 + 今日统计重启后仍在：新 controller 同一 DB 读到 45/10 与 1 次 / 45 分钟', () async {
      final c1 = createContainer();
      final ctrl1 = ctrlOf(c1);
      await ctrl1.applyDurations(focusMinutes: 45, restMinutes: 10);
      await ctrl1.start();
      final focusEnd = base.add(const Duration(minutes: 45));
      now = focusEnd;
      await ctrl1.onAppResumed();
      now = base.add(const Duration(minutes: 55));
      await ctrl1.onAppResumed();
      expect(stateOf(c1).status, FocusStatus.done);
      expect(
        await c1.read(focusTodaySummaryProvider.future),
        const FocusTodaySummary(count: 1, minutes: 45),
      );
      await ctrl1.leave();

      // 模拟重启：同一 DB 新建 container / controller。
      final c2 = createContainer();
      await waitFor(
        () => stateOf(c2).focusMinutes == 45,
        reason: '重启后应读到持久化的 45/10',
      );
      final s2 = stateOf(c2);
      expect(s2.restMinutes, 10);
      expect(s2.status, FocusStatus.ready);
      expect(formatFocusClock(s2.remaining), '45:00');
      expect(
        await c2.read(focusTodaySummaryProvider.future),
        const FocusTodaySummary(count: 1, minutes: 45),
        reason: '今日统计来自 DB，重启后仍在',
      );
      expect(await repoOf(c2).all(), hasLength(1));
    });

    test('完成两次：今日统计 1→2 次、25→40 分钟，两条 completed 记录 ended_at 均为实际到点时间', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);
      expect(
        await c.read(focusTodaySummaryProvider.future),
        FocusTodaySummary.empty,
      );

      // 第一轮：25/5。
      await ctrl.start();
      now = base.add(focus25);
      await ctrl.onAppResumed();
      now = base.add(focus25 + rest5);
      await ctrl.onAppResumed();
      expect(stateOf(c).status, FocusStatus.done);
      expect(
        await c.read(focusTodaySummaryProvider.future),
        const FocusTodaySummary(count: 1, minutes: 25),
      );

      // 第二轮：改成 15/5 再完成一次；统计 +1 次、分钟累加。
      final secondStart = base.add(const Duration(minutes: 32));
      now = secondStart;
      await ctrl.applyDurations(focusMinutes: 15, restMinutes: 5);
      await ctrl.start();
      expect(stateOf(c).notice, isNull, reason: '新一轮开始清掉上一轮提示');
      expect(stateOf(c).endAt, secondStart.add(const Duration(minutes: 15)));
      final secondFocusEnd = secondStart.add(const Duration(minutes: 15));
      now = secondFocusEnd;
      await ctrl.onAppResumed();
      now = secondFocusEnd.add(rest5);
      await ctrl.onAppResumed();
      expect(stateOf(c).status, FocusStatus.done);
      expect(stateOf(c).notice, restEndNotice);

      expect(
        await c.read(focusTodaySummaryProvider.future),
        const FocusTodaySummary(count: 2, minutes: 40),
      );
      final rows = await repoOf(c).all();
      expect(rows, hasLength(2));
      expect(rows[0].startedAt, base.millisecondsSinceEpoch);
      expect(rows[0].plannedMinutes, 25);
      expect(rows[0].completed, isTrue);
      expect(rows[0].endedAt, base.add(focus25).millisecondsSinceEpoch);
      expect(rows[1].startedAt, secondStart.millisecondsSinceEpoch);
      expect(rows[1].plannedMinutes, 15);
      expect(rows[1].completed, isTrue);
      expect(rows[1].endedAt, secondFocusEnd.millisecondsSinceEpoch);
      expect(
        await repoOf(c).todaySummary(secondFocusEnd.add(rest5)),
        const FocusTodaySummary(count: 2, minutes: 40),
      );
    });
  });

  group('无操作 / ticker 节流 / dispose', () {
    test('ready 状态 pause / resume / skipRest 无副作用；running 时重复 resume、重复 pause 均无副作用', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);

      await ctrl.pause();
      await ctrl.resume();
      await ctrl.skipRest();
      expect(stateOf(c).status, FocusStatus.ready);
      expect(stateOf(c).at, base);
      expect(fake.scheduled, isEmpty);
      expect(fake.cancelledPending, isEmpty);
      expect(fake.shown, isEmpty);
      expect(await repoOf(c).all(), isEmpty);

      await ctrl.start();
      final running = stateOf(c);
      await ctrl.resume(); // running 时继续：无效
      expect(stateOf(c).status, FocusStatus.running);
      expect(stateOf(c).endAt, running.endAt);
      expect(fake.scheduled, hasLength(2));
      await ctrl.skipRest(); // 专注阶段跳过休息：无效
      expect(stateOf(c).phase, FocusPhase.focus);
      expect(stateOf(c).status, FocusStatus.running);
      expect(stateOf(c).notice, isNull);
      expect(fake.scheduled, hasLength(2));
      expect(fake.pending, {4201, 4202});

      await ctrl.pause();
      final paused = stateOf(c);
      await ctrl.pause(); // 已暂停再暂停：无效，不重复取消
      expect(stateOf(c).status, FocusStatus.paused);
      expect(stateOf(c).pausedRemaining, paused.pausedRemaining);
      expect(stateOf(c).at, paused.at);
      expect(fake.cancelledPending, [4201, 4202]);
      expect(fake.scheduled, hasLength(2));

      await ctrl.leave();
    });

    test('onAppResumed：ready / paused 时只刷新诊断，不改计时状态、不落库、不提示', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);

      now = base.add(const Duration(hours: 1));
      await ctrl.onAppResumed();
      expect(stateOf(c).status, FocusStatus.ready);
      expect(stateOf(c).at, base, reason: '非 running 不重写 state');
      expect(await repoOf(c).all(), isEmpty);
      expect(fake.shown, isEmpty);
      expect(fake.scheduled, isEmpty);
      expect(fake.vibrationCues, 0);

      now = base;
      await ctrl.start();
      now = base.add(const Duration(minutes: 5));
      await ctrl.pause();
      final paused = stateOf(c);
      final sessionId = paused.sessionId!;

      now = base.add(const Duration(hours: 2));
      await ctrl.onAppResumed();
      final still = stateOf(c);
      expect(still.status, FocusStatus.paused);
      expect(still.remaining, paused.remaining);
      expect(still.at, paused.at);
      expect(still.notice, isNull);
      final row = (await repoOf(c).byId(sessionId))!;
      expect(row.completed, isFalse);
      expect(row.endedAt, isNull);
      expect(fake.shown, isEmpty);
      expect(fake.vibrationCues, 0);

      await ctrl.leave();
    });

    test('ticker：仅 running 时运行，且只在显示秒数变化时发新 state（不每 250ms 刷）', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);
      final seen = <FocusTimerState>[];
      final sub = c.listen(focusControllerProvider, (_, next) => seen.add(next));
      addTearDown(sub.close);

      // 默认偏好 25/5 不产生多余 state。
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(seen, isEmpty, reason: '默认偏好与初始值一致时不应多发一次 state');

      await ctrl.start();
      expect(seen, hasLength(1));
      expect(seen.single.status, FocusStatus.running);

      // 同一显示秒内（now 不变）：ticker 跑了 2~3 拍也不发新 state。
      await Future<void>.delayed(const Duration(milliseconds: 650));
      expect(seen, hasLength(1), reason: '显示秒数没变就不发 state');

      // 时钟前进 1 秒：下一拍发一次新 state，显示 24:59。
      now = base.add(const Duration(seconds: 1));
      await waitFor(() => seen.length == 2, reason: '跨秒后应发一次 state');
      expect(seen.last.remaining, const Duration(minutes: 24, seconds: 59));
      expect(formatFocusClock(seen.last.remaining), '24:59');
      expect(seen.last.at, now);
      expect(stateOf(c).at, now);

      // 之后 now 不再变：后续 tick 不再发 state。
      await Future<void>.delayed(const Duration(milliseconds: 650));
      expect(seen, hasLength(2), reason: '同一显示秒内不重复发 state');

      // 暂停：发一次 state 并停 ticker；之后时钟再走也不再发。
      await ctrl.pause();
      expect(seen, hasLength(3));
      expect(seen.last.status, FocusStatus.paused);
      expect(seen.last.remaining, const Duration(minutes: 24, seconds: 59));
      now = base.add(const Duration(minutes: 10));
      await Future<void>.delayed(const Duration(milliseconds: 600));
      expect(seen, hasLength(3), reason: '暂停后 ticker 停止，不再发 state');
      expect(stateOf(c).status, FocusStatus.paused);
      expect(stateOf(c).remaining, const Duration(minutes: 24, seconds: 59));

      await ctrl.leave();
    });

    test('dispose 后 ticker 停止、不再写 state / 落库 / 弹通知（不抛异常）', () async {
      final c = createContainer();
      final ctrl = ctrlOf(c);
      await ctrl.start();
      final sessionId = stateOf(c).sessionId!;

      c.dispose(); // addTearDown 再 dispose 一次是幂等的。
      now = base.add(const Duration(minutes: 35));
      await Future<void>.delayed(const Duration(milliseconds: 600));

      // 到点后没有 ticker 再跑：不补写完成、不弹通知、不震动。
      final row = (await FocusRepository(db).byId(sessionId))!;
      expect(row.completed, isFalse);
      expect(row.endedAt, isNull);
      expect(fake.shown, isEmpty);
      expect(fake.vibrationCues, 0);
    });
  });
}
