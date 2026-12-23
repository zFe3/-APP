import 'package:material_ui/material_ui.dart';

import '../design_tokens.dart';
import 'app_motion.dart';

/// 卡片层级：纸面（默认，带细描边 + 亮色极轻阴影）或太阳底（内嵌/次级块）。
enum AppCardTone {
  /// 页面上的主要纸面：白纸（亮）/ 深纸（暗）+ 细描边；亮色带极轻阴影。
  raised,

  /// 太阳底：卡片内部的次级块（提示条、统计块、分组底），无阴影无描边。
  inset,
}

/// 统一卡片：圆角/描边/阴影从主题包令牌读（默认 B：20、1px、柔影两层）；可点卡片带 0.985 按压反馈。
///
/// 替换各页裸 `Card`，保证「窗口（画布）/ 卡片（纸面）/ 内容」三层一致。
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = AppSpacing.cardPadding,
    this.margin = EdgeInsets.zero,
    this.onTap,
    this.tone = AppCardTone.raised,
    this.radius,
    this.pressScale = AppMotion.cardPressScale,
    this.color,
    this.semanticLabel,
    this.clipBehavior = Clip.antiAlias,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;
  final AppCardTone tone;
  /// 覆盖主题包的卡片圆角（默认取 `AppThemeTokens.shapes.cardRadius`）。
  final double? radius;
  final double pressScale;
  final Color? color;

  /// 给读屏用的整卡语义标签；仅在 [onTap] 有值时生效。
  final String? semanticLabel;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final tokens = AppThemeTokens.of(context);
    final radiusBorder =
        BorderRadius.circular(radius ?? tokens.shapes.cardRadius);
    final bg = color ??
        (tone == AppCardTone.inset
            ? AppColors.sunkenOf(context)
            : AppColors.cardOf(context));
    final side = tone == AppCardTone.inset
        ? BorderSide.none
        : BorderSide(color: scheme.outlineVariant, width: AppSizes.border);
    final shape = RoundedRectangleBorder(borderRadius: radiusBorder, side: side);

    Widget body = Material(
      color: bg,
      shape: shape,
      clipBehavior: clipBehavior,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
    );

    if (tone == AppCardTone.raised &&
        !isDark &&
        tokens.cardShadows.isNotEmpty) {
      body = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radiusBorder,
          boxShadow: tokens.cardShadows,
        ),
        child: body,
      );
    }
    if (onTap != null) {
      body = PressScale(scale: pressScale, child: body);
    }
    if (margin != EdgeInsets.zero) {
      body = Padding(padding: margin, child: body);
    }
    if (semanticLabel != null && onTap != null) {
      body = Semantics(button: true, label: semanticLabel, child: body);
    }
    return body;
  }
}
