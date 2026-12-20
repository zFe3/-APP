/// 今日专注汇总：只统计「专注段完成（completed=true）且开始时间落在当天」的记录。
///
/// 休息段不入表；中途重置/退出的未完成记录不计入；分钟数用 `planned_minutes`
/// 之和（完成时实际专注时长就是计划时长）。
class FocusTodaySummary {
  const FocusTodaySummary({required this.count, required this.minutes});

  static const FocusTodaySummary empty = FocusTodaySummary(count: 0, minutes: 0);

  /// 今天完成的专注次数。
  final int count;

  /// 今天完成的专注分钟数。
  final int minutes;

  bool get isEmpty => count == 0 && minutes == 0;

  /// 专注页口径：「今天：N 次 · 共 X 分钟」。
  String get pageLabel => '今天：$count 次 · 共 $minutes 分钟';

  /// 首页小卡口径：「今天 N 次 · 共 X 分钟」。
  String get cardLabel => '今天 $count 次 · 共 $minutes 分钟';

  @override
  bool operator ==(Object other) =>
      other is FocusTodaySummary &&
      other.count == count &&
      other.minutes == minutes;

  @override
  int get hashCode => Object.hash(count, minutes);

  @override
  String toString() => 'FocusTodaySummary(count=$count, minutes=$minutes)';
}
