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
  });
}
