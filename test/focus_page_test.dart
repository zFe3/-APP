import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/focus/focus_alert.dart';
import 'package:student_overview/data/focus/focus_channels.dart';
import 'package:student_overview/data/repositories/focus_repository.dart';
import 'package:student_overview/domain/focus_summary.dart';
import 'package:student_overview/features/focus/focus_controller.dart';
import 'package:student_overview/features/focus/focus_page.dart';

import 'support/focus_fakes.dart';

void main() {
  late AppDatabase db;
  late DateTime now;
  late FakeFocusAlertPlatform alert;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    now = DateTime(2026, 12, 20, 10);
    alert = FakeFocusAlertPlatform();
  });

  tearDown(() async {
    await db.close();
  });

  void usePhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(420, 950);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  /// 页面根：固定 DB / 时钟 / 通知 fake；用真实 FocusPage（不直接驱动 controller）。
  Widget buildScope({Key? key}) {
    return ProviderScope(
      key: key,
      overrides: [
        dbProvider.overrideWithValue(db),
        focusClockProvider.overrideWithValue(() => now),
        focusAlertPlatformProvider.overrideWithValue(alert),
      ],
      child: const MaterialApp(home: FocusPage()),
    );
  }

  Future<void> pumpFocusPage(WidgetTester tester, {Key? scopeKey}) async {
    usePhoneSize(tester);
    await tester.pumpWidget(buildScope(key: scopeKey));
    // 初始是 ready，没有 ticker；等 prefs / 今日统计 / 通知诊断的异步加载落定。
    await tester.pumpAndSettle();
  }

  String statusText(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('focus-status'))).data!;

  String timerText(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('focus-timer'))).data!;

  /// 点一个带 Key 的按钮：先滚到可见（420×950 的小屏），点完 pump 几拍让
  /// 落库 / 预约 / 状态切换完成。running 时不要 pumpAndSettle（周期 timer）。
  Future<void> tapKey(WidgetTester tester, String key) async {
    final finder = find.byKey(Key(key));
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
  }

  /// 推进注入时钟，再 pump 让 250ms ticker 触发一次；多 pump 几拍让到点落库、
  /// 今日统计刷新与通知提示的异步收尾。
  Future<void> advanceClock(WidgetTester tester, Duration delta) async {
    now = now.add(delta);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
  }

  /// 刚跨过（<5s）时控制器会取消残留预约并立即弹出通知；这里只检查 fake 记录。
  Iterable<int> shownIds() => alert.shown.map((call) => call.id);

  testWidgets('初始 25:00；开始→走、暂停→停、继续→接着走、重置→回 25:00', (
    tester,
  ) async {
    await pumpFocusPage(tester);

    // 初始：准备专注，25:00；不显示底部导航；只有开始按钮。
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('专注')),
      findsOneWidget,
    );
    expect(find.byType(BottomNavigationBar), findsNothing);
    expect(statusText(tester), '准备专注');
    expect(timerText(tester), '25:00');
    expect(
      tester.widget<Text>(find.byKey(const Key('focus-timer'))).style!.fontSize,
      greaterThanOrEqualTo(64),
    );
    expect(find.text('专注 25 分钟 · 休息 5 分钟'), findsOneWidget);
    expect(find.text('今天：0 次 · 共 0 分钟'), findsOneWidget);
    expect(find.byKey(const Key('focus-start-button')), findsOneWidget);
    expect(find.byKey(const Key('focus-pause-button')), findsNothing);
    expect(find.byKey(const Key('focus-reset-button')), findsNothing);
    expect(find.byKey(const Key('focus-notice')), findsNothing);

    // 开始 → 专注中；只有 ticker 走表（注入时钟未动时仍 25:00）。
    await tapKey(tester, 'focus-start-button');
    expect(statusText(tester), '专注中');
    expect(find.byKey(const Key('focus-pause-button')), findsOneWidget);
    expect(find.byKey(const Key('focus-reset-button')), findsOneWidget);
    expect(find.byKey(const Key('focus-start-button')), findsNothing);
    expect(timerText(tester), '25:00');

    // 走 30 秒 → 24:30（按结束时间戳算剩余，不是每秒累加）。
    await advanceClock(tester, const Duration(seconds: 30));
    expect(timerText(tester), '24:30');
    expect(statusText(tester), '专注中');

    // 暂停 → 停住；再等 60 秒仍是 24:30。
    await tapKey(tester, 'focus-pause-button');
    expect(statusText(tester), '已暂停');
    expect(find.byKey(const Key('focus-resume-button')), findsOneWidget);
    expect(find.byKey(const Key('focus-reset-button')), findsOneWidget);
    expect(find.byKey(const Key('focus-pause-button')), findsNothing);
    await advanceClock(tester, const Duration(seconds: 60));
    expect(timerText(tester), '24:30');
    expect(statusText(tester), '已暂停');

    // 继续 → 接着走；再走 10 秒 → 24:20。
    await tapKey(tester, 'focus-resume-button');
    expect(statusText(tester), '专注中');
    expect(find.byKey(const Key('focus-resume-button')), findsNothing);
    await advanceClock(tester, const Duration(seconds: 10));
    expect(timerText(tester), '24:20');

    // 重置 → 回 25:00（保留时长预设），准备专注；未完成记录记 completed=false。
    await tapKey(tester, 'focus-reset-button');
    expect(statusText(tester), '准备专注');
    expect(timerText(tester), '25:00');
    expect(find.byKey(const Key('focus-start-button')), findsOneWidget);
    expect(find.byKey(const Key('focus-pause-button')), findsNothing);
    expect(find.byKey(const Key('focus-reset-button')), findsNothing);
    expect(find.byKey(const Key('focus-notice')), findsNothing);
    final rows = await db.select(db.focusSessions).get();
    expect(rows, hasLength(1));
    expect(rows.single.completed, isFalse);
    expect(rows.single.endedAt, isNotNull);
  });

  testWidgets('切后台 30 秒回来：剩余准确不丢秒（按结束时间戳重算）', (tester) async {
    await pumpFocusPage(tester);
    await tapKey(tester, 'focus-start-button');
    expect(timerText(tester), '25:00');

    // 先走 5 秒，确认在走。
    await advanceClock(tester, const Duration(seconds: 5));
    expect(timerText(tester), '24:55');

    // 切后台：不调用 tick、不 pump；真实时间直接过去 30 秒后再回前台。
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    now = now.add(const Duration(seconds: 30));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    expect(timerText(tester), '24:25');
    expect(statusText(tester), '专注中');
    expect(find.byKey(const Key('focus-notice')), findsNothing);

    // 回前台后继续走 5 秒也准（24:20）。
    await advanceClock(tester, const Duration(seconds: 5));
    expect(timerText(tester), '24:20');

    // 收尾：重置回 25:00 并停掉 ticker。
    await tapKey(tester, 'focus-reset-button');
    expect(statusText(tester), '准备专注');
    expect(timerText(tester), '25:00');
  });

  testWidgets('专注到点自动进休息（提示 + 05:00 + 今日统计 +1）；休息到点停「完成」不自动开下一轮', (
    tester,
  ) async {
    await pumpFocusPage(tester);
    await tapKey(tester, 'focus-start-button');
    expect(statusText(tester), '专注中');

    // 专注到点：自动进入休息，倒计时 5:00；页内提示 + 立即弹通知 + 震动。
    await advanceClock(tester, const Duration(minutes: 25));
    expect(statusText(tester), '休息中');
    expect(timerText(tester), '05:00');
    expect(find.byKey(const Key('focus-notice')), findsOneWidget);
    expect(find.text('专注完成，休息 5 分钟'), findsOneWidget);
    expect(find.byKey(const Key('focus-pause-button')), findsOneWidget);
    expect(find.byKey(const Key('focus-reset-button')), findsOneWidget);
    expect(find.byKey(const Key('focus-skip-rest-button')), findsOneWidget);
    expect(find.byKey(const Key('focus-start-button')), findsNothing);
    expect(shownIds(), contains(kFocusEndNotificationId));
    expect(alert.vibrationCues, greaterThan(0));

    // 今日统计 +1：页内显示「今天：1 次 · 共 25 分钟」。
    expect(
      tester.widget<Text>(find.byKey(const Key('focus-today-stats'))).data,
      '今天：1 次 · 共 25 分钟',
    );

    // 完成记录：completed=true，ended_at=实际到点时间（10:25），不是写库时间。
    final rows = await db.select(db.focusSessions).get();
    expect(rows, hasLength(1));
    expect(rows.single.completed, isTrue);
    expect(rows.single.plannedMinutes, 25);
    expect(
      rows.single.endedAt,
      DateTime(2026, 12, 20, 10, 25).millisecondsSinceEpoch,
    );

    // 休息到点：停「完成」（00:00），不自动开始下一轮；提示换成休息结束。
    await advanceClock(tester, const Duration(minutes: 5));
    expect(statusText(tester), '完成');
    expect(timerText(tester), '00:00');
    expect(find.byKey(const Key('focus-start-button')), findsOneWidget);
    expect(find.byKey(const Key('focus-pause-button')), findsNothing);
    expect(find.byKey(const Key('focus-reset-button')), findsNothing);
    expect(find.byKey(const Key('focus-skip-rest-button')), findsNothing);
    expect(find.text('休息结束，准备专注'), findsOneWidget);
    expect(shownIds(), contains(kRestEndNotificationId));
    // 完成只记一次：休息段不入表。
    expect(await db.select(db.focusSessions).get(), hasLength(1));

    // 再等 2 分钟仍停在「完成」，没有自动开下一轮、没有新预约。
    final scheduledBefore = alert.scheduled.length;
    await advanceClock(tester, const Duration(minutes: 2));
    expect(statusText(tester), '完成');
    expect(timerText(tester), '00:00');
    expect(find.byKey(const Key('focus-start-button')), findsOneWidget);
    expect(alert.scheduled.length, scheduledBefore);
  });

  testWidgets('跳过休息：休息中点「跳过休息」→ 完成 + 提示，不自动开下一轮', (tester) async {
    await pumpFocusPage(tester);
    await tapKey(tester, 'focus-start-button');
    await advanceClock(tester, const Duration(minutes: 25));
    expect(statusText(tester), '休息中');
    expect(find.byKey(const Key('focus-skip-rest-button')), findsOneWidget);

    await tapKey(tester, 'focus-skip-rest-button');
    expect(statusText(tester), '完成');
    expect(timerText(tester), '00:00');
    expect(find.text('已跳过休息，准备专注'), findsOneWidget);
    expect(find.byKey(const Key('focus-start-button')), findsOneWidget);
    expect(find.byKey(const Key('focus-pause-button')), findsNothing);
    expect(find.byKey(const Key('focus-skip-rest-button')), findsNothing);

    // 4202 预约被取消；完成记录仍是 completed=true（不会当未完成去 abandon）。
    expect(alert.cancelledPending, contains(kRestEndNotificationId));
    expect(alert.pending, isNot(contains(kRestEndNotificationId)));
    final rows = await db.select(db.focusSessions).get();
    expect(rows, hasLength(1));
    expect(rows.single.completed, isTrue);

    // 再等 1 分钟也不自动开下一轮。
    final scheduledBefore = alert.scheduled.length;
    await advanceClock(tester, const Duration(minutes: 1));
    expect(statusText(tester), '完成');
    expect(timerText(tester), '00:00');
    expect(find.byKey(const Key('focus-start-button')), findsOneWidget);
    expect(alert.scheduled.length, scheduledBefore);
  });

  testWidgets('预设 15/25/45：点 15 分钟立即生效；运行中时长设置禁用', (tester) async {
    await pumpFocusPage(tester);
    expect(find.byKey(const Key('focus-preset-15')), findsOneWidget);
    expect(find.byKey(const Key('focus-preset-25')), findsOneWidget);
    expect(find.byKey(const Key('focus-preset-45')), findsOneWidget);
    expect(
      tester.widget<ChoiceChip>(find.byKey(const Key('focus-preset-25'))).selected,
      isTrue,
    );
    expect(
      tester.widget<ChoiceChip>(find.byKey(const Key('focus-preset-15'))).selected,
      isFalse,
    );

    // 点预设 15 → 立即生效并落库。
    await tapKey(tester, 'focus-preset-15');
    expect(timerText(tester), '15:00');
    expect(find.text('专注 15 分钟 · 休息 5 分钟'), findsOneWidget);
    expect(
      tester.widget<ChoiceChip>(find.byKey(const Key('focus-preset-15'))).selected,
      isTrue,
    );
    expect(
      tester.widget<ChoiceChip>(find.byKey(const Key('focus-preset-25'))).selected,
      isFalse,
    );
    expect(
      (await FocusRepository(db, clock: () => now).readPrefs()).focusMinutes,
      15,
    );

    // 开始后：预设与自定义按钮都禁用；点预设不会改时长。
    await tapKey(tester, 'focus-start-button');
    expect(statusText(tester), '专注中');
    for (final preset in const [15, 25, 45]) {
      expect(
        tester
            .widget<ChoiceChip>(find.byKey(Key('focus-preset-$preset')))
            .onSelected,
        isNull,
      );
    }
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const Key('focus-custom-button')))
          .onPressed,
      isNull,
    );
    await tapKey(tester, 'focus-preset-45');
    expect(timerText(tester), '15:00');
    expect(find.text('专注 15 分钟 · 休息 5 分钟'), findsOneWidget);

    // 重置回 15:00（保留用户刚选的专注时长）。
    await tapKey(tester, 'focus-reset-button');
    expect(statusText(tester), '准备专注');
    expect(timerText(tester), '15:00');
  });

  testWidgets('自定义 45/10：校验 1–120 / 1–60，保存后 45:00，重开仍生效', (tester) async {
    await pumpFocusPage(tester);

    await tester.ensureVisible(find.byKey(const Key('focus-custom-button')));
    await tester.tap(find.byKey(const Key('focus-custom-button')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    // 标题与页面上的按钮同名，限定在对话框内找。
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('自定义时长'),
      ),
      findsOneWidget,
    );

    final focusField = find.byKey(const Key('focus-custom-focus-field'));
    final restField = find.byKey(const Key('focus-custom-rest-field'));
    // 预填当前值；数字键盘。
    expect(tester.widget<TextField>(focusField).controller!.text, '25');
    expect(tester.widget<TextField>(restField).controller!.text, '5');
    expect(
      tester.widget<TextField>(focusField).keyboardType,
      TextInputType.number,
    );
    expect(
      tester.widget<TextField>(restField).keyboardType,
      TextInputType.number,
    );
    // 对话框里显示当前「休息 X 分钟」。
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.textContaining('休息 5 分钟'),
      ),
      findsOneWidget,
    );

    // 非法值 0 / 61：错误显示在对话框内，不保存、不关闭、时长不变。
    await tester.enterText(focusField, '0');
    await tester.enterText(restField, '61');
    await tester.tap(find.byKey(const Key('focus-custom-save')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.textContaining('1–120'), findsWidgets);
    expect(find.textContaining('1–60'), findsWidgets);
    expect(timerText(tester), '25:00');
    expect(find.text('专注 25 分钟 · 休息 5 分钟'), findsOneWidget);

    // 合法值 45 / 10：保存并关闭，立即生效（45:00 / 摘要 / 45 预设选中）。
    await tester.enterText(focusField, '45');
    await tester.enterText(restField, '10');
    await tester.tap(find.byKey(const Key('focus-custom-save')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(timerText(tester), '45:00');
    expect(find.text('专注 45 分钟 · 休息 10 分钟'), findsOneWidget);
    expect(
      tester.widget<ChoiceChip>(find.byKey(const Key('focus-preset-45'))).selected,
      isTrue,
    );

    // 偏好已落库（重启后要保留）。
    final prefs = await FocusRepository(db, clock: () => now).readPrefs();
    expect(prefs.focusMinutes, 45);
    expect(prefs.restMinutes, 10);

    // 模拟关掉 App 再重开：卸掉旧 ProviderScope，用全新容器（新 controller）
    // 从 DB 读偏好 —— 仍应是 45:00 / 专注 45 分钟 · 休息 10 分钟。
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpWidget(buildScope(key: UniqueKey()));
    await tester.pumpAndSettle();
    expect(timerText(tester), '45:00');
    expect(find.text('专注 45 分钟 · 休息 10 分钟'), findsOneWidget);
    expect(
      tester.widget<ChoiceChip>(find.byKey(const Key('focus-preset-45'))).selected,
      isTrue,
    );
  });

  testWidgets('通知权限关闭：显示告警；仍能开始、到点进休息并提示，不崩', (tester) async {
    alert = FakeFocusAlertPlatform(
      notificationsEnabled: false,
      requestNotificationsResult: false,
    );
    await pumpFocusPage(tester);

    // 告警：权限未开 + 去开启按钮；渠道正常、精确闹钟正常时不显示其它告警。
    expect(find.byKey(const Key('focus-alert-warning')), findsOneWidget);
    expect(find.text('通知权限未开：到点只有页内提示与震动'), findsOneWidget);
    expect(find.byKey(const Key('focus-enable-notifications')), findsOneWidget);
    expect(find.byKey(const Key('focus-channel-warning')), findsNothing);
    expect(find.byKey(const Key('focus-exact-warning')), findsNothing);

    // 开始：不因权限关闭而失败；自动申请被拒后告警仍在。
    await tapKey(tester, 'focus-start-button');
    expect(statusText(tester), '专注中');
    expect(alert.requestNotificationCalls, 1);
    expect(find.byKey(const Key('focus-alert-warning')), findsOneWidget);

    // 到点：页内提示 + 震动仍生效；记录 +1；页面不崩、告警仍在。
    await advanceClock(tester, const Duration(minutes: 25));
    expect(statusText(tester), '休息中');
    expect(timerText(tester), '05:00');
    expect(find.text('专注完成，休息 5 分钟'), findsOneWidget);
    expect(alert.vibrationCues, greaterThan(0));
    expect(find.text('今天：1 次 · 共 25 分钟'), findsOneWidget);
    expect(find.byKey(const Key('focus-alert-warning')), findsOneWidget);
    expect(find.byKey(const Key('focus-skip-rest-button')), findsOneWidget);

    // 跳过休息收尾：完成，ticker 停止。
    await tapKey(tester, 'focus-skip-rest-button');
    expect(statusText(tester), '完成');
  });

  testWidgets('通知权限未开：点「去开启」申请权限，开启后告警消失；被拒时回退系统设置', (
    tester,
  ) async {
    // 情形 A：申请即授权 → 告警消失。
    alert = FakeFocusAlertPlatform(
      notificationsEnabled: false,
      requestNotificationsResult: true,
    );
    await pumpFocusPage(tester);
    expect(find.byKey(const Key('focus-alert-warning')), findsOneWidget);

    await tapKey(tester, 'focus-enable-notifications');
    await tester.pumpAndSettle();
    expect(alert.requestNotificationCalls, 1);
    expect(alert.notificationsEnabled, isTrue);
    expect(alert.openSettingsCalls, 0);
    expect(find.byKey(const Key('focus-alert-warning')), findsNothing);

    // 情形 B：用户在系统设置里关掉通知并拒绝申请 → 「去开启」回退去系统设置。
    alert.notificationsEnabled = false;
    alert.requestNotificationsResult = false;
    // 模拟从系统设置返回前台：页面 onAppResumed 会刷新通知诊断。
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('focus-alert-warning')), findsOneWidget);

    await tapKey(tester, 'focus-enable-notifications');
    await tester.pumpAndSettle();
    expect(alert.requestNotificationCalls, 2);
    expect(alert.openSettingsCalls, 1);
    expect(find.byKey(const Key('focus-alert-warning')), findsOneWidget);
  });

  testWidgets('渠道被静音 / 精确闹钟未授予：显示对应提示；点「去设置」打开系统设置', (tester) async {
    alert = FakeFocusAlertPlatform(
      channelMuted: true,
      exactAlarmAllowed: false,
    );
    await pumpFocusPage(tester);

    // 通知权限本身是开的：不显示权限告警；显示渠道静音 + 精确闹钟提示。
    expect(find.byKey(const Key('focus-alert-warning')), findsNothing);
    expect(find.byKey(const Key('focus-channel-warning')), findsOneWidget);
    expect(
      find.text('「专注计时」通知渠道被静音/关闭：到点可能没有声音与通知'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('focus-exact-warning')), findsOneWidget);
    expect(find.text('未授予精确闹钟：后台到点可能延迟（前台仍准）'), findsOneWidget);

    await tapKey(tester, 'focus-open-notification-settings');
    await tester.pumpAndSettle();
    expect(alert.openSettingsCalls, 1);
    // 设置里还没恢复静音：告警仍在，页面不崩。
    expect(find.byKey(const Key('focus-channel-warning')), findsOneWidget);
  });

  testWidgets('诊断/今日统计加载失败：不显示告警、统计显示暂不可用，页面照常可用', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dbProvider.overrideWithValue(db),
          focusClockProvider.overrideWithValue(() => now),
          focusAlertPlatformProvider.overrideWithValue(alert),
          focusAlertDiagnosticsProvider.overrideWithValue(
            AsyncValue<FocusAlertDiagnostics>.error(
              StateError('诊断读取失败'),
              StackTrace.empty,
            ),
          ),
          focusTodaySummaryProvider.overrideWithValue(
            AsyncValue<FocusTodaySummary>.error(
              StateError('今日统计读取失败'),
              StackTrace.empty,
            ),
          ),
        ],
        child: const MaterialApp(home: FocusPage()),
      ),
    );
    await tester.pumpAndSettle();

    // 诊断异常：三条告警都不显示，不崩。
    expect(find.byKey(const Key('focus-alert-warning')), findsNothing);
    expect(find.byKey(const Key('focus-channel-warning')), findsNothing);
    expect(find.byKey(const Key('focus-exact-warning')), findsNothing);
    // 今日统计异常：显示兜底文案，仍带 key。
    expect(find.byKey(const Key('focus-today-stats')), findsOneWidget);
    expect(find.text('今日统计暂不可用'), findsOneWidget);
    // 页面照常可用：开始、重置都不因诊断/统计失败而卡住。
    await tapKey(tester, 'focus-start-button');
    expect(statusText(tester), '专注中');
    await tapKey(tester, 'focus-reset-button');
    expect(statusText(tester), '准备专注');
  });

  testWidgets('专注中退出页面：dispose 调 leave()，未完成记 completed=false，预约取消', (tester) async {
    await pumpFocusPage(tester);
    await tapKey(tester, 'focus-start-button');
    await advanceClock(tester, const Duration(seconds: 10));
    expect(timerText(tester), '24:50');
    expect(alert.pending, isNotEmpty);

    // 直接卸载页面（等价于返回首页）：触发 dispose → leave()。
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));

    // 未完成专注记为 completed=false + ended_at（退出时间）。
    final rows = await db.select(db.focusSessions).get();
    expect(rows, hasLength(1));
    expect(rows.single.completed, isFalse);
    expect(rows.single.endedAt, isNotNull);
    // 离开即取消 4201/4202 预约，未完成不计入今日统计。
    expect(alert.pending, isEmpty);
    expect(
      alert.cancelledPending,
      containsAll([kFocusEndNotificationId, kRestEndNotificationId]),
    );
  });
}
