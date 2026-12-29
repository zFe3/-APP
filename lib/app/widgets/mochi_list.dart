import 'package:material_ui/material_ui.dart';

import '../design_tokens.dart';
import '../icons/unipage_icons.dart';
import 'mochi_group_card.dart';

/// Mochi 列表分组：一张 26dp 分组卡内放若干行，行间用分隔线（左内缩
/// [dividerInset]，默认 52dp = 图标块 + 间距；无图标块的行传 14）。
class MochiListSection extends StatelessWidget {
  const MochiListSection({
    super.key,
    required this.children,
    this.dividerInset = 52,
    this.margin = EdgeInsets.zero,
    this.padding = EdgeInsets.zero,
  });

  final List<Widget> children;
  final double dividerInset;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final divider = AppThemeTokens.of(context).mochi.divider;
    return MochiGroupCard(
      margin: margin,
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                indent: dividerInset,
                color: divider,
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Mochi 列表行：行高 ≥ 52dp、左右 14、图标块 28 + 间距 10、标题 13.5/600、
/// 副文 11/400、尾部可选值/开关/chevron；可点整行，禁用态明确降透明 + 语义。
class MochiListRow extends StatelessWidget {
  const MochiListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.enabled = true,
    this.showChevron = false,
    this.minHeight = AppSizes.rowMinHeight,
    this.padding = const EdgeInsets.fromLTRB(14, 8, 14, 8),
    this.titleKey,
    this.subtitleKey,
    this.trailingKey,
    this.semanticLabel,
    this.titleStyle,
    this.subtitleStyle,
    this.chevronColor,
  });

  final String title;
  final String? subtitle;

  /// 行前图标块（通常 `MochiIconBlock`）；无图标块时标题从 14 起。
  final Widget? leading;

  /// 行尾控件（值文本 / 开关 / 按钮等）。
  final Widget? trailing;

  final VoidCallback? onTap;
  final bool enabled;
  final bool showChevron;
  final double minHeight;
  final EdgeInsetsGeometry padding;
  final Key? titleKey;
  final Key? subtitleKey;

  /// 挂在尾部内容外层（如值文本）上的 Key；用于测试定位值。
  final Key? trailingKey;
  final String? semanticLabel;
  final TextStyle? titleStyle;
  final TextStyle? subtitleStyle;
  final Color? chevronColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppThemeTokens.of(context);
    final mochi = tokens.mochi;
    final content = ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Padding(
        padding: padding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (leading != null) ...[
              leading!,
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    key: titleKey,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: titleStyle ??
                        theme.textTheme.titleSmall?.copyWith(
                          color: mochi.ink,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  if (subtitle != null && subtitle!.trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Text(
                        subtitle!,
                        key: subtitleKey,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: subtitleStyle ??
                            theme.textTheme.bodySmall?.copyWith(
                              color: mochi.ink2,
                            ),
                      ),
                    ),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              KeyedSubtree(
                key: trailingKey,
                child: DefaultTextStyle.merge(
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: mochi.ink2,
                    fontWeight: FontWeight.w500,
                  ),
                  child: trailing!,
                ),
              ),
            ],
            if (showChevron) ...[
              const SizedBox(width: 2),
              Icon(
                UnipageIcons.chevronRight,
                size: 15,
                color: chevronColor ?? mochi.ink3,
              ),
            ],
          ],
        ),
      ),
    );

    Widget row = content;
    if (onTap != null) {
      row = InkWell(onTap: enabled ? onTap : null, child: content);
    }
    if (!enabled) row = Opacity(opacity: 0.45, child: row);
    if (semanticLabel != null || onTap != null) {
      row = Semantics(
        button: onTap != null,
        enabled: enabled,
        label: semanticLabel ?? title,
        child: row,
      );
    }
    return row;
  }
}
