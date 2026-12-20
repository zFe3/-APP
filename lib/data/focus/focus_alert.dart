import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../reminders/reminder_platform.dart';
import 'focus_channels.dart';

/// 专注提醒的权限/渠道诊断快照，供专注页展示告警横幅。
class FocusAlertDiagnostics {
  const FocusAlertDiagnostics({
    required this.notificationsEnabled,
    required this.channelAvailable,
    required this.channelMuted,
    required this.exactAlarmAllowed,
  });

  /// 系统通知权限（Android 13+ 运行时权限；低版本看应用通知开关）。
  final bool notificationsEnabled;

  /// 「专注计时」渠道已创建（Android 8.0+ 均有渠道；本项目 minSdk 26）。
  final bool channelAvailable;

  /// 渠道 importance == Importance.none（被用户静音/关闭）。
  final bool channelMuted;

  /// canScheduleExactNotifications（Android 12+；低版本 true）。
  final bool exactAlarmAllowed;

  /// 通知权限已开、专注渠道存在且未被静音：满足后到点才会真的响铃/弹通知。
  bool get notificationsReady =>
      notificationsEnabled && channelAvailable && !channelMuted;
}

/// 专注提醒的全部平台副作用。抽成接口后，控制器与页面测试用 fake 脱离真实插件。
abstract interface class FocusAlertPlatform {
  /// 幂等：初始化插件/时区 + 建「专注计时」渠道。
  ///
  /// 复用 R11 `PluginReminderPlatform.initializeNotifications()`（内部有静态幂等
  /// 标记，会同时建好每日总览与专注计时两个渠道）。
  Future<void> ensureReady();

  /// 同时查询通知权限、专注渠道是否存在/是否被静音、精确闹钟是否可用。
  Future<FocusAlertDiagnostics> diagnostics();

  /// 申请通知权限；返回申请后是否已开启。
  Future<bool> requestNotificationsPermission();

  /// 跳系统本应用通知设置页；返回是否成功拉起。
  Future<bool> openNotificationSettings();

  /// 预约到点提醒（专注结束 4201 / 休息结束 4202）。
  ///
  /// 先尝试 exactAllowWhileIdle；被系统拒绝（未授予精确闹钟）就降级为
  /// inexactAllowWhileIdle 并返回 false。两次都失败也不抛，只返回 false。
  /// 返回值表示这次预约是否用上了精确闹钟。
  Future<bool> scheduleAlarm({
    required int id,
    required DateTime at,
    required String title,
    required String body,
  });

  /// 只取消尚未触发的预约；已经弹出的通知保留（不能被误删）。
  Future<void> cancelPending({required int id});

  /// 是否还有未触发的预约。
  Future<bool> isPending({required int id});

  /// 立即弹一条通知（前台到点用）；失败不抛。
  Future<void> showNow({
    required int id,
    required String title,
    required String body,
  });

  /// 前台震动提示（`HapticFeedback.vibrate()`），不依赖通知权限。
  Future<void> cueVibration();
}

/// 真实平台实现：flutter_local_notifications（Android）+ 前台 HapticFeedback。
class PluginFocusAlertPlatform implements FocusAlertPlatform {
  /// [android] 只供单测注入假的 Android 实现；生产传空，由插件按当前平台解析。
  PluginFocusAlertPlatform({AndroidFlutterLocalNotificationsPlugin? android})
      : _androidOverride = android;

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  final AndroidFlutterLocalNotificationsPlugin? _androidOverride;

  /// 解析 Android 插件实现。非 Android 或插件未注册时返回 null，各方法走安全降级。
  AndroidFlutterLocalNotificationsPlugin? _android() {
    final override = _androidOverride;
    if (override != null) return override;
    try {
      return _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
    } catch (e) {
      _log('resolve Android notification plugin failed: $e');
      return null;
    }
  }

  /// 高优先级「专注计时」通知细节：系统提示音 + 震动 + 弹头 + 长文本展开。
  AndroidNotificationDetails _details(String body) => AndroidNotificationDetails(
        kFocusChannelId,
        kFocusChannelName,
        channelDescription: kFocusChannelDescription,
        icon: 'ic_stat_overview',
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
        visibility: NotificationVisibility.public,
        playSound: true,
        enableVibration: true,
        autoCancel: true,
        styleInformation: BigTextStyleInformation(body),
      );

  @override
  Future<void> ensureReady() async {
    try {
      // 复用 R11 的初始化流程：时区（Asia/Shanghai）+ 通知插件 + 两个渠道；
      // PluginReminderPlatform 内部有静态幂等标记，重复调用不会重复初始化。
      await PluginReminderPlatform().initializeNotifications();
    } catch (e, st) {
      _log('ensureReady failed: $e\n$st');
    }
  }

  @override
  Future<FocusAlertDiagnostics> diagnostics() async {
    final android = _android();
    if (android == null) {
      _log('diagnostics: Android notification plugin unavailable');
      return const FocusAlertDiagnostics(
        notificationsEnabled: false,
        channelAvailable: false,
        channelMuted: false,
        exactAlarmAllowed: true,
      );
    }

    var notificationsEnabled = false;
    try {
      notificationsEnabled = await android.areNotificationsEnabled() ?? false;
    } catch (e) {
      _log('areNotificationsEnabled failed: $e');
    }

    var channelAvailable = false;
    var channelMuted = false;
    try {
      final channels = await android.getNotificationChannels() ??
          const <AndroidNotificationChannel>[];
      for (final channel in channels) {
        if (channel.id != kFocusChannelId) continue;
        channelAvailable = true;
        // importance == none：用户在系统设置里把「专注计时」渠道静音/关闭了。
        channelMuted = channel.importance == Importance.none;
        break;
      }
    } catch (e) {
      _log('getNotificationChannels failed: $e');
    }

    // Android 12 以下没有精确闹钟开关；插件返回 null 时按可用处理，避免误报。
    var exactAlarmAllowed = true;
    try {
      exactAlarmAllowed = await android.canScheduleExactNotifications() ?? true;
    } catch (e) {
      _log('canScheduleExactNotifications failed: $e');
    }

    return FocusAlertDiagnostics(
      notificationsEnabled: notificationsEnabled,
      channelAvailable: channelAvailable,
      channelMuted: channelMuted,
      exactAlarmAllowed: exactAlarmAllowed,
    );
  }

  @override
  Future<bool> requestNotificationsPermission() async {
    await ensureReady();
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
  Future<bool> openNotificationSettings() async {
    await ensureReady();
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
  Future<bool> scheduleAlarm({
    required int id,
    required DateTime at,
    required String title,
    required String body,
  }) async {
    // 先保证时区/插件初始化，再换算时间；scheduleDaily 同样在排程前自初始化。
    await ensureReady();
    final android = _android();
    if (android == null) {
      _log('scheduleAlarm skipped: Android notification plugin unavailable '
          '(id=$id)');
      return false;
    }

    // FLN 原生侧把预约时间截到整秒：直接传带毫秒的 endAt 会让通知比 endAt 早
    // 0.3–0.9 秒。这里先把预约时刻向上取整到下一整秒（已是整秒则不推迟），
    // 保证实际预约时间 >= endAt，且偏差落在 endAt 之后 0～1 秒。
    final roundedAt = _ceilToNextSecond(at);

    // 专注结束时间带秒（如 10:48:37），必须保留秒级精度；`TZDateTime.from` 把
    // 同一时刻换算到插件本地时区（Asia/Shanghai），不因设备时区不同而错位。
    late final tz.TZDateTime scheduledDate;
    try {
      scheduledDate = tz.TZDateTime.from(roundedAt, tz.local);
    } catch (e) {
      _log('scheduleAlarm failed to resolve timezone (id=$id): $e');
      return false;
    }

    final details = _details(body);

    Future<void> attempt(AndroidScheduleMode mode) => android.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: scheduledDate,
          notificationDetails: details,
          payload: 'focus_$id',
          scheduleMode: mode,
        );

    try {
      await attempt(AndroidScheduleMode.exactAllowWhileIdle);
      _log('scheduled id=$id at=${at.toIso8601String()} '
          'scheduledAt=${scheduledDate.toIso8601String()} exact=true');
      return true;
    } catch (e) {
      // 授权在检查后被撤回，或厂商 ROM 拒绝精确闹钟：降级为不精确，不崩。
      _log('exact schedule rejected (id=$id: $e); '
          'downgrading to inexactAllowWhileIdle');
    }

    try {
      await attempt(AndroidScheduleMode.inexactAllowWhileIdle);
      _log('scheduled id=$id at=${at.toIso8601String()} '
          'scheduledAt=${scheduledDate.toIso8601String()} exact=false');
      return false;
    } catch (e) {
      _log('scheduleAlarm failed (id=$id): $e');
      return false;
    }
  }

  @override
  Future<void> cancelPending({required int id}) async {
    final android = _android();
    if (android == null) return;
    try {
      final pending = await android.pendingNotificationRequests();
      // 只取消尚未触发的预约：`cancel` 会连同已弹出的通知一起删，所以已触发的
      // id（不在 pending 里）直接跳过，保留用户还没看到的到点通知。
      if (!pending.any((p) => p.id == id)) {
        _log('cancelPending skipped: id=$id not pending');
        return;
      }
      await android.cancel(id: id);
      _log('cancelled pending id=$id');
    } catch (e) {
      _log('cancelPending failed (id=$id): $e');
    }
  }

  @override
  Future<bool> isPending({required int id}) async {
    final android = _android();
    if (android == null) return false;
    try {
      final pending = await android.pendingNotificationRequests();
      return pending.any((p) => p.id == id);
    } catch (e) {
      _log('pendingNotificationRequests failed: $e');
      return false;
    }
  }

  @override
  Future<void> showNow({
    required int id,
    required String title,
    required String body,
  }) async {
    await ensureReady();
    final android = _android();
    if (android == null) return;
    try {
      await android.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _details(body),
        payload: 'focus_$id',
      );
      _log('shown now id=$id');
    } catch (e) {
      _log('showNow failed (id=$id): $e');
    }
  }

  @override
  Future<void> cueVibration() async {
    try {
      await HapticFeedback.vibrate();
    } catch (e) {
      _log('cueVibration failed: $e');
    }
  }
}

void _log(String message) => debugPrint('[R14] $message');

/// 把预约时刻向上取整到下一整秒；已是整秒（毫秒/微秒均为 0）时原样返回。
///
/// 用瞬时 epoch 微秒计算再重建 [DateTime]（保留 [DateTime.isUtc]），不让本地
/// 时区/DST 参与算术；返回时刻保证 >= [at] 且差值 < 1 秒。
DateTime _ceilToNextSecond(DateTime at) {
  const int microsPerSecond = Duration.microsecondsPerSecond;
  final int micros = at.microsecondsSinceEpoch;
  final int remainder = micros % microsPerSecond;
  if (remainder == 0) return at;
  return DateTime.fromMicrosecondsSinceEpoch(
    micros + (microsPerSecond - remainder),
    isUtc: at.isUtc,
  );
}
