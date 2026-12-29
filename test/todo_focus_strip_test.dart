import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/app_theme.dart';
import 'package:student_overview/app/icons/unipage_icons.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/app/widgets/app_widgets.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/focus_repository.dart';
import 'package:student_overview/data/repositories/todo_repository.dart';
import 'package:student_overview/domain/todo.dart';
import 'package:student_overview/features/focus/focus_controller.dart';
import 'package:student_overview/features/focus/focus_page.dart';
import 'package:student_overview/features/guide/guide_anchors.dart';
import 'package:student_overview/features/guide/guide_content.dart';
import 'package:student_overview/features/guide/guide_reveal.dart';
import 'package:student_overview/features/todo/todo_page.dart';
import 'package:student_overview/features/todo/todo_week.dart';

import 'support/focus_fakes.dart';

/// R28 阶段二 2B：待办（专注小条 + 本周进度 + 三组清单）+ 专注页 Mochi 验收。
///
/// 只覆盖本手名下的新契约：顶栏 `?` / `+`、专注小条（今日统计与返回刷新）、
/// 本周进度（动态派生 + 纯函数边界）、今天/接下来/已完成分组、勾选/编辑/删除、
/// 空态/错误态、320×480 / 360×800 / 暗色无溢出，以及专注页皮肤不破旧结构。
void main() {
  late AppDatabase db;
  late DateTime now;
  late FakeFocusAlertPlatform alert;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    now = DateTime(2026, 12, 21, 10); // 周一
    alert = FakeFocusAlertPlatform();
  });

  tearDown(() async {
    await db.close();
  });

  void useSize(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> pumpTodo(
    WidgetTester tester, {
    Size size = const Size(420, 950),
    ThemeData? theme,
    AsyncValue<TodoBoard>? board,
  }) async {
    useSize(tester, size);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          dbProvider.overrideWithValue(db),
          todoClockProvider.overrideWithValue(() => now),
          focusClockProvider.overrideWithValue(() => now),
          focusAlertPlatformProvider.overrideWithValue(alert),
          if (board != null) todoBoardProvider.overrideWithValue(board),
        ],
        child: MaterialApp(
          theme: theme ?? AppTheme.light(),
          home: const TodoPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpFocusPage(
    WidgetTester tester, {
    Size size = const Size(420, 950),
    ThemeData? theme,
  }) async {
    useSize(tester, size);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          dbProvider.overrideWithValue(db),
          focusClockProvider.overrideWithValue(() => now),
          focusAlertPlatformProvider.overrideWithValue(alert),
        ],
        child: MaterialApp(
          theme: theme ?? AppTheme.light(),
          home: const FocusPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// 造一段今天已完成（completed=true）的 25 分钟专注。
  Future<void> seedFocusSession() async {
    final repo = FocusRepository(db, clock: () => now);
    final id = await repo.startSession(startedAt: now, plannedMinutes: 25);
    await repo.completeSession(id, endedAt: now.add(const Duration(minutes: 25)));
  }

  /// 等异步 provider（DB 查询 / invalidate 后重算）落定：多 pump 几拍再 settle。
  Future<void> settleAsync(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pumpAndSettle();
  }

  group('本周进度纯函数（todo_week.dart）', () {
    Todo makeTodo({
      required int id,
      int? dueAt,
      required int createdAt,
      bool done = false,
      int? doneAt,
    }) => Todo(
      id: id,
      title: 't$id',
      dueAt: dueAt,
      priority: 1,
      done: done,
      doneAt: doneAt,
      createdAt: createdAt,
    );

    final monday = DateTime(2026, 12, 21);
    final nextMonday = DateTime(2026, 12, 28);
    final now = DateTime(2026, 12, 24, 15); // 周四
    final lastWeek = todoMs(DateTime(2026, 12, 14, 9));

    test('区间：now 所在周周一 00:00（含）到下周一 00:00（不含）', () {
      final range = todoWeekRange(now);
      expect(range.start, monday);
      expect(range.end, nextMonday);
      // 周一 0 点、周日 23:59 都属于同一周；下周一 0 点归下一周。
      expect(todoWeekRange(DateTime(2026, 12, 21)).start, monday);
      expect(todoWeekRange(DateTime(2026, 12, 27, 23, 59)).start, monday);
      expect(todoWeekRange(nextMonday).start, nextMonday);
    });

    test('口径：due/created 在本周，或本周完成（doneAt 在本周）才计入', () {
      // 本周一 0 点截止：含。
      expect(
        todoInWeek(
          makeTodo(id: 1, dueAt: todoMs(monday), createdAt: lastWeek),
          now,
        ),
        isTrue,
      );
      // 下周一 0 点截止：不含。
      expect(
        todoInWeek(
          makeTodo(id: 2, dueAt: todoMs(nextMonday), createdAt: lastWeek),
          now,
        ),
        isFalse,
      );
      // 本周日 23:59:59 截止：含。
      expect(
        todoInWeek(
          makeTodo(
            id: 3,
            dueAt: todoMs(DateTime(2026, 12, 27, 23, 59, 59)),
            createdAt: lastWeek,
          ),
          now,
        ),
        isTrue,
      );
      // 本周创建（无截止）计入；上周日 23:59 创建不计入。
      expect(
        todoInWeek(
          makeTodo(id: 4, createdAt: todoMs(DateTime(2026, 12, 27, 23, 59))),
          now,
        ),
        isTrue,
      );
      expect(
        todoInWeek(
          makeTodo(id: 5, createdAt: todoMs(DateTime(2026, 12, 20, 23, 59))),
          now,
        ),
        isFalse,
      );
      // 上周创建/上周截止、但本周完成：按 doneAt 计入本周。
      expect(
        todoInWeek(
          makeTodo(
            id: 6,
            dueAt: todoMs(DateTime(2026, 12, 15)),
            createdAt: lastWeek,
            done: true,
            doneAt: todoMs(DateTime(2026, 12, 22, 8)),
          ),
          now,
        ),
        isTrue,
      );
      // 未完成（done=false）即使有脏 doneAt 也不按「本周完成」计入。
      expect(
        todoInWeek(
          makeTodo(
            id: 7,
            dueAt: todoMs(DateTime(2026, 12, 15)),
            createdAt: lastWeek,
            doneAt: todoMs(DateTime(2026, 12, 22, 8)),
          ),
          now,
        ),
        isFalse,
      );
    });

    test('计数：x = 其中 done 数，y = 总数；空数据 0 / 0、进度 0', () {
      final progress = todoWeekProgress([
        makeTodo(
          id: 1,
          dueAt: todoMs(DateTime(2026, 12, 21)),
          createdAt: todoMs(DateTime(2026, 12, 21)),
          done: true,
          doneAt: todoMs(DateTime(2026, 12, 21, 11)),
        ),
        makeTodo(
          id: 2,
          dueAt: todoMs(DateTime(2026, 12, 23)),
          createdAt: todoMs(DateTime(2026, 12, 21)),
        ),
        makeTodo(id: 3, createdAt: todoMs(DateTime(2026, 12, 21))),
        makeTodo(
          id: 4,
          dueAt: todoMs(DateTime(2026, 12, 14)),
          createdAt: lastWeek,
        ),
      ], now);
      expect(progress.done, 1);
      expect(progress.total, 3);
      expect(progress.label, '1 / 3 已完成');
      expect(progress.ratio, closeTo(1 / 3, 1e-9));

      final empty = todoWeekProgress(const [], now);
      expect(empty.label, '0 / 0 已完成');
      expect(empty.ratio, 0);
    });
  });

  group('待办页 · 顶栏与空态', () {
    testWidgets('openTodoPage：无壳层时回退 push 独立待办页（旧入口兼容）', (tester) async {
      useSize(tester, const Size(420, 950));
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            dbProvider.overrideWithValue(db),
            todoClockProvider.overrideWithValue(() => now),
            focusClockProvider.overrideWithValue(() => now),
            focusAlertPlatformProvider.overrideWithValue(alert),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => openTodoPage(context),
                  child: const Text('打开待办'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('打开待办'));
      await tester.pumpAndSettle();
      expect(find.byType(TodoPage), findsOneWidget);
      expect(find.byKey(const Key('todo-empty')), findsOneWidget);
    });

    testWidgets('引导：专注小条 / 本周进度锚点可测，滚动目标已登记且第 4 步可定位', (
      tester,
    ) async {
      await pumpTodo(tester, size: const Size(360, 800));

      final strip = GuideAnchors.rectOf(GuideAnchorIds.todoFocusStrip);
      final progress = GuideAnchors.rectOf(GuideAnchorIds.todoProgress);
      expect(strip, isNotNull);
      expect(progress, isNotNull);
      expect(strip!.height, greaterThan(0));
      expect(progress!.height, greaterThan(0));

      final target = GuideScrollTargets.of(GuideStepPage.todo);
      expect(target, isNotNull);
      expect(target!.controller.hasClients, isTrue);
      final viewport = target.viewportRect();
      expect(viewport, isNotNull);
      expect(strip.top, greaterThanOrEqualTo(viewport!.top - 0.5));
      expect(progress.bottom, lessThanOrEqualTo(viewport.bottom + 0.5));

      final todoStep = kGuideSteps.firstWhere((step) => step.id == 'todo');
      expect(todoStep.anchors, [
        GuideAnchorIds.todoFocusStrip,
        GuideAnchorIds.todoProgress,
      ]);
      expect(revealGuideStep(step: todoStep, cardTop: null), isTrue);
    });

    testWidgets('顶栏：? 左上、+ 在 AppBar 内并打开编辑弹层；无 FAB', (tester) async {
      await pumpTodo(tester);

      final bar = find.byType(AppBar);
      expect(bar, findsOneWidget);
      final help = find.byKey(const ValueKey('app-help-button'));
      expect(find.descendant(of: bar, matching: help), findsOneWidget);
      expect(tester.getCenter(help).dx, lessThan(420 / 2), reason: '`?` 在左上');

      final add = find.byKey(const Key('todo-add-fab'));
      expect(find.descendant(of: bar, matching: add), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);

      await tester.tap(add);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('todo-title-field')), findsOneWidget);
      expect(find.text('添加待办'), findsOneWidget);

      final cancel = find.text('取消');
      await tester.ensureVisible(cancel);
      await tester.tap(cancel);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('todo-title-field')), findsNothing);
    });

    testWidgets('空态：保留 todo-empty 与新文案，无「右下角」；小条/进度仍在且 0 / 0', (
      tester,
    ) async {
      await pumpTodo(tester);

      expect(find.byKey(const Key('todo-empty')), findsOneWidget);
      expect(find.text('还没有待办'), findsOneWidget);
      expect(find.textContaining('右下角'), findsNothing);
      expect(find.textContaining('首页快速'), findsNothing);
      expect(find.textContaining('右上角'), findsWidgets);

      // 空库时两条顶部卡片仍在（引导锚点存在），进度 0 / 0。
      expect(find.byKey(const Key('todo-list')), findsOneWidget);
      expect(find.byKey(const Key('todo-focus-strip')), findsOneWidget);
      expect(find.byKey(const Key('todo-focus-start')), findsOneWidget);
      expect(find.byKey(const Key('todo-focus-stats')), findsOneWidget);
      expect(find.byKey(const Key('todo-week-progress')), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('todo-week-progress-text')))
            .data,
        '0 / 0 已完成',
      );
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byKey(const Key('todo-week-progress-bar')),
            )
            .value,
        0,
      );
      expect(find.byKey(const Key('todo-section-today')), findsNothing);
      expect(find.byKey(const Key('todo-section-later')), findsNothing);
      expect(find.byKey(const Key('todo-section-done')), findsNothing);
      expect(
        tester.widget<Text>(find.byKey(const Key('todo-summary'))).data,
        '0 项待办 · 今天 0 项 · 已完成 0 项',
      );
    });

    testWidgets('错误态：MochiErrorState 保留「待办加载失败」与 OutlinedButton 重试', (
      tester,
    ) async {
      await pumpTodo(
        tester,
        board: AsyncValue<TodoBoard>.error(
          StateError('读取失败'),
          StackTrace.empty,
        ),
      );

      expect(find.text('待办加载失败'), findsOneWidget);
      final retry = find.widgetWithText(OutlinedButton, '重试');
      expect(retry, findsOneWidget);
      await tester.ensureVisible(retry);
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(find.text('待办加载失败'), findsOneWidget, reason: '覆盖仍为错误：不崩');
      expect(tester.takeException(), isNull);
    });
  });

  group('待办页 · 专注小条（D5）', () {
    testWidgets('默认 25:00 / 空统计；开始进专注页，返回后统计刷新；整条也可点', (
      tester,
    ) async {
      await pumpTodo(tester);

      expect(
        tester.widget<Text>(find.byKey(const Key('todo-focus-title'))).data,
        '专注钟 · 25:00',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('todo-focus-stats'))).data,
        '一段不被打扰的时间',
      );

      await tester.tap(find.byKey(const Key('todo-focus-start')));
      await tester.pumpAndSettle();
      expect(find.byType(FocusPage), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('focus-timer'))).data,
        '25:00',
      );

      // 停留专注页期间完成了一段专注；返回后待办页 invalidate 今日统计。
      await seedFocusSession();

      await tester.pageBack();
      await tester.pumpAndSettle();
      await settleAsync(tester);
      expect(find.byType(FocusPage), findsNothing);
      expect(find.byKey(const Key('todo-focus-strip')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('todo-focus-stats'))).data,
        '今天 1 次 · 共 25 分钟',
      );

      // 整条可点：点小条正文区域也能进入专注页。
      await tester.tap(find.byKey(const Key('todo-focus-strip')));
      await tester.pumpAndSettle();
      expect(find.byType(FocusPage), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await settleAsync(tester);
      expect(find.byType(FocusPage), findsNothing);
      expect(find.byKey(const Key('todo-focus-strip')), findsOneWidget);
    });

    testWidgets('已有今日完成记录：小条显示今日统计', (tester) async {
      await seedFocusSession();
      await pumpTodo(tester);
      expect(
        tester.widget<Text>(find.byKey(const Key('todo-focus-stats'))).data,
        '今天 1 次 · 共 25 分钟',
      );
    });

    testWidgets('专注时长取当前设置：15 分钟 → 专注钟 · 15:00', (tester) async {
      await FocusRepository(
        db,
        clock: () => now,
      ).writePrefs(focusMinutes: 15, restMinutes: 5);
      await pumpTodo(tester);
      expect(
        tester.widget<Text>(find.byKey(const Key('todo-focus-title'))).data,
        '专注钟 · 15:00',
      );
    });
  });

  group('待办页 · 本周进度（动态派生）', () {
    testWidgets('按 due / created / done 汇总为 1 / 3，进度条 = 1/3', (tester) async {
      // 仓库时钟可推进：控制 createdAt 落在本周或上周。
      var clock = DateTime(2026, 12, 21, 9); // 周一（本周）
      final repo = TodoRepository(db, clock: () => clock);

      // A：本周创建 + 本周截止 → 本周；已完成。
      final a = await repo.add(
        title: '本周完成',
        dueAt: todoMs(DateTime(2026, 12, 21, 9)),
      );
      await repo.setDone(a, true, at: DateTime(2026, 12, 21, 10));
      // B：本周创建 + 本周截止 → 本周；未完成。
      await repo.add(title: '本周待办', dueAt: todoMs(DateTime(2026, 12, 23, 12)));
      // C：本周创建 + 无截止 → 本周；未完成。
      await repo.add(title: '本周无截止');
      // D：上周创建 + 上周截止 → 逾期但不属于本周。
      clock = DateTime(2026, 12, 15, 9);
      await repo.add(
        title: '上周逾期',
        dueAt: todoMs(DateTime(2026, 12, 15, 9)),
      );
      // E：上周创建、下周一 00:00 截止 → 不属于本周。
      await repo.add(title: '下周一到', dueAt: todoMs(DateTime(2026, 12, 28)));

      await pumpTodo(tester);

      expect(
        tester
            .widget<Text>(find.byKey(const Key('todo-week-progress-text')))
            .data,
        '1 / 3 已完成',
      );
      final bar = tester.widget<LinearProgressIndicator>(
        find.byKey(const Key('todo-week-progress-bar')),
      );
      expect(bar.value, closeTo(1 / 3, 1e-6));
      // 完成态 / 今天 / 逾期都还在（数据未被展示过滤）。
      expect(find.text('本周完成'), findsOneWidget);
      expect(find.text('本周待办'), findsOneWidget);
      expect(find.text('上周逾期'), findsOneWidget);
    });
  });

  group('待办页 · 分组与行交互', () {
    testWidgets('今天（逾期+今天，逾期在前）/ 接下来 / 已完成；行卡、Key、行高都对', (
      tester,
    ) async {
      final repo = TodoRepository(db, clock: () => now);
      final overdueId = await repo.add(
        title: '逾期的事',
        dueAt: todoMs(DateTime(2026, 12, 20, 9)),
        priority: 2,
      );
      final todayId = await repo.add(
        title: '今天的事',
        dueAt: todoMs(DateTime(2026, 12, 21, 18)),
        priority: 1,
      );
      final laterId = await repo.add(
        title: '接下来才开始',
        startAt: todoMs(DateTime(2026, 12, 23)),
        priority: 0,
      );
      final doneId = await repo.add(
        title: '已完成的事',
        dueAt: todoMs(DateTime(2026, 12, 21)),
      );
      await repo.setDone(doneId, true);

      await pumpTodo(tester);

      expect(find.byKey(const Key('todo-list')), findsOneWidget);
      expect(find.byKey(const Key('todo-section-today')), findsOneWidget);
      expect(find.byKey(const Key('todo-section-later')), findsOneWidget);
      expect(find.byKey(const Key('todo-section-done')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('todo-section-today'))).data,
        '今天',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('todo-section-later'))).data,
        '接下来',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('todo-section-done'))).data,
        '已完成',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('todo-summary'))).data,
        '3 项待办 · 今天 2 项 · 已完成 1 项',
      );

      // 逾期在前、今天在后；已完成组在最后。
      final overdueTop = tester
          .getTopLeft(find.byKey(Key('todo-row-$overdueId')))
          .dy;
      final todayTop = tester
          .getTopLeft(find.byKey(Key('todo-row-$todayId')))
          .dy;
      final laterTop = tester
          .getTopLeft(find.byKey(Key('todo-row-$laterId')))
          .dy;
      final doneTop = tester.getTopLeft(find.byKey(Key('todo-row-$doneId'))).dy;
      expect(overdueTop, lessThan(todayTop));
      expect(todayTop, lessThan(laterTop));
      expect(laterTop, lessThan(doneTop));

      for (final id in [overdueId, todayId, laterId, doneId]) {
        final row = find.byKey(Key('todo-row-$id'));
        expect(row, findsOneWidget);
        expect(
          find.descendant(of: row, matching: find.byKey(Key('todo-check-$id'))),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: row,
            matching: find.byKey(Key('todo-priority-$id')),
          ),
          findsOneWidget,
        );
      }
      expect(
        find.descendant(
          of: find.byKey(Key('todo-row-$todayId')),
          matching: find.byKey(Key('todo-due-$todayId')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(Key('todo-row-$todayId')),
          matching: find.byIcon(UnipageIcons.chevronRight),
        ),
        findsOneWidget,
      );

      // 行卡仍是 AppCard 且整卡不做按压（onTap == null）；行高 ≤ 88。
      final card = tester.widget<AppCard>(
        find.byKey(Key('todo-row-$todayId')),
      );
      expect(card.onTap, isNull);
      expect(
        tester.getSize(find.byKey(Key('todo-row-$todayId'))).height,
        lessThanOrEqualTo(88),
      );
    });

    testWidgets('勾选完成 → 移入已完成；再勾回 → 回今天；全程不弹编辑', (tester) async {
      final repo = TodoRepository(db, clock: () => now);
      final id = await repo.add(
        title: '取快递',
        dueAt: todoMs(DateTime(2026, 12, 21)),
      );
      await pumpTodo(tester);
      expect(find.byKey(const Key('todo-section-today')), findsOneWidget);
      expect(find.byKey(const Key('todo-section-done')), findsNothing);

      await tester.tap(find.byKey(Key('todo-check-$id')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('todo-title-field')), findsNothing);
      expect((await repo.byId(id))!.done, isTrue);
      expect(find.byKey(const Key('todo-section-today')), findsNothing);
      expect(find.byKey(const Key('todo-section-done')), findsOneWidget);
      expect(find.text('取快递'), findsOneWidget);

      await tester.tap(find.byKey(Key('todo-check-$id')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('todo-title-field')), findsNothing);
      expect((await repo.byId(id))!.done, isFalse);
      expect(find.byKey(const Key('todo-section-done')), findsNothing);
      expect(find.byKey(const Key('todo-section-today')), findsOneWidget);
    });

    testWidgets('编辑/删除：内容区进编辑器 → 改标题保存 → 再进删除回空态', (tester) async {
      final repo = TodoRepository(db, clock: () => now);
      final id = await repo.add(
        title: '旧标题',
        dueAt: todoMs(DateTime(2026, 12, 21)),
      );
      await pumpTodo(tester);

      await tester.tap(find.text('旧标题'));
      await tester.pumpAndSettle();
      expect(find.text('编辑待办'), findsOneWidget);
      expect(find.byKey(const Key('todo-title-field')), findsOneWidget);

      await tester.enterText(find.byKey(const Key('todo-title-field')), '新标题');
      await tester.ensureVisible(find.byKey(const Key('todo-save-button')));
      await tester.tap(find.byKey(const Key('todo-save-button')));
      await tester.pumpAndSettle();
      expect((await repo.byId(id))!.title, '新标题');
      expect(find.text('新标题'), findsOneWidget);

      await tester.tap(find.text('新标题'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('todo-delete-button')));
      await tester.tap(find.byKey(const Key('todo-delete-button')));
      await tester.pumpAndSettle();
      expect(await repo.byId(id), isNull);
      expect(find.byKey(const Key('todo-empty')), findsOneWidget);
      expect(find.text('还没有待办'), findsOneWidget);
    });
  });

  group('小屏 / 暗色无溢出', () {
    Future<void> seedRich() async {
      final repo = TodoRepository(db, clock: () => now);
      await repo.add(
        title: '逾期的一件比较长的待办标题用于检查小屏省略',
        note: '备注也长一点，看看会不会把行高撑爆或者溢出',
        dueAt: todoMs(DateTime(2026, 12, 20, 9)),
        priority: 2,
      );
      await repo.add(
        title: '今天 18:00 交高数作业',
        dueAt: todoMs(DateTime(2026, 12, 21, 18)),
        priority: 1,
      );
      await repo.add(
        title: '接下来才开始的任务',
        startAt: todoMs(DateTime(2026, 12, 23)),
        priority: 0,
      );
      final done = await repo.add(
        title: '已完成的待办',
        dueAt: todoMs(DateTime(2026, 12, 21)),
        priority: 2,
      );
      await repo.setDone(done, true);
    }

    testWidgets('320×480 亮色：三组 + 长标题/备注无 overflow', (tester) async {
      await seedRich();
      await pumpTodo(tester, size: const Size(320, 480));
      expect(tester.takeException(), isNull);
      await tester.drag(
        find.byKey(const Key('todo-list')),
        const Offset(0, -500),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('todo-section-done')), findsOneWidget);
    });

    testWidgets('360×800 亮色：无 overflow', (tester) async {
      await seedRich();
      await pumpTodo(tester, size: const Size(360, 800));
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('todo-section-done')), findsOneWidget);
    });

    testWidgets('360×800 暗色：无异常，小条/进度/分组都在', (tester) async {
      await seedRich();
      await pumpTodo(
        tester,
        size: const Size(360, 800),
        theme: AppTheme.dark(),
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('todo-focus-strip')), findsOneWidget);
      expect(find.byKey(const Key('todo-week-progress')), findsOneWidget);
      expect(find.byKey(const Key('todo-section-today')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('todo-section-today'))).data,
        '今天',
      );
    });

    testWidgets('专注页 320×480 亮/暗：无 overflow，关键 Key 与计时仍在', (tester) async {
      for (final theme in [AppTheme.light(), AppTheme.dark()]) {
        await pumpFocusPage(tester, size: const Size(320, 480), theme: theme);
        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('focus-timer')), findsOneWidget);
        expect(find.byKey(const Key('focus-start-button')), findsOneWidget);
        expect(find.byKey(const Key('focus-today-stats')), findsOneWidget);
        expect(find.byType(BottomNavigationBar), findsNothing);
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -600),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('focus-custom-button')), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      }
    });

    testWidgets('专注页 320×480 暗色 + 三条告警：无 overflow', (tester) async {
      alert = FakeFocusAlertPlatform(
        notificationsEnabled: false,
        channelMuted: true,
        exactAlarmAllowed: false,
      );
      await pumpFocusPage(
        tester,
        size: const Size(320, 480),
        theme: AppTheme.dark(),
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('focus-alert-warning')), findsOneWidget);
      expect(find.byKey(const Key('focus-channel-warning')), findsOneWidget);
      expect(find.byKey(const Key('focus-exact-warning')), findsOneWidget);
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
