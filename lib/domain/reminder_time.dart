/// 每日提醒的时间计算：下一次通知、以及通知前 20 分钟的预取。
///
/// 全部是纯函数，使用手机本地时间（本项目按 Asia/Shanghai 处理）。
/// 单独成文件是为了让「07:00 的通知 / 06:40 的预取 / 跨午夜」这些边界
/// 能脱离平台插件直接单测。
library;

/// 预取提前量：通知时间前 20 分钟（默认 07:00 → 06:40）。
///
/// 留出生成时间，保证 07:00 准点发出的那条通知在 06:40 就已写好新内容；
/// 即使预取被系统跳过，通知仍会按上一次排程的旧内容准点发出。
const int kPrefetchLeadMinutes = 20;

/// 把 0–23 / 0–59 格式化成 `07:00`。
String formatClock(int hour, int minute) {
  final h = hour.clamp(0, 23);
  final m = minute.clamp(0, 59);
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
}

/// 通知时间往前 20 分钟的钟点（只用于设置页展示预取时间）。
///
/// 00:05 的预取是前一天 23:45；这里只返回钟点，日期由
/// [nextPrefetchOccurrence] 负责。
({int hour, int minute}) prefetchClock(
  int hour,
  int minute, {
  int leadMinutes = kPrefetchLeadMinutes,
}) {
  final total = (hour * 60 + minute - leadMinutes) % (24 * 60);
  final wrapped = total < 0 ? total + 24 * 60 : total;
  return (hour: wrapped ~/ 60, minute: wrapped % 60);
}

/// 下一次通知的本地时间：今天的时间还没到就是今天，否则是明天。
///
/// 恰好等于当前时刻时算明天——避免在通知刚要触发时又排一条「立刻」的通知。
DateTime nextReminderOccurrence(DateTime now, int hour, int minute) {
  final today = DateTime(now.year, now.month, now.day, hour, minute);
  if (today.isAfter(now)) return today;
  return DateTime(now.year, now.month, now.day + 1, hour, minute);
}

/// 下一次预取的本地时间：下一次通知时间减去提前量。
///
/// 如果这次通知对应的预取时间已经过去（例如用户在 06:50 才打开提醒、
/// 通知设在 07:00），今天不再补跑预取，直接排到明天；今天 07:00 的通知
/// 仍按当前内容准点发，等 App 打开时再重排。
DateTime nextPrefetchOccurrence(
  DateTime now,
  int hour,
  int minute, {
  int leadMinutes = kPrefetchLeadMinutes,
}) {
  final nextNotify = nextReminderOccurrence(now, hour, minute);
  final prefetch = nextNotify.subtract(Duration(minutes: leadMinutes));
  if (!prefetch.isBefore(now)) return prefetch;
  return nextNotify
      .add(const Duration(days: 1))
      .subtract(Duration(minutes: leadMinutes));
}
