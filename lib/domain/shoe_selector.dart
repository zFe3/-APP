import '../core/constants/enums.dart';
import 'models.dart';
import 'weather_context.dart';

class ShoeSelection {
  const ShoeSelection({
    required this.shoe,
    required this.score,
    required this.reasons,
    required this.warnings,
  });

  final ShoeItem? shoe;
  final double score;
  final List<String> reasons;
  final List<String> warnings;
}

/// 鞋的决策逻辑与衣物不同：**硬约束优先**，因为「体育课必须穿运动鞋」
/// 「下雨必须防水」不是可以拿分数交换的偏好。
///
/// v1 在这里又写了一份穿衣判据（`t < 12 || wind >= 6`），于是同一天
/// 13℃ 下雨会出现"衣服说不用挡雨、鞋却换了防水靴"。现在两者都读
/// [WeatherContext]，阈值只存在一处。
class ShoeSelector {
  const ShoeSelector({
    this.heatThreshold = 26,
    this.coldThreshold = 0,
    this.rainThreshold = 0.30,
  });

  final double heatThreshold;
  final double coldThreshold;

  /// 低于此概率只是"可能下雨"，提示带伞但不强制换鞋
  final double rainThreshold;

  ShoeSelection select({
    required List<ShoeItem> shoes,
    required WeatherInput weather,
  }) {
    if (shoes.isEmpty) {
      return const ShoeSelection(
        shoe: null,
        score: 0,
        reasons: [],
        warnings: ['鞋柜为空，先录入一双'],
      );
    }

    final ctx = WeatherContext.of(weather);
    final t = ctx.tempC;
    final pe = weather.activity == Activity.pe;
    final raining = ctx.precipProb >= rainThreshold;
    // 与穿衣共用同一个"雨要不要靠装备解决"的判据
    final rainForcesWaterproof = ctx.rainNeedsGear;
    final hot = t >= heatThreshold;
    final freezing = t <= coldThreshold;

    final reasons = <String>[];
    final warnings = <String>[];

    List<ShoeItem> pool = shoes;

    if (pe) {
      final sports =
          pool.where((s) => s.activityTags.contains('sports')).toList();
      if (sports.isEmpty) {
        warnings.add('今天有体育课，但鞋柜里没有运动鞋');
      } else {
        pool = sports;
        reasons.add('体育课 → 只保留运动鞋');
      }
    }

    if (rainForcesWaterproof) {
      final dry = pool.where((s) => s.waterproof).toList();
      if (dry.isEmpty) {
        warnings.add(
            '降雨 ${(ctx.precipProb * 100).round()}% 且湿冷，没有防水鞋；尽量走干路');
      } else {
        pool = dry;
        reasons.add('湿冷有雨 → 只保留防水鞋');
      }
    } else if (raining) {
      warnings.add('有雨，带伞即可；鞋子不必为此换成防水款');
    }

    if (hot) {
      final breathable =
          pool.where((s) => s.breathability >= 3 && s.warmth <= 6).toList();
      if (breathable.isEmpty) {
        // 退一步也不许回到冬靴：按保暖档从低到高取一批
        final lightest = pool.where((s) => s.warmth <= 6).toList();
        if (lightest.isNotEmpty) pool = lightest;
        warnings.add('体感 ${t.toStringAsFixed(0)}℃，鞋柜里没有透气鞋');
      } else {
        pool = breathable;
        reasons.add('高温 → 排除闷热鞋款');
      }
    }

    if (freezing) {
      // 结冰风险只做加分，不做硬过滤：没有防滑鞋也得穿鞋出门
      reasons.add('体感 ≤0℃，优先防滑');
    }

    // 脚部目标保暖：比躯干低一档（脚部末梢，但鞋本身包裹性强）
    final targetFoot = ((24 - t) / 3).clamp(1.0, 10.0).toDouble();

    ShoeItem? best;
    var bestScore = double.negativeInfinity;
    for (final s in pool) {
      var score = 100.0;
      score -= 12 * ((s.warmth - targetFoot).abs() / 9);
      if (pe && s.activityTags.contains('sports')) score += 10;
      // 只在「带伞即可」的雨天给一点点倾斜：真需要防水时上面已经硬过滤了。
      // 给 6 分会让 15℃ 的毛毛雨也把帆布鞋换成冬靴，和"带伞即可"自相矛盾。
      if (raining && s.waterproof) score += 2;
      if (freezing) score += 3 * (s.soleGrip / 5);
      if (weather.activity == Activity.exam && s.formality >= 3) score += 6;
      if (weather.activity == Activity.lesson && s.formality == 1) score += 1;
      if (score > bestScore) {
        bestScore = score;
        best = s;
      }
    }

    return ShoeSelection(
      shoe: best,
      score: bestScore,
      reasons: reasons,
      warnings: warnings,
    );
  }
}
