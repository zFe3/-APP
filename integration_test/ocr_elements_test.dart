import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:integration_test/integration_test.dart';

/// 第二次探针：看 ML Kit 的 element（词）级坐标能不能按列切开。
/// 输出只保留前若干行，够判断就行。
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('dump OCR elements', (tester) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.chinese);
    for (final name in ['t1', 't2']) {
      final path = '/sdcard/Download/tt/$name.jpg';
      if (!File(path).existsSync()) {
        // ignore: avoid_print
        print('MISSING $path');
        continue;
      }
      final bytes = await File(path).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      // ignore: avoid_print
      print('=== $name size=${frame.image.width}x${frame.image.height}');

      final result =
          await recognizer.processImage(InputImage.fromFilePath(path));
      var n = 0;
      for (final b in result.blocks) {
        for (final l in b.lines) {
          final parts = <String>[];
          for (final e in l.elements) {
            final r = e.boundingBox;
            parts.add(
                '${e.text}[${r.left.toInt()},${r.top.toInt()},${r.right.toInt()},${r.bottom.toInt()}]');
          }
          // ignore: avoid_print
          print('L y=${l.boundingBox.center.dy.toInt()} | ${parts.join(' ')}');
          n++;
          if (n > 90) break;
        }
        if (n > 90) break;
      }
    }
    await recognizer.close();
  });
}
