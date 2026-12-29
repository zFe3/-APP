import 'package:material_ui/material_ui.dart';

import '../design_tokens.dart';
import 'app_motion.dart';

/// 卡片层级：纸面（Mochi 26dp 分组卡，无阴影无描边）或太阳底（卡内二级块，
/// `--card-2`：亮 `#F7F8FB` / 暗 `#2C2C2E`，16dp 圆角，无阴影无描边）。
enum AppCardTone {
  /// 页面上的主要纸面：卡底（亮白 / 暗 `#1C1C1E`）+ 26dp 圆角。
  raised,

  /// 卡内二级块：`--card-2`（亮 `#F7F8FB` / 暗 `#2C2C2E`），无阴影无描边。
  inset,
}

/// 兼容旧 API 的统一卡片；新代码可直接用 `MochiGroupCard`。
///
/// Mochi 口径：正文卡片无阴影无描边；圆角从主题包令牌读（默认 26）。
/// 可点卡片带 0.985 按压反馈。
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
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
    final tokens = AppThemeTokens.of(context);
    final mochi = tokens.mochi;
    final defaultRadius = tone == AppCardTone.inset
        ? AppRadius.innerOf(tokens.shapes.cardRadius, 10) // 26 − 10 = 16
        : tokens.shapes.cardRadius;
    final radiusBorder = BorderRadius.circular(radius ?? defaultRadius);
    final bg = color ?? (tone == AppCardTone.inset ? mochi.card2 : mochi.card);
    final shape = RoundedRectangleBorder(borderRadius: radiusBorder);

    Widget body = Material(
      color: bg,
      shape: shape,
      clipBehavior: clipBehavior,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
    );

    // Mochi：正文卡片无阴影、无描边（tokens.cardShadows 为空列表时自动不投影）。
    if (tone == AppCardTone.raised && tokens.cardShadows.isNotEmpty) {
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
