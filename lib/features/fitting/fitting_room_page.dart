import 'dart:async';
import '../../app/icons/phosphor_icons.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// Flutter 自带同名 Feedback（触感反馈），这里说的是穿衣反馈/隐藏前者，避免重名。
import 'package:material_ui/material_ui.dart' hide Feedback;

import '../../app/design_tokens.dart';
import '../../app/providers.dart';
import '../../app/widgets/app_widgets.dart';
import '../../core/constants/enums.dart';
import '../../data/repositories/wardrobe_repository.dart';
import '../../data/repositories/weather_repository.dart';
import '../../domain/fitting.dart';
import '../../domain/models.dart';
import '../../domain/outfit_view.dart';
import '../../domain/weather_digest.dart';
import 'fitting_mannequin.dart';

/// R22 试衣间：左栏人体模型 + 右栏衣柜列表，双向拖拽换装 + 冷热重算。
///
/// 页面状态：
/// - `_view`：当前这套（初始来自首页当前展示的 `initialView`；每次成功拖放/卸下
///   按 [buildFittingManualView] 变成手动方案）；
/// - `_evaluation`：按当前天气用 [evaluateFitting] 重算的冷热/保暖值/缺件/穿法提示；
/// - 每次变化先乐观更新 UI，再 `saveManualOutfit` 落库；成功后
///   `invalidate(manualOutfitProvider/todayOutfitProvider)`，失败回滚并提示；
/// - 锁定（`outfitLockProvider` 非空）：禁拖、显示提示。
///
/// key 约定见 `R22-实现契约.md`；入口由首页「换装」按钮 / 长按模型部位打开。
class FittingRoomPage extends ConsumerStatefulWidget {
  const FittingRoomPage({
    super.key,
    required this.initialView,
    this.focusPart,
    this.focusSlot,
  });

  /// 首页当前显示的那套（推荐/手动/锁定）。
  final OutfitView initialView;

  /// 长按模型进入时带的那件（定位到它的槽位/大区）。
  final OutfitPartView? focusPart;

  /// 定位到该部位/层（优先于 [focusPart] 的槽位）。
  final OutfitPartSlot? focusSlot;

  @override
  ConsumerState<FittingRoomPage> createState() => _FittingRoomPageState();
}

class _FittingRoomPageState extends ConsumerState<FittingRoomPage> {
  /// 当前展示/保存的这套。
  late OutfitView _view;

  /// 入口定位的槽位（右栏对应分组滚到可见 + 模型对应大区高亮）。
  OutfitPartSlot? _focusSlot;

  FittingContext? _context;
  FittingEvaluation? _evaluation;
  WeatherInput? _weatherInput;
  double _rBias = 0;
  DateTime _now = DateTime.now();
  String _cityName = '';
  int? _cityId;

  bool _loading = true;
  bool _loadFailed = false;
  bool _busy = false;

  /// 正从右栏拖着的衣柜件（高亮兼容落点；拖到不兼容区松手时给拒绝提示）。
  FittingItem? _draggingItem;

  /// 正从模型上拖着的穿着件（右栏显示 `fitting-wardrobe-drop-highlight`）。
  bool _draggingWorn = false;

  /// 拖拽中最后一次指针全局位置：判断「松手落在哪个区」用。
  Offset? _lastDragPointer;

  final ScrollController _scroll = ScrollController();
  final Map<FittingGroup, GlobalKey> _groupKeys = {
    for (final g in kFittingGroupOrder) g: GlobalKey(),
  };
  final Map<FittingZone, GlobalKey> _zoneKeys = {
    for (final z in kFittingZoneOrder) z: GlobalKey(),
  };
  bool _focusRevealed = false;

  @override
  void initState() {
    super.initState();
    _view = widget.initialView;
    _focusSlot = widget.focusSlot ?? widget.focusPart?.slot;
    // 首帧后读衣柜/鞋/天气/体育课/时间/城市/偏置/锁定：全部齐了再展示，避免抖。
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  // ───────────────────────────── 加载 ─────────────────────────────

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      final rows = await ref.read(wardrobeRowsProvider.future);
      final shoes = await ref.read(shoeRowsProvider.future);
      WeatherLoadResult? weather;
      try {
        weather = await ref.read(weatherProvider.future);
      } catch (_) {
        weather = null;
      }
      PeVenue? peVenue;
      try {
        peVenue = ref.read(todayPeProvider);
      } catch (_) {
        peVenue = null;
      }
      final now = ref.read(outfitClockProvider)();
      // 锁定状态也等一次：锁定时页面直接只读展示（禁拖）。
      try {
        await ref.read(outfitLockProvider.future);
      } catch (_) {
        // 读不到锁定状态按未锁定处理，拖放保存仍由写入口兜底。
      }
      var cityName = '';
      int? cityId;
      try {
        final city = await ref.read(defaultCityProvider.future);
        cityName = city?.name ?? '';
        cityId = city?.id;
      } catch (_) {
        cityName = '';
        cityId = null;
      }

      final context = FittingContext(
        wardrobe: rows.map(clothingToDomain).toList(),
        shoes: shoes.map(shoeToDomain).toList(),
      );
      WeatherInput? input;
      double bias = 0;
      if (weather != null && weather.hasData && weather.weather != null) {
        final digest = WeatherDigest.from(weather.weather!);
        input = fittingWeatherInput(
          commuteFeels: digest.commuteFeels,
          windScale: digest.windScale,
          precipProbPct: digest.precipProb,
          activity: peVenue == null ? Activity.lesson : Activity.pe,
          peVenue: peVenue,
        );
        try {
          bias = await ref
              .read(outfitRepositoryProvider)
              .biasFor(digest.commuteFeels);
        } catch (_) {
          bias = 0;
        }
      }
      FittingEvaluation? evaluation;
      if (input != null) {
        evaluation = evaluateFitting(
          view: _withParts(_view, _view.parts),
          context: context,
          weather: input,
          rBias: bias,
        );
      }
      if (!mounted) return;
      setState(() {
        _context = context;
        _weatherInput = input;
        _rBias = bias;
        _evaluation = evaluation;
        _now = now;
        _cityName = cityName;
        _cityId = cityId;
        _loading = false;
        _loadFailed = false;
      });
      _scheduleFocusReveal();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  OutfitView _withParts(OutfitView source, List<OutfitPartView> parts) =>
      OutfitView(
        parts: parts,
        fitLabel: source.fitLabel,
        zoneLine: source.zoneLine,
        windScale: source.windScale,
        precipProb: source.precipProb,
        hasWeather: source.hasWeather,
        isPe: source.isPe,
        peVenue: source.peVenue,
        feels: source.feels,
        showFeels: source.showFeels,
        morningFeels: source.morningFeels,
        middayFeels: source.middayFeels,
        eveningFeels: source.eveningFeels,
        timeline: source.timeline,
        warnings: source.warnings,
        gaps: source.gaps,
        isManual: source.isManual,
        manualHint: source.manualHint,
        rNeed: source.rNeed,
        rWear: source.rWear,
        score: source.score,
        weatherLabel: source.weatherLabel,
        currentTempC: source.currentTempC,
        currentFeelsC: source.currentFeelsC,
      );

  // ───────────────────────────── 持久化 ─────────────────────────────

  /// 应用一次穿/换/卸：先乐观更新 + 重算摘要，再落库；失败回滚并提示。
  Future<void> _applyEdit(FittingEdit edit) async {
    if (_busy || !mounted) return;
    final context = _context;
    if (context == null) return;
    final prevView = _view;
    final prevEval = _evaluation;
    final parts = List<OutfitPartView>.from(edit.parts);

    FittingEvaluation? eval;
    final input = _weatherInput;
    if (input != null) {
      eval = evaluateFitting(
        view: _withParts(prevView, parts),
        context: context,
        weather: input,
        rBias: _rBias,
      );
    }
    final nextView = buildFittingManualView(
      source: prevView,
      parts: parts,
      evaluation: eval,
    );

    setState(() {
      _busy = true;
      _view = nextView;
      _evaluation = eval;
    });

    try {
      final repo = ref.read(outfitRepositoryProvider);
      await repo.saveManualOutfit(
        view: nextView,
        day: _now,
        cityName: _cityName,
        cityId: _cityId,
      );
      // 成功：让首页读回刚存的手动方案 + 今日记录（返回首页即见）。
      ref.invalidate(manualOutfitProvider);
      ref.invalidate(todayOutfitProvider);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      final violations = eval?.ruleViolations ?? const <String>[];
      if (violations.isNotEmpty) {
        _snack(kManualOutfitHint, tone: AppSnackTone.warning);
      }
    } catch (_) {
      if (!mounted) return;
      // 失败：回滚到拖放前的这套 + 旧评估，不 invalidate（DB 未变）。
      setState(() {
        _view = prevView;
        _evaluation = prevEval;
      });
      _snack('换装没成功，请再试一次', tone: AppSnackTone.danger);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ───────────────────────────── 右栏 → 左栏（穿/换） ─────────────────────────────

  void _onItemDragStarted(FittingItem item) {
    if (!mounted) return;
    setState(() {
      _draggingItem = item;
      _lastDragPointer = null;
    });
  }

  void _onItemDragUpdate(DragUpdateDetails details) {
    _lastDragPointer = details.globalPosition;
  }

  void _onItemDragEnd(FittingItem item, DraggableDetails details) {
    if (!mounted) return;
    final pointer = _lastDragPointer;
    final wasAccepted = details.wasAccepted;
    setState(() {
      if (_draggingItem?.id == item.id) _draggingItem = null;
      _lastDragPointer = null;
    });
    if (wasAccepted || _busy) return;
    if (pointer == null) return;
    final zone = _zoneAt(pointer);
    if (zone == null) return;
    // 兼容落点会被 DragTarget 接收而不是走到这里；这里只会是位置不兼容。
    if (fittingItemFitsZone(item, zone)) return;
    _snack(fittingRejectionMessage(item, zone), tone: AppSnackTone.warning);
  }

  /// 指针落在哪个落点大区（具体四区优先，配件区＝整张画布兜底）。
  FittingZone? _zoneAt(Offset global) {
    for (final zone in kFittingZoneOrder) {
      final box = _zoneKeys[zone]?.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) continue;
      final rect = box.localToGlobal(Offset.zero) & box.size;
      if (rect.contains(global)) return zone;
    }
    return null;
  }

  /// 右栏一件拖到模型落点：位置兼容才穿/换，不兼容直接拒绝（数据不变）。
  void _onDropItem(FittingItem item, FittingZone zone) {
    if (_busy || !mounted) return;
    if (_draggingItem != null) {
      setState(() => _draggingItem = null);
    }
    if (ref.read(outfitLockProvider).value != null) return;
    final context = _context;
    if (context == null) return;
    if (!fittingItemFitsZone(item, zone)) {
      _snack(fittingRejectionMessage(item, zone), tone: AppSnackTone.warning);
      return;
    }
    final edit = planFittingDrop(current: _view, item: item, context: context);
    if (edit == null || !edit.changed) return;
    unawaited(_applyEdit(edit));
  }

  // ───────────────────────────── 左栏 → 右栏（卸下） ─────────────────────────────

  void _setDraggingWorn(bool dragging) {
    if (!mounted || _draggingWorn == dragging) return;
    setState(() => _draggingWorn = dragging);
  }

  /// 模型上的一件拖回右栏：卸下（空槽保留，可再穿）。
  void _onWornDropped(OutfitPartView part) {
    if (_busy || !mounted) return;
    if (_draggingWorn) {
      setState(() => _draggingWorn = false);
    }
    if (ref.read(outfitLockProvider).value != null) return;
    final context = _context;
    if (context == null) return;
    if (!fittingPartCanRemove(part, context)) return;
    final edit = planFittingRemove(_view, part.id);
    if (!edit.changed) return;
    unawaited(_applyEdit(edit));
  }

  // ───────────────────────────── 定位（长按进入） ─────────────────────────────

  void _scheduleFocusReveal() {
    final slot = _focusSlot;
    if (slot == null || _focusRevealed) return;
    final group = fittingGroupOfSlot(slot);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _focusRevealed) return;
      final context = _groupKeys[group]?.currentContext;
      if (context == null) {
        // 该分组还在缓存之外：先滚到底让它构建，再定位。
        if (_scroll.hasClients) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _focusRevealed) return;
          final retry = _groupKeys[group]?.currentContext;
          if (retry == null) return;
          _focusRevealed = true;
          unawaited(
            Scrollable.ensureVisible(
              retry,
              alignment: 0.0,
              duration: AppMotion.base,
              curve: AppMotion.easeInOut,
            ),
          );
        });
        return;
      }
      _focusRevealed = true;
      unawaited(
        Scrollable.ensureVisible(
          context,
          alignment: 0.0,
          duration: AppMotion.base,
          curve: AppMotion.easeInOut,
        ),
      );
    });
  }

  // ───────────────────────────── 构建 ─────────────────────────────

  void _snack(String message, {AppSnackTone tone = AppSnackTone.neutral}) {
    AppSnackBar.show(context, message, tone: tone, replaceCurrent: true);
  }

  @override
  Widget build(BuildContext context) {
    final locked = ref.watch(outfitLockProvider).value != null;

    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('试衣间')),
        body: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(key: Key('fitting-loading')),
              SizedBox(height: AppSpacing.md),
              Text('正在准备试衣间…'),
            ],
          ),
        ),
      );
    }

    if (_loadFailed || _context == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('试衣间')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '试衣间没打开成功',
                  key: Key('fitting-load-error'),
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton(onPressed: _load, child: const Text('重试')),
              ],
            ),
          ),
        ),
      );
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('试衣间'),
        actions: [
          if (locked)
            const Padding(
              padding: EdgeInsets.only(right: AppSpacing.md),
              child: Center(
                child: AppBadge(
                  key: Key('fitting-lock-badge'),
                  label: '已锁定',
                  tone: AppBadgeTone.brand,
                  icon: PhosphorFill.lock,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            // 摘要文字区最多占可视高度约 1/4（84–190），内容多时内部滚动，
            // 「完成」按钮始终钉在底部；小屏 320×480 给双栏留足高度。
            final summaryMax =
                (constraints.maxHeight * 0.26).clamp(84.0, 190.0).toDouble();
            return Column(
              children: [
                if (_focusSlot != null || locked) _topStrip(theme, locked),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 46,
                        child: _leftPane(theme, locked),
                      ),
                      Expanded(
                        flex: 54,
                        child: _rightPane(theme, scheme, locked),
                      ),
                    ],
                  ),
                ),
                _summary(theme, scheme, locked, summaryMax),
              ],
            );
          },
        ),
      ),
    );
  }

  /// 顶部提示条：定位标签（`fitting-focus-label` 直接 Text）+ 锁定提示。
  Widget _topStrip(ThemeData theme, bool locked) {
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        0,
      ),
      child: Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (_focusSlot != null)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  PhosphorRegular.crosshair,
                  size: 14,
                  color: scheme.primary,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  '定位：${outfitPartSlotLabel(_focusSlot!)}',
                  key: const Key('fitting-focus-label'),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          if (locked)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  PhosphorRegular.lock,
                  size: 14,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  '已锁定，解锁后才能换装',
                  key: const Key('fitting-lock-hint'),
                  style: theme.textTheme.labelMedium,
                ),
              ],
            ),
        ],
      ),
    );
  }

  // ───────────────────────────── 左栏 ─────────────────────────────

  Widget _leftPane(ThemeData theme, bool locked) {
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _legend(theme),
          const SizedBox(height: AppSpacing.xs),
          Expanded(
            child: FittingMannequin(
              view: _view,
              fittingContext: _context,
              draggingItem: _draggingItem,
              focusZone: _focusSlot == null
                  ? null
                  : fittingZoneOfSlot(_focusSlot!),
              locked: locked,
              zoneKeys: _zoneKeys,
              onDropItem: _onDropItem,
              onWornDragStarted: (_) => _setDraggingWorn(true),
              onWornDragEnded: (_) => _setDraggingWorn(false),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            _layerOrderText(),
            key: const Key('fitting-layer-order'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 10,
              height: 1.2,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '长按身上衣物拖回右栏卸下',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 10,
              height: 1.2,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  /// 层图例：内层 / 外层 / 配件（色块与模型高亮同一语义色）。
  Widget _legend(ThemeData theme) {
    final scheme = theme.colorScheme;
    Widget item(Key key, String label, Color fill, Color border) => Row(
      key: key,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: border, width: 1),
          ),
        ),
        const SizedBox(width: 3),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            fontSize: 10,
            height: 1.1,
            fontWeight: FontWeight.w600,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        item(
          const Key('fitting-legend-inner'),
          '内层',
          scheme.primaryContainer,
          scheme.primary,
        ),
        item(
          const Key('fitting-legend-outer'),
          '外层',
          scheme.tertiaryContainer,
          scheme.tertiary,
        ),
        item(
          const Key('fitting-legend-accessory'),
          '配件',
          scheme.secondaryContainer,
          scheme.secondary,
        ),
      ],
    );
  }

  /// 当前这套的分层顺序（从里到外；没穿时给空提示）。
  String _layerOrderText() {
    const order = <(OutfitPartSlot, String)>[
      (OutfitPartSlot.lowerInner, '秋裤'),
      (OutfitPartSlot.lowerOuter, '下装'),
      (OutfitPartSlot.upperInner, '内层'),
      (OutfitPartSlot.upperMid, '中层'),
      (OutfitPartSlot.upperOuter, '外层'),
      (OutfitPartSlot.upperShell, '外壳'),
      (OutfitPartSlot.head, '头饰'),
      (OutfitPartSlot.accessory, '配件'),
      (OutfitPartSlot.shoe, '鞋'),
    ];
    final tokens = <String>[];
    for (final (slot, label) in order) {
      if (_view.partsInSlot(slot).isNotEmpty && !tokens.contains(label)) {
        tokens.add(label);
      }
    }
    if (tokens.isEmpty) return '分层：还没穿上衣物';
    return '分层：${tokens.join(' → ')}';
  }

  // ───────────────────────────── 右栏 ─────────────────────────────

  Widget _rightPane(ThemeData theme, ColorScheme scheme, bool locked) {
    final fittingContext = _context;
    if (fittingContext == null) return const SizedBox.shrink();
    final worn = <String>{for (final p in _view.parts) p.id};
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xs,
        AppSpacing.xs,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      child: DragTarget<OutfitPartView>(
        key: const Key('fitting-wardrobe'),
        onWillAcceptWithDetails: (details) =>
            !locked &&
            !_busy &&
            fittingContext.isRealId(details.data.id),
        onAcceptWithDetails: (details) => _onWornDropped(details.data),
        builder: (context, candidateData, rejectedData) {
          return Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: scheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(AppThemeTokens.of(context).radii.md),
                  border: Border.all(color: scheme.outlineVariant),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.sm,
                        6,
                        AppSpacing.sm,
                        5,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            PhosphorRegular.dotsSixVertical,
                            size: 13,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              locked ? '已锁定，暂不能拖拽换装' : '长按衣柜件拖到左侧模型',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 10,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: scheme.outlineVariant),
                    Expanded(
                      child: ListView(
                        controller: _scroll,
                        // 六个分组整页常驻：定位滚动用 GlobalKey 找得到任意分组。
                        scrollCacheExtent: const ScrollCacheExtent.pixels(2400),
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.sm,
                          0,
                          AppSpacing.sm,
                          AppSpacing.md,
                        ),
                        children: [
                          for (final group in kFittingGroupOrder)
                            _groupSection(
                              group,
                              fittingContext.items,
                              worn,
                              locked,
                              theme,
                              scheme,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (_draggingWorn)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Container(
                      key: const Key('fitting-wardrobe-drop-highlight'),
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(AppThemeTokens.of(context).radii.md),
                        border: Border.all(color: scheme.primary, width: 2),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _groupSection(
    FittingGroup group,
    List<FittingItem> allItems,
    Set<String> worn,
    bool locked,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    final list = <FittingItem>[
      for (final item in allItems)
        if (item.group == group && !worn.contains(item.id)) item,
    ];
    final focused = _focusSlot != null && fittingGroupOfSlot(_focusSlot!) == group;
    return Column(
      key: _groupKeys[group],
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: 5),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  fittingGroupLabel(group),
                  key: Key('fitting-group-${group.name}'),
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: focused ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (focused)
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              '没有可穿的${fittingGroupLabel(group)}',
              key: Key('fitting-group-empty-${group.name}'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 10,
                color: scheme.onSurfaceVariant.withValues(alpha: 0.85),
              ),
            ),
          )
        else
          for (final item in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _itemCard(item, locked, theme, scheme),
            ),
      ],
    );
  }

  Widget _itemCard(
    FittingItem item,
    bool locked,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    final swatch = mannequinColorFromText(item.color);
    final colorText = item.color?.trim() ?? '';
    final warmthText = item.isOptionalAccessory
        ? '不参与保暖'
        : '保暖 ${item.warmth}';
    final tagText = '${item.layerTag} · ${item.slotTag}';
    final card = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (swatch != null) ...[
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: swatch,
                    shape: BoxShape.circle,
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                ),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontSize: 12.5,
                    height: 1.25,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              if (!locked)
                Icon(
                  PhosphorRegular.dotsSixVertical,
                  size: 13,
                  color: scheme.onSurfaceVariant,
                ),
            ],
          ),
          const SizedBox(height: 3),
          Wrap(
            spacing: 6,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                warmthText,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10,
                  height: 1.2,
                  color: item.isOptionalAccessory
                      ? scheme.onSurfaceVariant
                      : scheme.onSurface,
                ),
              ),
              if (colorText.isNotEmpty)
                Text(
                  colorText,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    height: 1.2,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              Text(
                tagText,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10,
                  height: 1.2,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (locked) {
      return KeyedSubtree(key: Key('fitting-item-${item.id}'), child: card);
    }
    return LongPressDraggable<FittingItem>(
      key: Key('fitting-item-${item.id}'),
      data: item,
      rootOverlay: true,
      feedback: FittingDragFeedback(
        icon: PhosphorRegular.dotsSixVertical,
        text: '${item.name} → 拖到左侧模型',
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: card),
      onDragStarted: () => _onItemDragStarted(item),
      onDragUpdate: _onItemDragUpdate,
      onDragEnd: (details) => _onItemDragEnd(item, details),
      child: card,
    );
  }

  // ───────────────────────────── 摘要条 ─────────────────────────────

  Widget _summary(
    ThemeData theme,
    ColorScheme scheme,
    bool locked,
    double maxTextHeight,
  ) {
    final sem = AppSemanticColors.of(context);
    final eval = _evaluation;
    final lines = <Widget>[];

    if (eval != null) {
      lines.add(
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AppBadge(
              key: const Key('fitting-conclusion'),
              label: eval.conclusionLabel,
              tone: switch (eval.conclusion) {
                FittingConclusion.cold => AppBadgeTone.warning,
                FittingConclusion.right => AppBadgeTone.success,
                FittingConclusion.hot => AppBadgeTone.warning,
              },
            ),
            Text(
              eval.warmthLine,
              key: const Key('fitting-warmth-line'),
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
          ],
        ),
      );
      lines.add(const SizedBox(height: 4));
      lines.add(
        Text(
          eval.suggestion,
          key: const Key('fitting-suggestion'),
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 12,
            height: 1.35,
            color: scheme.onSurface,
          ),
        ),
      );
      if (eval.missing.isNotEmpty) {
        lines.add(const SizedBox(height: 3));
        lines.add(
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(
                  PhosphorRegular.tray,
                  size: 12,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  eval.missing.join('、'),
                  key: const Key('fitting-missing'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11.5,
                    height: 1.3,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        );
      }
      for (final line in eval.accessoryLines) {
        lines.add(const SizedBox(height: 2));
        lines.add(
          Text(
            line,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 11.5,
              height: 1.3,
              color: scheme.onSurfaceVariant,
            ),
          ),
        );
      }
      for (final rule in eval.ruleViolations) {
        lines.add(const SizedBox(height: 2));
        lines.add(
          Text(
            rule,
            key: Key('fitting-rule-$rule'),
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 11.5,
              height: 1.3,
              fontWeight: FontWeight.w600,
              color: sem.warning,
            ),
          ),
        );
      }
    } else if (_weatherInput == null) {
      lines.add(
        Text(
          '暂无天气数据，无法评估冷热；仍可换装并保存',
          key: const Key('fitting-no-weather'),
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 12,
            height: 1.35,
            color: scheme.onSurfaceVariant,
          ),
        ),
      );
    }

    return Container(
      key: const Key('fitting-summary'),
      width: double.infinity,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxTextHeight),
              child: SingleChildScrollView(
                key: const Key('fitting-summary-scroll'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: lines,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    locked ? '已锁定：解锁后才能拖拽换装' : '拖放后自动保存为今日手动方案',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 10,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                FilledButton(
                  key: const Key('fitting-done-button'),
                  onPressed: () => Navigator.of(context).maybePop(),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(64, 36),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: 6,
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('完成'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
