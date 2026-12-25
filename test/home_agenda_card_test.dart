import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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

  testWidgets('明天视图：周日→周一跨周；只读（无 Checkbox/无快速添加/不可编辑）；可切回今天', (tester) async {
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

    await addTodo(title: '逾期', due: DateTime(2026, 12, 26, 9));
    await addTodo(title: '今天要做', due: DateTime(2026, 12, 27, 9));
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

    expect(find.byKey(Key('home-agenda-course-$nextWeekId')), findsOneWidget);
    expect(find.text('下周一课'), findsOneWidget);
    expect(find.text('08:00'), findsOneWidget);
    expect(find.text('教101'), findsOneWidget);
    expect(find.text('第 1–2 节'), findsOneWidget);
    expect(find.text('本周一课'), findsNothing, reason: '本周的课不该出现在明天（第 2 周）');
    expect(find.text('明天要交的作业'), findsOneWidget);
    expect(find.text('明天开始做'), findsOneWidget);
    expect(find.text('今天要做'), findsNothing);
    expect(find.text('逾期'), findsNothing);

    // 只读：无勾选框、无快速添加、点标题不弹编辑。
    expect(find.byKey(Key('home-todo-check-$dueTomorrowId')), findsNothing);
    expect(find.byKey(Key('home-todo-check-$startTomorrowId')), findsNothing);
    expect(find.byKey(const Key('home-todo-quick-add-field')), findsNothing);
    expect(find.byKey(const Key('home-todo-quick-add-button')), findsNothing);
    await tester.tap(find.text('明天要交的作业'));
    await tester.pumpAndSettle();
    expect(find.byType(TodoEditorSheet), findsNothing);

    // 明天视图混排：08:00 课 → 08:00 待办 → 09:00 待办。
    double y(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(y('下周一课'), lessThan(y('明天要交的作业')));
    expect(y('明天要交的作业'), lessThan(y('明天开始做')));

    await tapToday(tester);
    expect(find.byKey(const Key('home-todo-quick-add-field')), findsOneWidget);
    expect(find.text('下周一课'), findsNothing, reason: '回到今天（周日）不显示周一课');
    expect(
      find.byKey(const Key('home-agenda-empty-today-courses')),
      findsOneWidget,
    );
    expect(find.text('今天要做'), findsOneWidget);
    expect(find.byKey(Key('home-todo-check-$dueTomorrowId')), findsOneWidget);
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
}
