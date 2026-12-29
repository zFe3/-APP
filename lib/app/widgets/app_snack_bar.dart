import 'package:material_ui/material_ui.dart';

import '../design_tokens.dart';
import '../icons/unipage_icons.dart';

/// SnackBar/Toast 语义：中性提示 / 成功 / 警告 / 失败 / 信息。
enum AppSnackTone { neutral, success, warning, danger, info }

/// 统一 SnackBar（Mochi Toast）：深色/深卡底胶囊（亮 `#1C1C1E` / 暗 `#2C2C2E`）
/// + 白字 + 语义图标；Toast 阴影属白名单；进出动画沿用 `ScaffoldMessenger`
/// 的 Material 默认（约 250ms）。
///
/// 用法：
/// ```dart
/// AppSnackBar.show(context, '已保存');
/// AppSnackBar.show(context, '操作没成功，请再试一次', tone: AppSnackTone.danger);
/// ```
abstract final class AppSnackBar {
  static const Duration defaultDuration = Duration(seconds: 3);
  static const Duration errorDuration = Duration(seconds: 4);

  /// 展示一条统一风格的提示；[replaceCurrent] 为 true 时先收起当前这条。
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
    final tokens = AppThemeTokens.of(context);
    final mochi = tokens.mochi;
    // Toast 底在两个亮度下都是深色/深灰卡（亮 #1C1C1E / 暗 #2C2C2E）：语义图标
    // 统一取「暗色语义色」（提亮版）才够亮（对比度 ≥ 3:1）。
    final iconPalette = AppSemanticColors.dark;
    final (icon, iconColor) = switch (tone) {
      AppSnackTone.neutral => (UnipageIcons.info, mochi.toastFg),
      AppSnackTone.success => (UnipageIcons.checkCircle, iconPalette.greenInk),
      AppSnackTone.warning => (UnipageIcons.warning, iconPalette.orangeInk),
      AppSnackTone.danger => (UnipageIcons.closeCircle, iconPalette.redInk),
      AppSnackTone.info => (UnipageIcons.info, iconPalette.info),
    };
    final text = Text(
      message,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontSize: 13,
            color: mochi.toastFg,
            fontWeight: FontWeight.w500,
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
      backgroundColor: mochi.toastBg,
      duration: duration ??
          (tone == AppSnackTone.danger ? errorDuration : defaultDuration),
      action: actionLabel != null && onAction != null
          ? SnackBarAction(
              label: actionLabel,
              onPressed: onAction,
              textColor: MochiColors.dark.primaryText,
            )
          : null,
    );
  }
}
