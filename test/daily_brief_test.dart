import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/domain/daily_brief.dart';
import 'package:student_overview/domain/models.dart';
import 'package:student_overview/domain/outfit_service.dart';
import 'package:student_overview/domain/shoe_selector.dart';
import 'package:student_overview/domain/weather_digest.dart';

OutfitRecommendation _rec({
  ClothingItem? mid,
  ClothingItem? shell,
  required ClothingItem base,
  ClothingItem? outer,
}) {
  return OutfitRecommendation(
    solution: OutfitSolution(
      base: base,
      mid: mid,
      outer: outer,
      shell: shell,
      accessories: const [],
      rNeed: 1,
      rWear: 1,
      score: 1,
      reasons: const [],
      warnings: const [],
    ),
    shoes: const ShoeSelection(
      shoe: null,
      score: 0,
      reasons: [],
      warnings: [],
    ),
    digest: const WeatherDigest(feels: 0, windScale: 2, precipProb: 0),
    rainNeedsGear: false,
  );
}

void main() {
  test('有课：标题带节数/第一节时间/地点，按开始时间取第一节', () {
    final brief = buildDailyBrief(
      classes: const [
        DailyCourse(startMin: 600, period: 3, title: '大学英语', location: '外语楼203'),
        DailyCourse(startMin: 480, period: 1, title: '高等数学', location: '综2-B401'),
      ],
      hasSchedule: true,
      weather: const BriefWeather(feelsC: -2.4, windScale: 4),
      outfitMain: const ['羽绒', '毛衣'],
    );

    expect(brief.title, '今天 2 节课 · 第 1 节 08:00 综2-B401');
    expect(brief.body, '体感 -2℃ · 风 4 级\n主方案：羽绒 + 毛衣');
    expect(brief.hasClasses, isTrue);
  });

  test('有课表但今天没课 → 「今天没课」，天气和穿搭仍照常给', () {
    final brief = buildDailyBrief(
      classes: const [],
      hasSchedule: true,
      weather: const BriefWeather(feelsC: 3.2, windScale: 2),
      outfitMain: const ['薄外套', '卫衣'],
    );
    expect(brief.title, '今天没课');
    expect(brief.body, '体感 3℃ · 风 2 级\n主方案：薄外套 + 卫衣');
  });

  test('无课表且无缓存 → 最小内容「打开看看今天的安排」', () {
    final brief = buildDailyBrief(classes: const [], hasSchedule: false);
    expect(brief.title, '今日总览');
    expect(brief.body, '打开看看今天的安排');
  });

  test('有课表但无缓存 → 保留课程标题，正文给最小引导', () {
    final brief = buildDailyBrief(
      classes: const [
        DailyCourse(startMin: 480, period: 1, title: '高等数学', location: '综2-B401'),
      ],
      hasSchedule: true,
    );
    expect(brief.title, '今天 1 节课 · 第 1 节 08:00 综2-B401');
    expect(brief.body, '打开看看今天的安排');
  });

  test('旧缓存标注时效：年龄与体感一起给出，负零不会显示成 -0℃', () {
    final brief = buildDailyBrief(
      classes: const [],
      hasSchedule: true,
      weather: const BriefWeather(
        feelsC: -0.4,
        windScale: 4,
        stale: true,
        age: Duration(hours: 2, minutes: 5),
      ),
    );
    expect(brief.body, '体感 0℃ · 风 4 级（旧数据，2 小时前）');
  });

  test('没有地点时不拼多余空格；未知节次退化为第 1 节', () {
    final brief = buildDailyBrief(
      classes: const [
        DailyCourse(startMin: 510, title: '体育'),
      ],
      hasSchedule: true,
    );
    expect(brief.title, '今天 1 节课 · 第 1 节 08:30');
  });

  test('主方案只取上身层，外→内排序；配件/下装不进通知', () {
    final rec = _rec(
      outer: const ClothingItem(
          id: 'o', name: '羽绒', role: LayerRole.insulation, warmth: 9),
      shell: const ClothingItem(
          id: 's', name: '冲锋衣', role: LayerRole.shell, warmth: 6),
      mid: const ClothingItem(
          id: 'm', name: '毛衣', role: LayerRole.base, warmth: 6),
      base: const ClothingItem(
          id: 'b', name: '保暖秋衣', role: LayerRole.base, warmth: 5),
    );
    expect(mainOutfitGarments(rec), ['羽绒', '冲锋衣', '毛衣', '保暖秋衣']);
  });

  test('formatAgeAgo', () {
    expect(formatAgeAgo(const Duration(seconds: 20)), '刚刚');
    expect(formatAgeAgo(const Duration(minutes: 35)), '35 分钟前');
    expect(formatAgeAgo(const Duration(hours: 2, minutes: 5)), '2 小时前');
    expect(formatAgeAgo(const Duration(hours: 25)), '1 天前');
  });
}
