import 'dart:math' as math;

/// OCR 出来的一个词/一行文字，坐标是原图像素。
class OcrWord {
  const OcrWord(this.text, this.left, this.top, this.right, this.bottom);

  final String text;
  final double left;
  final double top;
  final double right;
  final double bottom;

  double get centerX => (left + right) / 2;
  double get centerY => (top + bottom) / 2;
  double get width => right - left;
  double get height => bottom - top;

  @override
  String toString() => '$text@($left,$top,$right,$bottom)';
}

/// 一周里的一列（周一…周日）。
class GridColumn {
  const GridColumn({required this.weekday, required this.left, required this.right});

  /// ISO：1 = 周一 … 7 = 周日
  final int weekday;
  final double left;
  final double right;

  double get center => (left + right) / 2;
}

/// 课表里的一节课（按左侧序号 1…N 排）。
class GridRow {
  const GridRow({required this.index, required this.center, required this.top, required this.bottom});

  /// 左侧写的节次：1、2、3…
  final int index;
  final double center;
  final double top;
  final double bottom;
}

/// 从整图 OCR 结果里推断课表网格。
///
/// 只做几何：列靠表头的「周一…周日」，行靠左侧的节次数字。
/// 有了网格，后面就可以按列切片单独识别，避免 ML Kit 把相邻两列的
/// 文字并成一行（整图识别时这是常态）。
class GridGeometry {
  const GridGeometry({
    required this.columns,
    required this.rows,
    required this.imageWidth,
    required this.imageHeight,
    required this.headerBottom,
  });

  final List<GridColumn> columns;
  final List<GridRow> rows;
  final double imageWidth;
  final double imageHeight;

  /// 表头底边：网上方是星期标题，下面才是课程块。
  final double headerBottom;

  bool get isValid => columns.length >= 3 && rows.length >= 3;

  GridColumn? columnAt(double x) {
    for (final c in columns) {
      if (x >= c.left - 2 && x <= c.right + 2) return c;
    }
    return null;
  }

  GridRow? rowAt(double y) {
    for (final r in rows) {
      if (y >= r.top && y <= r.bottom) return r;
    }
    return null;
  }

  /// 从整图 OCR 的词里找网格。找不到就返回 null（交给调用方提示用户手动录入）。
  static GridGeometry? detect(
    List<OcrWord> words, {
    required double imageWidth,
    required double imageHeight,
  }) {
    final weekdayName = <String, int>{
      '周一': 1, '周二': 2, '周三': 3, '周四': 4,
      '周五': 5, '周六': 6, '周日': 7, '周天': 7,
    };

    // 表头：文字是「周一」这种，且在画面上半部分
    final header = <int, double>{};
    for (final w in words) {
      final t = w.text.replaceAll(RegExp(r'[\s|丨]'), '');
      final weekday = weekdayName[t];
      if (weekday == null) continue;
      if (w.centerY > imageHeight * 0.45) continue;
      header.putIfAbsent(weekday, () => w.centerX);
    }
    if (header.length < 3) return null;

    final headerBottom = words
        .where((w) => weekdayName[normalize(w.text)] != null)
        .fold<double>(0, (m, w) => math.max(m, w.bottom));

    // 节次：左侧竖排的纯数字
    final byIndex = <int, double>{};
    for (final w in words) {
      final t = w.text.trim();
      if (w.left > imageWidth * 0.16) continue;
      final n = int.tryParse(t);
      if (n == null || n < 1 || n > 14) continue;
      if (w.height > imageHeight * 0.05) continue;
      byIndex.putIfAbsent(n, () => w.centerY);
    }
    if (byIndex.length < 3) return null;

    // 补齐缺失的节次（OCR 常常漏掉 4、8 这种）：按已知节次的间距插值
    final known = byIndex.keys.toList()..sort();
    final rowCenters = <int, double>{...byIndex};
    final spacing = _medianSpacing(known, byIndex);
    if (spacing <= 0) return null;
    for (var i = known.first; i <= known.last; i++) {
      rowCenters.putIfAbsent(i, () => byIndex[known.first]! + (i - known.first) * spacing);
    }
    final indices = rowCenters.keys.toList()..sort();

    final rowList = <GridRow>[];
    for (var i = 0; i < indices.length; i++) {
      final idx = indices[i];
      final center = rowCenters[idx]!;
      final top = i == 0
          ? center - spacing / 2
          : (rowCenters[indices[i - 1]]! + center) / 2;
      final bottom = i == indices.length - 1
          ? math.min(imageHeight, center + spacing / 2)
          : (center + rowCenters[indices[i + 1]]!) / 2;
      rowList.add(GridRow(index: idx, center: center, top: top, bottom: bottom));
    }

    // 列：表头中心之间取中点为界
    final weekdays = header.keys.toList()..sort();
    final colSpacing = _medianSpacing(weekdays, header);
    if (colSpacing <= 0) return null;
    final colList = <GridColumn>[];
    for (var i = 0; i < weekdays.length; i++) {
      final wd = weekdays[i];
      final center = header[wd]!;
      final left = i == 0 ? center - colSpacing / 2 : (header[weekdays[i - 1]]! + center) / 2;
      final right = i == weekdays.length - 1
          ? math.min(imageWidth, center + colSpacing / 2)
          : (center + header[weekdays[i + 1]]!) / 2;
      colList.add(GridColumn(weekday: wd, left: left.clamp(0, imageWidth).toDouble(), right: right.clamp(0, imageWidth).toDouble()));
    }

    final geo = GridGeometry(
      columns: colList,
      rows: rowList,
      imageWidth: imageWidth,
      imageHeight: imageHeight,
      headerBottom: math.max(headerBottom + 8, rowList.first.top),
    );
    return geo.isValid ? geo : null;
  }

  static String normalize(String s) => s.replaceAll(RegExp(r'[\s|丨]'), '');

  static double _medianSpacing(List<int> keys, Map<int, double> values) {
    if (keys.length < 2) return 0;
    final gaps = <double>[];
    for (var i = 1; i < keys.length; i++) {
      gaps.add((values[keys[i]]! - values[keys[i - 1]]!).abs() / (keys[i] - keys[i - 1]));
    }
    gaps.sort();
    return gaps[gaps.length ~/ 2];
  }
}
