import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/design_tokens.dart';
import '../../app/icons/unipage_icons.dart';
import '../../app/providers.dart';
import '../../app/shell_tab.dart';
import '../../app/widgets/app_widgets.dart';
import '../../data/db/app_database.dart';
import '../../domain/focus_timer.dart';
import '../../domain/todo.dart';
import '../focus/focus_controller.dart';
import '../focus/focus_page.dart';
import '../guide/guide_anchors.dart';
import '../guide/guide_content.dart';
import '../guide/guide_reveal.dart';
import '../help/help_content.dart';
import 'todo_badge.dart';
import 'todo_editor_sheet.dart';
import 'todo_week.dart';

/// 打开待办页：壳层内切到「待办」Tab；不在壳层（独立 pump/旧测试）时回退 push。
Future<void> openTodoPage(BuildContext context) async {
  if (openShellTab(context, ShellTab.todo)) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const TodoPage()),
  );
}

/// 待办 Tab 根页（Mochi）：顶栏 `?` + `+` 与大标题「待办」；正文依次是
/// 专注小条（专注归待办）、本周进度、以及「今天 / 接下来 / 已完成」三组清单。
///
/// 数据口径不变：仍由 `todoBoardProvider` / `todosProvider` / `todoClockProvider`
/// 提供；新增/编辑/完成/删除/起止选择仍走 `todo_editor_sheet.dart`。
/// - 今天 = 逾期 + 今天（逾期在前）；
/// - 接下来 = 以后（未来才开始；兼容旧「明天 / 无日期」若非空也归入）；
/// - 已完成 = 已完成。
class TodoPage extends ConsumerStatefulWidget {
  const TodoPage({super.key});

  @override
  ConsumerState<TodoPage> createState() => _TodoPageState();
}

class _TodoPageState extends ConsumerState<TodoPage> {
  /// 主滚动控制器：`GuideScrollArea` 登记它，引导蒙层上的纵向拖动会转发过来。
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _openFocus() async {
    await openFocusPage(context);
    if (!mounted) return;
    // D5：从专注页返回后刷新今日统计（专注到点时控制器也会 invalidate，这里兜底）。
    ref.invalidate(focusTodaySummaryProvider);
  }

  @override
  Widget build(BuildContext context) {
    final boardAsync = ref.watch(todoBoardProvider);
    final now = ref.watch(todoClockProvider)();
    final subtitle = boardAsync.when(
      data: (board) =>
          '${board.active.length} 项待办 · 今天 ${board.todayAndOverdue.length} 项 · 已完成 ${board.done.length} 项',
      loading: () => '正在读取待办…',
      error: (_, _) => '待办读取失败',
    );

    return Scaffold(
      key: const Key('todo-page'),
      appBar: AppPageAppBar(
        title: const Text('Unipage'),
        helpPage: HelpPage.todo,
        actions: [
          // `+` 放顶栏（保留 key `todo-add-fab` 兼容旧测试的 tap）；不再用旧
          // `FloatingActionButton.extended`。
          MochiCircleIconButton(
            key: const Key('todo-add-fab'),
            icon: UnipageIcons.plus,
            tooltip: '添加待办',
            onPressed: () => showTodoEditor(context),
          ),
        ],
      ),
      // 引导：登记主滚动体；专注小条 / 本周进度在列表顶部，切到待办 Tab 即可见。
      body: GuideScrollArea(
        page: GuideStepPage.todo,
        controller: _scroll,
        child: MochiLargeTitlePage(
          title: '待办',
          subtitle: subtitle,
          subtitleKey: const Key('todo-summary'),
          child: boardAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(
              child: MochiErrorState(
                title: '待办加载失败',
                message: '$e',
                onRetry: () => ref.invalidate(todosProvider),
              ),
            ),
            data: (board) => _TodoBody(
              board: board,
              now: now,
              scroll: _scroll,
              onOpenFocus: () => unawaited(_openFocus()),
            ),
          ),
        ),
      ),
    );
  }
}

/// 数据态正文：专注小条 + 本周进度 + 三组清单（空库也保留两条顶部卡片与空态）。
class _TodoBody extends StatelessWidget {
  const _TodoBody({
    required this.board,
    required this.now,
    required this.scroll,
    required this.onOpenFocus,
  });

  final TodoBoard board;
  final DateTime now;
  final ScrollController scroll;
  final VoidCallback onOpenFocus;

  List<Todo> get _allTodos => <Todo>[
    ...board.overdue,
    ...board.today,
    ...board.tomorrow,
    ...board.later,
    ...board.noDate,
    ...board.done,
  ];

  /// 「接下来」= 以后（未来才开始）；旧「明天 / 无日期」若仍有数据也并入，
  /// 组内保持 `groupTodos` 的排序口径（优先级 → 截止 → 创建 → id）。
  List<Todo> get _laterItems {
    final items = <Todo>[...board.later, ...board.tomorrow, ...board.noDate];
    items.sort(compareTodosForGroup);
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final sections = <({String id, String title, List<Todo> items})>[
      (id: 'today', title: '今天', items: [...board.overdue, ...board.today]),
      (id: 'later', title: '接下来', items: _laterItems),
      (id: 'done', title: '已完成', items: board.done),
    ];
    final isEmpty = sections.every((section) => section.items.isEmpty);

    return ValueListenableBuilder<double>(
      valueListenable: guideCardBottomInset,
      builder: (context, inset, _) => ListView(
        key: const Key('todo-list'),
        controller: scroll,
        // 列表不长（顶部两条卡片 + 最多几组）：整页常驻，引导锚点与滚动定位稳定。
        scrollCacheExtent: const ScrollCacheExtent.pixels(1600),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.sm,
          AppSpacing.page,
          96 + inset,
        ),
        children: [
          _FocusStrip(onStart: onOpenFocus),
          const SizedBox(height: AppSpacing.sm),
          _WeekProgress(todos: _allTodos, now: now),
          if (isEmpty)
            const _TodoEmpty()
          else ...[
            for (final section in sections)
              if (section.items.isNotEmpty) ...[
                _SectionHeader(
                  titleKey: Key('todo-section-${section.id}'),
                  title: section.title,
                  count: section.items.length,
                ),
                MochiListSection(
                  children: [
                    for (final todo in section.items)
                      _TodoRow(todo: todo, now: now),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            const SizedBox(height: AppSpacing.xl),
          ],
        ],
      ),
    );
  }
}

/// 专注小条（D5）：绿色 28dp 计时块 + `专注钟 · 25:00` + 今日统计 + `开始`。
///
/// - `25:00` 取 `FocusController` 当前专注时长（默认 25 分钟，用户改过预设/自定义
///   后跟随真实值），不写死数字；
/// - 副文取 `focusTodaySummaryProvider`：有今日完成记录显示 `今天 N 次 · 共 X 分钟`，
///   否则显示「一段不被打扰的时间」；
/// - 整条与 `开始` 都进入专注页；返回由页面 invalidate 今日统计（D5）。
class _FocusStrip extends ConsumerWidget {
  const _FocusStrip({required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    final focusState = ref.watch(focusControllerProvider);
    final summaryAsync = ref.watch(focusTodaySummaryProvider);
    final clockText = formatFocusClock(
      Duration(minutes: focusState.focusMinutes),
    );
    final statsText = summaryAsync.when(
      data: (summary) =>
          summary.isEmpty ? '一段不被打扰的时间' : summary.cardLabel,
      loading: () => '一段不被打扰的时间',
      error: (_, _) => '一段不被打扰的时间',
    );

    return GuideAnchor(
      id: GuideAnchorIds.todoFocusStrip,
      child: MochiGroupCard(
        key: const Key('todo-focus-strip'),
        onTap: onStart,
        padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
        child: Row(
          children: [
            const MochiIconBlock(
              icon: UnipageIcons.timer,
              tone: MochiIconTone.green,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '专注钟 · $clockText',
                    key: const Key('todo-focus-title'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: mochi.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    statsText,
                    key: const Key('todo-focus-stats'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      color: mochi.ink2,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            MochiPillButton(
              key: const Key('todo-focus-start'),
              icon: UnipageIcons.play,
              label: '开始',
              tone: MochiPillTone.primary,
              onPressed: onStart,
            ),
          ],
        ),
      ),
    );
  }
}

/// 本周进度：动态派生自本周相关待办（见 `todo_week.dart` 口径与注释）。
class _WeekProgress extends StatelessWidget {
  const _WeekProgress({required this.todos, required this.now});

  final List<Todo> todos;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    final progress = todoWeekProgress(todos, now);

    return GuideAnchor(
      id: GuideAnchorIds.todoProgress,
      child: MochiGroupCard(
        key: const Key('todo-week-progress'),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '本周进度',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: mochi.ink,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  progress.label,
                  key: const Key('todo-week-progress-text'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: mochi.ink2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                key: const Key('todo-week-progress-bar'),
                value: progress.ratio,
                minHeight: 6,
                backgroundColor: mochi.track,
                color: mochi.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 分组头：标题 13.5/600 + 右侧 `N 项` 小字；标题 Key 挂在 `Text` 上。
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.titleKey,
    required this.title,
    required this.count,
  });

  final Key titleKey;
  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              key: titleKey,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: mochi.ink,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            '$count 项',
            maxLines: 1,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 11,
              color: mochi.ink2,
            ),
          ),
        ],
      ),
    );
  }
}

/// 待办行（Mochi）：左侧 28dp 绿色图标块 + 标题/备注/截止 + 优先级徽标 +
/// 右侧圆形完成按钮 + chevron；整卡 `AppCard`（`onTap == null`，不做 0.985 按压），
/// 只有内容区 InkWell 进编辑（勾选是高频操作，不连带缩放）。
class _TodoRow extends ConsumerWidget {
  const _TodoRow({required this.todo, required this.now});

  final Todo todo;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final tokens = AppThemeTokens.of(context);
    final mochi = tokens.mochi;
    final sem = tokens.semantic;
    final dueText = todoDueText(todo, now);
    final group = todoGroupOf(todo, now);
    final overdue = !todo.done && group == TodoGroup.overdue;
    final hasDueLabel = todo.dueLabel?.trim().isNotEmpty ?? false;
    final dueColor = overdue
        ? sem.danger
        : (hasDueLabel ? theme.colorScheme.primary : mochi.ink2);
    final note = todo.note?.trim() ?? '';
    final icon = todo.done
        ? UnipageIcons.checkCircle
        : switch (group) {
            TodoGroup.overdue => UnipageIcons.clock,
            TodoGroup.later => UnipageIcons.edit,
            _ => UnipageIcons.checkSquare,
          };

    return AppCard(
      key: Key('todo-row-${todo.id}'),
      padding: EdgeInsets.zero,
      margin: EdgeInsets.zero,
      radius: 0,
      // 注意：整卡**不用** AppCard(onTap) 的 0.985 按压 —— 待办勾选是 100+/天
      // 的高频操作，不能带缩放动效；只有内容区（图标/标题/备注/截止）用 InkWell
      // 进编辑，完成按钮单独走自己的勾选反馈（无位移动画）。
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => showTodoEditor(context, todo: todo),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 9, 6, 9),
                child: Row(
                  children: [
                    MochiIconBlock(icon: icon, tone: MochiIconTone.green),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  todo.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: todo.done ? mochi.ink2 : mochi.ink,
                                    decoration: todo.done
                                        ? TextDecoration.lineThrough
                                        : null,
                                    decorationColor: mochi.ink2,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              TodoPriorityBadge(
                                key: Key('todo-priority-${todo.id}'),
                                priority: todo.priority,
                              ),
                            ],
                          ),
                          if (note.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                note,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 11,
                                  color: mochi.ink2,
                                ),
                              ),
                            ),
                          if (dueText.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                dueText,
                                key: Key('todo-due-${todo.id}'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: dueColor,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          _TodoCheckButton(
            todo: todo,
            onToggle: (done) => _toggle(context, ref, done),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Icon(
              UnipageIcons.chevronRight,
              size: 15,
              color: mochi.ink3,
            ),
          ),
        ],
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

/// 圆形完成按钮：未完成 = 空心圆；完成 = 绿色实心圆 + 勾（视觉 22dp，热区 48dp）。
/// 点击只切换完成状态，不触发编辑；Key `todo-check-<id>` 挂在本按钮上。
class _TodoCheckButton extends StatelessWidget {
  const _TodoCheckButton({required this.todo, required this.onToggle});

  final Todo todo;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final mochi = AppThemeTokens.of(context).mochi;
    final done = todo.done;
    return Semantics(
      button: true,
      label: done ? '标记为未完成：${todo.title}' : '标记为完成：${todo.title}',
      child: InkResponse(
        key: Key('todo-check-${todo.id}'),
        onTap: () => onToggle(!done),
        radius: 24,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: done
                ? Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: mochi.green,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      UnipageIcons.check,
                      size: 13,
                      color: mochi.onIconBlock,
                    ),
                  )
                : Icon(
                    UnipageIcons.square,
                    size: 22,
                    color: mochi.ink3,
                  ),
          ),
        ),
      ),
    );
  }
}

/// 空态：顶部专注小条与本周进度仍在（引导步骤在待办 Tab 上有锚点），
/// 清单区显示空态；入口文案已改成顶栏 `＋` / 今天页待办卡。
class _TodoEmpty extends StatelessWidget {
  const _TodoEmpty();

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      key: Key('todo-empty'),
      icon: UnipageIcons.tasks,
      title: '还没有待办',
      message: '点右上角「＋」新建；也可以在底栏「今天」的待办卡里快速记一条。',
      nextHint: '点右上角「＋」添加第一条待办；点上面的专注小条，开始一段不被打扰的时间。',
    );
  }
}
