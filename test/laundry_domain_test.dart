import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/domain/laundry.dart';

/// R16 W1/W3：晾晒按「日历日」结算，不按小时数——跨午夜不能差一天。
void main() {
  group('晾晒到期口径：today >= 洗完日 + N 天', () {
    test('默认 2 天：洗完当天还剩 2 天，次日 1 天，+2 天当天可穿', () {
      final done = DateTime(2026, 12, 21, 20);
      expect(effectiveDryDays(null), 2);
      expect(dryDueDate(done), DateTime(2026, 12, 23));

      expect(dryDaysRemaining(DateTime(2026, 12, 21, 20), done), 2);
      expect(dryDaysRemaining(DateTime(2026, 12, 22, 0, 1), done), 1);
      expect(dryDaysRemaining(DateTime(2026, 12, 22, 23, 59), done), 1);
      expect(dryDaysRemaining(DateTime(2026, 12, 23, 0, 0), done), 0);

      expect(isDryDue(DateTime(2026, 12, 22, 23, 59), done), isFalse);
      expect(isDryDue(DateTime(2026, 12, 23, 0, 0), done), isTrue);
      expect(dryCountdownLabel(DateTime(2026, 12, 21, 20), done), '还剩 2 天');
      expect(dryCountdownLabel(DateTime(2026, 12, 22, 10), done), '还剩 1 天');
      expect(dryCountdownLabel(DateTime(2026, 12, 23, 0, 0), done), '今天可穿');
    });

    test('按日期而非 48 小时：21 日 23:59 洗完，23 日 00:00 即到期', () {
      final done = DateTime(2026, 12, 21, 23, 59);
      // 只过了 24 小时 1 分，但日期已是洗完日 +2 天。
      expect(isDryDue(DateTime(2026, 12, 23, 0, 0), done), isTrue);
      // 同一天的 23:59 仍不算到期。
      expect(isDryDue(DateTime(2026, 12, 22, 23, 59), done), isFalse);
    });

    test('跨月/跨年按日历日相加', () {
      expect(
        dryDueDate(DateTime(2026, 12, 31, 8), dryDays: 2),
        DateTime(2027, 1, 2),
      );
      expect(
        dryDueDate(DateTime(2026, 2, 27), dryDays: 2),
        DateTime(2026, 3, 1),
      );
    });

    test('自定义 1–7 天生效，越界夹紧；倒计时跟着变', () {
      final done = DateTime(2026, 12, 21, 9);
      expect(dryDueDate(done, dryDays: 1), DateTime(2026, 12, 22));
      expect(dryDueDate(done, dryDays: 7), DateTime(2026, 12, 28));
      expect(effectiveDryDays(0), 1);
      expect(effectiveDryDays(-3), 1);
      expect(effectiveDryDays(8), 7);
      expect(effectiveDryDays(99), 7);
      expect(dryDaysRemaining(DateTime(2026, 12, 22), done, dryDays: 1), 0);
      expect(dryDaysRemaining(DateTime(2026, 12, 28), done, dryDays: 7), 0);
      expect(dryDaysRemaining(DateTime(2026, 12, 27), done, dryDays: 7), 1);
    });
  });

  group('脏衣篓引用与展示', () {
    test('只有落库的衣/鞋 id 能拖进脏衣篓；内置配件无 DB 行', () {
      expect(
        laundryRefFromWornId('c12', '冲锋衣'),
        const LaundryRef(kind: LaundryKind.clothing, id: 12, name: '冲锋衣'),
      );
      expect(
        laundryRefFromWornId('s3', '运动鞋'),
        const LaundryRef(kind: LaundryKind.shoe, id: 3, name: '运动鞋'),
      );
      expect(laundryRefFromWornId('acc-gloves', '手套'), isNull);
      expect(laundryRefFromWornId('top-tee', '薄短袖'), isNull);
      expect(laundryRefFromWornId('c', '坏 id'), isNull);
    });

    test('LaundryItem：清洗中 / 晾晒中的阶段与文案', () {
      final done = DateTime(2026, 12, 21, 20);
      final cleaning = LaundryItem(
        kind: LaundryKind.clothing,
        id: 1,
        name: '冲锋衣',
        laundryDoneAt: null,
        dryDays: null,
        layerRole: LayerRole.shell,
      );
      expect(cleaning.isCleaning, isTrue);
      expect(cleaning.isDrying, isFalse);
      expect(cleaning.countdownLabel(DateTime(2026, 12, 21)), '清洗中');
      expect(cleaning.dueDate, isNull);

      final drying = LaundryItem(
        kind: LaundryKind.shoe,
        id: 2,
        name: '运动鞋',
        laundryDoneAt: done,
        dryDays: null,
        shoeCategory: ShoeCategory.running,
      );
      expect(drying.isDrying, isTrue);
      expect(drying.remainingDays(DateTime(2026, 12, 22)), 1);
      expect(drying.countdownLabel(DateTime(2026, 12, 22)), '还剩 1 天');
      expect(drying.dueDate, DateTime(2026, 12, 23));
    });
  });
}
