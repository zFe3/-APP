import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/data/focus/focus_alert.dart';
import 'package:student_overview/data/focus/focus_channels.dart';
import 'package:student_overview/data/reminders/reminder_platform.dart';
import 'package:timezone/timezone.dart' as tz;

import 'support/focus_fakes.dart';

/// 测试用假的 Android 通知实现：不碰 MethodChannel，记录所有副作用，可按需抛异常。
///
/// 真实插件里精确闹钟被拒会抛 `PlatformException(exact_alarms_not_permitted)`，
/// 这里用 [rejectExact] 复现同样的失败路径。
class _FakeAndroidNotifications extends AndroidFlutterLocalNotificationsPlugin {
  bool notificationsEnabled = true;
  bool exactAllowed = true;
  List<AndroidNotificationChannel> channels = const <AndroidNotificationChannel>[];
  bool? requestResult = true;
  bool? openSettingsResult = true;

  Object? areNotificationsError;
  Object? channelsError;
  Object? exactError;
  Object? requestError;
  Object? openSettingsError;
  Object? pendingError;
  Object? cancelError;
  Object? showError;
  Object? createChannelError;

  /// 精确闹钟模式抛 `exact_alarms_not_permitted`（未授权精确闹钟）。
  bool rejectExact = false;

  /// 任意模式都排程失败。
  bool failSchedule = false;

  final List<AndroidNotificationChannel> createdChannels = [];
  final List<AndroidScheduleMode> scheduleAttempts = [];
  final List<
      ({
        int id,
        String? title,
        String? body,
        tz.TZDateTime scheduledDate,
        AndroidNotificationDetails? details,
        AndroidScheduleMode mode,
      })> scheduled = [];
  final List<
      ({
        int id,
        String? title,
        String? body,
        AndroidNotificationDetails? details,
        String? payload,
      })> shown = [];
  final List<int> cancelledIds = [];
  final Map<int, ({String? title, String? body, String? payload})>
      pendingById = {};

  @override
  Future<void> createNotificationChannel(
    AndroidNotificationChannel notificationChannel,
  ) async {
    if (createChannelError != null) throw createChannelError!;
    createdChannels.add(notificationChannel);
  }

  @override
  Future<bool?> areNotificationsEnabled() async {
    if (areNotificationsError != null) throw areNotificationsError!;
    return notificationsEnabled;
  }

  @override
  Future<List<AndroidNotificationChannel>?> getNotificationChannels() async {
    if (channelsError != null) throw channelsError!;
    return channels;
  }

  @override
  Future<bool?> canScheduleExactNotifications() async {
    if (exactError != null) throw exactError!;
    return exactAllowed;
  }

  @override
  Future<bool?> requestNotificationsPermission() async {
    if (requestError != null) throw requestError!;
    return requestResult;
  }

  @override
  Future<bool?> openAppNotificationSettings() async {
    if (openSettingsError != null) throw openSettingsError!;
    return openSettingsResult;
  }

  @override
  Future<List<PendingNotificationRequest>> pendingNotificationRequests() async {
    if (pendingError != null) throw pendingError!;
    return <PendingNotificationRequest>[
      for (final entry in pendingById.entries)
        PendingNotificationRequest(
          entry.key,
          entry.value.title,
          entry.value.body,
          entry.value.payload,
        ),
    ];
  }

  @override
  Future<void> cancel({required int id, String? tag}) async {
    if (cancelError != null) throw cancelError!;
    cancelledIds.add(id);
    pendingById.remove(id);
  }

  @override
  Future<void> show({
    required int id,
    String? title,
    String? body,
    AndroidNotificationDetails? notificationDetails,
    String? payload,
  }) async {
    if (showError != null) throw showError!;
    shown.add(
      (
        id: id,
        title: title,
        body: body,
        details: notificationDetails,
        payload: payload,
      ),
    );
  }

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
    scheduleAttempts.add(scheduleMode);
    if (rejectExact &&
        scheduleMode == AndroidScheduleMode.exactAllowWhileIdle) {
      throw PlatformException(
        code: 'exact_alarms_not_permitted',
        message: 'Exact alarms are not permitted',
      );
    }
    if (failSchedule) {
      throw PlatformException(
        code: 'schedule_failed',
        message: 'schedule failed',
      );
    }
    scheduled.add(
      (
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        details: notificationDetails,
        mode: scheduleMode,
      ),
    );
    pendingById[id] = (title: title, body: body, payload: payload);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('专注通知渠道定义', () {
    test('渠道 id/名称与通知 id 按契约定义，且不与每日总览渠道冲突', () {
      expect(kFocusChannelId, 'focus_timer');
      expect(kFocusChannelName, '专注计时');
      expect(kFocusChannelDescription, contains('提示音'));
      expect(kFocusChannelDescription, contains('震动'));

      expect(kFocusEndNotificationId, 4201);
      expect(kRestEndNotificationId, 4202);
      expect(kFocusEndNotificationId, isNot(kRestEndNotificationId));

      // 与 R11 每日总览（daily_overview / 4101）完全分开，避免 low/静音配置串到专注提醒。
      expect(kFocusChannelId, isNot(kDailyReminderChannelId));
      expect(kFocusEndNotificationId, isNot(kDailyReminderNotificationId));
      expect(kRestEndNotificationId, isNot(kDailyReminderNotificationId));
    });

    test('专注渠道为高优先级 + 提示音 + 震动，声音留空走系统默认通知音', () {
      const channel = kFocusNotificationChannel;
      expect(channel.id, kFocusChannelId);
      expect(channel.name, kFocusChannelName);
      expect(channel.description, kFocusChannelDescription);
      expect(channel.importance, Importance.high);
      expect(channel.playSound, isTrue);
      expect(channel.enableVibration, isTrue);
      expect(channel.showBadge, isTrue);
      expect(channel.sound, isNull);
    });

    test('到点文案按契约输出', () {
      expect(focusEndTitle(), '专注完成');
      expect(focusEndBody(5), '休息 5 分钟，起来活动一下。');
      expect(focusEndBody(10), '休息 10 分钟，起来活动一下。');
      expect(kRestEndTitle, '休息结束');
      expect(kRestEndBody, '准备好了就开始下一轮专注。');
    });

    test('createFocusNotificationChannel 转发专注渠道定义；创建失败不抛', () async {
      final android = _FakeAndroidNotifications();
      await createFocusNotificationChannel(android);
      expect(android.createdChannels, hasLength(1));
      final channel = android.createdChannels.single;
      expect(channel.id, kFocusChannelId);
      expect(channel.importance, Importance.high);
      expect(channel.playSound, isTrue);
      expect(channel.enableVibration, isTrue);

      // 渠道创建失败只记日志：不能拖垮启动 / R11 每日总览初始化。
      android.createChannelError = PlatformException(code: 'channel_failed');
      await expectLater(createFocusNotificationChannel(android), completes);
      expect(android.createdChannels, hasLength(1));
    });
  });

  group('FocusAlertDiagnostics.notificationsReady', () {
    FocusAlertDiagnostics build({
      bool notificationsEnabled = true,
      bool channelAvailable = true,
      bool channelMuted = false,
      bool exactAlarmAllowed = true,
    }) =>
        FocusAlertDiagnostics(
          notificationsEnabled: notificationsEnabled,
          channelAvailable: channelAvailable,
          channelMuted: channelMuted,
          exactAlarmAllowed: exactAlarmAllowed,
        );

    test('权限、渠道存在、未静音三者同时满足才就绪', () {
      expect(build().notificationsReady, isTrue);
      expect(build(notificationsEnabled: false).notificationsReady, isFalse);
      expect(build(channelAvailable: false).notificationsReady, isFalse);
      expect(build(channelMuted: true).notificationsReady, isFalse);
    });

    test('exactAlarmAllowed 只影响精确闹钟提示，不影响 notificationsReady', () {
      expect(build(exactAlarmAllowed: false).notificationsReady, isTrue);
      expect(
        build(notificationsEnabled: false, exactAlarmAllowed: false)
            .notificationsReady,
        isFalse,
      );
    });
  });

  group('FakeFocusAlertPlatform', () {
    test('初始 flags 与 diagnostics 一致，字段变更实时反映', () async {
      final fake = FakeFocusAlertPlatform();
      final ready = await fake.diagnostics();
      expect(ready.notificationsEnabled, isTrue);
      expect(ready.channelAvailable, isTrue);
      expect(ready.channelMuted, isFalse);
      expect(ready.exactAlarmAllowed, isTrue);
      expect(ready.notificationsReady, isTrue);

      fake.notificationsEnabled = false;
      fake.channelMuted = true;
      final notReady = await fake.diagnostics();
      expect(notReady.notificationsEnabled, isFalse);
      expect(notReady.channelAvailable, isTrue);
      expect(notReady.channelMuted, isTrue);
      expect(notReady.notificationsReady, isFalse);
    });

    test('scheduleAlarm 记录预约并入 pending，返回是否用上精确闹钟', () async {
      final fake = FakeFocusAlertPlatform();
      final at = DateTime(2026, 12, 21, 10, 48, 37);
      final exact = await fake.scheduleAlarm(
        id: kFocusEndNotificationId,
        at: at,
        title: focusEndTitle(),
        body: focusEndBody(5),
      );

      expect(exact, isTrue);
      expect(fake.scheduled, hasLength(1));
      final call = fake.scheduled.single;
      expect(call.id, kFocusEndNotificationId);
      expect(call.at, at);
      expect(call.title, '专注完成');
      expect(call.body, '休息 5 分钟，起来活动一下。');
      expect(call.exact, isTrue);
      expect(fake.pending, <int>{kFocusEndNotificationId});
      expect(await fake.isPending(id: kFocusEndNotificationId), isTrue);
      expect(await fake.isPending(id: kRestEndNotificationId), isFalse);
    });

    test('scheduleExact=false 时返回 false 且记录 exact=false', () async {
      final fake = FakeFocusAlertPlatform(scheduleExact: false);
      final at = DateTime(2026, 12, 21, 11, 0);
      final exact = await fake.scheduleAlarm(
        id: kRestEndNotificationId,
        at: at,
        title: kRestEndTitle,
        body: kRestEndBody,
      );
      expect(exact, isFalse);
      expect(fake.scheduled.single.exact, isFalse);
      expect(await fake.isPending(id: kRestEndNotificationId), isTrue);
    });

    test('cancelPending 只取消仍在 pending 的预约；已触发的不记录', () async {
      final fake = FakeFocusAlertPlatform();
      await fake.scheduleAlarm(
        id: kFocusEndNotificationId,
        at: DateTime(2026, 12, 21, 11, 0),
        title: focusEndTitle(),
        body: focusEndBody(5),
      );
      await fake.cancelPending(id: kFocusEndNotificationId);
      expect(fake.pending, isEmpty);
      expect(fake.cancelledPending, <int>[kFocusEndNotificationId]);
      expect(await fake.isPending(id: kFocusEndNotificationId), isFalse);

      // 已触发/已取消（不在 pending）再取消：不记录、不产生副作用。
      await fake.cancelPending(id: kFocusEndNotificationId);
      expect(fake.cancelledPending, <int>[kFocusEndNotificationId]);
    });

    test('fireDue 把 at <= now 的 pending 移出，at > now 的保留，不写 shown', () async {
      final fake = FakeFocusAlertPlatform();
      final now = DateTime(2026, 12, 21, 10, 30);
      await fake.scheduleAlarm(
        id: kFocusEndNotificationId,
        at: now, // 恰好到点：at <= now，应移出
        title: focusEndTitle(),
        body: focusEndBody(5),
      );
      await fake.scheduleAlarm(
        id: kRestEndNotificationId,
        at: now.add(const Duration(seconds: 1)),
        title: kRestEndTitle,
        body: kRestEndBody,
      );

      await fake.fireDue(now);
      expect(fake.pending, <int>{kRestEndNotificationId});
      expect(await fake.isPending(id: kFocusEndNotificationId), isFalse);
      expect(await fake.isPending(id: kRestEndNotificationId), isTrue);
      expect(fake.shown, isEmpty);

      await fake.fireDue(now.add(const Duration(seconds: 1)));
      expect(fake.pending, isEmpty);
    });

    test('fireDue 以同一 id 最后一次预约时间为准；已取消的不受影响', () async {
      final fake = FakeFocusAlertPlatform();
      final t0 = DateTime(2026, 12, 21, 10, 0);
      // 暂停后继续：4202 被重排到更晚，旧的 at 不应触发。
      await fake.scheduleAlarm(
        id: kRestEndNotificationId,
        at: t0.add(const Duration(minutes: 30)),
        title: kRestEndTitle,
        body: kRestEndBody,
      );
      await fake.scheduleAlarm(
        id: kRestEndNotificationId,
        at: t0.add(const Duration(minutes: 35)),
        title: kRestEndTitle,
        body: kRestEndBody,
      );

      await fake.fireDue(t0.add(const Duration(minutes: 32)));
      expect(await fake.isPending(id: kRestEndNotificationId), isTrue);

      await fake.fireDue(t0.add(const Duration(minutes: 35)));
      expect(await fake.isPending(id: kRestEndNotificationId), isFalse);

      // 已取消的预约不会被 fireDue 影响。
      await fake.scheduleAlarm(
        id: kFocusEndNotificationId,
        at: t0.add(const Duration(minutes: 10)),
        title: focusEndTitle(),
        body: focusEndBody(5),
      );
      await fake.cancelPending(id: kFocusEndNotificationId);
      await fake.fireDue(t0.add(const Duration(minutes: 20)));
      expect(fake.pending, isEmpty);
      expect(fake.cancelledPending, <int>[kFocusEndNotificationId]);
    });

    test('showNow 只记录弹出，不改动 pending / cancelledPending', () async {
      final fake = FakeFocusAlertPlatform();
      await fake.scheduleAlarm(
        id: kFocusEndNotificationId,
        at: DateTime(2026, 12, 21, 11, 0),
        title: focusEndTitle(),
        body: focusEndBody(5),
      );
      await fake.showNow(
        id: kFocusEndNotificationId,
        title: focusEndTitle(),
        body: focusEndBody(5),
      );
      expect(fake.shown, hasLength(1));
      final call = fake.shown.single;
      expect(call.id, kFocusEndNotificationId);
      expect(call.title, '专注完成');
      expect(call.body, '休息 5 分钟，起来活动一下。');
      expect(fake.pending, <int>{kFocusEndNotificationId});
      expect(fake.cancelledPending, isEmpty);
    });

    test('requestNotificationsPermission 成功才开启权限；被拒保持原状态', () async {
      final fake = FakeFocusAlertPlatform(notificationsEnabled: false);
      expect(await fake.requestNotificationsPermission(), isTrue);
      expect(fake.requestNotificationCalls, 1);
      expect(fake.notificationsEnabled, isTrue);
      expect((await fake.diagnostics()).notificationsReady, isTrue);

      final denied = FakeFocusAlertPlatform(
        notificationsEnabled: false,
        requestNotificationsResult: false,
      );
      expect(await denied.requestNotificationsPermission(), isFalse);
      expect(denied.requestNotificationCalls, 1);
      expect(denied.notificationsEnabled, isFalse);
      expect((await denied.diagnostics()).notificationsReady, isFalse);
    });

    test('openNotificationSettings 记录调用并返回结果，不改权限状态', () async {
      final fake = FakeFocusAlertPlatform(
        notificationsEnabled: false,
        openSettingsResult: false,
      );
      expect(await fake.openNotificationSettings(), isFalse);
      expect(fake.openSettingsCalls, 1);
      expect(fake.notificationsEnabled, isFalse);

      fake.openSettingsResult = true;
      expect(await fake.openNotificationSettings(), isTrue);
      expect(fake.openSettingsCalls, 2);
    });

    test('ensureReady / cueVibration 累加计数', () async {
      final fake = FakeFocusAlertPlatform();
      await fake.ensureReady();
      await fake.ensureReady();
      await fake.cueVibration();
      await fake.cueVibration();
      await fake.cueVibration();
      expect(fake.ensureReadyCalls, 2);
      expect(fake.vibrationCues, 3);
    });

    test('fireDue 不触发也不移除未到点的 pending', () async {
      final fake = FakeFocusAlertPlatform();
      await fake.scheduleAlarm(
        id: kFocusEndNotificationId,
        at: DateTime(2026, 12, 21, 11, 0),
        title: focusEndTitle(),
        body: focusEndBody(5),
      );
      await fake.fireDue(DateTime(2026, 12, 21, 10, 59, 59));
      expect(await fake.isPending(id: kFocusEndNotificationId), isTrue);
    });
  });

  group('PluginFocusAlertPlatform（注入假 Android 实现）', () {
    late _FakeAndroidNotifications android;
    late PluginFocusAlertPlatform platform;

    setUp(() {
      android = _FakeAndroidNotifications();
      platform = PluginFocusAlertPlatform(android: android);
    });

    test('ensureReady 复用 R11 初始化（时区 Asia/Shanghai）且可重复调用', () async {
      await platform.ensureReady();
      await platform.ensureReady();
      expect(tz.local.name, 'Asia/Shanghai');
    });

    test('diagnostics 同时读取通知权限、渠道存在/静音、精确闹钟', () async {
      android.notificationsEnabled = true;
      android.exactAllowed = false;
      android.channels = <AndroidNotificationChannel>[
        const AndroidNotificationChannel(
          kDailyReminderChannelId,
          kDailyReminderChannelName,
          importance: Importance.low,
        ),
        kFocusNotificationChannel,
      ];

      final d = await platform.diagnostics();
      expect(d.notificationsEnabled, isTrue);
      expect(d.channelAvailable, isTrue);
      expect(d.channelMuted, isFalse);
      expect(d.exactAlarmAllowed, isFalse);
      // 精确闹钟不可用不影响「通知本身是否就绪」。
      expect(d.notificationsReady, isTrue);
    });

    test('diagnostics 识别专注渠道缺失与 importance==none（被静音）', () async {
      android.channels = <AndroidNotificationChannel>[
        const AndroidNotificationChannel(
          kDailyReminderChannelId,
          kDailyReminderChannelName,
          importance: Importance.low,
        ),
      ];
      var d = await platform.diagnostics();
      expect(d.channelAvailable, isFalse);
      expect(d.channelMuted, isFalse);
      expect(d.notificationsReady, isFalse);

      android.channels = <AndroidNotificationChannel>[
        const AndroidNotificationChannel(
          kFocusChannelId,
          kFocusChannelName,
          importance: Importance.none,
        ),
      ];
      d = await platform.diagnostics();
      expect(d.channelAvailable, isTrue);
      expect(d.channelMuted, isTrue);
      expect(d.notificationsReady, isFalse);
    });

    test('diagnostics 通知权限关闭时 notificationsReady=false', () async {
      android.notificationsEnabled = false;
      android.channels = <AndroidNotificationChannel>[kFocusNotificationChannel];
      final d = await platform.diagnostics();
      expect(d.notificationsEnabled, isFalse);
      expect(d.notificationsReady, isFalse);
    });

    test('diagnostics 任一平台调用抛异常都不崩，走保守默认值', () async {
      android.areNotificationsError = PlatformException(code: 'enabled_failed');
      android.channelsError = PlatformException(code: 'channels_failed');
      android.exactError = PlatformException(code: 'exact_failed');

      final d = await platform.diagnostics();
      expect(d.notificationsEnabled, isFalse);
      expect(d.channelAvailable, isFalse);
      expect(d.channelMuted, isFalse);
      expect(d.exactAlarmAllowed, isTrue);
      expect(d.notificationsReady, isFalse);
    });

    test('scheduleAlarm 优先精确闹钟：保留秒级时间、文案与通知细节，返回 true', () async {
      final at = DateTime(2026, 12, 21, 10, 48, 37);
      final exact = await platform.scheduleAlarm(
        id: kFocusEndNotificationId,
        at: at,
        title: focusEndTitle(),
        body: focusEndBody(5),
      );

      expect(exact, isTrue);
      expect(android.scheduleAttempts, <AndroidScheduleMode>[
        AndroidScheduleMode.exactAllowWhileIdle,
      ]);
      final call = android.scheduled.single;
      expect(call.id, kFocusEndNotificationId);
      // 专注结束时间带秒：发给插件的时刻必须与 endAt 是同一瞬间，不能截断到分钟。
      expect(call.scheduledDate.millisecondsSinceEpoch, at.millisecondsSinceEpoch);
      expect(call.scheduledDate.second, 37);
      expect(call.title, '专注完成');
      expect(call.body, '休息 5 分钟，起来活动一下。');
      expect(call.mode, AndroidScheduleMode.exactAllowWhileIdle);
      expect(await platform.isPending(id: kFocusEndNotificationId), isTrue);
      expect(await platform.isPending(id: kRestEndNotificationId), isFalse);

      final details = call.details!;
      expect(details.channelId, kFocusChannelId);
      expect(details.channelName, kFocusChannelName);
      expect(details.channelDescription, kFocusChannelDescription);
      expect(details.icon, 'ic_stat_overview');
      expect(details.importance, Importance.high);
      expect(details.priority, Priority.high);
      expect(details.category, AndroidNotificationCategory.reminder);
      expect(details.visibility, NotificationVisibility.public);
      expect(details.playSound, isTrue);
      expect(details.enableVibration, isTrue);
      expect(details.autoCancel, isTrue);
      final style = details.styleInformation;
      expect(style, isA<BigTextStyleInformation>());
      expect(
        (style as BigTextStyleInformation).bigText,
        '休息 5 分钟，起来活动一下。',
      );
    });

    test('精确闹钟被拒时降级 inexactAllowWhileIdle，返回 false 且预约成功', () async {
      android.rejectExact = true;
      final at = DateTime(2026, 12, 21, 11, 0);
      final exact = await platform.scheduleAlarm(
        id: kRestEndNotificationId,
        at: at,
        title: kRestEndTitle,
        body: kRestEndBody,
      );

      expect(exact, isFalse);
      expect(android.scheduleAttempts, <AndroidScheduleMode>[
        AndroidScheduleMode.exactAllowWhileIdle,
        AndroidScheduleMode.inexactAllowWhileIdle,
      ]);
      final call = android.scheduled.single;
      expect(call.id, kRestEndNotificationId);
      expect(call.mode, AndroidScheduleMode.inexactAllowWhileIdle);
      expect(call.title, kRestEndTitle);
      expect(call.body, kRestEndBody);
      expect(await platform.isPending(id: kRestEndNotificationId), isTrue);
    });

    test('两次排程都失败时只返回 false，不抛异常、不残留 pending', () async {
      android.rejectExact = true;
      android.failSchedule = true;
      final exact = await platform.scheduleAlarm(
        id: kFocusEndNotificationId,
        at: DateTime(2026, 12, 21, 11, 0),
        title: focusEndTitle(),
        body: focusEndBody(5),
      );

      expect(exact, isFalse);
      expect(android.scheduleAttempts, <AndroidScheduleMode>[
        AndroidScheduleMode.exactAllowWhileIdle,
        AndroidScheduleMode.inexactAllowWhileIdle,
      ]);
      expect(android.scheduled, isEmpty);
      expect(await platform.isPending(id: kFocusEndNotificationId), isFalse);
    });

    test('cancelPending 只取消仍 pending 的 id；已弹出的通知保留', () async {
      await platform.scheduleAlarm(
        id: kFocusEndNotificationId,
        at: DateTime(2026, 12, 21, 11, 0),
        title: focusEndTitle(),
        body: focusEndBody(5),
      );
      await platform.scheduleAlarm(
        id: kRestEndNotificationId,
        at: DateTime(2026, 12, 21, 11, 5),
        title: kRestEndTitle,
        body: kRestEndBody,
      );

      // 模拟 4201 已到点弹出：原生已把它移出 pending 列表。
      android.pendingById.remove(kFocusEndNotificationId);

      await platform.cancelPending(id: kFocusEndNotificationId);
      expect(
        android.cancelledIds,
        isEmpty,
        reason: '已弹出的通知不能因为取消预约被 cancel 删掉',
      );
      expect(await platform.isPending(id: kFocusEndNotificationId), isFalse);

      await platform.cancelPending(id: kRestEndNotificationId);
      expect(android.cancelledIds, <int>[kRestEndNotificationId]);
      expect(await platform.isPending(id: kRestEndNotificationId), isFalse);
    });

    test('cancelPending / isPending 在平台异常时安全降级', () async {
      android.pendingError = PlatformException(code: 'pending_failed');
      expect(await platform.isPending(id: kFocusEndNotificationId), isFalse);
      await expectLater(
        platform.cancelPending(id: kFocusEndNotificationId),
        completes,
      );
      expect(android.cancelledIds, isEmpty);

      // pending 查询正常但 cancel 自身失败：也不抛。
      android.pendingError = null;
      android.pendingById[kFocusEndNotificationId] =
          (title: focusEndTitle(), body: focusEndBody(5), payload: null);
      android.cancelError = PlatformException(code: 'cancel_failed');
      await expectLater(
        platform.cancelPending(id: kFocusEndNotificationId),
        completes,
      );
      expect(android.cancelledIds, isEmpty);
    });

    test('showNow 立即弹高优先级通知，细节与预约一致', () async {
      await platform.showNow(
        id: kFocusEndNotificationId,
        title: focusEndTitle(),
        body: focusEndBody(10),
      );

      final call = android.shown.single;
      expect(call.id, kFocusEndNotificationId);
      expect(call.title, '专注完成');
      expect(call.body, '休息 10 分钟，起来活动一下。');
      expect(call.payload, 'focus_4201');
      final details = call.details!;
      expect(details.channelId, kFocusChannelId);
      expect(details.channelName, kFocusChannelName);
      expect(details.channelDescription, kFocusChannelDescription);
      expect(details.icon, 'ic_stat_overview');
      expect(details.importance, Importance.high);
      expect(details.priority, Priority.high);
      expect(details.category, AndroidNotificationCategory.reminder);
      expect(details.visibility, NotificationVisibility.public);
      expect(details.playSound, isTrue);
      expect(details.enableVibration, isTrue);
      expect(details.autoCancel, isTrue);
      expect(
        (details.styleInformation! as BigTextStyleInformation).bigText,
        '休息 10 分钟，起来活动一下。',
      );
    });

    test('showNow 失败不抛，也不改动 pending', () async {
      await platform.scheduleAlarm(
        id: kFocusEndNotificationId,
        at: DateTime(2026, 12, 21, 11, 0),
        title: focusEndTitle(),
        body: focusEndBody(5),
      );
      android.showError = PlatformException(code: 'show_failed');

      await expectLater(
        platform.showNow(
          id: kFocusEndNotificationId,
          title: focusEndTitle(),
          body: focusEndBody(5),
        ),
        completes,
      );
      expect(android.shown, isEmpty);
      expect(await platform.isPending(id: kFocusEndNotificationId), isTrue);
    });

    test('requestNotificationsPermission 返回插件结果，失败/异常返回 false', () async {
      android.requestResult = true;
      expect(await platform.requestNotificationsPermission(), isTrue);

      android.requestResult = false;
      expect(await platform.requestNotificationsPermission(), isFalse);

      android.requestResult = null;
      expect(await platform.requestNotificationsPermission(), isFalse);

      android.requestError = PlatformException(
        code: 'permission_request_in_progress',
      );
      expect(await platform.requestNotificationsPermission(), isFalse);
    });

    test('openNotificationSettings 返回插件结果，失败/异常返回 false', () async {
      android.openSettingsResult = true;
      expect(await platform.openNotificationSettings(), isTrue);

      android.openSettingsResult = false;
      expect(await platform.openNotificationSettings(), isFalse);

      android.openSettingsResult = null;
      expect(await platform.openNotificationSettings(), isFalse);

      android.openSettingsError = PlatformException(code: 'open_failed');
      expect(await platform.openNotificationSettings(), isFalse);
    });

    test('cueVibration 走 HapticFeedback.vibrate，不依赖通知权限', () async {
      final hapticCalls = <String>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method.startsWith('HapticFeedback.')) {
          hapticCalls.add(call.method);
        }
        return null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      });

      await platform.cueVibration();
      expect(hapticCalls, <String>['HapticFeedback.vibrate']);
    });
  });

  group('PluginFocusAlertPlatform（无 Android 插件时安全降级）', () {
    test('非 Android 环境各方法不抛异常，返回保守值', () async {
      // 不注入 android：宿主测试环境解析不到 Android 插件 → 全部安全降级。
      final platform = PluginFocusAlertPlatform();

      final d = await platform.diagnostics();
      expect(d.notificationsEnabled, isFalse);
      expect(d.channelAvailable, isFalse);
      expect(d.channelMuted, isFalse);
      expect(d.exactAlarmAllowed, isTrue);
      expect(d.notificationsReady, isFalse);

      expect(
        await platform.scheduleAlarm(
          id: kFocusEndNotificationId,
          at: DateTime(2026, 12, 21, 11, 0),
          title: focusEndTitle(),
          body: focusEndBody(5),
        ),
        isFalse,
      );
      expect(await platform.isPending(id: kFocusEndNotificationId), isFalse);
      await expectLater(
        platform.cancelPending(id: kFocusEndNotificationId),
        completes,
      );
      await expectLater(
        platform.showNow(
          id: kFocusEndNotificationId,
          title: focusEndTitle(),
          body: focusEndBody(5),
        ),
        completes,
      );
      expect(await platform.requestNotificationsPermission(), isFalse);
      expect(await platform.openNotificationSettings(), isFalse);
      await expectLater(platform.cueVibration(), completes);
      await expectLater(platform.ensureReady(), completes);
    });
  });

  group('预约时间向上取整（R15：预约时刻不早于 endAt）', () {
    late _FakeAndroidNotifications android;
    late PluginFocusAlertPlatform platform;

    setUp(() {
      android = _FakeAndroidNotifications();
      platform = PluginFocusAlertPlatform(android: android);
    });

    /// 排一次预约并返回传给插件的 `scheduledDate`；精确闹钟必须成功。
    Future<tz.TZDateTime> scheduledDateFor(
      DateTime at, {
      int id = kFocusEndNotificationId,
    }) async {
      final exact = await platform.scheduleAlarm(
        id: id,
        at: at,
        title: focusEndTitle(),
        body: focusEndBody(5),
      );
      expect(exact, isTrue);
      return android.scheduled.single.scheduledDate;
    }

    test('带毫秒的 at 向上取整到下一秒：10:48:37.200 → 10:48:38.000', () async {
      final at = DateTime(2026, 12, 21, 10, 48, 37, 200);
      final scheduled = await scheduledDateFor(at);

      // 精确 ceil：下一秒整点，毫秒/微秒清零。
      expect(
        scheduled.millisecondsSinceEpoch,
        DateTime(2026, 12, 21, 10, 48, 38).millisecondsSinceEpoch,
      );
      expect(scheduled.millisecondsSinceEpoch,
          greaterThanOrEqualTo(at.millisecondsSinceEpoch));
      expect(scheduled.millisecond, 0);
      expect(scheduled.microsecond, 0);
      expect(scheduled.second, 38);
      // 只晚 800ms（< 1 秒），且仍换算到插件本地时区 Asia/Shanghai。
      expect(scheduled.difference(at), const Duration(milliseconds: 800));
      expect(scheduled.location.name, 'Asia/Shanghai');
    });

    test('亚秒边界：+1ms 与 +999ms 都进到下一秒整点', () async {
      final plusOneMs = DateTime(2026, 12, 21, 10, 48, 37, 1);
      final scheduled1 = await scheduledDateFor(plusOneMs);
      expect(
        scheduled1.millisecondsSinceEpoch,
        DateTime(2026, 12, 21, 10, 48, 38).millisecondsSinceEpoch,
      );
      expect(scheduled1.millisecondsSinceEpoch, greaterThan(plusOneMs.millisecondsSinceEpoch));
      expect(scheduled1.difference(plusOneMs), const Duration(milliseconds: 999));

      android.scheduled.clear();
      final plus999Ms = DateTime(2026, 12, 21, 10, 48, 37, 999);
      final scheduled999 = await scheduledDateFor(
        plus999Ms,
        id: kRestEndNotificationId,
      );
      expect(
        scheduled999.millisecondsSinceEpoch,
        DateTime(2026, 12, 21, 10, 48, 38).millisecondsSinceEpoch,
      );
      expect(scheduled999.difference(plus999Ms), const Duration(milliseconds: 1));
    });

    test('整秒 at 不推迟：仍等于 at（既有 0 秒偏差边界）', () async {
      final at = DateTime(2026, 12, 21, 10, 48, 37);
      final scheduled = await scheduledDateFor(at);

      expect(scheduled.millisecondsSinceEpoch, at.millisecondsSinceEpoch);
      expect(scheduled.second, 37);
      expect(scheduled.millisecond, 0);
      expect(scheduled.difference(at), Duration.zero);
      // 整秒时不得额外 +1s：预约时刻必须仍是 endAt 同一瞬间。
      expect(scheduled.millisecondsSinceEpoch, isNot(at.millisecondsSinceEpoch + 1000));
    });

    test('只有微秒的亚秒 at 也进到下一秒整点；整秒不推迟', () async {
      final micro = DateTime(2026, 12, 21, 10, 48, 37, 0, 1);
      final scheduled = await scheduledDateFor(micro);
      expect(
        scheduled.millisecondsSinceEpoch,
        DateTime(2026, 12, 21, 10, 48, 38).millisecondsSinceEpoch,
      );
      expect(scheduled.microsecond, 0);
      expect(scheduled.millisecondsSinceEpoch, greaterThan(micro.millisecondsSinceEpoch));
      expect(scheduled.difference(micro), const Duration(microseconds: 999999));

      android.scheduled.clear();
      final whole = DateTime(2026, 12, 21, 10, 48, 37);
      final scheduledWhole = await scheduledDateFor(whole);
      expect(scheduledWhole.millisecondsSinceEpoch, whole.millisecondsSinceEpoch);
      expect(scheduledWhole.difference(whole), Duration.zero);
    });

    test('UTC 的 at 按同一瞬间取整，再换算到本地时区墙钟', () async {
      // 2026-12-21 02:48:37.200Z == 10:48:37.200 Asia/Shanghai → 10:48:38.000。
      final at = DateTime.utc(2026, 12, 21, 2, 48, 37, 200);
      final scheduled = await scheduledDateFor(at);

      expect(
        scheduled.millisecondsSinceEpoch,
        DateTime.utc(2026, 12, 21, 2, 48, 38).millisecondsSinceEpoch,
      );
      expect(
        scheduled.millisecondsSinceEpoch,
        DateTime(2026, 12, 21, 10, 48, 38).millisecondsSinceEpoch,
      );
      expect(scheduled.second, 38);
      expect(scheduled.millisecond, 0);
      expect(scheduled.location.name, 'Asia/Shanghai');
      expect(scheduled.difference(at), const Duration(milliseconds: 800));
    });

    test('精确闹钟被拒降级 inexact 时，同样使用向上取整后的预约时刻', () async {
      android.rejectExact = true;
      final at = DateTime(2026, 12, 21, 10, 48, 37, 200);
      final exact = await platform.scheduleAlarm(
        id: kRestEndNotificationId,
        at: at,
        title: kRestEndTitle,
        body: kRestEndBody,
      );

      expect(exact, isFalse);
      final call = android.scheduled.single;
      expect(call.mode, AndroidScheduleMode.inexactAllowWhileIdle);
      expect(
        call.scheduledDate.millisecondsSinceEpoch,
        DateTime(2026, 12, 21, 10, 48, 38).millisecondsSinceEpoch,
      );
      expect(
        call.scheduledDate.millisecondsSinceEpoch,
        greaterThanOrEqualTo(at.millisecondsSinceEpoch),
      );
    });
  });
}
