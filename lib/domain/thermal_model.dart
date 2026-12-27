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
    this.maxLegsThermal = 0.47,
    // ── 头颈 / 手 ───────────────────────────────────────────
    this.tNeutralHead = 12.0,
    this.rPerDegreeHead = 0.012,
    this.maxHeadThermal = 0.18,
    this.headWindBonus = 0.015,
    this.tNeutralHands = 10.0,
    this.rPerDegreeHands = 0.010,
    this.maxHandsThermal = 0.16,
    this.handsWindBonus = 0.012,
    // 躯干的风需求：阵风把体感往下拽，而衣柜的"厚一档"要靠它推。
    this.torsoWindBonus = 0.04,
    // ── 穿衣标准偏移（R27）────────────────────────────────────
    // 用户口径「穿衣指数标准 −0.06 clo」：只降躯干/上肢/下肢的总需求，
    // 在风叠加之后、与 0 取大之前生效；头/手/脚需求与配件触发阈值不动。
    // 置 0 即回到 R26 旧口径（逐项一致，便于回归对照）。
    this.demandOffsetClo = -0.06,
    // ── 舒适带 ──────────────────────────────────────────────
    this.bandScale = 1.35,
    this.bandSlack = 0.04,
    this.bandFloor = 0.12,
    this.legBandScale = 1.15,
    this.legBandSlack = 0.03,
    // ── 惩罚权重 ────────────────────────────────────────────
    this.wCold = 3.0,
    this.wHot = 1.0,
    this.wArmsHot = 0.15,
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
    this.headAccessoryTrigger = 0.075,
    this.beanieTrigger = 0.095,
    this.gloveTrigger = 0.06,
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

  /// 躯干的风需求增量（乘 windStress）。
  final double torsoWindBonus;

  /// 穿衣标准偏移（clo）：只作用于躯干/上肢/下肢的需求，默认 −0.06。
  ///
  /// `needLo` 里先算「热需求 + 风叠加」，再加本偏移，最后与 0 取大；
  /// 头颈/手/脚与 `headAccessoryTrigger`/`beanieTrigger`/`gloveTrigger`
  /// 均不受影响。设为 0 时与旧公式逐项一致。
  final double demandOffsetClo;

  final double bandScale;
  final double bandSlack;
  final double bandFloor;

  /// 腿部舒适带的上下斜率/余量（比躯干窄：腿的档位少、跨度大）。
  final double legBandScale;
  final double legBandSlack;

  final double wCold;
  final double wHot;

  /// 胳膊"过厚"的权重。袖子跟躯干是同一件衣服，去掉外层胳膊跟着冷，
  /// 所以胳膊的过厚几乎不可执行，只留一点点用于打平手。
  final double wArmsHot;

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

  /// 躯干需求下界（对体感温度单调不增）。
  ///
  /// 这里不是线性外推，而是一条从真实反馈标出来的折线。真实体感在 0℃
  /// 以下会"钝化"：厚羽绒就那一件，再冷也只是内层从薄长袖换成秋衣，
  /// 温差并不会像线性模型那样一路拉大（0℃→−5℃ 线性要差 0.09，而衣橱里
  /// 相邻两档只差 0.03，于是深冬怎么调都差一档）。
  static const List<(double, double)> _torsoKnots = [
    (-30, 0.81),
    (-20, 0.77),
    (-15, 0.72),
    (-10, 0.62),
    (-5, 0.53),
    (0, 0.49),
    (5, 0.49),
    (10, 0.42),
    (15, 0.35),
    (18, 0.22),
    (22, 0.10),
    (26, 0.0),
  ];

  double torsoThermal(double t) => _knots(_torsoKnots, t);

  /// 折线插值，段内用 smoothstep：拐点处不出台阶。
  static double _knots(List<(double, double)> knots, double t) {
    if (t <= knots.first.$1) return knots.first.$2;
    if (t >= knots.last.$1) return knots.last.$2;
    for (var i = 0; i < knots.length - 1; i++) {
      final (x0, y0) = knots[i];
      final (x1, y1) = knots[i + 1];
      if (t <= x1) {
        final u = (t - x0) / (x1 - x0);
        return y0 + (y1 - y0) * (u * u * (3 - 2 * u));
      }
    }
    return knots.last.$2;
  }

  double armsThermal(double t) =>
      _need(t, tNeutralArms, rPerDegreeArms, maxArmsThermal);

  /// 腿部需求下界（对体感温度单调不增）。
  ///
  /// 同样是从反馈标出来的折线：15℃ 要"厚裤子"而不是薄裤子，5℃ 要加绒，
  /// −10℃ 已经不需要再套秋裤——腿和躯干不一样，腿的档位少、每档跨度大。
  static const List<(double, double)> _legKnots = [
    (-30, 0.49),
    (-20, 0.47),
    (-15, 0.46),
    (-10, 0.34),
    (-5, 0.32),
    (0, 0.32),
    (5, 0.31),
    (8, 0.25),
    (10, 0.245),
    (15, 0.24),
    (18, 0.20),
    (22, 0.13),
    (26, 0.0),
  ];

  double legsThermal(double t) => _knots(_legKnots, t);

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

  /// 按部位给舒适带上界。
  ///
  /// 腿的档位少、每档跨度大（薄裤→牛仔→厚裤→加绒冬裤），bandScale 用
  /// 躯干那套 1.35 的话，10℃ 的"加绒冬裤"会整体落进带内，于是永远压过
  /// 一条刚好的厚裤子。腿的带宽收窄到 1.15，让它按"最接近的那一条"取舍。
  double bandHiFor(BodyZone zone, double needLo) {
    if (zone != BodyZone.legs) return bandHi(needLo);
    return math.max(bandFloor, needLo * legBandScale + legBandSlack);
  }

  double zoneWeight(BodyZone z) => switch (z) {
        BodyZone.torso => wTorso,
        BodyZone.arms => wArms,
        BodyZone.legs => wLegs,
        // 头手由配件单独满足，不参与衣物组合打分，否则"没围巾"会把选衣带偏。
        BodyZone.head || BodyZone.hands || BodyZone.feet => 0.0,
      };

  /// 某个部位的需求下界
  double needLo(BodyZone z, double t, double windStress) => switch (z) {
        // 风不是"把衣服吹薄"，而是"把身体吹冷"。只削供给的话，六级的 −5℃
        // 仍然能用一件小羽绒凑够，但人站在操场上就是冷——所以躯干也补一点
        // 风需求，让衣柜主动往厚一档走。
        //
        // R27 穿衣标准：三部位总需求按 `demandOffsetClo` 下调（默认 −0.06）。
        // 躯干先加风再减偏移，最后与 0 取大；arms/legs 直接加减偏移后夹到 0。
        // 下限放在偏移之后，所以高温段不会出现负需求，也不会因先夹 0 再减
        // 而把风需求"吃掉"。
        BodyZone.torso => math.max(
            0.0,
            torsoThermal(t) +
                torsoWindBonus * windStress +
                demandOffsetClo),
        BodyZone.arms => math.max(0.0, armsThermal(t) + demandOffsetClo),
        BodyZone.legs => math.max(0.0, legsThermal(t) + demandOffsetClo),
        // 头颈/手由配件单独满足，脚不参与保暖：三者都不吃穿衣标准偏移。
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
Map<BodyZone, double> coverageOf(ClothingItem c) {
  final arms = c.sleeve == Sleeve.short ? 0.30 : 0.95;
  switch (c.category) {
    case 'skirt':
      // 裙子只盖住一部分腿：同样保暖档下，它挡不住裤腿那一圈风
      return const {BodyZone.legs: 0.55};
    case 'dress':
    case 'qipao':
      // 连体衣物：上身盖住、下摆只到大腿，腿要靠秋裤/打底
      return {BodyZone.torso: 0.95, BodyZone.arms: arms, BodyZone.legs: 0.45};
    case 'hat':
      return const {BodyZone.head: 0.85};
    case 'scarf':
      return const {BodyZone.head: 0.60};
    case 'gloves':
      return const {BodyZone.hands: 1.0};
    case 'sleevelet':
      return const {BodyZone.arms: 0.55};
  }
  return switch (c.role) {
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
}

/// 配件的覆盖向量：先认内置 id，再认用户录入时选的品类。
const Map<String, Map<BodyZone, double>> accessoryCover = {
  'acc-gloves': {BodyZone.hands: 1.0},
  'acc-scarf': {BodyZone.head: 0.60},
  'acc-beanie': {BodyZone.head: 0.85},
  'acc-cap': {BodyZone.head: 0.30},
  'acc-sleevelet': {BodyZone.arms: 0.55},
  'acc-sunglasses': {},
  // 用户自己录入的配件按品类归位
  'hat': {BodyZone.head: 0.80},
  'scarf': {BodyZone.head: 0.60},
  'gloves': {BodyZone.hands: 1.0},
  'sleevelet': {BodyZone.arms: 0.55},
  'sunglasses': {},
};

Map<BodyZone, double>? accessoryCoverOf(ClothingItem a) =>
    accessoryCover[a.id] ?? accessoryCover[a.category];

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
    // 裤腿是"外面那一层"，风打不透它；把防风折减套在下装上，会让
    // 10℃ 的三级风凭空多出一条加绒冬裤。躯干/手臂才需要这项折减。
    final degradable = g.role != LayerRole.bottom &&
        g.role != LayerRole.bottomInner;
    final eff = thermalR(g, p) *
        (degradable ? 1 - windDegrade(g, p, windStress) : 1.0) *
        k;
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
    final cover = accessoryCoverOf(a);
    if (cover == null || cover.isEmpty) continue;
    final r = thermalR(a, p);
    cover.forEach((zone, c) {
      out[zone] = (out[zone] ?? 0) + r * c;
    });
  }
  return out;
}
