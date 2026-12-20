import 'dart:convert';
import 'dart:io';

import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/domain/timetable/excel_timetable_parser.dart';
import 'package:student_overview/domain/timetable/pdf_timetable_parser.dart';
import 'package:student_overview/domain/timetable/week_mask.dart';

/// 读 test/fixtures/ 下的 xlsx 课表（工作目录 = 仓库根）。
PdfTimetable _xlsxFixture(String name) =>
    parseXlsxTimetable(File('test/fixtures/$name').readAsBytesSync());

/// 读 test/fixtures/ 下的 CSV 课表。
PdfTimetable _csvFixture(String name) =>
    parseCsvTimetable(File('test/fixtures/$name').readAsStringSync());

/// 取 FormatException 的 message；没抛 FormatException 就让用例失败。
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

/// 跑导入并收集 FormatException 文案与传给解析器的全部日志；没抛异常就让用例失败。
({String message, List<String> logs}) _errorAndLogs(
  void Function(void Function(String message) log) action,
) {
  final logs = <String>[];
  String? message;
  try {
    action(logs.add);
  } on FormatException catch (e) {
    message = e.message;
  }
  expect(message, isNotNull, reason: '应该抛 FormatException，但没有抛');
  return (message: message!, logs: logs);
}

/// 把一门课的 sessions 压成 `星期|起-止|教室|周次`，周次用 [formatWeeks] 显示。
List<String> _sessionLines(PdfCourse course) => [
      for (final s in course.sessions)
        '${s.day}|${s.startPeriod}-${s.endPeriod}|${s.room}|${formatWeeks(s.weeks)}',
    ];

List<String> _courseNames(PdfTimetable table) => [
      for (final c in table.courses) c.name,
    ];

List<String> _courseNotes(PdfTimetable table) => [
      for (final c in table.courses) '${c.note} ${c.name}',
    ];

List<int> _weeks(int from, int to) => [for (var w = from; w <= to; w++) w];

/// 用 excel 包自带的写手内联造 xlsx（工作表名 → 各行文本；null 表示空单元格）。
List<int> _buildXlsx(List<({String name, List<List<String?>> rows})> sheets) {
  final excel = Excel.createExcel();
  // 默认工作表叫 Sheet1，改成第一个表名；其余表在第一次 appendRow 时追加在末尾。
  excel.rename('Sheet1', sheets.first.name);
  for (final sheet in sheets) {
    for (final row in sheet.rows) {
      excel.appendRow(sheet.name, [
        for (final cell in row) cell == null ? null : TextCellValue(cell),
      ]);
    }
  }
  final bytes = excel.encode();
  expect(bytes, isNotNull, reason: '内联 xlsx 生成失败');
  return bytes!;
}

/// 单工作表 xlsx，表名固定「课表」。
List<int> _xlsxOf(List<List<String?>> rows) =>
    _buildXlsx([(name: '课表', rows: rows)]);

void main() {
  group('xlsx 课表', () {
    test('other_school.xlsx：跳过说明表与标题行，课程按首次出现顺序合并', () {
      final logs = <String>[];
      final table = parseXlsxTimetable(
        File('test/fixtures/other_school.xlsx').readAsBytesSync(),
        log: logs.add,
      );

      expect(_courseNotes(table), [
        '1 高等数学A',
        '2 大学英语',
        '3 大学物理',
        '4 体育（足球，男生）',
        '5 程序设计基础',
        '6 形势与政策',
      ]);
      expect(table.weeks, _weeks(1, 16));
      for (final course in table.courses) {
        expect(course.credits, '');
      }
      expect(table.semesterStart, isNull);
      // 说明表被跳过，日志里用的是「课表」工作表。
      expect(logs.any((m) => m.contains('工作表「课表」')), isTrue);
      expect(logs.any((m) => m.contains('说明')), isFalse);
      expect(logs.last, contains('6 门课'));
    });

    test('other_school.xlsx：同门课多行合并、同格并周、单双周与缺教室', () {
      final table = _xlsxFixture('other_school.xlsx');
      final byName = {for (final c in table.courses) c.name: c};

      // 同一门课一周两次（周一、周三）→ 合并成一门课、两条 session。
      expect(_sessionLines(byName['高等数学A']!), [
        '1|1-2|教101|1–16 周',
        '3|1-2|教101|1–16 周',
      ]);
      expect(_sessionLines(byName['大学英语']!), ['2|3-4|外语楼203|1–16 周']);
      expect(_sessionLines(byName['大学物理']!), [
        '4|5-6|实验楼305|4–15 周',
        '5|5-6|实验楼305|4–15 周',
      ]);
      // 1-16 单周 → 1,3,5,…,15；节次 7-8。
      expect(
        _sessionLines(byName['体育（足球，男生）']!),
        ['3|7-8|田径场|1–15 单周'],
      );
      // 「第3,4节」→ 3–4；「1-16周」→ 1–16；缺教室的行 room 为空串。
      expect(_sessionLines(byName['程序设计基础']!), [
        '3|3-4||1–16 周',
        '5|3-4|计算机楼401|1–16 周',
      ]);
      // 两行同天同节同教室、周次不同（4-15 与 1-8）→ 同一条 session，周次并集 1–15。
      expect(_sessionLines(byName['形势与政策']!), ['6|1-2|教201|1–15 周']);
    });

    test('cell_types.xlsx：数值/浮点/日期/时间/公式单元格转文本', () {
      final table = _xlsxFixture('cell_types.xlsx');
      final byName = {for (final c in table.courses) c.name: c};

      expect(_courseNotes(table), [
        '1 数值单元格课',
        '2 浮点单元格课',
        '3 日期单元格课',
        '4 日期时间单元格课',
        '5 时间单元格课',
        '6 公式单元格课',
      ]);
      // 整数 1 → 周一；3、4 当开始节/结束节。
      expect(_sessionLines(byName['数值单元格课']!), ['1|3-4|A101|1–8 周']);
      // 3.0 → 周三（去掉 .0）；6.0 → 第 6 节。
      expect(_sessionLines(byName['浮点单元格课']!), ['3|5-6|B202|2–8 周']);
      // 日期 → yyyy-MM-dd；日期时间 → yyyy-MM-dd HH:mm；时间 → HH:mm。
      expect(_sessionLines(byName['日期单元格课']!), ['5|7-8|2026-09-01|1–8 周']);
      expect(
        _sessionLines(byName['日期时间单元格课']!),
        ['6|9-10|2026-09-05 08:30|1–8 周'],
      );
      expect(_sessionLines(byName['时间单元格课']!), ['7|11-12|08:00|1–8 周']);
      // excel 4.0.6 的 FormulaCellValue 不带缓存计算值，退化成公式文本。
      expect(_sessionLines(byName['公式单元格课']!), ['7|11-12|1+2|1–8 周']);
      expect(table.weeks, _weeks(1, 8));
    });

    test('xlsx：标题行后定位表头、缺教室为空串；缺列/歧义/行号按 sheet 行', () {
      // 标题行（第 1 行）→ 表头（第 2 行）→ 数据（第 3 行）；没有教室/教师列。
      final plain = parseXlsxTimetable(_xlsxOf([
        ['2026 秋季课表'],
        ['课程名称', '星期', '节次', '周次'],
        ['高等数学', '周一', '1-2', '1-16'],
      ]));
      expect(_courseNotes(plain), ['1 高等数学']);
      expect(_sessionLines(plain.courses.single), ['1|1-2||1–16 周']);
      expect(plain.weeks, _weeks(1, 16));
      expect(plain.semesterStart, isNull);

      // 缺周次。
      expect(
        _errorMessage(() => parseXlsxTimetable(_xlsxOf([
              ['课程名称', '星期', '节次', '教室'],
              ['高数', '周一', '1-2', 'A101'],
            ]))),
        '缺「周次」列（表头要有一列叫 周次 / 上课周次 / 周）。',
      );
      // 缺节次。
      expect(
        _errorMessage(() => parseXlsxTimetable(_xlsxOf([
              ['课程名称', '星期', '周次', '教室'],
              ['高数', '周一', '1-16', 'A101'],
            ]))),
        '缺「节次」列（表头要有一列叫 节次 / 节次范围，或者拆成 开始节 和 结束节 两列）。',
      );
      // 报错行号按 sheet 行算：标题 1、表头 2、数据 3。
      expect(
        _errorMessage(() => parseXlsxTimetable(_xlsxOf([
              ['2026 秋季课表'],
              ['课程名称', '星期', '节次', '周次', '教室'],
              ['高数', '周八', '1-2', '1-16', 'A101'],
            ]))),
        '第 3 行「星期」看不懂，请检查这一列。',
      );

      // 说明表在前、课表缺「课名」：报通用错误，不回显工作表名、A1 标题或表头原文。
      final missingName = _buildXlsx([
        (name: '说明', rows: [
          ['2026-2027 学年第一学期课表'],
          ['本表由教务系统导出。'],
        ]),
        (name: '课表', rows: [
          ['班级', '星期', '节次', '周次'],
          ['2601', '周一', '1-2', '1-16'],
        ]),
      ]);
      final missingNameMsg = _errorMessage(() => parseXlsxTimetable(missingName));
      expect(missingNameMsg, contains('没有找到可用的课表工作表'));
      expect(missingNameMsg, contains('有工作表没认出表头'));
      expect(
        missingNameMsg,
        contains('有工作表缺「课名」列（表头要有一列叫 课程名称 / 课程 / 课名 / 名称）。'),
      );
      expect(missingNameMsg, contains('课程名称'));
      // 隐私：工作表名、A1 标题、当前表头原文都不能出现在错误提示里。
      expect(missingNameMsg, isNot(contains('工作表「')));
      expect(missingNameMsg, isNot(contains('2026-2027')));
      expect(missingNameMsg, isNot(contains('当前表头')));
      expect(missingNameMsg, isNot(contains('班级 / 星期 / 节次 / 周次')));

      // 表头只有「周」且星期、周次都没确定：不猜，提示改成「星期」和「周次」。
      final ambiguous = _errorMessage(() => parseXlsxTimetable(_xlsxOf([
            ['课程名称', '周', '节次', '教室'],
            ['高数', '周一', '1-2', 'A101'],
          ])));
      expect(ambiguous, contains('「周」'));
      expect(ambiguous, contains('「星期」'));
      expect(ambiguous, contains('「周次」'));
    });
  });

  group('空文件与坏文件', () {
    test('空 CSV / 空 xlsx / 坏 xlsx / 只有表头', () {
      // CSV：空串、纯空白、只有 BOM 或换行。
      for (final text in ['', '   ', '\r\n\t \n', '\uFEFF \r\n']) {
        expect(
          _errorMessage(() => parseCsvTimetable(text)),
          '这个文件是空的，请重新导出课表再试。',
        );
      }
      // CSV 只有表头（或表头 + 空行）。
      expect(
        _errorMessage(() => parseCsvTimetable('课程,星期,节次,周次,教室\r\n')),
        '表格里只有表头，没有课程行。',
      );
      expect(
        _errorMessage(
          () => parseCsvTimetable('\uFEFF课程,星期,节次,周次,教室\r\n\r\n\r\n'),
        ),
        '表格里只有表头，没有课程行。',
      );

      // xlsx：空字节；有效 xlsx 但一个单元格都没有（全空工作簿）。
      expect(
        _errorMessage(() => parseXlsxTimetable(<int>[])),
        '这个文件是空的，请重新导出课表再试。',
      );
      expect(
        _errorMessage(() => parseXlsxTimetable(Excel.createExcel().encode()!)),
        '这个文件是空的，请重新导出课表再试。',
      );
      // xlsx 只有表头。
      expect(
        _errorMessage(
          () => parseXlsxTimetable(_xlsxOf([
            ['课程名称', '星期', '节次', '周次', '教室'],
          ])),
        ),
        '表格里只有表头，没有课程行。',
      );

      // 坏字节 / 把 CSV 文本当 xlsx / 被截断的 xlsx → 统一中文提示，英文异常不进 message。
      const broken = '这个 .xlsx 文件打不开，可能已损坏或不是 Excel 文件（.xls 老格式请先另存为 .xlsx）。';
      for (final bytes in [
        <int>[1, 2, 3, 4, 5],
        utf8.encode('课程,星期,节次,周次,教室\r\n高数,周一,1-2,1-8,A101\r\n'),
        File('test/fixtures/other_school.xlsx').readAsBytesSync().sublist(0, 200),
      ]) {
        expect(_errorMessage(() => parseXlsxTimetable(bytes)), broken);
      }
    });
  });

  group('CSV 课表', () {
    test('other_school.csv：BOM/CRLF、引号内逗号，课程按首次出现顺序', () {
      final raw = File('test/fixtures/other_school.csv').readAsBytesSync();
      // fixture 本身确实带 UTF-8 BOM 与 CRLF（防止以后重新生成时丢掉）。
      expect(raw.sublist(0, 3), [0xEF, 0xBB, 0xBF]);
      expect(latin1.decode(raw), contains('\r\n'));

      final logs = <String>[];
      final table = parseCsvTimetable(utf8.decode(raw), log: logs.add);
      expect(_courseNotes(table), [
        '1 线性代数',
        '2 体育（足球，男生）',
        '3 大学物理',
        '4 程序设计基础',
        '5 学术英语',
        '6 心理健康',
      ]);
      expect(table.weeks, _weeks(1, 16));
      for (final course in table.courses) {
        expect(course.credits, '');
      }
      expect(table.semesterStart, isNull);
      expect(logs.any((m) => m.contains('CSV 表头在第 1 行')), isTrue);
      // 教师列（任课教师/老师）识别后丢弃，不会混进课名。
      expect(_courseNames(table).join('/'), isNot(contains('老师')));

      // 显式带 BOM 的字符串也照常读（不依赖 readAsStringSync 是否替我们去掉 BOM）。
      final withBom = parseCsvTimetable(
        '\uFEFF课程,周几,节次,周次,教室\r\n高数,周一,1-2,1-8,A101\r\n',
      );
      expect(_courseNotes(withBom), ['1 高数']);
    });

    test('other_school.csv：拆分节次列、同格并周、周日', () {
      final table = _csvFixture('other_school.csv');
      final byName = {for (final c in table.courses) c.name: c};

      expect(_sessionLines(byName['线性代数']!), [
        '1|1-2|教101|1–16 周',
        '3|1-2|教101|1–16 周',
      ]);
      expect(
        _sessionLines(byName['体育（足球，男生）']!),
        ['3|5-6|田径场|1–15 单周'],
      );
      expect(_sessionLines(byName['大学物理']!), [
        '4|7-8|实验楼305|4–15 周',
        '5|7-8|实验楼305|4–15 周',
      ]);
      expect(_sessionLines(byName['程序设计基础']!), ['2|3-4|计算机楼401|1–16 周']);
      // 学术英语两行：4-15 ∪ 1-8 = 1..15；同天同节同教室合并成一条 session。
      expect(_sessionLines(byName['学术英语']!), ['5|3-4|外语楼203|1–15 周']);
      // 周日 → day = 7。
      expect(_sessionLines(byName['心理健康']!), ['7|9-10|教201|4–15 周']);
    });

    test('CSV 引号：逗号、"" 转义、引号内换行；无逗号带 tab 按 tab 分隔', () {
      final table = parseCsvTimetable(
        '课程名称,星期,节次,周次,教室\r\n'
        '"体育（足球，男生）",周三,5-6,1-8,"田径场,东区"\r\n'
        '"讲座：""人工智能""前沿",周四,7-8,1-8,报告厅\r\n'
        '"跨学科\n创新课",周五,1-2,1-8,A101\r\n',
      );
      expect(_courseNames(table), [
        '体育（足球，男生）',
        '讲座："人工智能"前沿',
        '跨学科 创新课',
      ]);
      final byName = {for (final c in table.courses) c.name: c};
      // 引号里的逗号留在同一格：教室 / 课名都没被切成两列。
      expect(
        _sessionLines(byName['体育（足球，男生）']!),
        ['3|5-6|田径场,东区|1–8 周'],
      );
      // "" 转义成一个普通双引号（ASCII 引号原样保留）。
      expect(_sessionLines(byName['讲座："人工智能"前沿']!), ['4|7-8|报告厅|1–8 周']);
      // 引号内换行压成空格。
      expect(_sessionLines(byName['跨学科 创新课']!), ['5|1-2|A101|1–8 周']);

      // 第一条非空行没有逗号、只带 tab → 按 tab 分隔。
      final tsv = parseCsvTimetable(
        '课程名称\t星期\t节次\t周次\t教室\r\n高数\t周一\t1-2\t1-8\tA101\r\n',
      );
      expect(_courseNotes(tsv), ['1 高数']);
      expect(_sessionLines(tsv.courses.single), ['1|1-2|A101|1–8 周']);
    });

    test('CSV 表头：标题行与空行跳过，行号按记录计，只在第 1–10 个非空行里找', () {
      // 记录 1 = 标题、2 = 空行、3 = 表头、4 = 数据、5 = 空行、6 = 数据。
      final table = parseCsvTimetable(
        '2026 秋季课表\r\n'
        '\r\n'
        '课程,星期,节次,周次,教室\r\n'
        '软件工程,周一,1-2,1-8,A101\r\n'
        '\r\n'
        '创新创业,周二,3-4,1-8,A102\r\n',
      );
      expect(_courseNotes(table), ['1 软件工程', '2 创新创业']);
      expect(_sessionLines(table.courses[1]), ['2|3-4|A102|1–8 周']);

      // 行号跟着记录走：坏数据在第 6 条记录（中间空行也算记录号）。
      final msg = _errorMessage(() => parseCsvTimetable(
            '2026 秋季课表\r\n'
            '\r\n'
            '课程,星期,节次,周次,教室\r\n'
            '软件工程,周一,1-2,1-8,A101\r\n'
            '\r\n'
            '软件工程,周八,3-4,1-8,A101\r\n',
          ));
      expect(msg, '第 6 行「星期」看不懂，请检查这一列。');

      // 只有部分列有值也算数据行：只填了星期 → 报缺课名。
      expect(
        _errorMessage(
          () => parseCsvTimetable('课程,星期,节次,周次,教室\r\n,周一,,,\r\n'),
        ),
        '第 2 行缺「课名」。',
      );

      // 前 9 个非空行是说明、第 10 个非空行才是表头 → 仍在扫描范围内。
      String preamble(int lines) => [
            for (var i = 1; i <= lines; i++) '说明第 $i 行',
          ].join('\r\n');
      final ok = parseCsvTimetable(
        '${preamble(9)}\r\n课程,星期,节次,周次,教室\r\n软件工程,周一,1-2,1-8,A101\r\n',
      );
      expect(_courseNotes(ok), ['1 软件工程']);

      // 第 11 个非空行才出现表头 → 不再当表头，报没认出表头；第一行原文不回显。
      final tooLate = _errorMessage(() => parseCsvTimetable(
            '${preamble(10)}\r\n课程,星期,节次,周次,教室\r\n软件工程,周一,1-2,1-8,A101\r\n',
          ));
      expect(tooLate, contains('没认出 CSV 的表头'));
      expect(tooLate, contains('「课名」'));
      expect(tooLate, contains('课程名称'));
      expect(tooLate, isNot(contains('当前表头')));
      expect(tooLate, isNot(contains('说明第 1 行')));
    });

    test('CSV 列名别名与全角：节次范围/上课地点/任课教师/开始节+结束节、全角数字', () {
      // 节次范围 + 上课地点 + 任课教师 + 全角数字/全角逗号/全角波浪线。
      final table = parseCsvTimetable(
        '课程,星期,节次范围,上课周次,上课地点,任课教师\r\n'
        '高数,周一,第３，４节,１－１６,教101,张老师\r\n'
        '高数,周三,5～6,１－１６ 单周,教101,张老师\r\n'
        '英语,周二,1～2,４－１５,外语楼,李老师\r\n',
      );
      final byName = {for (final c in table.courses) c.name: c};
      expect(_courseNotes(table), ['1 高数', '2 英语']);
      expect(_sessionLines(byName['高数']!), [
        '1|3-4|教101|1–16 周',
        '3|5-6|教101|1–15 单周',
      ]);
      expect(_sessionLines(byName['英语']!), ['2|1-2|外语楼|4–15 周']);

      // 另一套别名：课名 / 地点 / 老师；全角横线的 １－２ 与 ４－１５。
      final place = parseCsvTimetable(
        '课名,星期,节次,周次,地点,老师\r\n'
        '高数,周一,１－２,４－１５,教101,张老师\r\n',
      );
      expect(_sessionLines(place.courses.single), ['1|1-2|教101|4–15 周']);
    });

    test('星期写法：中文/前缀/数字/英文大小写都认', () {
      const inputs = <String, int>{
        '周一': 1, '星期一': 1, '礼拜一': 1, '一': 1, '1': 1,
        '周二': 2, '星期二': 2, '二': 2, '2': 2,
        '周三': 3, '星期三': 3, '三': 3, '3': 3,
        '周四': 4, '星期四': 4, '四': 4, '4': 4,
        '周五': 5, '星期五': 5, '五': 5, '5': 5,
        '周六': 6, '星期六': 6, '六': 6, '6': 6,
        '周日': 7, '周天': 7, '星期日': 7, '星期天': 7, '礼拜天': 7,
        '日': 7, '天': 7, '七': 7, '7': 7,
        'Mon': 1, 'Monday': 1, 'MON': 1,
        'Tue': 2, 'Tues': 2, 'Tuesday': 2,
        'Wed': 3, 'Wednesday': 3,
        'Thu': 4, 'Thur': 4, 'Thurs': 4, 'Thursday': 4,
        'Fri': 5, 'Friday': 5,
        'Sat': 6, 'Saturday': 6,
        'Sun': 7, 'Sunday': 7,
      };
      final rows = <String>[];
      var i = 0;
      for (final entry in inputs.entries) {
        i++;
        rows.add('课$i,${entry.key},1-2,1-8,A101');
      }
      final table = parseCsvTimetable(
        '课程名称,星期,节次,周次,教室\r\n${rows.join('\r\n')}\r\n',
      );
      expect(table.courses.length, inputs.length);
      var index = 0;
      for (final entry in inputs.entries) {
        expect(
          table.courses[index].sessions.single.day,
          entry.value,
          reason: '星期「${entry.key}」应解析成 ${entry.value}',
        );
        index++;
      }
    });

    test('「周」的归属：只缺一列时补位，两列已定时忽略多余的「周」', () {
      // 缺星期：周 → 星期。
      final dayByZhou = parseCsvTimetable(
        '课程,周,节次,周次,教室\r\n高数,周一,1-2,1-8,A101\r\n',
      );
      expect(_sessionLines(dayByZhou.courses.single), ['1|1-2|A101|1–8 周']);

      // 缺周次：周 → 周次（周几 已经确定星期）。
      final weekByZhou = parseCsvTimetable(
        '课程,周几,周,节次,教室\r\n高数,周一,1-8,1-2,A101\r\n',
      );
      expect(_sessionLines(weekByZhou.courses.single), ['1|1-2|A101|1–8 周']);

      // 星期、周次都已有别名 → 多余的「周」列忽略（格子里写什么都不影响）。
      final extra = parseCsvTimetable(
        '课程,星期,周次,周,节次,教室\r\n高数,周一,1-8,别管我,1-2,A101\r\n',
      );
      expect(_sessionLines(extra.courses.single), ['1|1-2|A101|1–8 周']);

      // 星期、周次都没确定，只有一个「周」→ 不猜，提示把列名写成「星期」和「周次」。
      final ambiguous = _errorMessage(
        () => parseCsvTimetable('课程,周,节次,教室\r\n高数,周一,1-2,A101\r\n'),
      );
      expect(ambiguous, contains('「周」'));
      expect(ambiguous, contains('「星期」'));
      expect(ambiguous, contains('「周次」'));
    });

    test('缺列报错：课名、星期、周次、节次、开始节/结束节，并给可用表头名', () {
      // CSV 单缺课名：按「可用表头名」提示。
      expect(
        _errorMessage(
          () => parseCsvTimetable('班级,星期,节次,周次,教室\r\n2601,周一,1-2,1-8,A101\r\n'),
        ),
        '缺「课名」列（表头要有一列叫 课程名称 / 课程 / 课名 / 名称）。',
      );
      // 星期 + 周次同时缺：两个都列出来。
      expect(
        _errorMessage(() => parseCsvTimetable('课程名称,节次,教室\r\n高数,1-2,A101\r\n')),
        '缺「星期」「周次」列（表头要有一列叫 星期 / 周几 / 周；周次 / 上课周次 / 周）。',
      );
      // 只缺周次。
      expect(
        _errorMessage(() => parseCsvTimetable('课名,星期,节次,教室\r\n高数,周一,1-2,A101\r\n')),
        '缺「周次」列（表头要有一列叫 周次 / 上课周次 / 周）。',
      );
      // 只缺星期。
      expect(
        _errorMessage(() => parseCsvTimetable('课名,节次,周次,教室\r\n高数,1-2,1-16,A101\r\n')),
        '缺「星期」列（表头要有一列叫 星期 / 周几 / 周）。',
      );
      // 只缺节次。
      expect(
        _errorMessage(() => parseCsvTimetable('课名,星期,周次,教室\r\n高数,周一,1-16,A101\r\n')),
        '缺「节次」列（表头要有一列叫 节次 / 节次范围，或者拆成 开始节 和 结束节 两列）。',
      );
      // 拆列只有开始节 → 缺结束节。
      final noEnd = _errorMessage(
        () => parseCsvTimetable('课名,星期,开始节,周次\r\n高数,周一,1,1-16\r\n'),
      );
      expect(noEnd, contains('缺「结束节」列'));
      expect(noEnd, contains('开始节'));
      expect(noEnd, contains('节次 / 节次范围'));
      // 拆列只有结束节 → 缺开始节。
      final noStart = _errorMessage(
        () => parseCsvTimetable('课名,星期,结束节,周次\r\n高数,周一,2,1-16\r\n'),
      );
      expect(noStart, contains('缺「开始节」列'));
      expect(noStart, contains('结束节'));
      expect(noStart, contains('节次 / 节次范围'));
    });

    test('拆列节次：各自解析成整数、写反自动交换、非数字/超范围报「节次」', () {
      final table = parseCsvTimetable(
        '课程名称,星期,开始节,结束节,周次,教室\r\n'
        '课A,周一,3,4,1-8,A101\r\n'
        '课B,周二,6,5,1-8,A101\r\n'
        '课C,周三,第３节,４,1-8,A101\r\n'
        '课D,周四,12,12,1-8,A101\r\n',
      );
      final byName = {for (final c in table.courses) c.name: c};
      expect(_sessionLines(byName['课A']!), ['1|3-4|A101|1–8 周']);
      // 开始节 6、结束节 5 写反了 → 自动交换成 5–6。
      expect(_sessionLines(byName['课B']!), ['2|5-6|A101|1–8 周']);
      expect(_sessionLines(byName['课C']!), ['3|3-4|A101|1–8 周']);
      expect(_sessionLines(byName['课D']!), ['4|12-12|A101|1–8 周']);

      String err(String row) => _errorMessage(
            () => parseCsvTimetable(
              '课程名称,星期,开始节,结束节,周次,教室\r\n$row\r\n',
            ),
          );
      expect(
        err('课A,周一,abc,4,1-8,A101'),
        '第 2 行「节次」看不懂，请检查这一列。',
      );
      // 开始节里写区间不算整数 → 看不懂。
      expect(
        err('课A,周一,3,3-4,1-8,A101'),
        '第 2 行「节次」看不懂，请检查这一列。',
      );
      expect(
        err('课A,周一,3,13,1-8,A101'),
        '第 2 行「节次」超出范围，请检查这一列。',
      );
      expect(
        err('课A,周一,0,2,1-8,A101'),
        '第 2 行「节次」超出范围，请检查这一列。',
      );
    });

    test('行级报错带行号；数据行上限 200 行、201 行报错', () {
      String err(String rows) => _errorMessage(
            () => parseCsvTimetable('课程名称,星期,节次,周次,教室\r\n$rows'),
          );

      expect(err(',周一,1-2,1-16,A101\r\n'), '第 2 行缺「课名」。');
      expect(
        err('高数,周八,1-2,1-16,A101\r\n'),
        '第 2 行「星期」看不懂，请检查这一列。',
      );
      expect(
        err('高数,,1-2,1-16,A101\r\n'),
        '第 2 行「星期」看不懂，请检查这一列。',
      );
      expect(
        err('高数,周一,abc,1-16,A101\r\n'),
        '第 2 行「节次」看不懂，请检查这一列。',
      );
      // 逗号列表必须连续：3,5 不连续 → 看不懂（字段带引号，避免被 CSV 切成两列）。
      expect(
        err('高数,周一,"3,5",1-16,A101\r\n'),
        '第 2 行「节次」看不懂，请检查这一列。',
      );
      expect(
        err('高数,周一,13,1-16,A101\r\n'),
        '第 2 行「节次」超出范围，请检查这一列。',
      );
      expect(
        err('高数,周一,1-13,1-16,A101\r\n'),
        '第 2 行「节次」超出范围，请检查这一列。',
      );
      expect(
        err('高数,周一,0-2,1-16,A101\r\n'),
        '第 2 行「节次」超出范围，请检查这一列。',
      );
      expect(
        err('高数,周一,1-2,xyz,A101\r\n'),
        '第 2 行「周次」看不懂，请检查这一列。',
      );
      expect(
        err('高数,周一,1-2,,A101\r\n'),
        '第 2 行「周次」看不懂，请检查这一列。',
      );
      // 周次超出 1..53 也算看不懂（复用 parseWeeksText）。
      expect(
        err('高数,周一,1-2,1-99,A101\r\n'),
        '第 2 行「周次」看不懂，请检查这一列。',
      );
      // 行号跟着记录走：第 2 行正常、第 3 行坏节次 → 报第 3 行。
      expect(
        err('高数,周一,1-2,1-16,A101\r\n英语,周二,zz,1-16,A101\r\n'),
        '第 3 行「节次」看不懂，请检查这一列。',
      );

      // 数据行上限：200 行可以导入，201 行报「表格行数太多」。
      String csv(int dataRows) {
        final lines = <String>['课程名称,星期,节次,周次,教室'];
        for (var i = 1; i <= dataRows; i++) {
          lines.add('课程$i,周一,1-2,1-8,A101');
        }
        return '${lines.join('\r\n')}\r\n';
      }

      final full = parseCsvTimetable(csv(200));
      expect(full.courses.length, 200);
      expect(full.courses.first.name, '课程1');
      expect(full.courses.last.name, '课程200');
      expect(full.courses.last.note, 200);
      expect(
        _errorMessage(() => parseCsvTimetable(csv(201))),
        '表格行数太多（超过 200 行），请只保留课表部分再导入。',
      );
      // 中间夹空行不算数据行：200 条数据 + 空行仍可导入。
      final withBlanks = StringBuffer('课程名称,星期,节次,周次,教室\r\n');
      for (var i = 1; i <= 200; i++) {
        withBlanks.write('课程$i,周一,1-2,1-8,A101\r\n');
        if (i % 50 == 0) withBlanks.write('\r\n');
      }
      expect(parseCsvTimetable(withBlanks.toString()).courses.length, 200);
    });

    test('同名课：同格并周、不同教室/节次分开、session 按星期/节次排序', () {
      final table = parseCsvTimetable(
        '课程名称,星期,节次,周次,教室\r\n'
        '数学,周三,3-4,1-8,B202\r\n'
        '数学,周一,1-2,1-8,A101\r\n'
        '数学,周一,1-2,9-16,A101\r\n'
        '数学,周一,1-2,1-8,A102\r\n'
        '数学,周五,5-6,1-8,\r\n'
        '语文,周三,1-2,1-8,A101\r\n'
        '数学,周一,5-6,1-8,A101\r\n',
      );
      // 课程按首次出现顺序：数学先出现，语文后出现 → note 1、2。
      expect(_courseNotes(table), ['1 数学', '2 语文']);
      // 同天同节同教室（周一 1-2 教 A101）：周次取并集 1–16；不同教室各成一条 session；
      // 排序按 星期 → 开始节 → 结束节，再按教室。
      expect(_sessionLines(table.courses[0]), [
        '1|1-2|A101|1–16 周',
        '1|1-2|A102|1–8 周',
        '1|5-6|A101|1–8 周',
        '3|3-4|B202|1–8 周',
        '5|5-6||1–8 周',
      ]);
      expect(_sessionLines(table.courses[1]), ['3|1-2|A101|1–8 周']);
      expect(table.weeks, _weeks(1, 16));
    });
  });

  group('隐私：行级错误与 CSV 表头不再回显原文', () {
    const personName = '张三';
    const studentId = '00000000';
    const sheetName = '占位姓名_00000000';
    const title = '2026 秋季课表 张三 00000000';

    const weekdayError = '「星期」看不懂，请检查这一列。';
    const weekError = '「周次」看不懂，请检查这一列。';
    const periodError = '「节次」看不懂，请检查这一列。';
    const periodRangeError = '「节次」超出范围，请检查这一列。';

    /// 错误与日志里都不能出现：占位姓名/学号、敏感表名、A1 标题原文、
    /// 中文左双引号（旧文案的回显标记）、「当前表头」与敏感表名日志格式。
    void expectNoRaw(String text) {
      for (final forbidden in [
        personName,
        studentId,
        sheetName,
        title,
        '2026 秋季课表',
        '“',
        '当前表头',
        '工作表「',
      ]) {
        expect(text, isNot(contains(forbidden)), reason: forbidden);
      }
    }

    test('xlsx 坏行：坏格放姓名/学号，错误只报行号+字段名，日志不含表名/A1', () {
      List<int> book(List<String?> row) => _buildXlsx([
            (
              name: sheetName,
              rows: [
                [title],
                ['课程名称', '星期', '节次', '周次', '教室'],
                row,
              ],
            ),
          ]);

      final cases = <({List<String?> row, String expected})>[
        (
          row: ['高数', personName, '1-2', '1-16', studentId],
          expected: '第 3 行$weekdayError',
        ),
        (
          row: ['高数', '周一', '1-2', personName, studentId],
          expected: '第 3 行$weekError',
        ),
        (
          row: ['高数', '周一', personName, '1-16', studentId],
          expected: '第 3 行$periodError',
        ),
        (
          row: ['高数', '周一', '13', '1-16', '$personName$studentId'],
          expected: '第 3 行$periodRangeError',
        ),
      ];
      for (final c in cases) {
        final result = _errorAndLogs(
          (log) => parseXlsxTimetable(book(c.row), log: log),
        );
        expect(result.message, c.expected);
        expectNoRaw(result.message);
        expectNoRaw(result.logs.join('\n'));
        expect(result.logs, contains('使用第 1 个工作表的表头（第 2 行）'));
      }

      // 解析成功时，日志同样不回声敏感工作表名与 A1 标题。
      final logs = <String>[];
      final table = parseXlsxTimetable(
        _buildXlsx([
          (
            name: sheetName,
            rows: [
              [title],
              ['课程名称', '星期', '节次', '周次', '教室'],
              ['高数', '周一', '1-2', '1-16', 'A101'],
            ],
          ),
        ]),
        log: logs.add,
      );
      expect(_courseNotes(table), ['1 高数']);
      expect(logs, contains('使用第 1 个工作表的表头（第 2 行）'));
      expectNoRaw(logs.join('\n'));
    });

    test('CSV 坏行：坏格放姓名/学号，错误只报行号+字段名，表头日志不含原文', () {
      const header = '课程名称,星期,节次,周次,教室';
      String csv(List<String> row) => '$title\r\n$header\r\n${row.join(',')}\r\n';

      final cases = <({List<String> row, String expected})>[
        (
          row: ['高数', personName, '1-2', '1-16', studentId],
          expected: '第 3 行$weekdayError',
        ),
        (
          row: ['高数', '周一', '1-2', personName, studentId],
          expected: '第 3 行$weekError',
        ),
        (
          row: ['高数', '周一', studentId, '1-16', personName],
          expected: '第 3 行$periodError',
        ),
        (
          row: ['高数', '周一', '13', '1-16', '$personName$studentId'],
          expected: '第 3 行$periodRangeError',
        ),
      ];
      for (final c in cases) {
        final result = _errorAndLogs(
          (log) => parseCsvTimetable(csv(c.row), log: log),
        );
        expect(result.message, c.expected);
        expectNoRaw(result.message);
        expectNoRaw(result.logs.join('\n'));
        expect(result.logs, ['CSV 表头在第 2 行']);
      }
    });

    test('CSV 坏表头：不回显第一行标题/当前表头，日志为空', () {
      final result = _errorAndLogs(
        (log) => parseCsvTimetable(
          '$title\r\n姓名,学号,备注\r\n$personName,$studentId,说明第 1 行\r\n',
          log: log,
        ),
      );
      expect(
        result.message,
        '没认出 CSV 的表头（前 10 个非空行里要有 课程名称 / 课程 / 课名 / 名称、'
        '星期 / 周几、节次 / 节次范围、周次 / 上课周次 这类列名，缺「课名」列）。',
      );
      expect(result.message, isNot(contains('说明第 1 行')));
      expectNoRaw(result.message);
      expect(result.logs, isEmpty);
    });

    test('CSV 表头日志只报行号，不回显标题/表头原文', () {
      final logs = <String>[];
      final table = parseCsvTimetable(
        '$title\r\n课程名称,星期,节次,周次,教室\r\n高数,周一,1-2,1-16,$studentId\r\n',
        log: logs.add,
      );
      expect(_courseNotes(table), ['1 高数']);
      expect(logs, ['CSV 表头在第 2 行', '解析到 1 门课、1 行数据、16 个教学周']);
      expectNoRaw(logs.join('\n'));
    });
  });
}
