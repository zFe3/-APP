import 'dart:math' as math;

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
];

/// 从整图 OCR 的词里收集「08:00」这种时间，按 y 顺序配到节次上。
///
/// 返回空表表示这张图没写时间，调用方用 [kDefaultPeriodTimes]。
List<PeriodTime> detectPeriodTimes(List<OcrWord> words, GridGeometry grid) {
  final hits = <(double, int)>[]; // (y, 分钟)
  for (final w in words) {
    final m = RegExp(r'^(\d{1,2})[:：](\d{2})$').firstMatch(w.text.trim());
    if (m == null) continue;
    final h = int.parse(m.group(1)!);
    final min = int.parse(m.group(2)!);
    if (h < 5 || h > 23) continue;
    hits.add((w.centerY, h * 60 + min));
  }
  if (hits.length < 4) return const [];
  hits.sort((a, b) => a.$1.compareTo(b.$1));

  final out = <PeriodTime>[];
  for (final row in grid.rows) {
    final near = hits.where((h) => (h.$1 - row.center).abs() < (row.bottom - row.top) * 0.6).toList();
    if (near.isEmpty) continue;
    final start = near.first.$2;
    var end = start + 45;
    if (near.length >= 2) end = near[1].$2;
    // 一张图里 08:00 是第 1 节的开始、08:50 是第 2 节的开始，
    // 所以上一节的下课时间 = 下一节的上课时间 - 5 分钟
    out.add(PeriodTime(row.index, start, math.max(start + 20, end - 5)));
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
