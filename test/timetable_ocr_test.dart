import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/domain/timetable/cell_segmenter.dart';
import 'package:student_overview/domain/timetable/course_lexicon.dart';
import 'package:student_overview/domain/timetable/course_merger.dart';
import 'package:student_overview/domain/timetable/course_parser.dart';
import 'package:student_overview/domain/timetable/ocr_engine.dart';
import 'package:student_overview/domain/timetable/ocr_geometry.dart';
import 'package:student_overview/domain/timetable/period_times.dart';
import 'package:student_overview/domain/timetable/timetable_importer.dart';

List<OcrWord> headerWords({double y = 100}) {
  const names = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
  return [
    for (var i = 0; i < names.length; i++)
      OcrWord(names[i], 90.0 + i * 160, y, 130.0 + i * 160, y + 30),
  ];
}

List<OcrWord> rowWords(List<int> indices) => [
      for (final i in indices) OcrWord('$i', 20, 160.0 + (i - 1) * 200, 45, 190.0 + (i - 1) * 200),
    ];

void main() {
  group('网格识别', () {
    test('七天 + 节次能搭出网格', () {
      final grid = GridGeometry.detect(
        [...headerWords(), ...rowWords([1, 2, 3])],
        imageWidth: 1200,
        imageHeight: 1000,
      );
      expect(grid, isNotNull);
      expect(grid!.columns.length, 7);
      expect(grid.columns.first.weekday, 1);
      expect(grid.columns.last.weekday, 7);
      expect(grid.rows.length, 3);
      expect(grid.rows.first.index, 1);
      // 列边界应该落在两列的中间
      expect(grid.columns[1].left, closeTo(230, 40));
    });

    test('节次编号跳号时按 y 顺序重新编号，不照抄印的数字', () {
      // 有的课表把第 11 节印成 15（下午/晚上单独编号），照抄会让后面全错位。
      // 这里按「五行等距」摆位置，只有印出来的数字是乱的。
      const labels = [1, 2, 3, 15, 11];
      final grid = GridGeometry.detect(
        [
          ...headerWords(),
          for (var i = 0; i < labels.length; i++)
            OcrWord('${labels[i]}', 20, 160.0 + i * 200, 45, 190.0 + i * 200),
        ],
        imageWidth: 1200,
        imageHeight: 1400,
      );
      expect(grid!.rows.map((r) => r.index), [1, 2, 3, 4, 5]);
      expect(
        grid.rows.map((r) => r.center).toList(),
        orderedEquals([...grid.rows.map((r) => r.center)]..sort()),
      );
    });

    test('节次数字漏认时按行距把中间的行补齐', () {
      // t8 那种：6/7/8/9 四个数字全没认出来，5 之后直接接着 10。
      // 只按认出来的数字建行会得到 7 行，整张表从第 6 行开始整体串位一格。
      const ys = <int, double>{
        1: 500,
        2: 660,
        3: 820,
        4: 980,
        5: 1140,
        10: 1940,
        11: 2100,
      };
      final words = [
        ...headerWords(y: 300),
        for (final e in ys.entries) OcrWord('${e.key}', 20, e.value, 45, e.value + 30),
      ];
      final grid = GridGeometry.detect(words, imageWidth: 1200, imageHeight: 2400);
      expect(grid, isNotNull);
      expect(grid!.rows.length, 11);
      expect(grid.rows.map((r) => r.index), List.generate(11, (i) => i + 1));
      // 补出来的空行要和认出来的行等高，不能挤在一起
      for (var i = 1; i < grid.rows.length; i++) {
        expect(grid.rows[i].center - grid.rows[i - 1].center, closeTo(160, 8));
      }
    });

    test('没有星期表头时靠课程块推列，并标记为 inferred', () {
      final grid = GridGeometry.detect(
        rowWords([1, 2, 3]),
        imageWidth: 1200,
        imageHeight: 1000,
      );
      expect(grid, isNotNull);
      expect(grid!.inferredColumns, isTrue);
      expect(grid.columns.length, 7);
      expect(grid.columns.first.weekday, 1);
      expect(grid.columns.last.weekday, 7);
      // 七列等宽、首尾相接
      final w = grid.columns.first.right - grid.columns.first.left;
      expect(grid.columns[3].right - grid.columns[3].left, closeTo(w, 1));
      expect(grid.columns[3].left, closeTo(grid.columns[2].right, 0.001));
    });
  });

  group('课程文字清洗', () {
    const parser = CourseTextParser();

    test('课程名 + @教学楼 + 教室', () {
      final c = parser.parse(
        weekday: 2,
        startMin: 600,
        endMin: 720,
        lines: ['高等代数A1', '@综合教学楼', 'A101'],
      )!;
      expect(c.title, '高等代数A1');
      expect(c.location, contains('综合教学楼'));
      expect(c.location, contains('A101'));
    });

    test('没有 @ 也能认出地点行，不会并进课程名', () {
      final c = parser.parse(
        weekday: 3,
        startMin: 600,
        endMin: 720,
        lines: ['体育一基础1', '体育中心田径场'],
      )!;
      expect(c.title, '体育一基础1');
      expect(c.location, '体育中心田径场');
      expect(c.isPe, isTrue);
      expect(c.peOutdoor, isTrue);
    });

    test('被截断的课程名按词库补全，纯符号行丢掉', () {
      final c = parser.parse(
        weekday: 4,
        startMin: 480,
        endMin: 570,
        lines: ['|', '习近平新时代中国特…', '综合教学楼1...'],
      )!;
      expect(c.title, '习近平新时代中国特色社会主义思想概论');
      expect(c.location, '综合教学楼1');
    });

    test('@ 是课名的终点：课名折行也不会把「数A1」当成地点', () {
      // 这是真实截图 t2 周一 3-4 节那一块：课名折成「高等代 / 数A1」，
      // 地点折成「@综合 / 教学1…」。旧版把「数A1」判成地点，
      // 课名拼成了「高等代教学1」。
      final c = parser.parse(
        weekday: 1,
        startMin: 10 * 60 + 5,
        endMin: 11 * 60 + 40,
        lines: ['高等代', '数A1', '@综合', '教学1…'],
      )!;
      expect(c.title, '高等代数A1');
      expect(c.location, '综合教学1');
    });

    test('没有 @ 时用词库把已知课名和地点切开', () {
      final c = parser.parse(
        weekday: 4,
        startMin: 480,
        endMin: 570,
        lines: ['信息检索综合教学楼1号楼综351'],
      )!;
      expect(c.title, '信息检索');
      expect(c.location, '综合教学楼1号楼综351');
    });

    test('没有 @ 时课号 A1 也不会被当成地点', () {
      final c = parser.parse(
        weekday: 1,
        startMin: 10 * 60 + 5,
        endMin: 11 * 60 + 40,
        lines: ['高等代', '数A1', '综合教学楼1'],
      )!;
      expect(c.title, '高等代数A1');
      expect(c.location, '综合教学楼1');
    });

    test('词库外的课名仍按原算法：首行课名、后面像地点的行是地点', () {
      final c = parser.parse(
        weekday: 5,
        startMin: 480,
        endMin: 570,
        lines: ['某某专业前沿讲座2', '综合教学楼101'],
      )!;
      expect(c.title, '某某专业前沿讲座2');
      expect(c.location, '综合教学楼101');
    });

    test('全空返回 null', () {
      expect(parser.parse(weekday: 1, startMin: 0, endMin: 45, lines: ['|', '…']), isNull);
    });
  });

  group('课程名词库', () {
    test('覆盖足够多的常见课，且长名优先匹配', () {
      expect(courseNames.length, greaterThan(400));
      final m = CourseLexicon.matchPrefix('大学物理实验A（上）@实验楼')!;
      expect(m.name, '大学物理实验');
      expect(m.consumed, '大学物理实验A（上）'.length);
    });

    test('课号后缀一起吃掉：高等数学A2 / 大学英语（一）', () {
      expect(CourseLexicon.matchPrefix('高等数学A2')!.consumed, '高等数学A2'.length);
      expect(CourseLexicon.matchPrefix('大学英语（一）')!.consumed, '大学英语（一）'.length);
    });

    test('截断的课名只在唯一命中时补全', () {
      expect(CourseLexicon.complete('习近平新时代中国特'), '习近平新时代中国特色社会主义思想概论');
      // 「法学」能开头的课名不止一条，宁可不补
      expect(CourseLexicon.complete('体育'), isNull);
    });

    test('错两个字也能纠回来：马克思主又基孕原里', () {
      expect(CourseLexicon.fuzzy('马克思主又基孕原里'), '马克思主义基本原理');
    });

    test('课号不参与模糊匹配：数学分新A1 → 数学分析A1', () {
      expect(CourseLexicon.fuzzy('数学分新A1'), '数学分析A1');
      expect(CourseLexicon.fuzzy('高等代4'), '高等代数4');
    });

    test('词库里没有的课不乱纠', () {
      expect(CourseLexicon.fuzzy('火锅烹饪艺术'), isNull);
      expect(CourseLexicon.fuzzy('量子计算机导论'), isNull);
    });

    test('只差课号字的不纠：体育四基础 不等于 体育一基础', () {
      expect(CourseLexicon.fuzzy('体育四基础'), isNull);
    });

    test('已经精确命中的不动', () {
      expect(CourseLexicon.fuzzy('高等数学'), isNull);
    });
  });

  group('节次时间', () {
    test('缺时间列时用兜底作息：第 3 节 10:05 开始', () {
      final span = spanFor(1, 3, 3, const [])!;
      expect(span.startMin, 10 * 60 + 5);
      expect(span.endMin, 10 * 60 + 50);
    });

    test('跨两节合并成一段', () {
      final span = spanFor(2, 3, 4, const [])!;
      expect(span.startMin, 10 * 60 + 5);
      expect(span.endMin, 11 * 60 + 40);
    });

    test('图上有时间就按图上的算', () {
      final grid = GridGeometry.detect(
        [...headerWords(), ...rowWords([1, 2, 3]), ...rowWords([1, 2, 3])],
        imageWidth: 1200,
        imageHeight: 1000,
      )!;
      final words = [
        OcrWord('08:00', 60, 150, 100, 180),
        OcrWord('10:05', 60, 355, 100, 385),
        OcrWord('13:30', 60, 555, 100, 585),
        OcrWord('15:35', 60, 755, 100, 785),
      ];
      final times = detectPeriodTimes(words, grid);
      expect(times, isNotEmpty);
      expect(times.first.startMin, 8 * 60);
    });

    test('一行里上下写两个时间时，是这一节的起止，不是两节', () {
      final grid = GridGeometry.detect(
        [...headerWords(), ...rowWords([1, 2, 3])],
        imageWidth: 1200,
        imageHeight: 1000,
      )!;
      // 一行的上下各一个时间：08:30 贴行顶、09:10 贴行底
      final top = grid.rows.first.center;
      final words = <OcrWord>[
        for (var i = 0; i < grid.rows.length; i++) ...[
          OcrWord('0${8 + i}:30', 60, grid.rows[i].center - 30, 100,
              grid.rows[i].center - 5),
          OcrWord('0${8 + i}:70', 60, grid.rows[i].center + 5, 100,
              grid.rows[i].center + 30),
        ],
      ];
      expect(top, isNotNull);
      final times = detectPeriodTimes(words, grid);
      expect(times.length, grid.rows.length);
      expect(times.first.startMin, 8 * 60 + 30);
      expect(times.first.endMin, 9 * 60 + 10);
    });

    test('OCR 把 0 认成 O 时，时间照样认得出来', () {
      final grid = GridGeometry.detect(
        [...headerWords(), ...rowWords([1, 2, 3])],
        imageWidth: 1200,
        imageHeight: 1000,
      )!;
      final words = <OcrWord>[
        for (var i = 0; i < grid.rows.length; i++) ...[
          OcrWord('${'${8 + i}'.padLeft(2, '0')}:30', 60,
              grid.rows[i].center - 30, 100, grid.rows[i].center - 5),
          OcrWord('O${'${8 + i}'.padLeft(2, '0')}:50', 60,
              grid.rows[i].center + 5, 100, grid.rows[i].center + 30),
        ],
      ];
      final times = detectPeriodTimes(words, grid);
      expect(times.length, grid.rows.length);
      expect(times.first.startMin, 8 * 60 + 30);
      expect(times.first.endMin, 8 * 60 + 50);
      expect(times[1].startMin, 9 * 60 + 30);
      expect(times[1].endMin, 9 * 60 + 50);
    });
  });

  group('课程块切分', () {
    ({Uint8List rgba, int w, int h}) canvas() {
      const w = 200;
      const h = 300;
      return (rgba: Uint8List(w * h * 4)..fillRange(0, w * h * 4, 255), w: w, h: h);
    }

    void paint(Uint8List rgba, int w, int x0, int y0, int x1, int y1, int r, int g, int b) {
      for (var y = y0; y < y1; y++) {
        for (var x = x0; x < x1; x++) {
          final i = (y * w + x) * 4;
          rgba[i] = r;
          rgba[i + 1] = g;
          rgba[i + 2] = b;
        }
      }
    }

    const grid = GridGeometry(
      columns: [GridColumn(weekday: 1, left: 10, right: 70)],
      rows: [
        GridRow(index: 1, center: 70, top: 40, bottom: 100),
        GridRow(index: 2, center: 120, top: 100, bottom: 160),
      ],
      imageWidth: 200,
      imageHeight: 300,
      headerBottom: 30,
    );

    test('有底色的格子切出来，一节一行', () {
      final c = canvas();
      paint(c.rgba, c.w, 12, 42, 68, 98, 150, 180, 220);
      final cells = const CellSegmenter().detect(c.rgba, width: c.w, height: c.h, grid: grid);
      expect(cells.length, 1);
      expect(cells.first.weekday, 1);
      expect(cells.first.rowFrom, 1);
      expect(cells.first.rowTo, 1);
    });

    test('相邻两节同色合成一门连堂课', () {
      final c = canvas();
      paint(c.rgba, c.w, 12, 42, 68, 158, 150, 180, 220);
      final cells = const CellSegmenter().detect(c.rgba, width: c.w, height: c.h, grid: grid);
      expect(cells.length, 1);
      expect(cells.first.rowFrom, 1);
      expect(cells.first.rowTo, 2);
    });

    test('相邻两节不同色是两门课', () {
      final c = canvas();
      paint(c.rgba, c.w, 12, 42, 68, 98, 150, 180, 220);
      paint(c.rgba, c.w, 12, 102, 68, 158, 240, 190, 150);
      final cells = const CellSegmenter().detect(c.rgba, width: c.w, height: c.h, grid: grid);
      expect(cells.length, 2);
      expect(cells.map((e) => e.rowFrom), [1, 2]);
    });

    test('白底上没有课的地方切不出东西', () {
      final c = canvas();
      expect(const CellSegmenter().detect(c.rgba, width: c.w, height: c.h, grid: grid), isEmpty);
    });

    test('同一门课跨两节、中间是白色文字行，不能切开', () {
      // 真实的课表里跨节的大课中间会有一行白字（课名/地点），
      // 白字只覆盖行宽的一部分，不是整条贯通的白缝。
      final c = canvas();
      paint(c.rgba, c.w, 12, 42, 68, 158, 150, 180, 220);
      paint(c.rgba, c.w, 14, 96, 40, 103, 255, 255, 255);
      final cells = const CellSegmenter().detect(c.rgba, width: c.w, height: c.h, grid: grid);
      expect(cells.length, 1);
      expect(cells.first.rowFrom, 1);
      expect(cells.first.rowTo, 2);
    });

    test('同一门课跨两节但中间有一条贯通的浅缝，切成两门', () {
      // t2/t3 那种课表：页面底色不是纯白（#F5F6F8），缝也不白，
      // 只比块底色亮一点，所以判据要用「比块底色亮」而不是「>235 算白」。
      final c = canvas();
      paint(c.rgba, c.w, 12, 42, 68, 158, 150, 180, 220);
      paint(c.rgba, c.w, 0, 98, 200, 106, 245, 246, 248);
      final cells = const CellSegmenter().detect(c.rgba, width: c.w, height: c.h, grid: grid);
      expect(cells.length, 2);
      expect(cells.map((e) => e.rowFrom), [1, 2]);
    });
  });

  group('词库纠错与续行', () {
    const parser = CourseTextParser();

    test('认错一个字也能按词库纠回来', () {
      final a = parser.parse(
        weekday: 2,
        startMin: 15 * 60 + 35,
        endMin: 17 * 60 + 5,
        lines: ['数学分新A1', '@综合教学1'],
      )!;
      expect(a.title, '数学分析A1');

      final b = parser.parse(
        weekday: 3,
        startMin: 10 * 60 + 5,
        endMin: 11 * 60 + 40,
        lines: ['窩等代数A1', '@综合教学1'],
      )!;
      expect(b.title, '高等代数A1');
    });

    test('词库外的课名不会被纠成别的课', () {
      final c = parser.parse(
        weekday: 6,
        startMin: 10 * 60 + 5,
        endMin: 11 * 60 + 40,
        lines: ['智能建造导论', '@综合教学1'],
      )!;
      expect(c.title, '智能建造导论');
    });

    test('以 @ 开头的半块是地点续行，不是一门叫「综合教学1」的课', () {
      final c = parser.parse(
        weekday: 2,
        startMin: 16 * 60 + 25,
        endMin: 17 * 60 + 5,
        lines: ['@综合教学1…'],
      )!;
      expect(c.title, isEmpty);
      expect(c.location, '综合教学1');

      final merged = CourseTextParser.merge(const [
        ParsedCourse(
          weekday: 2,
          startMin: 15 * 60 + 35,
          endMin: 16 * 60 + 20,
          title: '数学分析A1',
        ),
        ParsedCourse(
          weekday: 2,
          startMin: 16 * 60 + 25,
          endMin: 17 * 60 + 5,
          title: '',
          location: '综合教学1',
        ),
      ]);
      expect(merged.length, 1);
      expect(merged.single.title, '数学分析A1');
      expect(merged.single.location, '综合教学1');
      expect(merged.single.endMin, 17 * 60 + 5);
    });

    test('同一门课被切成两半时，后半是地点不是新的一门课', () {
      final merged = CourseTextParser.merge(const [
        ParsedCourse(
          weekday: 2,
          startMin: 15 * 60 + 35,
          endMin: 16 * 60 + 20,
          title: '数学分析A1',
        ),
        ParsedCourse(
          weekday: 2,
          startMin: 16 * 60 + 25,
          endMin: 17 * 60 + 5,
          title: '综合教学1',
        ),
      ]);
      expect(merged.length, 1);
      expect(merged.single.title, '数学分析A1');
      expect(merged.single.location, '综合教学1');
      expect(merged.single.startMin, 15 * 60 + 35);
      expect(merged.single.endMin, 17 * 60 + 5);
    });
  });

  group('别的学校那种排版', () {
    const parser = CourseTextParser();

    test('课号单独一行时并回课名，不要当成地点', () {
      final c = parser.parse(
        weekday: 2,
        startMin: 8 * 60 + 30,
        endMin: 9 * 60 + 55,
        lines: ['大学英语', 'B1', 'C-5-445'],
      )!;
      expect(c.title, '大学英语B1');
      expect(c.location, 'C-5-445');
    });

    test('教学班信息不算课名', () {
      final c = parser.parse(
        weekday: 1,
        startMin: 10 * 60 + 15,
        endMin: 11 * 60 + 40,
        lines: ['高等数学A1,26级电子2班)', 'C-5-232'],
      )!;
      expect(c.title, '高等数学A1');
      expect(c.location, 'C-5-232');
    });

    test('没有写地点时地点留空，不要硬凑', () {
      final c = parser.parse(
        weekday: 2,
        startMin: 20 * 60 + 30,
        endMin: 21 * 60 + 10,
        lines: ['形势与政策1'],
      )!;
      expect(c.title, '形势与政策1');
      expect(c.location, isEmpty);
    });

    test('体育课只写了「体育俱乐部」也能认出是体育', () {
      final c = parser.parse(
        weekday: 2,
        startMin: 17 * 60 + 15,
        endMin: 18 * 60 + 40,
        lines: ['体育俱乐部1', '北区运动场高尔夫球场'],
      )!;
      expect(c.isPe, isTrue);
      expect(c.peOutdoor, isTrue);
      expect(c.location, '北区运动场高尔夫球场');
    });

    test('房号串进课名开头时剥掉：C-5-355计算与人工智能基础A', () {
      final c = parser.parse(
        weekday: 4,
        startMin: 9 * 60 + 15,
        endMin: 11 * 60 + 40,
        lines: ['C-5-355计算与人工智能基础A机房', '@C-5-361'],
      )!;
      expect(c.title.contains('C-5-355'), isFalse);
      expect(c.title, startsWith('计算与人工智能基础A'));
      expect(c.location, 'C-5-361');
    });

    test('讲台房号单独成条时并回上一门课当地点', () {
      final merged = CourseTextParser.merge([
        const ParsedCourse(
          weekday: 3,
          startMin: 19 * 60,
          endMin: 19 * 60 + 45,
          title: '大学生心理健康教育',
          location: '',
        ),
        const ParsedCourse(
          weekday: 3,
          startMin: 19 * 60 + 45,
          endMin: 20 * 60 + 20,
          title: 'C-5-107',
          location: '',
        ),
      ]);
      expect(merged.length, 1);
      expect(merged.first.location, 'C-5-107');
      expect(merged.first.endMin, 20 * 60 + 20);
    });

    test('同一个块被切成两半时按词库拼回去', () {
      final merged = CourseTextParser.merge([
        const ParsedCourse(
          weekday: 1,
          startMin: 15 * 60 + 45,
          endMin: 16 * 60 + 25,
          title: '马克思主',
          location: '',
        ),
        const ParsedCourse(
          weekday: 1,
          startMin: 16 * 60 + 30,
          endMin: 17 * 60 + 10,
          title: '义基本原理',
          location: 'C-5-447',
        ),
      ]);
      expect(merged.length, 1);
      expect(merged.first.title, '马克思主义基本原理');
      expect(merged.first.location, 'C-5-447');
      expect(merged.first.startMin, 15 * 60 + 45);
      expect(merged.first.endMin, 17 * 60 + 10);
    });
  });

  group('同课投票与碎片合并（B）', () {
    const merger = CourseMerger();

    ParsedCourse c(int wd, int start, int end, String title, [String loc = '']) =>
        ParsedCourse(weekday: wd, startMin: start, endMin: end, title: title, location: loc);

    test('两块只剩半截名字时拼成一门课', () {
      final out = merger.unify([
        c(2, 945, 985, '马克思主', 'C-5-447'),
        c(2, 990, 1030, '又基孕原里', 'C-5-447'),
      ]);
      expect(out.length, 1);
      expect(out.first.title, '马克思主义基本原理');
      expect(out.first.startMin, 945);
      expect(out.first.endMin, 1030);
    });

    test('完整课名把另一天的碎片补齐', () {
      final out = merger.unify([
        c(1, 945, 1030, '马克思主义基本原理', 'C-5-447'),
        c(3, 945, 1030, '又基孕原里', 'C-5-447'),
      ]);
      expect(out.length, 2);
      expect(out.every((x) => x.title == '马克思主义基本原理'), isTrue);
    });

    test('同一门课上两次仍是两节，不同课号不合并', () {
      final out = merger.unify([
        c(1, 615, 700, '高等数学A1'),
        c(3, 615, 700, '高等数学A1'),
        c(2, 615, 700, '高等数学A2'),
      ]);
      expect(out.length, 3);
    });

    test('相邻的不同课不会被误并', () {
      final names = [
        '高等数学A1',
        '大学物理B1',
        '大学英语B1',
        '线性代数',
        '概率论与数理统计',
        '马克思主义基本原理',
        '数据结构',
        '大学化学',
        '工程制图',
      ];
      final out = merger.unify([
        for (var i = 0; i < names.length; i++) c(1, 480 + i * 45, 520 + i * 45, names[i]),
      ]);
      expect(out.length, names.length);
    });

    test('库外课程互不相干', () {
      final out = merger.unify([
        c(1, 615, 700, '数据可视化入门', 'A-101'),
        c(2, 615, 700, '数字媒体设计', 'A-102'),
      ]);
      expect(out.length, 2);
    });

    test('缩写与全称在同一时段合成一门', () {
      final out = merger.unify([
        c(5, 885, 925, '大学物理实验B17', ''),
        c(5, 930, 1030, '大物实验', '室'),
      ]);
      expect(out.length, 1);
      expect(out.first.title, '大学物理实验B17');
      expect(out.first.endMin, 1030);
    });

    test('同名两段隔一个空节不合并（n06 周四 5-6 与 7-8）', () {
      final out = merger.unify([
        c(4, 14 * 60, 15 * 60 + 5, 'C语言程序设计'),
        c(4, 15 * 60 + 35, 17 * 60 + 10, 'C语言程序设计'),
      ]);
      expect(out.length, 2);
      expect(out[0].endMin, 15 * 60 + 5);
      expect(out[1].startMin, 15 * 60 + 35);
    });

    test('同名两段只隔一个课间仍合并', () {
      final out = merger.unify([
        c(4, 14 * 60, 14 * 60 + 45, 'C语言程序设计'),
        c(4, 14 * 60 + 55, 15 * 60 + 40, 'C语言程序设计'),
      ]);
      expect(out.length, 1);
      expect(out.first.endMin, 15 * 60 + 40);
    });

    test('两门短课名上下挨着，不会被拼成一门', () {
      final out = CourseTextParser.merge(const [
        ParsedCourse(
            weekday: 1, startMin: 8 * 60 + 30, endMin: 10 * 60 + 10, title: '高等数学', location: '1号A103'),
        ParsedCourse(
            weekday: 1, startMin: 10 * 60 + 30, endMin: 12 * 60 + 10, title: '大学英语', location: '1号B111'),
      ]);
      expect(out.length, 2);
      expect(out[0].title, '高等数学');
      expect(out[1].title, '大学英语');
    });
  });

  group('PaddleOCR 适配与精度优化', () {
    test('压缩截图里同色相邻两门课之间只有 1px 亮缝也能切开', () {
      // 模拟 462px 压缩课表：同一列两门蓝色块 (90,175,250)，交界处只有 1px 高的亮缝 (218,220,224)
      const w = 120;
      const h = 240;
      final rgba = Uint8List(w * h * 4);
      for (var i = 0; i < rgba.length; i += 4) {
        rgba[i] = 250;
        rgba[i + 1] = 250;
        rgba[i + 2] = 250;
        rgba[i + 3] = 255;
      }
      void fillRect(int x0, int y0, int x1, int y1, int r, int g, int b) {
        for (var y = y0; y < y1; y++) {
          for (var x = x0; x < x1; x++) {
            final i = (y * w + x) * 4;
            rgba[i] = r;
            rgba[i + 1] = g;
            rgba[i + 2] = b;
          }
        }
      }

      // 第 1 节 (y=20..120) 与第 2 节 (y=121..220)，中间仅 y=120 一行 1px 亮缝
      fillRect(20, 20, 100, 120, 90, 175, 250);
      fillRect(20, 120, 100, 121, 218, 220, 224);
      fillRect(20, 121, 100, 220, 90, 175, 250);

      final grid = GridGeometry(
        columns: const [GridColumn(weekday: 1, left: 18, right: 102)],
        rows: const [
          GridRow(index: 1, center: 70, top: 20, bottom: 120),
          GridRow(index: 2, center: 170, top: 120, bottom: 220),
        ],
        imageWidth: w.toDouble(),
        imageHeight: h.toDouble(),
        headerBottom: 15,
      );

      final cells = const CellSegmenter().detect(rgba, width: w, height: h, grid: grid);
      expect(cells.length, 2);
      expect(cells[0].rowFrom, 1);
      expect(cells[0].rowTo, 1);
      expect(cells[1].rowFrom, 2);
      expect(cells[1].rowTo, 2);
    });

    test('连续灰度软对比度拉伸：白底黑字且保留抗锯齿灰度', () {
      const w = 10;
      const h = 10;
      final rgba = Uint8List(w * h * 4);
      // 全部填蓝色底 (90, 175, 250)
      for (var i = 0; i < rgba.length; i += 4) {
        rgba[i] = 90;
        rgba[i + 1] = 175;
        rgba[i + 2] = 250;
        rgba[i + 3] = 255;
      }
      // 几个纯白字心像素 (255, 255, 255)
      for (var p = 0; p < 5; p++) {
        final i = p * 4;
        rgba[i] = 255;
        rgba[i + 1] = 255;
        rgba[i + 2] = 255;
      }
      // 一个抗锯齿边缘像素（介于蓝底与白字之间）
      const aaIdx = 5 * 4;
      rgba[aaIdx] = 140;
      rgba[aaIdx + 1] = 200;
      rgba[aaIdx + 2] = 252;

      final out = TimetableImporter.enhanceForOcr(rgba, w, h);
      // 纯白字心 → 压成深黑 (0)
      expect(out[0], 0);
      // 蓝色背景 → 压成纯白 (255)
      expect(out[20 * 4], 255);
      // 抗锯齿像素 → 保持中间灰度，不被硬二值化成 0 或 255
      expect(out[aaIdx], greaterThan(20));
      expect(out[aaIdx], lessThan(235));
    });

    test('OcrEngine.sortLines 按从上到下、从左到右排列乱序检测框', () {
      final lines = OcrEngine.sortLines(const [
        OcrWord('教学1…', 10, 80, 60, 100),
        OcrWord('A1', 55, 32, 80, 50),
        OcrWord('高等代数', 10, 30, 50, 50),
        OcrWord('@综合', 10, 58, 60, 76),
      ]);
      expect(lines, ['高等代数A1', '@综合', '教学1…']);
    });
  });

  group('导入收尾', () {
    ParsedCourse c(int wd, int start, int end, String title, [String loc = '']) =>
        ParsedCourse(weekday: wd, startMin: start, endMin: end, title: title, location: loc);

    test('合并阶段把不相干的课名改得面目全非时，保留原格课名（n09）', () {
      final before = [
        c(1, 480, 575, '微积分1', 'N104'),
        c(2, 480, 575, '无机化学C1', 'N405'),
        c(2, 605, 700, '体育一基础1', 'B01西北侧篮球场'),
      ];
      final after = [
        c(1, 480, 575, '无机化学C1', 'N104'),
        c(2, 480, 575, '无机化学C1', 'N405'),
        c(2, 605, 700, '无机化学C1', 'B01西北侧篮球场'),
      ];
      final out = finalizeCourses(before, after);
      expect(out.map((e) => e.title).toList(), ['微积分1', '无机化学C1', '体育一基础1']);
    });

    test('课名相近的改名仍然采用合并后的代表课名', () {
      final before = [c(1, 480, 575, '尚寺数学A1')];
      final after = [c(1, 480, 575, '高等数学A1')];
      expect(finalizeCourses(before, after).single.title, '高等数学A1');
    });

    test('浮层按钮「展开」不当作课程（n07）', () {
      final before = [c(7, 945, 1030, '展开')];
      final after = const CourseMerger().unify(before);
      expect(finalizeCourses(before, after), isEmpty);
    });
  });
}
