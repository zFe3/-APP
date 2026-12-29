import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/design_tokens.dart';
import '../../../app/icons/unipage_icons.dart';
import '../../../app/providers.dart';
import '../../../app/route_observer.dart';
import '../../../app/widgets/app_widgets.dart';
import '../../../data/db/app_database.dart';
import '../../../domain/day_agenda.dart';
import '../../../domain/todo.dart';
import '../../todo/todo_badge.dart';
import '../../todo/todo_editor_sheet.dart';
import '../../todo/todo_page.dart';

/// 首页「今日安排」聚合卡：今日课程 + 待办（按时间混排，可勾选/快速添加）；
/// 明天只读预览（明日课程 + 明天到期待办）。
///
/// Mochi 结构：分区头（今日安排 + 今天|明天分段）外置，卡内是 28dp 图标块行；
/// 保留 B2 的聚合/逾期标签/截断/快速添加/整行编辑语义与全部既有 Key。
class HomeTodoCard extends ConsumerStatefulWidget {
  const HomeTodoCard({super.key});

  @override
  ConsumerState<HomeTodoCard> createState() => _HomeTodoCardState();
}

class _HomeTodoCardState extends ConsumerState<HomeTodoCard> {
  bool _showTomorrow = false;

  @override
  Widget build(BuildContext context) {
    final mochi = AppThemeTokens.of(context).mochi;
    final agendaAsync = ref.watch(dayAgendaProvider);
    final now = ref.watch(todoClockProvider)();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _AgendaHeader(
          showTomorrow: _showTomorrow,
          onSelect: (tomorrow) {
            if (_showTomorrow == tomorrow) return;
            setState(() => _showTomorrow = tomorrow);
          },
        ),
        MochiGroupCard(
          key: const Key('home-todo-card'),
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              agendaAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                  child: LinearProgressIndicator(minHeight: 2),
                ),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '待办加载失败',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: AppSemanticColors.of(context).danger,
                              ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => ref.invalidate(todosProvider),
                        child: const Text('重试'),
                      ),
                    ],
                  ),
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
              Divider(
                height: 1,
                thickness: 1,
                indent: 14,
                endIndent: 14,
                color: mochi.divider,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: TextButton(
                    key: const Key('home-todo-view-all'),
                    onPressed: () => openTodoPage(context),
                    child: const Text('查看全部'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 卡头：`今日安排` + Mochi 分段「今天 | 明天」。
class _AgendaHeader extends StatelessWidget {
  const _AgendaHeader({required this.showTomorrow, required this.onSelect});

  final bool showTomorrow;
  final ValueChanged<bool> onSelect;

  @override
  Widget build(BuildContext context) {
    return SectionHeader(
      title: '今日安排',
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      trailing: SizedBox(
        width: 112,
        child: MochiSegmented(
          labels: const ['今天', '明天'],
          selectedIndex: showTomorrow ? 1 : 0,
          itemKeys: const [
            Key('home-agenda-tab-today'),
            Key('home-agenda-tab-tomorrow'),
          ],
          onChanged: (index) => onSelect(index == 1),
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
    final mochi = AppThemeTokens.of(context).mochi;
    final hintColor = mochi.ink2;
    final children = <Widget>[];
    final rows = <Widget>[];

    Widget hint(String text, Key key) => Padding(
      padding: const EdgeInsets.fromLTRB(52, 10, 14, 10),
      child: Text(
        text,
        key: key,
        style: theme.textTheme.bodyMedium?.copyWith(color: hintColor),
      ),
    );

    Widget more(String text, Key key) => Padding(
      padding: const EdgeInsets.fromLTRB(52, 2, 14, 8),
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
          rows.add(_AgendaCourseRow(course: course));
        } else {
          final todo = entry.todo!;
          rows.add(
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

    void addRows() {
      for (var i = 0; i < rows.length; i++) {
        if (i > 0) {
          children.add(
            Divider(height: 1, thickness: 1, indent: 52, color: mochi.divider),
          );
        }
        children.add(rows[i]);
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
      addRows();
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
    addRows();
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
    children.add(
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
        child: _QuickAddTodo(),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

/// 课程行：28dp 蓝 calendar 块 + 课名 + `08:00 · 综合楼 201` + 节次徽标。
class _AgendaCourseRow extends StatelessWidget {
  const _AgendaCourseRow({required this.course});

  final DayAgendaCourse course;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    final period = course.periodText;
    final location = course.locationText;
    final subStyle = theme.textTheme.bodySmall?.copyWith(color: mochi.ink2);

    final subtitle = location == null || location.isEmpty
        ? Text(course.clockText, style: subStyle, maxLines: 1)
        : Row(
            children: [
              Text(course.clockText, style: subStyle),
              Text(' · ', style: subStyle),
              Flexible(
                child: Text(
                  location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: subStyle,
                ),
              ),
            ],
          );

    return _MochiAgendaRow(
      key: Key('home-agenda-course-${course.slotId}'),
      leading: const MochiIconBlock(
        icon: UnipageIcons.calendar,
        tone: MochiIconTone.blue,
      ),
      title: course.title,
      subtitle: subtitle,
      trailing: period == null || period.isEmpty
          ? null
          : AppBadge(label: period, tone: AppBadgeTone.outline),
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

  /// 明天视图只读：无勾选、行不可点开编辑。
  final bool readOnly;

  /// 本行是否按「已逾期」着 danger 色（由 `DayAgenda` 判定，UI 不自行比日期）。
  final bool overdue;

  /// 明天视图且 `due == 今天`：截止文案后加「已逾期」标签；已逾期（due < 今天）
  /// 的文案自带「已逾期 ·」前缀，不重复加标签。
  final bool showOverdueTag;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    final sem = AppSemanticColors.of(context);
    final dueText = todoDueText(todo, now);
    final dueLabel = todo.dueLabel?.trim() ?? '';
    final dueColor = overdue
        ? sem.danger
        : (dueLabel.isNotEmpty ? mochi.primaryText : mochi.ink2);
    // 「到期」后缀单独成 Text：视觉上 `今天 18:00 到期`，同时保留
    // `home-todo-due-<id>` 上的截止文案本身（B2 既有口径/断言不变）。
    final showDueSuffix = dueText.isNotEmpty && !overdue && dueLabel.isEmpty;

    Widget? subtitle;
    if (dueText.isNotEmpty) {
      subtitle = Wrap(
        spacing: 4,
        runSpacing: 2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            dueText,
            key: Key('home-todo-due-${todo.id}'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: dueColor,
              fontWeight: overdue ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
          if (showDueSuffix)
            Text(
              '到期',
              style: theme.textTheme.bodySmall?.copyWith(color: dueColor),
            ),
          if (showOverdueTag)
            AppBadge(
              key: Key('home-agenda-overdue-tag-${todo.id}'),
              label: '已逾期',
              tone: AppBadgeTone.danger,
            ),
        ],
      );
    }

    final trailing = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TodoPriorityBadge(
          key: Key('home-todo-priority-${todo.id}'),
          priority: todo.priority,
        ),
        if (!readOnly) ...[
          const SizedBox(width: 2),
          Icon(UnipageIcons.chevronRight, size: 15, color: mochi.ink3),
        ],
      ],
    );

    // 48dp 热区：图标块居中；只读视图用同宽占位，行对齐一致。
    final Widget leading;
    if (readOnly) {
      leading = const SizedBox(
        width: 48,
        height: 48,
        child: Center(
          child: MochiIconBlock(
            icon: UnipageIcons.checkSquare,
            tone: MochiIconTone.green,
          ),
        ),
      );
    } else {
      leading = SizedBox(
        width: 48,
        height: 48,
        child: Semantics(
          button: true,
          label: todo.done ? '标记为未完成' : '完成 ${todo.title}',
          child: InkWell(
            key: Key('home-todo-check-${todo.id}'),
            customBorder: const CircleBorder(),
            onTap: () => _toggle(context, ref, !todo.done),
            child: const Center(
              child: MochiIconBlock(
                icon: UnipageIcons.checkSquare,
                tone: MochiIconTone.green,
              ),
            ),
          ),
        ),
      );
    }

    return _MochiAgendaRow(
      leading: leading,
      leadingGap: 0,
      padding: const EdgeInsets.fromLTRB(4, 6, 14, 6),
      title: todo.title,
      subtitle: subtitle,
      trailing: trailing,
      onTap: readOnly ? null : () => showTodoEditor(context, todo: todo),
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

/// Mochi 行骨架：图标块（或 48dp 可点区）+ 标题 13.5/600 + 副文 11/400 + 尾部。
class _MochiAgendaRow extends StatelessWidget {
  const _MochiAgendaRow({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.leadingGap = 10,
    this.padding = const EdgeInsets.fromLTRB(14, 8, 14, 8),
  });

  final Widget leading;
  final String title;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final double leadingGap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    final content = Row(
      children: [
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: mochi.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (subtitle != null)
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: subtitle!,
                ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: AppSpacing.sm),
          trailing!,
        ],
      ],
    );

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: padding,
        child: Row(
          children: [
            leading,
            if (leadingGap > 0) SizedBox(width: leadingGap),
            Expanded(
              child: onTap == null
                  ? content
                  : InkWell(
                      onTap: onTap,
                      borderRadius: BorderRadius.circular(12),
                      child: content,
                    ),
            ),
          ],
        ),
      ),
    );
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
        prefixIcon: const Icon(UnipageIcons.tasks, size: 20),
        suffixIcon: IconButton(
          key: const Key('home-todo-quick-add-button'),
          tooltip: '添加待办',
          onPressed: _submitting ? null : _submit,
          icon: const Icon(UnipageIcons.plus, size: 20),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
