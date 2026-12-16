import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'cell_segmenter.dart';
import 'column_detect.dart';
import 'course_merger.dart';
import 'course_parser.dart';
import 'ocr_engine.dart';
import 'ocr_geometry.dart';
import 'period_times.dart';

/// 一次识别的结果：课表 + 诊断信息（给「识别不准」的排查用）。
class TimetableScan {
  const TimetableScan({
    required this.courses,
    required this.gridFound,
    required this.cellsFound,
    this.inferredColumns = false,
    this.periods = const [],
    this.debugLines = const [],
    this.words = const [],
  });

  final List<ParsedCourse> courses;
  final bool gridFound;
  final int cellsFound;

  /// 图左侧写的作息（第几节几点到几点）；空表示这张图没写时间。
  final List<PeriodTime> periods;

  /// 图里没有星期表头，周几是按课程块横坐标推出来的。
  /// 校对页要提示用户核对「星期」这一列。
  final bool inferredColumns;
  final List<String> debugLines;

  /// 整图 OCR 出来的词（调试用，最多 120 条）
  final List<String> words;
}

/// 课表截图 → 课程列表（离线 PaddleOCR PP-OCRv6）。
///
/// 三步：
/// 1. 整图 OCR 一次，定网格（星期标题、左侧节次）和作息时间；
/// 2. 按底色与分隔缝切出每个课程块，并微调贴合色块边界；
/// 3. 每个块单独裁剪、高质量放大并做连续灰度对比度拉伸后再 OCR 一次，
///    块里只剩这门课的文字，避免跨列串行与白字彩底漏字。
class TimetableImporter {
  TimetableImporter({OcrEngine? engine}) : _engine = engine ?? PaddleOcrEngine();

  /// 进程内共享的实例：模型加载一次（真机实测约 0.85 秒），连续导入复用同一个
  /// 引擎，不再每张图重新 init。退出时释放方案见 R4 交付（本轮不做退界释放）。
  static final TimetableImporter shared = TimetableImporter();

  final OcrEngine _engine;
  final CellSegmenter _segmenter = const CellSegmenter();
  final CourseTextParser _parser = const CourseTextParser();

  /// 识别一条图要跑十几秒到几十秒（引擎初始化就要加载 31 MB 模型），
  /// 中间没有任何反馈时用户会以为卡死，所以每一步都往外报一句人话。
  ///
  /// `done / total` 只在逐块识别阶段有意义，其余阶段传 0。
  Future<TimetableScan> scan(
    Uint8List imageBytes, {
    void Function(String stage, int done, int total)? onProgress,
  }) async {
    onProgress?.call('正在准备识别引擎', 0, 0);
    final image = await decodeImage(imageBytes);
    final dir = await Directory.systemTemp.createTemp('tt_ocr');
    try {
      final width = image.width;
      final height = image.height;
      final rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (rgba == null) {
        return const TimetableScan(courses: [], gridFound: false, cellsFound: 0);
      }

      final fullPath = '${dir.path}/full.png';
      await File(fullPath).writeAsBytes(await encodePng(image));
      final words = await _engine.recognize(fullPath);
      onProgress?.call('正在找课表格子', 0, 0);
      final reasons = <String>[];

      final grid = GridGeometry.detect(
        words,
        imageWidth: width.toDouble(),
        imageHeight: height.toDouble(),
        debug: reasons,
      );
      if (grid == null) {
        return TimetableScan(
          courses: const [],
          gridFound: false,
          cellsFound: 0,
          debugLines: reasons.isEmpty ? ['grid=null 原因未知'] : reasons,
          words: words
              .map((w) => '${w.text}@${w.left.toInt()},${w.top.toInt()}'
                  '-${w.right.toInt()},${w.bottom.toInt()}')
              .take(40)
              .toList(),
        );
      }

      // 没有星期表头时，用彩色课程块的横坐标把七列重新校一次
      final courses = <ParsedCourse>[];
      final debug = <String>[];
      var layout = grid;
      if (grid.inferredColumns) {
        final cols = columnsFromBlocks(
          rgba.buffer.asUint8List(),
          width: width,
          height: height,
          rows: grid.rows,
          debug: debug,
        );
        if (cols != null) layout = grid.withColumns(cols);
      }
      debug.insert(
        0,
        'grid cols=${layout.columns.map((c) => '${c.weekday}@${c.left.toInt()}-${c.right.toInt()}').join(",")} '
        'rows=${layout.rows.map((r) => r.index).join(",")} '
        'inferred=${layout.inferredColumns} '
        'rowsY=${layout.rows.map((r) => '${r.index}:${r.top.toInt()}-${r.bottom.toInt()}').join(" ")}',
      );
      final cells = _segmenter.detect(
        rgba.buffer.asUint8List(),
        width: width,
        height: height,
        grid: layout,
        debug: debug,
      );
      final times = detectPeriodTimes(words, layout);
      debug.add('cells=${cells.length} periods=${times.length}');
      for (var i = 0; i < cells.length; i++) {
        final cell = cells[i];
        onProgress?.call('正在读第 ${i + 1}/${cells.length} 块', i + 1, cells.length);
        final png = await cropToPng(image, cell.left, cell.top, cell.right, cell.bottom);
        if (png == null) continue;
        final path = '${dir.path}/c$i.png';
        await File(path).writeAsBytes(png);
        final cellWords = await _engine.recognize(path);
        final lines = OcrEngine.sortLines(cellWords);

        final span = spanFor(cell.weekday, cell.rowFrom, cell.rowTo, times);
        if (span == null) continue;
        var course = _parser.parse(
          weekday: cell.weekday,
          startMin: span.startMin,
          endMin: span.endMin,
          lines: lines,
        );
        // 识别偶尔会把块里的课名整行漏掉（同一张图跑两次结果可能不同），
        // 这时整门课会凭空消失——漏课比错字严重得多，所以换一个放大倍数再认一次。
        if (course == null || course.title.trim().isEmpty) {
          final retry = await cropToPng(
            image,
            cell.left,
            cell.top,
            cell.right,
            cell.bottom,
            scale: 4,
          );
          if (retry != null) {
            final retryPath = '${dir.path}/c${i}_retry.png';
            await File(retryPath).writeAsBytes(retry);
            final retryCourse = _parser.parse(
              weekday: cell.weekday,
              startMin: span.startMin,
              endMin: span.endMin,
              lines: OcrEngine.sortLines(await _engine.recognize(retryPath)),
            );
            if (retryCourse != null && retryCourse.title.trim().isNotEmpty) {
              course = retryCourse;
              debug.add('wd=${cell.weekday} rows=${cell.rowFrom}-${cell.rowTo} 重认一次救回课名');
            }
          }
        }
        if (course == null) continue;
        courses.add(course);
        debug.add('wd=${cell.weekday} rows=${cell.rowFrom}-${cell.rowTo} '
            'raw=${lines.join("/")} → «${course.title}» @${course.location}');
      }

      onProgress?.call('正在整理课程', 0, 0);
      final merged = CourseTextParser.merge(courses);
      final unified = const CourseMerger().unify(merged, debug: debug);
      debug.add('courses=${merged.length} → ${unified.length}');
      final cleaned = finalizeCourses(merged, unified);

      return TimetableScan(
        courses: cleaned,
        gridFound: true,
        cellsFound: cells.length,
        inferredColumns: layout.inferredColumns,
        periods: times,
        debugLines: debug,
        words: words
            .map((w) => '${w.text}@${w.left.toInt()},${w.top.toInt()}'
                '-${w.right.toInt()},${w.bottom.toInt()}')
            .take(400)
            .toList(),
      );
    } finally {
      image.dispose();
      try {
        await dir.delete(recursive: true);
      } catch (_) {
        // 临时目录清不掉不影响结果
      }
    }
  }

  Future<void> dispose() async => _engine.dispose();

  static Future<ui.Image> decodeImage(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  /// 裁剪单个课程块并预处理为适合 PaddleOCR 识别的 PNG：
  ///
  /// 1. **先高质量放大**：根据块宽度自适应放大 2x~4x（压缩截图里的窄块放得更大），
  ///    使小字行高落入 PP-OCRv6 识别网络最清晰的区间；
  /// 2. **连续灰度软对比度拉伸**（取代硬阈值二值化）：按与块主色的距离线性映射为
  ///    「白底深灰/黑字」，既统一白字彩底与浅粉彩底，又完整保留小字的抗锯齿笔画；
  /// 3. **四周留白**：留出 12% 白边，防止贴边文字被 DBNet 检测框截断。
  static Future<Uint8List?> cropToPng(
    ui.Image image,
    double left,
    double top,
    double right,
    double bottom, {
    double? scale,
  }) async {
    final w = (right - left).round();
    final h = (bottom - top).round();
    if (w <= 8 || h <= 8) return null;

    // 窄块（如 462px 压缩图里的 55px 块）放大到 ~220px 宽；高清图里的宽块放大 2x 即可。
    final effScale = (scale ?? (220.0 / w)).clamp(2.0, 4.0);
    final sw = (w * effScale).round();
    final sh = (h * effScale).round();

    ui.Image? upscaled;
    ui.Image? enhanced;
    ui.Image? padded;
    try {
      final rec1 = ui.PictureRecorder();
      final c1 = ui.Canvas(rec1);
      c1.drawImageRect(
        image,
        ui.Rect.fromLTWH(left, top, right - left, bottom - top),
        ui.Rect.fromLTWH(0, 0, sw.toDouble(), sh.toDouble()),
        ui.Paint()..filterQuality = ui.FilterQuality.high,
      );
      final pic1 = rec1.endRecording();
      upscaled = await pic1.toImage(sw, sh);
      pic1.dispose();

      final data = await upscaled.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data == null) return null;
      final grayBytes = enhanceForOcr(data.buffer.asUint8List(), sw, sh);
      enhanced = await imageFromPixels(grayBytes, sw, sh);

      final pad = (math.max(sw, sh) * 0.12).round().clamp(16, 64);
      final rec2 = ui.PictureRecorder();
      final c2 = ui.Canvas(rec2);
      c2.drawRect(
        ui.Rect.fromLTWH(0, 0, (sw + pad * 2).toDouble(), (sh + pad * 2).toDouble()),
        ui.Paint()..color = const ui.Color(0xFFFFFFFF),
      );
      c2.drawImage(
        enhanced,
        ui.Offset(pad.toDouble(), pad.toDouble()),
        ui.Paint(),
      );
      final pic2 = rec2.endRecording();
      padded = await pic2.toImage(sw + pad * 2, sh + pad * 2);
      pic2.dispose();

      final png = await padded.toByteData(format: ui.ImageByteFormat.png);
      return png?.buffer.asUint8List();
    } finally {
      upscaled?.dispose();
      enhanced?.dispose();
      padded?.dispose();
    }
  }

  /// 连续灰度软对比度拉伸：把任意「彩色底 + 白字/深字」平滑映射为「白底黑字」，
  /// 保留小字的抗锯齿灰度过渡，避免硬二值化造成的断笔与笔画粘连。
  static Uint8List enhanceForOcr(Uint8List rgba, int width, int height) {
    final counts = <int, int>{};
    for (var i = 0; i + 3 < rgba.length; i += 4) {
      final key = ((rgba[i] >> 4) << 8) | ((rgba[i + 1] >> 4) << 4) | (rgba[i + 2] >> 4);
      counts[key] = (counts[key] ?? 0) + 1;
    }
    var bestKey = 0;
    var bestCount = -1;
    counts.forEach((k, v) {
      if (v > bestCount) {
        bestCount = v;
        bestKey = k;
      }
    });
    final br = ((bestKey >> 8) & 15) * 16 + 8.0;
    final bg = ((bestKey >> 4) & 15) * 16 + 8.0;
    final bb = (bestKey & 15) * 16 + 8.0;

    // 统计与主色的曼哈顿色差直方图（0..765），自适应确定前景满黑阈值，
    // 兼顾高对比度蓝底白字与低对比度浅粉彩底文字。
    final hist = Int32List(766);
    var totalPixels = 0;
    for (var i = 0; i + 3 < rgba.length; i += 4) {
      final d = ((rgba[i] - br).abs() + (rgba[i + 1] - bg).abs() + (rgba[i + 2] - bb).abs())
          .round()
          .clamp(0, 765);
      hist[d]++;
      totalPixels++;
    }
    // 取第 98 百分位作为参考前景强度
    var p98 = 120;
    if (totalPixels > 0) {
      final target = (totalPixels * 0.98).round();
      var acc = 0;
      for (var d = 0; d < hist.length; d++) {
        acc += hist[d];
        if (acc >= target) {
          p98 = d;
          break;
        }
      }
    }
    // 低于 low 视为背景噪声压成纯白；高于 high 视为笔画主体压成纯黑；中间线性保留抗锯齿。
    const low = 18.0;
    final high = (p98 * 0.85).clamp(64.0, 180.0);
    final span = math.max(1.0, high - low);

    final out = Uint8List(width * height * 4);
    for (var i = 0; i + 3 < rgba.length; i += 4) {
      final d = (rgba[i] - br).abs() + (rgba[i + 1] - bg).abs() + (rgba[i + 2] - bb).abs();
      final t = ((d - low) / span).clamp(0.0, 1.0);
      final v = ((1.0 - t) * 255.0).round().clamp(0, 255);
      out[i] = v;
      out[i + 1] = v;
      out[i + 2] = v;
      out[i + 3] = 255;
    }
    return out;
  }

  static Future<ui.Image> imageFromPixels(Uint8List rgba, int width, int height) async {
    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      rgba,
      width,
      height,
      ui.PixelFormat.rgba8888,
      completer.complete,
    );
    return completer.future;
  }

  static Future<Uint8List> encodePng(ui.Image image) async {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }
}

/// 合并之后的最后清理：恢复被合并阶段改得面目全非的课名、去掉浮层按钮
/// 和只有一两个字的零碎块。抽成纯函数便于单测。
List<ParsedCourse> finalizeCourses(
  List<ParsedCourse> merged,
  List<ParsedCourse> unified,
) =>
    _cleanCourses(_restoreFarTitles(merged, unified));

List<ParsedCourse> _cleanCourses(List<ParsedCourse> courses) {
  // 最后再过一遍课名：格子里带进来的「周三2」「第3节」这类前缀，
  // 不管是在切块、合并还是词库补全哪一步混进来的，这里都清掉。
  const floatingLabels = {'展开', '收起'};
  final cleaned = <ParsedCourse>[];
  for (final c in courses) {
    final title = CourseTextParser.sanitizeTitle(c.title);
    if (title.isEmpty) continue;
    // 浮在课表上的按钮（n07 右侧的「展开」）也会被切成一块课：标题正好
    // 是这类界面文案又没有地点时，不当作课程。
    if (c.location.isEmpty && floatingLabels.contains(title)) continue;
    // 页脚、页码、周次这些零碎常被切成只有一两个字的「课」：
    // 真课名至少两个字，没有地点又没有名字长度的就别显示给用户。
    if (title.runes.length <= 1 && c.location.isEmpty) continue;
    cleaned.add(ParsedCourse(
      weekday: c.weekday,
      startMin: c.startMin,
      endMin: c.endMin,
      title: title,
      location: c.location,
    ));
  }
  return cleaned;
}

/// 合并阶段会把「像是同一门课」的块统一成同一个代表课名。它的判据有时把
/// 两门并不相干的课并进同一簇（n09：微积分1 / 体育一基础1 都被改成「无机化学C1」）。
/// 这里只接受课名确实相近的改名，改得面目全非的沿用合并前的课名。
List<ParsedCourse> _restoreFarTitles(
  List<ParsedCourse> before,
  List<ParsedCourse> after,
) {
  if (before.isEmpty || after.isEmpty) return after;
  final bySlot = <String, ParsedCourse>{};
  for (final c in before) {
    bySlot['${c.weekday}|${c.startMin}|${c.endMin}'] = c;
  }
  final out = <ParsedCourse>[];
  for (final c in after) {
    final orig = bySlot['${c.weekday}|${c.startMin}|${c.endMin}'];
    if (orig == null ||
        orig.title == c.title ||
        _titlesClose(orig.title, c.title)) {
      out.add(c);
      continue;
    }
    out.add(ParsedCourse(
      weekday: c.weekday,
      startMin: c.startMin,
      endMin: c.endMin,
      title: orig.title,
      location: c.location.isNotEmpty ? c.location : orig.location,
    ));
  }
  return out;
}

bool _titlesClose(String a, String b) {
  String norm(String s) => s.replaceAll(RegExp(r'[\s…\.。、,，]+'), '');
  final x = norm(a);
  final y = norm(b);
  if (x.isEmpty || y.isEmpty) return true;
  if (x == y || x.contains(y) || y.contains(x)) return true;
  if ((x.length - y.length).abs() > 2) return false;
  return _editDistance(x, y) <= 2;
}

int _editDistance(String a, String b) {
  var prev = List<int>.generate(b.length + 1, (i) => i);
  var cur = List<int>.filled(b.length + 1, 0);
  for (var i = 1; i <= a.length; i++) {
    cur[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      var v = prev[j - 1] + cost;
      if (prev[j] + 1 < v) v = prev[j] + 1;
      if (cur[j - 1] + 1 < v) v = cur[j - 1] + 1;
      cur[j] = v;
    }
    final tmp = prev;
    prev = cur;
    cur = tmp;
  }
  return prev[b.length];
}
