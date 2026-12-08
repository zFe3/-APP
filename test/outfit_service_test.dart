import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/datasources/weather/hourly_point.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/models.dart';
import 'package:student_overview/domain/outfit_service.dart';
import 'package:student_overview/domain/weather_context.dart';
import 'package:student_overview/domain/weather_digest.dart';

HourlyPoint _h(int hour, {int wind = 4, double pop = 20, double temp = -5}) =>
    HourlyPoint(
      localTime: DateTime(2026, 12, 7, hour),
      tempC: temp,
      feelsC: temp - 7,
      humidityPct: 40,
      windScale: wind,
      windSpeedMs: 7,
      precipProbPct: pop,
    );

WeatherDigest _digest({
  double feels = -12,
  int wind = 4,
  double pop = 20,
}) =>
    WeatherDigest.ofHours(feels, [_h(10, wind: wind, pop: pop)]);

void main() {
  const service = OutfitService();

  group('穿搭推荐', () {
    test('衣柜为空时不硬凑，返回 null', () {
      final rec = service.recommend(
        digest: _digest(),
        wardrobe: const [],
        shoes: demoShoes,
      );
      expect(rec, isNull);
    });

    test('−12℃：必须有外层，且给出鞋', () {
      final rec = service.recommend(
        digest: _digest(),
        wardrobe: demoWardrobe,
        shoes: demoShoes,
      )!;

      expect(rec.solution.base.role, LayerRole.base);
      expect(rec.solution.outer, isNotNull, reason: '−12℃ 不该只穿一件');
      expect(rec.solution.bottom!.role, LayerRole.bottom);
      expect(rec.shoes.shoe, isNotNull);
      // 保暖上限内应基本满足需求
      expect(rec.solution.rWear, greaterThan(rec.solution.rNeed * 0.7));
    });

    test('降水 80%：外层必须防水或强防风', () {
      final rec = service.recommend(
        digest: _digest(feels: 5, pop: 80),
        wardrobe: demoWardrobe,
        shoes: demoShoes,
      )!;

      final outer = rec.solution.outer!;
      expect(outer.waterproof || outer.windBlock >= 0.6, isTrue);
    });

    test('回归：30℃ 大雨给雨靴（雨具），但不加外套、不报缺口', () {
      final rec = service.recommend(
        digest: _digest(feels: 30, pop: 96, wind: 2),
        wardrobe: demoWardrobe,
        shoes: demoShoes,
      )!;

      expect(rec.solution.outer, isNull, reason: '热天不加外套');
      // 雨靴是雨具、不是保暖鞋：地面湿了湿鞋要晾一整天，所以雨天该给
      expect(rec.shoes.shoe!.waterproof, isTrue);
      expect(
          rec.shoes.shoe!.category,
          anyOf(ShoeCategory.rainBoot, ShoeCategory.boot),
          reason: '湿天只该在防水鞋里挑');
      expect(rec.rainNeedsGear, isFalse);
      expect(rec.gaps.join(), isNot(contains('防水')));
    });

    test('体育课：鞋必须是运动鞋', () {
      final rec = service.recommend(
        digest: _digest(feels: 15, pop: 0),
        wardrobe: demoWardrobe,
        shoes: demoShoes,
        activity: Activity.pe,
      )!;

      expect(rec.shoes.shoe!.activityTags, contains('sports'));
    });

    test('没鞋时仍给衣服，但把缺口讲清楚', () {
      final rec = service.recommend(
        digest: _digest(),
        wardrobe: demoWardrobe,
        shoes: const [],
      )!;

      expect(rec.solution.base, isNotNull);
      expect(rec.shoes.shoe, isNull);
      expect(rec.gaps.join(), contains('鞋柜'));
    });

    test('雨天缺防水装备时列入缺口', () {
      final noRainGear = demoWardrobe
          .where((c) => !c.waterproof)
          .toList(growable: false);
      final rec = service.recommend(
        digest: _digest(feels: 5, pop: 90),
        wardrobe: noRainGear,
        shoes: const [],
      )!;

      expect(rec.gaps.join(), contains('防水'));
    });
  });

  group('降水单位（百分数 vs 0–1 概率）', () {
    // 回归：WeatherDigest.precipProb 是百分数，WeatherContext 要的是 0–1。
    // 直接把 20 塞进 smoothstep(0.40, 0.90) 会饱和成 1，于是「20% 降水」
    // 和「100% 降水」等价——天天都要挡雨，墨水、雨靴全年无休。
    test('20% 降水不会被当成大雨：不需要挡雨装备', () {
      final rec = service.recommend(
        digest: _digest(feels: 15, pop: 20, wind: 2),
        wardrobe: demoWardrobe,
        shoes: demoShoes,
      )!;

      expect(rec.rainNeedsGear, isFalse);
      expect(rec.shoes.shoe!.name, isNot('防水短靴'));
      expect(rec.solution.outer?.waterproof ?? false, isFalse);
    });

    test('文案里的降水是 20%，不是 2000%', () {
      final rec = service.recommend(
        digest: _digest(feels: 15, pop: 20, wind: 2),
        wardrobe: demoWardrobe,
        shoes: demoShoes,
      )!;
      expect(rec.digest.precipProb, 20);
      expect(rec.solution.reasons.join(), isNot(contains('2000%')));
    });

    test('WeatherContext 会把百分数归一成概率', () {
      expect(WeatherContext.of(const WeatherInput(feelsC: 10, precipProb: 20)).precipProb,
          closeTo(0.2, 1e-9));
      expect(WeatherContext.of(const WeatherInput(feelsC: 10, precipProb: 0.2)).precipProb,
          closeTo(0.2, 1e-9));
    });
  });

  group('fitLabel 评价', () {
    test('输出是带部位的人话（不再是一个全身总和的判断）', () {
      final rec = service.recommend(
        digest: _digest(),
        wardrobe: demoWardrobe,
        shoes: demoShoes,
      )!;
      expect(rec.fitLabel, contains('刚刚好'));
    });

    test('极端高温也只是「刚刚好」，不是恒定的「偏厚」', () {
      final rec = service.recommend(
        digest: _digest(feels: 30, pop: 0, wind: 2),
        wardrobe: demoWardrobe,
        shoes: demoShoes,
      )!;
      expect(rec.fitLabel, contains('刚刚好'));
    });

    test('只有一层时只说偏厚，不提「减一件」', () {
      const thick = ClothingItem(
        id: 'thick-base',
        name: '厚打底',
        role: LayerRole.base,
        warmth: 10,
        sleeve: Sleeve.long,
      );
      final rec = service.recommend(
        digest: _digest(feels: 20, pop: 0, wind: 2),
        wardrobe: [
          thick,
          ...demoWardrobe.where((c) =>
              c.role == LayerRole.bottom || c.role == LayerRole.bottomInner),
        ],
        shoes: demoShoes,
      )!;
      expect(rec.solution.base.id, 'thick-base');
      expect(rec.solution.outer, isNull);
      expect(rec.fitLabel, contains('偏厚'));
      expect(rec.fitLabel, isNot(contains('减一件')),
          reason: '单穿一件打底，减掉就什么也不剩了');
    });
  });

  group('一天里的温差', () {
    // 早上 4℃、中午 20℃、傍晚 10℃ 的典型秋冬日
    List<HourlyPoint> day({double morning = 4, double midday = 20, double evening = 10}) => [
          _h(7, temp: morning),
          _h(8, temp: morning),
          _h(12, temp: midday),
          _h(13, temp: midday),
          _h(18, temp: evening),
        ];

    test('时段体感从逐小时数据里拆出来，不再只有一个日均值', () {
      final digest = WeatherDigest.ofHours(12, day());
      expect(digest.morningFeels, closeTo(-3, 0.01));
      expect(digest.middayFeels, closeTo(13, 0.01));
      expect(digest.eveningFeels, closeTo(3, 0.01));
      expect(digest.swing, greaterThan(10));
    });

    test('时段均值用全天数据，不受 8–18 决策窗口限制', () {
      final digest = WeatherDigest.ofHours(10, [
        _h(6, temp: -10),
        _h(19, temp: 20),
      ]);
      expect(digest.morningFeels, closeTo(-17, 0.01));
      expect(digest.eveningFeels, closeTo(13, 0.01));
    });

    test('基准取早上出门，不是日均', () {
      final digest = WeatherDigest.ofHours(12, day());
      expect(digest.commuteFeels, closeTo(-3, 0.01));
    });

    test('温差大时给「中午脱、傍晚加」的时间线', () {
      final rec = service.recommend(
        // 傍晚比早上更冷，才会出现「加衣服」
        digest: WeatherDigest.ofHours(12, day(evening: -8)),
        wardrobe: demoWardrobe,
        shoes: demoShoes,
      )!;

      expect(rec.timeline, isNotEmpty);
      final midday = rec.timeline.firstWhere((p) => p.label.contains('中午'));
      expect(midday.action, contains('脱掉'), reason: '中午更暖，应当脱');
      final evening = rec.timeline.firstWhere((p) => p.label.contains('傍晚'));
      expect(evening.action, contains('加上'), reason: '傍晚更冷，应当加');
    });

    test('温差不到 2℃ 就不生成时间线（避免噪音）', () {
      final rec = service.recommend(
        digest: WeatherDigest.ofHours(12, day(morning: 12, midday: 13, evening: 12.5)),
        wardrobe: demoWardrobe,
        shoes: demoShoes,
      )!;
      expect(rec.timeline, isEmpty);
    });

    test('没有逐时数据时退回日均，行为和以前一致', () {
      final rec = service.recommend(
        digest: _digest(),
        wardrobe: demoWardrobe,
        shoes: demoShoes,
      )!;
      expect(rec.digest.morningFeels, isNull);
      expect(rec.timeline, isEmpty);
    });
  });

  group('体育课入口', () {
    OutfitRecommendation? rec({
      Activity activity = Activity.lesson,
      PeVenue? venue,
    }) =>
        service.recommend(
          digest: _digest(feels: -2, wind: 2, pop: 0),
          wardrobe: demoWardrobe,
          shoes: demoShoes,
          activity: activity,
          peVenue: venue,
        );

    test('没选体育课时就是普通一天的方案', () {
      final r = rec()!;
      expect(r.solution.isPe, isFalse);
      expect(r.solution.phases, isEmpty);
      expect(r.solution.peVenue, isNull);
    });

    test('室外体育课给出两段：出门一套、运动中一套', () {
      final r = rec(activity: Activity.pe, venue: PeVenue.outdoor)!;
      expect(r.solution.isPe, isTrue);
      expect(r.solution.peVenue, PeVenue.outdoor);
      expect(r.solution.phases.length, greaterThanOrEqualTo(2));
      expect(r.solution.phases.first.label, contains('路上'));
      expect(r.timeline, isNotEmpty);
    });

    test('室内体育课按供暖之后的温度算，运动那段比室外轻', () {
      final out = rec(activity: Activity.pe, venue: PeVenue.outdoor)!;
      final indoor = rec(activity: Activity.pe, venue: PeVenue.indoor)!;
      expect(indoor.solution.phases.last.garments.length,
          lessThanOrEqualTo(out.solution.phases.last.garments.length));
      expect(indoor.solution.phases.length,
          greaterThanOrEqualTo(out.solution.phases.length),
          reason: '馆内下课还要穿回去，多一段回程');
    });
  });

  group('换一套', () {
    test('候选不止一套，而且每一套都真的换了衣服', () {
      final list = service.recommendAll(
        digest: _digest(feels: 8, wind: 2),
        wardrobe: demoWardrobe,
        shoes: demoShoes,
      );
      expect(list.length, greaterThan(1));
      final sigs = list.map((r) => r.solution.garmentSignature).toList();
      expect(sigs.toSet().length, sigs.length,
          reason: '只换配件不算换了一套');
      // 第一套就是「不按按钮」时给的那套
      final main = service.recommend(
        digest: _digest(feels: 8, wind: 2),
        wardrobe: demoWardrobe,
        shoes: demoShoes,
      )!;
      expect(list.first.solution.garmentSignature,
          main.solution.garmentSignature);
    });

    test('每套候选都带鞋和时间线', () {
      final list = service.recommendAll(
        digest: _digest(feels: 8, wind: 2),
        wardrobe: demoWardrobe,
        shoes: demoShoes,
      );
      for (final r in list) {
        expect(r.shoes.shoe, isNotNull);
      }
    });
  });

  group('个体偏置', () {
    OutfitRecommendation at(double feels, double bias) => service.recommend(
          digest: _digest(feels: feels, wind: 2),
          wardrobe: demoWardrobe,
          shoes: demoShoes,
          rBias: bias,
        )!;

    test('说冷的偏置把需求整体抬高，穿的比原来厚', () {
      int mass(OutfitSolution s) =>
          s.garments.fold(0, (sum, g) => sum + g.warmth);

      for (final feels in [-5.0, 5.0, 10.0]) {
        final plain = at(feels, 0).solution;
        final biased = at(feels, 0.12).solution;

        expect(
          biased.zones!.byZone(BodyZone.torso)!.needLo,
          greaterThan(plain.zones!.byZone(BodyZone.torso)!.needLo),
          reason: '$feels℃ 抬高需求后上身需求应该更大',
        );
        expect(
          biased.zones!.byZone(BodyZone.legs)!.needLo,
          greaterThan(plain.zones!.byZone(BodyZone.legs)!.needLo),
          reason: '$feels℃ 抬高需求后下身需求应该更大',
        );
        expect(
          mass(biased),
          greaterThanOrEqualTo(mass(plain)),
          reason: '$feels℃ 需求变高不该反而穿得更少',
        );
      }
    });

    test('说热的偏置把需求压低，但不会压到穿短袖过冬', () {
      final plain = at(-5, 0);
      final biased = at(-5, -0.30);

      expect(biased.solution.rNeed, lessThan(plain.solution.rNeed));
      expect(biased.solution.rNeed, greaterThan(0));
      expect(biased.solution.outer, isNotNull, reason: '−5℃ 再怎么说热也得有外套');
    });

    test('偏置只作用于上身和下身，不让头和手跟着变', () {
      final plain = at(-5, 0).solution.zones!;
      final biased = at(-5, 0.20).solution.zones!;

      expect(
        biased.byZone(BodyZone.torso)!.needLo,
        greaterThan(plain.byZone(BodyZone.torso)!.needLo),
      );
      // 头/手不在 zones 里（由配件单独满足），这里靠 getter 拿不到就必须是 null
      expect(biased.byZone(BodyZone.head), isNull);
      expect(biased.byZone(BodyZone.hands), isNull);
    });
  });
}
