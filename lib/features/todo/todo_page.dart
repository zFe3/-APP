import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../data/db/app_database.dart';
import '../../domain/todo.dart';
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
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('待办')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('todo-add-fab'),
        onPressed: () => showTodoEditor(context),
        icon: const Icon(Icons.add),
        label: const Text('添加待办'),
      ),
      body: boardAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 36),
                const SizedBox(height: 10),
                Text('待办加载失败', style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  '$e',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => ref.invalidate(todosProvider),
                  child: const Text('重试'),
                ),
              ],
            ),
          ),
        ),
        data: (board) => board.isEmpty
            ? const _TodoEmpty()
            : ListView(
                key: const Key('todo-list'),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: [
                  for (final entry in _sections(board))
                    if (entry.$2.isNotEmpty) ...[
                      _SectionHeader(group: entry.$1, count: entry.$2.length),
                      for (final todo in entry.$2)
                        _TodoRow(todo: todo, now: now),
                      const SizedBox(height: 8),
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
      child: Row(
        children: [
          Text(
            group.label,
            key: Key('todo-section-${group.name}'),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: group == TodoGroup.overdue
                  ? theme.colorScheme.error
                  : null,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$count',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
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
    final dueText = todoDueText(todo, now);
    final overdue = !todo.done && todoGroupOf(todo, now) == TodoGroup.overdue;
    final dueColor = overdue
        ? theme.colorScheme.error
        : (todo.dueLabel?.trim().isNotEmpty == true
              ? theme.colorScheme.primary
              : theme.colorScheme.onSurfaceVariant);

    return Card(
      key: Key('todo-row-${todo.id}'),
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => showTodoEditor(context, todo: todo),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 12, 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                key: Key('todo-check-${todo.id}'),
                value: todo.done,
                onChanged: (value) => _toggle(context, ref, value ?? false),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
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
                          const SizedBox(width: 8),
                          TodoPriorityBadge(
                            key: Key('todo-priority-${todo.id}'),
                            priority: todo.priority,
                          ),
                        ],
                      ),
                      if (todo.note?.trim().isNotEmpty == true)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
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
                          padding: const EdgeInsets.only(top: 4),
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
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Icon(Icons.chevron_right, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _toggle(BuildContext context, WidgetRef ref, bool done) async {
    try {
      await ref.read(todosProvider.notifier).setDone(todo.id, done);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('更新失败：$e')));
    }
  }
}

class _TodoEmpty extends StatelessWidget {
  const _TodoEmpty();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      key: const Key('todo-empty'),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.checklist_rounded,
              size: 48,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(height: 12),
            Text('还没有待办', style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(
              '点右下角「添加待办」，或在首页快速记一条。',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
