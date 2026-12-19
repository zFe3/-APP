import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/domain/daily_brief.dart';

/// W4：`buildDailyBrief` 的待办行——不传/无待办保持原断言；有待办追加在最后。
void main() {
  test('天气/穿搭/待办都有：待办行追加在正文最后', () {
    final brief = buildDailyBrief(
      classes: const [],
      hasSchedule: true,
      weather: const BriefWeather(feelsC: -2.4, windScale: 4),
      outfitMain: const ['羽绒', '毛衣'],
      todos: const DailyTodoBrief(count: 2, overdue: 1),
    );
    expect(brief.title, '今天没课');
    expect(brief.body, '体感 -2℃ · 风 4 级\n主方案：羽绒 + 毛衣\n待办 2 件（1 件逾期）');
  });

  test('只有待办：不再退化成最小引导', () {
    final brief = buildDailyBrief(
      classes: const [],
      hasSchedule: false,
      todos: const DailyTodoBrief(count: 1, overdue: 0),
    );
    expect(brief.body, '待办 1 件');
  });

  test('无待办：不占行，仍按原最小内容兜底', () {
    final brief = buildDailyBrief(
      classes: const [],
      hasSchedule: false,
      todos: const DailyTodoBrief(count: 0, overdue: 0),
    );
    expect(brief.body, '打开看看今天的安排');
    expect(brief.body, isNot(contains('待办')));
  });
}
