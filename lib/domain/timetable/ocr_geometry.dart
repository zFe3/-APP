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
    this.inferred = false,
  });

  final List<GridColumn> columns;
  final List<GridRow> rows;
  final double imageWidth;
  final double imageHeight;

  /// 列是从色块推出来的（图里没有「周一…周日」表头）。
  final bool inferred;

  /// 表头底边：网上方是星期标题，下面才是课程块。
  final double headerBottom;

  bool get isValid => columns.length >= 3 && rows.length >= 3;

  /// 列是「推」出来的：图里没有星期表头，靠色块位置推的七列。
  bool get inferredColumns => inferred;

  GridGeometry withColumns(List<GridColumn> cols) => GridGeometry(
        columns: cols,
        rows: rows,
        imageWidth: imageWidth,
        imageHeight: imageHeight,
        headerBottom: headerBottom,
        inferred: inferred,
      );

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
    List<String>? debug,
  }) {
    // 表头：优先「周一」这种；没有就靠「单字星期 + 日期数字」推列心。
    final header = <int, double>{};
    var headerBottom = 0.0;
    for (final w in words) {
      final weekday = _weekdayName[normalize(w.text)];
      if (weekday == null) continue;
      if (w.centerY > imageHeight * 0.45) continue;
      header.putIfAbsent(weekday, () => w.centerX);
      headerBottom = math.max(headerBottom, w.bottom);
    }
    var order = _mondayFirst;
    if (header.length < 3) {
      header.clear();
      headerBottom = 0;
      final found = _markersAsHeader(words, imageWidth, imageHeight, debug);
      if (found != null) {
        header.addAll(found.header);
        order = found.order;
        headerBottom = found.bottom;
      }
    }
    // 节次：左侧竖排的纯数字。课内文字里的数字（如「1@N104」的 4）也会
    // 落在图片左 20% 内（n09），直接全收进来会把一节课切成好几行、把
    // 上下两门课并成一块。先按横坐标把候选词聚成竖列，只取成员最多的
    // 那一列——真正的节次栏是一整列上下对齐的数字。
    final candidates = <(int, OcrWord)>[];
    for (final w in words) {
      if (w.left > imageWidth * 0.20) continue;
      final n = _periodNo(w.text);
      if (n == null || n < 1 || n > 20) continue;
      if (w.height > imageHeight * 0.05) continue;
      candidates.add((n, w));
    }
    final byIndex = <int, double>{};
    if (candidates.isNotEmpty) {
      candidates.sort((a, b) => a.$2.centerX.compareTo(b.$2.centerX));
      final clusterTol = math.max(20.0, imageWidth * 0.02);
      final clusters = <List<(int, OcrWord)>>[];
      for (final c in candidates) {
        if (clusters.isNotEmpty &&
            (c.$2.centerX - clusters.last.last.$2.centerX).abs() <= clusterTol) {
          clusters.last.add(c);
        } else {
          clusters.add([c]);
        }
      }
      var bestCluster = clusters.first;
      for (final cluster in clusters) {
        if (cluster.length > bestCluster.length) bestCluster = cluster;
      }
      for (final c in bestCluster) {
        byIndex.putIfAbsent(c.$1, () => c.$2.centerY);
      }
    }
    if (byIndex.length < 3) {
      debug?.add('grid=null 节次太少 byIndex=$byIndex');
      return null;
    }

    // 行：只要「y 方向上有几行」，不依赖印出来的数字顺序。
    // 有的课表把下午第一节印成 15、有的把「11 月」认成节次 11，
    // 所以先按 y 排队，再只在相邻数字差 2~3 时补一行（漏认）。
    final pairs = byIndex.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
    final centers = <double>[];
    for (var i = 0; i < pairs.length; i++) {
      final y = pairs[i].value;
      if (i > 0) {
        final gap = pairs[i].key - pairs[i - 1].key;
        final prevY = pairs[i - 1].value;
        if (gap > 1 && gap <= 3 && y - prevY > 20) {
          final step = (y - prevY) / gap;
          for (var k = 1; k < gap; k++) {
            centers.add(prevY + step * k);
          }
        }
      }
      centers.add(y);
    }
    if (centers.length < 3) {
      debug?.add('grid=null 行太少 centers=$centers');
      return null;
    }
    // 行高取相邻差的中位数：首尾可能夹着「11 月」这种被误认成节次的词，
    // 用平均值会被它拉歪。
    final diffs = <double>[];
    for (var i = 1; i < centers.length; i++) {
      final d = centers[i] - centers[i - 1];
      if (d > 20) diffs.add(d);
    }
    if (diffs.isEmpty) {
      debug?.add('grid=null 行距为 0 centers=$centers');
      return null;
    }
    diffs.sort();
    final spacing = diffs[diffs.length ~/ 2];
    // 有的课表节次数字认不全（t8 的 6/7/8/9 全漏了，5 之后直接跳到 10）。
    // 只要「距离 ÷ 行距」是整数、且除出来的步长仍接近行距，就按行距把中间的行补回来。
    // 补出来的行只是位置，编号后面统一按 y 顺序重排，所以即使印错了也不会串位。
    final filled = <double>[];
    for (var i = 0; i < centers.length; i++) {
      if (i > 0) {
        final y = centers[i];
        final prevY = centers[i - 1];
        final ratio = ((y - prevY) / spacing).round();
        if (ratio >= 2 && ratio <= 12) {
          final step = (y - prevY) / ratio;
          if ((step - spacing).abs() <= spacing * 0.25) {
            for (var k = 1; k < ratio; k++) {
              filled.add(prevY + step * k);
            }
          }
        }
      }
      filled.add(centers[i]);
    }
    if (filled.length != centers.length) {
      debug?.add('rows-filled ${centers.length} → ${filled.length} spacing=${spacing.toInt()}');
      centers
        ..clear()
        ..addAll(filled);
    }
    // 表头这一行里偶尔有「11 月」「30」这种被当成节次的数字：它和星期
    // 标题同一高度，不算行。留着会让整张表从这一行开始整体串位一格。
    final cutoff = headerBottom;
    centers.removeWhere((c) => c < cutoff);
    if (centers.length < 3) {
      debug?.add('grid=null 有效行太少 centers=$centers cutoff=$cutoff');
      return null;
    }
    // 左栏印了「上课 / 下课」两个时间的课表（t4/t5 那种），行数只能从时间算：
    // 有的课表把第 11 节印成 15、有的漏印某几节，光靠数字会少算好几行。
    // 时间没有「行内小间距」的课表（t1/t2/t3 只印上课时间）走上面的数字方案。
    final timeCenters = _timeRows(words, imageWidth, imageHeight, headerBottom);
    if (timeCenters != null && timeCenters.length >= 4) {
      centers
        ..clear()
        ..addAll(timeCenters);
      debug?.add('rows-from-times n=${timeCenters.length}');
    }
    final sorted = centers.toList()..sort();
    // 行高用最终这组行心重算：换过来源（数字 → 时间）后旧的 spacing 会偏
    final finalDiffs = <double>[];
    for (var i = 1; i < sorted.length; i++) {
      final d = sorted[i] - sorted[i - 1];
      if (d > 20) finalDiffs.add(d);
    }
    var useSpacing = spacing;
    if (finalDiffs.isNotEmpty) {
      finalDiffs.sort();
      useSpacing = finalDiffs[finalDiffs.length ~/ 2];
    }
    final rowList = <GridRow>[];
    for (var i = 0; i < sorted.length; i++) {
      final center = sorted[i];
      final top = i == 0 ? center - useSpacing / 2 : (sorted[i - 1] + center) / 2;
      final bottom = i == sorted.length - 1
          ? math.min(imageHeight, center + useSpacing / 2)
          : (center + sorted[i + 1]) / 2;
      rowList.add(GridRow(index: i + 1, center: center, top: top, bottom: bottom));
    }

    // 列：有表头就按表头，没有就按七等分推一版（调用方还会用色块再校正）
    List<GridColumn> colList;
    var inferred = false;
    if (header.length >= 3) {
      // 按 x 排，不能按「周几」排：有的课表把周日放在最左边（日 一 二 … 六）
      final entries = header.entries.toList()
        ..sort((a, b) => a.value.compareTo(b.value));
      final colSpacing = _medianXSpacing(entries);
      if (colSpacing <= 0) {
        debug?.add('grid=null 列距为 0 header=$header');
        return null;
      }
      final cols = <({int weekday, double center})>[
        for (final e in entries) (weekday: e.key, center: e.value),
      ];
      // 最右/最左一列可能被裁掉或认丢了，沿这张表自己的顺序补齐
      while (cols.length < 7) {
        final lastIdx = order.indexOf(cols.last.weekday);
        final firstIdx = order.indexOf(cols.first.weekday);
        final rightCand = cols.last.center + colSpacing;
        final leftCand = cols.first.center - colSpacing;
        final canRight = lastIdx >= 0 &&
            lastIdx + 1 < order.length &&
            rightCand - colSpacing / 2 < imageWidth - 4;
        final canLeft =
            firstIdx > 0 && leftCand + colSpacing / 2 > 4;
        if (canRight) {
          final wd = order[lastIdx + 1];
          if (cols.any((c) => c.weekday == wd)) break;
          cols.add((weekday: wd, center: rightCand));
        } else if (canLeft) {
          final wd = order[firstIdx - 1];
          if (cols.any((c) => c.weekday == wd)) break;
          cols.insert(0, (weekday: wd, center: leftCand));
        } else {
          break;
        }
      }
      colList = [];
      for (var i = 0; i < cols.length; i++) {
        final center = cols[i].center;
        final left = i == 0 ? center - colSpacing / 2 : (cols[i - 1].center + center) / 2;
        final right = i == cols.length - 1
            ? math.min(imageWidth, center + colSpacing / 2)
            : (center + cols[i + 1].center) / 2;
        colList.add(GridColumn(
            weekday: cols[i].weekday,
            left: left.clamp(0, imageWidth).toDouble(),
            right: right.clamp(0, imageWidth).toDouble()));
      }
      debug?.add('cols-x n=${cols.length} spacing=${colSpacing.toStringAsFixed(1)} '
          'order=${cols.map((c) => c.weekday).toList()}');
    } else {
      inferred = true;
      final left0 = imageWidth * 0.08;
      final usable = imageWidth * 0.90;
      final w = usable / 7;
      colList = [
        for (var i = 0; i < 7; i++)
          GridColumn(weekday: i + 1, left: left0 + i * w, right: left0 + (i + 1) * w),
      ];
    }

    final geo = GridGeometry(
      columns: colList,
      rows: rowList,
      imageWidth: imageWidth,
      imageHeight: imageHeight,
      headerBottom: math.max(headerBottom + 8, rowList.first.top),
      inferred: inferred,
    );
    if (!geo.isValid) {
      debug?.add('grid=null 网格不合法 cols=${colList.length} rows=${rowList.length}');
      return null;
    }
    return geo;
  }

  static String normalize(String s) => s.replaceAll(RegExp(r'[\s|丨]'), '');

  /// 左侧节次标签认成节次号。
  ///
  /// 只有两种写法算：裸数字（`1`）和「第N节」（n03 的教务系统就这么印，
  /// 之前 `int.tryParse` 只认裸数字，整张图直接 grid=null）。
  /// 别的写法一律不认——放宽成「文本里含数字」会让「11 月上旬」这种
  /// 也被当成节次。
  static int? _periodNo(String raw) {
    final t = normalize(raw);
    final plain = int.tryParse(t);
    if (plain != null) return plain;
    final m = RegExp(r'^第(\d{1,2})节$').firstMatch(t);
    return m == null ? null : int.tryParse(m.group(1)!);
  }

  static const Map<String, int> _weekdayName = {
    '周一': 1, '周二': 2, '周三': 3, '周四': 4,
    '周五': 5, '周六': 6, '周日': 7, '周天': 7,
  };

  /// 有的课表表头只印一个字：日 一 二 三 四 五 六。
  ///
  /// 「一」只有一横，OCR 常把它认成破折号（n05 就认成 `—`，框高 31px，
  /// 旁边的二三四五六都是 48–56px）。这类表头的破折号不可能是别的意思，
  /// 所以把破折号也算成周一，否则最左一列会整列丢掉、后面全部串位。
  static const Map<String, int> _singleDay = {
    '日': 7, '天': 7, '一': 1, '—': 1, '–': 1, '－': 1, '-': 1,
    '二': 2, '三': 3, '四': 4, '五': 5, '六': 6,
  };

  static const List<int> _mondayFirst = [1, 2, 3, 4, 5, 6, 7];
  static const List<int> _sundayFirst = [7, 1, 2, 3, 4, 5, 6];

  /// 用「单字星期 + 日期数字」拼出列心。
  ///
  /// 这类课表（另一款教务 App）表头是「日 一 二 三 四 五 六」加上每个格子
  /// 上方的日期数字，OCR 常常只认出一半的字，但**两者是同一列对齐的**，
  /// 合起来就够定位七列了。列的顺序可能是周一在前，也可能周日在前，
  /// 所以按认出来的星期字反推这一周的排列顺序。
  static ({Map<int, double> header, List<int> order, double bottom})? _markersAsHeader(
    List<OcrWord> words,
    double imageWidth,
    double imageHeight,
    List<String>? debug,
  ) {
    // 1) 单字星期。正文里也有「一」「日」，所以只在上部找，并要求它们
    //    落在同一条横线上（成员最多的那一排）。
    final labels = <OcrWord>[];
    for (final w in words) {
      if (w.centerY > imageHeight * 0.30) continue;
      if (!_singleDay.containsKey(normalize(w.text))) continue;
      if (w.height < 14 || w.height > imageHeight * 0.05) continue;
      labels.add(w);
    }
    var bandY = <double>[];
    var bandBottom = 0.0;
    if (labels.isNotEmpty) {
      labels.sort((a, b) => a.centerY.compareTo(b.centerY));
      var bestCount = 0;
      var i = 0;
      while (i < labels.length) {
        final band = <OcrWord>[labels[i]];
        var j = i + 1;
        while (j < labels.length && (labels[j].centerY - band.first.centerY).abs() < 22) {
          band.add(labels[j]);
          j++;
        }
        if (band.length > bestCount) {
          bestCount = band.length;
          bandY = band.map((w) => w.centerY).toList();
          bandBottom = band.fold<double>(0, (m, w) => math.max(m, w.bottom));
        }
        i = j;
      }
    }

    // 2) 日期数字（表头那排）。必须排除左侧节次栏——那里的 1、2、3 也是数字。
    final nums = <OcrWord>[];
    for (final w in words) {
      // 左侧节次栏里的 1、2、3 也是数字，必须排除。但一旦已经认出星期字行
      // （bandY 非空），日期只会出现在那一行里，左边的「7」也是合法日期——
      // n10 最左的「7」在 x=174（图宽 1280 的 13.6%），用 14% 的栏宽会被
      // 当成节次栏丢掉，结果最左一列向前挪一格、整周错位。
      final railCut = bandY.isEmpty ? 0.14 : 0.05;
      if (w.left < imageWidth * railCut) continue;
      final n = int.tryParse(normalize(w.text));
      if (n == null || n < 1 || n > 31) continue;
      if (w.height > imageHeight * 0.03) continue;
      if (bandY.isNotEmpty) {
        if ((w.centerY - bandY.first).abs() > imageHeight * 0.035) continue;
      } else if (w.centerY > imageHeight * 0.30) {
        continue;
      }
      nums.add(w);
    }
    // 没有星期字时，从数字里自己找「同一排、间距均匀」的日期行
    if (bandY.isEmpty) {
      nums.sort((a, b) => a.centerY.compareTo(b.centerY));
      var bestLen = 0;
      var i = 0;
      while (i < nums.length) {
        final band = <OcrWord>[nums[i]];
        var j = i + 1;
        while (j < nums.length && (nums[j].centerY - band.first.centerY).abs() < 20) {
          band.add(nums[j]);
          j++;
        }
        if (band.length >= 5 && band.length > bestLen) {
          bestLen = band.length;
          bandY = band.map((w) => w.centerY).toList();
          bandBottom = band.fold<double>(0, (m, w) => math.max(m, w.bottom));
        }
        i = j;
      }
      nums.removeWhere((w) => bandY.isEmpty || (w.centerY - bandY.first).abs() > 20);
    }
    if (bandY.isEmpty) return null;

    final marks = <({double x, int? weekday})>[
      for (final w in nums) (x: w.centerX, weekday: null),
      for (final w in labels)
        if ((w.centerY - bandY.first).abs() < 22) (x: w.centerX, weekday: _singleDay[normalize(w.text)]),
    ];
    if (marks.length < 5) return null;
    marks.sort((a, b) => a.x.compareTo(b.x));

    // 3) 列距：相邻标记差里挑一个「其他差都是它的整数倍」的基准值。
    //    只认出几列时差会翻倍（160、320、480），直接取中位数会算成两倍列距。
    final diffs = <double>[];
    for (var i = 1; i < marks.length; i++) {
      final d = marks[i].x - marks[i - 1].x;
      if (d >= 40) diffs.add(d);
    }
    if (diffs.isEmpty) return null;
    diffs.sort();
    double pitch = 0;
    for (final cand in diffs) {
      var ok = true;
      for (final d in diffs) {
        final k = (d / cand).roundToDouble();
        if (k < 1 || (d - k * cand).abs() > cand * 0.25) ok = false;
      }
      if (ok) {
        pitch = cand;
        break;
      }
    }
    if (pitch < imageWidth * 0.06) return null;

    // 4) 以最左边的标记为 0，把 x 对到 0..6 的整数格上
    final x0 = marks.first.x;
    final byK = <int, int?>{};
    for (final m in marks) {
      final k = ((m.x - x0) / pitch).round();
      if (k < 0 || k > 6) continue;
      if (m.weekday != null || !byK.containsKey(k)) {
        if (byK[k] == null) byK[k] = m.weekday;
      }
    }
    if (byK.length < 4) return null;

    // 5) 认出来的星期字反推「这一周从左到右的顺序」
    //
    // 最左边那一列必须是周一或周日。少了最左一列的图标（n05 的「一」没认出来）
    // 如果允许任意旋转，整体右移一格也能自洽，就会把周二的课算成周一——
    // n05/n10 的「整周 +1」就是这么来的。
    List<int>? order;
    for (final candidate in const [_sundayFirst, _mondayFirst]) {
      var ok = true;
      for (final e in byK.entries) {
        final wd = e.value;
        if (wd == null) continue;
        if (candidate[e.key % 7] != wd) ok = false;
      }
      if (ok) {
        order = candidate;
        break;
      }
    }
    order ??= _mondayFirst;

    // 6) 已知的整格 + 反推出来的整格一起当列心
    final header = <int, double>{};
    for (var k = 0; k <= 6; k++) {
      final center = x0 + k * pitch;
      // 末列的列心贴到右边界也要收：n05 的最右「日」在 1190、图宽 1206，
      // 用 1/4 列距当余量会把整列丢掉。
      if (center - pitch * 0.5 > imageWidth) break;
      final wd = order[k % 7];
      header.putIfAbsent(wd, () => center);
    }
    debug?.add('header-marks k=${byK.keys.toList()} pitch=${pitch.toStringAsFixed(1)} '
        'order=${order.join()} days=${header.keys.toList()..sort()} bottom=${bandBottom.toInt()}');
    return (header: header, order: order, bottom: bandBottom);
  }

  static final RegExp _timeWord = RegExp(r'^([01]?\d|2[0-3])[:：]([0-5]\d)$');

  /// 从左侧一列时间推「有几行」。
  ///
  /// 有的课表每格印**两个**时间（上课 / 下课），同一格的两个时间纵向挨得
  /// 很近，隔行的间距是它的两三倍。所以先把所有时间按 y 排队，再用
  /// 「间距里的最大跳变」当中位数阈值，把挨得近的并成一格。
  /// 找不到这种「行内小间距」就返回 null，交给数字方案（一张图一行只印
  /// 一个时间时，两行之间的间距是均匀的，没有跳变）。
  static List<double>? _timeRows(
    List<OcrWord> words,
    double imageWidth,
    double imageHeight,
    double headerBottom,
  ) {
    final ys = <double>[];
    for (final w in words) {
      if (w.left > imageWidth * 0.25) continue;
      if (w.centerY < math.max(headerBottom, imageHeight * 0.10)) continue;
      if (w.height > imageHeight * 0.06) continue;
      if (!_timeWord.hasMatch(w.text.trim())) continue;
      ys.add(w.centerY);
    }
    if (ys.length < 6) return null;
    ys.sort();
    final uniq = <double>[];
    for (final y in ys) {
      if (uniq.isEmpty || (y - uniq.last).abs() > 14) uniq.add(y);
    }
    if (uniq.length < 6) return null;
    final gaps = <double>[];
    for (var i = 1; i < uniq.length; i++) {
      gaps.add(uniq[i] - uniq[i - 1]);
    }
    final sortedGaps = gaps.toList()..sort();
    var threshold = sortedGaps.first * 1.6;
    var bestRatio = 1.0;
    for (var i = 1; i < sortedGaps.length; i++) {
      if (sortedGaps[i - 1] <= 0) continue;
      final r = sortedGaps[i] / sortedGaps[i - 1];
      if (r > bestRatio) {
        bestRatio = r;
        threshold = (sortedGaps[i - 1] + sortedGaps[i]) / 2;
      }
    }
    if (bestRatio < 1.6) return null;
    final centers = <double>[];
    var start = uniq.first;
    var end = uniq.first;
    for (var i = 1; i < uniq.length; i++) {
      if (uniq[i] - end < threshold) {
        end = uniq[i];
      } else {
        centers.add((start + end) / 2);
        start = uniq[i];
        end = uniq[i];
      }
    }
    centers.add((start + end) / 2);
    return centers;
  }

  /// 表头沿 x 排好后，相邻两个表头的中心距中位数（列距）。
  static double _medianXSpacing(List<MapEntry<int, double>> entries) {
    if (entries.length < 2) return 0;
    final gaps = <double>[];
    for (var i = 1; i < entries.length; i++) {
      final d = entries[i].value - entries[i - 1].value;
      if (d > 1) gaps.add(d);
    }
    if (gaps.isEmpty) return 0;
    gaps.sort();
    return gaps[gaps.length ~/ 2];
  }
}
