import 'package:material_ui/material_ui.dart';

import '../design_tokens.dart';
import '../icons/unipage_icons.dart';
import 'app_empty_state.dart';

/// Mochi 错误态：警告图标 + 标题 + 说明 + 「重试」；空态/错误态统一走
/// [EmptyState] 的 Mochi 视觉（软色 56dp 图标块 + 标题 15/600 + 副文 11）。
class MochiErrorState extends StatelessWidget {
  const MochiErrorState({
    super.key,
    required this.title,
    this.message,
    this.onRetry,
    this.retryLabel = '重试',
    this.icon = UnipageIcons.warning,
    this.compact = false,
  });

  final String title;
  final String? message;
  final VoidCallback? onRetry;
  final String retryLabel;
  final IconData icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: icon,
      title: title,
      message: message,
      compact: compact,
      actions: onRetry == null
          ? null
          : [
              OutlinedButton.icon(
                key: const Key('error-retry'),
                onPressed: onRetry,
                icon: const Icon(UnipageIcons.refresh, size: 16),
                label: Text(retryLabel),
              ),
            ],
    );
  }
}

/// 页内小提示条（Mochi）：软色底 + 语义色图标 + 正文；用于「已锁定」「草稿
/// 已自动保存」等状态说明。无阴影无描边。
class MochiNotice extends StatelessWidget {
  const MochiNotice({
    super.key,
    required this.text,
    this.icon,
    this.tone = MochiNoticeTone.info,
    this.trailing,
  });

  final String text;
  final IconData? icon;
  final MochiNoticeTone tone;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppThemeTokens.of(context);
    final mochi = tokens.mochi;
    final sem = tokens.semantic;
    final (bg, fg, iconColor) = switch (tone) {
      MochiNoticeTone.info => (
          mochi.primaryContainer,
          tokens.scheme.brightness == Brightness.dark
              ? mochi.primaryText
              : mochi.primary2,
          tokens.scheme.brightness == Brightness.dark
              ? mochi.primaryText
              : mochi.primary2,
        ),
      MochiNoticeTone.success => (sem.successContainer, sem.onSuccessContainer, sem.greenInk),
      MochiNoticeTone.warning => (sem.warningContainer, sem.onWarningContainer, sem.orangeInk),
      MochiNoticeTone.danger => (sem.dangerContainer, sem.onDangerContainer, sem.redInk),
      MochiNoticeTone.neutral => (mochi.card2, mochi.ink2, mochi.ink2),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: iconColor),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11,
                color: fg,
              ),
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}

enum MochiNoticeTone { info, success, warning, danger, neutral }
