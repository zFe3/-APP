import 'package:material_ui/material_ui.dart';

import '../design_tokens.dart';

/// 分区/卡片标题（Mochi）：标题 13.5/600 + 可选副标题 11/400 + 可选尾部操作；
/// 可带前置图标。首页卡片头、设置分组头、二级页分组头统一用它。
///
/// `padding` 默认只留底部 8dp；分组标题（设置/待办）通常传
/// `EdgeInsets.only(top: 20, bottom: 8)`。`trailing` 由调用方构造（文本按钮、
/// 分段、数量等），本组件不改其样式。
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.padding = const EdgeInsets.only(bottom: AppSpacing.sm),
    this.titleKey,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;
  final Key? titleKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppThemeTokens.of(context);
    final mochi = tokens.mochi;
    final titleStyle = theme.textTheme.titleSmall?.copyWith(
      fontSize: tokens.typeScale.sectionTitle,
      fontWeight: FontWeight.w600,
      color: mochi.ink,
      letterSpacing: 0.1,
    );
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: AppSpacing.sm),
          ],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  key: titleKey,
                  style: titleStyle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null && subtitle!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      subtitle!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        color: mochi.ink2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpacing.sm),
            trailing!,
          ],
        ],
      ),
    );
  }
}
