// W1 PDF 解析 spike：用 PDFBox-Android 抽出文字与坐标，验证中文还原和 11 门课解析。
// 样本里含姓名学号，本测试只打印课名、周次、教室等脱敏信息。

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'pdf_spike_parser.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('PDF spike: 抽取文字坐标并解析 11 门课', (tester) async {
    const channel = MethodChannel('cn.pcxx.student_overview/pdf');
    // flutter test 会先卸载旧包、外部目录一起消失，等宿主机推完 PDF 再开始。
    final dir = Directory('/sdcard/Android/data/cn.pcxx.student_overview/files/tt');
    if (!dir.existsSync()) {
      try {
        dir.createSync(recursive: true);
      } catch (_) {
        // Android 10 上应用建不了 Android/data/<pkg>，让宿主机 adb push 去建。
      }
    }
    final ready = File('${dir.path}/ready.txt');
    final deadline = DateTime.now().add(const Duration(seconds: 240));
    while (!ready.existsSync() && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    if (ready.existsSync()) ready.deleteSync();

    const candidates = <String>[
      '/sdcard/Android/data/cn.pcxx.student_overview/files/tt/course.pdf',
      '/sdcard/Android/data/cn.pcxx.student_overview/files/tt/学生大课表.pdf',
      '/sdcard/Download/tt/course.pdf',
      '/sdcard/Download/tt/学生大课表.pdf',
    ];
    var path = '';
    for (final p in candidates) {
      if (File(p).existsSync()) {
        path = p;
        break;
      }
    }
    expect(path, isNotEmpty, reason: '找不到 PDF 样本');

    final sw = Stopwatch()..start();
    final payload = await channel.invokeMethod<Map<dynamic, dynamic>>(
      'extractWords',
      <String, dynamic>{'path': path},
    );
    sw.stop();
    expect(payload, isNotNull);
    final rawTokens =
        (payload!['tokens'] as List<dynamic>?) ?? const <dynamic>[];
    final tokens = rawTokens
        .map((e) => PdfToken.fromMap(e as Map<dynamic, dynamic>))
        .toList();
    final pageWidth = (payload['pageWidth'] as num).toDouble();
    final pageHeight = (payload['pageHeight'] as num).toDouble();
    print('PDFSPIKE page=${pageWidth.toStringAsFixed(1)}x'
        '${pageHeight.toStringAsFixed(1)} tokens=${tokens.length} '
        'ms=${sw.elapsedMilliseconds}');
    final hasKe = tokens.any((t) => t.text == '课');
    final hasBiao = tokens.any((t) => t.text == '表');
    final sawTitle = tokens.any((t) => t.text.contains('周次'));
    final sawName = tokens.any((t) => t.text.contains('军事理论'));
    print('PDFSPIKE 中文还原 课=$hasKe 表=$hasBiao 周次=$sawTitle 军事理论=$sawName');
    expect(hasKe && hasBiao, isTrue, reason: 'PDF 中文没有还原出来');

    final table = parsePdfTimetable(
      tokens,
      pageWidth: pageWidth,
      pageHeight: pageHeight,
      log: (m) => print('PDFSPIKE $m'),
    );
    print('PDFSPIKE weeks=${table.weeks.first}..${table.weeks.last} '
        'count=${table.weeks.length}');
    for (final c in table.courses) {
      print('PDFSPIKE N${c.note} «${c.name}» credits=${c.credits} '
          'sessions=${c.sessions.length}');
      for (final s in c.sessions) {
        final w = s.weeks.toList()..sort();
        print('PDFSPIKE   day=${s.day} P${s.startPeriod}-${s.endPeriod} '
            'weeks=$w room=${s.room}');
      }
    }
    expect(table.courses.length, 11);
    expect(table.courses.where((c) => c.scheduled).length, 8);
    expect(table.courses.map((c) => c.name).toList(), [
      'AI大模型及其应用',
      '军事理论',
      '大学生心理健康教育（上）',
      '军训',
      '综合英语3（未来）',
      '英语综合能力认证',
      '高等代数A1',
      '数学分析A1',
      '体育—基础1',
      '习近平新时代中国特色社会主义思想概论',
      '人工智能程序设计',
    ]);
  });
}
