import 'package:material_ui/material_ui.dart';

import '../design_tokens.dart';
import 'app_motion.dart';

/// Mochi 分组卡：26dp 圆角白卡（暗色 `#1C1C1E`）、**无阴影无描边**。
///
/// 正文卡片/行/按钮/分段一律无阴影；阴影白名单见 [AppShadows]。可点卡片带
/// 轻按反馈（0.985）；需要整卡语义时传 [semanticLabel]。
class MochiGroupCard extends StatelessWidget {
  const MochiGroupCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.margin = EdgeInsets.zero,
    this.onTap,
    this.color,
    this.radius,
    this.semanticLabel,
    this.clipBehavior = Clip.antiAlias,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;
  final Color? color;
  final double? radius;
  final String? semanticLabel;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final bg = color ?? tokens.mochi.card;
    final r = BorderRadius.circular(radius ?? tokens.shapes.cardRadius);
    Widget body = Material(
      color: bg,
      shape: RoundedRectangleBorder(borderRadius: r),
      clipBehavior: clipBehavior,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(
              onTap: onTap,
              child: Padding(padding: padding, child: child),
            ),
    );
    if (onTap != null) {
      body = PressScale(scale: AppMotion.cardPressScale, child: body);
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
