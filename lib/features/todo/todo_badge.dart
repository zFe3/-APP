import 'package:material_ui/material_ui.dart';

import '../../app/widgets/app_widgets.dart';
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
    final p = TodoPriority.fromValue(priority);
    return AppBadge(
      label: p.label,
      tone: switch (p) {
        TodoPriority.high => AppBadgeTone.danger,
        TodoPriority.medium => AppBadgeTone.warning,
        TodoPriority.low => AppBadgeTone.outline,
      },
    );
  }
}
