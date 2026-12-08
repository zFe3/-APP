import 'dart:math' as math;

import '../core/constants/enums.dart';


/// 参与组合计算的衣物。与 drift 的 `Clothings` 行解耦，纯 Dart 可单测。
class ClothingItem {
  const ClothingItem({
    required this.id,
    required this.name,
    required this.role,
    required this.warmth,
    this.sleeve = Sleeve.long,
    this.windBlock = 0,
    this.waterproof = false,
    this.activityTags = const [],
    this.formality = 2,
    this.rOverride,
    this.category = 'other',
  });

  final String id;
  final String name;
  final LayerRole role;
  final int warmth;
  final Sleeve sleeve;
  final double windBlock;
  final bool waterproof;
  final List<String> activityTags;
  final int formality;
  final double? rOverride;

  /// 细分品类：`top` / `coat` / `pants` / `skirt` / `dress` / `qipao` / `hat` / `scarf` / `gloves` …
  ///
  /// `role` 决定它怎么参与叠穿；`category` 决定它盖住哪些部位——
  /// 裙子只盖住一部分腿、连衣裙连着上身。
  final String category;

  /// 保暖值换算成热阻时走 `thermal_model.dart` 的 `thermalR`。
}

class ShoeItem {
  const ShoeItem({
    required this.id,
    required this.name,
    this.category = ShoeCategory.sneaker,
    this.warmth = 4,
    this.breathability = 3,
    this.waterproof = false,
    this.soleGrip = 3,
    this.formality = 2,
    this.activityTags = const ['daily'],
  });

  final String id;
  final String name;
  final ShoeCategory category;
  final int warmth;
  final int breathability;
  final bool waterproof;
  final int soleGrip;
  final int formality;
  final List<String> activityTags;
}

class WeatherInput {
  const WeatherInput({
    required this.feelsC,
    this.windScale = 2,
    this.precipProb = 0,
    this.activity = Activity.lesson,
    this.zoneFeelsDelta = 0,
    this.zoneWindDelta = 0,
    this.peVenue,
  });

  final double feelsC;
  final int windScale;

  /// 降水概率，**0–1 之间**的概率值（不是百分数）。
  ///
  /// 上游 `HourlyPoint.precipProbPct` 与 `WeatherDigest.precipProb` 都是
  /// 0–100 的百分数，进这里之前必须除以 100；否则 `wetness` 的
  /// smoothstep(0.40, 0.90) 会被任何一场「10% 降水」直接顶到饱和，
  /// 变成天天都要挡雨。
  final double precipProb;
  final Activity activity;

  /// 微气候修正（如西山 −2℃ / +1 级）
  final double zoneFeelsDelta;
  final int zoneWindDelta;

  /// 体育课场地。零下一般没有室外体育课，室内有供暖，两者需求完全不同，
  /// 所以必须由用户/课表给出，而不是靠温度猜。
  final PeVenue? peVenue;

  double get effectiveFeels => feelsC + zoneFeelsDelta;
  int get effectiveWind => (windScale + zoneWindDelta).clamp(0, 17);
}

/// 一个部位的实际供需体检结果。
class ZoneFit {
  const ZoneFit({
    required this.zone,
    required this.needLo,
    required this.needHi,
    required this.actual,
  });

  final BodyZone zone;
  final double needLo;
  final double needHi;
  final double actual;

  /// 冷（欠保暖）的缺口，≥0
  double get shortfall => math.max(0, needLo - actual);

  /// 热（过保暖）的超出，≥0
  double get excess => math.max(0, actual - needHi);

  /// 有约束的部位才算"可评价"
  bool get isBinding => needLo > 0.02;

  /// 供给/需求，>1 表示够。需求可忽略时返回 1。
  double get ratio => needLo <= 0.02 ? 1.0 : actual / needLo;

  String get kindLabel => switch (zone) {
        BodyZone.torso => '上身',
        BodyZone.arms => '胳膊',
        BodyZone.legs => '下身',
        BodyZone.head => '头颈',
        BodyZone.hands => '手',
        BodyZone.feet => '脚',
      };
}

/// 分区报告：一次推荐的完整体检单。
class ZoneReport {
  const ZoneReport(this.zones);

  final List<ZoneFit> zones;

  ZoneFit? byZone(BodyZone z) {
    for (final f in zones) {
      if (f.zone == z) return f;
    }
    return null;
  }

  double get totalShortfall => zones.fold(0.0, (s, z) => s + z.shortfall);

  double get totalExcess => zones.fold(0.0, (s, z) => s + z.excess);

  /// 最吃紧的部位：先比"缺多少"，再比"多多少"。都没有约束时合成一个
  /// needLo == actual 的中性 fit，于是 misfit 恒为 0、`fitLabel` 是"刚刚好"
  /// ——高温段"任何一件都算过厚"的假警报就是这样消掉的。
  ZoneFit get binding {
    final bindingZones = zones.where((z) => z.isBinding).toList();
    if (bindingZones.isEmpty) {
      final first = zones.isEmpty
          ? const ZoneFit(
              zone: BodyZone.torso, needLo: 0, needHi: 0, actual: 0)
          : zones.first;
      return ZoneFit(
        zone: first.zone,
        needLo: first.actual,
        needHi: first.actual,
        actual: first.actual,
      );
    }
    bindingZones.sort((a, b) {
      final s = b.shortfall.compareTo(a.shortfall);
      if (s != 0) return s;
      final e = b.excess.compareTo(a.excess);
      if (e != 0) return e;
      return b.needLo.compareTo(a.needLo);
    });
    return bindingZones.first;
  }

  /// 衣柜充分度：约束最紧的部位的达成率，封顶 1.25。
  double get coverage {
    final bindingZones = zones.where((z) => z.isBinding).toList();
    if (bindingZones.isEmpty) return 1.25;
    var worst = double.infinity;
    for (final z in bindingZones) {
      if (z.ratio < worst) worst = z.ratio;
    }
    return math.min(worst, 1.25);
  }

  /// 明显不足（<1）的部位，按缺口从大到小
  List<ZoneFit> get deficits {
    final out = zones.where((z) => z.isBinding && z.shortfall > 0.03).toList();
    out.sort((a, b) => b.shortfall.compareTo(a.shortfall));
    return out;
  }
}

/// 体育课洋葱式穿法的一个阶段。
class OutfitPhase {
  const OutfitPhase({
    required this.label,
    required this.garments,
    required this.action,
  });

  final String label;
  final List<ClothingItem> garments;

  /// 一句可执行的动作，如「脱掉小羽绒外套」
  final String action;

  String get garmentNames => garments.map((g) => g.name).join(' + ');
}

class OutfitSolution {
  OutfitSolution({
    required this.base,
    this.mid,
    required this.outer,
    this.shell,
    this.bottom,
    this.bottomInner,
    required this.accessories,
    this.optionalAccessories = const [],
    required this.rNeed,
    required this.rWear,
    required this.score,
    required this.reasons,
    required this.warnings,
    this.zones,
    this.phases = const [],
    this.peVenue,
    this.coverage = 1.0,
  });

  final ClothingItem base;

  /// 上身中层（卫衣 / 抓绒）。只在冷天出现，且必须压在外层下面。
  final ClothingItem? mid;
  final ClothingItem? outer;

  /// 仅在体育课的洋葱式热身里出现，叠在 insulation 之上
  final ClothingItem? shell;

  /// 下装。**穿连体衣（连衣裙/旗袍）时没有下装**，此时为 null。
  final ClothingItem? bottom;

  /// 下装内层（秋裤）。冷天才穿，压在外裤下面。
  final ClothingItem? bottomInner;

  /// **参与保暖计算**的配件（围巾/手套/棉帽）。缺了会冷，所以算法自动加。
  final List<ClothingItem> accessories;

  /// **不参与保暖计算**的配件（棒球帽/墨镜/袖套）。只做提示，穿不穿由人定。
  final List<ClothingItem> optionalAccessories;
  final double rNeed;
  final double rWear;
  final double score;
  final List<String> reasons;
  final List<String> warnings;

  /// 分区体检单（新求解器产出；v1 解为 null）
  final ZoneReport? zones;

  /// 体育课的分阶段穿法（通勤 → 运动 → 下课）
  final List<OutfitPhase> phases;

  /// 体育课场地
  final PeVenue? peVenue;

  /// 衣柜充分度：<0.85 就是"衣柜不够御寒"，要明确告知而不是照给凑数解
  final double coverage;

  bool get isPe => peVenue != null;

  /// 衣柜是否真的够：不够时 `warnings` 里一定有对应条目
  bool get wardrobeSufficient => coverage >= 0.85;

  double get misfit => rWear - rNeed;

  /// 用于敏感度分析：组合签名（含配件）
  String get signature {
    final ids = <String>[
      base.id,
      if (mid != null) mid!.id,
      if (outer != null) outer!.id,
      if (shell != null) shell!.id,
      if (bottom != null) bottom!.id,
      if (bottomInner != null) bottomInner!.id,
      ...accessories.map((a) => a.id),
    ]..sort();
    return ids.join('+');
  }

  /// 只看衣物的签名。配件随温度抖动不代表"穿搭方案变了"，
  /// 敏感度分析要用这个，否则会高估翻转率。
  String get garmentSignature {
    final ids = <String>[
      base.id,
      if (mid != null) mid!.id,
      if (outer != null) outer!.id,
      if (shell != null) shell!.id,
      if (bottom != null) bottom!.id,
      if (bottomInner != null) bottomInner!.id,
    ]..sort();
    return ids.join('+');
  }

  List<ClothingItem> get garments =>
      [base, ?mid, ?outer, ?shell, ?bottom, ?bottomInner];

  @override
  String toString() =>
      '${base.name}'
      '${mid != null ? " + ${mid!.name}" : ""}'
      '${outer != null ? "/${outer!.name}" : ""}'
      '${shell != null ? "/${shell!.name}" : ""}/${bottom?.name ?? "—"}'
      '(R=${rWear.toStringAsFixed(2)} need=${rNeed.toStringAsFixed(2)} '
      'score=${score.toStringAsFixed(1)})';
}
