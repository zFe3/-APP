import 'package:material_ui/material_ui.dart';

import '../../app/design_tokens.dart';
import 'guide_content.dart';

/// 新手引导蒙层：全屏半透明遮罩 + 目标锚点镂空高亮 + 底部固定分步卡片。
///
/// 只负责画和回调；步骤状态由 [GuideController] 管，锚点矩形由宿主
/// `QuickStartGuideHost` 量好后通过 [holes] 传进来（坐标为屏幕逻辑像素）。
/// 遮罩本身阻断下层点击：只有卡片里的按钮可点，且不依赖 Navigator 路由。
class QuickStartGuideOverlay extends StatelessWidget {
  const QuickStartGuideOverlay({
    super.key,
    required this.stepIndex,
    required this.holes,
    required this.onSkip,
    required this.onPrev,
    required this.onNext,
  });

  /// 当前步骤下标（0 起）；越界时收敛到首/末步，避免脏状态崩。
  final int stepIndex;

  /// 要高亮镂空的目标矩形（屏幕坐标）；空 = 只画整屏遮罩。
  final List<Rect> holes;

  final VoidCallback onSkip;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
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
            // 1) 遮罩 + 镂空：AbsorbPointer 吞掉整屏点击，下层页面不可操作。
            Positioned.fill(
              child: AbsorbPointer(
                absorbing: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {},
                  child: CustomPaint(
                    key: const Key('guide-spotlight'),
                    painter: GuideSpotlightPainter(
                      holes: holes,
                      barrierColor: Colors.black.withValues(alpha: 0.64),
                      strokeColor: scheme.primary,
                    ),
                  ),
                ),
              ),
            ),
            // 2) 底部卡片：放在遮罩之后（更上层），按钮可点。
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: ConstrainedBox(
                // 小屏 / 大字号时卡片最多占约 2/3 屏，正文区内部滚动，按钮始终可见。
                constraints: BoxConstraints(maxHeight: screenHeight * 0.68),
                child: Material(
                  key: const Key('guide-card'),
                  color: AppColors.cardOf(context),
                  surfaceTintColor: Colors.transparent,
                  elevation: 10,
                  shadowColor: Colors.black.withValues(alpha: 0.4),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.sheetTop,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.xl,
                        AppSpacing.lg,
                        AppSpacing.xl,
                        AppSpacing.lg,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.xs,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.primaryContainer,
                                  borderRadius: AppRadius.pillAll,
                                ),
                                child: Text(
                                  guideProgressLabel(index),
                                  key: const Key('guide-progress'),
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: scheme.onPrimaryContainer,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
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
                                          height: 1.55,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            children: [
                              TextButton(
                                key: const Key('guide-skip'),
                                onPressed: onSkip,
                                child: const Text('跳过'),
                              ),
                              const Spacer(),
                              TextButton(
                                key: const Key('guide-prev'),
                                // 首步禁用但仍显示（保持按钮位置稳定）。
                                onPressed: isFirst ? null : onPrev,
                                child: const Text('上一步'),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              FilledButton(
                                key: const Key('guide-next'),
                                onPressed: onNext,
                                child: Text(isLast ? '完成' : '下一步'),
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
          ],
        ),
        builder: (context, t, child) => Opacity(opacity: t, child: child),
      ),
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
  });

  final List<Rect> holes;
  final Color barrierColor;
  final Color strokeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final screen = Offset.zero & size;
    var overlay = Path()..addRect(screen);
    if (holes.isNotEmpty) {
      final cutouts = Path();
      for (final hole in holes) {
        cutouts.addRRect(
          RRect.fromRectAndRadius(hole, const Radius.circular(AppRadius.lg)),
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
          RRect.fromRectAndRadius(hole, const Radius.circular(AppRadius.lg)),
          stroke,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant GuideSpotlightPainter oldDelegate) {
    return oldDelegate.barrierColor != barrierColor ||
        oldDelegate.strokeColor != strokeColor ||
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
