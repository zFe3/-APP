import 'package:material_ui/material_ui.dart';

import '../design_tokens.dart';

/// Mochi 大标题页眉：32/700 页面标题 + 11/400 副标题（可带右侧动作）。
///
/// 作为滚动内容的第一项或 [MochiLargeTitlePage] 的页眉使用；与 `?` AppBar
/// 组合成「AppBar（? + 品牌/城市 + 动作）+ 大标题」的 Mochi 页框。
class MochiLargeTitle extends StatelessWidget {
  const MochiLargeTitle({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(4, 2, 0, 10),
    this.titleKey,
    this.subtitleKey,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;
  final Key? titleKey;
  final Key? subtitleKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            key: titleKey,
            style: theme.textTheme.displayLarge?.copyWith(
              fontSize: 32,
              fontWeight: FontWeight.w700,
              color: mochi.ink,
              height: 1.15,
            ),
          ),
        ),
        if (subtitle != null && subtitle!.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              subtitle!,
              key: subtitleKey,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11,
                color: mochi.ink2,
              ),
            ),
          ),
      ],
    );
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: heading),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            Flexible(child: trailing!),
          ],
        ],
      ),
    );
  }
}

/// Mochi 大标题页框：固定页眉 + 可滚动/自定义内容区（内容由页面自己组织）。
///
/// 页面 body = `MochiLargeTitlePage(title: ..., subtitle: ..., child: ...)`，
/// 页眉左右与内容一致（20 / 16），内容区不额外套 padding；`child` 自己负责
/// 滚动与底部留白。适合今天/试衣间/课表/待办/设置五 Tab 根页。
class MochiLargeTitlePage extends StatelessWidget {
  const MochiLargeTitlePage({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
    this.titleKey,
    this.subtitleKey,
    this.headerPadding = const EdgeInsets.fromLTRB(20, 2, 16, 10),
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final Key? titleKey;
  final Key? subtitleKey;
  final EdgeInsetsGeometry headerPadding;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MochiLargeTitle(
          title: title,
          subtitle: subtitle,
          trailing: trailing,
          padding: headerPadding,
          titleKey: titleKey,
          subtitleKey: subtitleKey,
        ),
        Expanded(child: child),
      ],
    );
  }
}
