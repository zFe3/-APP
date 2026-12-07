import 'dart:math' as math;

import '../core/constants/enums.dart';
import 'models.dart';

/// 分区热学参数。**所有系数仍是未标定的初值**，等真实反馈回归后替换。
///
/// 三条设计原则（也是与最早那版「全身热阻总和」的分水岭）：
/// 1. 需求按部位给，不是一个全身总和；
/// 2. 供给按部位算，下身不再乘一个"打折系数"去给上身腾地方；
/// 3. 风**不增加**供给，只削弱不防风那几层的有效热阻。
class ThermalParams {
  const ThermalParams({
    // ── 躯干 ────────────────────────────────────────────────
    this.tNeutralTorso = 24.0,
    this.rPerDegreeTorso = 0.017,
    this.maxTorsoThermal = 1.10,
    // ── 上肢 ────────────────────────────────────────────────
    // 裸露的小臂在 22℃ 左右是舒服的（有太阳更高），所以上臂的中性温度
    // 明显低于躯干。v1 把"袖子"只当成一条 ≤14℃ 的禁令，没有连续后果。
    this.tNeutralArms = 21.0,
    this.rPerDegreeArms = 0.014,
    this.maxArmsThermal = 0.60,
    // ── 下肢 ────────────────────────────────────────────────
    // 腿比躯干耐寒，但不是"10℃ 一条薄裤就行"：薄裤 0.13 clo 在 10℃
    // 明显不够，厚裤才是正常选择。中性温度 22℃、每度 0.0125 clo，
    // 于是 10℃ 需要 0.15、0℃ 需要 0.28、−10℃ 需要 0.40（秋裤+厚裤才够）。
    // 上界 0.50 是这套衣柜的物理天花板，再高只会天天报"衣柜不足"。
    this.tNeutralLegs = 22.0,
    this.rPerDegreeLegs = 0.0125,
    this.maxLegsThermal = 0.50,
    // ── 头颈 / 手 ───────────────────────────────────────────
    this.tNeutralHead = 12.0,
    this.rPerDegreeHead = 0.012,
    this.maxHeadThermal = 0.18,
    this.headWindBonus = 0.015,
    this.tNeutralHands = 10.0,
    this.rPerDegreeHands = 0.010,
    this.maxHandsThermal = 0.16,
    this.handsWindBonus = 0.012,
    // ── 舒适带 ──────────────────────────────────────────────
    this.bandScale = 1.35,
    this.bandSlack = 0.04,
    this.bandFloor = 0.12,
    // ── 惩罚权重 ────────────────────────────────────────────
    this.wCold = 3.0,
    this.wHot = 1.0,
    this.wTorso = 1.0,
    this.wArms = 0.7,
    this.wLegs = 0.9,
    // ── 风 ──────────────────────────────────────────────────
    this.windPenetration = 0.18,
    this.windPenetrationFrom = 3,
    this.windStrong = 5,
    // ── 体育课 ──────────────────────────────────────────────
    this.peMetabolicBonus = 6.0,
    this.peIndoorFloorC = 18.0,
    this.peOutdoorDefaultBelowC = 5.0,
    this.peActiveWeight = 0.65,
    // ── 配件触发（由需求驱动，不再有 8℃ / 10℃ 硬门槛）──────────
    this.headAccessoryTrigger = 0.05,
    this.beanieTrigger = 0.07,
    this.gloveTrigger = 0.05,
    // ── 安全上限（硬规则。允许是阈值——这是安全，不是精度）──────
    this.outerForbiddenAbove = 27.0,
    this.insulationForbiddenAbove = 20.0,
    this.shellForbiddenAbove = 24.0,
    this.shellLayerMaxTemp = 4.0,
    this.peShellOverInsulationMaxC = 12.0,
    this.maxPieces = 5,
    // ── 叠穿 ────────────────────────────────────────────────
    // 上身中层（卫衣/抓绒）只在 18℃ 以下出现；秋裤只在 6℃ 以下出现。
    // 再高就是"为了叠而叠"，只会让方案变臃肿。
    this.midLayerMaxTemp = 18.0,
    this.bottomInnerMaxTemp = 6.0,
    // 外套当"中层"（秋衣 + 薄外套 + 厚羽绒）只在 8℃ 以下成立；
    // 暖天里两件外套叠着只是笨重。
    this.coatMidMaxTemp = 8.0,
    // ── 择优 ────────────────────────────────────────────────
    this.tieEpsilon = 0.0015,
    this.windReward = 0.03,
    this.piecePenalty = 0.0006,
    // 雨：湿冷压力乘在"外层挡不挡得住"上。v1 是布尔硬禁（12℃/6 级），
    // 于是同一场雨在 0.5℃ 内从"必须冲锋衣"跳到"什么都不用"。
    this.wRain = 0.30,
  });

  final double tNeutralTorso;
  final double rPerDegreeTorso;
  final double maxTorsoThermal;

  final double tNeutralArms;
  final double rPerDegreeArms;
  final double maxArmsThermal;

  final double tNeutralLegs;
  final double rPerDegreeLegs;
  final double maxLegsThermal;

  final double tNeutralHead;
  final double rPerDegreeHead;
  final double maxHeadThermal;
  final double headWindBonus;

  final double tNeutralHands;
  final double rPerDegreeHands;
  final double maxHandsThermal;
  final double handsWindBonus;

  final double bandScale;
  final double bandSlack;
  final double bandFloor;

  final double wCold;
  final double wHot;
  final double wTorso;
  final double wArms;
  final double wLegs;

  final double windPenetration;
  final int windPenetrationFrom;
  final int windStrong;

  final double peMetabolicBonus;
  final double peIndoorFloorC;
  final double peOutdoorDefaultBelowC;
  final double peActiveWeight;

  final double headAccessoryTrigger;
  final double beanieTrigger;
  final double gloveTrigger;

  final double outerForbiddenAbove;
  final double insulationForbiddenAbove;
  final double shellForbiddenAbove;
  final double shellLayerMaxTemp;

  /// 室外体育课允许「壳罩羽绒」的上限温度。再暖就不需要两层外层了。
  final double peShellOverInsulationMaxC;
  final int maxPieces;
  final double midLayerMaxTemp;
  final double bottomInnerMaxTemp;
  final double coatMidMaxTemp;

  final double tieEpsilon;
  final double windReward;
  final double piecePenalty;
  final double wRain;

  /// 用户自录衣物没有 clo 标定，用 warmth 档位线性映射到 0.06–0.36 clo。
  double warmR(int warmth) => 0.06 + 0.033 * (warmth - 1);

  /// 躯干需求下界（对体感温度单调不增）
  double torsoThermal(double t) =>
      _need(t, tNeutralTorso, rPerDegreeTorso, maxTorsoThermal);

  double armsThermal(double t) =>
      _need(t, tNeutralArms, rPerDegreeArms, maxArmsThermal);

  double legsThermal(double t) =>
      _need(t, tNeutralLegs, rPerDegreeLegs, maxLegsThermal);

  /// 头颈需求。风力单独加成：风寒对末梢的影响在平均体感里被稀释了。
  double headThermal(double t, double windStress) =>
      _need(t, tNeutralHead, rPerDegreeHead, maxHeadThermal) +
      headWindBonus * windStress;

  double handsThermal(double t, double windStress) =>
      _need(t, tNeutralHands, rPerDegreeHands, maxHandsThermal) +
      handsWindBonus * windStress;

  static double _need(double t, double neutral, double perDegree, double cap) {
    final raw = perDegree * (neutral - t);
    if (raw <= 0) return 0;
    if (raw > cap) return cap;
    return raw;
  }

  /// 舒适带上界。`bandFloor` 是高温段的解药：没有它，需求触底到 0 时
  /// 任何一件衣服都算"过厚"，于是 25℃ 以上 `fitLabel` 恒定"偏厚"。
  double bandHi(double needLo) =>
      math.max(bandFloor, needLo * bandScale + bandSlack);

  double zoneWeight(BodyZone z) => switch (z) {
        BodyZone.torso => wTorso,
        BodyZone.arms => wArms,
        BodyZone.legs => wLegs,
        // 头手由配件单独满足，不参与衣物组合打分，否则"没围巾"会把选衣带偏。
        BodyZone.head || BodyZone.hands || BodyZone.feet => 0.0,
      };

  /// 某个部位的需求下界
  double needLo(BodyZone z, double t, double windStress) => switch (z) {
        BodyZone.torso => torsoThermal(t),
        BodyZone.arms => armsThermal(t),
        BodyZone.legs => legsThermal(t),
        BodyZone.head => headThermal(t, windStress),
        BodyZone.hands => handsThermal(t, windStress),
        BodyZone.feet => 0.0,
      };
}

/// 一件衣物在各部位上的覆盖系数。
///
/// 由 `role + sleeve` 推导，**不需要数据库新增列**：现有 `warmth` 列继续用，
/// 只是解释成 clo 档位；袖长决定上肢覆盖度，于是"短袖"第一次有了独立的
/// 后果（以前只在 ≤14℃ 被一条禁令间接管着）。
Map<BodyZone, double> coverageOf(ClothingItem c) => switch (c.role) {
      LayerRole.base => c.sleeve == Sleeve.short
          ? const {BodyZone.torso: 0.95, BodyZone.arms: 0.30}
          : const {BodyZone.torso: 1.0, BodyZone.arms: 0.95},
      LayerRole.outerLight => const {BodyZone.torso: 0.90, BodyZone.arms: 0.85},
      LayerRole.insulation => const {BodyZone.torso: 0.95, BodyZone.arms: 0.65},
      LayerRole.shell => const {BodyZone.torso: 0.88, BodyZone.arms: 0.82},
      LayerRole.bottom => const {BodyZone.legs: 1.0},
      // 秋裤贴身穿，外裤压在外面，实际贡献由 supplyOf 的叠穿折减再打折
      LayerRole.bottomInner => const {BodyZone.legs: 1.0},
      // 配件不在这里——它们由 `accessoryCover` 单独描述
      LayerRole.accessory => const {},
    };

/// 配件的覆盖向量（按 id）。配件不进衣物组合打分，只按需求阈值决定加不加。
const Map<String, Map<BodyZone, double>> accessoryCover = {
  'acc-gloves': {BodyZone.hands: 1.0},
  'acc-scarf': {BodyZone.head: 0.60},
  'acc-beanie': {BodyZone.head: 0.85},
  'acc-cap': {BodyZone.head: 0.30},
  'acc-sleevelet': {BodyZone.arms: 0.55},
  'acc-sunglasses': {},
};

/// 单件衣物的等效热阻（clo）。优先用显式标定值。
double thermalR(ClothingItem c, ThermalParams p) =>
    c.rOverride ?? p.warmR(c.warmth);

/// 风对**非防风层**的削弱比例（0–1）。防风层 windBlock 越高越不吃亏。
///
/// 风在这里是**减法**：v1 把风当成额外热阻加到供给上，等于把
/// "体感已含风寒"和"再加一份防风热阻"重复算了一次。
double windDegrade(ClothingItem c, ThermalParams p, double windStress) {
  if (windStress <= 0) return 0;
  final shield = (c.windBlock / 0.6).clamp(0.0, 1.0);
  return p.windPenetration * windStress * (1 - shield);
}

/// 叠穿折减：中层被外层压住、秋裤被外裤压住，实际贡献小于单穿。
/// 不折减会让「秋裤+薄裤」顶得上一条冬裤，冷天就会一直建议穿两条薄衣服。
const double midLayerScale = 0.80;
const double innerBottomScale = 0.60;

/// 一组衣物在某一阵风下的分区供给
///
/// [scale] 按衣物 id 给贡献打折，用于叠穿折减：`{mid.id: 0.8, 秋裤.id: 0.55}`。
Map<BodyZone, double> supplyOf(
  List<ClothingItem> garments,
  ThermalParams p,
  double windStress, {
  Map<String, double> scale = const {},
}) {
  final out = <BodyZone, double>{
    BodyZone.torso: 0,
    BodyZone.arms: 0,
    BodyZone.legs: 0,
  };
  for (final g in garments) {
    final cover = coverageOf(g);
    if (cover.isEmpty) continue;
    final k = scale[g.id] ?? 1.0;
    final eff = thermalR(g, p) * (1 - windDegrade(g, p, windStress)) * k;
    cover.forEach((zone, c) {
      out[zone] = (out[zone] ?? 0) + eff * c;
    });
  }
  return out;
}

/// 配件对分区的供给（参与保暖的配件才需要）
Map<BodyZone, double> accessorySupplyOf(
  Iterable<ClothingItem> accessories,
  ThermalParams p,
) {
  final out = <BodyZone, double>{BodyZone.head: 0, BodyZone.hands: 0};
  for (final a in accessories) {
    final cover = accessoryCover[a.id];
    if (cover == null || cover.isEmpty) continue;
    final r = thermalR(a, p);
    cover.forEach((zone, c) {
      out[zone] = (out[zone] ?? 0) + r * c;
    });
  }
  return out;
}
