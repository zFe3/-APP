import 'package:material_ui/material_ui.dart';

import '../design_tokens.dart';
import '../icons/unipage_icons.dart';

/// 统一空态 / 错误态（Mochi）：软色图标块（56dp，compact 44dp；圆角 16/12）
/// + 标题 15/600 + 说明 11/400 + 可选「下一步」提示（主色，带 chevron）+ 动作。
///
/// 二级页整页空态用 `compact: false`；卡片内/小区域用 `compact: true`。
/// 文案与 Key 由调用方给，组件本身不写死任何业务文案。
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.actionKey,
    this.actionIcon,
    this.actions,
    this.nextHint,
    this.compact = false,
    this.padding,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Key? actionKey;
  final IconData? actionIcon;

  /// 多动作形态（主 Filled → 次 Outlined → 文本，按顺序传入按钮）；给了它就不再用
  /// [actionLabel]/[onAction]。
  final List<Widget>? actions;

  /// 可选「下一步」提示：渲染在说明与动作之间，主色 + chevronRight。
  final String? nextHint;
  final bool compact;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppThemeTokens.of(context);
    final mochi = tokens.mochi;
    final box = compact ? 44.0 : AppSizes.emptyIconBox;
    final iconSize = compact ? 22.0 : 26.0;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: box,
          height: box,
          decoration: BoxDecoration(
            color: compact ? mochi.card2 : mochi.primaryContainer,
            borderRadius: BorderRadius.circular(compact ? 12 : 16),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: iconSize,
            color: compact
                ? mochi.ink2
                : (theme.brightness == Brightness.dark
                    ? mochi.primaryText
                    : mochi.primary2),
          ),
        ),
        SizedBox(height: compact ? AppSpacing.sm : AppSpacing.md),
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            fontSize: compact ? 13.5 : 15.5,
            fontWeight: FontWeight.w600,
            color: mochi.ink,
          ),
        ),
        if (message != null && message!.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            message!,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 11,
              color: mochi.ink2,
              height: 1.5,
            ),
          ),
        ],
        if (nextHint != null && nextHint!.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(
                  UnipageIcons.chevronRight,
                  size: 14,
                  color: theme.brightness == Brightness.dark
                      ? mochi.primaryText
                      : mochi.primary2,
                ),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  nextHint!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: theme.brightness == Brightness.dark
                        ? mochi.primaryText
                        : mochi.primary2,
                    fontWeight: FontWeight.w600,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ],
        if (actions != null && actions!.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          for (final action in actions!) ...[
            action,
            if (action != actions!.last) const SizedBox(height: AppSpacing.sm),
          ],
        ] else if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: AppSpacing.lg),
          if (actionIcon != null)
            OutlinedButton.icon(
              key: actionKey,
              onPressed: onAction,
              icon: Icon(actionIcon, size: 16),
              label: Text(actionLabel!),
            )
          else
            OutlinedButton(
              key: actionKey,
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
        ],
      ],
    );
    return Padding(
      padding: padding ?? EdgeInsets.all(compact ? AppSpacing.lg : 32),
      child: content,
    );
  }
}
