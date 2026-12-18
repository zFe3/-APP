import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/domain/timetable/pdf_timetable_parser.dart';

void main() {
  late List<PdfToken> tokens;

  setUpAll(() {
    final raw = jsonDecode(
      File('test/fixtures/pdf_tokens.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    tokens = (raw['tokens'] as List<dynamic>)
        .map((e) => PdfToken.fromMap(e as Map<dynamic, dynamic>))
        .toList();
  });

  test('解析出 11 门课：8 门有排课格子、3 门未排课', () {
    final table = parsePdfTimetable(
      tokens,
      pageWidth: 1191,
      pageHeight: 842,
    );
    expect(table.weeks.first, 1);
    expect(table.weeks.last, 19);
    expect(table.courses, hasLength(11));
    expect(table.courses.where((c) => c.scheduled), hasLength(8));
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

  test('周次与节次解析正确（抽样：高等代数、数学分析、综合英语）', () {
    final table = parsePdfTimetable(
      tokens,
      pageWidth: 1191,
      pageHeight: 842,
    );
    final byName = {for (final c in table.courses) c.name: c};

    final algo = byName['高等代数A1']!;
    expect(algo.sessions, hasLength(3));
    final mon = algo.sessions.firstWhere((s) => s.day == 1);
    expect(mon.startPeriod, 3);
    expect(mon.endPeriod, 4);
    expect(mon.weeks.toList()..sort(), [4, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16]);
    expect(mon.room, '综合教学1号楼综253*');

    final analysis = byName['数学分析A1']!;
    expect(analysis.sessions, hasLength(4));
    final fri = analysis.sessions.firstWhere((s) => s.day == 5);
    expect(fri.weeks.toList()..sort(), [5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17]);
    expect(fri.room, '综合教学1号楼综353*');

    final english = byName['综合英语3（未来）']!;
    expect(english.sessions.single.weeks.toList()..sort(),
        [3, 5, 7, 9, 11, 13, 15, 17]);
  });

  test('从「自 2026-08-31 开始执行」提取开学日', () {
    final table = parsePdfTimetable(
      tokens,
      pageWidth: 1191,
      pageHeight: 842,
    );
    expect(table.semesterStart, '2026-08-31');
  });

  test('没有开学日文字时返回 null，不误认其他日期', () {
    final filtered = tokens
        .where((t) => !t.text.contains('开始执行'))
        .toList();
    expect(extractSemesterStart(filtered), isNull);
  });
}
