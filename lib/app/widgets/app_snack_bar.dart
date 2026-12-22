import 'package:material_ui/material_ui.dart';

import '../design_tokens.dart';

/// SnackBar 语义：中性提示 / 成功 / 警告 / 失败 / 信息。
enum AppSnackTone { neutral, success, warning, danger, info }

/// 统一 SnackBar：悬浮胶囊（主题已定：反色底、圆角 12、悬浮边距 16），
/// 带语义图标 + 一句话；进出动画沿用 `ScaffoldMessenger` 的 Material 默认
/// （约 250ms，本轮不自定义，见 `docs/ui/motion-decisions.md` #7）。
///
/// 用法：
/// ```dart
/// AppSnackBar.show(context, '已保存');
/// AppSnackBar.show(context, '操作没成功，请再试一次', tone: AppSnackTone.danger);
/// ```
/// 与旧代码的 `ScaffoldMessenger.of(context).showSnackBar(SnackBar(...))` 等价，
/// 仍走同一个 `ScaffoldMessenger`，所以「排队/替换」语义不变。
abstract final class AppSnackBar {
  static const Duration defaultDuration = Duration(seconds: 3);
  static const Duration errorDuration = Duration(seconds: 4);

  /// 展示一条统一风格的提示；[replaceCurrent] 为 true 时先收起当前这条（等价旧的
  /// `hideCurrentSnackBar()` + `showSnackBar()`）。
  static void show(
    BuildContext context,
    String message, {
    AppSnackTone tone = AppSnackTone.neutral,
    String? actionLabel,
    VoidCallback? onAction,
    Duration? duration,
    bool replaceCurrent = false,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    if (replaceCurrent) messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      build(
        context,
        message,
        tone: tone,
        actionLabel: actionLabel,
        onAction: onAction,
        duration: duration,
      ),
    );
  }

  /// 构造 SnackBar（需要自己拿 messenger 时用）。
  static SnackBar build(
    BuildContext context,
    String message, {
    AppSnackTone tone = AppSnackTone.neutral,
    String? actionLabel,
    VoidCallback? onAction,
    Duration? duration,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // SnackBar 用反色底：亮色主题下是深底，图标取「暗色语义色」才够亮；
    // 暗色主题下是浅底，图标取「亮色语义色」才够深。
    final iconPalette = isDark ? AppSemanticColors.light : AppSemanticColors.dark;
    final (icon, iconColor) = switch (tone) {
      AppSnackTone.neutral => (Icons.info_outline, scheme.onInverseSurface),
      AppSnackTone.success => (Icons.check_circle_outline, iconPalette.success),
      AppSnackTone.warning => (Icons.error_outline, iconPalette.warning),
      AppSnackTone.danger => (Icons.error_outline, iconPalette.danger),
      AppSnackTone.info => (Icons.info_outline, iconPalette.info),
    };
    final text = Text(
      message,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: scheme.onInverseSurface,
          ),
    );
    return SnackBar(
      content: Row(
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: text),
        ],
      ),
      behavior: SnackBarBehavior.floating,
      duration:
          duration ?? (tone == AppSnackTone.danger ? errorDuration : defaultDuration),
      // SnackBar 的进出动画由 ScaffoldMessenger 管理（Material 默认：进 ~250ms /
      // 出 ~250ms）；本轮不自定义，只统一外观、停留时长与语义图标。
      action: actionLabel != null && onAction != null
          ? SnackBarAction(
              label: actionLabel,
              onPressed: onAction,
              textColor: scheme.inversePrimary,
            )
          : null,
    );
  }
}
