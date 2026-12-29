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
import 'package:student_overview/domain/todo.dart';
import 'package:student_overview/features/todo/todo_page.dart';

void main() {
  late AppDatabase db;
  late DateTime clock;
  late TodoRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    clock = DateTime(2026, 12, 21, 10); // 周一
    repo = TodoRepository(db, clock: () => clock);
  });

  tearDown(() => db.close());

  Future<void> pumpPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 950);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dbProvider.overrideWithValue(db),
          todoClockProvider.overrideWithValue(() => clock),
        ],
        child: const MaterialApp(home: TodoPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('空态 + 添加一条：标题必填、默认今天/中优先级，落库并出现在「今天」', (tester) async {
    await pumpPage(tester);
    expect(find.byKey(const Key('todo-empty')), findsOneWidget);
    expect(find.text('还没有待办'), findsOneWidget);

    await tester.tap(find.byKey(const Key('todo-add-fab')));
    await tester.pumpAndSettle();
    expect(
      find.text('添加待办'),
      findsOneWidget,
      reason: '顶栏 + 为纯图标（tooltip 不算文本），只剩弹层标题',
    );
    expect(
      tester
          .widget<ChoiceChip>(find.byKey(const Key('todo-priority-medium')))
          .selected,
      isTrue,
      reason: '默认中优先级',
    );

    // 标题为空：不落库、不关弹层。
    await tester.tap(find.byKey(const Key('todo-save-button')));
    await tester.pumpAndSettle();
    expect(find.text('请填写标题'), findsOneWidget);
    expect(await db.select(db.todos).get(), isEmpty);

    await tester.enterText(find.byKey(const Key('todo-title-field')), '交高数作业');
    await tester.enterText(find.byKey(const Key('todo-note-field')), '第三章习题');
    await tester.ensureVisible(find.byKey(const Key('todo-save-button')));
    await tester.tap(find.byKey(const Key('todo-save-button')));
    await tester.pumpAndSettle();

    final rows = await db.select(db.todos).get();
    expect(rows, hasLength(1));
    final row = rows.single;
    expect(row.title, '交高数作业');
    expect(row.note, '第三章习题');
    expect(row.dueAt, todoMs(DateTime(2026, 12, 21)));
    expect(row.dueLabel, isNull);
    expect(row.priority, 1);
    expect(row.done, isFalse);

    expect(find.byKey(const Key('todo-section-today')), findsOneWidget);
    expect(find.byKey(Key('todo-row-${row.id}')), findsOneWidget);
    expect(find.text('交高数作业'), findsOneWidget);
    expect(find.byKey(Key('todo-due-${row.id}')), findsOneWidget);
    expect(find.text('今天'), findsWidgets);
    expect(find.text('第三章习题'), findsOneWidget);
  });

  testWidgets('同组高优先级在前，同优先级按截止时间', (tester) async {
    await repo.add(
      title: '低优先级',
      dueAt: todoMs(DateTime(2026, 12, 21, 8)),
      priority: 0,
    );
    await repo.add(
      title: '中优先级',
      dueAt: todoMs(DateTime(2026, 12, 21, 8)),
      priority: 1,
    );
    await repo.add(
      title: '高优先级晚',
      dueAt: todoMs(DateTime(2026, 12, 21, 20)),
      priority: 2,
    );
    await repo.add(
      title: '高优先级早',
      dueAt: todoMs(DateTime(2026, 12, 21, 9)),
      priority: 2,
    );
    await pumpPage(tester);

    final highEarly = tester.getTopLeft(find.text('高优先级早')).dy;
    final highLate = tester.getTopLeft(find.text('高优先级晚')).dy;
    final medium = tester.getTopLeft(find.text('中优先级')).dy;
    final low = tester.getTopLeft(find.text('低优先级')).dy;
    expect(highEarly, lessThan(highLate));
    expect(highLate, lessThan(medium));
    expect(medium, lessThan(low));
  });

  testWidgets('勾完成 → 进「已完成」；取消完成 → 回「今天」', (tester) async {
    final id = await repo.add(
      title: '取快递',
      dueAt: todoMs(DateTime(2026, 12, 21)),
    );
    await pumpPage(tester);
    expect(find.byKey(const Key('todo-section-today')), findsOneWidget);

    await tester.tap(find.byKey(Key('todo-check-$id')));
    await tester.pumpAndSettle();

    var row = await repo.byId(id);
    expect(row!.done, isTrue);
    expect(row.doneAt, isNotNull);
    expect(find.byKey(const Key('todo-section-today')), findsNothing);
    expect(find.byKey(const Key('todo-section-done')), findsOneWidget);
    expect(find.text('取快递'), findsOneWidget);

    await tester.tap(find.byKey(Key('todo-check-$id')));
    await tester.pumpAndSettle();
    row = await repo.byId(id);
    expect(row!.done, isFalse);
    expect(row.doneAt, isNull);
    expect(find.byKey(const Key('todo-section-today')), findsOneWidget);
    expect(find.byKey(const Key('todo-section-done')), findsNothing);
  });

  testWidgets('编辑：改标题/优先级、清除日期 → 无截止，NULL=立即生效仍留「今天」', (tester) async {
    final id = await repo.add(
      title: '旧标题',
      note: '旧备注',
      dueAt: todoMs(DateTime(2026, 12, 21, 8)),
      priority: 2,
    );
    await pumpPage(tester);

    await tester.tap(find.text('旧标题'));
    await tester.pumpAndSettle();
    expect(find.text('编辑待办'), findsOneWidget);
    expect(
      tester
          .widget<ChoiceChip>(find.byKey(const Key('todo-priority-high')))
          .selected,
      isTrue,
    );
    expect(find.text('开始：立即生效'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('todo-title-field')), '新标题');
    await tester.tap(find.byKey(const Key('todo-priority-low')));
    await tester.tap(find.byKey(const Key('todo-due-none')));
    await tester.pumpAndSettle();
    expect(find.text('不设截止日期，立即生效，一直在「今天」。'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('todo-save-button')));
    await tester.tap(find.byKey(const Key('todo-save-button')));
    await tester.pumpAndSettle();

    final row = (await repo.byId(id))!;
    expect(row.title, '新标题');
    expect(row.note, '旧备注');
    expect(row.priority, 0);
    expect(row.dueAt, isNull);
    expect(row.dueLabel, isNull);
    expect(row.startAt, isNull, reason: 'NULL = 立即生效，不回填');
    expect(find.text('新标题'), findsOneWidget);
    expect(find.byKey(const Key('todo-section-today')), findsOneWidget);
    expect(find.byKey(const Key('todo-section-noDate')), findsNothing);
  });

  testWidgets('删除：编辑弹层里删掉，空库回到空态', (tester) async {
    final id = await repo.add(title: '要删的待办');
    await pumpPage(tester);

    await tester.tap(find.text('要删的待办'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('todo-delete-button')));
    await tester.tap(find.byKey(const Key('todo-delete-button')));
    await tester.pumpAndSettle();

    expect(await repo.byId(id), isNull);
    expect(find.byKey(const Key('todo-empty')), findsOneWidget);
    expect(find.text('要删的待办'), findsNothing);
  });

  testWidgets('没有课表：「下节课前」禁用并提示', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.byKey(const Key('todo-add-fab')));
    await tester.pumpAndSettle();

    final chip = tester.widget<ChoiceChip>(
      find.byKey(const Key('todo-due-before-class')),
    );
    expect(chip.onSelected, isNull);
    expect(find.byKey(const Key('todo-before-class-hint')), findsOneWidget);
    expect(find.textContaining('导入课表'), findsOneWidget);
  });

  testWidgets('课表没有未来课时：「下节课前」禁用并提示', (tester) async {
    await ScheduleRepository(db).replaceAllDetailed(
      slots: [
        TimetableSlotDraft(
          course: ParsedCourse(
            weekday: DateTime(2026, 12, 21).weekday,
            startMin: 8 * 60,
            endMin: 8 * 60 + 45,
            title: '已结课课程',
            location: '综2-B401',
          ),
          weeksMask: 0,
          fromPeriod: 1,
          toPeriod: 2,
        ),
      ],
      semesterStart: '2026-08-31',
      maxWeek: 17, // 12-21 已是第 17 周，周一 08:00 已过，后面没有课
    );
    await pumpPage(tester);
    await tester.tap(find.byKey(const Key('todo-add-fab')));
    await tester.pumpAndSettle();

    final chip = tester.widget<ChoiceChip>(
      find.byKey(const Key('todo-due-before-class')),
    );
    expect(chip.onSelected, isNull);
    expect(find.byKey(const Key('todo-before-class-hint')), findsOneWidget);
    expect(find.textContaining('没有未来课时'), findsOneWidget);
  });

  testWidgets('下节课前：选课算出下一次上课并写死 due_at/due_label，行内显示标签', (tester) async {
    clock = DateTime(2026, 12, 21, 7); // 周一 07:00，赶得上 08:00
    await ScheduleRepository(db).replaceAllDetailed(
      slots: [
        TimetableSlotDraft(
          course: ParsedCourse(
            weekday: DateTime(2026, 12, 21).weekday,
            startMin: 8 * 60,
            endMin: 8 * 60 + 45,
            title: '高等代数A1',
            location: '综2-B401',
          ),
          weeksMask: 0,
          fromPeriod: 1,
          toPeriod: 2,
        ),
      ],
      semesterStart: '2026-08-31',
      maxWeek: 19,
    );
    await pumpPage(tester);
    await tester.tap(find.byKey(const Key('todo-add-fab')));
    await tester.pumpAndSettle();

    final beforeClass = find.byKey(const Key('todo-due-before-class'));
    await tester.ensureVisible(beforeClass);
    await tester.tap(beforeClass);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('todo-course-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('高等代数A1').last);
    await tester.pumpAndSettle();

    expect(find.text('截止：下节课前 · 周一 08:00 综2-B401'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('todo-title-field')), '交高数作业');
    await tester.ensureVisible(find.byKey(const Key('todo-save-button')));
    await tester.tap(find.byKey(const Key('todo-save-button')));
    await tester.pumpAndSettle();

    final row = (await db.select(db.todos).get()).single;
    expect(row.dueAt, todoMs(DateTime(2026, 12, 21, 8)));
    expect(row.dueLabel, '下节课前 · 周一 08:00 综2-B401');
    expect(find.byKey(const Key('todo-section-today')), findsOneWidget);
    expect(find.text('下节课前 · 周一 08:00 综2-B401'), findsOneWidget);
  });
}
