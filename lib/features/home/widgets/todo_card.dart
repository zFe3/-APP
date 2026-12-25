import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/icons/phosphor_icons.dart';

import '../../../app/design_tokens.dart';
import '../../../app/providers.dart';
import '../../../app/route_observer.dart';
import '../../../app/widgets/app_widgets.dart';
import '../../../data/db/app_database.dart';
import '../../../domain/day_agenda.dart';
import '../../../domain/todo.dart';
import '../../todo/todo_badge.dart';
import '../../todo/todo_editor_sheet.dart';
import '../../todo/todo_page.dart';

/// 首页「今天 / 明天」聚合卡：今日课程 + 待办（按时间混排，可勾选/快速添加）；
/// 明天只读预览（明日课程 + 明天到期待办）。
class HomeTodoCard extends ConsumerStatefulWidget {
  const HomeTodoCard({super.key});

  @override
  ConsumerState<HomeTodoCard> createState() => _HomeTodoCardState();
}

class _HomeTodoCardState extends ConsumerState<HomeTodoCard> {
  bool _showTomorrow = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final agendaAsync = ref.watch(dayAgendaProvider);
    final now = ref.watch(todoClockProvider)();

    return AppCard(
      key: const Key('home-todo-card'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _AgendaHeader(
            showTomorrow: _showTomorrow,
            onSelect: (tomorrow) {
              if (_showTomorrow == tomorrow) return;
              setState(() => _showTomorrow = tomorrow);
            },
          ),
          agendaAsync.when(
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
                      color: AppSemanticColors.of(context).danger,
                    ),
                  ),
                ),
                PressScale(
                  child: TextButton(
                    onPressed: () => ref.invalidate(todosProvider),
                    child: const Text('重试'),
                  ),
                ),
              ],
            ),
            data: (pair) {
              final agenda = _showTomorrow ? pair.tomorrow : pair.today;
              return _AgendaBody(
                agenda: agenda,
                isToday: !_showTomorrow,
                now: now,
              );
            },
          ),
        ],
      ),
    );
  }
}

/// 卡头：分段「今天 | 明天」+ 右侧「查看全部」（两档都显示）。
class _AgendaHeader extends StatelessWidget {
  const _AgendaHeader({required this.showTomorrow, required this.onSelect});

  final bool showTomorrow;
  final ValueChanged<bool> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(
          PhosphorRegular.listChecks,
          size: 20,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(width: AppSpacing.sm),
        _AgendaTab(
          key: const Key('home-agenda-tab-today'),
          label: '今天',
          selected: !showTomorrow,
          onTap: () => onSelect(false),
        ),
        const SizedBox(width: AppSpacing.xs),
        _AgendaTab(
          key: const Key('home-agenda-tab-tomorrow'),
          label: '明天',
          selected: showTomorrow,
          onTap: () => onSelect(true),
        ),
        const Spacer(),
        PressScale(
          child: TextButton(
            key: const Key('home-todo-view-all'),
            onPressed: () => openTodoPage(context),
            child: const Text('查看全部'),
          ),
        ),
      ],
    );
  }
}

/// 分段按钮的一档：选中的实心主色胶囊，未选中的太阳底 + 描边。
class _AgendaTab extends StatelessWidget {
  const _AgendaTab({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = AppThemeTokens.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: tokens.radii.pillAll,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? scheme.primary : scheme.surfaceContainer,
            borderRadius: tokens.radii.pillAll,
            border: selected ? null : Border.all(color: scheme.outlineVariant),
          ),
          child: Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
              height: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}

/// 卡片正文：今天（可勾选/快速添加）或明天（只读）的课程与待办。
class _AgendaBody extends StatelessWidget {
  const _AgendaBody({
    required this.agenda,
    required this.isToday,
    required this.now,
  });

  final DayAgenda agenda;
  final bool isToday;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hintColor = theme.colorScheme.onSurfaceVariant;
    final children = <Widget>[];

    Widget hint(String text, Key key) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Text(
        text,
        key: key,
        style: theme.textTheme.bodyMedium?.copyWith(color: hintColor),
      ),
    );

    Widget more(String text, Key key) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text(
        text,
        key: key,
        style: theme.textTheme.bodySmall?.copyWith(color: hintColor),
      ),
    );

    void addEntries() {
      for (final entry in agenda.entries) {
        final course = entry.course;
        if (course != null) {
          children.add(_AgendaCourseRow(course: course));
        } else {
          final todo = entry.todo!;
          children.add(
            _HomeTodoRow(
              todo: todo,
              now: now,
              readOnly: !isToday,
              overdue: agenda.isOverdue(todo),
              showOverdueTag: agenda.showsOverdueTag(todo),
            ),
          );
        }
      }
    }

    if (!isToday) {
      if (!agenda.hasCourses && !agenda.hasTodos) {
        children.add(
          hint('明天没课，也没有待办', const Key('home-agenda-empty-tomorrow')),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        );
      }
      if (!agenda.hasCourses) {
        children.add(
          hint('明天没课', const Key('home-agenda-empty-tomorrow-courses')),
        );
      }
      addEntries();
      if (agenda.remainingCourses > 0) {
        children.add(
          more(
            '还有 ${agenda.remainingCourses} 节课',
            const Key('home-agenda-more-courses'),
          ),
        );
      }
      if (agenda.remainingTodos > 0) {
        children.add(
          more('还有 ${agenda.remainingTodos} 条', const Key('home-todo-more')),
        );
      }
      if (!agenda.hasTodos) {
        children.add(
          hint('明天没有待办', const Key('home-agenda-empty-tomorrow-todos')),
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      );
    }

    if (!agenda.hasCourses) {
      children.add(hint('今天没课', const Key('home-agenda-empty-today-courses')));
    }
    addEntries();
    if (agenda.remainingCourses > 0) {
      children.add(
        more(
          '还有 ${agenda.remainingCourses} 节课',
          const Key('home-agenda-more-courses'),
        ),
      );
    }
    if (agenda.remainingTodos > 0) {
      children.add(
        more('还有 ${agenda.remainingTodos} 条', const Key('home-todo-more')),
      );
    }
    if (!agenda.hasTodos) {
      children.add(hint('今天没有待办', const Key('home-todo-empty')));
    }
    children.add(const SizedBox(height: AppSpacing.xs));
    children.add(_QuickAddTodo());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

/// 课程行：`HH:mm` + 课名 + 教室（非空才出）+ 节次（推不出不显示）。
class _AgendaCourseRow extends StatelessWidget {
  const _AgendaCourseRow({required this.course});

  final DayAgendaCourse course;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final period = course.periodText;
    final location = course.locationText;
    return Padding(
      key: Key('home-agenda-course-${course.slotId}'),
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 44,
            child: Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Text(
                course.clockText,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        course.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (period != null && period.isNotEmpty) ...[
                      const SizedBox(width: AppSpacing.sm),
                      AppBadge(label: period, tone: AppBadgeTone.outline),
                    ],
                  ],
                ),
                if (location != null && location.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Row(
                      children: [
                        Icon(
                          PhosphorRegular.mapPin,
                          size: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeTodoRow extends ConsumerWidget {
  const _HomeTodoRow({
    required this.todo,
    required this.now,
    this.readOnly = false,
    this.overdue = false,
    this.showOverdueTag = false,
  });

  final Todo todo;
  final DateTime now;

  /// 明天视图只读：无 Checkbox、行不可点开编辑。
  final bool readOnly;

  /// 本行是否按「已逾期」着 danger 色（由 `DayAgenda` 判定，UI 不自行比日期）。
  final bool overdue;

  /// 明天视图且 `due == 今天`：截止文案后加「已逾期」标签；已逾期（due < 今天）
  /// 的文案自带「已逾期 ·」前缀，不重复加标签。
  final bool showOverdueTag;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final sem = AppSemanticColors.of(context);
    final dueText = todoDueText(todo, now);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                todo.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            TodoPriorityBadge(
              key: Key('home-todo-priority-${todo.id}'),
              priority: todo.priority,
            ),
          ],
        ),
        if (dueText.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: 2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  dueText,
                  key: Key('home-todo-due-${todo.id}'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: overdue
                        ? sem.danger
                        : (todo.dueLabel?.trim().isNotEmpty == true
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurfaceVariant),
                  ),
                ),
                if (showOverdueTag)
                  AppBadge(
                    key: Key('home-agenda-overdue-tag-${todo.id}'),
                    label: '已逾期',
                    tone: AppBadgeTone.danger,
                  ),
              ],
            ),
          ),
      ],
    );

    if (readOnly) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(width: 40, height: 40),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: content,
            ),
          ),
        ],
      );
    }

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
            borderRadius: AppThemeTokens.of(context).radii.smAll,
            onTap: () => showTodoEditor(context, todo: todo),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: content,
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
      AppSnackBar.show(context, '更新失败：$e', tone: AppSnackTone.danger);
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
      AppSnackBar.show(context, '添加失败：$e', tone: AppSnackTone.danger);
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
        prefixIcon: const Icon(PhosphorRegular.listPlus, size: 20),
        suffixIcon: IconButton(
          key: const Key('home-todo-quick-add-button'),
          tooltip: '添加待办',
          onPressed: _submitting ? null : _submit,
          icon: const Icon(PhosphorRegular.plus, size: 20),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
