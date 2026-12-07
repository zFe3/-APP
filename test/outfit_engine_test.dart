import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/models.dart';
import 'package:student_overview/domain/outfit_engine.dart';
import 'package:student_overview/domain/thermal_model.dart';

const _engine = OutfitEngine(ThermalParams());

OutfitSolution _at(
  double t, {
  int wind = 2,
  double pop = 0,
  Activity act = Activity.lesson,
  PeVenue? venue,
}) =>
    _engine.solve(
      wardrobe: demoWardrobe,
      weather: WeatherInput(
        feelsC: t,
        windScale: wind,
        precipProb: pop,
        activity: act,
        peVenue: venue,
      ),
    )!;

ZoneFit _zone(OutfitSolution s, BodyZone z) => s.zones!.byZone(z)!;

void main() {
  group('分区热平衡：下身不再给上身腾地方', () {
    test('−15℃ 不能是「厚羽绒 + 薄裤子」', () {
      final s = _at(-15);
      expect(s.bottom.warmth, greaterThanOrEqualTo(7),
          reason: '−15℃ 穿薄裤子是 v1 的典型产物');
      expect(_zone(s, BodyZone.legs).ratio, greaterThanOrEqualTo(0.9));
    });

    test('−20~20℃ 每个部位都基本够暖', () {
      for (var t = -20.0; t <= 20.0; t += 1.0) {
        final s = _at(t);
        for (final zone in s.zones!.zones) {
          if (!zone.isBinding) continue;
          expect(zone.ratio, greaterThanOrEqualTo(0.85),
              reason: '$t℃ ${zone.kindLabel} 供给 ${zone.actual} / '
                  '需求 ${zone.needLo}');
        }
      }
    });

    test('不存在「越冷穿越少」：下装保暖随温度不增', () {
      // 下装现在是「秋裤 + 外裤」两层，比较的是合起来的保暖档
      double legMass(OutfitSolution s) =>
          (s.bottom.warmth + (s.bottomInner?.warmth ?? 0)).toDouble();
      double? previous;
      for (var t = -20.0; t <= 30.0; t += 0.5) {
        final warmth = legMass(_at(t));
        if (previous != null) {
          expect(warmth, lessThanOrEqualTo(previous),
              reason: '$t℃ 的下装比更冷时还薄');
        }
        previous = warmth;
      }
    });
  });

  group('配件与需求挂钩', () {
    test('≥20℃ 不给围巾/棉帽/手套，即使风大', () {
      for (final wind in [4, 6]) {
        final s = _at(20, wind: wind);
        expect(s.accessories, isEmpty);
        final hot = _at(30, wind: 6);
        expect(hot.accessories, isEmpty);
      }
    });

    test('−15℃ 给齐保暖配件', () {
      final s = _at(-15);
      final names = s.accessories.map((a) => a.name).toList();
      expect(names, containsAll(<String>['棉帽', '围巾', '手套']));
    });
  });

  group('叠穿：厚外套当地层，不当地皮', () {
    test('−20℃ 上身至少三层，且最外层是羽绒', () {
      final s = _at(-20);
      expect(s.garments.length, greaterThanOrEqualTo(3),
          reason: '−20℃ 只穿两件上身是 v1 的症状');
      expect(s.outer?.role, LayerRole.insulation);
    });

    test('0℃ 以下不让薄外套/抓绒当最外层', () {
      for (var t = -20.0; t <= 0.0; t += 1.0) {
        final s = _at(t);
        expect(s.outer?.role, isNot(LayerRole.outerLight),
            reason: '$t℃ 把薄外套当最外层，风一吹就透了');
      }
    });

    test('外套当中层时，外面一定还有真外层', () {
      for (var t = -20.0; t <= 8.0; t += 1.0) {
        final s = _at(t);
        final mid = s.mid;
        if (mid == null || mid.role != LayerRole.outerLight) continue;
        expect(s.outer, isNotNull, reason: '$t℃ 只有两层外套叠着，等于没穿羽绒');
        expect(s.outer!.role, isNot(LayerRole.outerLight));
      }
    });

    test('衣柜里有厚外套时，−18℃ 会用它而不是硬扛两件', () {
      final s = _at(-18);
      expect(s.garments.map((g) => g.name), contains('厚外套（抓绒）'));
    });
  });

  group('体育课：两个时段，不是一套硬扛', () {
    test('室外冷到要叠穿时，冲锋衣罩在羽绒外面', () {
      final s = _at(-5, act: Activity.pe, venue: PeVenue.outdoor);
      expect(s.outer?.role, LayerRole.insulation);
      expect(s.shell, isNotNull, reason: '洋葱式的壳要罩在羽绒外面');
      // 热身完只脱羽绒，壳留着挡风
      expect(s.phases.last.garments.map((g) => g.name), contains('冲锋衣'));
      expect(
        s.phases.last.garments.map((g) => g.name),
        isNot(contains(s.outer!.name)),
        reason: '运动时应该已经把羽绒脱掉了',
      );
    });

    test('9℃ 不给「短袖 + 冲锋衣」那种还没热身就上场的穿法', () {
      final s = _at(9, act: Activity.pe, venue: PeVenue.outdoor);
      expect(s.base.sleeve, Sleeve.long);
      final names = s.garments.map((g) => g.name).toList();
      expect(names.length, greaterThanOrEqualTo(2), reason: '至少内搭 + 一层');
    });
    test('−15℃ 室外体育课不裸臂', () {
      final s = _at(-15, act: Activity.pe, venue: PeVenue.outdoor);
      expect(s.base.sleeve, Sleeve.long);
      expect(_zone(s, BodyZone.arms).ratio, greaterThanOrEqualTo(0.85),
          reason: '短袖上体育课在 −15℃ 是 v1 的症状');
      expect(s.accessories, isNotEmpty);
      expect(s.phases.length, greaterThanOrEqualTo(2));
      expect(s.phases.first.garments.length,
          greaterThan(s.phases[1].garments.length),
          reason: '运动时应该可以脱掉一层');
    });

    test('室内体育课有供暖下限，运动装更轻', () {
      final indoor = _at(0, act: Activity.pe, venue: PeVenue.indoor);
      final outdoor = _at(0, act: Activity.pe, venue: PeVenue.outdoor);
      expect(indoor.garments.length, lessThanOrEqualTo(outdoor.garments.length));
      expect(indoor.phases.last.label, contains('回程'));
    });
  });

  group('雨是连续的，不是 0.5℃ 的开关', () {
    test('10~13℃ 降水 90% 都给挡雨外层，且只顺着温度单调换', () {
      final seq = <String>[];
      for (var t = 10.0; t <= 13.0; t += 0.5) {
        final s = _at(t, pop: 0.9, wind: 4);
        expect(s.outer, isNotNull);
        expect(s.outer!.waterproof || s.outer!.windBlock >= 0.6, isTrue,
            reason: '$t℃ 湿冷有雨却没有挡雨外层');
        seq.add(s.garmentSignature);
      }
      // 3℃ 里换过几次是可以的（内层从秋衣到薄长袖本来就该换），
      // 但不能 A→B→A 来回跳：那说明阈值在打架，不是温度在变。
      final seen = <String>{};
      String? prev;
      for (final sig in seq) {
        if (sig != prev) {
          expect(seen.contains(sig), isFalse,
              reason: '方案回了头：$prev → $sig，前面已经穿过同一套');
          seen.add(sig);
          prev = sig;
        }
      }
    });

    test('热天大雨由伞解决，不逼出防水壳', () {
      final s = _at(30, pop: 0.96, wind: 2);
      expect(s.outer, isNull);
    });
  });

  test('高温段不再恒为「偏厚」', () {
    for (final t in [22.0, 25.0, 30.0, 33.0]) {
      final b = _at(t).zones!.binding;
      // 腿的舒适带故意比躯干窄（档位少、跨度大），22℃ 一条牛仔裤会高出
      // 带沿 0.012 左右——这个量级不构成"偏厚"的评价，所以卡 0.02。
      expect(b.excess, lessThan(0.02), reason: '$t℃ 被判过厚');
    }
  });

  test('短袖永远不配羽绒', () {
    for (var t = -20.0; t <= 30.0; t += 0.5) {
      final s = _at(t);
      if (s.base.sleeve != Sleeve.short) continue;
      expect(s.outer?.role, isNot(LayerRole.insulation), reason: '$t℃ 短袖配羽绒');
    }
  });

  test('衣柜不够时明说缺口，而不是给凑数解', () {
    final thin = demoWardrobe
        .where((c) => !c.name.contains('羽绒') && c.role != LayerRole.shell)
        .toList();
    final s = OutfitEngine(const ThermalParams()).solve(
      wardrobe: thin,
      weather: const WeatherInput(feelsC: -15, windScale: 2),
    )!;
    expect(s.coverage, lessThan(0.85));
    expect(s.wardrobeSufficient, isFalse);
    expect(s.warnings.join(), contains('衣柜不足以应对'));
  });

  test('方案不来回翻转：不出现 A→B→A', () {
    final sigs = [
      for (var t = -20.0; t <= 30.0; t += 0.5) _at(t).garmentSignature,
    ];
    for (var i = 0; i + 2 < sigs.length; i++) {
      expect(sigs[i] == sigs[i + 2] && sigs[i] != sigs[i + 1], isFalse,
          reason: '${-20 + i * 0.5}℃ 起出现 A→B→A 抖动');
    }
  });
}
