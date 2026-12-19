import 'dart:io';

import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/domain/timetable/excel_timetable_parser.dart';
import 'package:student_overview/domain/timetable/pdf_timetable_parser.dart';
import 'package:student_overview/domain/timetable/week_mask.dart';

/// R13：教务打印版「星期 × 节次」矩阵型 Excel 解析。
///
/// 样本是脱敏副本（工作表名/A1/打印人行用占位姓名与学号）；
/// 测试只核对课程名、星期/节次、教室、周次，不把教师姓名写进期望值。
const String _matrixFixture = 'test/fixtures/r13_matrix_sanitized.xlsx';

PdfTimetable _matrix({List<String>? logs}) =>
    parseXlsxTimetable(File(_matrixFixture).readAsBytesSync(), log: logs?.add);

String _errorMessage(void Function() action) {
  String? message;
  try {
    action();
  } on FormatException catch (e) {
    message = e.message;
  }
  expect(message, isNotNull, reason: '应该抛 FormatException，但没有抛');
  return message!;
}

List<String> _sessionLines(PdfCourse course) => [
  for (final s in course.sessions)
    '${s.day}|${s.startPeriod}-${s.endPeriod}|${s.room}|${formatWeeks(s.weeks)}',
];

List<String> _courseNames(PdfTimetable table) => [
  for (final c in table.courses) c.name,
];

List<int> _weeks(int from, int to) => [for (var w = from; w <= to; w++) w];

/// 内联造 xlsx；行宽自动补齐，文本里的 `\n` 原样写进单元格。
List<int> _buildXlsx(List<({String name, List<List<String?>> rows})> sheets) {
  final excel = Excel.createExcel();
  excel.rename('Sheet1', sheets.first.name);
  for (final sheet in sheets) {
    final width = sheet.rows.fold<int>(
      0,
      (max, row) => row.length > max ? row.length : max,
    );
    for (final row in sheet.rows) {
      excel.appendRow(sheet.name, [
        for (var i = 0; i < width; i++)
          i < row.length && row[i] != null ? TextCellValue(row[i]!) : null,
      ]);
    }
  }
  final bytes = excel.encode();
  expect(bytes, isNotNull, reason: '内联 xlsx 生成失败');
  return bytes!;
}

List<int> _xlsxOf(List<List<String?>> rows) =>
    _buildXlsx([(name: '课表', rows: rows)]);

void main() {
  group('矩阵型 Excel 样本', () {
    test('识别为矩阵型：11 门有排课 + 3 门未排课，教学周 3–18', () {
      final logs = <String>[];
      final table = _matrix(logs: logs);

      expect(table.semesterStart, isNull);
      expect(table.weeks, _weeks(3, 18));
      expect(_courseNames(table), [
        '高等数学①㈠',
        '线性代数',
        '大学英语㈠',
        '专业概论与职业发展',
        'C语言程序设计',
        '体育(一)',
        '生成式人工智能应用基础（一）',
        '大学生心理与健康教育㈠',
        '习近平新时代中国特色社会主义思想概论',
        '大学生心理与健康教育㈡',
        '军事理论',
        '当代大学生国家安全教育',
        '军训',
        '劳动通论与实践创新（一）',
      ]);
      expect(table.courses.where((c) => c.scheduled).length, 11);
      expect(table.courses.where((c) => !c.scheduled).length, 3);
      expect(table.courses.every((c) => c.credits.isEmpty), isTrue);
      // 日志只给通用统计，不含工作表名/A1/教师/打印人。
      expect(logs.any((m) => m.contains('识别为矩阵型课表')), isTrue);
      expect(
        logs.any(
          (m) =>
              m.contains('14 门课（有排课 11 门、未排课 3 门）') &&
              m.contains('18 个课程格') &&
              m.contains('16 个教学周'),
        ),
        isTrue,
      );
    });

    test('合并单元格 → 星期/节次段/校区+教室；全部 11 门有排课逐格核对', () {
      final table = _matrix();
      final byName = {for (final c in table.courses) c.name: c};

      final expected = <String, List<String>>{
        // G3:I4 周一 1–2 节；M3:O4 周三 1–2；S5:U6 周五 3–4。
        '高等数学①㈠': [
          '1|1-2|浑南校区 1号A103|3–18 周',
          '3|1-2|浑南校区 1号A103|3–18 周',
          '5|3-4|浑南校区 1号A103|3–10 周',
        ],
        // J3:L4 周二 1–2（3-4,6-16 周）；P5:R6 周四 3–4 两段不同教室。
        '线性代数': [
          '2|1-2|浑南校区 1号A403|3–4, 6–16 周',
          '4|3-4|浑南校区 1号A203|15 周',
          '4|3-4|浑南校区 文管A129|3–12 周',
        ],
        // P3:R4 周四 1–2 两段；G5:I6 周一 3–4 两段。
        '大学英语㈠': [
          '1|3-4|浑南校区 1号B111|18 周',
          '1|3-4|浑南校区 1号B603-语音室|3–17 周',
          '4|1-2|浑南校区 1号B111|3, 6–18 周',
          '4|1-2|浑南校区 1号B211|4–5 周',
        ],
        // M5:O6 周三 3–4 节；S3:U4 周五 1–2 节。
        '专业概论与职业发展': ['3|3-4|浑南校区 1号A202|3–6 周', '5|1-2|浑南校区 1号A302|3–6 周'],
        'C语言程序设计': ['2|3-4|浑南校区 1号A107|3–10 周', '4|5-6|浑南校区 建筑A302|3–10 周'],
        // G7:I8 周一 5–6 两段（一段只有校区）；V9:X10 周六 7–8。
        '体育(一)': [
          '1|5-6|浑南校区|4, 6–14 周',
          '1|5-6|浑南校区 1号B323|3 周',
          '6|7-8|浑南校区|8 周',
        ],
        '生成式人工智能应用基础（一）': ['2|5-6|浑南校区 1号B409-微机室|11–18 周'],
        // S7:U8 同一格两门课；这是第一门。
        '大学生心理与健康教育㈠': ['5|5-6|浑南校区 1号A407|9–16 周'],
        '习近平新时代中国特色社会主义思想概论': [
          '2|7-8|浑南校区 1号A404|3–18 周',
          '5|5-6|浑南校区 1号A404|3, 18 周',
        ],
        '大学生心理与健康教育㈡': ['1|7-8|浑南校区 文管A129|4, 7–8 周'],
        // S11:U12 周五 9–10 节（合并两行 → 9–10）。
        '军事理论': ['5|9-10|浑南校区 信息A112|11–18 周'],
      };

      for (final entry in expected.entries) {
        final course = byName[entry.key];
        expect(course, isNotNull, reason: entry.key);
        expect(_sessionLines(course!), entry.value, reason: entry.key);
      }
    });

    test('周四 1–2 大学英语㈠ 两段周次+教室拆两条；同教室多段周次合并', () {
      final table = _matrix();
      final byName = {for (final c in table.courses) c.name: c};

      final english = byName['大学英语㈠']!;
      final thursday = english.sessions.where((s) => s.day == 4).toList();
      expect(
        thursday
            .map(
              (s) =>
                  '${s.startPeriod}-${s.endPeriod}|${s.room}|${formatWeeks(s.weeks)}',
            )
            .toList(),
        ['1-2|浑南校区 1号B111|3, 6–18 周', '1-2|浑南校区 1号B211|4–5 周'],
      );
      // 生成式 AI 同一格 5 行排课、教室相同、教师不同：教师不存，周次并成 11–18。
      expect(_sessionLines(byName['生成式人工智能应用基础（一）']!), [
        '2|5-6|浑南校区 1号B409-微机室|11–18 周',
      ]);
    });

    test('一格两门课：周五 5–6 的心理㈠ 与 习思想 拆成两门课', () {
      final table = _matrix();
      final byName = {for (final c in table.courses) c.name: c};

      expect(byName['大学生心理与健康教育㈠']!.sessions.length, 1);
      expect(byName['习近平新时代中国特色社会主义思想概论']!.sessions.length, 2);
      final friday = byName['习近平新时代中国特色社会主义思想概论']!.sessions
          .where((s) => s.day == 5)
          .toList();
      expect(friday, hasLength(1));
      expect(friday.single.startPeriod, 5);
      expect(friday.single.endPeriod, 6);
      expect(friday.single.room, '浑南校区 1号A404');
      expect(friday.single.weeks, {3, 18});
    });

    test('未排具体节次课程 3 门：去 [..] 与 -Axxxxxx 后缀，进未排课表', () {
      final table = _matrix();
      final unscheduled = table.courses.where((c) => !c.scheduled).toList();

      expect(unscheduled.map((c) => c.name).toList(), [
        '当代大学生国家安全教育',
        '军训',
        '劳动通论与实践创新（一）',
      ]);
      expect(unscheduled.every((c) => c.sessions.isEmpty), isTrue);
      expect(unscheduled.every((c) => c.credits.isEmpty), isTrue);
      expect(unscheduled.map((c) => c.note).toList(), [12, 13, 14]);
    });

    test('隐私：A1 标题、打印人行、工作表名与教师/班级不进入结果和日志', () {
      final logs = <String>[];
      final table = _matrix(logs: logs);
      final visible = <String>[
        ...logs,
        for (final c in table.courses) ...[
          c.name,
          c.credits,
          for (final s in c.sessions) s.room,
        ],
      ].join('\n');

      for (final forbidden in const [
        '占位姓名',
        '00000000',
        '打印人',
        '打印时间',
        '2026-2027',
        '工作表「',
      ]) {
        expect(visible, isNot(contains(forbidden)), reason: forbidden);
      }
      // 高数教室只含校区+教室，不含教师。
      final byName = {for (final c in table.courses) c.name: c};
      expect(byName['高等数学①㈠']!.sessions.first.room, '浑南校区 1号A103');
    });
  });

  group('矩阵型识别与边界', () {
    test('未合并单元格、只有 3 个节次行也能识别；假教师/班级/标题不进日志和结果', () {
      const sheetName = '张三_20260001';
      final bytes = _buildXlsx([
        (
          name: sheetName,
          rows: [
            ['张三[20260001] 课表'],
            ['节次/星期', '星期日', '星期一', '星期二', '星期三'],
            [
              '第一节',
              '测试班2601\n示例课程 A123456\n1-4,6-8周 教师甲 测试校区 1号A101\n考试 / 百分制',
              '',
              '',
            ],
            ['第二节', '', '', ''],
            ['第三节', '', '', ''],
            ['打印人：张三 20260001'],
          ],
        ),
      ]);
      final logs = <String>[];
      final table = parseXlsxTimetable(bytes, log: logs.add);

      expect(_courseNames(table), ['示例课程']);
      // 周次段可以只在最后一段带「周」（3-4,6-16周 这类写法）。
      expect(_sessionLines(table.courses.single), ['7|1-1|测试校区 1号A101|1–4, 6–8 周']);
      // 表头从左到右是 星期日…，不能按列序直接赋 1；星期日必须是 7。
      expect(table.courses.single.sessions.single.day, 7);
      final visible = <String>[
        ...logs,
        table.courses.single.name,
        ...table.courses.single.sessions.map((s) => s.room),
      ].join('\n');
      for (final forbidden in const [
        sheetName,
        '张三',
        '20260001',
        '教师甲',
        '测试班',
        '打印人',
        '工作表「',
      ]) {
        expect(visible, isNot(contains(forbidden)), reason: forbidden);
      }
      expect(logs.any((m) => m.contains('第 1 个工作表')), isTrue);
    });

    test('表头只写「星期」时不算矩阵（A 列有第N节也仍走一行一门课）', () {
      final logs = <String>[];
      final table = parseXlsxTimetable(
        _xlsxOf([
          ['课程名称', '星期', '节次', '周次', '教室'],
          ['第一节', '周一', '1-2', '1-8', 'A101'],
          ['第二节', '周二', '1-2', '1-8', 'A102'],
          ['第三节', '周三', '1-2', '1-8', 'A103'],
          // 普通表格底部的打印人行也不能被当成课程行（否则行级报错会回显学号）。
          ['打印人：张三', '学号：20260001', '', '', ''],
        ]),
        log: logs.add,
      );

      expect(_courseNames(table), ['第一节', '第二节', '第三节']);
      expect(_sessionLines(table.courses.first), ['1|1-2|A101|1–8 周']);
      expect(logs.any((m) => m.contains('矩阵型课表')), isFalse);
      expect(logs.any((m) => m.contains('表头（第 1 行）')), isTrue);
      expect(logs.join('\n'), isNot(contains('张三')));
      expect(logs.join('\n'), isNot(contains('20260001')));
    });

    test('说明表在前、矩阵表在后：跳过说明表，矩阵表正常解析', () {
      final logs = <String>[];
      final table = parseXlsxTimetable(
        _buildXlsx([
          (
            name: '说明',
            rows: [
              ['2026-2027 学年第一学期课表'],
              ['本表由教务系统导出。'],
            ],
          ),
          (
            name: '课表',
            rows: [
              ['节次/星期', '星期一', '星期二'],
              // 课程行不带代码时，也能按「班级 / 课程名 / 周次」固定位置解析。
              ['第一节', '测试班\n示例课程\n1-8周 教师甲 测试校区 1号A101\n考试 / 百分制', ''],
              ['第二节', '', ''],
              ['第三节', '', ''],
            ],
          ),
        ]),
        log: logs.add,
      );

      expect(_courseNames(table), ['示例课程']);
      expect(logs.any((m) => m.contains('矩阵型课表')), isTrue);
      expect(logs.any((m) => m.contains('工作表「课表」')), isTrue);
      expect(logs.any((m) => m.contains('说明')), isFalse);
    });

    test('矩阵版式但没有任何课程格 → 只有表头，没有课程行', () {
      final msg = _errorMessage(
        () => parseXlsxTimetable(
          _xlsxOf([
            ['节次/星期', '星期一', '星期二'],
            ['第一节', '', ''],
            ['第二节', '', ''],
            ['第三节', '', ''],
          ]),
        ),
      );
      expect(msg, '表格里只有表头，没有课程行。');
    });

    test('未排课周次取前导：排课 1–8 周 + 未排课 9–12 周 → 教学周 1–12', () {
      final table = parseXlsxTimetable(
        _buildXlsx([
          (
            name: '课表',
            rows: [
              ['节次/星期', '星期一', '星期二'],
              ['第一节', '测试班\n示例课程 A123456\n1-8周 教师甲 测试校区 1号A101\n考试 / 百分制', ''],
              ['第二节', '', ''],
              ['第三节', '', ''],
              ['未排具体节次课程'],
              ['教学班名称', '上课校区', '上课周次', '上课对象', '备注'],
              [
                '未排课甲[A1234567890]-A111111',
                '测试校区',
                '9-12周[null]/教师[主讲]',
                '测试对象',
                '',
              ],
              ['未排课乙[A1234567891]-A222222', '测试校区', '', '', ''],
              ['3D打印技术[A1234567892]-A333333', '测试校区', '', '', ''],
              ['打印人：张三 20260001'],
            ],
          ),
        ]),
      );

      expect(table.weeks, _weeks(1, 12));
      // 「3D打印技术」不能被「打印」页脚判断误伤。
      expect(_courseNames(table), ['示例课程', '未排课甲', '未排课乙', '3D打印技术']);
      expect(
        table.courses
            .where((c) => !c.scheduled)
            .every((c) => c.sessions.isEmpty),
        isTrue,
      );
    });
  });

  group('矩阵型隐私与周次写法', () {
    test('错误提示不回显工作表名、A1 标题、当前表头或单元格原文', () {
      const sheetName = '占位姓名_00000000';
      const a1 = '占位姓名[00000000] 的课表';
      const cellRaw = '2026-2027 学年 张三 20260001 原始单元格';

      final noHeader = _buildXlsx([
        (
          name: sheetName,
          rows: [
            [a1],
            [cellRaw],
            ['本表仅供测试'],
          ],
        ),
      ]);
      final noHeaderMsg = _errorMessage(() => parseXlsxTimetable(noHeader));
      expect(noHeaderMsg, contains('没有找到可用的课表工作表'));
      expect(noHeaderMsg, contains('没认出表头'));
      for (final forbidden in const [
        sheetName,
        a1,
        '占位姓名',
        '00000000',
        '张三',
        '20260001',
        '2026-2027',
        '原始单元格',
        '工作表「',
        '当前表头',
      ]) {
        expect(noHeaderMsg, isNot(contains(forbidden)), reason: forbidden);
      }

      final missingName = _buildXlsx([
        (
          name: sheetName,
          rows: [
            [a1],
            ['班级', '星期', '节次', '周次'],
            ['2601', '周一', '1-2', '1-16'],
          ],
        ),
      ]);
      final missingMsg = _errorMessage(() => parseXlsxTimetable(missingName));
      expect(missingMsg, contains('缺「课名」列'));
      for (final forbidden in const [
        sheetName,
        '占位姓名',
        '00000000',
        '班级 / 星期 / 节次 / 周次',
        '工作表「',
        '当前表头',
      ]) {
        expect(missingMsg, isNot(contains(forbidden)), reason: forbidden);
      }
    });

    test('矩阵课程格格式坏或没认出课程：报通用错误，不回显单元格原文', () {
      final bytes = _buildXlsx([
        (
          name: '占位姓名_00000000',
          rows: [
            ['占位姓名[00000000] 课表'],
            ['节次/星期', '星期一', '星期二'],
            ['第一节', '测试班2601\n坏课程 A123456\n考试 / 百分制', ''],
            ['第二节', '', ''],
            ['第三节', '', ''],
          ],
        ),
      ]);
      final msg = _errorMessage(() => parseXlsxTimetable(bytes));

      expect(msg, contains('矩阵课表第 3 行'));
      expect(msg, contains('没认出完整排课信息'));
      for (final forbidden in const [
        '占位姓名',
        '00000000',
        '测试班',
        '坏课程',
        'A123456',
        '考试 / 百分制',
        '工作表「',
      ]) {
        expect(msg, isNot(contains(forbidden)), reason: forbidden);
      }

      // 既没有课程代码、也没有排课行的格子不能静默丢：同样给通用错误。
      final noCourse = _buildXlsx([
        (
          name: '占位姓名_00000000',
          rows: [
            ['占位姓名[00000000] 课表'],
            ['节次/星期', '星期一', '星期二'],
            ['第一节', '测试班2601\n坏课程\n考试 / 百分制', ''],
            ['第二节', '', ''],
            ['第三节', '', ''],
          ],
        ),
      ]);
      final noCourseMsg = _errorMessage(() => parseXlsxTimetable(noCourse));
      expect(noCourseMsg, contains('矩阵课表第 3 行'));
      expect(noCourseMsg, contains('没认出完整排课信息'));
      for (final forbidden in const ['占位姓名', '00000000', '测试班', '坏课程']) {
        expect(noCourseMsg, isNot(contains(forbidden)), reason: forbidden);
      }
    });

    test('周次写法「3周,6-18周」「3-4周,6-16周」复用 parseWeeksText', () {
      expect(parseWeeksText('3周,6-18周'), {3, for (var w = 6; w <= 18; w++) w});
      expect(formatWeeks(parseWeeksText('3周,6-18周')!), '3, 6–18 周');
      expect(parseWeeksText('3-4周,6-16周'), {
        3,
        4,
        for (var w = 6; w <= 16; w++) w,
      });
      expect(formatWeeks(parseWeeksText('3-4周,6-16周')!), '3–4, 6–16 周');
    });
  });
}
