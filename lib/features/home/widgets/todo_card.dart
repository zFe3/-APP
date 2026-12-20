import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/route_observer.dart';
import '../../../data/db/app_database.dart';
import '../../../domain/todo.dart';
import '../../todo/todo_badge.dart';
import '../../todo/todo_editor_sheet.dart';
import '../../todo/todo_page.dart';

/// 首页「今天」待办卡：今天到期 + 逾期未完成（最多 3 条），可勾选、快速添加。
class HomeTodoCard extends ConsumerWidget {
  const HomeTodoCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final boardAsync = ref.watch(todoBoardProvider);
    final now = ref.watch(todoClockProvider)();

    return Card(
      key: const Key('home-todo-card'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.checklist_rounded,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  '待办',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                TextButton(
                  key: const Key('home-todo-view-all'),
                  onPressed: () => openTodoPage(context),
                  child: const Text('查看全部'),
                ),
              ],
            ),
            boardAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: LinearProgressIndicator(minHeight: 2),
              ),
              error: (e, _) => Row(
                children: [
                  Expanded(
                    child: Text(
                      '待办加载失败',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => ref.invalidate(todosProvider),
                    child: const Text('重试'),
                  ),
                ],
              ),
              data: (board) {
                final active = board.todayAndOverdue;
                final visible = active.take(3).toList();
                final remaining = active.length - visible.length;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (visible.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          '今天没有待办',
                          key: const Key('home-todo-empty'),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    else
                      for (final todo in visible)
                        _HomeTodoRow(todo: todo, now: now),
                    if (remaining > 0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '还有 $remaining 条',
                          key: const Key('home-todo-more'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    const SizedBox(height: 4),
                    _QuickAddTodo(),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeTodoRow extends ConsumerWidget {
  const _HomeTodoRow({required this.todo, required this.now});

  final Todo todo;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final dueText = todoDueText(todo, now);
    final overdue = todoGroupOf(todo, now) == TodoGroup.overdue;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 40,
          height: 40,
          child: Checkbox(
            key: Key('home-todo-check-${todo.id}'),
            value: todo.done,
            onChanged: (value) => _toggle(context, ref, value ?? false),
          ),
        ),
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => showTodoEditor(context, todo: todo),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          todo.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      const SizedBox(width: 8),
                      TodoPriorityBadge(
                        key: Key('home-todo-priority-${todo.id}'),
                        priority: todo.priority,
                      ),
                    ],
                  ),
                  if (dueText.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        dueText,
                        key: Key('home-todo-due-${todo.id}'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: overdue
                              ? theme.colorScheme.error
                              : (todo.dueLabel?.trim().isNotEmpty == true
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurfaceVariant),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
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

class _QuickAddTodo extends ConsumerStatefulWidget {
  @override
  ConsumerState<_QuickAddTodo> createState() => _QuickAddTodoState();
}

class _QuickAddTodoState extends ConsumerState<_QuickAddTodo>
    with RouteAware, WidgetsBindingObserver {
  final _ctrl = TextEditingController();
  late final FocusNode _focusNode;
  Route<dynamic>? _subscribedRoute;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode(debugLabel: 'home-todo-quick-add');
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null && !identical(route, _subscribedRoute)) {
      appRouteObserver.unsubscribe(this);
      _subscribedRoute = route;
      appRouteObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    _focusNode.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  /// 退出快速添加编辑态：收起键盘，不再让焦点留在输入框上。
  ///
  /// 只清焦点、不清输入内容——误触别处时草稿还在，重新点输入框可继续写。
  void _dismiss() {
    if (_focusNode.hasFocus) _focusNode.unfocus();
  }

  @override
  void didPushNext() {
    // 首页被别的页面盖住：先把焦点收掉。否则返回时 Navigator 会恢复
    // 这个输入框的焦点，键盘自己又弹出来（R15 的「粘住」bug）。
    _dismiss();
  }

  @override
  void didPopNext() {
    // 兜底：个别平台/路径上返回时焦点仍可能被恢复，等这一帧结束再收一次。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _dismiss();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 切到后台/下拉通知栏等离开前台的情况：也退出编辑态，回来不自动弹键盘。
    if (state != AppLifecycleState.resumed) _dismiss();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final title = _ctrl.text.trim();
    if (title.isEmpty) return;
    final now = ref.read(todoClockProvider)();
    setState(() => _submitting = true);
    try {
      await ref
          .read(todosProvider.notifier)
          .add(
            title: title,
            startAt: todoMs(todoDateOnly(now)),
            dueAt: todoMs(todoDateOnly(now)),
          );
      if (!mounted) return;
      _ctrl.clear();
      _dismiss();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('添加失败：$e')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: const Key('home-todo-quick-add-field'),
      controller: _ctrl,
      focusNode: _focusNode,
      enabled: !_submitting,
      textInputAction: TextInputAction.done,
      onTapOutside: (_) => _dismiss(),
      onSubmitted: (_) => _submit(),
      decoration: InputDecoration(
        hintText: '添加今天的待办',
        isDense: true,
        prefixIcon: const Icon(Icons.add_task_outlined, size: 20),
        suffixIcon: IconButton(
          key: const Key('home-todo-quick-add-button'),
          tooltip: '添加待办',
          onPressed: _submitting ? null : _submit,
          icon: const Icon(Icons.add, size: 20),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
