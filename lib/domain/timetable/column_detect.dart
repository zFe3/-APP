import 'dart:math' as math;
import 'dart:typed_data';

import 'ocr_geometry.dart';

/// 从「彩色课程块」的横坐标反推一周七列。
///
/// 有些课表 App 不画星期表头（节次列直接贴着一块白卡片），这时靠文字
/// 找不到列。课程块本身是等宽、等间距排的，量它们的左边界就能得到列距；
/// 再假设周一在最左（这类 App 的列顺序固定），就能把七列还原出来。
///
/// 只在没有星期表头时兜底；有表头时仍然以表头为准。
List<GridColumn>? columnsFromBlocks(
  Uint8List rgba, {
  required int width,
  required int height,
  required List<GridRow> rows,
  List<String>? debug,
}) {
  if (rows.length < 3) return null;
  final top = rows.first.top + 6;
  final bottom = rows.last.bottom - 6;
  if (bottom - top < 40) return null;

  // 每列「有颜色的像素」比例
  final ratio = List<double>.filled(width, 0);
  var samples = 0;
  for (var y = top.round(); y <= bottom; y += 3) {
    samples++;
    final rowBase = y * width * 4;
    for (var x = 0; x < width; x++) {
      final i = rowBase + x * 4;
      if (i + 2 >= rgba.length) break;
      final r = rgba[i];
      final g = rgba[i + 1];
      final b = rgba[i + 2];
      final mx = math.max(r, math.max(g, b));
      final mn = math.min(r, math.min(g, b));
      if (mx - mn > 20 && mx > 120) ratio[x] += 1;
    }
  }
  if (samples == 0) return null;
  for (var x = 0; x < width; x++) {
    ratio[x] /= samples;
  }

  // 连成块：只 tolerate 6px 的缝（块内的白字会把彩色打断几个像素，
  // 但相邻两列之间的缝只有十几个像素，容差再大就会把两列并成一列）。
  final runs = <(int, int)>[];
  var inRun = false;
  var start = 0;
  for (var x = 0; x < width; x++) {
    final on = ratio[x] > 0.08;
    if (on && !inRun) {
      start = x;
      inRun = true;
    } else if (!on && inRun) {
      if (x - start >= 30) {
        if (runs.isNotEmpty && start - runs.last.$2 <= 6) {
          runs[runs.length - 1] = (runs.last.$1, x);
        } else {
          runs.add((start, x));
        }
      }
      inRun = false;
    }
  }
  if (inRun && width - 1 - start >= 30) runs.add((start, width - 1));
  debug?.add('blocks=${runs.map((r) => '${r.$1}-${r.$2}').join(",")}');
  if (runs.length < 2) return null;

  // 有的块中间有一段很宽的空白（两行字之间），会被切成两条窄碎片。
  // 碎片只有整块的三分之一宽，按宽度丢掉它们；否则列距会算成 92 而不是 132。
  final allWidths = <double>[
    for (final r in runs) (r.$2 - r.$1).toDouble(),
  ]..sort();
  final medianW = allWidths[allWidths.length ~/ 2];
  final solid = runs.where((r) => (r.$2 - r.$1) >= medianW * 0.55).toList();
  if (solid.length < 2) return null;

  final centers = <double>[
    for (final r in solid) (r.$1 + r.$2) / 2,
  ]..sort();
  final widths = <double>[
    for (final r in solid) (r.$2 - r.$1).toDouble(),
  ]..sort();

  final gaps = <double>[];
  for (var i = 1; i < centers.length; i++) {
    final d = centers[i] - centers[i - 1];
    if (d > 40) gaps.add(d);
  }
  if (gaps.isEmpty) return null;
  gaps.sort();
  final pitch = gaps[gaps.length ~/ 2];
  if (pitch < 40 || pitch > width / 3) return null;

  final blockW = widths[widths.length ~/ 2];
  debug?.add('pitch=${pitch.toStringAsFixed(1)} blockW=${blockW.toStringAsFixed(1)} '
      'left=${solid.first.$1} centers=${centers.map((c) => c.toInt()).join(",")}');
  final left = solid.first.$1 - (pitch - blockW) / 2;
  final cols = <GridColumn>[
    for (var d = 0; d < 7; d++)
      GridColumn(
        weekday: d + 1,
        left: (left + d * pitch).clamp(0.0, width.toDouble()),
        right: (left + (d + 1) * pitch).clamp(0.0, width.toDouble()),
      ),
  ];
  // 七列都推出画面外说明这个假设不成立
  if (cols.last.right - cols.first.left < width * 0.4) return null;
  return cols;
}
