import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/schedule_repository.dart';
import 'package:student_overview/domain/timetable/period_times.dart';
import 'package:student_overview/domain/timetable/timetable_importer.dart';

/// R5 W1 的真机端到端验证：先导入带作息的 n05，再导入不带作息的 t1。
///
/// 期望：第二次导入把旧作息（08:45 起）清掉，回到本机默认作息（08:00 起）；
/// 于是 t1 的「周二 08:00–11:40 产品思维与视觉艺术」反推为第 1–4 节，
/// 而不是按 n05 作息算出来的第 1–3 节。
///
/// 只用 test 自己的内存库（sqlite3 在本包里），不碰手机上真实的课表数据。
///
/// `flutter test integration_test/timetable_period_e2e_test.dart -d serial --reporter expanded`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('先导 n05 再导 t1：作息回到默认，产品思维显示 1–4 节', (tester) async {
    final dirs = <String>[
      '/sdcard/Android/data/cn.pcxx.student_overview/files/tt',
      '/sdcard/Download/tt',
    ];

    // 与 rail_probe_test 同一套握手：测试先起来，等宿主机把图和 ready.txt 推进来。
    final primary = Directory(dirs.first);
    if (!primary.existsSync()) {
      try {
        primary.createSync(recursive: true);
      } catch (_) {
        // 由宿主机创建也没关系，下面会一直等到标记出现。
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

    String? findSample(String name, String ext) {
      for (final d in dirs) {
        for (final e in [ext, if (ext == 'jpg') 'png' else 'jpg', '']) {
          final candidate = e.isEmpty ? '$d/$name' : '$d/$name.$e';
          if (File(candidate).existsSync()) return candidate;
        }
      }
      return null;
    }

    final n05Path = findSample('n05', 'png');
    final t1Path = findSample('t1', 'jpg');
    expect(n05Path, isNotNull, reason: '找不到 n05 样图');
    expect(t1Path, isNotNull, reason: '找不到 t1 样图');

    final importer = TimetableImporter();
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(() async {
      await importer.dispose();
      await db.close();
    });

    // 第一次：带作息（08:45 起）的 n05。
    final n05 = await importer.scan(await File(n05Path!).readAsBytes());
    // ignore: avoid_print
    print('E2E n05 periods=${n05.periods.length} courses=${n05.courses.length}');
    expect(n05.periods, isNotEmpty, reason: 'n05 左侧应读出作息时间');
    final repo = ScheduleRepository(db);
    await repo.replaceAll(n05.courses, periods: n05.periods);
    final storedAfterN05 = await repo.periodTimes();
    // ignore: avoid_print
    print('E2E n05 存入作息 ${storedAfterN05.length} 节，'
        '第一节课 ${storedAfterN05.first.startMin ~/ 60}:${(storedAfterN05.first.startMin % 60).toString().padLeft(2, '0')}');
    expect(storedAfterN05, isNotEmpty);

    // 第二次：不带作息的 t1。
    final t1 = await importer.scan(await File(t1Path!).readAsBytes());
    // ignore: avoid_print
    print('E2E t1 periods=${t1.periods.length} courses=${t1.courses.length}');
    expect(t1.periods, isEmpty, reason: 't1 图里没有节次时间');
    await repo.replaceAll(t1.courses, periods: t1.periods);

    final storedAfterT1 = await repo.periodTimes();
    // ignore: avoid_print
    print('E2E t1 存入后剩余作息 ${storedAfterT1.length} 节');
    expect(storedAfterT1, isEmpty, reason: '导入不带时间的图必须清掉旧作息');

    // 课表页实际显示用的作息（与 providers.dart:83-86 同一规则）。
    final periods = storedAfterT1.isEmpty ? kDefaultPeriodTimes : storedAfterT1;
    final slots = await repo.all();
    expect(slots, isNotEmpty);
    final product = slots.firstWhere(
      (s) => s.weekday == 2 && s.title.contains('产品思维'),
      orElse: () => throw StateError('没有找到周二的「产品思维与视觉艺术」'),
    );
    final span = _periodsOf(product.startMin, product.endMin, periods);
    // ignore: avoid_print
    print('E2E 产品思维 周${product.weekday} '
        '${product.startMin ~/ 60}:${(product.startMin % 60).toString().padLeft(2, '0')}'
        '-${product.endMin ~/ 60}:${(product.endMin % 60).toString().padLeft(2, '0')} '
        '→ 第 ${span.from}-${span.to} 节');

    expect(span.from, 1);
    expect(span.to, 4, reason: '按默认作息，08:00–11:40 是第 1–4 节');
    expect(span.to, isNot(3), reason: '不出现 1–3');

    // 反证：如果旧作息没被清掉，「周三 08:00–09:35 习近平…」会被算成 1–1
    // （n05 作息第 1 节 08:45–09:30，09:35 离第 1 节下课最近）。
    if (storedAfterN05.isNotEmpty) {
      final other = slots.firstWhere(
        (s) => s.weekday == 3 && s.title.contains('习近平'),
        orElse: () => throw StateError('没有找到周三的「习近平…」'),
      );
      final ok = _periodsOf(other.startMin, other.endMin, periods);
      final wrong = _periodsOf(other.startMin, other.endMin, storedAfterN05);
      // ignore: avoid_print
      print('E2E 习近平 周${other.weekday} 默认作息 → 第 ${ok.from}-${ok.to} 节；'
          '旧作息反而会算成第 ${wrong.from}-${wrong.to} 节');
      expect(ok.from, 1);
      expect(ok.to, 2);
      expect(wrong.to, 1, reason: '旧作息留下的错位示例（1–1 而非 1–2）');
    }
  });
}

/// 与 lib/features/timetable/timetable_page.dart:856-895 同一套反推规则。
/// 集成测试只允许动 integration_test/，所以这里复制一份逻辑做断言。
int _periodOfStart(int minutes, List<PeriodTime> list) {
  for (final p in list) {
    if (minutes >= p.startMin && minutes < p.endMin) return p.index;
  }
  var best = list.first.index;
  var dist = double.infinity;
  for (final p in list) {
    final d = (p.startMin - minutes).abs().toDouble();
    if (d < dist) {
      dist = d;
      best = p.index;
    }
  }
  return best;
}

int _periodOfEnd(int minutes, List<PeriodTime> list) {
  for (final p in list) {
    if (minutes > p.startMin && minutes <= p.endMin) return p.index;
  }
  var best = list.first.index;
  var dist = double.infinity;
  for (final p in list) {
    final d = (p.endMin - minutes).abs().toDouble();
    if (d < dist) {
      dist = d;
      best = p.index;
    }
  }
  return best;
}

({int from, int to}) _periodsOf(int startMin, int endMin, List<PeriodTime> list) {
  var from = _periodOfStart(startMin, list);
  var to = _periodOfEnd(endMin, list);
  if (to < from) to = from;
  return (from: from, to: to);
}
