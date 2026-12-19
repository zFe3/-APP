import 'package:material_ui/material_ui.dart';

import '../../domain/todo.dart';

Color todoPriorityColor(ThemeData theme, int priority) =>
    switch (TodoPriority.fromValue(priority)) {
      TodoPriority.high => theme.colorScheme.error,
      TodoPriority.medium => theme.colorScheme.tertiary,
      TodoPriority.low => theme.colorScheme.outline,
    };

/// 待办条目上的优先级标记：高 / 中 / 低。
class TodoPriorityBadge extends StatelessWidget {
  const TodoPriorityBadge({super.key, required this.priority});

  final int priority;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = TodoPriority.fromValue(priority);
    final color = todoPriorityColor(theme, priority);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        p.label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
