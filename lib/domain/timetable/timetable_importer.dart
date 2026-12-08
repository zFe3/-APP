import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import 'cell_segmenter.dart';
import 'course_parser.dart';
import 'ocr_geometry.dart';
import 'period_times.dart';

/// 一次识别的结果：课表 + 诊断信息（给「识别不准」的排查用）。
class TimetableScan {
  const TimetableScan({
    required this.courses,
    required this.gridFound,
    required this.cellsFound,
    this.debugLines = const [],
    this.words = const [],
  });

  final List<ParsedCourse> courses;
  final bool gridFound;
  final int cellsFound;
  final List<String> debugLines;

  /// 整图 OCR 出来的词（调试用，最多 120 条）
  final List<String> words;
}

/// 课表截图 → 课程列表。
///
/// 三步：
/// 1. 整图 OCR 一次，只用来定网格（星期标题、左侧节次）和作息时间；
/// 2. 按底色切出每个课程块（几何切块，躲开 ML Kit 跨列并行的老毛病）；
/// 3. 每个块单独裁出来再 OCR 一次，块里就只剩这门课的文字。
///
/// Android 端的 ML Kit 只接受文件路径或 NV21/YV12 字节，不认 RGBA，
/// 所以裁剪结果要落成临时 PNG 再喂进去。
class TimetableImporter {
  TimetableImporter({TextRecognizer? recognizer})
      : _recognizer = recognizer ?? TextRecognizer(script: TextRecognitionScript.chinese);

  final TextRecognizer _recognizer;
  final CellSegmenter _segmenter = const CellSegmenter();
  final CourseTextParser _parser = const CourseTextParser();

  Future<TimetableScan> scan(Uint8List imageBytes) async {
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
      final fullText = await _recognizer.processImage(InputImage.fromFilePath(fullPath));
      final words = wordsOf(fullText);

      final grid = GridGeometry.detect(
        words,
        imageWidth: width.toDouble(),
        imageHeight: height.toDouble(),
      );
      if (grid == null) {
        return const TimetableScan(courses: [], gridFound: false, cellsFound: 0);
      }

      final courses = <ParsedCourse>[];
      final debug = <String>[
        'grid cols=${grid.columns.map((c) => c.weekday).join(",")} '
            'rows=${grid.rows.map((r) => r.index).join(",")} '
            'headerBottom=${grid.headerBottom.toStringAsFixed(0)} '
            'rowsY=${grid.rows.map((r) => '${r.index}:${r.top.toInt()}-${r.bottom.toInt()}').join(" ")}',
      ];
      final cells = _segmenter.detect(
        rgba.buffer.asUint8List(),
        width: width,
        height: height,
        grid: grid,
        debug: debug,
      );
      final times = detectPeriodTimes(words, grid);
      debug.add('cells=${cells.length} periods=${times.length}');
      for (var i = 0; i < cells.length; i++) {
        final cell = cells[i];
        final png = await cropToPng(image, cell.left, cell.top, cell.right, cell.bottom);
        if (png == null) continue;
        final path = '${dir.path}/c$i.png';
        await File(path).writeAsBytes(png);
        final text = await _recognizer.processImage(InputImage.fromFilePath(path));

        final lines = text.blocks
            .expand((b) => b.lines)
            .map((l) => l.text)
            .where((t) => t.trim().isNotEmpty)
            .toList();
        final span = spanFor(cell.weekday, cell.rowFrom, cell.rowTo, times);
        if (span == null) continue;
        final course = _parser.parse(
          weekday: cell.weekday,
          startMin: span.startMin,
          endMin: span.endMin,
          lines: lines,
        );
        if (course == null) continue;
        courses.add(course);
        debug.add('wd=${cell.weekday} rows=${cell.rowFrom}-${cell.rowTo} '
            '«${course.title}» @${course.location}');
      }

      return TimetableScan(
        courses: CourseTextParser.merge(courses),
        gridFound: true,
        cellsFound: cells.length,
        debugLines: debug,
        words: words
            .map((w) => '${w.text}@${w.left.toInt()},${w.top.toInt()}'
                '-${w.right.toInt()},${w.bottom.toInt()}')
            .take(120)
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

  Future<void> dispose() async => _recognizer.close();

  static Future<ui.Image> decodeImage(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  /// 裁一块出来，先压成「黑字白底」再放大三倍。
  ///
  /// 两件事必须做：
  /// 1. 课表里正文多数是**白字压在彩色块上**，ML Kit 对白字彩底很不敏感，
  ///    直接喂会漏字（「高等代数A1」只认出「数A1」）。先按「和底色的差」
  ///    二值化成黑字白底，识别率立刻正常；
  /// 2. 一行课正文只有十几像素高，放大三倍再识别。
  static Future<Uint8List?> cropToPng(
    ui.Image image,
    double left,
    double top,
    double right,
    double bottom, {
    double scale = 3.0,
  }) async {
    final w = (right - left).round();
    final h = (bottom - top).round();
    if (w <= 8 || h <= 8) return null;

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawImageRect(
      image,
      ui.Rect.fromLTWH(left, top, right - left, bottom - top),
      ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      ui.Paint(),
    );
    final picture = recorder.endRecording();
    final raw = await picture.toImage(w, h);
    picture.dispose();

    ui.Image? mono;
    ui.Image? scaled;
    try {
      final data = await raw.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data == null) return null;
      final monoBytes = binarize(data.buffer.asUint8List(), w, h);
      mono = await imageFromPixels(monoBytes, w, h);

      final sw = (w * scale).round();
      final sh = (h * scale).round();
      final pad = (sh * 0.10).round().clamp(4, 60);
      final rec2 = ui.PictureRecorder();
      final c2 = ui.Canvas(rec2);
      c2.drawRect(
        ui.Rect.fromLTWH(0, 0, (sw + pad * 2).toDouble(), (sh + pad * 2).toDouble()),
        ui.Paint()..color = const ui.Color(0xFFFFFFFF),
      );
      c2.drawImageRect(
        mono,
        ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
        ui.Rect.fromLTWH(pad.toDouble(), pad.toDouble(), sw.toDouble(), sh.toDouble()),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
      final pic2 = rec2.endRecording();
      scaled = await pic2.toImage(sw + pad * 2, sh + pad * 2);
      pic2.dispose();

      final png = await scaled.toByteData(format: ui.ImageByteFormat.png);
      return png?.buffer.asUint8List();
    } finally {
      raw.dispose();
      mono?.dispose();
      scaled?.dispose();
    }
  }

  /// 把「彩色底 + 白字」压成「白底黑字」。
  ///
  /// 底色取整块里出现最多的那种颜色（量化到 16 级后统计众数），而不是四角平均：
  /// 裁剪框会带进两侧白边，四角平均会被白边拉成白色，结果整块反相成白字黑底，
  /// 识别率反而更差。
  static Uint8List binarize(Uint8List rgba, int width, int height) {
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

    final out = Uint8List(width * height * 4);
    for (var i = 0; i + 3 < rgba.length; i += 4) {
      final d = (rgba[i] - br).abs() + (rgba[i + 1] - bg).abs() + (rgba[i + 2] - bb).abs();
      final v = d > 96 ? 0 : 255;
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

  /// 整图 OCR 的文字按块→行→元素拆成词。
  ///
  /// 一行里并排的两列（周二、周三）ML Kit 会给成同一行、多个元素，
  /// 用元素坐标才能把列分开。
  static List<OcrWord> wordsOf(RecognizedText text) {
    final out = <OcrWord>[];
    for (final block in text.blocks) {
      for (final line in block.lines) {
        for (final el in line.elements) {
          final r = el.boundingBox;
          out.add(OcrWord(el.text, r.left, r.top, r.right, r.bottom));
        }
      }
    }
    return out;
  }
}
