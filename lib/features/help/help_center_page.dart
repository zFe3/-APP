import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../app/icons/phosphor_icons.dart';

import '../../app/design_tokens.dart';
import '../../app/widgets/app_widgets.dart';
import '../guide/guide_controller.dart';
import 'help_content.dart';
import 'help_sheet.dart';

/// 使用帮助：顶部「第一次用？」+ 重看引导，下面按 8 类主题列功能说明与常见问题。
///
/// 纯离线静态内容，不出现版本号；「重看引导」置引导会话（replay），由引导宿主
/// 负责回首页并弹第 1 步（本页不自己弹引导）。
class HelpCenterPage extends ConsumerWidget {
  const HelpCenterPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final topics = helpCenterTopics;
    return Scaffold(
      appBar: AppBar(title: const Text('使用帮助')),
      body: ListView(
        key: const ValueKey('help-center-page'),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.md,
          AppSpacing.page,
          32,
        ),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      PhosphorRegular.sparkle,
                      size: AppSizes.iconMd,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        '第一次用？',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '点「重看引导」，会回到首页带你走一遍天气、穿搭、课表、待办和专注；'
                  '下面按功能整理了常见用法和问题。',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton(
                  key: const ValueKey('help-center-replay-guide'),
                  onPressed: () =>
                      ref.read(guideControllerProvider.notifier).startReplay(),
                  child: const Text('重看引导'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(title: '功能目录'),
          for (var i = 0; i < topics.length; i++)
            _TopicCard(
              key: ValueKey('help-topic-$i'),
              index: i,
              topic: topics[i],
            ),
        ],
      ),
    );
  }
}

/// 帮助中心的一类主题卡：图标 + 标题 + 逐条（小标题/问题 + 正文/回答）。
class _TopicCard extends StatelessWidget {
  const _TopicCard({super.key, required this.index, required this.topic});

  final int index;
  final HelpCenterTopic topic;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: AppThemeTokens.of(context).radii.smAll,
                ),
                alignment: Alignment.center,
                child: Icon(
                  topic.icon,
                  size: 18,
                  color: scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  topic.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          for (var j = 0; j < topic.entries.length; j++) ...[
            if (j > 0) const SizedBox(height: AppSpacing.md),
            HelpEntryTile(
              key: ValueKey('help-topic-$index-entry-$j'),
              entry: topic.entries[j],
            ),
          ],
        ],
      ),
    );
  }
}
