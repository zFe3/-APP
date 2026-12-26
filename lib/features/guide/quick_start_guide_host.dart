import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/constants/guide_versions.dart';
import '../../data/db/app_database.dart';
import '../timetable/timetable_page.dart';
import 'guide_anchors.dart';
import 'guide_content.dart';
import 'guide_controller.dart';
import 'guide_reveal.dart';
import 'quick_start_guide_overlay.dart';

/// 新手引导宿主：挂在 `MaterialApp.builder` 里、盖在 Navigator 之上。
///
/// 职责：
/// 1. **首启自动弹**：档案加载完成且 `guide_version < kCurrentGuideVersion`
///    时自动 `startFirstRun()`（本次运行只处理一次；加载中 / 无档案不处理，
///    等首启完成 invalidate `profileProvider` 后再触发）。
/// 2. **路由联动**：课表步（第 3 步）自动 push `TimetablePage`；离开课表步
///    或引导结束 / 从设置·帮助中心重放时 `popUntil(isFirst)` 回首页。
/// 3. **逐帧测量**（R21 补丁 W2）：引导激活期间挂一个 persistent frame
///    callback，每帧结束后按当前步骤重测锚点（含滚动、异步加载、转场），
///    矩形变了才 setState；变化后补一帧确认稳定。引导关闭即摘掉，空闲时
///    不排帧，不会拖住 `pumpAndSettle`；不再有「稳定就停、之后失效」的
///    30 帧上限。
/// 4. **目标完整可见**（W3）：锚点稳定后按卡片实际顶边把目标滚进「卡片
///    以上可见区」（见 [revealGuideStep]）；页面底部预留卡片高度，余下内容
///    可继续拖动看全。
/// 5. **遮挡与滚动**（W1）：蒙层只拦点击；蒙层上的纵向拖动经 [onScrollBy]
///    转发给当前页主滚动体（见 [GuideScrollTargets]）。
/// 6. **系统返回键**（W4）：引导激活期间 `didPopRoute` 吞掉返回（不 pop
///    首页）；课表步的课表路由用 `PopScope(canPop: false)` 挡住 `maybePop`
///    （不 pop 课表、不退化整屏遮罩）；跳过 / 完成 / 下一步离开后恢复。
class QuickStartGuideHost extends ConsumerStatefulWidget {
  const QuickStartGuideHost({
    super.key,
    required this.navigatorKey,
    required this.child,
  });

  /// `MaterialApp.navigatorKey`：宿主通过它 push/pop 课表页与回首页。
  final GlobalKey<NavigatorState> navigatorKey;

  /// `MaterialApp.builder` 的 child（Navigator）。
  final Widget child;

  @override
  ConsumerState<QuickStartGuideHost> createState() =>
      _QuickStartGuideHostState();
}

class _QuickStartGuideHostState extends ConsumerState<QuickStartGuideHost>
    with WidgetsBindingObserver {
  /// 首启自动弹本次运行只处理一次。
  bool _autoHandled = false;

  /// 是否由引导宿主推入了课表页（离开课表步 / 引导结束时负责 pop 回首页）。
  bool _timetablePushed = false;

  /// 步骤/会话变化后的路由同步每帧只排一次。
  bool _syncScheduled = false;

  /// 上一次已同步的会话键（`stepIndex:replay`；null = 无引导）。
  String? _syncKey;

  /// 当前步骤量到的锚点矩形（id → 屏幕矩形）；未量到的不画洞。
  Map<String, Rect> _anchorRects = <String, Rect>{};

  /// 上一帧各锚点的有序矩形（含 null），用于判断「锚点是否已稳定」。
  List<Rect?>? _lastOrderedAnchors;

  /// 已经把定位（W3）做完的步骤键；null / 旧值 = 本步还没定位。
  String? _revealKey;

  /// 量卡片实际顶边 / 高度用的 Key（卡片在 overlay 里）。
  final GlobalKey _cardKey = GlobalKey(debugLabel: 'guide-card-measure');

  /// 是否正在逐帧测量（引导激活 = true；关闭后回调直接返回，不做任何事）。
  ///
  /// `SchedulerBinding` 没有移除 persistent 回调的接口，所以回调只在
  /// initState 挂一次、由该开关控制启停；它不会自己排帧，空闲时不产生帧。
  bool _measuring = false;
  late final FrameCallback _frameHook = _onGuideFrame;

  // ---------------------------------------------------------------------------
  // 生命周期 / 系统返回键（W4）
  // ---------------------------------------------------------------------------

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SchedulerBinding.instance.addPersistentFrameCallback(_frameHook);
    attachGuideHost();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _measuring = false;
    _setCardInset(0);
    detachGuideHost();
    super.dispose();
  }

  /// 引导激活期间吞掉系统返回：不 pop 当前页。
  ///
  /// 首页是首个路由，`WidgetsApp` 的 `maybePop` 返回 false 后才轮到本宿主；
  /// 课表步的课表路由由 push 时的 `PopScope(canPop: false)` 直接挡住
  /// `maybePop`（见 [_syncRoute]），不会先被 `WidgetsApp` pop 掉。
  @override
  Future<bool> didPopRoute() async {
    if (!mounted) return false;
    return ref.read(guideControllerProvider) != null;
  }

  // ---------------------------------------------------------------------------
  // 首启自动弹
  // ---------------------------------------------------------------------------

  void _maybeAutoStart(AsyncValue<UserProfile?> profile) {
    if (_autoHandled) return;
    // 加载中 / 出错 / 还没有档案：不动，等 onboarding 完成 invalidate 后再说。
    final data = profile.asData?.value;
    if (data == null) return;
    _autoHandled = true;
    if (data.guideVersion >= kCurrentGuideVersion) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final controller = ref.read(guideControllerProvider.notifier);
      // 期间若已通过设置/帮助中心打开重放（或已在引导中），不要顶掉它。
      if (!controller.isActive) controller.startFirstRun();
    });
  }

  // ---------------------------------------------------------------------------
  // 步骤变化 → 路由同步
  // ---------------------------------------------------------------------------

  void _scheduleSync() {
    if (_syncScheduled) return;
    _syncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncScheduled = false;
      if (!mounted) return;
      final session = ref.read(guideControllerProvider);
      final key = session == null
          ? null
          : '${session.stepIndex}:${session.replay}';
      if (key != _syncKey) {
        _syncKey = key;
      }
      _syncRoute();
    });
  }

  /// 让路由栈与当前引导步骤一致：课表步 push 课表；其余情况回首页。
  void _syncRoute() {
    final nav = widget.navigatorKey.currentState;
    if (nav == null) return;
    final session = ref.read(guideControllerProvider);
    if (session == null) {
      // 引导结束（完成/跳过）：回首页（例如在课表步结束，或重放时从设置/帮助页开始）。
      if (_timetablePushed || nav.canPop()) {
        nav.popUntil((route) => route.isFirst);
      }
      _timetablePushed = false;
      return;
    }
    final step =
        kGuideSteps[session.stepIndex.clamp(0, kGuideSteps.length - 1)];
    if (step.page == GuideStepPage.timetable) {
      if (!_timetablePushed) {
        _timetablePushed = true;
        unawaited(
          nav.push(
            MaterialPageRoute<void>(
              // 引导期间系统返回不 pop 课表（W4）：PopScope 让 maybePop 走
              // doNotPop 并消费掉；引导结束 / 离开课表步由宿主 popUntil 回首页。
              builder: (_) =>
                  const PopScope(canPop: false, child: TimetablePage()),
            ),
          ),
        );
      }
      return;
    }
    // 首页步骤：从课表步回来、或从设置/帮助中心重放（路由栈里还有别的页）→ 回首页。
    if (_timetablePushed || nav.canPop()) {
      nav.popUntil((route) => route.isFirst);
    }
    _timetablePushed = false;
  }

  // ---------------------------------------------------------------------------
  // 逐帧测量 + 定位（W2 / W3）
  // ---------------------------------------------------------------------------

  /// 只在本帧锚点刚变、还没定位完时补一帧确认稳定；空闲时不排帧。
  void _scheduleMeasureFrame() {
    if (!_measuring) return;
    SchedulerBinding.instance.scheduleFrame();
  }

  void _onGuideFrame(Duration _) {
    if (!mounted || !_measuring) return;
    final session = ref.read(guideControllerProvider);
    if (session == null) {
      // 引导关闭：摘掉逐帧测量并清掉残留（页面底部留白归零）。
      _measuring = false;
      _resetGuideGeometry();
      return;
    }
    _tick(session);
  }

  void _tick(GuideSession session) {
    final step =
        kGuideSteps[session.stepIndex.clamp(0, kGuideSteps.length - 1)];
    final measured = <String, Rect>{};
    final ordered = <Rect?>[];
    for (final id in step.anchors) {
      final rect = GuideAnchors.rectOf(id);
      ordered.add(rect);
      if (rect != null) measured[id] = rect;
    }
    // 矩形变了才 setState；连续滚动 / 转场时逐帧跟随。
    // R26 W2：persistent frame callback 里 setState 不会自己排帧（
    // ensureVisualUpdate 在该阶段不排帧），而本回调又在 drawFrame 之后跑；
    // 不补一帧的话，转场最后一帧 / 滚动停止最后一帧量到的新矩形会停在
    // 上一帧（高亮洞落后锚点一帧）。这里只在矩形真的变了时补一帧确认；
    // 下一帧矩形不变即不再排帧（空闲不排帧、pumpAndSettle 可结束）。
    if (!_sameRectMaps(_anchorRects, measured)) {
      setState(() => _anchorRects = measured);
      _scheduleMeasureFrame();
    }

    // 卡片实际高度 → 页面底部留白（内容滚到卡片上方，余下的才看得到）。
    final card = _cardBox();
    if (card != null) _setCardInset(card.size.height);

    final unchanged =
        _lastOrderedAnchors != null &&
        _sameNullableRects(_lastOrderedAnchors!, ordered);
    _lastOrderedAnchors = ordered;

    final key = '${session.stepIndex}:${session.replay}';
    if (key == _revealKey) return;
    if (!unchanged) {
      // 本帧锚点刚变（转场 / 滚动 / 懒加载中）：再要一帧确认稳定，避免拿
      // 转场中途的坐标去滚页面。
      _scheduleMeasureFrame();
      return;
    }
    // 锚点已稳定：按卡片实际顶边把目标滚进「卡片以上可见区」。
    if (revealGuideStep(step: step, cardTop: _guideCardTop())) {
      _revealKey = key;
    } else {
      // 页面 / 锚点还没就绪（如课表页正在 push）：下一帧再试。
      _scheduleMeasureFrame();
    }
  }

  void _resetGuideGeometry() {
    _lastOrderedAnchors = null;
    _revealKey = null;
    _setCardInset(0);
    if (_anchorRects.isNotEmpty) {
      setState(() => _anchorRects = <String, Rect>{});
    }
  }

  RenderBox? _cardBox() {
    final ro = _cardKey.currentContext?.findRenderObject();
    if (ro is! RenderBox || !ro.attached || !ro.hasSize) return null;
    return ro;
  }

  double? _guideCardTop() => _cardBox()?.localToGlobal(Offset.zero).dy;

  void _setCardInset(double value) {
    if ((guideCardBottomInset.value - value).abs() <= 0.5) return;
    guideCardBottomInset.value = value;
  }

  /// 蒙层上的竖直拖动 → 当前步骤所在页的主滚动体（W1）。
  void _scrollGuidePage(double fingerDelta) {
    final session = ref.read(guideControllerProvider);
    if (session == null) return;
    final step =
        kGuideSteps[session.stepIndex.clamp(0, kGuideSteps.length - 1)];
    final controller = GuideScrollTargets.of(step.page)?.controller;
    if (controller == null || !controller.hasClients) return;
    final position = controller.position;
    if (!position.hasContentDimensions) return;
    // 手指上移（负）= 内容上移 = 滚动偏移增加。
    final next = (position.pixels - fingerDelta).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((next - position.pixels).abs() > 0.01) {
      position.jumpTo(next.toDouble());
    }
  }

  // ---------------------------------------------------------------------------
  // build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    _maybeAutoStart(profile);

    // 状态机变化（开始/上一步/下一步/跳过/完成/重放）→ 路由同步。
    ref.listen<GuideSession?>(guideControllerProvider, (prev, next) {
      if (prev == next) return;
      _scheduleSync();
    });

    final session = ref.watch(guideControllerProvider);
    final key = session == null
        ? null
        : '${session.stepIndex}:${session.replay}';
    if (key != _syncKey && !_syncScheduled) {
      // 宿主重建时若引导已在进行（例如宿主晚于会话挂载）：补一次同步。
      _scheduleSync();
    }
    if (session != null && !_measuring) {
      // 引导刚激活：逐帧回调早已挂上（本帧结束后就会跑），这里只开开关。
      _measuring = true;
    }

    final step = session == null
        ? null
        : kGuideSteps[session.stepIndex.clamp(0, kGuideSteps.length - 1)];
    final holes = <Rect>[
      if (step != null)
        for (final id in step.anchors)
          if (_anchorRects[id] != null) _anchorRects[id]!,
    ];

    return Stack(
      fit: StackFit.expand,
      children: [
        // 整个 Navigator 在引导层之下；引导期间遮罩阻断下层点击。
        widget.child,
        if (session != null)
          QuickStartGuideOverlay(
            stepIndex: session.stepIndex,
            holes: holes,
            cardKey: _cardKey,
            onScrollBy: _scrollGuidePage,
            onSkip: () {
              unawaited(ref.read(guideControllerProvider.notifier).skip());
            },
            onPrev: () => ref.read(guideControllerProvider.notifier).prev(),
            onNext: () => ref.read(guideControllerProvider.notifier).next(),
          ),
      ],
    );
  }
}

bool _sameNullableRects(List<Rect?> a, List<Rect?> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _sameRectMaps(Map<String, Rect> a, Map<String, Rect> b) {
  if (a.length != b.length) return false;
  for (final entry in a.entries) {
    if (b[entry.key] != entry.value) return false;
  }
  return true;
}
