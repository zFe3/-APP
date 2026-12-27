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

/// R27 试衣间三栏：左模型（可拎起）/ 中已穿清单 + 空槽 / 右衣柜门 + 子衣柜。
///
/// 页面状态：
/// - `_view`：当前这套（初始来自首页当前展示的 `initialView`；每次成功换装/卸下
///   按 [buildFittingManualView] 变成手动方案）；
/// - `_evaluation`：按当前天气用 [evaluateFitting] 重算的冷热/保暖值/缺件/穿法提示；
/// - `_selectedPartId`：中列选中/模型拎起的那件；`_rightPanel` 三态
///   `closed | categories | group`，`_selectedGroup` 为当前子衣柜；
/// - 每次变化先乐观更新 UI，再 `saveManualOutfit` 落库；成功后清选中/拎起并回
///   `closed`，失败回滚并提示；
/// - 锁定（`outfitLockProvider` 非空）：不包任何拖拽，允许点选拎起/浏览只读。
///
/// 落点：
/// - 右列衣物 → 中列已穿件行（同槽/配件同品类替换，不兼容拒绝）或空槽行（仅接收
///   自动落位到该槽的件）/ 左模型落点区（添加/替换/越规则放行）；
/// - 中列真实 DB 已穿件与内置 `acc-*` 配件 → 右列 `fitting-wardrobe`（脱下；
///   真实件放回衣柜、内置件直接脱下；内置件拖脱走 `planFittingRemove` + 名称快照）；
/// - 拖到外部/摘要条/非目标 → no-op。
class FittingRoomPage extends ConsumerStatefulWidget {
  const FittingRoomPage({
    super.key,
    required this.initialView,
    this.focusPart,
    this.focusSlot,
  });

  /// 首页当前显示的那套（推荐/手动/锁定）。
  final OutfitView initialView;

  /// 长按模型进入时带的那件（定位到它的槽位/大区，并初始选中拎起）。
  final OutfitPartView? focusPart;

  /// 定位到该部位/层（优先于 [focusPart] 的槽位）。
  final OutfitPartSlot? focusSlot;

  @override
  ConsumerState<FittingRoomPage> createState() => _FittingRoomPageState();
}

/// 右列三态：收起的门 / 6 个类别 / 某个子衣柜。
enum _RightPanel { closed, categories, group }

class _FittingRoomPageState extends ConsumerState<FittingRoomPage> {
  /// 当前展示/保存的这套。
  late OutfitView _view;

  /// 入口定位的槽位（顶部定位标签 + 模型对应大区高亮 + 初始右栏 group）。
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

  /// 正从右栏拖着的衣柜件（模型兼容落点高亮；拖到不兼容区松手时给拒绝提示）。
  FittingItem? _draggingItem;

  /// 正从中列拖着已穿件（右列显示 `fitting-wardrobe-drop-highlight` 并接收脱下）。
  bool _draggingWorn = false;

  /// 拖拽中最后一次指针全局位置：判断「松手落在哪个模型区」用。
  Offset? _lastDragPointer;

  /// 当前选中/拎起的已穿件 id（中列行 + 模型 `fitting-lifted-<id>`）。
  String? _selectedPartId;

  /// 右列三态与当前子衣柜。
  _RightPanel _rightPanel = _RightPanel.closed;
  FittingGroup? _selectedGroup;

  final Map<FittingZone, GlobalKey> _zoneKeys = {
    for (final z in kFittingZoneOrder) z: GlobalKey(),
  };

  @override
  void initState() {
    super.initState();
    _view = widget.initialView;
    _focusSlot = widget.focusSlot ?? widget.focusPart?.slot;
    // 定位进入：focusPart 在套内 → 初始选中拎起 + 展开它的子衣柜；否则只按
    // focusSlot 高亮大区 + 展开对应子衣柜（只读入口语义保留）。
    final focusPart = widget.focusPart;
    final inView =
        focusPart != null && _view.parts.any((p) => p.id == focusPart.id);
    if (inView) {
      _selectedPartId = focusPart.id;
      _selectedGroup = fittingGroupOfSlot(focusPart.slot);
      _rightPanel = _RightPanel.group;
    } else if (_focusSlot != null) {
      _selectedGroup = fittingGroupOfSlot(_focusSlot!);
      _rightPanel = _RightPanel.group;
    }
    // 首帧后读衣柜/鞋/天气/体育课/时间/城市/偏置/锁定：全部齐了再展示，避免抖。
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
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
  ///
  /// 成功：清选中/拎起并回 closed（避免旧选中指向已换下的件）；失败：回滚
  /// `_view`/`_evaluation`，选中/右栏保持拖放前状态。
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
      setState(() {
        _selectedPartId = null;
        _selectedGroup = null;
        _rightPanel = _RightPanel.closed;
        _draggingItem = null;
        _draggingWorn = false;
      });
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

  // ───────────────────────────── 选中 / 拎起 / 右栏 ─────────────────────────────

  void _toggleSelect(OutfitPartView part) {
    if (!mounted) return;
    setState(() {
      if (_selectedPartId == part.id) {
        // 再点同一件：取消选中（撤拎起）+ 右栏回 closed。
        _selectedPartId = null;
        _selectedGroup = null;
        _rightPanel = _RightPanel.closed;
      } else {
        // 点另一件/首次选中：切换选中 + 自动展开对应子衣柜。
        _selectedPartId = part.id;
        _selectedGroup = fittingGroupOfSlot(part.slot);
        _rightPanel = _RightPanel.group;
      }
    });
  }

  void _openCategories() {
    if (!mounted) return;
    setState(() => _rightPanel = _RightPanel.categories);
  }

  void _openGroup(FittingGroup group) {
    if (!mounted) return;
    setState(() {
      _selectedGroup = group;
      _rightPanel = _RightPanel.group;
    });
  }

  void _backToCategories() {
    if (!mounted) return;
    setState(() => _rightPanel = _RightPanel.categories);
  }

  void _closeRight() {
    if (!mounted) return;
    setState(() => _rightPanel = _RightPanel.closed);
  }

  // ───────────────────────────── 右栏 → 中列/左模型（穿/换） ─────────────────────────────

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

  /// 指针落在哪个模型落点大区（具体四区优先，配件区＝整张画布兜底）。
  FittingZone? _zoneAt(Offset global) {
    for (final zone in kFittingZoneOrder) {
      final box = _zoneKeys[zone]?.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) continue;
      // 模型整体经 FittedBox 等比缩放：落点框的屏幕矩形必须把两个角都
      // 做 localToGlobal（只取 topLeft 再拼本地 size 会在缩放后偏大、相邻区
      // 互相重叠，把 feet 的松手误判成 lower）。
      final rect = Rect.fromPoints(
        box.localToGlobal(Offset.zero),
        box.localToGlobal(Offset(box.size.width, box.size.height)),
      );
      if (rect.contains(global)) return zone;
    }
    return null;
  }

  void _clearItemDrag() {
    if (!mounted) return;
    if (_draggingItem == null && _lastDragPointer == null) return;
    setState(() {
      _draggingItem = null;
      _lastDragPointer = null;
    });
  }

  /// 右列一件拖到模型落点：位置兼容才穿/换，不兼容直接拒绝（数据不变）。
  void _onDropItem(FittingItem item, FittingZone zone) {
    if (_busy || !mounted) return;
    _clearItemDrag();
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

  /// 右列一件拖到中列已穿件行：同槽/配件同品类替换=互换；不兼容提示不写库。
  ///
  /// 位置兼容（同大区）时按 [planFittingDrop] 自动落位：同槽替换、配件同品类
  /// 替换、配件不同品类共存；位置不兼容给 `fittingRejectionMessage`。
  void _onDropItemOnWorn(FittingItem item, OutfitPartView target) {
    if (_busy || !mounted) return;
    _clearItemDrag();
    if (ref.read(outfitLockProvider).value != null) return;
    final context = _context;
    if (context == null) return;
    final zone = fittingZoneOfSlot(target.slot);
    if (!fittingItemFitsZone(item, zone)) {
      _snack(fittingRejectionMessage(item, zone), tone: AppSnackTone.warning);
      return;
    }
    final edit = planFittingDrop(current: _view, item: item, context: context);
    if (edit == null || !edit.changed) return;
    unawaited(_applyEdit(edit));
  }

  /// 右列一件拖到中列空槽行：仅接收自动落位到该槽的件；否则按该槽 zone 拒绝。
  void _onDropItemOnSlot(FittingItem item, OutfitPartSlot slot) {
    if (_busy || !mounted) return;
    _clearItemDrag();
    if (ref.read(outfitLockProvider).value != null) return;
    final context = _context;
    if (context == null) return;
    final edit = planFittingDrop(current: _view, item: item, context: context);
    if (edit == null || !edit.changed) return;
    if (edit.slot != slot) {
      _snack(
        fittingRejectionMessage(item, fittingZoneOfSlot(slot)),
        tone: AppSnackTone.warning,
      );
      return;
    }
    unawaited(_applyEdit(edit));
  }

  // ───────────────────────────── 中列 → 右列（脱回衣柜） ─────────────────────────────

  void _setDraggingWorn(bool dragging) {
    if (!mounted || _draggingWorn == dragging) return;
    setState(() => _draggingWorn = dragging);
  }

  /// 中列已穿件拖回右列：真实件放回衣柜、内置配件直接脱下（空槽保留，可再穿）。
  void _onWornDropped(OutfitPartView part) {
    if (_busy || !mounted) return;
    if (_draggingWorn) setState(() => _draggingWorn = false);
    if (ref.read(outfitLockProvider).value != null) return;
    final context = _context;
    if (context == null) return;
    if (!fittingPartCanUnequip(part, context)) return;
    final edit = planFittingRemove(_view, part.id);
    if (!edit.changed) return;
    unawaited(_applyEdit(edit));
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
            // 「完成」按钮始终钉在底部；小屏 320×480 给三栏留足高度。
            final summaryMax =
                (constraints.maxHeight * 0.26).clamp(84.0, 190.0).toDouble();
            final width = constraints.maxWidth;
            final expanded = _rightPanel != _RightPanel.closed;
            final target = expanded ? 1.0 : 0.0;
            return Column(
              children: [
                if (_focusSlot != null || locked) _topStrip(theme, locked),
                Expanded(
                  // 右列宽度动画：闭门 60dp / 展开 40%；左列 36%→34%，中列吃掉
                  // 余量。用 Tween 同时插值三列宽度，过渡中也不溢出。
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: target),
                    duration: AppMotion.motion(context, AppMotion.base),
                    curve: AppMotion.easeInOut,
                    builder: (context, t, _) {
                      final rightW = 60 + (width * 0.40 - 60) * t;
                      final leftW =
                          width * 0.36 + (width * 0.34 - width * 0.36) * t;
                      final middleW = width - leftW - rightW;
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            width: leftW,
                            child: _leftPane(theme, locked),
                          ),
                          SizedBox(
                            width: middleW,
                            child: _middlePane(theme, scheme, locked),
                          ),
                          SizedBox(
                            width: rightW,
                            child: _rightColumn(theme, scheme, locked),
                          ),
                        ],
                      );
                    },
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
                  '已锁定，暂不能拖拽换装',
                  key: const Key('fitting-lock-hint'),
                  style: theme.textTheme.labelMedium,
                ),
              ],
            ),
        ],
      ),
    );
  }

  // ───────────────────────────── 左栏（模型 + 拎起） ─────────────────────────────

  Widget _leftPane(ThemeData theme, bool locked) {
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.xs,
        2,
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
              draggingItem: locked ? null : _draggingItem,
              focusZone: _focusSlot == null
                  ? null
                  : fittingZoneOfSlot(_focusSlot!),
              locked: locked,
              liftPartId: _selectedPartId,
              zoneKeys: _zoneKeys,
              onDropItem: _onDropItem,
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
            locked ? '已锁定：可点选查看，解锁后才能拖拽换装' : '点已穿件拎起；长按中列拖到右边衣柜可脱下',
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

  // ───────────────────────────── 中栏（已穿清单 + 空槽行） ─────────────────────────────

  /// 中列行顺序：按 `kFittingGroupOrder` + 层顺序展开 9 个槽位。
  static const List<OutfitPartSlot> _middleSlotOrder = [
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

  Widget _middlePane(ThemeData theme, ColorScheme scheme, bool locked) {
    final fittingContext = _context;
    if (fittingContext == null) return const SizedBox.shrink();
    final tokens = AppThemeTokens.of(context);
    final rows = <Widget>[];
    for (final slot in _middleSlotOrder) {
      final parts = _view.partsInSlot(slot);
      if (parts.isEmpty) {
        rows.add(_emptySlotRow(slot, locked, theme, scheme));
      } else {
        for (final part in parts) {
          rows.add(_wornRow(part, fittingContext, locked, theme, scheme));
        }
      }
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, AppSpacing.xs, 2, AppSpacing.sm),
      child: Container(
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(tokens.radii.md),
          border: Border.all(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 7, 8, 6),
              child: Row(
                children: [
                  Icon(
                    PhosphorRegular.listChecks,
                    size: 13,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '已穿清单',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Text(
                    '${_view.parts.length}',
                    key: const Key('fitting-worn-count'),
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 10,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: scheme.outlineVariant, thickness: 1),
            Expanded(
              child: ListView(
                key: const Key('fitting-middle-list'),
                padding: const EdgeInsets.fromLTRB(4, 5, 4, 8),
                children: rows,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 某件已穿件行的层标签：真实件取衣柜角色（`FittingItem.layerTag`），内置
  /// `acc-*` 或查不到时按槽位兜底。
  String _wornLayerTag(OutfitPartView part, FittingContext context) {
    if (part.slot == OutfitPartSlot.shoe) return '鞋';
    final clothing = context.clothingOf(part.id);
    if (clothing != null) return FittingItem.clothing(clothing).layerTag;
    return switch (part.slot) {
      OutfitPartSlot.head => '头饰',
      OutfitPartSlot.upperInner => '内层',
      OutfitPartSlot.upperMid => '中层',
      OutfitPartSlot.upperOuter => '外层',
      OutfitPartSlot.upperShell => '外壳',
      OutfitPartSlot.lowerOuter => '下装',
      OutfitPartSlot.lowerInner => '秋裤',
      OutfitPartSlot.accessory => '配件',
      OutfitPartSlot.shoe => '鞋',
    };
  }

  Widget _wornRow(
    OutfitPartView part,
    FittingContext fittingContext,
    bool locked,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    final selected = _selectedPartId == part.id;
    final real = fittingPartCanRemove(part, fittingContext);
    final canUnequip = fittingPartCanUnequip(part, fittingContext);
    final layerTag = _wornLayerTag(part, fittingContext);

    Widget visual({required bool withSelectedKey}) {
      final row = Container(
        key: withSelectedKey && selected
            ? Key('fitting-selected-${part.id}')
            : null,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? scheme.primaryContainer.withValues(alpha: 0.6)
              : scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              key: Key('fitting-worn-swatch-${part.id}'),
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color:
                    mannequinColorFromText(part.color) ??
                    scheme.surfaceContainerHighest,
                shape: BoxShape.circle,
                border: Border.all(color: scheme.outlineVariant),
              ),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    part.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontSize: 11.5,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    layerTag,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 9.5,
                      height: 1.2,
                      color: selected ? scheme.primary : scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (canUnequip && !locked)
              Icon(
                PhosphorRegular.dotsSixVertical,
                size: 11,
                color: scheme.onSurfaceVariant,
              ),
          ],
        ),
      );
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _toggleSelect(part),
        child: row,
      );
    }

    // 行始终是添加落点（未锁定时）；选中/拎起只影响视觉，不影响落点。
    Widget withDropTarget(Widget child) {
      if (locked) return child;
      return DragTarget<FittingItem>(
        onWillAcceptWithDetails: (_) => !_busy,
        onAcceptWithDetails: (details) =>
            _onDropItemOnWorn(details.data, part),
        builder: (context, candidates, rejected) => child,
      );
    }

    // 真实 DB 已穿件与内置 acc-* 配件都可长按拖回右列衣柜（锁定全部不可拖）。
    if (canUnequip && !locked) {
      return LongPressDraggable<OutfitPartView>(
        key: Key('fitting-worn-${part.id}'),
        data: part,
        rootOverlay: true,
        feedback: FittingDragFeedback(
          icon: PhosphorRegular.archive,
          text: real ? '${part.name} → 放回衣柜' : '${part.name} → 脱下',
        ),
        childWhenDragging: Opacity(
          opacity: 0.35,
          child: visual(withSelectedKey: false),
        ),
        onDragStarted: () => _setDraggingWorn(true),
        onDragEnd: (_) => _setDraggingWorn(false),
        child: withDropTarget(visual(withSelectedKey: true)),
      );
    }
    return KeyedSubtree(
      key: Key('fitting-worn-${part.id}'),
      child: withDropTarget(visual(withSelectedKey: true)),
    );
  }

  static String _slotLayerLabel(OutfitPartSlot slot) => switch (slot) {
    OutfitPartSlot.head => '头饰',
    OutfitPartSlot.upperInner => '内层',
    OutfitPartSlot.upperMid => '中层',
    OutfitPartSlot.upperOuter => '外层',
    OutfitPartSlot.upperShell => '外壳',
    OutfitPartSlot.lowerOuter => '下装',
    OutfitPartSlot.lowerInner => '秋裤',
    OutfitPartSlot.accessory => '配件',
    OutfitPartSlot.shoe => '鞋',
  };

  Widget _emptySlotRow(
    OutfitPartSlot slot,
    bool locked,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    final row = Container(
      margin: const EdgeInsets.only(bottom: 5),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '＋${_slotLayerLabel(slot)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 10.5,
                height: 1.2,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            '空',
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 9.5,
              height: 1.2,
              color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
    if (locked) {
      return KeyedSubtree(
        key: Key('fitting-slot-${slot.name}'),
        child: row,
      );
    }
    return DragTarget<FittingItem>(
      key: Key('fitting-slot-${slot.name}'),
      onWillAcceptWithDetails: (_) => !_busy,
      onAcceptWithDetails: (details) => _onDropItemOnSlot(details.data, slot),
      builder: (context, candidates, rejected) => row,
    );
  }

  // ───────────────────────────── 右栏（门 / 类别 / 子衣柜） ─────────────────────────────

  Widget _rightColumn(ThemeData theme, ColorScheme scheme, bool locked) {
    final tokens = AppThemeTokens.of(context);
    final fittingContext = _context;
    final content = Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(tokens.radii.md),
        border: Border.all(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: _rightContent(theme, scheme, locked),
    );
    final column = Stack(
      fit: StackFit.expand,
      children: [
        content,
        if (!locked && _draggingWorn)
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                key: const Key('fitting-wardrobe-drop-highlight'),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(tokens.radii.md),
                  border: Border.all(color: scheme.primary, width: 2),
                ),
              ),
            ),
          ),
      ],
    );
    if (locked || fittingContext == null) {
      return KeyedSubtree(key: const Key('fitting-wardrobe'), child: column);
    }
    return DragTarget<OutfitPartView>(
      key: const Key('fitting-wardrobe'),
      onWillAcceptWithDetails: (details) =>
          !_busy && fittingPartCanUnequip(details.data, fittingContext),
      onAcceptWithDetails: (details) => _onWornDropped(details.data),
      builder: (context, candidates, rejected) => column,
    );
  }

  Widget _rightContent(ThemeData theme, ColorScheme scheme, bool locked) {
    return switch (_rightPanel) {
      _RightPanel.closed => _closedStrip(theme, scheme),
      _RightPanel.categories => _categoriesPanel(theme, scheme),
      _RightPanel.group => _groupPanel(theme, scheme, locked),
    };
  }

  /// 收起态：窄条衣柜门（点击 → 类别）。
  Widget _closedStrip(ThemeData theme, ColorScheme scheme) {
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        key: const Key('fitting-wardrobe-door'),
        onTap: _openCategories,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                PhosphorRegular.coatHanger,
                size: 24,
                color: scheme.primary,
              ),
              const SizedBox(height: 5),
              Text(
                '衣柜',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10.5,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(height: 6),
              Icon(
                PhosphorRegular.caretLeft,
                size: 12,
                color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _panelHeader({
    required Widget leading,
    required Widget title,
    required Widget trailing,
    double bottom = 6,
  }) {
    return Padding(
      padding: EdgeInsets.fromLTRB(2, 4, 2, bottom),
      child: Row(
        children: [
          leading,
          Expanded(child: title),
          trailing,
        ],
      ),
    );
  }

  Widget _compactIconButton({
    required Key key,
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    Color? color,
  }) {
    return IconButton(
      key: key,
      onPressed: onTap,
      tooltip: tooltip,
      icon: Icon(icon, size: 15),
      color: color,
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      // 展开动画首帧右列只有 60dp 宽：按钮压到 24dp，保证类别/子衣柜头在
      // 任意中间宽度都不 overflow（窄屏 320 展开后也够用）。
      constraints: const BoxConstraints.tightFor(width: 24, height: 24),
      style: IconButton.styleFrom(
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }

  /// 类别态：6 个子衣柜入口。
  Widget _categoriesPanel(ThemeData theme, ColorScheme scheme) {
    return Column(
      key: const Key('fitting-wardrobe-categories'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _panelHeader(
          leading: Padding(
            padding: const EdgeInsets.only(left: 6, right: 4),
            child: Icon(
              PhosphorRegular.coatHanger,
              size: 15,
              color: scheme.primary,
            ),
          ),
          title: Text(
            '衣柜',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          trailing: _compactIconButton(
            key: const Key('fitting-wardrobe-close'),
            icon: PhosphorRegular.x,
            tooltip: '收起衣柜',
            onTap: _closeRight,
          ),
        ),
        Divider(height: 1, color: scheme.outlineVariant, thickness: 1),
        Expanded(
          child: ListView(
            key: const Key('fitting-categories-list'),
            padding: const EdgeInsets.fromLTRB(3, 6, 3, 8),
            children: [
              for (final group in kFittingGroupOrder)
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: _categoryButton(
                    group,
                    theme,
                    scheme,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _categoryButton(
    FittingGroup group,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    final active = _selectedGroup == group;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        key: Key('fitting-group-${group.name}'),
        borderRadius: BorderRadius.circular(8),
        onTap: () => _openGroup(group),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          decoration: BoxDecoration(
            color: active
                ? scheme.primaryContainer.withValues(alpha: 0.65)
                : scheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: active ? scheme.primary : scheme.outlineVariant,
              width: active ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                _groupIcon(group),
                size: 14,
                color: active ? scheme.primary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  fittingGroupLabel(group),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontSize: 11.5,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                    color: active ? scheme.primary : scheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 1),
              Icon(
                PhosphorRegular.caretRight,
                size: 9,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  static IconData _groupIcon(FittingGroup group) => switch (group) {
    FittingGroup.upperInner => PhosphorRegular.tShirt,
    FittingGroup.upperOuter => PhosphorRegular.hoodie,
    FittingGroup.lower => PhosphorRegular.pants,
    FittingGroup.shoe => PhosphorRegular.sneaker,
    FittingGroup.head => PhosphorRegular.sun,
    FittingGroup.accessory => PhosphorRegular.watch,
  };

  /// 子衣柜态：返回类别 / 标题 / 关闭 + 该类真实可穿未穿件 + 内置配件候选。
  Widget _groupPanel(ThemeData theme, ColorScheme scheme, bool locked) {
    final group = _selectedGroup ?? FittingGroup.upperInner;
    final fittingContext = _context;
    if (fittingContext == null) return const SizedBox.shrink();
    final worn = <String>{for (final p in _view.parts) p.id};
    final items = <FittingItem>[
      for (final item in fittingContext.items)
        if (item.group == group && !worn.contains(item.id)) item,
      ...fittingBuiltinAccessoryCandidates(
        group: group,
        wornIds: worn,
        context: fittingContext,
      ),
    ];
    return Column(
      key: const Key('fitting-wardrobe-panel'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _panelHeader(
          leading: _compactIconButton(
            key: const Key('fitting-wardrobe-back'),
            icon: PhosphorRegular.arrowLeft,
            tooltip: '返回衣柜类别',
            onTap: _backToCategories,
          ),
          title: Text(
            fittingGroupLabel(group),
            key: const Key('fitting-group-title'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelMedium?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          trailing: _compactIconButton(
            key: const Key('fitting-wardrobe-close'),
            icon: PhosphorRegular.x,
            tooltip: '收起衣柜',
            onTap: _closeRight,
          ),
        ),
        Divider(height: 1, color: scheme.outlineVariant, thickness: 1),
        Expanded(
          child: items.isEmpty
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Text(
                      '没有可穿的${fittingGroupLabel(group)}',
                      key: Key('fitting-group-empty-${group.name}'),
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10.5,
                        height: 1.35,
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
                )
              : ListView(
                  key: const Key('fitting-group-list'),
                  padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
                  children: [
                    for (final item in items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: _itemCard(item, locked, theme, scheme),
                      ),
                  ],
                ),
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
    final warmthText = item.isOptionalAccessory ? '不参与保暖' : '保暖 ${item.warmth}';
    final tagText = '${item.layerTag} · ${item.slotTag}';
    final card = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 7,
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
                  key: Key('fitting-item-swatch-${item.id}'),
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
                    fontSize: 12,
                    height: 1.25,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              if (!locked)
                Icon(
                  PhosphorRegular.dotsSixVertical,
                  size: 12,
                  color: scheme.onSurfaceVariant,
                ),
            ],
          ),
          const SizedBox(height: 3),
          Wrap(
            spacing: 5,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                warmthText,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 9.5,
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
                    fontSize: 9.5,
                    height: 1.2,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              Text(
                tagText,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 9.5,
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
        text: '${item.name} → 拖到模型或清单',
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
                    locked
                        ? '已锁定：解锁后才能拖拽换装'
                        : '拖放后自动保存为今日手动方案',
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
