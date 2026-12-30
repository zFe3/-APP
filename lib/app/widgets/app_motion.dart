import 'package:material_ui/material_ui.dart';

import '../design_tokens.dart';

/// 按压反馈：`scale(0.97)`、120ms、`easeOut`（emil：按钮/可按压元素必须响应按压）。
///
/// - 只动 `transform`（GPU），不改布局。
/// - 减弱动效（`MediaQuery.disableAnimations`）时不缩放，只保留 Material 自身的水波纹。
/// - 通过 `Listener` 监听指针按下/抬起，不拦截子组件的点击；包在按钮/卡片外层即可。
/// - 不用于 100+/天的操作（待办勾选、开关、列表滚动等，见 `docs/ui/motion-decisions.md`）。
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    this.scale = AppMotion.pressScale,
    this.enabled = true,
  });

  final Widget child;
  final double scale;
  final bool enabled;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduced(context);
    final active = widget.enabled && !reduce && _pressed;
    return Listener(
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: active ? widget.scale : 1,
        duration: AppMotion.press,
        curve: AppMotion.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// 挂载时淡入 + 上移 4px（emil：防止内容凭空出现；离开立即消失，不拖沓）。
///
/// 只用于偶发的内联提示/结果条（如「已记下」「已换成下一套推荐」），
/// 不改变布局尺寸、不阻塞交互；减弱动效时只保留 120ms 淡入、无位移。
class AppReveal extends StatelessWidget {
  const AppReveal({
    super.key,
    required this.child,
    this.duration = AppMotion.base,
    this.offsetY = AppSpacing.xs,
  });

  final Widget child;
  final Duration duration;
  final double offsetY;

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduced(context);
    final d = reduce ? AppMotion.reducedFade : duration;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: d,
      curve: AppMotion.easeOut,
      child: child,
      builder: (context, t, child) {
        final dy = reduce ? 0.0 : (1 - t) * offsetY;
        return Opacity(
          opacity: t,
          child: Transform.translate(offset: Offset(0, dy), child: child),
        );
      },
    );
  }
}

/// 状态切换的短过渡：`scale 0.96 → 1` + `opacity 0 → 1`，200ms `easeOut`。
///
/// 用 `TweenAnimationBuilder` 并以 [stateKey] 作为 Key：
/// - 状态变化（如「锁定」→「已锁定」、「刚刚好」→「偏冷」）时重新播一次入场；
/// - 子树里的 `Key`（如 `outfit-lock-status`）仍是唯一实例，不会像
///   `AnimatedSwitcher` 那样在过渡期出现同 Key 双实例；
/// - 减弱动效时只做 120ms 淡入，不缩放（仍保留透明度）。
class AppStateChange extends StatelessWidget {
  const AppStateChange({
    super.key,
    required this.stateKey,
    required this.child,
    this.duration = AppMotion.base,
  });

  final Object stateKey;
  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduced(context);
    final d = reduce ? AppMotion.reducedFade : duration;
    return TweenAnimationBuilder<double>(
      key: ValueKey<Object>(('app-state-change', stateKey)),
      tween: Tween<double>(begin: 0, end: 1),
      duration: d,
      curve: AppMotion.easeOut,
      child: child,
      builder: (context, t, child) {
        final scale = reduce
            ? 1.0
            : AppMotion.enterScale + (1 - AppMotion.enterScale) * t;
        return Opacity(
          opacity: t,
          child: Transform.scale(scale: scale, child: child),
        );
      },
    );
  }
}

/// 分组入场的交错（30–80ms 步进，emil：只装饰、绝不阻塞交互）。
///
/// 仅用于首页首屏卡片（最多 4 张）；默认 40ms 步进 + 200ms `easeOut`。
/// 减弱动效时直接显示，不位移、不延迟。100+/天的列表/操作一律不用。
class AppStagger extends StatelessWidget {
  const AppStagger({
    super.key,
    required this.index,
    required this.child,
    this.maxIndex = 3,
    this.offsetY = AppSpacing.sm,
  });

  final int index;
  final Widget child;
  final int maxIndex;
  final double offsetY;

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduced(context);
    if (reduce) return child;
    final i = index.clamp(0, maxIndex);
    final delay = AppMotion.stagger * i;
    final total = AppMotion.base + delay;
    final begin = total.inMicroseconds == 0
        ? 0.0
        : delay.inMicroseconds / total.inMicroseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: total,
      curve: Interval(begin, 1, curve: AppMotion.easeOut),
      child: child,
      builder: (context, t, child) {
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * offsetY),
            child: child,
          ),
        );
      },
    );
  }
}
