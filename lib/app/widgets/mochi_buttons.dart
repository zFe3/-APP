import 'package:material_ui/material_ui.dart';

import '../design_tokens.dart';
import 'app_motion.dart';

/// Mochi 胶囊按钮色调。
enum MochiPillTone {
  /// 白/深卡底 + 正文色（顶栏「学期设置」「导入课表」「衣橱」）。
  plain,

  /// 主色底 + onPrimary（「锁定这套」「开始」）。
  primary,

  /// 主容器底 + 主色字（软按钮：换装、专注小条等）。
  soft,

  /// 红字（「清空课表」菜单/危险动作）。
  danger,
}

/// Mochi 顶栏/行内胶囊：视觉高 32dp、圆角 16dp、图标 14dp、字 11/600；
/// **交互热区 48dp 高**（外层 SizedBox 48 + 居中 32 视觉胶囊）。
/// [compact] 为 true 时只显示图标（窄屏降级，仍保留语义/工具提示）。
class MochiPillButton extends StatelessWidget {
  const MochiPillButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.tone = MochiPillTone.plain,
    this.compact = false,
    this.minTouchWidth = 48,
    this.semanticLabel,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final MochiPillTone tone;
  final bool compact;
  final double minTouchWidth;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppThemeTokens.of(context);
    final mochi = tokens.mochi;
    final isDark = theme.brightness == Brightness.dark;
    final enabled = onPressed != null;
    final (bg, fg) = switch (tone) {
      MochiPillTone.plain => (mochi.card, mochi.ink),
      MochiPillTone.primary => (mochi.primary, mochi.onPrimary),
      MochiPillTone.soft => (mochi.primaryContainer,
          isDark ? mochi.primaryText : mochi.primary2),
      MochiPillTone.danger => (mochi.card, tokens.semantic.redInk),
    };
    final fgResolved = enabled ? fg : mochi.ink3;
    final visual = Container(
      height: 32,
      constraints: BoxConstraints(minWidth: compact ? 32 : 0),
      padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null)
            Icon(
              icon,
              size: 14,
              color: fgResolved,
            ),
          if (icon != null && !compact) const SizedBox(width: 5),
          if (!compact)
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: fgResolved,
              ),
            ),
        ],
      ),
    );
    final labelText = semanticLabel ?? label;
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: labelText,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(16),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: AppSizes.touchTarget,
              minWidth: minTouchWidth,
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: visual,
            ),
          ),
        ),
      ),
    );
  }
}

/// Mochi 圆形图标按钮：视觉 36dp 圆（卡底 + 18dp 图标），**交互热区 48dp**。
/// 用于 `?`、刷新天气、`+`、`⋯`、关闭等纯图标动作；纯图标按钮必须带
/// [tooltip] 与读屏语义。
class MochiCircleIconButton extends StatelessWidget {
  const MochiCircleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.foreground,
    this.background,
    this.size = 36,
    this.iconSize = 18,
    this.badge = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? foreground;
  final Color? background;
  final double size;
  final double iconSize;

  /// 右上角小橙点（提醒/待处理）；仅装饰，不单独表达状态。
  final bool badge;

  @override
  Widget build(BuildContext context) {
    final mochi = AppThemeTokens.of(context).mochi;
    final enabled = onPressed != null;
    final fg = enabled ? (foreground ?? mochi.ink) : mochi.ink3;
    final bg = background ?? mochi.card;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: tooltip,
        child: InkResponse(
          onTap: onPressed,
          radius: 24,
          child: SizedBox(
            width: AppSizes.touchTarget,
            height: AppSizes.touchTarget,
            child: Center(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: Icon(icon, size: iconSize, color: fg),
                  ),
                  if (badge)
                    Positioned(
                      right: 1,
                      top: 1,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: mochi.orangeDecor,
                          shape: BoxShape.circle,
                          border: Border.all(color: bg, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Mochi 主按钮（主色底 + onPrimary；暗色 `#7EA2FF` 底 + `#0A1020` 字 7.67:1）。
/// 仍构造 `FilledButton`，保持 `find.byType(FilledButton)` 兼容。
class MochiPrimaryButton extends StatelessWidget {
  const MochiPrimaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.expand = false,
    this.height = AppSizes.buttonHeight,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool expand;
  final double height;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      minimumSize: Size(expand ? double.infinity : 64, height),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
    );
    final child = icon == null
        ? FilledButton(
            onPressed: onPressed,
            style: style,
            child: Text(label),
          )
        : FilledButton.icon(
            onPressed: onPressed,
            style: style,
            icon: Icon(icon, size: 16),
            label: Text(label),
          );
    final wrapped = PressScale(child: child);
    return expand ? SizedBox(width: double.infinity, child: wrapped) : wrapped;
  }
}

/// Mochi 次按钮（`--secondary-btn` 底、正文色、无描边）。构造 `OutlinedButton`。
class MochiSecondaryButton extends StatelessWidget {
  const MochiSecondaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.expand = false,
    this.height = AppSizes.buttonHeight,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool expand;
  final double height;

  @override
  Widget build(BuildContext context) {
    final style = OutlinedButton.styleFrom(
      minimumSize: Size(expand ? double.infinity : 64, height),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
    );
    final child = icon == null
        ? OutlinedButton(
            onPressed: onPressed,
            style: style,
            child: Text(label),
          )
        : OutlinedButton.icon(
            onPressed: onPressed,
            style: style,
            icon: Icon(icon, size: 16),
            label: Text(label),
          );
    final wrapped = PressScale(child: child);
    return expand ? SizedBox(width: double.infinity, child: wrapped) : wrapped;
  }
}

/// Mochi 软按钮（主容器底 + 主色字，如「换装」「开始」）。构造 `FilledButton`。
class MochiSoftButton extends StatelessWidget {
  const MochiSoftButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.expand = false,
    this.height = AppSizes.buttonHeight,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool expand;
  final double height;

  @override
  Widget build(BuildContext context) {
    final mochi = AppThemeTokens.of(context).mochi;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final style = FilledButton.styleFrom(
      minimumSize: Size(expand ? double.infinity : 64, height),
      backgroundColor: mochi.primaryContainer,
      foregroundColor: isDark ? mochi.primaryText : mochi.primary2,
      overlayColor: mochi.primary.withValues(alpha: 0.08),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
    );
    final child = icon == null
        ? FilledButton(
            onPressed: onPressed,
            style: style,
            child: Text(label),
          )
        : FilledButton.icon(
            onPressed: onPressed,
            style: style,
            icon: Icon(icon, size: 16),
            label: Text(label),
          );
    final wrapped = PressScale(child: child);
    return expand ? SizedBox(width: double.infinity, child: wrapped) : wrapped;
  }
}
