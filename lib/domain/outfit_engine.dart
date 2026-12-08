import 'dart:math' as math;

import '../core/constants/enums.dart';
import 'models.dart';
import 'thermal_model.dart';
import 'weather_context.dart';

/// 求解器 v2：分区热平衡。
///
/// 与最早那版「全身热阻总和」的根本差别在**约束的对象**：
/// - 旧版只有一个标量热阻 R，先把全身需求合成一个数，再把上下身供给合成
///   一个数，最后比大小。于是"下身不够"不是要满足的约束，只是上身穿够
///   之后剩下的余数——`厚羽绒 + 薄裤子` 是它的直接产物。
/// - v2 按躯干 / 上肢 / 下肢分别求需求带，每件衣物带一个覆盖向量，
///   任何部位低于下界都要付代价，且**冷是线性罚、热是平方罚**：
///   宁可多穿一点，不能局部冻着。
///
/// 其余三处结构性修正：
/// - 风是**减法**：只削弱不防风那几层的有效热阻，不再给供给"加成"
///   （体感本身已含风寒，旧版等于算了两遍）；
/// - 雨是**连续**的：湿冷压力由温度、风、降水概率平滑合成，衣物与鞋共用
///   同一个判据，不再各自写一份 12℃/6 级；
/// - 体育课是**两个时段**：路上按真实温度穿，运动中按 +6℃（室内有下限）
///   选，两者加权取最小，并给出脱穿节点。
class OutfitEngine {
  /// [rBias] 是用户反馈累积出来的个人偏置（单位是热阻 clo，不是温度）：
  /// 老说冷就把需求整体抬高，老说热就压低。只作用在上身与下身——
  /// 头和手由配件满足，抬高需求只会逼人戴帽子，那不是用户的抱怨内容。
  const OutfitEngine(this.params, {this.rBias = 0.0});

  final ThermalParams params;
  final double rBias;

  static const List<ClothingItem> accessoryPool = [
    ClothingItem(
        id: 'acc-gloves', name: '手套', role: LayerRole.accessory, warmth: 5),
    ClothingItem(
        id: 'acc-scarf', name: '围巾', role: LayerRole.accessory, warmth: 6),
    ClothingItem(
        id: 'acc-beanie', name: '棉帽', role: LayerRole.accessory, warmth: 6),
    ClothingItem(
        id: 'acc-cap', name: '棒球帽', role: LayerRole.accessory, warmth: 1),
    ClothingItem(
        id: 'acc-sleevelet', name: '袖套', role: LayerRole.accessory, warmth: 3),
    ClothingItem(
        id: 'acc-sunglasses', name: '墨镜', role: LayerRole.accessory, warmth: 1),
  ];

  OutfitSolution? solve({
    required List<ClothingItem> wardrobe,
    required WeatherInput weather,
  }) {
    final ctx = WeatherContext.of(weather);
    final pe = weather.activity == Activity.pe;
    final venue = pe ? _resolveVenue(weather, ctx) : null;

    final pools = _poolsOf(wardrobe);
    if (pools.bases.isEmpty || pools.bottoms.isEmpty) return null;

    final best = _search(pools, weather, ctx, pe, venue);
    return best == null
        ? null
        : _finish(best, weather, ctx, pe, venue, wardrobe);
  }

  /// 候选方案（第一套就是 [solve] 会给的那套）。
  ///
  /// 「换一套」按钮用它：按罚分升序，**同一身衣服只留一版**——配件随温度
  /// 变不算换了一套。`limit` 只是防呆上限，正常衣柜不会枚举到那么多。
  List<OutfitSolution> solveAll({
    required List<ClothingItem> wardrobe,
    required WeatherInput weather,
    int limit = 8,
    // 与最优解相差超过这个罚分就不再算「换一套」——那时它不是另一种穿法，
    // 而是明显不够穿（比如把厚羽绒换成卫衣）。
    double maxPenaltyGap = 0.05,
  }) {
    final ctx = WeatherContext.of(weather);
    final pe = weather.activity == Activity.pe;
    final venue = pe ? _resolveVenue(weather, ctx) : null;

    final pools = _poolsOf(wardrobe);
    if (pools.bases.isEmpty || pools.bottoms.isEmpty) return const [];

    final ranked = _ranked(pools, ctx, pe, venue);
    if (ranked.isEmpty) return const [];

    final floor_ = ranked.map((d) => d.penalty).reduce(math.min);
    final seen = <String>{};
    final picked = <_Draft>[];
    for (final d in ranked) {
      if (d.penalty > floor_ + maxPenaltyGap) break;
      if (seen.add(d.signature) && d.garments.isNotEmpty) picked.add(d);
      if (picked.length >= limit) break;
    }
    return picked
        .map((d) => _finish(d, weather, ctx, pe, venue, wardrobe))
        .toList();
  }

  /// 给**指定的**一身衣服做分区体检。
  ///
  /// 用来回答"中午能脱掉哪一件"这类局部问题：不重新挑衣服，只在
  /// 已经穿出门的那套上做减法，避免给出"把卫衣换成秋衣"这种在学校
  /// 根本做不到的建议。
  ZoneReport inspect({
    required List<ClothingItem> garments,
    required WeatherInput weather,
    Map<String, double> scale = const {},
  }) {
    final ctx = WeatherContext.of(weather);
    return _report(
      supplyOf(garments, params, ctx.windStress, scale: scale),
      ctx,
      ctx.tempC,
    );
  }

  // ── 候选池 ─────────────────────────────────────────────────────────────

  List<ClothingItem> _basePool(List<ClothingItem> wardrobe) {
    final base = wardrobe.where((c) => c.role == LayerRole.base).toList();
    if (base.isNotEmpty) return base;
    // 衣柜里没有正经内层时，允许薄外套当内层（总比给不出方案好）
    return wardrobe
        .where((c) => c.role == LayerRole.outerLight && c.sleeve == Sleeve.long)
        .toList();
  }

  bool _isOuterish(ClothingItem c) =>
      c.role == LayerRole.outerLight ||
      c.role == LayerRole.insulation ||
      c.role == LayerRole.shell;

  /// 连体衣：一件衣服同时盖住上身和一部分腿，因此不再选下装。
  bool _isOnePiece(ClothingItem c) =>
      c.category == 'dress' || c.category == 'qipao';

  PeVenue _resolveVenue(WeatherInput w, WeatherContext ctx) =>
      w.peVenue ??
      (ctx.tempC >= params.peOutdoorDefaultBelowC
          ? PeVenue.outdoor
          : PeVenue.indoor);

  // ── 诊断 ───────────────────────────────────────────────────────────────

  /// 只读诊断：把所有候选按罚分升序返回（调试/影子对比用）。
  List<({String signature, double penalty, double coverage})> debugRanking({
    required List<ClothingItem> wardrobe,
    required WeatherInput weather,
    int limit = 8,
  }) {
    final ctx = WeatherContext.of(weather);
    final pe = weather.activity == Activity.pe;
    final venue = pe ? _resolveVenue(weather, ctx) : null;
    final drafts = _enumerate(_poolsOf(wardrobe), ctx, pe, venue)
      ..sort((a, b) => a.penalty.compareTo(b.penalty));
    return [
      for (final d in drafts.take(limit))
        (
          signature: d.garments.map((g) => g.name).join(' + '),
          penalty: d.penalty,
          coverage: d.report.coverage,
        ),
    ];
  }

  SearchPools _poolsOf(List<ClothingItem> wardrobe) => SearchPools(
        bases: _basePool(wardrobe),
        // 中层可以是长袖内搭（卫衣/秋衣），也可以是长袖薄外套/厚外套——
        // 「秋衣 + 薄外套 + 厚羽绒」里的薄外套就是中层，不是第二件外套。
        mids: wardrobe
            .where((c) =>
                c.sleeve == Sleeve.long &&
                (c.role == LayerRole.base || c.role == LayerRole.outerLight))
            .toList(),
        outers: wardrobe.where(_isOuterish).toList(),
        bottoms: wardrobe.where((c) => c.role == LayerRole.bottom).toList(),
        bottomInners: wardrobe
            .where((c) => c.role == LayerRole.bottomInner)
            .toList(),
      );

  // ── 搜索 ───────────────────────────────────────────────────────────────

  _Draft? _search(
    SearchPools pools,
    WeatherInput weather,
    WeatherContext ctx,
    bool pe,
    PeVenue? venue,
  ) {
    final ranked = _ranked(pools, ctx, pe, venue);
    return ranked.isEmpty ? null : ranked.first;
  }

  /// 候选排序：先取罚分最低的一批（`tieEpsilon` 内视为等价，按稳定序挑），
  /// 其余按罚分升序跟在后面。
  List<_Draft> _ranked(
    SearchPools pools,
    WeatherContext ctx,
    bool pe,
    PeVenue? venue,
  ) {
    final drafts = _enumerate(pools, ctx, pe, venue);
    if (drafts.isEmpty) return const [];

    drafts.sort((a, b) => a.penalty.compareTo(b.penalty));
    final best = drafts.first.penalty;
    final near =
        drafts.where((d) => d.penalty <= best + params.tieEpsilon).toList()
          ..sort(_stableOrder);
    final rest = drafts.where((d) => d.penalty > best + params.tieEpsilon);
    return [...near, ...rest];
  }

  /// 全部候选：base × 中层 × 外裤 × 秋裤 × 外层 × 壳。
  List<_Draft> _enumerate(
    SearchPools pools,
    WeatherContext ctx,
    bool pe,
    PeVenue? venue,
  ) {
    final shells =
        pools.outers.where((o) => o.role == LayerRole.shell).toList(growable: false);
    final outerOptions = <ClothingItem?>[null, ...pools.outers];

    final drafts = <_Draft>[];
    for (final base in pools.bases) {
      if (pe && base.warmth > 7) continue; // 体育课不穿厚内层
      final midOptions = <ClothingItem?>[
        null,
        if (!pe &&
            base.sleeve == Sleeve.long &&
            ctx.tempC <= params.midLayerMaxTemp)
          ...pools.mids.where((m) =>
              m.id != base.id &&
              m.warmth >=
                  base.warmth + (m.role == LayerRole.outerLight ? 0 : 2)),
      ];
      for (final mid in midOptions) {
        // 外套当中层时，外面必须再有一件真正的保暖外层，否则就是
        // 「薄外套 + 薄外套」这种伪叠穿；而外套当外层时，中层只能是内搭。
        final coatAsMid = mid != null && mid.role == LayerRole.outerLight;
        if (coatAsMid && ctx.tempC > params.coatMidMaxTemp) continue;
        // 连体衣（连衣裙/旗袍）自带下摆，不再另配裤子/裙子——
        // 否则会出现「连衣裙 + 裙子」这种谁都穿不出去的组合。
        // 冷天可以在里面加一条打底（秋裤），但外面不再套下装。
        final onePiece = _isOnePiece(base);
        final bottomOptions = onePiece
            ? <ClothingItem?>[null]
            : pools.bottoms.cast<ClothingItem?>();
        for (final bottom in bottomOptions) {
          final innerOptions = <ClothingItem?>[
            null,
            if (ctx.tempC <= params.bottomInnerMaxTemp)
              if (bottom == null)
                ...pools.bottomInners
              else
                ...pools.bottomInners.where((i) => i.warmth < bottom.warmth),
          ];
          for (final inner in innerOptions) {
            for (final outer in outerOptions) {
              if (outer != null && !_outerAllowed(outer, ctx)) continue;
              // 外套当中层时，外面必须是羽绒/冲锋衣这类真外层；
              // 而外套当外层时不可能再有外套中层（coatAsMid 已限定）。
              if (coatAsMid &&
                  (outer == null || outer.role == LayerRole.outerLight)) {
                continue;
              }
              // 冲锋衣罩在薄外套外面 = 两张皮：挡风的还是那层膜，中间却夹了
              // 一件不防风的布。要么外套当中层（外面配羽绒），要么只穿冲锋衣。
              if (coatAsMid && outer!.role == LayerRole.shell) continue;
              if (!_shortSleeveOk(base, mid, outer, ctx)) continue;
              for (final shell in _shellOptions(outer, shells, ctx, pe)) {
                final draft = _evaluate(
                  base: base,
                  mid: mid,
                  outer: outer,
                  shell: shell,
                  bottom: bottom,
                  inner: inner,
                  ctx: ctx,
                  pe: pe,
                  venue: venue,
                );
                if (draft != null) drafts.add(draft);
              }
            }
          }
        }
      }
    }
    return drafts;
  }

  /// 短袖的三种不合理，各自有物理含义：
  /// ① 配羽绒（胳膊冻着，躯干再暖也不成立）；
  /// ② 单穿或配外壳（12℃ 以下裸露胳膊）；
  /// ③ 配薄外套：12℃ 以下才拦。
  /// 另外短袖外面套不了长袖中层。
  ///
  /// 体育课也不例外：这套是"路上"的衣服，8:00 站在操场上等集合的时候
  /// 没人热身。9℃ 穿「短袖 + 冲锋衣」不是运动装，是还没热起来的运动装。
  bool _shortSleeveOk(
    ClothingItem base,
    ClothingItem? mid,
    ClothingItem? outer,
    WeatherContext ctx,
  ) {
    if (base.sleeve != Sleeve.short) return true;
    if (mid != null) return false;
    // 壳罩在光胳膊上没有任何意义：壳挡的是风，不是冷。
    if (outer?.role == LayerRole.insulation) return false;
    if (outer?.role == LayerRole.shell) return false;
    // 短袖配一件厚外壳（抓绒、冲锋衣）是"胳膊光着穿冬衣"，不是穿法。
    if (outer != null && outer.warmth > 6) return false;
    return ctx.tempC >= 14;
  }

  bool _outerAllowed(ClothingItem outer, WeatherContext ctx) {
    final t = ctx.tempC;
    if (t >= params.outerForbiddenAbove) return false;
    return switch (outer.role) {
      LayerRole.insulation => t < params.insulationForbiddenAbove,
      LayerRole.shell => t < params.shellForbiddenAbove,
      // 薄外套/抓绒挡不住零下的风：热阻算得够也不该让它当最外层
      // （−10℃ 给「短袖 + 卫衣 + 抓绒」就是这么来的）
      LayerRole.outerLight => t > 0,
      _ => true,
    };
  }

  /// 壳只做「最外层」，**不默认罩在羽绒外面**。
  ///
  /// 羽绒自己就挡风，罩一层壳进屋只能脱掉壳、越穿越热。唯一的例外是
  /// 室外体育课的洋葱式热身：`卫衣 + 薄羽绒 + 冲锋衣`，热完身脱掉薄羽绒
  /// 只剩卫衣 + 冲锋衣——所以壳罩羽绒这条只在体育课、且冷到需要双层时开。
  List<ClothingItem?> _shellOptions(
    ClothingItem? outer,
    List<ClothingItem> shells,
    WeatherContext ctx,
    bool pe,
  ) {
    if (outer == null || !pe) return const [null];
    if (outer.role != LayerRole.insulation) return const [null];
    if (ctx.tempC > params.peShellOverInsulationMaxC) return const [null];
    return <ClothingItem?>[null, ...shells];
  }

  _Draft? _evaluate({
    required ClothingItem base,
    required ClothingItem? mid,
    required ClothingItem? outer,
    required ClothingItem? shell,
    required ClothingItem? bottom,
    required ClothingItem? inner,
    required WeatherContext ctx,
    required bool pe,
    required PeVenue? venue,
  }) {
    final garments = <ClothingItem>[base, ?mid, ?outer, ?shell, ?bottom, ?inner];
    // 同一件不能穿两遍。衣柜里没有内搭时 base 会退化成「薄外套」，
    // 若外层又挑了同一件，就会出现「薄外套 + 薄外套」这种幽灵解。
    if (garments.map((g) => g.id).toSet().length != garments.length) {
      return null;
    }
    final scale = <String, double>{
      if (mid != null) mid.id: midLayerScale,
      if (inner != null) inner.id: innerBottomScale,
    };

    final supply = supplyOf(garments, params, ctx.windStress, scale: scale);
    final report = _report(supply, ctx, ctx.tempC);

    var penalty = _penalty(report);

    // 体育课：运动中会热，按 +6℃ 再体检一次（室内有供暖下限）
    ZoneReport? active;
    List<ClothingItem> activeGarments = garments;
    double? activeTemp;
    if (pe && venue != null) {
      activeTemp = venue == PeVenue.indoor
          ? math.max(ctx.tempC + params.peMetabolicBonus, params.peIndoorFloorC)
          : ctx.tempC + params.peMetabolicBonus;
      activeGarments = [
        base,
        if (outer?.role == LayerRole.shell) outer!,
        // 壳在运动时只在真的需要挡雨/挡大风时才留着；室外体育课另算——
        // 冬天操场上的风不是"大风预警"级别也照样吹，壳就是运动时的唯一外层
        if (shell != null &&
            (ctx.rainNeedsGear ||
                ctx.windProofNeed >= 0.7 ||
                venue == PeVenue.outdoor))
          shell,
        ?bottom, ?inner,
      ];
      active = _report(
          supplyOf(activeGarments, params, ctx.windStress), ctx, activeTemp);
      penalty += params.peActiveWeight * _penalty(active);
    }

    // 风：偏好防风外层（少量，只在与"不防风"打平时起作用）
    var windBlock = 0.0;
    for (final g in [base, mid, outer, shell]) {
      if (g != null) windBlock += g.windBlock;
    }
    // 防风只在"本来就冷"的时候值钱：15℃ 的风再大也不该为了挡风多穿一层，
    // 否则就会出现"风越大穿越少"这种反直觉结果（短袖+冲锋衣优于长袖+冲锋衣）。
    penalty -= params.windReward * ctx.windProofNeed * ctx.coldFactor * windBlock.clamp(0, 1);
    // 凉天的风衣/冲锋衣比一件"更厚的抓绒"更实用：抓绒挡不住风，风一吹
    // 体感还要再掉一档。给防风材料一点点冷天奖励，10℃ 就会选"卫衣 + 冲锋衣"
    // 而不是"薄长袖 + 抓绒"——后者看着厚，实际漏风。
    //
    // 但这条奖励只在"凉"的区间成立（−2℃ 起线性生效，5℃ 以上给满）。深冬的
    // 对手是羽绒服，不是抓绒：羽绒本身不透风，再为"防风"加分就会把 −10℃
    // 的羽绒换成"抓绒 + 冲锋衣"，看着像户外玩家，实际冻得发抖。
    final coolBand = ((ctx.tempC - 2) / 6).clamp(0.0, 1.0);
    penalty -=
        params.windReward * 0.6 * ctx.coldFactor * coolBand * windBlock.clamp(0, 1);

    // 雨：连续的湿冷压力，挡不住就按比例罚。
    // 硬禁会让"11.5℃ 雨 90%"和"12.0℃ 雨 90%"给出两套完全不同的答案，
    // 而雨本身没有在那个温度上发生任何事。
    if (ctx.rainGearPressure > 0.02) {
      penalty += params.wRain * ctx.rainGearPressure * (1 - _shieldOf(outer, shell));
    }

    penalty += params.piecePenalty * garments.length;
    // 体育课偏好轻便下装，但冷是硬道理：只是轻微偏好，不是禁用
    if (pe && bottom != null && bottom.warmth >= 7) penalty += 0.015;

    return _Draft(
      base: base,
      mid: mid,
      outer: outer,
      shell: shell,
      bottom: bottom,
      inner: inner,
      garments: garments,
      report: report,
      active: active,
      activeGarments: activeGarments,
      activeTemp: activeTemp,
      penalty: penalty,
    );
  }

  // ── 体检与打分 ─────────────────────────────────────────────────────────

  /// 外层对雨的阻挡能力 0–1：实测防水 1.0，强防风 0.7，普通 0（有壳则取最大）
  double _shieldOf(ClothingItem? outer, ClothingItem? shell) {
    double one(ClothingItem? c) {
      if (c == null) return 0;
      if (c.waterproof) return 1.0;
      if (c.windBlock >= 0.6) return 0.7;
      return 0.0;
    }

    return math.max(one(outer), one(shell));
  }

  ZoneReport _report(
    Map<BodyZone, double> supply,
    WeatherContext ctx,
    double tempC,
  ) {
    final zones = <ZoneFit>[];
    for (final zone in const [
      BodyZone.torso,
      BodyZone.arms,
      BodyZone.legs,
    ]) {
      final base = params.needLo(zone, tempC, ctx.windStress);
      final lo = (zone == BodyZone.torso || zone == BodyZone.legs)
          ? math.max(0.0, base + rBias)
          : base;
      zones.add(ZoneFit(
        zone: zone,
        needLo: lo,
        needHi: params.bandHiFor(zone, lo),
        actual: supply[zone] ?? 0,
      ));
    }
    return ZoneReport(zones);
  }

  /// 冷：线性（少一档都难受）；热：平方（多穿一点可以忍）。
  double _penalty(ZoneReport report) {
    var total = 0.0;
    for (final z in report.zones) {
      final w = params.zoneWeight(z.zone);
      if (w <= 0) continue;
      // 胳膊的"过厚"不是可执行反馈：袖子长在身上，脱掉外层胳膊就一起冻着。
      // 于是胳膊只罚欠保暖，几乎不罚偏厚——否则 15℃ 会为了"胳膊别太热"
      // 挑出「短袖 + 抓绒」这种现实中没人这么穿的组合。
      final hotW = z.zone == BodyZone.arms ? params.wArmsHot : params.wHot;
      total += w * (params.wCold * z.shortfall + hotW * z.excess * z.excess);
    }
    return total;
  }

  /// 打平时的确定性次序：件数少 → 总热阻低 → 签名序
  int _stableOrder(_Draft a, _Draft b) {
    final p = a.garments.length.compareTo(b.garments.length);
    if (p != 0) return p;
    final r = a.totalR.compareTo(b.totalR);
    if (r != 0) return r;
    return a.signature.compareTo(b.signature);
  }

  // ── 组装成品 ───────────────────────────────────────────────────────────

  OutfitSolution _finish(
    _Draft draft,
    WeatherInput weather,
    WeatherContext ctx,
    bool pe,
    PeVenue? venue,
    List<ClothingItem> wardrobe,
  ) {
    final acc = _accessories(draft, ctx, pe, venue, wardrobe);
    final report = draft.report;
    final binding = report.binding;

    final reasons = <String>[];
    final torso = report.byZone(BodyZone.torso)!;
    final legs = report.byZone(BodyZone.legs)!;
    reasons.add('按部位分别满足 ${_fmt(ctx.tempC)}℃：'
        '上身 ${_fmt(torso.actual)}/${_fmt(torso.needLo)}、'
        '下身 ${_fmt(legs.actual)}/${_fmt(legs.needLo)}');
    if (ctx.windScale >= params.windPenetrationFrom) {
      reasons.add('风 ${ctx.windScale} 级：选防风外层，热量不被风带走');
    }
    final shield = _shieldOf(draft.outer, draft.shell);
    if (ctx.wetness >= 0.50) {
      reasons.add(shield >= 0.7
          ? '雨 ${_pop(ctx.precipProb)} + ${_fmt(ctx.tempC)}℃ 湿冷：'
              '外层能挡雨，雨伞顶不住这种冷'
          : '雨 ${_pop(ctx.precipProb)} + ${_fmt(ctx.tempC)}℃ 湿冷：'
              '没有挡雨的外层，带伞、少在户外停留');
    } else if (shield >= 0.7 && ctx.rainGearPressure > 0.15) {
      reasons.add('有雨（${_pop(ctx.precipProb)}）且偏凉：这层外层顺手挡了雨');
    } else if (ctx.wetHint) {
      reasons.add('有雨（${_pop(ctx.precipProb)}）：带伞即可，不用为雨换外层');
    }
    if (draft.shell != null && draft.outer != null) {
      reasons.add('${_fmt(ctx.tempC)}℃ 有风：${draft.shell!.name}叠在'
          '${draft.outer!.name}外面，进屋先脱外面这层');
    }

    final warnings = List<String>.from(draft.warnings);
    if (ctx.wetness >= 0.50 && shield < 0.7) {
      warnings.add('没有挡雨的外层：雨里只能这样穿，带伞、别在户外久留');
    }
    if (report.coverage < 0.85) {
      final d = report.deficits.isEmpty ? null : report.deficits.first;
      warnings.add(d == null
          ? '衣柜不足以应对 ${_fmt(ctx.tempC)}℃，建议补一件更厚的外层'
          : '衣柜不足以应对 ${_fmt(ctx.tempC)}℃：${d.kindLabel}缺 '
              '${_fmt(d.shortfall)}，建议补一件更厚的${d.kindLabel == '下身' ? '裤子' : '外层'}');
    }
    if (report.coverage >= 0.85 && report.coverage < 0.95) {
      warnings.add('这套略薄（衣柜上限约 ${(report.coverage * 100).round()}%），'
          '长时间在外记得活动一下');
    }

    final phases = _phases(draft, venue, ctx);

    return OutfitSolution(
      base: draft.base,
      outer: draft.outer,
      shell: draft.shell,
      bottom: draft.bottom,
      accessories: acc.warm,
      optionalAccessories: acc.optional,
      rNeed: binding.needLo,
      rWear: binding.actual,
      score: 100 / (1 + 40 * math.max(0, draft.penalty)),
      reasons: reasons,
      warnings: warnings,
      zones: report,
      phases: phases,
      peVenue: venue,
      coverage: report.coverage,
      mid: draft.mid,
      bottomInner: draft.inner,
    );
  }

  /// 配件由**需求**触发，不再有「≤8℃ 给手套」这类和需求脱节的硬门槛。
  /// 头颈/手不参与衣物组合打分——没围巾不该把"穿哪件上衣"带偏。
  ({List<ClothingItem> warm, List<ClothingItem> optional}) _accessories(
    _Draft draft,
    WeatherContext ctx,
    bool pe,
    PeVenue? venue,
    List<ClothingItem> wardrobe,
  ) {
    final headNeed = params.needLo(BodyZone.head, ctx.tempC, ctx.windStress);
    final handsNeed = params.needLo(BodyZone.hands, ctx.tempC, ctx.windStress);
    final armsNeed = params.needLo(BodyZone.arms, ctx.tempC, ctx.windStress);
    final t = ctx.tempC;

    // 衣柜里有自己录的帽子/围巾/手套，就优先用它；没有才退回内置那几件
    final hat = _own(wardrobe, 'hat') ?? _acc('acc-beanie');
    final scarf = _own(wardrobe, 'scarf') ?? _acc('acc-scarf');
    final gloves = _own(wardrobe, 'gloves') ?? _acc('acc-gloves');
    final sleevelet = _own(wardrobe, 'sleevelet') ?? _acc('acc-sleevelet');

    final warm = <ClothingItem>[];
    if (headNeed >= params.beanieTrigger) warm.add(hat);
    if (headNeed >= params.headAccessoryTrigger) warm.add(scarf);
    if (handsNeed >= params.gloveTrigger) warm.add(gloves);

    // 体育课穿短袖、又是室外：袖套把短袖临时变长袖，算进保暖
    final armsShort = draft.base.sleeve == Sleeve.short &&
        (armsNeed - (supplyOf([draft.base], params, ctx.windStress)[BodyZone.arms] ?? 0)) > 0.05;
    if (pe && armsShort) warm.add(sleevelet);

    final optional = <ClothingItem>[];
    final beanieOn = warm.contains(hat);
    if (!beanieOn && t >= 15) optional.add(_acc('acc-cap'));
    if (ctx.sunExposure && t >= 10) optional.add(_acc('acc-sunglasses'));
    if (!pe && draft.base.sleeve == Sleeve.short && armsShort) {
      optional.add(sleevelet);
    }

    return (warm: warm, optional: optional);
  }

  /// 用户自己录入的配件：同品类挑第一件**参与保暖**的。
  ///
  /// 不参与保暖的配件（录入时关掉那个开关，`rValue == 0`）只存在衣柜里，
  /// 不会被推荐，也不影响任何计算。
  ClothingItem? _own(List<ClothingItem> wardrobe, String category) {
    for (final c in wardrobe) {
      if (c.role != LayerRole.accessory) continue;
      if (c.category != category) continue;
      if (thermalR(c, params) <= 0) continue;
      return c;
    }
    return null;
  }

  List<OutfitPhase> _phases(
      _Draft draft, PeVenue? venue, WeatherContext ctx) {
    if (venue == null) return const [];
    final warm = draft.garments;
    final active = draft.activeGarments;
    final removed = warm.where((g) => !active.contains(g)).toList();
    final at = draft.activeTemp ?? ctx.tempC + params.peMetabolicBonus;
    final place = venue == PeVenue.indoor ? '馆内' : '操场';

    final phases = <OutfitPhase>[
      OutfitPhase(
        label: '路上 / 8:00',
        garments: warm,
        action: '按这套出门，到$place之前别减层',
      ),
      OutfitPhase(
        label: '$place运动中 ≈${_fmt(at)}℃',
        garments: active,
        action: removed.isNotEmpty
            ? '到了$place就脱掉${removed.map((g) => g.name).join('、')}'
            // 没外套可脱时才谈「拉开拉链」——光穿一件短袖说这话是废话
            : _hasZipLayer(draft)
                ? '这套已经够轻，热了把拉链敞开'
                : '',
      ),
    ];
    if (venue == PeVenue.indoor && draft.outer?.role != LayerRole.shell) {
      phases.add(OutfitPhase(
        label: '下课回程',
        garments: warm,
        action: '出门前把${draft.outer?.name ?? '外层'}穿回去，刚运动完最容易着凉',
      ));
    }
    return phases;
  }

  /// 这身衣服里有没有能拉拉链的外套。拉链只在外套上，短袖和裤子没有。
  bool _hasZipLayer(_Draft draft) => draft.outer != null || draft.shell != null;

  ClothingItem _acc(String id) =>
      accessoryPool.firstWhere((a) => a.id == id);

  static String _fmt(double v) => v.toStringAsFixed(1);

  static String _pop(double p) => '${(p * 100).round()}%';
}

/// 衣柜里参与枚举的候选池。中层与秋裤单独成池，因为它们不是"另选一件外层"，
/// 而是**叠在已有衣物下面**的内层件。
class SearchPools {
  const SearchPools({
    required this.bases,
    required this.mids,
    required this.outers,
    required this.bottoms,
    required this.bottomInners,
  });

  final List<ClothingItem> bases;
  final List<ClothingItem> mids;
  final List<ClothingItem> outers;
  final List<ClothingItem> bottoms;
  final List<ClothingItem> bottomInners;
}

/// 候选草稿。解本身在打分阶段还不需要，先把体检单和罚分备好。
class _Draft {
  _Draft({
    required this.base,
    required this.mid,
    required this.outer,
    required this.shell,
    required this.bottom,
    required this.inner,
    required this.garments,
    required this.report,
    required this.active,
    required this.activeGarments,
    required this.activeTemp,
    required this.penalty,
  }) : warnings = <String>[];

  final ClothingItem base;
  final ClothingItem? mid;
  final ClothingItem? outer;
  final ClothingItem? shell;
  final ClothingItem? bottom;
  final ClothingItem? inner;
  final List<ClothingItem> garments;
  final ZoneReport report;
  final ZoneReport? active;
  final List<ClothingItem> activeGarments;
  final double? activeTemp;
  final double penalty;
  final List<String> warnings;

  double get totalR =>
      garments.fold(0.0, (s, g) => s + (g.rOverride ?? 0) + g.warmth);

  String get signature => (garments.map((g) => g.id).toList()..sort()).join('+');
}
