import 'package:material_ui/material_ui.dart';

import '../design_tokens.dart';

/// 状态徽标语义色：Mochi 软色胶囊（无描边）：neutral/brand/success/warning/
/// danger/info/outline；软底上的文字 ink 均 ≥ 4.5:1（见对比度单测）。
enum AppBadgeTone { neutral, brand, success, warning, danger, info, outline }

/// 小号状态徽标：待洗/手洗/已锁定/优先级/缓存/刚刚好等。
///
/// Mochi 视觉：软色底 + 可读 ink（11px 小字），无描边、无阴影；`filled: true`
/// 为实心强调（极少数需要抢眼的状态，如「待洗」）。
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

  /// true = 实心强调；默认柔和底。
  final bool filled;

  /// 挂在文案 `Text` 上的 Key（测试会读 `tester.widget<Text>(...).data` 时用）。
  final Key? labelKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppThemeTokens.of(context);
    final mochi = tokens.mochi;
    final sem = tokens.semantic;
    final isDark = theme.brightness == Brightness.dark;
    // 实心强调：亮色用可读深色底 + 白字；暗色用提亮/饱和底 + onPrimary 深字
    // （与主按钮同口径；不写死色值）。柔和底用语义软色 + 可读 ink。
    final (bg, fg) = switch (tone) {
      AppBadgeTone.neutral => filled
          ? (mochi.ink, mochi.card)
          : (mochi.slateSoft, mochi.ink2),
      AppBadgeTone.brand => filled
          ? (isDark ? sem.purple : sem.purpleInk, isDark ? mochi.onPrimary : mochi.onIconBlock)
          : (sem.purpleSoft, sem.purpleInk),
      AppBadgeTone.success => filled
          ? (isDark ? sem.green : sem.success, isDark ? mochi.onPrimary : mochi.onIconBlock)
          : (sem.successContainer, sem.onSuccessContainer),
      AppBadgeTone.warning => filled
          ? (isDark ? sem.orange : sem.warning, isDark ? mochi.onPrimary : mochi.onIconBlock)
          : (sem.warningContainer, sem.onWarningContainer),
      AppBadgeTone.danger => filled
          ? (isDark ? sem.red : sem.danger, isDark ? mochi.onPrimary : mochi.onIconBlock)
          : (sem.dangerContainer, sem.onDangerContainer),
      AppBadgeTone.info => filled
          ? (isDark ? sem.info : sem.info, isDark ? mochi.onPrimary : mochi.onIconBlock)
          : (sem.infoContainer, sem.onInfoContainer),
      AppBadgeTone.outline => (mochi.track, mochi.ink2),
    };
    final effectiveBg = bg;
    final effectiveFg = fg;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: effectiveBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: effectiveFg),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            key: labelKey,
            style: theme.textTheme.labelSmall?.copyWith(
              color: effectiveFg,
              fontWeight: FontWeight.w600,
              fontSize: 10,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}
