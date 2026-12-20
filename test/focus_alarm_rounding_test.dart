import 'package:drift/native.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/focus/focus_alert.dart';
import 'package:student_overview/data/focus/focus_channels.dart';
import 'package:student_overview/domain/focus_timer.dart';
import 'package:student_overview/features/focus/focus_controller.dart';
import 'package:timezone/timezone.dart' as tz;

/// 只记录 `zonedSchedule` 的假 Android 实现，用来观察控制器真实传给插件的
/// 预约时刻（区别于 `FakeFocusAlertPlatform` 只记录控制器传入的原始 `at`）。
class _RecordingAndroidNotifications
    extends AndroidFlutterLocalNotificationsPlugin {
  final List<({int id, tz.TZDateTime scheduledDate, AndroidScheduleMode mode})>
      scheduled = [];

  @override
  Future<bool?> areNotificationsEnabled() async => true;

  @override
  Future<bool?> canScheduleExactNotifications() async => true;

  @override
  Future<List<AndroidNotificationChannel>?> getNotificationChannels() async =>
      <AndroidNotificationChannel>[kFocusNotificationChannel];

  @override
  Future<List<PendingNotificationRequest>> pendingNotificationRequests() async =>
      const <PendingNotificationRequest>[];

  @override
  Future<void> cancel({required int id, String? tag}) async {}

  @override
  Future<void> zonedSchedule({
    required int id,
    String? title,
    String? body,
    required tz.TZDateTime scheduledDate,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
    AndroidNotificationDetails? notificationDetails,
    AndroidScheduleMode scheduleMode = AndroidScheduleMode.exact,
  }) async {
    scheduled.add((id: id, scheduledDate: scheduledDate, mode: scheduleMode));
  }
}

void main() {
  const focus25 = Duration(minutes: 25);
  const rest5 = Duration(minutes: 5);

  late AppDatabase db;
  late _RecordingAndroidNotifications android;
  late PluginFocusAlertPlatform alert;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    android = _RecordingAndroidNotifications();
    alert = PluginFocusAlertPlatform(android: android);
  });

  tearDown(() async {
    await db.close();
  });

  ProviderContainer createContainer(DateTime clockValue) {
    final container = ProviderContainer(
      overrides: [
        dbProvider.overrideWithValue(db),
        focusClockProvider.overrideWithValue(() => clockValue),
        // 用真实平台实现 + 记录型假 Android：断言的是最终交给插件的预约时刻，
        // 而不是控制器传给 alert 的原始 endAt（取整发生在 alert 层）。
        focusAlertPlatformProvider.overrideWithValue(alert),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('开始专注（带毫秒时钟）：4201/4202 实际预约到 ceil(endAt)，不早于 endAt 且偏差 <1s', () async {
    final base = DateTime(2026, 12, 21, 10, 37, 12, 345);
    final c = createContainer(base);
    final ctrl = c.read(focusControllerProvider.notifier);

    await ctrl.start();

    final s = c.read(focusControllerProvider);
    expect(s.status, FocusStatus.running);
    final focusEnd = base.add(focus25);
    final restEnd = focusEnd.add(rest5);
    expect(s.endAt, focusEnd);
    expect(focusEnd.millisecond, 345);

    expect(android.scheduled, hasLength(2));
    final focusAlarm = android.scheduled[0];
    final restAlarm = android.scheduled[1];
    expect(focusAlarm.id, kFocusEndNotificationId);
    expect(restAlarm.id, kRestEndNotificationId);
    expect(focusAlarm.mode, AndroidScheduleMode.exactAllowWhileIdle);
    expect(restAlarm.mode, AndroidScheduleMode.exactAllowWhileIdle);

    // 带毫秒的 endAt 向上取整到下一秒整点：11:02:12.345 → 11:02:13.000；
    // 休息结束同理：11:07:12.345 → 11:07:13.000。
    final expectedFocus = DateTime(2026, 12, 21, 11, 2, 13);
    final expectedRest = DateTime(2026, 12, 21, 11, 7, 13);
    expect(
      focusAlarm.scheduledDate.millisecondsSinceEpoch,
      expectedFocus.millisecondsSinceEpoch,
    );
    expect(
      restAlarm.scheduledDate.millisecondsSinceEpoch,
      expectedRest.millisecondsSinceEpoch,
    );

    // 两条预约都落在各自 endAt 之后 0～999ms：不早于 endAt，也不晚于 1 秒。
    final pairs = <(int, DateTime)>[
      (focusAlarm.scheduledDate.millisecondsSinceEpoch, focusEnd),
      (restAlarm.scheduledDate.millisecondsSinceEpoch, restEnd),
    ];
    for (final (scheduledMs, endAt) in pairs) {
      expect(scheduledMs, greaterThanOrEqualTo(endAt.millisecondsSinceEpoch));
      expect(
        scheduledMs - endAt.millisecondsSinceEpoch,
        inInclusiveRange(0, 999),
      );
    }
    expect(focusAlarm.scheduledDate.second, 13);
    expect(restAlarm.scheduledDate.second, 13);
    expect(focusAlarm.scheduledDate.millisecond, 0);
    expect(restAlarm.scheduledDate.millisecond, 0);

    // 收尾：停止 ticker，避免测试挂起。
    await ctrl.leave();
  });

  test('开始专注（整秒时钟）：预约时刻保持 endAt，不额外推迟', () async {
    final base = DateTime(2026, 12, 21, 9);
    final c = createContainer(base);
    final ctrl = c.read(focusControllerProvider.notifier);

    await ctrl.start();

    final s = c.read(focusControllerProvider);
    expect(s.endAt, base.add(focus25));
    expect(android.scheduled, hasLength(2));

    final focusAlarm = android.scheduled[0];
    final restAlarm = android.scheduled[1];
    expect(focusAlarm.id, kFocusEndNotificationId);
    expect(restAlarm.id, kRestEndNotificationId);
    expect(
      focusAlarm.scheduledDate.millisecondsSinceEpoch,
      base.add(focus25).millisecondsSinceEpoch,
    );
    expect(
      restAlarm.scheduledDate.millisecondsSinceEpoch,
      base.add(focus25 + rest5).millisecondsSinceEpoch,
    );
    expect(focusAlarm.scheduledDate.second, 0);
    expect(restAlarm.scheduledDate.second, 0);

    await ctrl.leave();
  });
}
