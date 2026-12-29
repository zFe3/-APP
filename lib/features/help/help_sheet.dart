import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/design_tokens.dart';
import '../../app/widgets/app_widgets.dart';
import '../guide/guide_controller.dart';
import 'help_content.dart';

/// 打开某一页的「怎么用」帮助弹层（纯离线静态文案，无网络、无埋点）。
///
/// R28 2B：改用 Mochi 底部弹层（`showMochiSheet` + `MochiSheet`），Key 与动作
/// 不变；`?` 打开后仍可「重看引导 / 知道了」。
Future<void> showPageHelp(BuildContext context, HelpPage page) {
  return showMochiSheet<void>(
    context,
    isScrollControlled: true,
    builder: (_) => PageHelpSheet(page: page),
  );
}

/// 页面帮助弹层：标题 `'${页名}怎么用'` + 条目列表 + 「重看引导 / 知道了」。
///
/// 条目较多时整层可滚动（高度上限 85% 屏高，`MochiSheet(scrollable: true)`）。
/// 「重看引导」先关弹层，再置引导会话；由引导宿主负责回今天页并弹第 1 步。
class PageHelpSheet extends ConsumerWidget {
  const PageHelpSheet({super.key, required this.page});

  final HelpPage page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = pageHelpEntries[page] ?? const <HelpEntry>[];
    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: MochiSheet(
        key: const ValueKey('page-help-sheet'),
        title: '${helpPageTitle(page)}怎么用',
        scrollable: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < entries.length; i++) ...[
              if (i > 0) const SizedBox(height: AppSpacing.md),
              HelpEntryTile(
                key: ValueKey('help-entry-${page.name}-$i'),
                entry: entries[i],
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const ValueKey('help-replay-guide'),
                    onPressed: () {
                      Navigator.of(context).pop();
                      ref.read(guideControllerProvider.notifier).startReplay();
                    },
                    child: const Text('重看引导'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: FilledButton(
                    key: const ValueKey('help-sheet-close'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('知道了'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 一条帮助的通用展示：软底图标块 + 小标题 + 正文（帮助弹层与帮助中心共用）。
class HelpEntryTile extends StatelessWidget {
  const HelpEntryTile({super.key, required this.entry});

  final HelpEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MochiIconBlock(
          icon: entry.icon,
          tone: MochiIconTone.blueSoft,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: mochi.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                entry.body,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: mochi.ink2,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
