import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/design_tokens.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/schedule_repository.dart';
import 'package:student_overview/data/repositories/todo_repository.dart';
import 'package:student_overview/domain/timetable/course_parser.dart';
import 'package:student_overview/domain/timetable/timetable_entry.dart';
import 'package:student_overview/domain/timetable/week_mask.dart';
import 'package:student_overview/domain/todo.dart';
import 'package:student_overview/features/guide/guide_anchors.dart';
import 'package:student_overview/features/home/home_page.dart';
import 'package:student_overview/features/home/widgets/todo_card.dart';
import 'package:student_overview/features/todo/todo_editor_sheet.dart';
import 'package:student_overview/features/todo/todo_page.dart';

/// R19 W3/W4：首页「今天 / 明天」聚合卡（课程行 + 混排待办 + 只读明天 + 空态）。
void main() {
  late AppDatabase db;
  late DateTime clock;
  late TodoRepository todos;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    clock = DateTime(2026, 12, 21, 10); // 周一
    todos = TodoRepository(db, clock: () => clock);
  });

  tearDown(() => db.close());

  TimetableSlotDraft course({
    required int weekday,
    required int startMin,
    required int endMin,
    required String title,
    String location = '',
    int weeksMask = 0,
    int? fromPeriod,
    int? toPeriod,
  }) => TimetableSlotDraft(
    course: ParsedCourse(
      weekday: weekday,
      startMin: startMin,
      endMin: endMin,
      title: title,
      location: location,
    ),
    weeksMask: weeksMask,
    fromPeriod: fromPeriod,
    toPeriod: toPeriod,
  );

  Future<void> seedCourses(
    List<TimetableSlotDraft> slots, {
    String? start = '2026-12-21',
  }) async {
    await ScheduleRepository(db)
        .replaceAllDetailed(slots: slots, semesterStart: start, maxWeek: 19);
  }

  Future<int> addTodo({
    required String title,
    DateTime? start,
    DateTime? due,
    int priority = 1,
  }) => todos.add(
    title: title,
    startAt: start == null ? null : todoMs(start),
    dueAt: due == null ? null : todoMs(due),
    priority: priority,
  );

  void usePhone(WidgetTester tester, {double height = 1200}) {
    tester.view.physicalSize = Size(420, height);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> pumpCard(WidgetTester tester, {Key? scopeKey}) async {
    usePhone(tester);
    await tester.pumpWidget(
      ProviderScope(
        key: scopeKey,
        overrides: [
          dbProvider.overrideWithValue(db),
          todoClockProvider.overrideWithValue(() => clock),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: HomeTodoCard(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpHome(WidgetTester tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dbProvider.overrideWithValue(db),
          todoClockProvider.overrideWithValue(() => clock),
        ],
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapTomorrow(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('home-agenda-tab-tomorrow')));
    await tester.pumpAndSettle();
  }

  Future<void> tapToday(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('home-agenda-tab-today')));
    await tester.pumpAndSettle();
  }

  testWidgets('今天视图：今日课程 + 逾期/今天待办按时间混排；课程 key/时间/教室/节次齐全', (tester) async {
    await seedCourses([
      course(
        weekday: 1,
        startMin: 8 * 60,
        endMin: 8 * 60 + 45,
        title: '高数',
        location: '教101',
        fromPeriod: 1,
        toPeriod: 2,
      ),
      course(
        weekday: 1,
        startMin: 10 * 60 + 5,
        endMin: 10 * 60 + 50,
        title: '英语',
        location: '外语楼203',
      ),
    ]);
    final rows = await ScheduleRepository(db).all();
    final mathId = rows.firstWhere((s) => s.title == '高数').id;
    final englishId = rows.firstWhere((s) => s.title == '英语').id;

    final overdueId = await addTodo(
      title: '逾期作业',
      due: DateTime(2026, 12, 20, 9),
    );
    final timedId = await addTodo(title: '交报告', due: DateTime(2026, 12, 21, 9));
    final noTimeId = await addTodo(title: '买牛奶', due: DateTime(2026, 12, 21));

    await pumpCard(tester);

    expect(find.byKey(const Key('home-agenda-tab-today')), findsOneWidget);
    expect(find.byKey(const Key('home-agenda-tab-tomorrow')), findsOneWidget);
    expect(find.byKey(const Key('home-todo-view-all')), findsOneWidget);
    expect(find.text('今天'), findsWidgets);
    expect(find.text('明天'), findsOneWidget);

    expect(find.byKey(Key('home-agenda-course-$mathId')), findsOneWidget);
    expect(find.byKey(Key('home-agenda-course-$englishId')), findsOneWidget);
    expect(find.text('08:00'), findsOneWidget);
    expect(find.text('高数'), findsOneWidget);
    expect(find.text('教101'), findsOneWidget);
    expect(find.text('第 1–2 节'), findsOneWidget);
    expect(find.text('10:05'), findsOneWidget);
    expect(find.text('英语'), findsOneWidget);
    expect(find.text('外语楼203'), findsOneWidget);
    expect(find.text('第 3 节'), findsOneWidget);

    expect(find.byKey(Key('home-todo-check-$overdueId')), findsOneWidget);
    expect(find.byKey(Key('home-todo-priority-$overdueId')), findsOneWidget);
    expect(find.byKey(Key('home-todo-due-$overdueId')), findsOneWidget);
    expect(find.byKey(Key('home-todo-check-$timedId')), findsOneWidget);
    expect(find.byKey(Key('home-todo-check-$noTimeId')), findsOneWidget);
    expect(find.text('逾期作业'), findsOneWidget);
    expect(find.text('交报告'), findsOneWidget);
    expect(find.text('买牛奶'), findsOneWidget);
    expect(find.textContaining('已逾期 ·'), findsOneWidget);
    expect(find.text('今天 09:00'), findsOneWidget);
    expect(find.byKey(const Key('home-todo-empty')), findsNothing);
    expect(
      find.byKey(const Key('home-agenda-empty-today-courses')),
      findsNothing,
    );

    // 逾期在前 → 08:00 课 → 09:00 待办 → 10:05 课 → 无时刻待办最后。
    double y(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(y('逾期作业'), lessThan(y('高数')));
    expect(y('高数'), lessThan(y('交报告')));
    expect(y('交报告'), lessThan(y('英语')));
    expect(y('英语'), lessThan(y('买牛奶')));
  });

  testWidgets('明天视图：周日→周一跨周；B2 含逾期+今天到期+明天到期；只读；可切回今天', (tester) async {
    clock = DateTime(2026, 12, 27, 10); // 周日
    await seedCourses([
      course(
        weekday: 1,
        startMin: 8 * 60,
        endMin: 8 * 60 + 45,
        title: '下周一课',
        location: '教101',
        weeksMask: weeksToMask([2]),
        fromPeriod: 1,
        toPeriod: 2,
      ),
      course(
        weekday: 1,
        startMin: 10 * 60 + 5,
        endMin: 10 * 60 + 50,
        title: '本周一课',
        weeksMask: weeksToMask([1]),
      ),
    ]);
    final rows = await ScheduleRepository(db).all();
    final nextWeekId = rows.firstWhere((s) => s.title == '下周一课').id;

    final overdueId = await addTodo(
      title: '逾期',
      due: DateTime(2026, 12, 26, 9),
    );
    final todayId = await addTodo(
      title: '今天要做',
      due: DateTime(2026, 12, 27, 9),
    );
    final dueTomorrowId = await addTodo(
      title: '明天要交的作业',
      start: DateTime(2026, 12, 27),
      due: DateTime(2026, 12, 28, 8),
    );
    final startTomorrowId = await addTodo(
      title: '明天开始做',
      start: DateTime(2026, 12, 28),
      due: DateTime(2026, 12, 28, 9),
    );

    await pumpCard(tester);
    expect(find.byKey(const Key('home-todo-quick-add-field')), findsOneWidget);

    await tapTomorrow(tester);

    // 明天（周一）第 2 周：只有下周一课；本周一（第 1 周）不出现。
    expect(find.byKey(Key('home-agenda-course-$nextWeekId')), findsOneWidget);
    expect(find.text('下周一课'), findsOneWidget);
    expect(find.text('08:00'), findsOneWidget);
    expect(find.text('教101'), findsOneWidget);
    expect(find.text('第 1–2 节'), findsOneWidget);
    expect(find.text('本周一课'), findsNothing, reason: '本周的课不该出现在明天（第 2 周）');

    // B2：逾期 + 今天到期 + 明天到期都进明天视图；按集合原序截断 3 条，
    // 「明天开始做」被截断（还有 1 条）。
    expect(find.text('逾期'), findsOneWidget);
    expect(find.text('今天要做'), findsOneWidget);
    expect(find.text('明天要交的作业'), findsOneWidget);
    expect(find.text('明天开始做'), findsNothing, reason: 'B2 集合第 4 条被截断');
    expect(find.byKey(const Key('home-todo-more')), findsOneWidget);
    expect(find.text('还有 1 条'), findsOneWidget);
    expect(
      find.byKey(const Key('home-agenda-empty-tomorrow-todos')),
      findsNothing,
    );

    // 标签：今天到期 → 「已逾期」标签；已逾期 → dueText 自带前缀、无标签；明天到期 → 无标签。
    expect(find.byKey(Key('home-agenda-overdue-tag-$overdueId')), findsNothing);
    expect(find.byKey(Key('home-agenda-overdue-tag-$todayId')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(Key('home-agenda-overdue-tag-$todayId')),
        matching: find.text('已逾期'),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(Key('home-agenda-overdue-tag-$dueTomorrowId')),
      findsNothing,
    );
    expect(find.textContaining('已逾期 ·'), findsOneWidget);
    expect(find.text('今天 09:00'), findsOneWidget);
    expect(find.text('明天 08:00'), findsOneWidget);

    // 只读：无勾选框、无快速添加、点标题不弹编辑。
    expect(find.byKey(Key('home-todo-check-$overdueId')), findsNothing);
    expect(find.byKey(Key('home-todo-check-$todayId')), findsNothing);
    expect(find.byKey(Key('home-todo-check-$dueTomorrowId')), findsNothing);
    expect(find.byKey(Key('home-todo-check-$startTomorrowId')), findsNothing);
    expect(find.byKey(const Key('home-todo-quick-add-field')), findsNothing);
    expect(find.byKey(const Key('home-todo-quick-add-button')), findsNothing);
    await tester.tap(find.text('明天要交的作业'));
    await tester.pumpAndSettle();
    expect(find.byType(TodoEditorSheet), findsNothing);

    // 明天视图混排：逾期区（逾期 → 今天要做，保原序）→ 08:00 课 → 08:00 明天到期待办。
    double y(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(y('逾期'), lessThan(y('今天要做')));
    expect(y('今天要做'), lessThan(y('下周一课')));
    expect(y('下周一课'), lessThan(y('明天要交的作业')));

    await tapToday(tester);
    expect(find.byKey(const Key('home-todo-quick-add-field')), findsOneWidget);
    expect(find.text('下周一课'), findsNothing, reason: '回到今天（周日）不显示周一课');
    expect(
      find.byKey(const Key('home-agenda-empty-today-courses')),
      findsOneWidget,
    );
    // 今天视图：逾期 + 今天 + 已开始的明天到期；今天到期不加「已逾期」标签。
    expect(find.text('逾期'), findsOneWidget);
    expect(find.text('今天要做'), findsOneWidget);
    expect(find.text('明天要交的作业'), findsOneWidget);
    expect(find.byKey(Key('home-agenda-overdue-tag-$todayId')), findsNothing);
    expect(find.byKey(Key('home-todo-check-$dueTomorrowId')), findsOneWidget);
    expect(find.byKey(Key('home-todo-check-$todayId')), findsOneWidget);
  });

  testWidgets('勾选仍完成并刷新：今天待办完成后消失，课程与空态刷新', (tester) async {
    await seedCourses([
      course(weekday: 1, startMin: 8 * 60, endMin: 8 * 60 + 45, title: '高数'),
    ]);
    final id = await addTodo(title: '取快递', due: DateTime(2026, 12, 21));
    await pumpCard(tester);

    await tester.tap(find.byKey(Key('home-todo-check-$id')));
    await tester.pumpAndSettle();

    final row = (await todos.byId(id))!;
    expect(row.done, isTrue);
    expect(row.doneAt, isNotNull);
    expect(find.text('取快递'), findsNothing);
    expect(find.text('高数'), findsOneWidget);
    expect(find.byKey(const Key('home-todo-empty')), findsOneWidget);
    expect(find.text('今天没有待办'), findsOneWidget);
  });

  testWidgets('快速添加仍建「今天」待办（固定时钟）', (tester) async {
    await pumpCard(tester);
    await tester.enterText(
      find.byKey(const Key('home-todo-quick-add-field')),
      '买牛奶',
    );
    await tester.tap(find.byKey(const Key('home-todo-quick-add-button')));
    await tester.pumpAndSettle();

    final rows = await db.select(db.todos).get();
    expect(rows, hasLength(1));
    expect(rows.single.title, '买牛奶');
    expect(rows.single.startAt, todoMs(DateTime(2026, 12, 21)));
    expect(rows.single.dueAt, todoMs(DateTime(2026, 12, 21)));
    expect(find.text('买牛奶'), findsOneWidget);
    expect(find.byKey(const Key('home-todo-empty')), findsNothing);
  });

  testWidgets('「查看全部」两档都显示；引导锚点仍包住整卡；点进待办页', (tester) async {
    await pumpHome(tester);

    final anchor = find.byKey(GuideAnchors.keyOf(GuideAnchorIds.homeTodo));
    expect(anchor, findsOneWidget);
    expect(
      find.descendant(
        of: anchor,
        matching: find.byKey(const Key('home-todo-card')),
      ),
      findsOneWidget,
      reason: 'GuideAnchorIds.homeTodo 仍包住整张聚合卡',
    );

    await tester.ensureVisible(find.byKey(const Key('home-todo-view-all')));
    await tester.tap(find.byKey(const Key('home-todo-view-all')));
    await tester.pumpAndSettle();
    expect(find.byType(TodoPage), findsOneWidget);
    expect(find.text('还没有待办'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('home-agenda-tab-tomorrow')),
    );
    await tapTomorrow(tester);
    expect(find.byKey(const Key('home-todo-view-all')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('home-todo-view-all')));
    await tester.tap(find.byKey(const Key('home-todo-view-all')));
    await tester.pumpAndSettle();
    expect(find.byType(TodoPage), findsOneWidget);
  });

  testWidgets('今天仅课（无待办）：课程行 + 今天没有待办；不显示今天没课', (tester) async {
    await seedCourses([
      course(weekday: 1, startMin: 8 * 60, endMin: 8 * 60 + 45, title: '高数'),
    ]);
    await pumpCard(tester);

    expect(find.text('高数'), findsOneWidget);
    expect(find.byKey(const Key('home-todo-empty')), findsOneWidget);
    expect(find.text('今天没有待办'), findsOneWidget);
    expect(
      find.byKey(const Key('home-agenda-empty-today-courses')),
      findsNothing,
    );
    expect(find.byKey(const Key('home-todo-quick-add-field')), findsOneWidget);
  });

  testWidgets('今天仅待办（无课）：今天没课 + 待办行；不显示今天没有待办', (tester) async {
    final id = await addTodo(title: '买牛奶', due: DateTime(2026, 12, 21));
    await pumpCard(tester);

    expect(
      find.byKey(const Key('home-agenda-empty-today-courses')),
      findsOneWidget,
    );
    expect(find.text('今天没课'), findsOneWidget);
    expect(find.text('买牛奶'), findsOneWidget);
    expect(find.byKey(Key('home-todo-check-$id')), findsOneWidget);
    expect(find.byKey(const Key('home-todo-empty')), findsNothing);
    expect(find.byKey(const Key('home-todo-quick-add-field')), findsOneWidget);
  });

  testWidgets('今天都无：今天没课 + 今天没有待办两行都在（不合并）', (tester) async {
    await pumpCard(tester);

    expect(
      find.byKey(const Key('home-agenda-empty-today-courses')),
      findsOneWidget,
    );
    expect(find.text('今天没课'), findsOneWidget);
    expect(find.byKey(const Key('home-todo-empty')), findsOneWidget);
    expect(find.text('今天没有待办'), findsOneWidget);
    expect(find.byKey(const Key('home-todo-quick-add-field')), findsOneWidget);
  });

  testWidgets('明天都无：合并一行「明天没课，也没有待办」+ 专用 key；无快速添加', (tester) async {
    await pumpCard(tester);
    await tapTomorrow(tester);

    expect(find.byKey(const Key('home-agenda-empty-tomorrow')), findsOneWidget);
    expect(find.text('明天没课，也没有待办'), findsOneWidget);
    expect(
      find.byKey(const Key('home-agenda-empty-tomorrow-courses')),
      findsNothing,
    );
    expect(
      find.byKey(const Key('home-agenda-empty-tomorrow-todos')),
      findsNothing,
    );
    expect(find.byKey(const Key('home-todo-quick-add-field')), findsNothing);
  });

  testWidgets('明天仅课：课程行 + 明天没有待办；不显示合并句', (tester) async {
    await seedCourses([
      course(weekday: 2, startMin: 8 * 60, endMin: 8 * 60 + 45, title: '周二课'),
    ]);
    await pumpCard(tester);
    await tapTomorrow(tester);

    expect(find.text('周二课'), findsOneWidget);
    expect(
      find.byKey(const Key('home-agenda-empty-tomorrow-todos')),
      findsOneWidget,
    );
    expect(find.text('明天没有待办'), findsOneWidget);
    expect(find.byKey(const Key('home-agenda-empty-tomorrow')), findsNothing);
    expect(
      find.byKey(const Key('home-agenda-empty-tomorrow-courses')),
      findsNothing,
    );
  });

  testWidgets('明天仅待办：明天没课 + 只读待办行；不显示合并句', (tester) async {
    final id = await addTodo(
      title: '明天要交',
      start: DateTime(2026, 12, 21),
      due: DateTime(2026, 12, 22, 8),
    );
    await pumpCard(tester);
    await tapTomorrow(tester);

    expect(
      find.byKey(const Key('home-agenda-empty-tomorrow-courses')),
      findsOneWidget,
    );
    expect(find.text('明天没课'), findsOneWidget);
    expect(find.text('明天要交'), findsOneWidget);
    expect(find.byKey(Key('home-todo-check-$id')), findsNothing);
    expect(
      find.byKey(const Key('home-agenda-empty-tomorrow-todos')),
      findsNothing,
    );
    expect(find.byKey(const Key('home-agenda-empty-tomorrow')), findsNothing);
  });

  testWidgets('课程 >3：只出 3 节 + 「还有 2 节课」', (tester) async {
    await seedCourses([
      for (var i = 0; i < 5; i++)
        course(
          weekday: 1,
          startMin: (8 + i) * 60,
          endMin: (8 + i) * 60 + 45,
          title: '课$i',
        ),
    ]);
    final rows = await ScheduleRepository(db).all();
    await pumpCard(tester);

    for (var i = 0; i < 3; i++) {
      expect(
        find.byKey(Key('home-agenda-course-${rows[i].id}')),
        findsOneWidget,
      );
      expect(find.text('课$i'), findsOneWidget);
    }
    expect(find.byKey(Key('home-agenda-course-${rows[3].id}')), findsNothing);
    expect(find.byKey(Key('home-agenda-course-${rows[4].id}')), findsNothing);
    expect(find.text('课3'), findsNothing);
    expect(find.byKey(const Key('home-agenda-more-courses')), findsOneWidget);
    expect(find.text('还有 2 节课'), findsOneWidget);
  });

  testWidgets('待办 >3：只出 3 条 + 「还有 2 条」（无课程时顺序不变）', (tester) async {
    for (var i = 0; i < 5; i++) {
      await addTodo(title: '待办$i', due: DateTime(2026, 12, 21, 8 + i));
    }
    await pumpCard(tester);

    expect(find.text('待办0'), findsOneWidget);
    expect(find.text('待办1'), findsOneWidget);
    expect(find.text('待办2'), findsOneWidget);
    expect(find.text('待办3'), findsNothing);
    expect(find.text('待办4'), findsNothing);
    expect(find.byKey(const Key('home-todo-more')), findsOneWidget);
    expect(find.text('还有 2 条'), findsOneWidget);
    expect(find.byKey(const Key('home-todo-empty')), findsNothing);
  });

  testWidgets('默认今天；切到明天后重建卡片回到今天', (tester) async {
    await seedCourses([
      course(weekday: 1, startMin: 8 * 60, endMin: 8 * 60 + 45, title: '周一课'),
    ]);
    await pumpCard(tester);
    expect(find.text('周一课'), findsOneWidget);
    expect(find.byKey(const Key('home-todo-quick-add-field')), findsOneWidget);

    await tapTomorrow(tester);
    expect(find.byKey(const Key('home-todo-quick-add-field')), findsNothing);
    expect(find.text('周一课'), findsNothing);

    // 重建（新的 ProviderScope / 新 State）→ 默认回今天。
    await pumpCard(tester, scopeKey: UniqueKey());
    expect(find.text('周一课'), findsOneWidget);
    expect(find.byKey(const Key('home-todo-quick-add-field')), findsOneWidget);
  });

  testWidgets('明天 B2：今天到期 → 出现 + 「已逾期」标签；已逾期 → dueText 含已逾期无标签；明天到期无标签；只读', (tester) async {
    clock = DateTime(2026, 12, 21, 10); // 周一
    final overdueId = await addTodo(
      title: '昨天逾期',
      due: DateTime(2026, 12, 20, 9),
    );
    final todayId = await addTodo(
      title: '今天到期',
      due: DateTime(2026, 12, 21, 9),
    );
    final tomorrowId = await addTodo(
      title: '明天到期',
      start: DateTime(2026, 12, 21),
      due: DateTime(2026, 12, 22, 8),
    );
    await pumpCard(tester);
    await tapTomorrow(tester);

    expect(
      find.byKey(const Key('home-agenda-empty-tomorrow-courses')),
      findsOneWidget,
    );
    expect(find.text('明天没课'), findsOneWidget);
    expect(find.text('昨天逾期'), findsOneWidget);
    expect(find.text('今天到期'), findsOneWidget);
    expect(find.text('明天到期'), findsOneWidget);
    expect(find.byKey(const Key('home-todo-more')), findsNothing);

    // 已逾期（due < 今天）：dueText 自带「已逾期 ·」前缀，不再加标签。
    final overdueDue = tester.widget<Text>(
      find.byKey(Key('home-todo-due-$overdueId')),
    );
    expect(overdueDue.data, contains('已逾期 ·'));
    expect(find.byKey(Key('home-agenda-overdue-tag-$overdueId')), findsNothing);

    // 今天到期：截止文案「今天 09:00」+ 行尾「已逾期」标签（danger）。
    final todayDue = tester.widget<Text>(
      find.byKey(Key('home-todo-due-$todayId')),
    );
    expect(todayDue.data, '今天 09:00');
    final tag = find.byKey(Key('home-agenda-overdue-tag-$todayId'));
    expect(tag, findsOneWidget);
    expect(
      find.descendant(of: tag, matching: find.text('已逾期')),
      findsOneWidget,
    );

    // 明天到期：无标签。
    final tomorrowDue = tester.widget<Text>(
      find.byKey(Key('home-todo-due-$tomorrowId')),
    );
    expect(tomorrowDue.data, '明天 08:00');
    expect(
      find.byKey(Key('home-agenda-overdue-tag-$tomorrowId')),
      findsNothing,
    );

    // danger 色来自 tokens：已逾期 / 今天到期的截止文案用 AppSemanticColors.danger；
    // 明天到期不用 danger。
    final danger = AppSemanticColors.of(
      tester.element(find.byKey(Key('home-todo-due-$overdueId'))),
    ).danger;
    expect(overdueDue.style?.color, danger);
    expect(todayDue.style?.color, danger);
    expect(tomorrowDue.style?.color, isNot(danger));

    // 排序（无课按集合原序）：逾期 → 今天到期 → 明天到期。
    double y(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(y('昨天逾期'), lessThan(y('今天到期')));
    expect(y('今天到期'), lessThan(y('明天到期')));

    // 只读：无勾选框/无快速添加/点标题不弹编辑；既有 key 仍在。
    for (final id in [overdueId, todayId, tomorrowId]) {
      expect(find.byKey(Key('home-todo-check-$id')), findsNothing);
      expect(find.byKey(Key('home-todo-priority-$id')), findsOneWidget);
      expect(find.byKey(Key('home-todo-due-$id')), findsOneWidget);
    }
    expect(find.byKey(const Key('home-todo-quick-add-field')), findsNothing);
    await tester.tap(find.text('今天到期'));
    await tester.pumpAndSettle();
    expect(find.byType(TodoEditorSheet), findsNothing);
  });

  testWidgets('明天 B2：后天到期/无截止/明天才开始 出现无标签；未来开始/已完成不出现', (tester) async {
    clock = DateTime(2026, 12, 21, 10); // 周一
    final dayAfterId = await addTodo(
      title: '后天到期',
      start: DateTime(2026, 12, 21),
      due: DateTime(2026, 12, 23, 8),
    );
    final noDueId = await addTodo(
      title: '无截止',
      start: DateTime(2026, 12, 21),
    );
    final startTomorrowId = await addTodo(
      title: '明天才开始',
      start: DateTime(2026, 12, 22),
      due: DateTime(2026, 12, 22, 9),
    );
    // 以下不进明天视图：未来才开始（start > 明天）、已完成。
    await addTodo(
      title: '后天开始·明天到期',
      start: DateTime(2026, 12, 23),
      due: DateTime(2026, 12, 22, 9),
    );
    final doneId = await addTodo(
      title: '已完成·明天到期',
      start: DateTime(2026, 12, 21),
      due: DateTime(2026, 12, 22, 8),
    );
    await todos.setDone(doneId, true);

    await pumpCard(tester);
    await tapTomorrow(tester);

    expect(find.text('后天到期'), findsOneWidget);
    expect(find.text('无截止'), findsOneWidget);
    expect(find.text('明天才开始'), findsOneWidget);
    expect(find.text('后天开始·明天到期'), findsNothing);
    expect(find.text('已完成·明天到期'), findsNothing);
    expect(
      find.byKey(const Key('home-todo-more')),
      findsNothing,
      reason: 'B2 集合正好 3 条（未来开始/已完成不计）',
    );
    expect(
      find.byKey(const Key('home-agenda-empty-tomorrow-todos')),
      findsNothing,
    );
    expect(find.byKey(const Key('home-agenda-empty-tomorrow')), findsNothing);

    // 后天 / 无截止 / 明天才开始均无「已逾期」标签，也不是 danger 文本。
    for (final id in [dayAfterId, noDueId, startTomorrowId]) {
      expect(find.byKey(Key('home-agenda-overdue-tag-$id')), findsNothing);
    }
    expect(
      find.byKey(Key('home-todo-due-$noDueId')),
      findsNothing,
      reason: '无截止不显示截止文案',
    );
    final dayAfterDue = tester.widget<Text>(
      find.byKey(Key('home-todo-due-$dayAfterId')),
    );
    expect(dayAfterDue.data, '12月23日 08:00');
    final startTomorrowDue = tester.widget<Text>(
      find.byKey(Key('home-todo-due-$startTomorrowId')),
    );
    expect(startTomorrowDue.data, '明天 09:00');
    final danger = AppSemanticColors.of(
      tester.element(find.byKey(Key('home-todo-due-$dayAfterId'))),
    ).danger;
    expect(dayAfterDue.style?.color, isNot(danger));
    expect(startTomorrowDue.style?.color, isNot(danger));

    // 只读：无勾选框/无快速添加。
    for (final id in [dayAfterId, noDueId, startTomorrowId]) {
      expect(find.byKey(Key('home-todo-check-$id')), findsNothing);
    }
    expect(find.byKey(const Key('home-todo-quick-add-field')), findsNothing);
  });

  testWidgets('明天 B2 截断：逾期/今天到期占满前 3 → 3 条 + 「还有 3 条」；明天到期/长期被截', (tester) async {
    clock = DateTime(2026, 12, 21, 10); // 周一
    final overdue1Id = await addTodo(
      title: '逾期1',
      due: DateTime(2026, 12, 20, 9),
      priority: 2,
    );
    final overdue2Id = await addTodo(
      title: '逾期2',
      due: DateTime(2026, 12, 20, 10),
      priority: 2,
    );
    final todayId = await addTodo(
      title: '今天到期',
      due: DateTime(2026, 12, 21, 9),
    );
    await addTodo(
      title: '明天到期',
      start: DateTime(2026, 12, 21),
      due: DateTime(2026, 12, 22, 8),
    );
    await addTodo(
      title: '后天到期',
      start: DateTime(2026, 12, 21),
      due: DateTime(2026, 12, 23, 8),
    );
    await addTodo(title: '无截止', start: DateTime(2026, 12, 21));

    await pumpCard(tester);
    await tapTomorrow(tester);

    expect(find.text('逾期1'), findsOneWidget);
    expect(find.text('逾期2'), findsOneWidget);
    expect(find.text('今天到期'), findsOneWidget);
    expect(find.text('明天到期'), findsNothing, reason: 'B2 集合第 4 条被截断');
    expect(find.text('后天到期'), findsNothing);
    expect(find.text('无截止'), findsNothing);
    expect(find.byKey(const Key('home-todo-more')), findsOneWidget);
    expect(find.text('还有 3 条'), findsOneWidget);
    expect(find.byKey(Key('home-agenda-overdue-tag-$todayId')), findsOneWidget);
    expect(
      find.byKey(const Key('home-agenda-empty-tomorrow-todos')),
      findsNothing,
    );
    expect(find.byKey(const Key('home-todo-quick-add-field')), findsNothing);
    for (final id in [overdue1Id, overdue2Id, todayId]) {
      expect(find.byKey(Key('home-todo-check-$id')), findsNothing);
    }
  });
}
