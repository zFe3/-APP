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
    /// 雨基本会下：地面积水，鞋一定会湿
    final rainLikely = ctx.precipProb >= 0.50;

    /// 大到需要雨靴的程度
    final heavyRain = ctx.precipProb >= 0.75;
    // 与穿衣共用同一个"雨要不要靠装备解决"的判据
    final rainForcesWaterproof = ctx.rainNeedsGear;
    final hot = t >= heatThreshold;
    final freezing = t <= coldThreshold;

    final reasons = <String>[];
    final warnings = <String>[];

    List<ShoeItem> pool = shoes;

    // 雨靴是雨具，不是"更保暖的鞋"：不下雨时不该出现在候选里。
    // 否则干天会因为鞋底防滑分高被选中，出现 10℃ 晴天穿雨靴这种事。
    if (!rainLikely) {
      pool = pool.where((s) => s.category != ShoeCategory.rainBoot).toList();
    }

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

    final dryShoes = pool.where((s) => s.waterproof).toList();
    if (rainForcesWaterproof) {
      if (dryShoes.isEmpty) {
        warnings.add('降水 ${(ctx.precipProb * 100).round()}% 又冷：鞋柜里没有防水鞋，'
            '出门套个防水鞋套，回宿舍把鞋晾开');
      } else {
        pool = dryShoes;
        reasons.add('湿冷有雨 → 只保留防水鞋');
      }
    } else if (raining) {
      // 下雨不是"带伞就不用管鞋"：鞋湿了会一直湿到晚上，地面湿滑也不便行动。
      if (dryShoes.isEmpty) {
        warnings.add('有雨（${(ctx.precipProb * 100).round()}%）：鞋会湿、回家还得晾，'
            '鞋柜里没有防水鞋，可以套个防水鞋套');
      } else {
        reasons.add('有雨 → 优先防水鞋');
      }
    }

    // 高温排除闷热鞋款；但雨天要留防水鞋的活路，否则等于"下雨只能湿脚"
    if (hot && !rainLikely) {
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
      // 下雨天防水鞋要明显加分：鞋湿了会一路湿到晚上，这不是小事
      if (raining && s.waterproof) score += 8;
      // 大雨再给雨靴一票（南方暴雨、地面积水）
      if (heavyRain && s.category == ShoeCategory.rainBoot) score += 6;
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
