import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'guide_anchors.dart';
import 'guide_content.dart';

/// 引导卡片当前占用的底部高度（逻辑像素）；引导未激活时为 0。
///
/// 由引导宿主在卡片每帧布局后写入；首页 / 课表页把它加到滚动内容底部，
/// 这样内容能滚到卡片上方。否则滚到最底时内容底边仍会贴在屏幕底边，
/// 最后一张卡片（如待办步的专注卡）会被引导卡片盖住、怎么拖都看不全。
final ValueNotifier<double> guideCardBottomInset = ValueNotifier<double>(0);

/// 当前树里挂着的引导宿主数量（`QuickStartGuideHost` initState/dispose 维护）。
///
/// 宿主在树里时由它统一逐帧测量 + 卡片感知定位；不在时（单页测试 / 页面被单独
/// 嵌入）页面自己按步骤做一次基础定位（无卡片，以视口底为界）。
int _guideHostCount = 0;

bool get guideHostAttached => _guideHostCount > 0;

void attachGuideHost() => _guideHostCount++;

void detachGuideHost() {
  if (_guideHostCount > 0) _guideHostCount--;
}

/// 定位边距：目标与「卡片以上可见区」的上下边各留 12（AppSpacing.md）。
const double kGuideRevealMargin = 12;

/// 当前页给引导用的滚动目标：主滚动控制器 + 视口矩形（算「卡片以上可见区」用）。
class GuideScrollTarget {
  const GuideScrollTarget({
    required this.controller,
    required this.viewportKey,
  });

  /// 当前页主滚动控制器（首页列表 / 课表网格；未挂载滚动体时 hasClients=false）。
  final ScrollController controller;

  /// 包住主滚动体的 GlobalKey：用来量视口的屏幕矩形。
  final GlobalKey viewportKey;

  /// 视口在屏幕坐标系里的矩形；未挂载 / 未布局返回 null。
  Rect? viewportRect() {
    final ro = viewportKey.currentContext?.findRenderObject();
    if (ro is! RenderBox || !ro.attached || !ro.hasSize) return null;
    return ro.localToGlobal(Offset.zero) & ro.size;
  }
}

/// 各页面主滚动目标的注册表（同一页面任一时刻只应有一个挂载实例）。
abstract final class GuideScrollTargets {
  static final Map<GuideStepPage, GuideScrollTarget> _targets =
      <GuideStepPage, GuideScrollTarget>{};

  static void register(GuideStepPage page, GuideScrollTarget target) {
    _targets[page] = target;
  }

  static void unregister(GuideStepPage page, GuideScrollTarget target) {
    if (identical(_targets[page], target)) _targets.remove(page);
  }

  static GuideScrollTarget? of(GuideStepPage page) => _targets[page];
}

/// 给页面主滚动体登记引导滚动目标：只登记，不改布局 / 不改交互。
///
/// 包在滚动体（首页 `ListView` / 课表页 body）外面即可；[controller] 是该
/// 滚动体正在用的控制器（引导蒙层上的纵向拖动会转发给它）。
class GuideScrollArea extends StatefulWidget {
  const GuideScrollArea({
    super.key,
    required this.page,
    required this.controller,
    required this.child,
  });

  final GuideStepPage page;
  final ScrollController controller;
  final Widget child;

  @override
  State<GuideScrollArea> createState() => _GuideScrollAreaState();
}

class _GuideScrollAreaState extends State<GuideScrollArea> {
  final GlobalKey _viewportKey = GlobalKey(debugLabel: 'guide-scroll-viewport');
  GuideScrollTarget? _target;

  @override
  void initState() {
    super.initState();
    _register();
  }

  @override
  void didUpdateWidget(covariant GuideScrollArea oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.page != widget.page ||
        oldWidget.controller != widget.controller) {
      _unregister();
      _register();
    }
  }

  void _register() {
    final target = GuideScrollTarget(
      controller: widget.controller,
      viewportKey: _viewportKey,
    );
    _target = target;
    GuideScrollTargets.register(widget.page, target);
  }

  void _unregister() {
    final target = _target;
    if (target != null) GuideScrollTargets.unregister(widget.page, target);
    _target = null;
  }

  @override
  void dispose() {
    _unregister();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(key: _viewportKey, child: widget.child);
  }
}

/// 把当前步骤的高亮目标滚进「卡片以上可见区」并留边距。
///
/// - 目标 = 本步所有已挂载锚点矩形的并集；可见区 = 页面滚动视口顶部到
///   卡片实际顶边（取视口底与卡片顶的较小值）之间，上下各留 [kGuideRevealMargin]；
/// - 目标完整放得下：已经在可见区内就不动，否则把目标顶部对齐可见区顶部；
/// - 目标比可见区还高：对齐目标顶部（重点在上），余下由用户继续拖动查看；
/// - 锚点没挂全（首页懒构建）：先把列表滚到底让下方锚点挂载，下一帧重试；
/// - 返回 true = 本步已定位好（或当前页不可滚，无需再试）；false = 页面 / 锚点
///   还没就绪（如课表页正在 push 转场），调用方下一帧再试。
bool revealGuideStep({required GuideStep step, required double? cardTop}) {
  final target = GuideScrollTargets.of(step.page);
  if (target == null) return false;
  final viewport = target.viewportRect();
  if (viewport == null) return false;

  final controller = target.controller;
  final rects = <Rect>[];
  var mountedAnchors = 0;
  for (final id in step.anchors) {
    final rect = GuideAnchors.rectOf(id);
    if (rect != null) {
      rects.add(rect);
      mountedAnchors++;
    }
  }
  // 步骤的滚动参考锚点也并入目标：衣柜/设置步的锚点在 AppBar 上（固定不动），
  // 并入天气卡后「目标完整可见」会把首页带回顶部（与 R21 的重放体验一致）。
  final scrollAnchor = step.scrollAnchor;
  if (scrollAnchor != null && !step.anchors.contains(scrollAnchor)) {
    final rect = GuideAnchors.rectOf(scrollAnchor);
    if (rect != null) rects.add(rect);
  }
  // 首页列表懒构建：目标还没挂载时先滚到底，把下方锚点建出来（下一帧再量）。
  if (mountedAnchors < step.anchors.length &&
      step.page == GuideStepPage.home &&
      controller.hasClients) {
    final position = controller.position;
    if (position.pixels < position.maxScrollExtent - 0.5) {
      position.jumpTo(position.maxScrollExtent);
    }
    return false;
  }
  if (rects.isEmpty) return false;

  var union = rects.first;
  for (final rect in rects.skip(1)) {
    union = union.expandToInclude(rect);
  }

  final regionTop = viewport.top + kGuideRevealMargin;
  final viewportBottom = viewport.bottom;
  final cardLimit = cardTop == null
      ? viewportBottom
      : math.min(cardTop, viewportBottom);
  final regionBottom = cardLimit - kGuideRevealMargin;
  if (regionBottom <= regionTop) {
    // 可见区太矮（极小屏）：不动，避免乱滚；用户仍可手动拖。
    return true;
  }

  final fits = union.height <= regionBottom - regionTop + 0.01;
  final alreadyInside =
      union.top >= regionTop - 0.5 && union.bottom <= regionBottom + 0.5;
  // 放得下且已在可见区：不动；否则把目标顶部对齐可见区顶部（超高目标同样）。
  final delta = fits && alreadyInside ? 0.0 : union.top - regionTop;

  if (!controller.hasClients) return true; // 当前页没有可滚体（如空课表）
  final position = controller.position;
  if (!position.hasContentDimensions) return true;
  final newOffset = (position.pixels + delta).clamp(
    position.minScrollExtent,
    position.maxScrollExtent,
  );
  if ((newOffset - position.pixels).abs() > 0.5) {
    position.jumpTo(newOffset.toDouble());
  }
  return true;
}
