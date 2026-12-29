import 'package:material_ui/material_ui.dart';

import '../design_tokens.dart';

/// 打开 Mochi 底部弹层（`showModalBottomSheet` 的 Mochi 封装）：
/// - 圆角 28（主题 `bottomSheetTheme`）+ 拖拽条 + 卡底；
/// - 从底边 origin 滑入：280ms `easeDrawer`；关闭 140ms `easeOut`（离开快于进入）；
/// - 返回语义与旧的 `showModalBottomSheet` 一致。
Future<T?> showMochiSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool useSafeArea = true,
  bool isDismissible = true,
  bool enableDrag = true,
  bool showDragHandle = true,
  Color? barrierColor,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: useSafeArea,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    showDragHandle: showDragHandle,
    barrierColor: barrierColor,
    sheetAnimationStyle: const AnimationStyle(
      duration: AppMotion.sheetDuration,
      reverseDuration: AppMotion.exit,
      curve: AppMotion.easeDrawer,
      reverseCurve: AppMotion.easeOut,
    ),
    backgroundColor: AppThemeTokens.of(context).mochi.card,
    builder: builder,
  );
}

/// 兼容旧名：同 [showMochiSheet]。
Future<T?> showAppBottomSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool useSafeArea = true,
  bool isDismissible = true,
  bool enableDrag = true,
  bool showDragHandle = true,
  Color? barrierColor,
}) =>
    showMochiSheet<T>(
      context,
      builder: builder,
      isScrollControlled: isScrollControlled,
      useSafeArea: useSafeArea,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      showDragHandle: showDragHandle,
      barrierColor: barrierColor,
    );

/// Mochi 弹层内容骨架：可选标题行（标题 + 尾部操作）+ 内容；统一左右 20
/// 内边距与底部安全区。拖拽条由 `showMochiSheet(showDragHandle: true)` 提供。
///
/// 内容超高时由调用方传 `scrollable: true`（内部 `SingleChildScrollView`）。
class MochiSheet extends StatelessWidget {
  const MochiSheet({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.xl,
      0,
      AppSpacing.xl,
      AppSpacing.xl,
    ),
    this.scrollable = false,
  });

  final Widget child;
  final String? title;
  final String? subtitle;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    final hasHeader =
        (title != null && title!.isNotEmpty) || trailing != null || subtitle != null;
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasHeader)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (title != null && title!.isNotEmpty)
                        Text(
                          title!,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: mochi.ink,
                          ),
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
          ),
        child,
      ],
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: padding,
        child: scrollable ? SingleChildScrollView(child: body) : body,
      ),
    );
  }
}

/// 兼容旧名：`AppBottomSheet` = [MochiSheet]。
typedef AppBottomSheet = MochiSheet;
