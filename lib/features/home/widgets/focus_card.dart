import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../focus/focus_page.dart';

/// 首页「专注」小卡：显示今日专注统计，点开专注页；返回后刷新统计。
///
/// 入口不放进 AppBar（那里已有 4 个图标），整张卡和「开始专注」按钮都能进。
class HomeFocusCard extends ConsumerWidget {
  const HomeFocusCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final summaryAsync = ref.watch(focusTodaySummaryProvider);
    // 空态 / 加载中 / 加载失败都显示引导文案，不把统计错误抛给首页。
    final statsLabel = summaryAsync.when(
      data: (summary) => summary.isEmpty ? null : summary.cardLabel,
      loading: () => null,
      error: (_, _) => null,
    );

    return Card(
      key: const Key('home-focus-card'),
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _open(context, ref),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.timer_outlined,
                  size: 22,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '专注',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      statsLabel ?? '开始一段专注，到点提醒你休息',
                      key: statsLabel != null
                          ? const Key('home-focus-stats')
                          : null,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonal(
                key: const Key('home-focus-open'),
                onPressed: () => _open(context, ref),
                child: const Text('开始专注'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 进专注页；返回后重新读今日统计（退出即结束专注，未完成不计数）。
  Future<void> _open(BuildContext context, WidgetRef ref) async {
    await openFocusPage(context);
    if (context.mounted) {
      ref.invalidate(focusTodaySummaryProvider);
    }
  }
}
