import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Feedback;

import '../../app/design_tokens.dart';
import '../../app/icons/unipage_icons.dart';
import '../../app/providers.dart';
import '../../app/widgets/app_widgets.dart';
import '../../core/constants/enums.dart';
import '../../data/repositories/wardrobe_repository.dart';
import '../../data/repositories/weather_repository.dart';
import '../../domain/fitting.dart';
import '../../domain/laundry.dart';
import '../../domain/models.dart';
import '../../domain/outfit_service.dart';
import '../../domain/outfit_view.dart';
import '../../domain/weather_digest.dart';
import '../help/help_content.dart';
import '../home/widgets/outfit_mannequin.dart';
import '../laundry/laundry_page.dart';
import '../wardrobe/wardrobe_page.dart';
import 'fitting_room_page.dart';

/// R28 2B 试衣间 Tab 根页：C 纯概览（不把三栏塞进 Tab）。
///
/// 角色：
/// - hero：人物模型只读展示 + 保暖评估（clo / 结论 / 建议 / 体感·目标）+ 换装入口；
/// - 已穿清单两行摘要（上装 / 下装·鞋·头部·配件）：件数与名称全部由
///   `view.parts` 动态派生，不写死件数/槽数；
/// - 衣柜门 / 脏衣篓双卡；
/// - `保存手动搭配` / `换个方案` / 顶栏 `锁定这套`（锁定后整页只读）。
///
/// 状态单一来源：`outfitLockProvider` > `manualOutfitProvider` > `outfitDeckProvider`；
/// 评估值用 `evaluateFitting` + `fittingWeatherInput` 按与 [FittingRoomPage]
/// 相同的取数口径现算（不改公式/口径）。`换装`、已穿清单两行、衣柜门、`换个方案`
/// 都进入全屏 [FittingRoomPage]；`衣橱` 进衣橱管理；`脏衣篓` 进脏衣篓页。
class FittingOverviewPage extends ConsumerStatefulWidget {
  const FittingOverviewPage({super.key});

  @override
  ConsumerState<FittingOverviewPage> createState() =>
      _FittingOverviewPageState();
}

/// 试衣间概览取数：衣柜快照 + 天气/偏置/时间/城市。
///
/// 与 `FittingRoomPage._load` 同口径：衣柜/鞋读 DB；天气/体育课/城市读首页同源
/// provider；偏置 `biasFor(commuteFeels)` 失败按 0；天气失败按「无天气」。
class _OverviewContext {
  const _OverviewContext({required this.context});
  final FittingContext context;
}

class _OverviewEnv {
  const _OverviewEnv({
    required this.weatherInput,
    required this.bias,
    required this.now,
    required this.cityName,
    required this.cityId,
  });

  final WeatherInput? weatherInput;
  final double bias;
  final DateTime now;
  final String cityName;
  final int? cityId;
}

final _overviewContextProvider = FutureProvider<_OverviewContext>((ref) async {
  final rows = await ref.watch(wardrobeRowsProvider.future);
  final shoes = await ref.watch(shoeRowsProvider.future);
  return _OverviewContext(
    context: FittingContext(
      wardrobe: rows.map(clothingToDomain).toList(),
      shoes: shoes.map(shoeToDomain).toList(),
    ),
  );
});

final _overviewEnvProvider = FutureProvider<_OverviewEnv>((ref) async {
  final now = ref.watch(outfitClockProvider)();
  // 与推荐队列同源刷新：反馈校准（偏置）、锁定/衣柜等变化会让 deck 变化，
  // 这里跟着重读一次 bias，保证概览评估与三栏/首页同一口径。
  try {
    await ref.watch(outfitDeckProvider.future);
  } catch (_) {
    // 推荐失败由页面错误态兜底；环境仍按天气/城市给出。
  }
  var cityName = '';
  int? cityId;
  try {
    final city = await ref.watch(defaultCityProvider.future);
    cityName = city?.name ?? '';
    cityId = city?.id;
  } catch (_) {
    cityName = '';
    cityId = null;
  }

  WeatherLoadResult? weather;
  try {
    weather = await ref.watch(weatherProvider.future);
  } catch (_) {
    weather = null;
  }

  WeatherInput? input;
  var bias = 0.0;
  if (weather != null && weather.hasData && weather.weather != null) {
    final digest = WeatherDigest.from(weather.weather!);
    PeVenue? peVenue;
    try {
      peVenue = ref.watch(todayPeProvider);
    } catch (_) {
      peVenue = null;
    }
    input = fittingWeatherInput(
      commuteFeels: digest.commuteFeels,
      windScale: digest.windScale,
      precipProbPct: digest.precipProb,
      activity: peVenue == null ? Activity.lesson : Activity.pe,
      peVenue: peVenue,
    );
    try {
      bias = await ref
          .watch(outfitRepositoryProvider)
          .biasFor(digest.commuteFeels);
    } catch (_) {
      bias = 0;
    }
  }
  return _OverviewEnv(
    weatherInput: input,
    bias: bias,
    now: now,
    cityName: cityName,
    cityId: cityId,
  );
});

/// 展示顺序（与三栏中列/9 槽一致）：上装四层 → 下装 → 鞋 → 头部 → 配件。
const List<OutfitPartSlot> _overviewSlotOrder = [
  OutfitPartSlot.upperInner,
  OutfitPartSlot.upperMid,
  OutfitPartSlot.upperOuter,
  OutfitPartSlot.upperShell,
  OutfitPartSlot.lowerInner,
  OutfitPartSlot.lowerOuter,
  OutfitPartSlot.shoe,
  OutfitPartSlot.head,
  OutfitPartSlot.accessory,
];

const Set<OutfitPartSlot> _upperSlots = {
  OutfitPartSlot.upperInner,
  OutfitPartSlot.upperMid,
  OutfitPartSlot.upperOuter,
  OutfitPartSlot.upperShell,
};

String _fmtClo(double v) => v.toStringAsFixed(2);

String _fmtMonthDay(DateTime d) => '${d.month}月${d.day}日';

/// 脏衣篓卡副文：`N 件待洗 · M月D日洗护`（全部来自 `laundryProvider` 真实数据）。
///
/// 领域里没有独立「上次洗护日期」字段；晾晒中衣物的 `laundryDoneAt` 是最近一次
/// 洗完的时刻，取其中最新的一条作为「最近洗护日期」；没有任何洗护记录时只显示
/// `N 件待洗`，脏衣篓为空时显示「暂无待洗衣物」。不写死任何日期/件数。
String laundryOverviewSubtitle(List<LaundryItem> items) {
  if (items.isEmpty) return '暂无待洗衣物';
  DateTime? latest;
  for (final item in items) {
    final doneAt = item.laundryDoneAt;
    if (doneAt == null) continue;
    if (latest == null || doneAt.isAfter(latest)) latest = doneAt;
  }
  final base = '${items.length} 件待洗';
  return latest == null ? base : '$base · ${_fmtMonthDay(latest)}洗护';
}

/// 已穿件数统计（供概览两行摘要；纯函数，便于测试按真实 `view.parts` 核对）。
class WornSummary {
  const WornSummary({
    required this.upper,
    required this.other,
    required this.slotCount,
  });

  final List<OutfitPartView> upper;
  final List<OutfitPartView> other;
  final int slotCount;
}

WornSummary wornSummaryOf(OutfitView view) {
  final ordered = <OutfitPartView>[
    for (final slot in _overviewSlotOrder)
      ...view.parts.where((p) => p.slot == slot),
  ];
  return WornSummary(
    upper: ordered.where((p) => _upperSlots.contains(p.slot)).toList(),
    other: ordered.where((p) => !_upperSlots.contains(p.slot)).toList(),
    slotCount: view.parts.map((p) => p.slot).toSet().length,
  );
}

class _FittingOverviewPageState extends ConsumerState<FittingOverviewPage> {
  /// 推荐态本地轮换到的 deck 下标（与今天页「换一套」一致，不改算法）。
  int _index = 0;

  /// 手动方案是从哪一套推荐改出来的（「换个方案」往后找不同的一套用）。
  int _manualBaseIndex = 0;

  bool _busy = false;

  // ───────────────────────────── 数据读取 ─────────────────────────────

  OutfitView? _currentView() {
    final lock = ref.read(outfitLockProvider).value;
    if (lock != null) return lock;
    final manual = ref.read(manualOutfitProvider).value;
    if (manual != null) return manual;
    final deck =
        ref.read(outfitDeckProvider).value ?? const <OutfitRecommendation>[];
    if (deck.isEmpty) return null;
    return OutfitView.fromRecommendation(
      deck[_index.clamp(0, deck.length - 1)],
    );
  }

  FittingEvaluation? _evaluate(OutfitView view) {
    final ctx = ref.read(_overviewContextProvider).value?.context;
    final env = ref.read(_overviewEnvProvider).value;
    final input = env?.weatherInput;
    if (ctx == null || env == null || input == null) return null;
    return evaluateFitting(
      view: view,
      context: ctx,
      weather: input,
      rBias: env.bias,
    );
  }

  Future<({String name, int? id})> _city() async {
    final env = ref.read(_overviewEnvProvider).value;
    try {
      final city = await ref.read(defaultCityProvider.future);
      return (
        name: city?.name ?? env?.cityName ?? '',
        id: city?.id ?? env?.cityId,
      );
    } catch (_) {
      return (name: env?.cityName ?? '', id: env?.cityId);
    }
  }

  // ───────────────────────────── 动作 ─────────────────────────────

  Future<void> _saveManual() async {
    if (_busy || !mounted) return;
    final view = _currentView();
    if (view == null) return;
    final eval = _evaluate(view);
    final wasManual = ref.read(manualOutfitProvider).value != null;
    final baseIndex = _index;
    setState(() => _busy = true);
    try {
      final now = ref.read(outfitClockProvider)();
      final city = await _city();
      final next = buildFittingManualView(
        source: view,
        parts: view.parts,
        evaluation: eval,
      );
      await ref
          .read(outfitRepositoryProvider)
          .saveManualOutfit(
            view: next,
            day: now,
            cityName: city.name,
            cityId: city.id,
          );
      ref.invalidate(manualOutfitProvider);
      ref.invalidate(todayOutfitProvider);
      // 等手动方案读回来再收尾，避免概览闪回推荐/旧手动套。
      try {
        await ref.read(manualOutfitProvider.future);
      } catch (_) {
        // 读取失败不影响本次保存结果，界面按现有状态展示。
      }
      if (!mounted) return;
      if (!wasManual) {
        setState(() => _manualBaseIndex = baseIndex);
      }
      _snack('已保存手动搭配', tone: AppSnackTone.success);
    } catch (_) {
      if (!mounted) return;
      _snack('保存没成功，请再试一次', tone: AppSnackTone.danger);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shuffle() async {
    if (_busy || !mounted) return;
    if (ref.read(outfitLockProvider).value != null) return;
    var deck =
        ref.read(outfitDeckProvider).value ?? const <OutfitRecommendation>[];
    final manual = ref.read(manualOutfitProvider).value;

    // 手动方案下「换个方案」= 明确覆盖手动、回到推荐（沿用今天页既有流程）：
    // 找一套与手动件不同的推荐存为今日推荐，manual 清掉、视图落到那套。
    if (manual != null) {
      setState(() => _busy = true);
      try {
        // 先刷新推荐队列（此时手动仍在，deck 不会改写今日落库），再挑一套与
        // 手动件不同的推荐。保存后不再 invalidate deck：否则 deck 重建会把手动
        // 覆盖后的今日行又写回第 1 套（沿用今天页「换一套」的落库口径）。
        ref.invalidate(outfitDeckProvider);
        try {
          deck = await ref.read(outfitDeckProvider.future);
        } catch (_) {
          // 刷新失败就按已加载的队列继续。
        }
        if (deck.isEmpty) return;
        final nextIndex = _nextDeckIndexForManual(manual, deck);
        final rec = deck[nextIndex];
        final now = ref.read(outfitClockProvider)();
        final city = await _city();
        await ref
            .read(outfitRepositoryProvider)
            .saveToday(
              rec: rec,
              day: now,
              cityName: city.name,
              cityId: city.id,
            );
        ref.invalidate(manualOutfitProvider);
        ref.invalidate(todayOutfitProvider);
        try {
          await ref.read(manualOutfitProvider.future);
        } catch (_) {
          // 读取失败按未手动处理，下一次重建会重读。
        }
        if (!mounted) return;
        setState(() => _index = nextIndex);
        _snack('已换回推荐搭配，手动调整已覆盖');
      } catch (_) {
        if (!mounted) return;
        _snack('换一套没成功，请再试一次', tone: AppSnackTone.danger);
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      return;
    }

    // 推荐态：只做本地轮换（与今天页一致，不写库、不改算法）。
    if (deck.length < 2) return;
    setState(() {
      _index = (_index + 1) % deck.length;
    });
  }

  /// 手动那套之后「换个方案」：从基准推荐往后找一套与手动件不同的推荐
  /// （与今天页 `_nextDeckIndexForManual` 同一口径；包装/鞋/配件不算换了一套）。
  int _nextDeckIndexForManual(
    OutfitView manual,
    List<OutfitRecommendation> deck,
  ) {
    final manualIds = manual.parts
        .where(
          (p) =>
              p.slot != OutfitPartSlot.shoe &&
              p.slot != OutfitPartSlot.head &&
              p.slot != OutfitPartSlot.accessory,
        )
        .map((p) => p.id)
        .toSet();
    for (var step = 1; step <= deck.length; step++) {
      final idx = (_manualBaseIndex + step) % deck.length;
      final ids = deck[idx].solution.garments.map((g) => g.id).toSet();
      if (ids.length != manualIds.length || !ids.containsAll(manualIds)) {
        return idx;
      }
    }
    return (_manualBaseIndex + 1) % deck.length;
  }

  Future<void> _toggleLock() async {
    if (_busy || !mounted) return;
    final locked = ref.read(outfitLockProvider).value != null;
    final view = _currentView();
    if (!locked && view == null) return;
    setState(() => _busy = true);
    try {
      final now = ref.read(outfitClockProvider)();
      final repo = ref.read(outfitRepositoryProvider);
      if (locked) {
        // 沿用今天页解锁语义：清锁定 + 清手动 → 回推荐重算。
        await repo.clearLock(now);
        await repo.clearManual(now);
        ref.invalidate(outfitLockProvider);
        ref.invalidate(manualOutfitProvider);
        ref.invalidate(todayOutfitProvider);
        ref.invalidate(outfitDeckProvider);
        ref.invalidate(outfitProvider);
        try {
          await ref.read(outfitLockProvider.future);
        } catch (_) {
          // 重读失败由页面错误态兜底。
        }
        try {
          await ref.read(outfitDeckProvider.future);
        } catch (_) {
          // 同上。
        }
        try {
          await ref.read(manualOutfitProvider.future);
        } catch (_) {
          // 同上。
        }
        if (!mounted) return;
        setState(() {
          _index = 0;
          _manualBaseIndex = 0;
        });
        HapticFeedback.lightImpact();
        _snack('已解锁');
      } else {
        await repo.saveLock(day: now, view: view!);
        ref.invalidate(outfitLockProvider);
        ref.invalidate(manualOutfitProvider);
        ref.invalidate(todayOutfitProvider);
        ref.invalidate(outfitDeckProvider);
        ref.invalidate(outfitProvider);
        try {
          await ref.read(outfitLockProvider.future);
        } catch (_) {
          // 重读失败由页面错误态兜底。
        }
        if (!mounted) return;
        HapticFeedback.lightImpact();
        _snack('已锁定这套');
      }
    } catch (_) {
      if (!mounted) return;
      _snack(locked ? '解锁没成功，请再试一次' : '锁定没成功，请再试一次', tone: AppSnackTone.danger);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// 打开全屏三栏编辑；返回后重读手动/今日状态，概览随之刷新。
  Future<void> _openRoom() async {
    if (_busy || !mounted) return;
    if (ref.read(outfitLockProvider).value != null) {
      _snack('已锁定，解锁后才能换装');
      return;
    }
    final view = _currentView();
    if (view == null) return;
    final wasManual = ref.read(manualOutfitProvider).value != null;
    final baseIndex = _index;
    setState(() => _busy = true);
    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => FittingRoomPage(initialView: view),
        ),
      );
      if (!mounted) return;
      // 返回刷新：三栏里换装会写手动方案，重新读一次。
      ref.invalidate(manualOutfitProvider);
      ref.invalidate(todayOutfitProvider);
      try {
        await ref.read(manualOutfitProvider.future);
      } catch (_) {
        // 读取失败按未手动处理，下一次重建会重读。
      }
      if (!mounted) return;
      final nowManual = ref.read(manualOutfitProvider).value != null;
      if (!wasManual && nowManual) {
        setState(() => _manualBaseIndex = baseIndex);
      } else if (mounted) {
        setState(() {});
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openWardrobe() async {
    if (_busy || !mounted) return;
    setState(() => _busy = true);
    try {
      await Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const WardrobePage()));
      if (!mounted) return;
      // 返回刷新：衣柜/鞋/脏衣篓变了，概览计数、评估与推荐一起重读。
      ref.invalidate(wardrobeRowsProvider);
      ref.invalidate(shoeRowsProvider);
      ref.invalidate(laundryProvider);
      ref.invalidate(_overviewContextProvider);
      try {
        await ref.read(_overviewContextProvider.future);
      } catch (_) {
        // 读取失败由页面错误态兜底。
      }
      try {
        await ref.read(outfitLockProvider.future);
      } catch (_) {
        // 同上。
      }
      try {
        await ref.read(manualOutfitProvider.future);
      } catch (_) {
        // 同上。
      }
      try {
        await ref.read(outfitDeckProvider.future);
      } catch (_) {
        // 同上。
      }
      if (mounted) setState(() {});
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openLaundry() async {
    if (_busy || !mounted) return;
    setState(() => _busy = true);
    try {
      await Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const LaundryPage()));
      if (!mounted) return;
      // 返回刷新：洗衣状态/可穿衣物/手动方案都可能变。
      ref.invalidate(laundryProvider);
      ref.invalidate(wardrobeRowsProvider);
      ref.invalidate(shoeRowsProvider);
      ref.invalidate(_overviewContextProvider);
      try {
        await ref.read(laundryProvider.future);
      } catch (_) {
        // 读取失败由页面错误态兜底。
      }
      try {
        await ref.read(_overviewContextProvider.future);
      } catch (_) {
        // 同上。
      }
      try {
        await ref.read(outfitLockProvider.future);
      } catch (_) {
        // 同上。
      }
      try {
        await ref.read(manualOutfitProvider.future);
      } catch (_) {
        // 同上。
      }
      try {
        await ref.read(outfitDeckProvider.future);
      } catch (_) {
        // 同上。
      }
      if (mounted) setState(() {});
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _retry() {
    ref.invalidate(outfitLockProvider);
    ref.invalidate(manualOutfitProvider);
    ref.invalidate(outfitDeckProvider);
    ref.invalidate(outfitProvider);
    ref.invalidate(todayOutfitProvider);
    ref.invalidate(wardrobeRowsProvider);
    ref.invalidate(shoeRowsProvider);
    ref.invalidate(laundryProvider);
    ref.invalidate(weatherProvider);
    ref.invalidate(_overviewContextProvider);
    ref.invalidate(_overviewEnvProvider);
  }

  void _snack(String message, {AppSnackTone tone = AppSnackTone.neutral}) {
    AppSnackBar.show(context, message, tone: tone, replaceCurrent: true);
  }

  // ───────────────────────────── 构建 ─────────────────────────────

  @override
  Widget build(BuildContext context) {
    // 推荐首套变了（换城市/体育课/衣柜变更）回到第一套，沿用今天页行为。
    ref.listen<AsyncValue<List<OutfitRecommendation>>>(outfitDeckProvider, (
      prev,
      next,
    ) {
      final before = prev?.value;
      final now = next.value;
      if (before == null ||
          before.isEmpty ||
          now == null ||
          now.isEmpty ||
          _busy) {
        return;
      }
      if (before.first.solution.garmentSignature !=
          now.first.solution.garmentSignature) {
        if (mounted) setState(() => _index = 0);
      }
    });

    final lockAsync = ref.watch(outfitLockProvider);
    final manualAsync = ref.watch(manualOutfitProvider);
    final deckAsync = ref.watch(outfitDeckProvider);
    final ctxAsync = ref.watch(_overviewContextProvider);
    final envAsync = ref.watch(_overviewEnvProvider);
    final laundryAsync = ref.watch(laundryProvider);

    final lock = lockAsync.value;
    final manual = manualAsync.value;
    final deck = deckAsync.value ?? const <OutfitRecommendation>[];
    final ctx = ctxAsync.value;
    final env = envAsync.value;
    final laundry = laundryAsync.value ?? const <LaundryItem>[];
    final locked = lock != null;

    // 当前展示的这套：锁定 > 手动 > 推荐队列当前项。
    OutfitView? view;
    if (lock != null) {
      view = lock;
    } else if (manual != null) {
      view = manual;
    } else if (deck.isNotEmpty) {
      view = OutfitView.fromRecommendation(
        deck[_index.clamp(0, deck.length - 1)],
      );
    }

    // 加载判定：只等当前真正需要的数据；解锁/返回刷新时先等新值就绪，
    // 不用旧值或空值凑合（避免闪一下推荐/空态）。
    final waitingLock = lockAsync.isLoading && !lockAsync.hasValue;
    final waitingManual = !locked && manualAsync.isLoading;
    final waitingDeck = !locked && manual == null && deckAsync.isLoading;
    final waitingCtx = ctxAsync.isLoading && !ctxAsync.hasValue;
    final waitingEnv = envAsync.isLoading && !envAsync.hasValue;
    final loading =
        waitingLock || waitingManual || waitingDeck || waitingCtx || waitingEnv;

    // 错误判定：衣柜/天气取数、锁定、手动、推荐任一首次读取失败。
    final lockFailed = lockAsync.hasError && !lockAsync.hasValue;
    final ctxFailed = ctxAsync.hasError && !ctxAsync.hasValue;
    final envFailed = envAsync.hasError && !envAsync.hasValue;
    final manualFailed =
        !locked && manualAsync.hasError && !manualAsync.hasValue;
    final deckFailed =
        !locked && manual == null && deckAsync.hasError && !deckAsync.hasValue;
    final failed =
        lockFailed || ctxFailed || envFailed || manualFailed || deckFailed;

    final width = MediaQuery.sizeOf(context).width;
    final compactAppBar = width < 360;
    final canToggleLock = !_busy && (locked || view != null);
    final appBar = AppPageAppBar(
      title: const Text('Unipage'),
      helpPage: HelpPage.fitting,
      actions: [
        MochiPillButton(
          key: const Key('fitting-overview-wardrobe-manage'),
          icon: UnipageIcons.wardrobe,
          label: '衣橱',
          onPressed: _busy ? null : _openWardrobe,
          compact: compactAppBar,
          semanticLabel: '衣橱管理',
        ),
        MochiPillButton(
          key: const Key('fitting-overview-lock'),
          icon: locked ? UnipageIcons.unlock : UnipageIcons.lock,
          label: locked ? '已锁定' : '锁定这套',
          tone: locked ? MochiPillTone.soft : MochiPillTone.primary,
          onPressed: canToggleLock ? _toggleLock : null,
          compact: compactAppBar,
          semanticLabel: locked
              ? '已锁定，点按解锁'
              : (view == null ? '锁定这套（暂无可锁定的搭配）' : '锁定这套'),
        ),
      ],
    );

    final Widget body;
    if (loading) {
      body = const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(key: Key('fitting-overview-loading')),
            SizedBox(height: AppSpacing.md),
            Text('正在准备试衣间…'),
          ],
        ),
      );
    } else if (failed || ctx == null || env == null) {
      body = SingleChildScrollView(
        child: MochiErrorState(
          key: const Key('fitting-overview-error'),
          title: '试衣间概览加载失败',
          message: '衣柜、天气或今日方案没读出来；可以重试一次。',
          onRetry: _retry,
        ),
      );
    } else if (view == null) {
      body = SingleChildScrollView(
        key: const Key('fitting-overview-ready'),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.lg,
          AppSpacing.page,
          AppSpacing.xxl,
        ),
        child: EmptyState(
          key: const Key('fitting-overview-empty'),
          icon: UnipageIcons.hanger,
          title: ctx.context.wardrobe.isEmpty ? '衣橱还是空的' : '今天还没有可穿的搭配',
          message: ctx.context.wardrobe.isEmpty
              ? '先去衣橱添加几件衣物，才能按天气搭配。'
              : '暂时算不出推荐（可能需要天气数据）；也可以先去衣橱添几件。',
          actionLabel: '去衣橱添加',
          actionIcon: UnipageIcons.wardrobe,
          actionKey: const Key('fitting-overview-empty-action'),
          onAction: _openWardrobe,
        ),
      );
    } else {
      final eval = _evaluate(view);
      final worn = wornSummaryOf(view);
      final canShuffle = manual != null ? deck.isNotEmpty : deck.length > 1;
      body = SingleChildScrollView(
        key: const Key('fitting-overview-ready'),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          4,
          AppSpacing.page,
          AppSpacing.xxl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _hero(context, view: view, eval: eval, env: env, locked: locked),
            if (locked) ...[
              const SizedBox(height: 12),
              MochiNotice(
                key: const Key('fitting-overview-lock-hint'),
                icon: UnipageIcons.lock,
                text: '已锁定，解锁后才能换装、保存或换方案',
                tone: MochiNoticeTone.neutral,
              ),
            ],
            const SizedBox(height: 14),
            _sectionHead(
              context,
              title: '已穿清单',
              meta: locked ? '只读' : '点按进入编辑',
            ),
            const SizedBox(height: 6),
            _wornList(context, worn: worn, locked: locked),
            const SizedBox(height: 12),
            _miniCards(
              context,
              laundry: laundry,
              locked: locked,
              onWardrobeDoor: locked ? null : _openRoom,
              onLaundry: _openLaundry,
            ),
            const SizedBox(height: 14),
            _actions(context, locked: locked, canShuffle: canShuffle),
            const SizedBox(height: 10),
            _autosave(context, locked: locked),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: appBar,
      body: MochiLargeTitlePage(
        title: '试衣间',
        subtitle: '今日穿搭概览 · 点按条目进入三栏编辑',
        child: body,
      ),
    );
  }

  // ───────────────────────────── hero ─────────────────────────────

  Widget _hero(
    BuildContext context, {
    required OutfitView view,
    required FittingEvaluation? eval,
    required _OverviewEnv env,
    required bool locked,
  }) {
    final theme = Theme.of(context);
    final tokens = AppThemeTokens.of(context);
    final mochi = tokens.mochi;
    final worn = wornSummaryOf(view);
    final totalSlots = OutfitPartSlot.values.length;
    final upperOuter =
        view.firstInSlot(OutfitPartSlot.upperOuter) ??
        view.firstInSlot(OutfitPartSlot.upperShell);
    final (badgeLabel, badgeTone, badgeIcon) = switch (eval?.conclusion) {
      FittingConclusion.right => (
        eval!.conclusionLabel,
        AppBadgeTone.success,
        UnipageIcons.checkCircle,
      ),
      FittingConclusion.cold || FittingConclusion.hot => (
        eval!.conclusionLabel,
        AppBadgeTone.warning,
        UnipageIcons.warning,
      ),
      null => ('暂无评估', AppBadgeTone.neutral, UnipageIcons.help),
    };

    return MochiGroupCard(
      key: const Key('fitting-overview-hero'),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '人物模型',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                        color: mochi.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '已穿 ${worn.slotCount} / $totalSlots 槽',
                          key: const Key('fitting-overview-worn-count'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 11,
                            color: mochi.ink2,
                          ),
                        ),
                        if (upperOuter != null)
                          Text(
                            ' · 上外${upperOuter.name}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 11,
                              color: mochi.ink2,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AppBadge(
                key: const Key('fitting-overview-state'),
                label: badgeLabel,
                tone: badgeTone,
                icon: badgeIcon,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                image: true,
                label: '人物模型：已穿 ${worn.upper.length + worn.other.length} 件',
                child: Container(
                  key: const Key('fitting-overview-model'),
                  width: 126,
                  height: 160,
                  decoration: BoxDecoration(
                    color: mochi.card2,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  clipBehavior: Clip.antiAlias,
                  padding: const EdgeInsets.all(4),
                  child: ExcludeSemantics(
                    child: IgnorePointer(child: OutfitMannequin(view: view)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _assess(context, view: view, eval: eval, env: env),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _editButton(context, locked: locked),
        ],
      ),
    );
  }

  Widget _assess(
    BuildContext context, {
    required OutfitView view,
    required FittingEvaluation? eval,
    required _OverviewEnv env,
  }) {
    final theme = Theme.of(context);
    final tokens = AppThemeTokens.of(context);
    final mochi = tokens.mochi;
    final sem = tokens.semantic;
    final input = env.weatherInput;

    final feelsParts = <String>[];
    final feelsC = input?.feelsC;
    if (feelsC != null) feelsParts.add('体感 ${feelsC.round()}°');
    final need = eval?.rNeed ?? view.rNeed;
    if (need != null) feelsParts.add('目标 ${_fmtClo(need)} clo');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '保暖评估',
          style: theme.textTheme.titleSmall?.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: mochi.ink,
          ),
        ),
        const SizedBox(height: 1),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                eval == null ? '—' : _fmtClo(eval.rWear),
                key: const Key('fitting-overview-clo'),
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  height: 1.12,
                  letterSpacing: -0.7,
                  color: mochi.ink,
                ),
              ),
              const SizedBox(width: 5),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  'clo',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: mochi.ink2,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        if (eval != null) ...[
          _assessLine(
            context,
            icon: eval.conclusion == FittingConclusion.right
                ? UnipageIcons.checkCircle
                : UnipageIcons.warning,
            color: eval.conclusion == FittingConclusion.right
                ? sem.greenInk
                : sem.orangeInk,
            text: eval.detailLabel,
            textKey: const Key('fitting-overview-detail'),
          ),
          if (eval.suggestion.isNotEmpty && eval.suggestion != eval.detailLabel)
            _assessLine(
              context,
              icon: UnipageIcons.swap,
              color: mochi.purple,
              text: eval.suggestion,
              textKey: const Key('fitting-overview-suggestion'),
            ),
          if (eval.missing.isNotEmpty)
            _assessLine(
              context,
              icon: UnipageIcons.info,
              color: mochi.ink2,
              text: '缺件：${eval.missing.join('、')}',
              textKey: const Key('fitting-overview-missing'),
            ),
          if (eval.ruleViolations.isNotEmpty)
            _assessLine(
              context,
              icon: UnipageIcons.warning,
              color: sem.warning,
              text: eval.ruleViolations.join('；'),
              textKey: const Key('fitting-overview-rules'),
            ),
        ] else
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              '暂无天气，无法评估',
              key: const Key('fitting-overview-no-weather'),
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11,
                height: 1.35,
                color: mochi.ink2,
              ),
            ),
          ),
        if (feelsParts.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              feelsParts.join(' · '),
              key: const Key('fitting-overview-feels-target'),
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 10,
                height: 1.3,
                color: mochi.ink2,
              ),
            ),
          ),
      ],
    );
  }

  Widget _assessLine(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String text,
    Key? textKey,
  }) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 13, color: color),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              key: textKey,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11,
                height: 1.35,
                color: mochi.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 整行「换装」软按钮（主容器底 + 主色字；锁定禁用 + 语义）。
  Widget _editButton(BuildContext context, {required bool locked}) {
    final theme = Theme.of(context);
    final tokens = AppThemeTokens.of(context);
    final mochi = tokens.mochi;
    final isDark = tokens.scheme.brightness == Brightness.dark;
    final enabled = !locked;
    final fg = enabled
        ? (isDark ? mochi.primaryText : mochi.primary2)
        : mochi.ink3;
    return Semantics(
      button: true,
      enabled: enabled,
      label: enabled ? '换装，打开三栏编辑' : '换装（已锁定，解锁后可用）',
      child: Material(
        color: enabled ? mochi.primaryContainer : mochi.card2,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const Key('fitting-overview-edit'),
          onTap: enabled ? _openRoom : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Icon(UnipageIcons.hanger, size: 16, color: fg),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '换装',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: fg,
                      ),
                    ),
                  ),
                  Flexible(
                    child: Text(
                      '打开三栏编辑',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        color: fg,
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(UnipageIcons.chevronRight, size: 14, color: fg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ───────────────────────────── 已穿清单 ─────────────────────────────

  Widget _sectionHead(
    BuildContext context, {
    required String title,
    required String meta,
  }) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: mochi.ink,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            meta,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 11,
              color: mochi.ink2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _wornList(
    BuildContext context, {
    required WornSummary worn,
    required bool locked,
  }) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    final trailingStyle = theme.textTheme.labelSmall?.copyWith(
      fontSize: 11,
      fontWeight: FontWeight.w600,
      color: mochi.ink2,
    );
    String names(List<OutfitPartView> parts) =>
        parts.isEmpty ? '未穿' : parts.map((p) => p.name).join(' · ');

    return MochiListSection(
      children: [
        MochiListRow(
          key: const Key('fitting-overview-worn-upper'),
          title: '上装',
          subtitle: names(worn.upper),
          leading: const MochiIconBlock(
            icon: UnipageIcons.tshirt,
            tone: MochiIconTone.blue,
          ),
          trailing: Text(
            '${worn.upper.length} 件',
            key: const Key('fitting-overview-worn-upper-count'),
            style: trailingStyle,
          ),
          showChevron: true,
          onTap: locked ? null : _openRoom,
          enabled: !locked,
          semanticLabel:
              '上装 ${worn.upper.length} 件，${names(worn.upper)}，'
              '${locked ? '已锁定只读' : '点按进入三栏编辑'}',
        ),
        MochiListRow(
          key: const Key('fitting-overview-worn-other'),
          title: '下装 / 鞋 / 头部 / 配件',
          subtitle: names(worn.other),
          leading: const MochiIconBlock(
            icon: UnipageIcons.accessories,
            tone: MochiIconTone.purple,
          ),
          trailing: Text(
            '${worn.other.length} 件',
            key: const Key('fitting-overview-worn-other-count'),
            style: trailingStyle,
          ),
          showChevron: true,
          onTap: locked ? null : _openRoom,
          enabled: !locked,
          semanticLabel:
              '下装、鞋、头部、配件 ${worn.other.length} 件，${names(worn.other)}，'
              '${locked ? '已锁定只读' : '点按进入三栏编辑'}',
        ),
      ],
    );
  }

  // ───────────────────────────── 双卡 ─────────────────────────────

  Widget _miniCards(
    BuildContext context, {
    required List<LaundryItem> laundry,
    required bool locked,
    required VoidCallback? onWardrobeDoor,
    required VoidCallback onLaundry,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _miniCard(
              context,
              key: const Key('fitting-overview-wardrobe-door'),
              icon: UnipageIcons.wardrobe,
              tone: MochiIconTone.orange,
              title: '衣柜门',
              subtitle: '上装 · 下装 · 鞋 · 头部 · 配件',
              enabled: !locked,
              onTap: onWardrobeDoor,
              semanticLabel: locked ? '衣柜门（已锁定，解锁后可用）' : '衣柜门，打开三栏编辑',
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _miniCard(
              context,
              key: const Key('fitting-overview-laundry'),
              icon: UnipageIcons.laundryBasket,
              tone: MochiIconTone.green,
              title: '脏衣篓',
              subtitle: laundryOverviewSubtitle(laundry),
              enabled: true,
              onTap: onLaundry,
              semanticLabel: '脏衣篓，${laundryOverviewSubtitle(laundry)}',
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniCard(
    BuildContext context, {
    required Key key,
    required IconData icon,
    required MochiIconTone tone,
    required String title,
    required String subtitle,
    required bool enabled,
    required VoidCallback? onTap,
    required String semanticLabel,
  }) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    final ink = enabled ? mochi.ink : mochi.ink3;
    final ink2 = enabled ? mochi.ink2 : mochi.ink3;
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      child: MochiGroupCard(
        key: key,
        padding: const EdgeInsets.all(12),
        onTap: enabled ? onTap : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.45,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  MochiIconBlock(icon: icon, tone: tone),
                  const Spacer(),
                  Icon(UnipageIcons.chevronRight, size: 15, color: mochi.ink3),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  height: 1.3,
                  color: ink2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────────────────────── 底部动作 ─────────────────────────────

  Widget _actions(
    BuildContext context, {
    required bool locked,
    required bool canShuffle,
  }) {
    final enabled = !locked && !_busy;
    return Row(
      children: [
        Expanded(
          flex: 13,
          child: MochiPrimaryButton(
            key: const Key('fitting-overview-save'),
            icon: UnipageIcons.check,
            label: '保存手动搭配',
            expand: true,
            onPressed: enabled ? _saveManual : null,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 10,
          child: MochiSecondaryButton(
            key: const Key('fitting-overview-shuffle'),
            icon: UnipageIcons.swap,
            label: '换个方案',
            expand: true,
            onPressed: enabled && canShuffle ? _shuffle : null,
          ),
        ),
      ],
    );
  }

  Widget _autosave(BuildContext context, {required bool locked}) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(UnipageIcons.lock, size: 12, color: mochi.ink3),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            locked ? '已锁定 · 只读' : '草稿已自动保存 · 锁定后只读',
            key: const Key('fitting-overview-autosave'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 10,
              height: 1.4,
              color: mochi.ink2,
            ),
          ),
        ),
      ],
    );
  }
}
