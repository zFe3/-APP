import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:student_overview/domain/timetable/timetable_importer.dart';

/// 在真机/模拟器上跑：把 /sdcard/Download/tt 下的三张课表截图识别一遍，
/// 打印课程列表，用来盯切块与文字清洗有没有跑偏。
///
/// flutter test integration_test/timetable_ocr_test.dart -d <device>
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('课表截图识别', (tester) async {
    final importer = TimetableImporter();
    addTearDown(importer.dispose);

    for (final name in ['t1', 't2', 't3']) {
      final file = File('/sdcard/Download/tt/$name.jpg');
      if (!file.existsSync()) {
        // ignore: avoid_print
        print('MISS $name');
        continue;
      }
      final bytes = await file.readAsBytes();
      final sw = Stopwatch()..start();
      final scan = await importer.scan(bytes);
      // ignore: avoid_print
      print('=== $name grid=${scan.gridFound} cells=${scan.cellsFound} '
          'courses=${scan.courses.length} ${sw.elapsedMilliseconds}ms');
      for (final w in scan.words) {
        // ignore: avoid_print
        print('  W $w');
      }
      for (final line in scan.debugLines) {
        // ignore: avoid_print
        print('  raw $line');
      }
      for (final c in scan.courses) {
        // ignore: avoid_print
        print('  OK  $c  pe=${c.isPe}${c.isPe ? ' outdoor=${c.peOutdoor}' : ''}');
      }
    }
  });
}
