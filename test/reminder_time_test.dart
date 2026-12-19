import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/domain/reminder_time.dart';

void main() {
  group('nextReminderOccurrence', () {
    test('今天时间还没到 → 今天', () {
      final now = DateTime(2026, 12, 21, 6, 40);
      expect(
        nextReminderOccurrence(now, 7, 0),
        DateTime(2026, 12, 21, 7, 0),
      );
    });

    test('已经到点或过了 → 明天（不排一条立刻触发的通知）', () {
      expect(
        nextReminderOccurrence(DateTime(2026, 12, 21, 7, 0), 7, 0),
        DateTime(2026, 12, 22, 7, 0),
      );
      expect(
        nextReminderOccurrence(DateTime(2026, 12, 21, 7, 0, 0, 1), 7, 0),
        DateTime(2026, 12, 22, 7, 0),
      );
    });

    test('跨月/跨年由 DateTime 归一化', () {
      expect(
        nextReminderOccurrence(DateTime(2026, 12, 31, 23, 0), 7, 0),
        DateTime(2027, 1, 1, 7, 0),
      );
    });
  });

  group('nextPrefetchOccurrence', () {
    test('06:40 的通知前 20 分钟是 06:40', () {
      expect(
        nextPrefetchOccurrence(DateTime(2026, 12, 21, 6, 30), 7, 0),
        DateTime(2026, 12, 21, 6, 40),
      );
    });

    test('恰好 06:40 仍算今天（可以立即跑）', () {
      expect(
        nextPrefetchOccurrence(DateTime(2026, 12, 21, 6, 40), 7, 0),
        DateTime(2026, 12, 21, 6, 40),
      );
    });

    test('已过预取时间 → 排到明天，不补跑今天', () {
      expect(
        nextPrefetchOccurrence(DateTime(2026, 12, 21, 6, 50), 7, 0),
        DateTime(2026, 12, 22, 6, 40),
      );
    });

    test('00:05 的通知，预取在前一天 23:45', () {
      expect(
        nextPrefetchOccurrence(DateTime(2026, 12, 21, 23, 30), 0, 5),
        DateTime(2026, 12, 21, 23, 45),
      );
      // 23:50 已过今天的 23:45；下一次通知是明天 00:05，对应预取是明天 23:45。
      expect(
        nextPrefetchOccurrence(DateTime(2026, 12, 21, 23, 50), 0, 5),
        DateTime(2026, 12, 22, 23, 45),
      );
    });
  });

  test('prefetchClock / formatClock：默认 07:00 → 06:40，跨午夜回绕', () {
    expect(formatClock(7, 0), '07:00');
    expect(prefetchClock(7, 0), (hour: 6, minute: 40));
    expect(prefetchClock(0, 5), (hour: 23, minute: 45));
    expect(prefetchClock(0, 20), (hour: 0, minute: 0));
  });
}
