import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:integration_test/integration_test.dart';

/// 一次性工具：把课表截图的 OCR 结果（文字 + 坐标）打到控制台，
/// 用来设计 `timetable_parser` 的解析规则。
///
/// 跑法：
///   flutter test integration_test/ocr_probe_test.dart -d 127.0.0.1:16384
/// 图片先 adb push 到 /sdcard/Download/tt/。
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('dump OCR lines with boxes', (tester) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.chinese);
    for (final name in ['t1', 't2', 't3']) {
      final path = '/sdcard/Download/tt/$name.jpg';
      final file = File(path);
      if (!file.existsSync()) {
        // ignore: avoid_print
        print('MISSING $path');
        continue;
      }

      final bytes = await file.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final w = frame.image.width;
      final h = frame.image.height;

      final result =
          await recognizer.processImage(InputImage.fromFilePath(path));
      // ignore: avoid_print
      print('=== $name size=${w}x$h blocks=${result.blocks.length}');
      for (final b in result.blocks) {
        final r = b.boundingBox;
        // ignore: avoid_print
        print(
          'BLOCK ${r.left.toInt()},${r.top.toInt()},${r.right.toInt()},${r.bottom.toInt()} | ${b.text.replaceAll('\n', ' / ')}',
        );
        for (final l in b.lines) {
          final lr = l.boundingBox;
          // ignore: avoid_print
          print(
            '  LINE ${lr.left.toInt()},${lr.top.toInt()},${lr.right.toInt()},${lr.bottom.toInt()} | ${l.text}',
          );
        }
      }
    }
    await recognizer.close();
  });
}
