import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../app/icons/phosphor_icons.dart';

import '../../app/design_tokens.dart';
import '../../app/providers.dart';
import '../../app/widgets/app_widgets.dart';
import '../../data/db/app_database.dart';
import '../../domain/todo.dart';
import '../help/help_content.dart';
import '../help/help_sheet.dart';
import 'todo_badge.dart';
import 'todo_editor_sheet.dart';

Future<void> openTodoPage(BuildContext context) {
  return Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const TodoPage()));
}

/// 待办页：按「逾期 / 今天 / 明天 / 以后 / 无日期 / 已完成」分组。
class TodoPage extends ConsumerWidget {
  const TodoPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final boardAsync = ref.watch(todoBoardProvider);
    final now = ref.watch(todoClockProvider)();

    return Scaffold(
      appBar: AppBar(
        title: const Text('待办'),
        actions: [
          AppHelpButton(
            key: const ValueKey('app-help-button'),
            onPressed: () => showPageHelp(context, HelpPage.todo),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('todo-add-fab'),
        onPressed: () => showTodoEditor(context),
        icon: const Icon(PhosphorFill.plus),
        label: const Text('添加待办'),
      ),
      body: boardAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: EmptyState(
            icon: PhosphorRegular.warningCircle,
            title: '待办加载失败',
            message: '$e',
            actionLabel: '重试',
            actionIcon: PhosphorRegular.arrowsClockwise,
            onAction: () => ref.invalidate(todosProvider),
          ),
        ),
        data: (board) => board.isEmpty
            ? const _TodoEmpty()
            : ListView(
                key: const Key('todo-list'),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.sm,
                  AppSpacing.page,
                  96,
                ),
                children: [
                  for (final entry in _sections(board))
                    if (entry.$2.isNotEmpty) ...[
                      _SectionHeader(group: entry.$1, count: entry.$2.length),
                      for (final todo in entry.$2)
                        _TodoRow(todo: todo, now: now),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                ],
              ),
      ),
    );
  }

  List<(TodoGroup, List<Todo>)> _sections(TodoBoard board) => [
    (TodoGroup.overdue, board.overdue),
    (TodoGroup.today, board.today),
    (TodoGroup.tomorrow, board.tomorrow),
    (TodoGroup.later, board.later),
    (TodoGroup.noDate, board.noDate),
    (TodoGroup.done, board.done),
  ];
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.group, required this.count});

  final TodoGroup group;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sem = AppSemanticColors.of(context);
    final overdue = group == TodoGroup.overdue;
    final accent = overdue
        ? sem.danger
        : group == TodoGroup.done
        ? scheme.outline
        : scheme.primary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          // 左侧小色条：与 SectionHeader 的左对齐/字阶一致，过期用 danger。
          Container(
            width: 4,
            height: 16,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: AppThemeTokens.of(context).radii.pillAll,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              group.label,
              key: Key('todo-section-${group.name}'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: overdue ? sem.danger : scheme.onSurface,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          AppBadge(
            label: '$count',
            tone: overdue ? AppBadgeTone.danger : AppBadgeTone.neutral,
          ),
        ],
      ),
    );
  }
}

class _TodoRow extends ConsumerWidget {
  const _TodoRow({required this.todo, required this.now});

  final Todo todo;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final sem = AppSemanticColors.of(context);
    final dueText = todoDueText(todo, now);
    final overdue = !todo.done && todoGroupOf(todo, now) == TodoGroup.overdue;
    final dueColor = overdue
        ? sem.danger
        : (todo.dueLabel?.trim().isNotEmpty == true
              ? theme.colorScheme.primary
              : theme.colorScheme.onSurfaceVariant);

    return AppCard(
      key: Key('todo-row-${todo.id}'),
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: EdgeInsets.zero,
      // 注意：整卡**不用** AppCard(onTap) 的 0.985 按压 —— 待办勾选是 100+/天
      // 的高频操作，不能带缩放动效；只有内容区（标题/备注/截止）用 InkWell 进编辑，
      // Checkbox 单独走自己的勾选反馈（无位移动画）。
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xs,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.sm,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              key: Key('todo-check-${todo.id}'),
              value: todo.done,
              onChanged: (value) => _toggle(context, ref, value ?? false),
            ),
            Expanded(
              child: InkWell(
                borderRadius: AppThemeTokens.of(context).radii.mdAll,
                onTap: () => showTodoEditor(context, todo: todo),
                child: Padding(
                  padding: const EdgeInsets.only(
                    top: AppSpacing.sm,
                    bottom: AppSpacing.xs,
                    right: AppSpacing.xs,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              todo.title,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                decoration: todo.done
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: todo.done
                                    ? theme.colorScheme.onSurfaceVariant
                                    : null,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          TodoPriorityBadge(
                            key: Key('todo-priority-${todo.id}'),
                            priority: todo.priority,
                          ),
                        ],
                      ),
                      if (todo.note?.trim().isNotEmpty == true)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.xs),
                          child: Text(
                            todo.note!.trim(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      if (dueText.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.xs),
                          child: Text(
                            dueText,
                            key: Key('todo-due-${todo.id}'),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: dueColor,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Icon(
                PhosphorRegular.caretRight,
                size: AppSizes.iconMd,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggle(BuildContext context, WidgetRef ref, bool done) async {
    try {
      await ref.read(todosProvider.notifier).setDone(todo.id, done);
    } catch (e) {
      if (!context.mounted) return;
      AppSnackBar.show(context, '更新失败：$e', tone: AppSnackTone.danger);
    }
  }
}

class _TodoEmpty extends StatelessWidget {
  const _TodoEmpty();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: EmptyState(
        key: const Key('todo-empty'),
        icon: PhosphorRegular.listChecks,
        title: '还没有待办',
        message: '点右下角「添加待办」，或在首页快速记一条。',
        nextHint: '点右下角「添加待办」，或回首页在待办卡里直接输入。',
      ),
    );
  }
}
