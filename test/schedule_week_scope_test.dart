import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/domain/timetable/week_mask.dart';

void main() {
  group('R29 周次作用域位图', () {
    test('weekBit：第 1 周是 bit0，第 2 周是 bit1，越界返回 0', () {
      expect(weekBit(1), 1);
      expect(weekBit(2), 2);
      expect(weekBit(3), 1 << 2);
      expect(weekBit(18), 1 << 17);
      expect(weekBit(53), 1 << 52);
      expect(weekBit(0), 0);
      expect(weekBit(-1), 0);
      expect(weekBit(54), 0);
      expect(weekBit(99), 0);
    });

    test('allWeeksMask：1..maxWeek 全 1，maxWeek 夹到 1..53', () {
      expect(allWeeksMask(1), 1);
      expect(allWeeksMask(5), 0x1F);
      expect(allWeeksMask(18), weeksToMask([for (var w = 1; w <= 18; w++) w]));
      expect(allWeeksMask(53), (1 << 53) - 1);
      // 夹取：0 / 负数按 1 周算，超过 53 按 53 周算（不会真去算 99 位）。
      expect(allWeeksMask(0), 1);
      expect(allWeeksMask(-3), 1);
      expect(allWeeksMask(99), allWeeksMask(53));
      expect(maskToWeeks(allWeeksMask(5)), [1, 2, 3, 4, 5]);
    });

    test('maskForSingleWeek：只命中该周，等于 weekBit，越界为 0', () {
      for (final w in [1, 2, 9, 18, 53]) {
        expect(maskForSingleWeek(w), weekBit(w), reason: '第 $w 周');
        expect(maskToWeeks(maskForSingleWeek(w)), [w]);
        expect(weeksMaskContains(maskForSingleWeek(w), w), isTrue);
      }
      expect(weeksMaskContains(maskForSingleWeek(9), 8), isFalse);
      expect(weeksMaskContains(maskForSingleWeek(9), 10), isFalse);
      expect(maskForSingleWeek(0), 0);
      expect(maskForSingleWeek(54), 0);
      expect(maskForSingleWeek(-2), 0);
    });

    test('maskExceptWeek(0, W, maxWeek)：全周除第 W 周（首周 / 中间 / 末周 / maxWeek=1）', () {
      // 默认 maxWeek = 18。
      expect(
        maskExceptWeek(0, 1),
        weeksToMask([for (var w = 2; w <= 18; w++) w]),
      );
      expect(
        maskExceptWeek(0, 9),
        weeksToMask([for (var w = 1; w <= 18; w++) if (w != 9) w]),
      );
      expect(
        maskExceptWeek(0, 18),
        weeksToMask([for (var w = 1; w <= 17; w++) w]),
      );
      // 指定 maxWeek = 5：只在 1..5 里去掉第 W 周。
      expect(maskExceptWeek(0, 1, maxWeek: 5), weeksToMask([2, 3, 4, 5]));
      expect(maskExceptWeek(0, 3, maxWeek: 5), weeksToMask([1, 2, 4, 5]));
      expect(maskExceptWeek(0, 5, maxWeek: 5), weeksToMask([1, 2, 3, 4]));
      // 整学期只有 1 周：去掉第 1 周后什么都不剩，返回 0 哨兵（调用方据此退化，
      // 不能把 0 当位图存库——0 在库里表示「每周都上」）。
      expect(maskExceptWeek(0, 1, maxWeek: 1), 0);
      // maxWeek 夹到 1：0 / 负数按只有第 1 周处理。
      expect(maskExceptWeek(0, 1, maxWeek: 0), 0);
      expect(maskExceptWeek(0, 1, maxWeek: -3), 0);
      // 越界周（0 / 54）没有对应的位，相当于没去掉任何一周 → 仍是全周。
      expect(maskExceptWeek(0, 0, maxWeek: 5), weeksToMask([1, 2, 3, 4, 5]));
      expect(maskExceptWeek(0, 54, maxWeek: 5), weeksToMask([1, 2, 3, 4, 5]));
    });

    test('maskExceptWeek(mask≠0, W)：只去集合里的那一周，不在集合 / 越界不变', () {
      final mask = weeksToMask([2, 4, 6]);
      expect(maskExceptWeek(mask, 4), weeksToMask([2, 6]));
      expect(maskExceptWeek(mask, 2), weeksToMask([4, 6]));
      expect(maskExceptWeek(mask, 6), weeksToMask([2, 4]));
      // 不在集合里的周：不变。
      expect(maskExceptWeek(mask, 1), mask);
      expect(maskExceptWeek(mask, 3), mask);
      expect(maskExceptWeek(mask, 18), mask);
      // 越界周：weekBit 为 0，不变。
      expect(maskExceptWeek(mask, 0), mask);
      expect(maskExceptWeek(mask, 54), mask);
      // 集合里只有这一周：去掉后为 0 哨兵。
      expect(maskExceptWeek(weekBit(8), 8), 0);
      // mask≠0 时不看 maxWeek：集合里 maxWeek 之外的位也照原样保留 / 去掉。
      expect(
        maskExceptWeek(weeksToMask([2, 20]), 20, maxWeek: 5),
        weeksToMask([2]),
      );
      expect(
        maskExceptWeek(weeksToMask([2, 20]), 3, maxWeek: 5),
        weeksToMask([2, 20]),
      );
    });

    test('与 weeksMaskContains 等价：1..maxWeek 内「全周除 W」= 仅第 W 周不显示；allWeeksMask 与 mask=0 同效', () {
      for (final maxWeek in [1, 5, 18]) {
        final everyWeek = allWeeksMask(maxWeek);
        for (var w = 1; w <= maxWeek; w++) {
          final mask = maskExceptWeek(0, w, maxWeek: maxWeek);
          if (maxWeek == 1) {
            // 整学期只有第 1 周：去掉它后没有别的周，返回 0 哨兵。0 在
            // weeksMaskContains 里表示「每周都上」，不能当位图用——仓储的
            // editSlotScoped / removeSlotScoped 正是先判「去掉后为 0」退化
            // （直接改/删原行），不会把 0 写回库里，所以这里不套等价断言。
            expect(mask, 0);
            continue;
          }
          for (var d = 1; d <= maxWeek; d++) {
            expect(
              weeksMaskContains(mask, d),
              d != w,
              reason: 'maxWeek=$maxWeek，全周去掉第 $w 周后，第 $d 周',
            );
          }
        }
        // allWeeksMask(maxWeek) 在 1..maxWeek 内与 mask = 0 的显示效果一致。
        for (var d = 1; d <= maxWeek; d++) {
          expect(
            weeksMaskContains(everyWeek, d),
            isTrue,
            reason: 'maxWeek=$maxWeek，allWeeksMask 覆盖第 $d 周',
          );
          expect(
            weeksMaskContains(everyWeek, d),
            weeksMaskContains(0, d),
            reason: 'maxWeek=$maxWeek，第 $d 周：allWeeksMask 与 mask=0 同效',
          );
        }
        // 预期差异（刻意保留）：超出 maxWeek 时 mask=0 仍显示（0 不知道学期有几周），
        // allWeeksMask 只覆盖 1..maxWeek → 不显示；所以「全周」不能直接换存成
        // allWeeksMask，只能靠 0 表示。
        expect(
          weeksMaskContains(0, maxWeek + 1),
          isTrue,
          reason: 'mask=0 认为第 ${maxWeek + 1} 周也上',
        );
        expect(
          weeksMaskContains(everyWeek, maxWeek + 1),
          isFalse,
          reason: 'allWeeksMask($maxWeek) 只到第 $maxWeek 周',
        );
      }
    });
  });
}
