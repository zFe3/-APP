import 'package:material_ui/material_ui.dart';

import '../design_tokens.dart';

/// 状态徽标语义色：与主题包语义色对齐；对比度都 ≥ 4.5:1（见 token 单测）。
///
/// `brand` 在 B 晨光青绿里是「暖签名」：亮/暗都取 `secondary`（陶土红/暖橘），
/// 不是主色青绿；主色语义请用 `outline` 或自定义。
enum AppBadgeTone { neutral, brand, success, warning, danger, info, outline }

/// 小号状态徽标：待洗/手洗/已锁定/优先级/缓存/刚刚好等。
///
/// 统一「底色 + 深色文字」的胶囊：亮/暗都从语义色取，不写死红黄绿。
class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.label,
    this.tone = AppBadgeTone.neutral,
    this.icon,
    this.filled = false,
    this.labelKey,
  });

  final String label;
  final AppBadgeTone tone;
  final IconData? icon;

  /// true = 实心强调（极少数需要抢眼的状态，如「待洗」）；默认柔和底。
  final bool filled;

  /// 挂在文案 `Text` 上的 Key（测试会读 `tester.widget<Text>(...).data` 时用，
  /// 如 laundry 的 `laundry-countdown-*`）。
  final Key? labelKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppThemeTokens.of(context);
    final scheme = theme.colorScheme;
    final sem = tokens.semantic;
    final (bg, fg, border) = switch (tone) {
      AppBadgeTone.neutral => (
          filled ? scheme.onSurfaceVariant : AppColors.sunkenOf(context),
          filled ? scheme.surface : scheme.onSurfaceVariant,
          filled ? null : scheme.outlineVariant,
        ),
      AppBadgeTone.brand => (
          filled ? scheme.secondary : scheme.secondaryContainer,
          filled ? scheme.onSecondary : scheme.onSecondaryContainer,
          filled ? null : scheme.secondaryContainer,
        ),
      AppBadgeTone.success => (
          filled ? sem.success : sem.successContainer,
          filled ? scheme.surface : sem.onSuccessContainer,
          filled ? null : sem.successContainer,
        ),
      AppBadgeTone.warning => (
          filled ? sem.warning : sem.warningContainer,
          filled ? scheme.surface : sem.onWarningContainer,
          filled ? null : sem.warningContainer,
        ),
      AppBadgeTone.danger => (
          filled ? sem.danger : sem.dangerContainer,
          filled ? scheme.surface : sem.onDangerContainer,
          filled ? null : sem.dangerContainer,
        ),
      AppBadgeTone.info => (
          filled ? sem.info : sem.infoContainer,
          filled ? scheme.surface : sem.onInfoContainer,
          filled ? null : sem.infoContainer,
        ),
      AppBadgeTone.outline => (
          Colors.transparent,
          scheme.onSurfaceVariant,
          scheme.outlineVariant,
        ),
    };
    return Container(
      // 徽标内边距 8/2：横向用标尺 sm=8；纵向 2 是 12px 小字保持紧凑的微调例外
      // （4 会把徽标撑到 ~24dp，比卡头/行高更抢眼，见 DESIGN.md 例外清单）。
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(tokens.shapes.badgeRadius),
        border: border == null ? null : Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: AppSpacing.xs),
          ],
          Text(
            label,
            key: labelKey,
            style: theme.textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
              fontSize: tokens.typeScale.labelSmall,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}
