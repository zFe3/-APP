import 'dart:io';

import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:student_overview/domain/timetable/cell_segmenter.dart';
import 'package:student_overview/domain/timetable/ocr_geometry.dart';
import 'package:student_overview/domain/timetable/timetable_importer.dart';

/// 一次性探针：打印整图 OCR 到的词、推出来的行/列、切出来的块与解析结果，
/// 用来排查各种教务 App 截图的行列不对齐、课名地点串位、漏课。
///
/// R1 起样本扩到 18 张（老 8 张 t1–t8 + 新 10 张 n01–n10，扩展名各不相同）。
///
/// Android 10+ 读不到 /sdcard/Download（scoped storage），所以优先读应用自己的
/// 外部目录，其次才是 Download；推送脚本要往第一个路径推。
///
/// flutter test integration_test/rail_probe_test.dart -d <serial> --reporter expanded
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // (名字, 扩展名)——n05 / n09 是 png，其余 jpg。
  const samples = <(String, String)>[
    ('t1', 'jpg'),
    ('t2', 'jpg'),
    ('t3', 'jpg'),
    ('t4', 'jpg'),
    ('t5', 'jpg'),
    ('t6', 'jpg'),
    ('t7', 'jpg'),
    ('t8', 'jpg'),
    ('n01', 'jpg'),
    ('n02', 'jpg'),
    ('n03', 'jpg'),
    ('n04', 'jpg'),
    ('n05', 'png'),
    ('n06', 'jpg'),
    ('n07', 'jpg'),
    ('n08', 'jpg'),
    ('n09', 'png'),
    ('n10', 'jpg'),
  ];

  testWidgets('dump rail words and rows', (tester) async {
    // 18 张一次跑完时，这台真机会在中途被 Impeller 的 GL 错误带崩
    // （blit_pass_gles.cc:88 / SIGABRT），所以要分批。
    //
    // 批次不放进 --dart-define：那会让 Gradle 的 build hash 变掉、整包重建，
    // 每换一批就得重新解析仓库、重新下载。改成运行时读手机上的 batch.txt，
    // 一次构建跑完所有批次：
    //   <tt 目录>/batch.txt  每行一个样本名（不带扩展名，# 开头是注释）
    //   文件不存在就按 samples 全跑。
    final dirs = <String>[
      '/sdcard/Android/data/cn.pcxx.student_overview/files/tt',
      '/sdcard/Download/tt',
    ];
    final all = samples.toList();

    // flutter test 每次都会先卸载旧包再装新包，`Android/data/<pkg>/files/tt`
    // 会跟着一起消失，于是「装了之后再 push」在时序上根本来不及。改成本测试
    // 开头等宿主机放一个 ready.txt（最多 240 秒）：宿主机那边等这个界面真的
    // 起来了（华为安装弹窗点完、MainActivity 在前台）再把图和标记推进来。
    final primary = Directory(dirs.first);
    if (!primary.existsSync()) {
      try {
        primary.createSync(recursive: true);
      } catch (_) {
        // 创建不出来就让 host 端来建，下面照样会等标记文件。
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

    final batchFile = dirs.map((d) => File('$d/batch.txt')).where((f) => f.existsSync());
    var batch = all;
    if (batchFile.isNotEmpty) {
      final wanted = batchFile.first
          .readAsLinesSync()
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty && !l.startsWith('#'))
          .toSet();
      if (wanted.isNotEmpty) {
        batch = all.where((s) => wanted.contains(s.$1)).toList();
      }
    }
    // ignore: avoid_print
    print('BATCH ${batch.map((s) => s.$1).join(",")}');
    // 引擎初始化要加载 31 MB 模型，18 张图共用一次，别每张重来。
    final importer = TimetableImporter();
    addTearDown(importer.dispose);

    for (final (name, ext) in batch) {
      String? path;
      for (final d in dirs) {
        // 先把声明过的扩展名试一遍，再兜底试另一种：推送时少带扩展名
        // 或者把 png 存成了 jpg，都不该让整张图变成 MISS。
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
        print('=== $name MISS 找不到 $name.$ext');
        continue;
      }
      final bytes = await File(path).readAsBytes();
      // 崩溃时能一眼看出是崩在「正在跑这张」，崩掉的这张要作废、不能算漏课。
      // ignore: avoid_print
      print('>>> $name');
      final image = await TimetableImporter.decodeImage(bytes);
      final started = DateTime.now();
      final stages = <String>[];
      final scan = await importer.scan(
        bytes,
        onProgress: (stage, done, total) {
          final ms = DateTime.now().difference(started).inMilliseconds;
          stages.add('$stage@${ms}ms');
        },
      );
      final ms = DateTime.now().difference(started).inMilliseconds;
      // ignore: avoid_print
      print('=== $name size=${image.width}x${image.height} file=$ext '
          'ms=$ms grid=${scan.gridFound} inferred=${scan.inferredColumns} '
          'cells=${scan.cellsFound} periods=${scan.periods.length} '
          'courses=${scan.courses.length}');
      // ignore: avoid_print
      print('  S ${stages.take(4).join(" | ")}');

      final ws = <OcrWord>[];
      for (final w in scan.words) {
        final at = w.indexOf('@');
        if (at < 0) continue;
        final rest = w.substring(at + 1);
        final dash = rest.indexOf('-');
        if (dash < 0) continue;
        final lt = rest.substring(0, dash).split(',');
        final rb = rest.substring(dash + 1).split(',');
        if (lt.length != 2 || rb.length != 2) continue;
        final l = double.tryParse(lt[0]);
        final t = double.tryParse(lt[1]);
        final r = double.tryParse(rb[0]);
        final b = double.tryParse(rb[1]);
        if (l == null || t == null || r == null || b == null) continue;
        ws.add(OcrWord(w.substring(0, at), l, t, r, b));
      }
      ws.sort((a, b) => a.centerY.compareTo(b.centerY));
      for (final w in ws.where((w) => w.centerY < image.height * 0.30)) {
        // ignore: avoid_print
        print('  TOP ${w.left.toInt()},${w.top.toInt()}-${w.right.toInt()},${w.bottom.toInt()} h=${w.height.toInt()} | ${w.text}');
      }
      for (final w in ws.where((w) => w.left < image.width * 0.25)) {
        // ignore: avoid_print
        print('  RAIL ${w.left.toInt()},${w.top.toInt()}-${w.right.toInt()},${w.bottom.toInt()} | ${w.text}');
      }
      for (final line in scan.debugLines) {
        // ignore: avoid_print
        print('  D $line');
      }
      for (final p in scan.periods) {
        // ignore: avoid_print
        print('  P ${p.index} ${p.startMin ~/ 60}:${(p.startMin % 60).toString().padLeft(2, '0')}'
            '-${p.endMin ~/ 60}:${(p.endMin % 60).toString().padLeft(2, '0')}');
      }
      for (final c in scan.courses) {
        // ignore: avoid_print
        print('  C 周${c.weekday} '
            '${c.startMin ~/ 60}:${(c.startMin % 60).toString().padLeft(2, '0')}'
            '-${c.endMin ~/ 60}:${(c.endMin % 60).toString().padLeft(2, '0')} '
            '«${c.title}» @${c.location}');
      }

      // V3：块里有没有 `@` 锚点（没有就会走 _looksLikeLocation 的兜底切分）
      final blocks = scan.debugLines.where((l) => l.startsWith('wd=') && l.contains('raw=')).toList();
      final withAt = blocks.where((l) => l.contains('@')).length;
      final atCount = blocks.fold<int>(0, (sum, l) => sum + '@'.allMatches(l).length);
      // ignore: avoid_print
      print('  SUM $name blocks=${blocks.length} withAt=$withAt '
          'noAt=${blocks.length - withAt} atChars=$atCount');

      final grid = GridGeometry.detect(
        ws,
        imageWidth: image.width.toDouble(),
        imageHeight: image.height.toDouble(),
      );
      if (grid != null) {
        // ignore: avoid_print
        print('  GRID cols=${grid.columns.map((c) => '${c.weekday}@${c.left.toInt()}-${c.right.toInt()}').join(",")} '
            'rows=${grid.rows.length} inferred=${grid.inferredColumns}');
        for (final r in grid.rows) {
          // ignore: avoid_print
          print('  ROW ${r.index} ${r.top.toInt()}-${r.bottom.toInt()}');
        }
      } else {
        // ignore: avoid_print
        print('  GRID null');
      }
      image.dispose();
    }
    // 没有这一行就说明中途崩了（崩掉的那张作废，不能算进基线）。
    // ignore: avoid_print
    print('ALL DONE ${batch.map((s) => s.$1).join(",")}');
  });
}
