import 'dart:math' as math;

import 'models.dart';

/// 平滑阶跃：0 → 1，两端导数为 0。
///
/// v1 里"雨要不要靠衣服挡"是一个布尔开关（12℃ 或 6 级风），于是同一场雨
/// 在 0.5℃ 内从"必须防水外层"跳到"什么都不用"。物理量本身是连续的，
/// 判据也应该是连续的。
double smoothstep(double x, double edge0, double edge1) {
  if (edge1 <= edge0) return x >= edge1 ? 1.0 : 0.0;
  final t = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// 一次决策真正需要的场景量。
///
/// 衣服、鞋、配件**共用这一份**，不再各写一套阈值。v1 出现过「13℃ 下雨，
/// 衣服说不用挡雨、鞋却换了防水靴」——两处各写一份 12℃/6 级，迟早分叉。
class WeatherContext {
  const WeatherContext({
    required this.tempC,
    required this.windScale,
    required this.precipProb,
  });

  factory WeatherContext.of(WeatherInput w) => WeatherContext(
        tempC: w.effectiveFeels,
        windScale: w.effectiveWind,
        precipProb: _asFraction(w.precipProb),
      );

  /// 兜底：万一把百分数直接塞进来，也能按 0–1 理解。
  ///
  /// 上游 `HourlyPoint.precipProbPct` / `WeatherDigest.precipProb` 都是
  /// 0–100 的百分数。单位混用不会报错，只会让"天天都在下雨"——
  /// 这个坑真踩过：`smoothstep(10, 0.40, 0.90)` 直接饱和成 1。
  static double _asFraction(double v) {
    final f = v > 1.0 ? v / 100.0 : v;
    return f.clamp(0.0, 1.0).toDouble();
  }

  /// 已含风寒的体感温度（微风/强风的体感差由天气源给出，这里不重复折算）
  final double tempC;
  final int windScale;

  /// 0–1
  final double precipProb;

  /// 风的"体感压力"，2 级起步，6 级封顶
  double get windStress =>
      smoothstep(windScale.toDouble(), 2, 6);

  /// 冷到"雨必须靠衣服挡"的程度：≤4℃ 为 1，≥16℃ 为 0
  double get coldFactor => smoothstep(16 - tempC, 0, 12);

  /// 雨 + 风：风把雨打成斜的，也把外层打透
  double get rainWindFactor => smoothstep(windScale.toDouble(), 3, 6);

  /// 湿冷压力。**衣物与鞋共用这个值**，阈值也共用。
  ///
  /// 30℃ 的雨：coldFactor 0、风 4 级 → 0.41，低于阈值，答案是伞。
  /// 10℃ 的雨：coldFactor≈0.5 → 0.60，必须防水外层。
  /// 5℃ 的雨：coldFactor≈0.92 → 0.94，必须防水外层 + 防风。
  double get wetness =>
      smoothstep(precipProb, 0.40, 0.90) *
      (0.20 + 0.80 * math.max(coldFactor, rainWindFactor));

  /// 雨水是否必须由装备解决（否则只是"带伞"）
  ///
  /// 除了连续压力，还有一条硬常识：15℃ 以下、降水概率过半，伞撑不住裤子
  /// 和肩膀，靠一件挡雨外层比靠伞稳。这条曾经漏掉，于是 10℃ 的雨给出了
  /// 「卫衣 + 薄外套」——淋十分钟就透，用户直接回"上身冷了"。
  bool get rainNeedsGear =>
      wetness >= 0.50 || (precipProb >= 0.50 && tempC <= 15);

  /// 雨"值得为它换外层"的连续压力。
  ///
  /// 三件事决定它有多大：降水概率、**降水是不是液态**（−2℃ 以下是雪，
  /// 雪不会把外套打透，旧公式在 −10℃ 反而压力最大，于是雪天逼出冲锋衣）、
  /// 以及温度是不是凉到需要一件挡雨外层（16℃ 以上淋一会儿不至于冷，
  /// 交给伞；否则 20℃ 阵雨也会被逼着套冲锋衣，还会自相矛盾地判"偏厚"）。
  double get liquidPrecip => smoothstep(tempC, -2, 6);

  double get rainGearPressure =>
      smoothstep(precipProb, 0.40, 0.90) *
      liquidPrecip *
      (0.50 + 0.50 * rainWindFactor) *
      (1 - smoothstep(tempC, 10, 16));

  /// 有雨提示（即使不需要装备）
  bool get wetHint => precipProb >= 0.30;

  bool get hot => tempC >= 26;
  bool get freezing => tempC <= 0;

  /// 需要明确防风外层的程度
  double get windProofNeed => smoothstep(windScale.toDouble(), 3, 6);

  /// 墨镜/遮阳：不下雨又不冷
  bool get sunExposure => precipProb <= 0.30 && tempC >= 8;
}
