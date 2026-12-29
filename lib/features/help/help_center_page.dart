import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/design_tokens.dart';
import '../../app/icons/unipage_icons.dart';
import '../../app/widgets/app_widgets.dart';
import '../guide/guide_controller.dart';
import 'help_content.dart';
import 'help_sheet.dart';

/// 使用帮助：顶部「第一次用？」+ 重看引导，下面按 8 类主题列功能说明与常见问题。
///
/// 纯离线静态内容，不出现版本号；「重看引导」置引导会话（replay），由引导宿主
/// 负责回今天页并弹第 1 步（本页不自己弹引导）。
///
/// R28 2B：Mochi 皮肤（26dp 分组卡、28dp 图标块、`?` 在左上）；帮助中心仍是
/// 二级页：`AppPageAppBar` 给「返回 + ?」并排。
class HelpCenterPage extends ConsumerWidget {
  const HelpCenterPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    final topics = helpCenterTopics;
    return Scaffold(
      appBar: AppPageAppBar(
        title: const Text('使用帮助'),
        helpPage: HelpPage.settings,
      ),
      body: SingleChildScrollView(
        key: const ValueKey('help-center-page'),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.md,
          AppSpacing.page,
          32,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MochiGroupCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const MochiIconBlock(
                        icon: UnipageIcons.sparkle,
                        tone: MochiIconTone.purpleSoft,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '第一次用？',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: mochi.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    '点「重看引导」，会回到今天页带你走一遍天气、今天穿什么、课表、待办和底栏；'
                    '下面按功能整理了常见用法和问题。',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      color: mochi.ink2,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: const ValueKey('help-center-replay-guide'),
                      onPressed: () =>
                          ref.read(guideControllerProvider.notifier).startReplay(),
                      child: const Text('重看引导'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            SectionHeader(
              title: '功能目录',
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            ),
            for (var i = 0; i < topics.length; i++)
              _TopicCard(
                key: ValueKey('help-topic-$i'),
                index: i,
                topic: topics[i],
              ),
          ],
        ),
      ),
    );
  }
}

/// 帮助中心的一类主题卡：图标块 + 标题 + 逐条（小标题/问题 + 正文/回答）。
class _TopicCard extends StatelessWidget {
  const _TopicCard({super.key, required this.index, required this.topic});

  final int index;
  final HelpCenterTopic topic;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    return MochiGroupCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              MochiIconBlock(
                icon: topic.icon,
                tone: MochiIconTone.blueSoft,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  topic.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: mochi.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          for (var j = 0; j < topic.entries.length; j++) ...[
            if (j > 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Divider(
                  height: 1,
                  thickness: 1,
                  indent: 38,
                  color: mochi.divider,
                ),
              ),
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
