import 'package:material_ui/material_ui.dart';
import '../icons/phosphor_icons.dart';

import '../design_tokens.dart';

/// 统一空态：图标（太阳底圆）+ 标题 + 说明 + 可选动作。
///
/// 二级页整页空态用 `compact: false`（图标 56）；卡片内/小区域用 `compact: true`（图标 44）。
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
  /// [actionLabel]/[onAction]。按钮本身由调用方构造，Key/类型/文案完全可控。
  final List<Widget>? actions;

  /// 可选「下一步」提示（R21）：渲染在说明与动作之间，前面带一个小箭头；
  /// 用主色强调。不传时布局与原来完全一致。
  final String? nextHint;
  final bool compact;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final box = compact ? 44.0 : AppSizes.emptyIconBox;
    final iconSize = compact ? 22.0 : 26.0;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: box,
          height: box,
          decoration: BoxDecoration(
            color: AppColors.sunkenOf(context),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: iconSize, color: scheme.onSurfaceVariant),
        ),
        SizedBox(height: compact ? AppSpacing.sm : AppSpacing.md),
        Text(
          title,
          textAlign: TextAlign.center,
          style: (compact ? theme.textTheme.titleSmall : theme.textTheme.titleMedium)
              ?.copyWith(
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
        ),
        if (message != null && message!.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            message!,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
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
                  PhosphorRegular.arrowRight,
                  size: 14,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  nextHint!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w600,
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
              icon: Icon(actionIcon, size: 18),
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
