import 'package:student_overview/data/focus/focus_alert.dart';

/// 一次「预约到点提醒」的记录（真实实现走 `zonedSchedule`）。
class FocusAlarmCall {
  const FocusAlarmCall({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    required this.exact,
  });

  final int id;
  final DateTime at;
  final String title;
  final String body;

  /// 是否用上了精确闹钟（`scheduleAlarm` 的返回值）。
  final bool exact;
}

/// 一次「立即弹出通知」的记录（真实实现走 `show`）。
class FocusShowCall {
  const FocusShowCall({
    required this.id,
    required this.title,
    required this.body,
  });

  final int id;
  final String title;
  final String body;
}

/// 内存版专注提醒平台：不碰通知插件/系统通道，供状态机、控制器与页面测试共用。
///
/// 可变的 `notificationsEnabled` 等字段用来模拟「用户在系统设置里改了权限」；
/// `pending` 模拟原生侧尚未触发的预约，[fireDue] 模拟闹钟到点后系统把它移出待发列表。
class FakeFocusAlertPlatform implements FocusAlertPlatform {
  FakeFocusAlertPlatform({
    this.notificationsEnabled = true,
    this.channelAvailable = true,
    this.channelMuted = false,
    this.exactAlarmAllowed = true,
    this.requestNotificationsResult = true,
    this.openSettingsResult = true,
    this.scheduleExact = true,
  });

  bool notificationsEnabled;
  bool channelAvailable;
  bool channelMuted;
  bool exactAlarmAllowed;
  bool requestNotificationsResult;
  bool openSettingsResult;

  /// 下次 [scheduleAlarm] 是否用上精确闹钟；也会作为返回值。
  bool scheduleExact;

  /// 所有预约调用（含被覆盖/重复排的），按发生顺序记录。
  final List<FocusAlarmCall> scheduled = [];

  /// 真正被取消的待发 id（已触发的不会出现在这里）。
  final List<int> cancelledPending = [];

  /// 所有立即弹出调用，按发生顺序记录。
  final List<FocusShowCall> shown = [];

  /// 当前尚未触发的预约 id 集合。
  final Set<int> pending = {};

  int vibrationCues = 0;
  int ensureReadyCalls = 0;
  int requestNotificationCalls = 0;
  int openSettingsCalls = 0;

  @override
  Future<void> ensureReady() async {
    ensureReadyCalls++;
  }

  @override
  Future<FocusAlertDiagnostics> diagnostics() async {
    return FocusAlertDiagnostics(
      notificationsEnabled: notificationsEnabled,
      channelAvailable: channelAvailable,
      channelMuted: channelMuted,
      exactAlarmAllowed: exactAlarmAllowed,
    );
  }

  @override
  Future<bool> requestNotificationsPermission() async {
    requestNotificationCalls++;
    // 只有申请成功才把权限置为已开启；被拒时保持原状态（通常仍是 false）。
    if (requestNotificationsResult) {
      notificationsEnabled = true;
    }
    return requestNotificationsResult;
  }

  @override
  Future<bool> openNotificationSettings() async {
    openSettingsCalls++;
    return openSettingsResult;
  }

  @override
  Future<bool> scheduleAlarm({
    required int id,
    required DateTime at,
    required String title,
    required String body,
  }) async {
    scheduled.add(
      FocusAlarmCall(
        id: id,
        at: at,
        title: title,
        body: body,
        exact: scheduleExact,
      ),
    );
    // 同一 id 再排一次会覆盖原预约（与原生 PendingIntent 行为一致）。
    pending.add(id);
    return scheduleExact;
  }

  @override
  Future<void> cancelPending({required int id}) async {
    // 只取消尚未触发的预约；已弹出的通知（不在 pending 里）保留、不记录。
    if (pending.remove(id)) {
      cancelledPending.add(id);
    }
  }

  @override
  Future<bool> isPending({required int id}) async => pending.contains(id);

  @override
  Future<void> showNow({
    required int id,
    required String title,
    required String body,
  }) async {
    shown.add(FocusShowCall(id: id, title: title, body: body));
  }

  @override
  Future<void> cueVibration() async {
    vibrationCues++;
  }

  /// 模拟原生闹钟到点：把 `at <= now` 的待发预约移出 [pending]。
  ///
  /// 同一 id 被重新排过时以最后一次 [scheduleAlarm] 的 `at` 为准；已被取消或
  /// 已触发的 id 不再处理。不会写 [shown]（真实路径里通知由系统原生弹出）。
  Future<void> fireDue(DateTime now) async {
    final latestAt = <int, DateTime>{};
    for (final call in scheduled) {
      latestAt[call.id] = call.at;
    }
    final due = <int>[
      for (final id in pending)
        if (latestAt[id] != null && !latestAt[id]!.isAfter(now)) id,
    ];
    pending.removeAll(due);
  }
}
