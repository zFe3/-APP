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

/// R15 W2：待办编辑器的四个起止选项、落库与「开始 ≤ 截止」校验。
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

  Future<void> openAdd(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('todo-add-fab')));
    await tester.pumpAndSettle();
  }

  Future<void> tapMode(WidgetTester tester, String key) async {
    final finder = find.byKey(Key(key));
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> pickDate(WidgetTester tester, String key, String day) async {
    final finder = find.byKey(Key(key));
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
    await tester.tap(find.text(day).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    final button = find.byKey(const Key('todo-save-button'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('今日：默认开始与截止都落今天', (tester) async {
    await pumpPage(tester);
    await openAdd(tester);

    expect(
      tester.widget<ChoiceChip>(find.byKey(const Key('todo-due-today'))).selected,
      isTrue,
    );
    await tester.enterText(find.byKey(const Key('todo-title-field')), '今天的事');
    await save(tester);

    final row = (await repo.all()).single;
    expect(row.startAt, todoMs(DateTime(2026, 12, 21)));
    expect(row.dueAt, todoMs(DateTime(2026, 12, 21)));
    expect(find.byKey(const Key('todo-section-today')), findsOneWidget);
  });

  testWidgets('无截止：开始默认今天、不设截止，归今天而不是无日期', (tester) async {
    await pumpPage(tester);
    await openAdd(tester);
    await tapMode(tester, 'todo-due-none');
    await tester.enterText(find.byKey(const Key('todo-title-field')), '长期任务');
    await save(tester);

    final row = (await repo.all()).single;
    expect(row.startAt, todoMs(DateTime(2026, 12, 21)));
    expect(row.dueAt, isNull);
    expect(find.byKey(const Key('todo-section-today')), findsOneWidget);
    expect(find.byKey(const Key('todo-section-noDate')), findsNothing);
  });

  testWidgets('自定义起止：开始+截止落库；已开始但截止在后天仍留在今天', (tester) async {
    await pumpPage(tester);
    await openAdd(tester);
    await tapMode(tester, 'todo-due-custom');
    await pickDate(tester, 'todo-pick-date', '23');
    await tester.enterText(find.byKey(const Key('todo-title-field')), '后天交');
    await save(tester);

    final row = (await repo.all()).single;
    expect(row.startAt, todoMs(DateTime(2026, 12, 21)));
    expect(row.dueAt, todoMs(DateTime(2026, 12, 23)));
    expect(row.dueLabel, isNull);
    expect(find.byKey(const Key('todo-section-today')), findsOneWidget);
    expect(find.byKey(const Key('todo-section-later')), findsNothing);
    expect(find.text('后天交'), findsOneWidget);
  });

  testWidgets('自定义起止：截止可空，未来才开始的任务进「以后」', (tester) async {
    await pumpPage(tester);
    await openAdd(tester);
    await tapMode(tester, 'todo-due-custom');
    await pickDate(tester, 'todo-pick-start', '23');
    await tester.enterText(find.byKey(const Key('todo-title-field')), '从后天开始');
    await save(tester);

    final row = (await repo.all()).single;
    expect(row.startAt, todoMs(DateTime(2026, 12, 23)));
    expect(row.dueAt, isNull);
    expect(find.byKey(const Key('todo-section-later')), findsOneWidget);
    expect(find.byKey(const Key('todo-section-today')), findsNothing);
    expect(find.text('从后天开始'), findsOneWidget);
  });

  testWidgets('自定义起止：开始晚于截止被拒绝，不落库也不关弹层', (tester) async {
    await pumpPage(tester);
    await openAdd(tester);
    await tapMode(tester, 'todo-due-custom');
    await pickDate(tester, 'todo-pick-date', '20');
    await tester.enterText(find.byKey(const Key('todo-title-field')), '日期写反');
    await save(tester);

    expect(find.text('开始日期不能晚于截止日期'), findsOneWidget);
    expect(await repo.all(), isEmpty);
    expect(find.byKey(const Key('todo-title-field')), findsOneWidget, reason: '弹层不关闭');
  });

  testWidgets('编辑已有待办回显起止；直接保存不改变 start_at/due_at', (tester) async {
    final id = await repo.add(
      title: '旧的自定义任务',
      startAt: todoMs(DateTime(2026, 12, 20)),
      dueAt: todoMs(DateTime(2026, 12, 25)),
      priority: 1,
    );
    await pumpPage(tester);
    await tester.tap(find.text('旧的自定义任务'));
    await tester.pumpAndSettle();

    expect(find.text('编辑待办'), findsOneWidget);
    expect(
      tester.widget<ChoiceChip>(find.byKey(const Key('todo-due-custom'))).selected,
      isTrue,
    );
    expect(find.textContaining('开始：12月20日'), findsOneWidget);
    expect(find.textContaining('截止：12月25日'), findsOneWidget);

    await save(tester);
    final row = (await repo.byId(id))!;
    expect(row.startAt, todoMs(DateTime(2026, 12, 20)));
    expect(row.dueAt, todoMs(DateTime(2026, 12, 25)));
    expect(find.byKey(const Key('todo-section-today')), findsOneWidget);
  });

  testWidgets('下节课前：开始默认今天，截止仍为下一次上课', (tester) async {
    clock = DateTime(2026, 12, 21, 7); // 周一 07:00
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
    await openAdd(tester);
    await tapMode(tester, 'todo-due-before-class');
    await tester.tap(find.byKey(const Key('todo-course-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('高等代数A1').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('todo-title-field')), '交高数作业');
    await save(tester);

    final row = (await repo.all()).single;
    expect(row.startAt, todoMs(DateTime(2026, 12, 21)));
    expect(row.dueAt, todoMs(DateTime(2026, 12, 21, 8)));
    expect(row.dueLabel, '下节课前 · 周一 08:00 综2-B401');
    expect(find.byKey(const Key('todo-section-today')), findsOneWidget);
  });
}
