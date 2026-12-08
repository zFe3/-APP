import 'dart:math' as math;
import 'dart:typed_data';

import 'ocr_geometry.dart';

/// 一个课程块（可能跨多节）。
class CellBox {
  const CellBox({
    required this.weekday,
    required this.rowFrom,
    required this.rowTo,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final int weekday;
  final int rowFrom;
  final int rowTo;
  final double left;
  final double top;
  final double right;
  final double bottom;

  @override
  String toString() => 'Cell(wd=$weekday, rows=$rowFrom-$rowTo, '
      'rect=${left.toInt()},${top.toInt()},${right.toInt()},${bottom.toInt()})';
}

/// 按「格子里占主导的那种底色」切课程块。
///
/// 网格已经从表头和节次拿到，所以逐格统计主色：白底 = 这节没课；
/// 有底色 = 有课。跨两节的课再判断两点——两节同色，且交界处没有白线。
/// 只看白线不行：有的课表把两门不同课排得紧贴，中间不留缝；
/// 只看颜色也不行：相邻两门可能就是同一个颜色。
class CellSegmenter {
  const CellSegmenter({
    this.whiteThreshold = 236,
    this.minCoverage = 0.30,
    this.step = 2,
  });

  /// 主色的三个通道都超过它，就当白底
  final int whiteThreshold;

  /// 主色至少要占格子多大比例，才算「这节有课」
  final double minCoverage;

  /// 采样步长（像素）；2 已经够准，再细只是更慢
  final int step;

  List<CellBox> detect(
    Uint8List rgba, {
    required int width,
    required int height,
    required GridGeometry grid,
    List<String>? debug,
  }) {
    final cells = <CellBox>[];
    for (final col in grid.columns) {
      final present = <int, _Mode>{};
      for (final row in grid.rows) {
        final box = _cellRect(col, row, width, height);
        if (box == null) continue;
        final mode = _modeOf(rgba, width, height, box);
        if (mode == null) continue;
        if (mode.isWhite(whiteThreshold)) continue;
        if (mode.coverage < minCoverage) continue;
        present[row.index] = mode;
      }
      if (present.isEmpty) continue;

      final indices = present.keys.toList()..sort();
      var start = indices.first;
      var prev = indices.first;

      void flush(int endRow) {
        final topRow = grid.rows.firstWhere((r) => r.index == start);
        final bottomRow = grid.rows.firstWhere((r) => r.index == endRow);
        cells.add(CellBox(
          weekday: col.weekday,
          rowFrom: start,
          rowTo: endRow,
          left: (col.left + 3).clamp(0, width.toDouble()),
          top: (topRow.top + 3).clamp(0, height.toDouble()),
          right: (col.right - 3).clamp(0, width.toDouble()),
          bottom: (bottomRow.bottom - 3).clamp(0, height.toDouble()),
        ));
      }

      for (var i = 1; i < indices.length; i++) {
        final idx = indices[i];
        final sameColor = present[idx]!.key == present[prev]!.key;
        final adjacent = idx == prev + 1;
        final continuous =
            adjacent && sameColor && !_hasWhiteGap(rgba, width, height, grid, col, prev, idx, debug);
        if (continuous) {
          prev = idx;
          continue;
        }
        flush(prev);
        start = idx;
        prev = idx;
      }
      flush(prev);
    }
    return cells;
  }

  /// 格子的采样区域：去掉四周边框，留中间（避开圆角和网格线）。
  _Rect? _cellRect(GridColumn col, GridRow row, int width, int height) {
    final left = col.left + (col.right - col.left) * 0.10;
    final right = col.right - (col.right - col.left) * 0.10;
    final top = row.top + (row.bottom - row.top) * 0.14;
    final bottom = row.bottom - (row.bottom - row.top) * 0.14;
    if (right - left < 6 || bottom - top < 6) return null;
    return _Rect(
      left.clamp(0, width - 1).toDouble(),
      top.clamp(0, height - 1).toDouble(),
      right.clamp(0, width - 1).toDouble(),
      bottom.clamp(0, height - 1).toDouble(),
    );
  }

  /// 统计格子里的主色（量化到 16 级），顺便算它占多少比例。
  _Mode? _modeOf(Uint8List rgba, int width, int height, _Rect r) {
    final counts = <int, int>{};
    var total = 0;
    for (var y = r.top.round(); y <= r.bottom.round(); y += step) {
      for (var x = r.left.round(); x <= r.right.round(); x += step) {
        final i = (y * width + x) * 4;
        if (i + 2 >= rgba.length) continue;
        final key = ((rgba[i] >> 4) << 8) | ((rgba[i + 1] >> 4) << 4) | (rgba[i + 2] >> 4);
        counts[key] = (counts[key] ?? 0) + 1;
        total++;
      }
    }
    if (total == 0) return null;
    var bestKey = 0;
    var bestCount = 0;
    counts.forEach((k, v) {
      if (v > bestCount) {
        bestCount = v;
        bestKey = k;
      }
    });
    return _Mode(
      bestKey,
      ((bestKey >> 8) & 15) * 16 + 8,
      ((bestKey >> 4) & 15) * 16 + 8,
      (bestKey & 15) * 16 + 8,
      bestCount / total,
    );
  }

  /// 两节交界处有没有一条「更亮的分隔线」。
  ///
  /// 不数纯白像素：课表的分隔线常常只有 1–4 像素、还被抗锯齿糊过，
  /// 关键是它在纵向上形成一个**窄而尖**的亮度峰：
  /// 相比这条列底色的平均亮度高出 30 以上，且 ±5 行就掉回去。
  /// 只比中位数不够——文字行本身比底色暗，中位数会被文字拉低，页内空白就被误判成分隔。
  double? _gapAmplitude(
    Uint8List rgba,
    int width,
    int height,
    GridGeometry grid,
    GridColumn col,
    int prevRow,
    int nextRow,
  ) {
    final a = grid.rows.firstWhere((r) => r.index == prevRow);
    final b = grid.rows.firstWhere((r) => r.index == nextRow);
    final mid = (a.bottom + b.top) / 2;
    final rowH = (a.bottom - a.top).abs().clamp(20.0, 400.0);
    // 行高是估出来的，边界可能偏几十像素，所以窗口给到 ±45%
    final band = rowH * 0.45;
    final startY = math.max(0, (mid - band).floor());
    final endY = math.min(height - 1, (mid + band).ceil());
    if (endY - startY < 6) return null;
    final xs = [for (var i = 0; i <= 12; i++) col.left + (col.right - col.left) * i / 12];

    final lum = <double>[];
    for (var y = startY; y <= endY; y++) {
      var sum = 0.0;
      var n = 0;
      for (final x in xs) {
        final i = (y * width + x.round().clamp(0, width - 1)) * 4;
        if (i + 2 >= rgba.length) continue;
        sum += (rgba[i] * 0.299 + rgba[i + 1] * 0.587 + rgba[i + 2] * 0.114);
        n++;
      }
      if (n > 0) lum.add(sum / n);
    }
    if (lum.length < 7) return null;

    var peak = 0;
    for (var i = 1; i < lum.length; i++) {
      if (lum[i] > lum[peak]) peak = i;
    }
    final base = lum.reduce(math.min);
    final amp = lum[peak] - base;
    final left = lum[math.max(0, peak - 5)];
    final right = lum[math.min(lum.length - 1, peak + 5)];
    final narrow = math.max(left, right) <= lum[peak] - 12;
    if (amp < 30 || !narrow) return amp;
    return amp + 100; // 过了「窄而亮」才算分隔
  }

  bool _hasWhiteGap(
    Uint8List rgba,
    int width,
    int height,
    GridGeometry grid,
    GridColumn col,
    int prevRow,
    int nextRow,
    List<String>? debug,
  ) {
    final amp = _gapAmplitude(rgba, width, height, grid, col, prevRow, nextRow);
    final split = amp != null && amp > 100;
    debug?.add('wd=${col.weekday} $prevRow-$nextRow amp=${amp?.toStringAsFixed(0)} '
        'split=$split');
    return split;
  }
}

class _Mode {
  const _Mode(this.key, this.r, this.g, this.b, this.coverage);

  final int key;
  final int r;
  final int g;
  final int b;
  final double coverage;

  bool isWhite(int threshold) => r > threshold && g > threshold && b > threshold;
}

class _Rect {
  const _Rect(this.left, this.top, this.right, this.bottom);
  final double left;
  final double top;
  final double right;
  final double bottom;
}
