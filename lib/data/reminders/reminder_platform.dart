import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:workmanager/workmanager.dart';

import '../focus/focus_channels.dart';

/// 每日总览通知的固定 id：预取重排时替换同一条，不会落到第二条。
const int kDailyReminderNotificationId = 4101;

/// 低打扰的「每日总览」渠道。Importance.low：进通知栏但不响铃/不震动/不弹头。
const String kDailyReminderChannelId = 'daily_overview';
const String kDailyReminderChannelName = '每日总览';
const String kDailyReminderChannelDescription =
    '每天一条今日总览：课程、体感与穿搭主方案';

/// WorkManager 任务标识（与 reminder_background.dart 中的回调对应）。
const String kPrefetchUniqueName = 'cn.pcxx.student_overview.daily_prefetch';
const String kPrefetchTaskName = 'dailyOverviewPrefetch';

/// 只放系统设置跳转与 Android 版本查询；通知/精确闹钟权限走插件自己的通道。
const String kSystemChannelName = 'cn.pcxx.student_overview/system';

/// 权限状态快照。精确闹钟在 Android 12+ 才需要申请，Android 10 直接视为可用。
class ReminderPermissionState {
  const ReminderPermissionState({
    required this.notificationsEnabled,
    required this.exactAlarmsAllowed,
    required this.requiresExactAlarmPermission,
    required this.androidSdkInt,
  });

  const ReminderPermissionState.unknown()
      : notificationsEnabled = false,
        exactAlarmsAllowed = true,
        requiresExactAlarmPermission = false,
        androidSdkInt = 0;

  final bool notificationsEnabled;
  final bool exactAlarmsAllowed;
  final bool requiresExactAlarmPermission;
  final int androidSdkInt;

  bool get exactReady => !requiresExactAlarmPermission || exactAlarmsAllowed;

  ReminderPermissionState copyWith({
    bool? notificationsEnabled,
    bool? exactAlarmsAllowed,
    bool? requiresExactAlarmPermission,
    int? androidSdkInt,
  }) =>
      ReminderPermissionState(
        notificationsEnabled:
            notificationsEnabled ?? this.notificationsEnabled,
        exactAlarmsAllowed: exactAlarmsAllowed ?? this.exactAlarmsAllowed,
        requiresExactAlarmPermission:
            requiresExactAlarmPermission ?? this.requiresExactAlarmPermission,
        androidSdkInt: androidSdkInt ?? this.androidSdkInt,
      );
}

/// 通知/预取的所有平台副作用。抽成接口后，服务层可以脱离真实插件单测。
abstract interface class ReminderPlatform {
  /// 初始化时区、通知插件与「每日总览」渠道。
  Future<void> initializeNotifications();

  /// 初始化 WorkManager（只在主 isolate 调用）。
  Future<void> initializeWorkManager({required Function callbackDispatcher});

  Future<ReminderPermissionState> permissionState();

  Future<bool> requestNotificationsPermission();
  Future<bool> requestExactAlarmsPermission();

  /// 跳系统里的本应用通知设置页（Android 13+ 拒过一次后从这里开启）。
  Future<bool> openNotificationSettings();

  /// 华为/EMUI 的电池优化白名单页；其它机型回落到系统电池优化列表。
  Future<bool> openBatteryOptimizationSettings();

  /// 华为/EMUI 的自启动管理页；找不到时回落到应用详情页。
  Future<bool> openAutoStartSettings();

  /// 排下一条每日通知；返回是否用上了精确闹钟（被拒时自动降级为不精确）。
  Future<bool> scheduleDaily({
    required DateTime when,
    required String title,
    required String body,
  });

  Future<void> cancelDaily();

  Future<bool> hasPendingDaily();

  /// 仅在 WorkManager 尚未排任务时注册（不重置已排好的时间，避免打断正在跑的预取）。
  Future<void> ensurePrefetchWork({required DateTime firstRun});

  /// 提醒时间变化/重新开启时强制重排预取。
  Future<void> replacePrefetchWork({required DateTime firstRun});

  Future<void> cancelPrefetchWork();
}

class PluginReminderPlatform implements ReminderPlatform {
  PluginReminderPlatform({
    FlutterLocalNotificationsPlugin? plugin,
    MethodChannel? systemChannel,
  })  : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
        _systemChannel = systemChannel ??
            const MethodChannel(kSystemChannelName);

  final FlutterLocalNotificationsPlugin _plugin;
  final MethodChannel _systemChannel;

  static bool _notificationsInitialized = false;
  static bool _workManagerInitialized = false;
  static bool _timezoneInitialized = false;

  static void _ensureTimezone() {
    if (_timezoneInitialized) return;
    tzdata.initializeTimeZones();
    // 项目只面向国内校园；固定 Asia/Shanghai，避免 07:00 偏移成 15:00/23:00。
    tz.setLocalLocation(tz.getLocation('Asia/Shanghai'));
    _timezoneInitialized = true;
  }

  bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  AndroidFlutterLocalNotificationsPlugin? _android() {
    if (!_isAndroid) return null;
    return _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
  }

  @override
  Future<void> initializeNotifications() async {
    _ensureTimezone();
    if (_notificationsInitialized) return;
    final android = _android();
    if (android == null) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_overview'),
      ),
    );
    await android.createNotificationChannel(
      const AndroidNotificationChannel(
        kDailyReminderChannelId,
        kDailyReminderChannelName,
        description: kDailyReminderChannelDescription,
        importance: Importance.low,
        playSound: false,
        enableVibration: false,
        showBadge: false,
      ),
    );
    // R14 专注钟：同一个插件里再建「专注计时」渠道（high + 提示音 + 震动）。
    // 创建失败已在 createFocusNotificationChannel 内吞掉并记日志，不影响每日总览。
    await createFocusNotificationChannel(android);
    _notificationsInitialized = true;
  }

  @override
  Future<void> initializeWorkManager({
    required Function callbackDispatcher,
  }) async {
    if (_workManagerInitialized) return;
    await Workmanager().initialize(callbackDispatcher);
    _workManagerInitialized = true;
  }

  Future<int> _androidSdkInt() async {
    if (!_isAndroid) return 0;
    try {
      return await _systemChannel.invokeMethod<int>('androidSdkInt') ?? 0;
    } catch (e) {
      _log('androidSdkInt failed: $e');
      return 0;
    }
  }

  @override
  Future<ReminderPermissionState> permissionState() async {
    final sdk = await _androidSdkInt();
    var notifications = false;
    var exact = true;
    final android = _android();
    if (android != null) {
      try {
        notifications = await android.areNotificationsEnabled() ?? false;
      } catch (e) {
        _log('areNotificationsEnabled failed: $e');
      }
      try {
        exact = await android.canScheduleExactNotifications() ?? true;
      } catch (e) {
        _log('canScheduleExactNotifications failed: $e');
      }
    }
    return ReminderPermissionState(
      notificationsEnabled: notifications,
      exactAlarmsAllowed: exact,
      requiresExactAlarmPermission: sdk >= 31,
      androidSdkInt: sdk,
    );
  }

  @override
  Future<bool> requestNotificationsPermission() async {
    final android = _android();
    if (android == null) return false;
    try {
      return await android.requestNotificationsPermission() ?? false;
    } catch (e) {
      _log('requestNotificationsPermission failed: $e');
      return false;
    }
  }

  @override
  Future<bool> requestExactAlarmsPermission() async {
    final android = _android();
    if (android == null) return true;
    try {
      return await android.requestExactAlarmsPermission() ?? false;
    } catch (e) {
      _log('requestExactAlarmsPermission failed: $e');
      return false;
    }
  }

  @override
  Future<bool> openNotificationSettings() async {
    final android = _android();
    if (android == null) return false;
    try {
      return await android.openAppNotificationSettings() ?? false;
    } catch (e) {
      _log('openAppNotificationSettings failed: $e');
      return false;
    }
  }

  @override
  Future<bool> openBatteryOptimizationSettings() async {
    if (!_isAndroid) return false;
    try {
      return await _systemChannel
              .invokeMethod<bool>('openBatteryOptimizationSettings') ??
          false;
    } catch (e) {
      _log('openBatteryOptimizationSettings failed: $e');
      return false;
    }
  }

  @override
  Future<bool> openAutoStartSettings() async {
    if (!_isAndroid) return false;
    try {
      return await _systemChannel.invokeMethod<bool>('openAutoStartSettings') ??
          false;
    } catch (e) {
      _log('openAutoStartSettings failed: $e');
      return false;
    }
  }

  Future<bool> _canScheduleExact() async {
    final android = _android();
    if (android == null) return false;
    try {
      return await android.canScheduleExactNotifications() ?? true;
    } catch (e) {
      _log('canScheduleExactNotifications failed: $e');
      return true;
    }
  }

  NotificationDetails _details(String body) => NotificationDetails(
        android: AndroidNotificationDetails(
          kDailyReminderChannelId,
          kDailyReminderChannelName,
          channelDescription: kDailyReminderChannelDescription,
          icon: 'ic_stat_overview',
          importance: Importance.low,
          priority: Priority.low,
          category: AndroidNotificationCategory.reminder,
          visibility: NotificationVisibility.public,
          playSound: false,
          enableVibration: false,
          autoCancel: true,
          styleInformation: BigTextStyleInformation(body),
        ),
      );

  @override
  Future<bool> scheduleDaily({
    required DateTime when,
    required String title,
    required String body,
  }) async {
    await initializeNotifications();
    _ensureTimezone();
    final android = _android();
    if (android == null) {
      _log('schedule skipped: Android notification plugin unavailable');
      return false;
    }

    final scheduledDate = tz.TZDateTime(
      tz.local,
      when.year,
      when.month,
      when.day,
      when.hour,
      when.minute,
      0,
    );
    final exactAllowed = await _canScheduleExact();
    final details = _details(body);

    Future<void> attempt(AndroidScheduleMode mode) => _plugin.zonedSchedule(
          id: kDailyReminderNotificationId,
          title: title,
          body: body,
          scheduledDate: scheduledDate,
          notificationDetails: details,
          androidScheduleMode: mode,
          matchDateTimeComponents: DateTimeComponents.time,
          payload: 'daily_overview',
        );

    if (exactAllowed) {
      try {
        await attempt(AndroidScheduleMode.exactAllowWhileIdle);
        _log(
          'scheduled id=$kDailyReminderNotificationId '
          'at=${when.toIso8601String()} exact=true daily=true',
        );
        return true;
      } on PlatformException catch (e) {
        // 授权在检查后被撤回，或厂商 ROM 拒绝精确闹钟：降级为不精确，不崩。
        _log('exact schedule rejected (${e.code}: ${e.message}); '
            'downgrading to inexactAllowWhileIdle');
      }
    }

    try {
      await attempt(AndroidScheduleMode.inexactAllowWhileIdle);
      _log(
        'scheduled id=$kDailyReminderNotificationId '
        'at=${when.toIso8601String()} exact=false daily=true',
      );
      return false;
    } catch (e) {
      _log('inexact schedule failed: $e');
      rethrow;
    }
  }

  @override
  Future<void> cancelDaily() async {
    await _plugin.cancel(id: kDailyReminderNotificationId);
    _log('cancelled daily notification');
  }

  @override
  Future<bool> hasPendingDaily() async {
    try {
      final pending = await _plugin.pendingNotificationRequests();
      return pending.any((p) => p.id == kDailyReminderNotificationId);
    } catch (e) {
      _log('pendingNotificationRequests failed: $e');
      return false;
    }
  }

  Duration _delayUntil(DateTime firstRun) {
    final delay = firstRun.difference(DateTime.now());
    return delay.isNegative ? Duration.zero : delay;
  }

  Future<void> _registerPrefetch(DateTime firstRun) async {
    await Workmanager().registerPeriodicTask(
      kPrefetchUniqueName,
      kPrefetchTaskName,
      frequency: const Duration(hours: 24),
      initialDelay: _delayUntil(firstRun),
      // 每次都是显式重排：换掉旧周期，首次触发时间跟着新的 initialDelay 走。
      existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
      constraints: Constraints(networkType: NetworkType.notRequired),
      inputData: {'scheduledFor': firstRun.toIso8601String()},
    );
    _log('prefetch work registered firstRun=${firstRun.toIso8601String()}');
  }

  @override
  Future<void> ensurePrefetchWork({required DateTime firstRun}) async {
    try {
      final scheduled = await Workmanager().isScheduledByUniqueName(
        kPrefetchUniqueName,
      );
      if (scheduled) {
        _log('prefetch work already scheduled; keep existing timing');
        return;
      }
    } catch (e) {
      _log('isScheduledByUniqueName failed: $e');
    }
    await _registerPrefetch(firstRun);
  }

  @override
  Future<void> replacePrefetchWork({required DateTime firstRun}) async {
    try {
      await Workmanager().cancelByUniqueName(kPrefetchUniqueName);
    } catch (e) {
      _log('cancel prefetch before replace failed: $e');
    }
    await _registerPrefetch(firstRun);
  }

  @override
  Future<void> cancelPrefetchWork() async {
    try {
      await Workmanager().cancelByUniqueName(kPrefetchUniqueName);
      _log('prefetch work cancelled');
    } catch (e) {
      _log('cancelPrefetchWork failed: $e');
    }
  }
}

void _log(String message) => debugPrint('[R11] $message');
