import 'reminder_time.dart';

/// 每日提醒设置。落在既有 `user_profiles` 的 notify_* 三列上，不改 schema。
class ReminderSettings {
  const ReminderSettings({
    this.enabled = false,
    this.hour = 7,
    this.minute = 0,
  });

  /// 默认关闭：沿用 v4 schema 的 `notify_enabled DEFAULT 0`，由用户在设置页主动开启。
  final bool enabled;

  /// 0–23；默认 07:00。
  final int hour;

  /// 0–59。
  final int minute;

  String get timeLabel => formatClock(hour, minute);

  /// 设置页副标题展示的预取时间（默认 06:40）。
  String get prefetchLabel {
    final p = prefetchClock(hour, minute);
    return formatClock(p.hour, p.minute);
  }

  ReminderSettings copyWith({bool? enabled, int? hour, int? minute}) =>
      ReminderSettings(
        enabled: enabled ?? this.enabled,
        hour: hour ?? this.hour,
        minute: minute ?? this.minute,
      );

  @override
  bool operator ==(Object other) =>
      other is ReminderSettings &&
      other.enabled == enabled &&
      other.hour == hour &&
      other.minute == minute;

  @override
  int get hashCode => Object.hash(enabled, hour, minute);

  @override
  String toString() =>
      'ReminderSettings(enabled=$enabled, ${formatClock(hour, minute)})';
}
