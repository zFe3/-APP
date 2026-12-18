import 'ocr_geometry.dart';

/// 一节课的起止分钟（从 0 点算）。
class PeriodTime {
  const PeriodTime(this.index, this.startMin, this.endMin);
  final int index;
  final int startMin;
  final int endMin;
}

/// 没有识别到时间列时的兜底作息（多数高校冬季作息）。
///
/// 课表截图有两种：带时间的（08:00、08:50…）和不带时间的（只有 1、2、3…）。
/// 前者从图上读，后者用这张表。
const List<PeriodTime> kDefaultPeriodTimes = [
  PeriodTime(1, 8 * 60, 8 * 60 + 45),
  PeriodTime(2, 8 * 60 + 50, 9 * 60 + 35),
  PeriodTime(3, 10 * 60 + 5, 10 * 60 + 50),
  PeriodTime(4, 10 * 60 + 55, 11 * 60 + 40),
  PeriodTime(5, 13 * 60 + 30, 14 * 60 + 15),
  PeriodTime(6, 14 * 60 + 20, 15 * 60 + 5),
  PeriodTime(7, 15 * 60 + 35, 16 * 60 + 20),
  PeriodTime(8, 16 * 60 + 25, 17 * 60 + 10),
  PeriodTime(9, 18 * 60, 18 * 60 + 45),
  PeriodTime(10, 18 * 60 + 55, 19 * 60 + 40),
  PeriodTime(11, 19 * 60 + 50, 20 * 60 + 35),
  // 教务 PDF 的节次行有「9~12」：本机默认作息补到 12 节。
  PeriodTime(12, 20 * 60 + 45, 21 * 60 + 30),
];

/// 分钟 → 节次（上课用）：落在某一节里就是那一节，落在两节之间取「上课时间」最近的一节。
///
/// 不给区间加容差：作息是一节接一节、中间只隔 5 分钟，第 9 节 17:10 下课、
/// 第 10 节 17:15 上课，容差一旦到 5 分钟，17:15 就会被第 9 节抢走——
/// 于是「选第 10 节」存进去变成第 9 节（选 11 变成 10）。
int periodOfStart(int minutes, List<PeriodTime> list) {
  for (final p in list) {
    if (minutes >= p.startMin && minutes < p.endMin) return p.index;
  }
  var best = list.first.index;
  var dist = double.infinity;
  for (final p in list) {
    final d = (p.startMin - minutes).abs().toDouble();
    if (d < dist) {
      dist = d;
      best = p.index;
    }
  }
  return best;
}

/// 分钟 → 节次（下课用）：落在某一节里就是那一节，落在两节之间取「下课时间」最近的一节。
int periodOfEnd(int minutes, List<PeriodTime> list) {
  for (final p in list) {
    if (minutes > p.startMin && minutes <= p.endMin) return p.index;
  }
  var best = list.first.index;
  var dist = double.infinity;
  for (final p in list) {
    final d = (p.endMin - minutes).abs().toDouble();
    if (d < dist) {
      dist = d;
      best = p.index;
    }
  }
  return best;
}

/// 一段时间的起止节次：起点按上课时间归，终点按下课时间归，保证 `from <= to`。
({int from, int to}) periodSpanOf(
  int startMin,
  int endMin,
  List<PeriodTime> list,
) {
  final times = list.isEmpty ? kDefaultPeriodTimes : list;
  var from = periodOfStart(startMin, times);
  var to = periodOfEnd(endMin, times);
  if (to < from) to = from;
  return (from: from, to: to);
}

/// 显示用起止节次：有 from/to（PDF 导入或手动改过）就优先用，否则回退分钟反推。
({int from, int to}) periodSpanForSlot({
  int? fromPeriod,
  int? toPeriod,
  required int startMin,
  required int endMin,
  required List<PeriodTime> periods,
}) {
  final times = periods.isEmpty ? kDefaultPeriodTimes : periods;
  if (fromPeriod != null && toPeriod != null) {
    final hasFrom = times.any((p) => p.index == fromPeriod);
    final hasTo = times.any((p) => p.index == toPeriod);
    if (hasFrom && hasTo && toPeriod >= fromPeriod) {
      return (from: fromPeriod, to: toPeriod);
    }
  }
  return periodSpanOf(startMin, endMin, times);
}

/// 从整图 OCR 的词里收集「08:00」这种时间，配到节次上。
///
/// 两种写法都认：
/// - 一格只写上课时间（08:00、08:50…），下课 = 上课 + 45 分钟；
/// - 一格上下各写一个时间（08:30 / 09:10），取这两个当起止。
///
/// 归属按「离哪一行的中心最近」判断，而不是按相邻时间聚组：
/// 有的课表一行高 140px，上学时间贴行顶、下学时间贴行底，两个时间相距
/// 80px，聚组会把它们拆成两行、把整张表的时间全部错开一格。
///
/// 返回空表表示这张图没写时间，调用方用 [kDefaultPeriodTimes]。
List<PeriodTime> detectPeriodTimes(List<OcrWord> words, GridGeometry grid) {
  final hits = <(double, int)>[]; // (y, 分钟)
  for (final w in words) {
    // OCR 常把 09:25 认成 O9:25、1O:1O 之类：先按字形纠一遍再取数字，
    // 否则整行时间会被丢掉，后面的节次全部错位。
    final fixed = w.text
        .trim()
        .replaceAll(RegExp(r'[OoＯ]'), '0')
        .replaceAll(RegExp(r'[Ilｌ|]'), '1')
        .replaceAll(RegExp(r'[^0-9:：]'), '');
    // 末尾是 HH:MM 就认（前面多出来的数字是 OCR 把 「O」纠成 0 后留下的）
    final m = RegExp(r'(\d{1,2})[:：](\d{2})$').firstMatch(fixed);
    if (m == null) continue;
    final h = int.parse(m.group(1)!);
    final min = int.parse(m.group(2)!);
    if (h < 5 || h > 23) continue;
    hits.add((w.centerY, h * 60 + min));
  }
  if (hits.length < 4 || grid.rows.isEmpty) return const [];

  // 状态栏的手机时钟（12:39、20:23）也在图里，它跟课表无关，先扔掉。
  hits.removeWhere((h) => h.$1 < grid.headerBottom);
  if (hits.length < 4) return const [];
  hits.sort((a, b) => a.$1.compareTo(b.$1));

  final rowH = grid.rows.length >= 2
      ? (grid.rows.last.center - grid.rows.first.center) / (grid.rows.length - 1)
      : 100.0;

  // ① 一格印了上下两个时间（08:30 / 09:15）：按 y 排好后两两成组，再按顺序
  //    配到行上。不能按「离哪行的中心最近」——行心是拿节次数字估的，而数字
  //    通常印在行顶，行心会整体偏上，于是下一行的两个时间会抢到上一行去
  //    （t6/t7 的时间就是这么错开一格的）。
  if (hits.length >= grid.rows.length * 1.6) {
    final pairs = <(double mid, int start, int end)>[];
    for (var i = 0; i + 1 < hits.length; i += 2) {
      final a = hits[i].$2;
      final b = hits[i + 1].$2;
      pairs.add((
        (hits[i].$1 + hits[i + 1].$1) / 2,
        a <= b ? a : b,
        a <= b ? b : a,
      ));
    }
    if (pairs.length >= grid.rows.length) {
      // 多出来的那组时间（裁掉的下一节、页面上的其它时间）对齐一下再丢：
      // 从 0 / 1 / 末尾三种起点里挑「每组时间的中线离对应行心最近」的那个。
      var bestSkip = 0;
      var bestCost = double.infinity;
      for (final skip in [0, pairs.length - grid.rows.length]) {
        var cost = 0.0;
        for (var i = 0; i < grid.rows.length; i++) {
          cost += (pairs[skip + i].$1 - grid.rows[i].center).abs();
        }
        if (cost < bestCost) {
          bestCost = cost;
          bestSkip = skip;
        }
      }
      return [
        for (var i = 0; i < grid.rows.length; i++)
          PeriodTime(
            grid.rows[i].index,
            pairs[bestSkip + i].$2,
            pairs[bestSkip + i].$3,
          ),
      ];
    }
  }

  // 每个时间归到中心最近的那一行
  final perRow = <int, List<int>>{};
  for (final t in hits) {
    var best = -1;
    var bestGap = double.infinity;
    for (var i = 0; i < grid.rows.length; i++) {
      final gap = (t.$1 - grid.rows[i].center).abs();
      if (gap < bestGap) {
        bestGap = gap;
        best = i;
      }
    }
    if (best < 0 || bestGap > rowH * 0.75) continue;
    perRow.putIfAbsent(best, () => []).add(t.$2);
  }

  final out = <PeriodTime>[];
  final starts = List<int?>.filled(grid.rows.length, null);
  final ends = List<int?>.filled(grid.rows.length, null);
  for (var i = 0; i < grid.rows.length; i++) {
    final got = perRow[i];
    if (got == null || got.isEmpty) continue;
    got.sort();
    starts[i] = got.first;
    // 两个时间都在这行里，才认为下面那个是下课时间
    ends[i] = got.length >= 2 ? got.last : got.first + 45;
  }

  // OCR 漏掉整行时间时，用上下相邻两行插值，别把整行时间推到 00:05。
  var fallback = 50;
  final knownGaps = <int>[];
  for (var i = 1; i < starts.length; i++) {
    final a = starts[i - 1];
    final b = starts[i];
    if (a != null && b != null && b > a) knownGaps.add(b - a);
  }
  if (knownGaps.isNotEmpty) {
    knownGaps.sort();
    fallback = knownGaps[knownGaps.length ~/ 2];
  }
  for (var i = 0; i < starts.length; i++) {
    if (starts[i] != null) continue;
    final prev = i == 0 ? null : starts[i - 1];
    starts[i] = prev != null ? prev + fallback : null;
    ends[i] = starts[i]! + 45;
  }
  // 开头的几行也没有时间：从第一个已知时间往前倒推。
  final firstKnown = starts.indexWhere((s) => s != null);
  if (firstKnown < 0) return const [];
  for (var i = firstKnown - 1; i >= 0; i--) {
    final next = starts[i + 1]!;
    starts[i] = next - fallback;
    ends[i] = starts[i]! + 45;
  }

  var lastEnd = 0;
  for (var i = 0; i < grid.rows.length; i++) {
    var start = starts[i]!;
    var end = ends[i] ?? start + 45;
    if (start <= lastEnd) start = lastEnd + 1;
    if (end <= start + 20) end = start + 45;
    out.add(PeriodTime(grid.rows[i].index, start, end));
    lastEnd = end;
  }
  return out;
}

/// 把 (weekday, 节次区间) 换成分钟。
({int startMin, int endMin})? spanFor(
  int weekday,
  int from,
  int to,
  List<PeriodTime> times,
) {
  final t = times.isEmpty ? kDefaultPeriodTimes : times;
  PeriodTime? s;
  PeriodTime? e;
  for (final p in t) {
    if (p.index == from) s = p;
    if (p.index == to) e = p;
  }
  if (s == null || e == null) return null;
  return (startMin: s.startMin, endMin: e.endMin);
}
