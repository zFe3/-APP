import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/domain/timetable/week_mask.dart';

void main() {
  group('周次位图', () {
    test('位图与周次集合互转', () {
      final mask = weeksToMask([3, 4, 5, 8]);
      expect(maskToWeeks(mask), [3, 4, 5, 8]);
      expect(weeksMaskContains(mask, 3), isTrue);
      expect(weeksMaskContains(mask, 6), isFalse);
    });

    test('mask 为 0 表示每周都显示', () {
      expect(weeksMaskContains(0, 1), isTrue);
      expect(weeksMaskContains(0, 18), isTrue);
      expect(maskToWeeks(0), isEmpty);
    });

    test('显示文本：连周、单周、混合段', () {
      expect(formatWeeks([3, 4, 5, 6, 7]), '3–7 周');
      expect(formatWeeks([3, 5, 7, 9]), '3–9 单周');
      expect(formatWeeks([4, 6, 8]), '4–8 双周');
      expect(
        formatWeeks([4, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16]),
        '4, 7–16 周',
      );
      expect(formatWeeks([8]), '8 周');
    });
  });

  group('学期周序', () {
    test('开学日所在自然周（周一首日）是第 1 周', () {
      final start = DateTime(2026, 8, 31);
      expect(weekNumberFor(DateTime(2026, 8, 31), start), 1);
      expect(weekNumberFor(DateTime(2026, 9, 1), start), 1);
      expect(weekNumberFor(DateTime(2026, 9, 7), start), 2);
      expect(weekNumberFor(DateTime(2026, 12, 18), start), 16);
    });

    test('改开学日：12-18 从第 16 周变第 15 周', () {
      final day = DateTime(2026, 12, 18);
      expect(weekNumberFor(day, DateTime(2026, 8, 31)), 16);
      expect(weekNumberFor(day, DateTime(2026, 9, 7)), 15);
    });
  });

  group('周次文本解析', () {
    test('区间、混合段、单双周后缀', () {
      expect(parseWeeksText('4-15'), {for (var w = 4; w <= 15; w++) w});
      expect(parseWeeksText('4–15 周'), {for (var w = 4; w <= 15; w++) w});
      expect(parseWeeksText('4, 7–16 周'),
          {4, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16});
      expect(parseWeeksText('3-17 单周'), {3, 5, 7, 9, 11, 13, 15, 17});
      expect(parseWeeksText('2-18双周'), {2, 4, 6, 8, 10, 12, 14, 16, 18});
      expect(parseWeeksText('8'), {8});
      // 中文输入法打出的全角数字/横线也认。
      expect(parseWeeksText('４－１５'), {for (var w = 4; w <= 15; w++) w});
      expect(parseWeeksText('３－１７ 单周'), {3, 5, 7, 9, 11, 13, 15, 17});
    });

    test('formatWeeks 的输出能原样读回', () {
      for (final weeks in [
        [3, 4, 5, 6, 7],
        [3, 5, 7, 9],
        [4, 6, 8],
        [4, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16],
        [8],
        [1, 2, 3, 5, 7, 8],
      ]) {
        expect(parseWeeksText(formatWeeks(weeks)), weeks.toSet(),
            reason: '$weeks → ${formatWeeks(weeks)}');
      }
    });

    test('看不懂或越界返回 null', () {
      expect(parseWeeksText(''), isNull);
      expect(parseWeeksText('abcd'), isNull);
      expect(parseWeeksText('0-3'), isNull);
      expect(parseWeeksText('4-99'), isNull);
      expect(parseWeeksText('单周'), isNull);
      expect(parseWeeksText('4-'), isNull);
    });
  });

  group('日期解析', () {
    test('全角数字/横线也能读（中文输入法常打出 2026－08－31）', () {
      expect(parseDateOnly('2026－08－31'), DateTime(2026, 8, 31));
      expect(parseDateOnly('２０２６-０８-３１'), DateTime(2026, 8, 31));
      expect(parseDateOnly('2026–08–31'), DateTime(2026, 8, 31));
      expect(parseDateOnly(' 2026-08-31 '), DateTime(2026, 8, 31));
      expect(parseDateOnly('2026-13-40'), isNull);
      expect(parseDateOnly('2026/08/31'), isNull);
    });
  });
}
