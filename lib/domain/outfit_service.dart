import '../core/constants/enums.dart';
import 'models.dart';
import 'outfit_engine.dart';
import 'shoe_selector.dart';
import 'thermal_model.dart';
import 'weather_context.dart';
import 'weather_condition.dart';
import 'weather_digest.dart';

/// 一次完整的推荐结果：衣服组合 + 鞋 + 需要的提示
class OutfitRecommendation {
  const OutfitRecommendation({
    required this.solution,
    required this.shoes,
    required this.digest,
    required this.rainNeedsGear,
    this.timeline = const [],
    this.weatherNow,
  });

  final OutfitSolution solution;
  final ShoeSelection shoes;
  final WeatherDigest digest;

  /// 这场雨是否需要靠衣物挡（否则是伞的事）
  final bool rainNeedsGear;

  /// 一天里的穿脱时间线：体育课是「热身 / 运动中」，平时是「中午 / 傍晚」。
  final List<OutfitPhase> timeline;

  /// R18：当前整点天气现象 + 当前气温/体感（由同一份合并天气取最近整点）。
  /// 只用于展示，不参与任何穿搭公式；null 时穿搭卡不显示天气行。
  final WeatherNow? weatherNow;

  List<String> get warnings => [
        ...solution.warnings,
        ...shoes.warnings,
      ];

  /// 人话评价。**看最吃紧的那个部位**，不是一个全身平均：
  /// v1 把上下身合成一个标量，于是「上身够、下身差一截」也显示"刚刚好"。
  String get fitLabel {
    final zones = solution.zones;
    if (zones == null) return '刚刚好';
    final b = zones.binding;
    if (b.shortfall >= 0.04) return '${b.kindLabel}偏薄，建议加一件';
    if (b.shortfall > 0.005) return '${b.kindLabel}略薄';
    // 「厚」只报那些**脱一件真能解决**的部位。胳膊和身体共用同一件衣服的袖子，
    // 10℃ 的长袖+外套叠起来必然超出小臂需求，但脱掉外套会冻到躯干——
    // 说「胳膊偏厚，可以减一件」是把模型的副作用当成建议讲给用户。
    final fixable = zones.zones
        .where((z) => z.excess > 0.005)
        .where((z) => z.zone == BodyZone.torso || z.zone == BodyZone.legs);
    if (fixable.isEmpty) return '刚刚好';
    final t = fixable.reduce((a, b) => a.excess >= b.excess ? a : b);
    if (t.excess >= 0.06) {
      // 只有一层能脱的时候别说"可以减一件"：短袖单穿在 26℃ 被判偏厚，
      // 减一件就什么也不剩了。
      return _canPeel(t.zone) ? '${t.kindLabel}偏厚，可以减一件' : '${t.kindLabel}偏厚';
    }
    // 舒适带有 0.12 的地板，薄裤子在 20℃ 以上会一直"超"出 0.006 —— 这种量级
    // 不该变成一句提示，否则晴天永远挂着"下身略厚"。
    if (t.excess >= 0.02) return '${t.kindLabel}略厚';
    return '刚刚好';
  }

  /// 这个部位是否还有一层可脱（上身看层数，下身看有没有秋裤）。
  bool _canPeel(BodyZone zone) {
    if (zone == BodyZone.legs) {
      return solution.bottom != null && solution.bottomInner != null;
    }
    final layers = [solution.base, solution.mid, solution.outer, solution.shell]
        .whereType<ClothingItem>()
        .length;
    return layers > 1;
  }

  /// 衣柜里没有的东西，明确告诉用户缺什么，而不是静默降级
  List<String> get gaps => [
        if (shoes.shoe == null) '鞋柜里没有可用的鞋',
        if (rainNeedsGear && !_hasWaterproof) '没有防水外层或防水鞋',
        if (!solution.wardrobeSufficient)
          '衣柜不足以应对 ${digest.feels.toStringAsFixed(0)}℃'
              '（保暖上限约 ${(solution.coverage * 100).round()}%）',
      ];

  bool get _hasWaterproof =>
      (solution.outer?.waterproof ?? false) ||
      (solution.shell?.waterproof ?? false) ||
      (shoes.shoe?.waterproof ?? false);
}

/// 把"天气 + 衣柜 + 鞋柜"变成一套搭配。
///
/// 纯函数、无 IO：数据从 DB 取，决策在这里做，方便单测覆盖边界。
class OutfitService {
  const OutfitService({
    this.params = const ThermalParams(),
    this.shoeSelector = const ShoeSelector(),
  });

  final ThermalParams params;
  final ShoeSelector shoeSelector;

  OutfitRecommendation? recommend({
    required WeatherDigest digest,
    required List<ClothingItem> wardrobe,
    required List<ShoeItem> shoes,
    Activity activity = Activity.lesson,
    PeVenue? peVenue,
    double zoneFeelsDelta = 0,
    int zoneWindDelta = 0,
    double rBias = 0,
    WeatherNow? weatherNow,
  }) {
    final weather = _input(
      digest: digest,
      activity: activity,
      peVenue: peVenue,
      zoneFeelsDelta: zoneFeelsDelta,
      zoneWindDelta: zoneWindDelta,
    );
    final solution = OutfitEngine(params, rBias: rBias).solve(
      wardrobe: wardrobe,
      weather: weather,
    );
    if (solution == null) return null;
    return _wrap(
      solution: solution,
      digest: digest,
      wardrobe: wardrobe,
      shoes: shoes,
      activity: activity,
      weather: weather,
      weatherNow: weatherNow,
    );
  }

  /// 「换一套」用的候选列表：第一项与 [recommend] 完全一致，后面的必须换了
  /// 至少一件衣物（配件、鞋不算）——否则按一下等于没按。
  List<OutfitRecommendation> recommendAll({
    required WeatherDigest digest,
    required List<ClothingItem> wardrobe,
    required List<ShoeItem> shoes,
    Activity activity = Activity.lesson,
    PeVenue? peVenue,
    double zoneFeelsDelta = 0,
    int zoneWindDelta = 0,
    int limit = 6,
    double rBias = 0,
    WeatherNow? weatherNow,
  }) {
    final weather = _input(
      digest: digest,
      activity: activity,
      peVenue: peVenue,
      zoneFeelsDelta: zoneFeelsDelta,
      zoneWindDelta: zoneWindDelta,
    );
    final solutions = OutfitEngine(params, rBias: rBias).solveAll(
      wardrobe: wardrobe,
      weather: weather,
      limit: limit,
    );
    return [
      for (final s in solutions)
        _wrap(
          solution: s,
          digest: digest,
          wardrobe: wardrobe,
          shoes: shoes,
          activity: activity,
          weather: weather,
          weatherNow: weatherNow,
        ),
    ];
  }

  WeatherInput _input({
    required WeatherDigest digest,
    required Activity activity,
    required PeVenue? peVenue,
    required double zoneFeelsDelta,
    required int zoneWindDelta,
  }) =>
      // 基准取「早上出门」而不是日均：一天里最冷的那次出门决定要不要外层，
      // 中午变热的部分交给 timeline 说「脱掉什么」。
      WeatherInput(
        feelsC: digest.commuteFeels,
        windScale: digest.windScale,
        // digest 用的是百分数（0–100），WeatherInput 要 0–1 的概率
        precipProb: digest.precipProb / 100,
        activity: activity,
        peVenue: peVenue,
        zoneFeelsDelta: zoneFeelsDelta,
        zoneWindDelta: zoneWindDelta,
      );

  OutfitRecommendation _wrap({
    required OutfitSolution solution,
    required WeatherDigest digest,
    required List<ClothingItem> wardrobe,
    required List<ShoeItem> shoes,
    required Activity activity,
    required WeatherInput weather,
    WeatherNow? weatherNow,
  }) {
    return OutfitRecommendation(
      solution: solution,
      // 鞋与衣读同一个场景量：不再各自写一份「12℃ / 6 级」判据
      shoes: shoeSelector.select(shoes: shoes, weather: weather),
      digest: digest,
      rainNeedsGear: WeatherContext.of(weather).rainNeedsGear,
      // 体育课自带两阶段；否则按早/午/晚的温差给脱穿提示
      timeline: solution.phases.isNotEmpty
          ? solution.phases
          : _dayPhases(digest, wardrobe, activity, solution),
      weatherNow: weatherNow,
    );
  }

  /// 中午做减法、傍晚做加减，只描述与出门装的差异。
  ///
  /// 温差不到 2℃ 就不生成——否则会出现「11:30 和出门一样」这种噪音。
  List<OutfitPhase> _dayPhases(
    WeatherDigest digest,
    List<ClothingItem> wardrobe,
    Activity activity,
    OutfitSolution main,
  ) {
    if (digest.swing < 2.0) return const [];
    final engine = OutfitEngine(params);
    final out = <OutfitPhase>[];

    WeatherInput at(double feels) => WeatherInput(
          feelsC: feels,
          windScale: digest.windScale,
          precipProb: digest.precipProb / 100,
          activity: activity,
        );

    // 中午：只做减法。人已经在学校，不会为了中午另换一件内搭，
    // 所以只在「早上已经穿出来的这套」上判断能否脱掉外壳/外层。
    final midday = digest.feelsFor(DayPeriod.midday);
    var removedAtMidday = const <String>[];
    if (midday - digest.commuteFeels >= 2.0) {
      final weather = at(midday);
      final (kept, removed) = _removeLayers(engine, main, weather);
      removedAtMidday = removed;
      if (removed.isNotEmpty) {
        out.add(
          OutfitPhase(
            label: '中午 ${midday.round()}℃',
            garments: kept,
            action: '脱掉${removed.join("、")}（放学再穿回来）',
          ),
        );
      } else {
        // 脱不掉任何一层（比如早上是羽绒，中午 13℃ 只穿内搭会冷），
        // 那就按中午的温度重新配一套，并如实说清"加了什么、脱了什么"。
        final noon = engine.solve(wardrobe: wardrobe, weather: weather);
        if (noon != null) {
          final action = _diffAction(main, noon);
          if (action.isNotEmpty) {
            out.add(
              OutfitPhase(
                label: '中午 ${midday.round()}℃',
                garments: noon.garments,
                action: action,
              ),
            );
          }
        }
      }
    }

    final evening = digest.feelsFor(DayPeriod.evening);
    final delta = evening - digest.commuteFeels;
    if (delta <= -2.0) {
      // 傍晚比出门时更冷：允许翻整个衣柜加层。
      final other = engine.solve(wardrobe: wardrobe, weather: at(evening));
      if (other != null) {
        final action = _diffAction(main, other);
        if (action.isNotEmpty) {
          out.add(
            OutfitPhase(
              label: '${DayPeriod.evening.label} ${evening.round()}℃',
              garments: other.garments,
              action: action,
            ),
          );
        }
      }
    } else if (delta >= 2.0) {
      // 傍晚还没凉下来：和中午一样做减法，不换衣服。
      final (kept, removed) = _removeLayers(engine, main, at(evening));
      if (removed.isNotEmpty) {
        out.add(
          OutfitPhase(
            label: '${DayPeriod.evening.label} ${evening.round()}℃',
            garments: kept,
            action: '先别急着穿回去，脱着${removed.join("、")}回家也行',
          ),
        );
      }
    } else if (removedAtMidday.isNotEmpty) {
      // 傍晚回落到和早上差不多：白天脱掉的要穿回去，但不必换整套。
      out.add(
        OutfitPhase(
          label: '${DayPeriod.evening.label} ${evening.round()}℃',
          garments: main.garments,
          action: '把中午脱掉的${removedAtMidday.join("、")}穿回去',
        ),
      );
    }
    return out;
  }

  /// 在「出门这套」上逐层做减法，返回保留下来的衣物与脱掉的层名。
  ///
  /// 只从外壳往内脱（壳 → 外层），不碰内搭：内搭是贴身穿的，中午在教室
  /// 里换内搭不现实。某个部位缺口超过 0.05 就说明这层脱不得，停止。
  (List<ClothingItem>, List<String>) _removeLayers(
    OutfitEngine engine,
    OutfitSolution main,
    WeatherInput weather,
  ) {
    var kept = main.garments.toList();
    final removed = <String>[];
    for (final layer in [main.shell, main.outer].whereType<ClothingItem>()) {
      final trial = kept.where((g) => g.id != layer.id).toList();
      final report = engine.inspect(garments: trial, weather: weather);
      if (report.totalShortfall <= 0.05) {
        kept = trial;
        removed.add(layer.name);
      }
    }
    return (kept, removed);
  }

  /// 从出门装到某个时段的换装动作：只说要脱什么、换什么。
  /// 两边衣柜粒度落到同一套时返回空串（调用方据此跳过该时段）。
  String _diffAction(OutfitSolution from, OutfitSolution to) {
    final toIds = to.garments.map((g) => g.id).toSet();
    final fromIds = from.garments.map((g) => g.id).toSet();
    final removed =
        from.garments.where((g) => !toIds.contains(g.id)).map((g) => g.name);
    final added =
        to.garments.where((g) => !fromIds.contains(g.id)).map((g) => g.name);
    final parts = <String>[
      if (added.isNotEmpty) '加上${added.join("、")}',
      if (removed.isNotEmpty) '脱掉${removed.join("、")}',
    ];
    if (parts.length == 2) {
      // 又加又减时，把"加"放在主句，避免读成"先脱光再穿上"
      return '${parts.first}（同时${parts.last}）';
    }
    return parts.isEmpty ? '' : parts.single;
  }
}
