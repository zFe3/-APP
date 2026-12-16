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
    this.minCoverage = 0.18,
    this.step = 2,
  });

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
    // 卡片底色（整张图里出现得最多、又最亮的那个颜色）。有的课表块是极淡的
    // 粉彩，直接按「够不够白」判会全部当成空格子；换成「和卡片底色差多少」
    // 才既认得淡色块，又不会把卡片本身当课。
    final bg = _backgroundOf(rgba, width, height);
    // 4-bit 量化中心最多偏 8 个色阶：n10 那种极淡的粉彩块（与白底只差
    // 10–20）会与底色落进同一个桶，单看 `_dist(mode, bg)` 判成空格子。
    // 再用「真实底色均值 × 像素占比」兜一层：格子里大半像素都偏离底色
    // 才算有块（空格的占比 0，n07 的浮层角只有 0.75 左右）。
    final bgMean = _backgroundMeanOf(rgba, width, height);
    for (final col in grid.columns) {
      // 「今天」那一列常被整列刷一层淡色：它在整列高度上是一条均匀的竖条，
      // 课程块不会占满整列，所以拿列的左右边缘采样就能认出它。
      final strip = _columnStrip(rgba, width, height, grid, col, bg);
      final present = <int, _Mode>{};
      for (final row in grid.rows) {
        final box = _cellRect(col, row, width, height);
        if (box == null) continue;
        final mode = _modeOf(rgba, width, height, box);
        if (mode == null) continue;
        if (_dist(mode, bg) <= 12 &&
            !_isTintedBlock(rgba, width, height, box, bgMean)) {
          continue;
        }
        if (strip != null && _close(mode, strip)) continue;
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
        // 只认「这一格本身有没有课」。不做任何按像素延伸：延伸会让一门
        // 短课吃掉下一格，用户看到的就是「课变长了」。
        final rawLeft = (col.left + 2).clamp(0.0, width.toDouble());
        final rawTop = (topRow.top + 2).clamp(0.0, height.toDouble());
        final rawRight = (col.right - 2).clamp(0.0, width.toDouble());
        final rawBottom = (bottomRow.bottom - 2).clamp(0.0, height.toDouble());
        final refined = _refineBox(
          rgba,
          width: width,
          height: height,
          left: rawLeft,
          top: rawTop,
          right: rawRight,
          bottom: rawBottom,
          block: present[start]!,
          bg: bg,
        );
        cells.add(CellBox(
          weekday: col.weekday,
          rowFrom: start,
          rowTo: bottomRow.index,
          left: refined.left,
          top: refined.top,
          right: refined.right,
          bottom: refined.bottom,
        ));
      }

      for (var i = 1; i < indices.length; i++) {
        final idx = indices[i];
        final sameColor = _close(present[idx]!, present[prev]!);
        final adjacent = idx == prev + 1;
        final continuous = adjacent &&
            sameColor &&
            !_hasWhiteGap(
                rgba, width, height, grid, col, present[prev]!, bg, prev, idx, debug);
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

  /// 两格主色算不算同一门课：每通道容差 12；饱和块（色块很艳）放宽到 20，
  /// 因为同一块上下行量化出的主色常差 1 个色阶（t1 周四 5–8 就这样被拆成
  /// 5-5 / 6-6 / 7-8 三段）。
  bool _close(_Mode a, _Mode b) {
    final chroma = math.max(
      math.max(a.r, math.max(a.g, a.b)) - math.min(a.r, math.min(a.g, a.b)),
      math.max(b.r, math.max(b.g, b.b)) - math.min(b.r, math.min(b.g, b.b)),
    );
    final tol = chroma >= 40 ? 20 : 12;
    return (a.r - b.r).abs() <= tol && (a.g - b.g).abs() <= tol && (a.b - b.b).abs() <= tol;
  }

  /// 两个颜色差多少（取三个通道里最大的差）。
  int _dist(_Mode a, _Mode b) {
    final dr = (a.r - b.r).abs();
    final dg = (a.g - b.g).abs();
    final db = (a.b - b.b).abs();
    return math.max(dr, math.max(dg, db));
  }

  /// 卡片底色：整张图里出现得足够多、又最亮的那个量化色。
  _Mode _backgroundOf(Uint8List rgba, int width, int height) {
    final counts = <int, int>{};
    var total = 0;
    for (var y = 0; y < height; y += 4) {
      for (var x = 0; x < width; x += 4) {
        final i = (y * width + x) * 4;
        if (i + 2 >= rgba.length) continue;
        final key = ((rgba[i] >> 4) << 8) | ((rgba[i + 1] >> 4) << 4) | (rgba[i + 2] >> 4);
        counts[key] = (counts[key] ?? 0) + 1;
        total++;
      }
    }
    if (total == 0) return const _Mode(0, 255, 255, 255, 1);
    _Mode decode(int key, double coverage) => _Mode(
          key,
          ((key >> 8) & 15) * 16 + 8,
          ((key >> 4) & 15) * 16 + 8,
          (key & 15) * 16 + 8,
          coverage,
        );
    _Mode? best;
    counts.forEach((k, v) {
      if (v < total * 0.03) return;
      final m = decode(k, v / total);
      final lum = m.r * 0.299 + m.g * 0.587 + m.b * 0.114;
      final bestLum =
          best == null ? -1.0 : best!.r * 0.299 + best!.g * 0.587 + best!.b * 0.114;
      if (lum > bestLum) best = m;
    });
    return best ?? decode(0xF0F0F0, 1);
  }

  /// 卡片底色的真实平均色：取整张图里最常见的 6-bit 细桶，再对该桶像素求均值。
  ///
  /// 用来给「淡色块」判据当参照：4-bit 桶的中心值有 ±8 的误差，淡块与底色
  /// 只差 10 左右时会失真。
  _Mean _backgroundMeanOf(Uint8List rgba, int width, int height) {
    final counts = <int, int>{};
    for (var y = 0; y < height; y += 4) {
      for (var x = 0; x < width; x += 4) {
        final i = (y * width + x) * 4;
        if (i + 2 >= rgba.length) continue;
        final key = ((rgba[i] >> 2) << 12) |
            ((rgba[i + 1] >> 2) << 6) |
            (rgba[i + 2] >> 2);
        counts[key] = (counts[key] ?? 0) + 1;
      }
    }
    if (counts.isEmpty) return const _Mean(255, 255, 255);
    var bestKey = 0;
    var bestCount = 0;
    counts.forEach((k, v) {
      if (v > bestCount) {
        bestCount = v;
        bestKey = k;
      }
    });
    var sr = 0;
    var sg = 0;
    var sb = 0;
    var n = 0;
    for (var y = 0; y < height; y += 2) {
      for (var x = 0; x < width; x += 2) {
        final i = (y * width + x) * 4;
        if (i + 2 >= rgba.length) continue;
        final key = ((rgba[i] >> 2) << 12) |
            ((rgba[i + 1] >> 2) << 6) |
            (rgba[i + 2] >> 2);
        if (key != bestKey) continue;
        sr += rgba[i];
        sg += rgba[i + 1];
        sb += rgba[i + 2];
        n++;
      }
    }
    if (n == 0) return const _Mean(255, 255, 255);
    return _Mean(sr / n, sg / n, sb / n);
  }

  /// 淡色块的兜底判据：格子内部采样像素里，有明显偏离卡片底色的比例 ≥ 85%。
  ///
  /// 空格的占比几乎是 0，n07 那个「展开」浮层弹出的半圆角只有 0.74
  /// 左右，n10 的淡色块是 0.95–1.0，所以门槛放在 0.85。
  bool _isTintedBlock(
    Uint8List rgba,
    int width,
    int height,
    _Rect r,
    _Mean bgMean,
  ) {
    var total = 0;
    var hit = 0;
    for (var y = r.top.round(); y <= r.bottom.round(); y += step) {
      for (var x = r.left.round(); x <= r.right.round(); x += step) {
        final i = (y * width + x) * 4;
        if (i + 2 >= rgba.length) continue;
        total++;
        final d = math.max(
          (rgba[i] - bgMean.r).abs(),
          math.max(
            (rgba[i + 1] - bgMean.g).abs(),
            (rgba[i + 2] - bgMean.b).abs(),
          ),
        );
        if (d > 6) hit++;
      }
    }
    if (total == 0) return false;
    return hit / total >= 0.85;
  }

  /// 这一列是不是整列刷了一层底色（「今天」那一列）。是的话返回那层颜色。
  ///
  /// 采样列的最左边缘：课程块都留有内边距，碰不到这里；而整列高亮是铺满的。
  _Mode? _columnStrip(
    Uint8List rgba,
    int width,
    int height,
    GridGeometry grid,
    GridColumn col,
    _Mode bg,
  ) {
    if (grid.rows.length < 3) return null;
    final xs = [
      col.left + (col.right - col.left) * 0.03,
      col.left + (col.right - col.left) * 0.06,
    ];
    final top = grid.rows.first.top + 2;
    final bottom = grid.rows.last.bottom - 2;
    if (bottom - top < 40) return null;
    final counts = <int, int>{};
    var total = 0;
    for (var y = top.round(); y <= bottom.round(); y += 2) {
      if (y < 0 || y >= height) continue;
      for (final x in xs) {
        final xi = x.round().clamp(0, width - 1);
        final i = (y * width + xi) * 4;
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
    if (bestCount / total < 0.70) return null;
    final mode = _Mode(
      bestKey,
      ((bestKey >> 8) & 15) * 16 + 8,
      ((bestKey >> 4) & 15) * 16 + 8,
      (bestKey & 15) * 16 + 8,
      bestCount / total,
    );
    if (_dist(mode, bg) <= 12) return null;
    return mode;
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
  /// 两节之间是不是真有一道缝（有缝 = 两门课）。
  ///
  /// 判据只看一件事：**有没有一整片横向贯通的、比块底色更亮的带**。
  /// 不能看亮度峰——白字行在 13 个采样点上的平均亮度也能冲到很高，
  /// 一门跨 4 节的课会被自己的标题行切成两段（t1 周四 5-8 就是这么坏的）。
  /// 也不能写死「>235 算白」——不同课表的页面底色不一样，
  /// t2 的块是淡蓝、页面是 #F5F6F8，按 235 判永远判不出缝。
  /// 也不能只写「比块底色亮一点」——淡粉彩块（t6/t7，块 238、缝 248）
  /// 只差 10，写死 +12 会把上下两门不同的课连成一块。
  /// 所以阈值取「块底色」和「卡片底色」的中点：缝里的像素本来就该更像卡片底色。
  bool _hasWhiteGap(
    Uint8List rgba,
    int width,
    int height,
    GridGeometry grid,
    GridColumn col,
    _Mode block,
    _Mode bg,
    int prevRow,
    int nextRow,
    List<String>? debug,
  ) {
    final a = grid.rows.firstWhere((r) => r.index == prevRow);
    final b = grid.rows.firstWhere((r) => r.index == nextRow);
    final loose = grid.rows.length > 1
        ? ((grid.rows.last.center - grid.rows.first.center) / (grid.rows.length - 1)).abs()
        : 0.0;
    // 行边界是估的，可能偏几十像素，所以往两边各多探半行
    final rowH = (a.bottom - a.top).abs().clamp(20.0, 400.0);
    final band = math.max(loose, rowH) * 0.5;
    final startY = math.max(0, (a.bottom - band).floor());
    final endY = math.min(height - 1, (b.top + band).ceil());
    if (endY - startY < 6) return false;
    final inset = (col.right - col.left) * 0.08;
    final sampleLeft = col.left + inset;
    final sampleRight = col.right - inset;
    final xs = [
      for (var i = 0; i <= 12; i++) sampleLeft + (sampleRight - sampleLeft) * i / 12,
    ];
    final blockLum = block.r * 0.299 + block.g * 0.587 + block.b * 0.114;
    final bgLum = bg.r * 0.299 + bg.g * 0.587 + bg.b * 0.114;
    // 兼容浅色主题（亮缝）与深色主题（暗缝）
    final darkGap = bgLum < blockLum - 12;
    // 缝里的像素更像卡片底色，不像块底色；再留 6 的余量防噪声。
    final threshold = darkGap
        ? math.min(blockLum - 6, (blockLum + bgLum) / 2)
        : math.max(blockLum + 6, (blockLum + bgLum) / 2);
    // 1px 极窄缝（常见于压缩截图，同色相邻块间只有 1px 分隔线）需要更强阈值 + 100% 横向贯通，
    // 避免被块内白字行误触发（文字行存在字间距，不可能 13 个横向采样点 100% 全亮）。
    final strongThreshold = darkGap
        ? math.min(blockLum - 18, (blockLum + bgLum) / 2)
        : math.max(blockLum + 18, (blockLum + bgLum) / 2);

    var run = 0;
    var best = 0;
    var run92 = 0;
    var best92 = 0;
    var hasFullStrongLine = false;
    var maxGap = 0;
    for (var y = startY; y <= endY; y++) {
      var gapCount = 0;
      var strongCount = 0;
      for (final x in xs) {
        final i = (y * width + x.round().clamp(0, width - 1)) * 4;
        if (i + 2 >= rgba.length) continue;
        final lum = rgba[i] * 0.299 + rgba[i + 1] * 0.587 + rgba[i + 2] * 0.114;
        final isGap = darkGap ? lum < threshold : lum > threshold;
        if (isGap) gapCount++;
        final isStrong = darkGap ? lum < strongThreshold : lum > strongThreshold;
        if (isStrong) strongCount++;
      }
      if (gapCount > maxGap) maxGap = gapCount;
      if (strongCount >= xs.length - 1) {
        hasFullStrongLine = true;
      }
      if (gapCount >= (xs.length * 0.8).ceil()) {
        run++;
        if (run > best) best = run;
      } else {
        run = 0;
      }
      if (gapCount >= (xs.length * 0.92).ceil()) {
        run92++;
        if (run92 > best92) best92 = run92;
      } else {
        run92 = 0;
      }
    }
    // 宽缝：连续 ≥4 行 80% 贯通；中缝：连续 ≥2 行 92% 贯通；
    // 1px 极窄缝：单行 100% 强贯通。
    final split = best >= 4 || best92 >= 2 || hasFullStrongLine;
    debug?.add('wd=${col.weekday} $prevRow-$nextRow gapRun=$best run92=$best92 '
        'strong1=$hasFullStrongLine maxGap=$maxGap/${xs.length} split=$split');
    return split;
  }

  /// 将网格框向色块实际边缘微调收缩，去掉四周残留的白缝/卡片底色，
  /// 避免网格轻微偏移时把隔壁列或表头文字带进裁剪框。
  _Rect _refineBox(
    Uint8List rgba, {
    required int width,
    required int height,
    required double left,
    required double top,
    required double right,
    required double bottom,
    required _Mode block,
    required _Mode bg,
  }) {
    final w = right - left;
    final h = bottom - top;
    if (w < 16 || h < 16) return _Rect(left, top, right, bottom);

    final blockLum = block.r * 0.299 + block.g * 0.587 + block.b * 0.114;
    final bgLum = bg.r * 0.299 + bg.g * 0.587 + bg.b * 0.114;

    bool isBgPixel(int x, int y) {
      final i = (y * width + x) * 4;
      if (i + 2 >= rgba.length) return true;
      final r = rgba[i];
      final g = rgba[i + 1];
      final b = rgba[i + 2];
      final dBg = (r - bg.r).abs() + (g - bg.g).abs() + (b - bg.b).abs();
      final dBlk = (r - block.r).abs() + (g - block.g).abs() + (b - block.b).abs();
      if (dBg < dBlk && dBg < 45) return true;
      final lum = r * 0.299 + g * 0.587 + b * 0.114;
      if (bgLum > blockLum + 18 && lum > (blockLum + bgLum) / 2 && dBg < 60) {
        return true;
      }
      return false;
    }

    var l = left.round().clamp(0, width - 1);
    var r = right.round().clamp(0, width - 1);
    var t = top.round().clamp(0, height - 1);
    var b = bottom.round().clamp(0, height - 1);

    final maxTrimX = math.min(10, (w * 0.15).round());
    final maxTrimY = math.min(10, (h * 0.15).round());

    bool colIsBg(int x) {
      var bgCnt = 0;
      var tot = 0;
      final stepY = math.max(1, (b - t) ~/ 12);
      for (var y = t + 2; y <= b - 2; y += stepY) {
        tot++;
        if (isBgPixel(x, y)) bgCnt++;
      }
      return tot > 0 && bgCnt >= (tot * 0.8).ceil();
    }

    bool rowIsBg(int y) {
      var bgCnt = 0;
      var tot = 0;
      final stepX = math.max(1, (r - l) ~/ 10);
      for (var x = l + 2; x <= r - 2; x += stepX) {
        tot++;
        if (isBgPixel(x, y)) bgCnt++;
      }
      return tot > 0 && bgCnt >= (tot * 0.8).ceil();
    }

    for (var k = 0; k < maxTrimX && r - l > 12; k++) {
      if (colIsBg(l)) {
        l++;
      } else {
        break;
      }
    }
    for (var k = 0; k < maxTrimX && r - l > 12; k++) {
      if (colIsBg(r)) {
        r--;
      } else {
        break;
      }
    }
    for (var k = 0; k < maxTrimY && b - t > 12; k++) {
      if (rowIsBg(t)) {
        t++;
      } else {
        break;
      }
    }
    for (var k = 0; k < maxTrimY && b - t > 12; k++) {
      if (rowIsBg(b)) {
        b--;
      } else {
        break;
      }
    }

    return _Rect(l.toDouble(), t.toDouble(), r.toDouble(), b.toDouble());
  }
}

class _Mode {
  const _Mode(this.key, this.r, this.g, this.b, this.coverage);

  final int key;
  final int r;
  final int g;
  final int b;
  final double coverage;
}

class _Rect {
  const _Rect(this.left, this.top, this.right, this.bottom);
  final double left;
  final double top;
  final double right;
  final double bottom;
}

class _Mean {
  const _Mean(this.r, this.g, this.b);
  final double r;
  final double g;
  final double b;
}
