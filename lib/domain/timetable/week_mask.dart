// 周次相关的纯函数：周次位图、显示文本、学期周序。
// 约定：bit0 = 第 1 周，mask == 0 表示「每周都上」。

/// 把周次集合转成位图（只收 1..53）。
int weeksToMask(Iterable<int> weeks) {
  var mask = 0;
  for (final w in weeks) {
    if (w >= 1 && w <= 53) mask |= 1 << (w - 1);
  }
  return mask;
}

/// 把位图拆回升序周次。
List<int> maskToWeeks(int mask) {
  final out = <int>[];
  if (mask <= 0) return out;
  for (var w = 1; w <= 53; w++) {
    if ((mask & (1 << (w - 1))) != 0) out.add(w);
  }
  return out;
}

/// 某一周这门课是否要显示：mask == 0 的课每周都显示。
bool weeksMaskContains(int mask, int week) {
  if (mask == 0) return true;
  if (week < 1 || week > 53) return false;
  return (mask & (1 << (week - 1))) != 0;
}

/// 把周次写成课表上常见的说法：`3–15 周`、`3–17 单周`、`4, 7–16 周`。
String formatWeeks(Iterable<int> weeks) {
  final sorted = weeks.where((w) => w >= 1 && w <= 53).toSet().toList()..sort();
  if (sorted.isEmpty) return '';
  if (sorted.length >= 2) {
    var sameParity = true;
    for (var i = 1; i < sorted.length; i++) {
      if (sorted[i] - sorted[i - 1] != 2) {
        sameParity = false;
        break;
      }
    }
    if (sameParity) {
      final odd = sorted.first.isOdd;
      return '${sorted.first}–${sorted.last} ${odd ? '单周' : '双周'}';
    }
  }
  final parts = <String>[];
  var start = sorted.first;
  var prev = sorted.first;
  for (var i = 1; i < sorted.length; i++) {
    final w = sorted[i];
    if (w == prev + 1) {
      prev = w;
      continue;
    }
    parts.add(_rangeText(start, prev));
    start = w;
    prev = w;
  }
  parts.add(_rangeText(start, prev));
  return parts.length == 1
      ? '${parts.first} 周'
      : '${parts.join(', ')} 周';
}

String _rangeText(int a, int b) => a == b ? '$a' : '$a–$b';

/// 把日期归一化到「当天 0 点」，避免时分秒影响周计算。
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime _utcDateOnly(DateTime d) => DateTime.utc(d.year, d.month, d.day);

/// 所在自然周的周一（0 点）。
DateTime mondayOfWeek(DateTime day) {
  final d = dateOnly(day);
  return DateTime(d.year, d.month, d.day).subtract(Duration(days: d.weekday - 1));
}

/// 第 1 周的周一：开学日所在的自然周（周一首日）。
DateTime firstMondayOf(DateTime semesterStart) {
  final d = dateOnly(semesterStart);
  return mondayOfWeek(d);
}

/// 某天落在第几周：开学日所在自然周为第 1 周。
int weekNumberFor(DateTime day, DateTime semesterStart) {
  final a = _utcDateOnly(mondayOfWeek(day));
  final b = _utcDateOnly(firstMondayOf(semesterStart));
  return a.difference(b).inDays ~/ 7 + 1;
}

/// yyyy-MM-dd 字符串与 DateTime 互转；不合法返回 null。
DateTime? parseDateOnly(String? text) {
  if (text == null) return null;
  final m = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$').firstMatch(text.trim());
  if (m == null) return null;
  final y = int.parse(m.group(1)!);
  final mo = int.parse(m.group(2)!);
  final d = int.parse(m.group(3)!);
  final dt = DateTime(y, mo, d);
  if (dt.year != y || dt.month != mo || dt.day != d) return null;
  return dt;
}

String dateToText(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
