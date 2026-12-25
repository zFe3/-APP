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

/// 把用户写的周次文本解析成周次集合：`4-15`、`4–15`、`3,5,7-16`、
/// `3-17 单周`、`2-18 双周`、`4, 7–16 周`（也就是 [formatWeeks] 的输出）。
///
/// 中文输入法打出的全角数字/横线（`４－１５`）会先归一成半角再解析。
/// 写法不认识、周次超出 1..53、或者解析出来是空集合时返回 null。
Set<int>? parseWeeksText(String text) {
  final raw = text.trim();
  if (raw.isEmpty) return null;
  final out = <int>{};
  for (final piece in raw.split(RegExp(r'[,，、;；]'))) {
    var token = normalizeWidth(piece).replaceAll(RegExp(r'[\s\u3000]+'), '');
    if (token.isEmpty) continue;
    var oddOnly = false;
    var evenOnly = false;
    if (token.endsWith('单周')) {
      oddOnly = true;
      token = token.substring(0, token.length - 2);
    } else if (token.endsWith('双周')) {
      evenOnly = true;
      token = token.substring(0, token.length - 2);
    }
    // 允许尾缀「周」（formatWeeks 会输出「4, 7–16 周」）。
    if (token.endsWith('周')) token = token.substring(0, token.length - 1);
    if (token.isEmpty) return null;
    final m = RegExp(r'^(\d{1,2})(?:[-–—~〜至](\d{1,2}))?$').firstMatch(token);
    if (m == null) return null;
    var a = int.parse(m.group(1)!);
    var b = m.group(2) == null ? a : int.parse(m.group(2)!);
    if (a > b) {
      final t = a;
      a = b;
      b = t;
    }
    if (a < 1 || b > 53) return null;
    for (var w = a; w <= b; w++) {
      if (oddOnly && w.isEven) continue;
      if (evenOnly && w.isOdd) continue;
      out.add(w);
    }
  }
  return out.isEmpty ? null : out;
}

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
///
/// 中文输入法常把数字和横线打成全角（`2026－08－31`），这里先归一成半角再解析，
/// 省得用户在系统输入法里切英文键盘。
DateTime? parseDateOnly(String? text) {
  if (text == null) return null;
  final m = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$')
      .firstMatch(normalizeWidth(text));
  if (m == null) return null;
  final y = int.parse(m.group(1)!);
  final mo = int.parse(m.group(2)!);
  final d = int.parse(m.group(3)!);
  final dt = DateTime(y, mo, d);
  if (dt.year != y || dt.month != mo || dt.day != d) return null;
  return dt;
}

/// 全角数字 `０-９` → 半角；常见横线/减号（`－ — – − ﹣`）→ `-`。
///
/// 中文输入法在日期/周次输入框里常打出全角，日期与周次文本共用这一处归一。
/// 其他学校的 Excel/CSV/ICS 表头与节次文本也复用这一处。
String normalizeWidth(String input) {
  final buf = StringBuffer();
  for (final rune in input.trim().runes) {
    if (rune >= 0xFF10 && rune <= 0xFF19) {
      buf.writeCharCode(rune - 0xFF10 + 0x30);
    } else if (rune == 0xFF0D ||
        rune == 0x2010 ||
        rune == 0x2011 ||
        rune == 0x2012 ||
        rune == 0x2013 ||
        rune == 0x2014 ||
        rune == 0x2212 ||
        rune == 0xFE63) {
      buf.write('-');
    } else {
      buf.writeCharCode(rune);
    }
  }
  return buf.toString();
}

String dateToText(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

// ── 周次作用域（R29）：周视图里「只改/只删第 W 周」用的位图小工具 ──────────
// 约定与上面一致：bit0 = 第 1 周，mask == 0 表示「每周都上」。

/// 第 [week] 周对应的位图位（bit0 = 第 1 周）；周次不在 1..53 返回 0。
int weekBit(int week) => (week >= 1 && week <= 53) ? (1 << (week - 1)) : 0;

/// 第 1 周到第 [maxWeek] 周「每周都上」的位图；[maxWeek] 夹到 1..53。
///
/// 注意它和 `mask == 0` 只在 1..maxWeek 内等价：超出 maxWeek 的周 `mask == 0`
/// 仍算「要上」（0 不知道学期有几周），而这里的位图只覆盖到 maxWeek。
int allWeeksMask(int maxWeek) {
  final m = maxWeek.clamp(1, 53).toInt();
  return (1 << m) - 1;
}

/// 从 [mask] 里去掉第 [week] 周；[mask] == 0（每周都上）视为 [allWeeksMask]。
///
/// [mask] != 0 时只动集合里已有的周：不在集合里或 [week] 越界（1..53 之外）
/// 时原样返回。返回值 `0` 表示「去掉后没有别的周了」——而库里的 `weeksMask`
/// 把 `0` 约定成「每周都上」，所以调用方拿到 `0` 要按退化处理（直接改/删原行），
/// 不能把 `0` 当位图写回库里。
int maskExceptWeek(int mask, int week, {int maxWeek = 18}) {
  final all = mask == 0 ? allWeeksMask(maxWeek) : mask;
  return all & ~weekBit(week);
}

/// 只在第 [week] 周上的位图（= [weekBit]）；越界返回 0。
int maskForSingleWeek(int week) => weekBit(week);
