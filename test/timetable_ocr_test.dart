import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/domain/timetable/cell_segmenter.dart';
import 'package:student_overview/domain/timetable/course_parser.dart';
import 'package:student_overview/domain/timetable/ocr_geometry.dart';
import 'package:student_overview/domain/timetable/period_times.dart';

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

    test('漏掉第 4 节时按间距补出来', () {
      final grid = GridGeometry.detect(
        [...headerWords(), ...rowWords([1, 2, 3, 5])],
        imageWidth: 1200,
        imageHeight: 1400,
      );
      expect(grid!.rows.map((r) => r.index), containsAll([1, 2, 3, 4, 5]));
      final row4 = grid.rows.firstWhere((r) => r.index == 4);
      expect(row4.center, closeTo(160 + 3 * 200, 30));
    });

    test('没有表头就返回 null，交给手动录入', () {
      final grid = GridGeometry.detect(
        rowWords([1, 2, 3]),
        imageWidth: 1200,
        imageHeight: 1000,
      );
      expect(grid, isNull);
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

    test('被截断的课程名去掉省略号，纯符号行丢掉', () {
      final c = parser.parse(
        weekday: 4,
        startMin: 480,
        endMin: 570,
        lines: ['|', '习近平新时代中国特…', '综合教学楼1...'],
      )!;
      expect(c.title, '习近平新时代中国特');
      expect(c.location, '综合教学楼1');
    });

    test('全空返回 null', () {
      expect(parser.parse(weekday: 1, startMin: 0, endMin: 45, lines: ['|', '…']), isNull);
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
  });
}
