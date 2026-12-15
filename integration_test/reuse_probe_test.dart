import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:student_overview/domain/timetable/timetable_importer.dart';

/// R4 W2 探针：用**生产路径** `TimetableImporter.shared` 连续导入同一张图 5 次，
/// 验证「第一次 init 之后不再 init」「同进程第二次导入的准备阶段更快」「连续 5 次不崩」，
/// 并打印进程 RSS 说明常驻内存代价。
///
/// 跑法（ready.txt 握手同 rail_probe）：
///   `flutter test integration_test/reuse_probe_test.dart -d 设备号 --reporter expanded --no-pub`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('reuse shared importer 5 times', (tester) async {
    final dirs = <String>[
      '/sdcard/Android/data/cn.pcxx.student_overview/files/tt',
      '/sdcard/Download/tt',
    ];
    final primary = Directory(dirs.first);
    if (!primary.existsSync()) {
      try {
        primary.createSync(recursive: true);
      } catch (_) {
        // 宿主机来建
      }
    }
    final ready = File('${dirs.first}/ready.txt');
    for (var i = 0; i < 240; i++) {
      if (ready.existsSync()) {
        ready.deleteSync();
        break;
      }
      await Future<void>.delayed(const Duration(seconds: 1));
    }

    String? path;
    for (final d in dirs) {
      for (final e in ['jpg', 'png']) {
        final c = '$d/n04.$e';
        if (File(c).existsSync()) {
          path = c;
          break;
        }
      }
      if (path != null) break;
    }
    if (path == null) {
      // ignore: avoid_print
      print('MISS n04');
      return;
    }
    final bytes = await File(path).readAsBytes();

    int rssMb() => (ProcessInfo.currentRss / (1024 * 1024)).round();

    // ignore: avoid_print
    print('RSS before=${rssMb()}MB');
    for (var i = 1; i <= 5; i++) {
      final sw = Stopwatch()..start();
      final marks = <(String, int)>[];
      final scan = await TimetableImporter.shared.scan(
        bytes,
        onProgress: (stage, done, total) {
          marks.add((stage, sw.elapsedMilliseconds));
        },
      );
      sw.stop();
      final prep = marks.isNotEmpty ? marks.first.$2 : -1;
      final grid = marks
          .where((m) => m.$1.startsWith('正在找课表格子'))
          .map((m) => m.$2)
          .fold<int>(-1, (a, b) => a < 0 ? b : a);
      // ignore: avoid_print
      print('RUN $i total_ms=${sw.elapsedMilliseconds} '
          'prep_stage_ms=${grid >= 0 ? grid - prep : -1} '
          'cells=${scan.cellsFound} courses=${scan.courses.length} '
          'rss=${rssMb()}MB');
    }
    // ignore: avoid_print
    print('REUSE DONE');
  });
}
