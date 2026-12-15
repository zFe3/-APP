import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:paddle_ocr_native/paddle_ocr_native.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/schedule_repository.dart';
import 'package:student_overview/domain/timetable/ocr_engine.dart';
import 'package:student_overview/domain/timetable/ocr_geometry.dart';
import 'package:student_overview/domain/timetable/timetable_importer.dart';

/// R4 W1 探针：把一次 `TimetableImporter.scan` 拆成「引擎初始化 / 整图预处理 /
/// 整图 OCR（det+rec）/ 网格与切块 / 逐块（裁剪预处理 + OCR）/ 合并解析 / 落库」，
/// 在真机上各量一遍，给 `tool/timing_breakdown.md` 填数。
///
/// **只测不改**：生产代码一行没动，这里只是给 `TimetableImporter` 注入一个
/// 会计时的 `OcrEngine` 包装，并订阅 `scan` 已有的 `onProgress` 阶段回调。
///
/// 跑法（与 rail_probe 同样的 ready.txt 握手）：
///   `flutter test integration_test/timing_probe_test.dart -d 设备号 --reporter expanded`
/// 样本由手机上的 `tt/batch.txt` 决定，默认 n04、t1。
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('timing breakdown', (tester) async {
    final dirs = <String>[
      '/sdcard/Android/data/cn.pcxx.student_overview/files/tt',
      '/sdcard/Download/tt',
    ];
    final primary = Directory(dirs.first);
    if (!primary.existsSync()) {
      try {
        primary.createSync(recursive: true);
      } catch (_) {
        // 建不出来就让宿主机来建，下面照样等标记文件。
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

    const defaults = <(String, String)>[('n04', 'jpg'), ('t1', 'jpg')];
    final batchFile =
        dirs.map((d) => File('$d/batch.txt')).where((f) => f.existsSync());
    var batch = defaults;
    if (batchFile.isNotEmpty) {
      final wanted = batchFile.first
          .readAsLinesSync()
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty && !l.startsWith('#'))
          .toSet();
      if (wanted.isNotEmpty) {
        batch = defaults.where((s) => wanted.contains(s.$1)).toList();
      }
    }
    // ignore: avoid_print
    print('BATCH ${batch.map((s) => s.$1).join(",")}');

    final engine = _TimingEngine();
    final importer = TimetableImporter(engine: engine);
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final repo = ScheduleRepository(db);
    addTearDown(() async {
      await importer.dispose();
      await db.close();
    });

    // 整个进程只初始化一次引擎（与生产行为一致：第一次 recognize 内部惰性 init）。
    // 记下 init 是否落在某一次 recognize 里，便于从整图 OCR 耗时里扣掉。
    var initReported = false;

    for (final (name, ext) in batch) {
      String? path;
      for (final d in dirs) {
        for (final e in [ext, if (ext == 'jpg') 'png' else 'jpg', '']) {
          final candidate = e.isEmpty ? '$d/$name' : '$d/$name.$e';
          if (File(candidate).existsSync()) {
            path = candidate;
            break;
          }
        }
        if (path != null) break;
      }
      if (path == null) {
        // ignore: avoid_print
        print('=== $name MISS');
        continue;
      }
      final bytes = await File(path).readAsBytes();
      // ignore: avoid_print
      print('>>> $name');

      final callStart = engine.calls.length;
      final initBefore = engine.initMs;
      final sw = Stopwatch()..start();
      final marks = <(String, int)>[];
      final scan = await importer.scan(
        bytes,
        onProgress: (stage, done, total) {
          marks.add((stage, sw.elapsedMilliseconds));
        },
      );
      sw.stop();
      final totalMs = sw.elapsedMilliseconds;
      int markAt(String prefix) {
        for (final m in marks) {
          if (m.$1.startsWith(prefix)) return m.$2;
        }
        return -1;
      }

      final calls = engine.calls.sublist(callStart);
      final full = calls.isEmpty ? null : calls.first;
      final initThisRun = engine.initMs;
      final initIncluded = !initReported &&
          (engine.calls.isNotEmpty) &&
          engine.calls.first.didInit;
      if (initIncluded) initReported = true;

      final prep = markAt('正在准备识别引擎');
      final gridMark = markAt('正在找课表格子');
      final firstCell = markAt('正在读第');
      final mergeMark = markAt('正在整理课程');

      // 整图预处理（decodeImage + toByteData + encodePng）＝ 阶段间隔 − 整图 recognize
      final fullPrep = (gridMark >= 0 && full != null)
          ? (gridMark - prep) - full.wallMs
          : -1;
      final fullNet = full == null
          ? -1
          : full.wallMs - (full.didInit ? initThisRun : 0);
      final gridSeg = (firstCell >= 0 && gridMark >= 0) ? firstCell - gridMark : -1;
      final mergeMs = (mergeMark >= 0) ? totalMs - mergeMark : -1;

      // 落库单独计时（内存库，量级用作参考；安卓真机写盘另计）
      final dbSw = Stopwatch()..start();
      await repo.replaceAll(scan.courses, periods: scan.periods);
      dbSw.stop();

      // ignore: avoid_print
      print('=== $name file=$ext ms=$totalMs grid=${scan.gridFound} '
          'cells=${scan.cellsFound} periods=${scan.periods.length} '
          'courses=${scan.courses.length}');
      // ignore: avoid_print
      print('  T init_ms=${initIncluded ? initThisRun : (initBefore > 0 ? 0 : initThisRun)} '
          'init_in_full=${initIncluded ? 1 : 0}');
      // ignore: avoid_print
      print('  T full_prep_ms=$fullPrep full_ocr_ms=${full?.wallMs ?? -1} '
          'full_ocr_net_ms=$fullNet full_det_ms=${full?.detMs ?? -1} '
          'full_rec_ms=${full?.recMs ?? -1} full_boxes=${full?.count ?? -1}');
      // ignore: avoid_print
      print('  T grid_segment_ms=$gridSeg merge_ms=$mergeMs db_write_ms=${dbSw.elapsedMilliseconds}');

      // 逐块：阶段间隔 − 该块 recognize 耗时 ＝ cropToPng + enhance + png 编码/写文件 + 排序 + 解析
      final n = scan.cellsFound;
      for (var i = 0; i < n; i++) {
        final start = markAt('正在读第 ${i + 1}/');
        final end = i + 1 < n ? markAt('正在读第 ${i + 2}/') : mergeMark;
        final cellMs = (start >= 0 && end >= 0) ? end - start : -1;
        final cellCalls = calls.where((c) => c.tag == 'c$i.png' || c.tag == 'c${i}_retry.png').toList();
        final recMs = cellCalls.fold<int>(0, (s, c) => s + c.wallMs);
        final detMs = cellCalls.fold<int>(0, (s, c) => s + c.detMs);
        final rcnMs = cellCalls.fold<int>(0, (s, c) => s + c.recMs);
        final tags = cellCalls.map((c) => '${c.tag}:${c.wallMs}').join(',');
        // ignore: avoid_print
        print('  T cell=$i total_ms=$cellMs rec_ms=$recMs det_ms=$detMs '
            'recpart_ms=$rcnMs prep_ms=${cellMs < 0 ? -1 : cellMs - recMs} '
            'calls=$tags');
      }
      for (final c in calls) {
        // ignore: avoid_print
        print('  T call tag=${c.tag} wall_ms=${c.wallMs} det_ms=${c.detMs} '
            'rec_ms=${c.recMs} boxes=${c.count} did_init=${c.didInit}');
      }
    }
    // ignore: avoid_print
    print('TIMING DONE');
  });
}

class _Call {
  _Call(this.tag, this.wallMs, this.detMs, this.recMs, this.count, this.didInit);
  final String tag;
  final int wallMs;
  final int detMs;
  final int recMs;
  final int count;
  final bool didInit;
}

/// 与生产 `PaddleOcrEngine`（lib/domain/timetable/ocr_engine.dart:57-67）同样的参数，
/// 只是额外记录每次调用的 wall / det / rec 与 init 耗时。
class _TimingEngine implements OcrEngine {
  final PaddleOcr _ocr = PaddleOcr();
  bool _ready = false;
  int initMs = 0;
  final List<_Call> calls = [];

  static const _config = PaddleOcrConfig(
    detThresh: 0.3,
    detBoxThresh: 0.45,
    detUnclipRatio: 1.3,
    detLimitSideLen: 1536,
    detLimitType: 'max',
    recScoreThresh: 0.2,
    recBatchSize: 6,
  );
  static const _engineConfig = EngineConfig(numThreads: 4);

  @override
  Future<List<OcrWord>> recognize(String imagePath) async {
    var didInit = false;
    if (!_ready) {
      final sw = Stopwatch()..start();
      await _ocr.init(config: _config, engine: _engineConfig);
      sw.stop();
      initMs = sw.elapsedMilliseconds;
      _ready = true;
      didInit = true;
    }
    final sw = Stopwatch()..start();
    final run = await _ocr.recognize(imagePath);
    sw.stop();
    calls.add(_Call(
      imagePath.split('/').last,
      sw.elapsedMilliseconds,
      run.detectionTimeMs,
      run.recognitionTimeMs,
      run.results.length,
      didInit,
    ));
    return PaddleOcrEngine.wordsFromRun(run);
  }

  @override
  Future<void> dispose() async {
    if (!_ready) return;
    _ready = false;
    await _ocr.dispose();
  }
}
