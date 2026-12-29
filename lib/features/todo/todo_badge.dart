import 'package:material_ui/material_ui.dart';

import '../../app/design_tokens.dart';
import '../../app/widgets/app_widgets.dart';
import '../../domain/todo.dart';

/// 优先级对应的语义色（高 = 红 / 中 = 橙 / 低 = 灰），亮暗随主题切换。
///
/// 仅给需要单色色点/图标的调用方；行内优先级标签由 [TodoPriorityBadge] 的
/// Mochi 软色胶囊呈现（软底 + 可读 ink，不描边、无阴影）。
Color todoPriorityColor(ThemeData theme, int priority) {
  final tokens = theme.extension<AppThemeTokens>();
  final sem = theme.extension<AppSemanticColors>();
  final mochi = tokens?.mochi;
  return switch (TodoPriority.fromValue(priority)) {
    TodoPriority.high => sem?.danger ?? theme.colorScheme.error,
    TodoPriority.medium => sem?.orangeInk ?? theme.colorScheme.tertiary,
    TodoPriority.low => mochi?.ink2 ?? theme.colorScheme.outline,
  };
}

/// 待办条目上的优先级标记：高 / 中 / 低。
///
/// Mochi 视觉：高 = 红（danger 软色）、中 = 橙（warning 软色）、低 = 灰（neutral
/// 软色）的软色标签。Key 由调用方挂在组件外层（`todo-priority-<id>`、
/// `home-todo-priority-<id>`），文案与颜色语义保持不变。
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
        TodoPriority.low => AppBadgeTone.neutral,
      },
    );
  }
}
