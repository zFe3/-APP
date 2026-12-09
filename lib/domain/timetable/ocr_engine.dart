import 'package:paddle_ocr_native/paddle_ocr_native.dart';

import 'ocr_geometry.dart';

/// 离线 OCR 引擎抽象：默认使用 PaddleOCR (PP-OCRv6 + ONNX Runtime)，
/// 测试中可注入自定义实现，避免依赖平台插件。
abstract class OcrEngine {
  Future<List<OcrWord>> recognize(String imagePath);

  Future<void> dispose();

  /// 把无序的 OCR 检测框按阅读顺序（先从上到下分行，行内从左到右）拼成文本行。
  static List<String> sortLines(List<OcrWord> words) {
    final valid = words.where((w) => w.text.trim().isNotEmpty).toList();
    if (valid.isEmpty) return const [];
    valid.sort((a, b) => a.centerY.compareTo(b.centerY));

    final rows = <List<OcrWord>>[];
    for (final w in valid) {
      if (rows.isEmpty) {
        rows.add([w]);
        continue;
      }
      final current = rows.last;
      final avgY = current.map((e) => e.centerY).reduce((a, b) => a + b) / current.length;
      final avgH = current.map((e) => e.height).reduce((a, b) => a + b) / current.length;
      final threshold = (avgH > 0 ? avgH : w.height) * 0.55;
      if ((w.centerY - avgY).abs() <= (threshold > 6 ? threshold : 6)) {
        current.add(w);
      } else {
        rows.add([w]);
      }
    }

    final lines = <String>[];
    for (final row in rows) {
      row.sort((a, b) => a.left.compareTo(b.left));
      final text = row.map((e) => e.text.trim()).join();
      if (text.isNotEmpty) lines.add(text);
    }
    return lines;
  }
}

/// 基于 `paddle_ocr_native`（PP-OCRv6 + ONNX Runtime）的端侧离线 OCR 引擎。
class PaddleOcrEngine implements OcrEngine {
  PaddleOcrEngine({
    PaddleOcr? ocr,
    PaddleOcrConfig? config,
    EngineConfig? engineConfig,
  })  : _ocr = ocr ?? PaddleOcr(),
        // 针对课表长截图调优的参数：
        // - detLimitSideLen 1536：避免 1080x2340 长截图被默认 960 缩太小导致小字漏检
        // - detBoxThresh 0.45：放宽框置信度，防止单字节次「1」「2」和短表头被丢弃
        // - detUnclipRatio 1.3：略紧于默认 1.5，减少相邻列/相邻行粘连
        // - recScoreThresh 0.2：过滤纯噪点误检，保留低对比度字符
        _config = config ??
            const PaddleOcrConfig(
              detThresh: 0.3,
              detBoxThresh: 0.45,
              detUnclipRatio: 1.3,
              detLimitSideLen: 1536,
              detLimitType: 'max',
              recScoreThresh: 0.2,
              recBatchSize: 6,
            ),
        _engineConfig = engineConfig ?? const EngineConfig(numThreads: 4);

  final PaddleOcr _ocr;
  final PaddleOcrConfig _config;
  final EngineConfig _engineConfig;
  bool _ready = false;

  Future<void> _ensureReady() async {
    if (_ready) return;
    await _ocr.init(config: _config, engine: _engineConfig);
    _ready = true;
  }

  @override
  Future<List<OcrWord>> recognize(String imagePath) async {
    await _ensureReady();
    final run = await _ocr.recognize(imagePath);
    return wordsFromRun(run);
  }

  @override
  Future<void> dispose() async {
    if (!_ready) return;
    _ready = false;
    await _ocr.dispose();
  }

  /// 将 PaddleOCR 检测结果转换为统一的 [OcrWord] 列表。
  ///
  /// 若单个检测框内包含空格分隔的多个独立短词（如表头「周一 周二」被连检），
  /// 按字符占比拆成独立词框，方便网格定位按 X 坐标分列。
  static List<OcrWord> wordsFromRun(OcrRunResult run) {
    final out = <OcrWord>[];
    for (final region in run.results) {
      final text = region.text.trim();
      if (text.isEmpty) continue;
      final box = region.boundingBox;
      if (box.width <= 0 || box.height <= 0) continue;

      final parts = text.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
      if (parts.length <= 1) {
        out.add(OcrWord(text, box.left, box.top, box.right, box.bottom));
        continue;
      }

      final totalChars = text.length;
      if (totalChars <= 0) continue;
      var searchFrom = 0;
      for (final part in parts) {
        final idx = text.indexOf(part, searchFrom);
        if (idx < 0) continue;
        searchFrom = idx + part.length;
        final l = box.left + box.width * (idx / totalChars);
        final r = box.left + box.width * ((idx + part.length) / totalChars);
        out.add(OcrWord(part, l, box.top, r, box.bottom));
      }
    }
    return out;
  }
}
