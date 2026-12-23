import 'package:material_ui/material_ui.dart';

import '../../app/design_tokens.dart';
import '../../app/widgets/app_motion.dart';
import 'guide_content.dart';

/// 新手引导蒙层：全屏半透明遮罩 + 目标锚点镂空高亮 + 底部固定分步卡片。
///
/// 只负责画和回调；步骤状态由 [GuideController] 管，锚点矩形由宿主
/// `QuickStartGuideHost` 量好后通过 [holes] 传进来（坐标为屏幕逻辑像素）。
/// 遮罩阻断下层**点击**（只有卡片里的按钮可点，且不依赖 Navigator 路由）；
/// 遮罩上的**纵向拖动**不吞掉：经 [onScrollBy] 转发给当前页的主滚动体，
/// 引导期间页面仍可上下滑动（R21 补丁 W1）。
class QuickStartGuideOverlay extends StatelessWidget {
  const QuickStartGuideOverlay({
    super.key,
    required this.stepIndex,
    required this.holes,
    required this.onSkip,
    required this.onPrev,
    required this.onNext,
    this.onScrollBy,
    this.cardKey,
  });

  /// 当前步骤下标（0 起）；越界时收敛到首/末步，避免脏状态崩。
  final int stepIndex;

  /// 要高亮镂空的目标矩形（屏幕坐标）；空 = 只画整屏遮罩。
  final List<Rect> holes;

  final VoidCallback onSkip;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  /// 蒙层上竖直拖动的转发回调：参数是手指位移（逻辑像素，向上为负）。
  /// 宿主据此滚动当前页；不传时蒙层只拦点击、拖动无效。
  final ValueChanged<double>? onScrollBy;

  /// 量卡片实际顶边 / 高度用的 Key（宿主据此避让底部卡片，见 W3）。
  final GlobalKey? cardKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = AppThemeTokens.of(context);
    final index = stepIndex.clamp(0, kGuideSteps.length - 1);
    final step = kGuideSteps[index];
    final isFirst = index == 0;
    final isLast = index == kGuideSteps.length - 1;
    final screenHeight = MediaQuery.sizeOf(context).height;

    return Material(
      key: const Key('quick-start-guide'),
      type: MaterialType.transparency,
      // 入场只做一次短淡入（200ms；系统「移除动画」时按 AppMotion.reducedFade
      // 缩到 120ms），不做循环/位移动画 → 不会拖住 pumpAndSettle。
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: 1),
        duration: AppMotion.fade(context, AppMotion.base),
        curve: AppMotion.easeOut,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 1) 遮罩 + 镂空：吞掉整屏点击（下层页面不可操作），但把纵向拖动
            //    转给当前页滚动体（不再用 AbsorbPointer 把拖动手势也吞掉）。
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                // 点遮罩 = 什么都不做（只拦下层点击）；纵向拖动转发给当前页。
                onTap: () {},
                onVerticalDragUpdate: (details) {
                  final dy = details.primaryDelta;
                  if (dy != null) onScrollBy?.call(dy);
                },
                child: _AnimatedSpotlight(
                  holes: holes,
                  barrierColor: Colors.black.withValues(alpha: 0.64),
                  strokeColor: scheme.primary,
                  holeRadius: tokens.radii.lg,
                ),
              ),
            ),
            // 2) 底部卡片：放在遮罩之后（更上层），按钮可点。
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: ConstrainedBox(
                key: cardKey,
                // 小屏 / 大字号时卡片最多占约 2/3 屏，正文区内部滚动，按钮始终可见。
                constraints: BoxConstraints(maxHeight: screenHeight * 0.68),
                // 卡片自身只拦点击/拖动，不让空白处穿透到下面的页面（拖动改由
                // 卡片正文区滚自己的内容；按钮照常可点）。
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {},
                  onVerticalDragUpdate: (_) {},
                  child: Material(
                    key: const Key('guide-card'),
                    color: tokens.scheme.surfaceContainerLowest,
                    surfaceTintColor: Colors.transparent,
                    elevation: 10,
                    shadowColor: Colors.black.withValues(alpha: 0.4),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(tokens.radii.sheet),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    // 步骤切换：新内容 200ms 淡入 + 轻微上移（AppReveal；减弱动效
                    // 只剩 120ms 淡入、无位移）。旧内容不保留第二份 → 不会出现同 Key
                    // 双实例；离开直接切换（比进入更快，不拖住状态机/测试）。
                    child: AppReveal(
                      key: ValueKey('guide-card-enter-$index'),
                      child: SafeArea(
                        top: false,
                        child: Padding(
                        // B 换肤适配：上下内边距 lg→md、两处组间距 md→sm、正文行高
                        // 1.55→1.45，抵消字号 14→15 的增高，保持 R21 矮屏（320×480）
                        // 「空态入口可滚到卡片上方且不被滚出屏幕」的几何余量。
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.xl,
                          AppSpacing.md,
                          AppSpacing.xl,
                          AppSpacing.md,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                AppReveal(
                                  key: ValueKey('guide-progress-enter-$index'),
                                  duration: AppMotion.fast,
                                  offsetY: 2,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.md,
                                      vertical: AppSpacing.xs,
                                    ),
                                    decoration: BoxDecoration(
                                      color: scheme.primaryContainer,
                                      borderRadius:
                                          BorderRadius.circular(tokens.radii.pill),
                                    ),
                                    child: Text(
                                      guideProgressLabel(index),
                                      key: const Key('guide-progress'),
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            color: scheme.onPrimaryContainer,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            // 正文区可滚动：小屏 / 长文案时不会顶掉按钮，也不会 overflow。
                            Flexible(
                              child: SingleChildScrollView(
                                key: const Key('guide-scroll'),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      step.title,
                                      key: const Key('guide-title'),
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: scheme.onSurface,
                                          ),
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    Text(
                                      step.body,
                                      key: const Key('guide-body'),
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                            height: 1.45,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              children: [
                                PressScale(
                                  child: TextButton(
                                    key: const Key('guide-skip'),
                                    onPressed: onSkip,
                                    child: const Text('跳过'),
                                  ),
                                ),
                                const Spacer(),
                                PressScale(
                                  child: TextButton(
                                    key: const Key('guide-prev'),
                                    // 首步禁用但仍显示（保持按钮位置稳定）。
                                    onPressed: isFirst ? null : onPrev,
                                    child: const Text('上一步'),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                PressScale(
                                  child: FilledButton(
                                    key: const Key('guide-next'),
                                    onPressed: onNext,
                                    child: Text(isLast ? '完成' : '下一步'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        builder: (context, t, child) => Opacity(opacity: t, child: child),
      ),
    );
  }
}

/// 高亮洞过渡：同数量（如滚动/换锚点）时 ~200ms 矩形插值；数量变化/空/减弱动效
/// 直接切换（保持 R21「单帧测量即最新洞」的断言与滚动手感）。
///
/// - 用 `AnimationController`（非循环）：滚动中每次 holes 更新从当前显示值续到新值；
///   滚动停止后 200ms 内收敛；结束后不再排帧（空闲可 `pumpAndSettle`）。
/// - 减弱动效（`MediaQuery.disableAnimations`）不插值，洞直接到位。
class _AnimatedSpotlight extends StatefulWidget {
  const _AnimatedSpotlight({
    required this.holes,
    required this.barrierColor,
    required this.strokeColor,
    required this.holeRadius,
  });

  final List<Rect> holes;
  final Color barrierColor;
  final Color strokeColor;
  final double holeRadius;

  @override
  State<_AnimatedSpotlight> createState() => _AnimatedSpotlightState();
}

class _AnimatedSpotlightState extends State<_AnimatedSpotlight>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.base,
  );

  late List<Rect> _from;
  late List<Rect> _to;
  bool _animating = false;
  bool _reduced = false;

  @override
  void initState() {
    super.initState();
    _from = List<Rect>.of(widget.holes);
    _to = List<Rect>.of(widget.holes);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = AppMotion.reduced(context);
  }

  @override
  void didUpdateWidget(covariant _AnimatedSpotlight oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_sameRects(oldWidget.holes, widget.holes)) return;
    final canAnimate = !_reduced &&
        oldWidget.holes.isNotEmpty &&
        widget.holes.isNotEmpty &&
        oldWidget.holes.length == widget.holes.length;
    _controller.stop();
    if (!canAnimate) {
      // 首帧/多洞↔单洞/空列表/减弱动效：直接到位（R21 单帧断言仍成立）。
      _from = List<Rect>.of(widget.holes);
      _to = List<Rect>.of(widget.holes);
      _animating = false;
      return;
    }
    _from = _displayedHoles();
    _to = List<Rect>.of(widget.holes);
    _animating = true;
    _controller.forward(from: 0);
  }

  List<Rect> _displayedHoles() {
    if (!_animating) return _to;
    final t = AppMotion.easeOut.transform(_controller.value);
    return <Rect>[
      for (var i = 0; i < _to.length; i++) Rect.lerp(_from[i], _to[i], t)!,
    ];
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return CustomPaint(
          key: const Key('guide-spotlight'),
          painter: GuideSpotlightPainter(
            holes: _displayedHoles(),
            barrierColor: widget.barrierColor,
            strokeColor: widget.strokeColor,
            holeRadius: widget.holeRadius,
          ),
        );
      },
    );
  }
}

/// 引导蒙层画笔：整屏半透明遮罩，按 [holes] 挖出圆角洞并描边。
///
/// 用 `Path.combine(difference)` 挖洞；多个锚点 = 多个洞；[holes] 为空时
/// 退化为整屏遮罩（锚点还没量到/当前页面没有锚点也能正常显示卡片）。
class GuideSpotlightPainter extends CustomPainter {
  const GuideSpotlightPainter({
    required this.holes,
    required this.barrierColor,
    required this.strokeColor,
    this.holeRadius = AppRadius.lg,
  });

  final List<Rect> holes;
  final Color barrierColor;
  final Color strokeColor;
  final double holeRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final screen = Offset.zero & size;
    var overlay = Path()..addRect(screen);
    if (holes.isNotEmpty) {
      final cutouts = Path();
      for (final hole in holes) {
        cutouts.addRRect(
          RRect.fromRectAndRadius(hole, Radius.circular(holeRadius)),
        );
      }
      overlay = Path.combine(PathOperation.difference, overlay, cutouts);
    }
    canvas.drawPath(overlay, Paint()..color = barrierColor);

    if (holes.isNotEmpty) {
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = strokeColor;
      for (final hole in holes) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(hole, Radius.circular(holeRadius)),
          stroke,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant GuideSpotlightPainter oldDelegate) {
    return oldDelegate.barrierColor != barrierColor ||
        oldDelegate.strokeColor != strokeColor ||
        oldDelegate.holeRadius != holeRadius ||
        !_sameRects(oldDelegate.holes, holes);
  }
}

bool _sameRects(List<Rect> a, List<Rect> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
