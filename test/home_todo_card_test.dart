import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/app/shell_tab.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/todo_repository.dart';
import 'package:student_overview/domain/todo.dart';
import 'package:student_overview/features/home/home_page.dart';
import 'package:student_overview/features/home/widgets/todo_card.dart';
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

  void usePhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(420, 950);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> pumpCard(WidgetTester tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(
      ProviderScope(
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

  testWidgets('今天 + 逾期：逾期在前，组内优先级高在前，最多 3 条 + 还有 N 条；NULL 旧任务也计入', (tester) async {
    await repo.add(
      title: '逾期中',
      dueAt: todoMs(DateTime(2026, 12, 20, 9)),
      priority: 1,
    );
    await repo.add(
      title: '逾期高',
      dueAt: todoMs(DateTime(2026, 12, 20, 10)),
      priority: 2,
    );
    await repo.add(
      title: '逾期低',
      dueAt: todoMs(DateTime(2026, 12, 19, 10)),
      priority: 0,
    );
    await repo.add(
      title: '今天高',
      dueAt: todoMs(DateTime(2026, 12, 21, 8)),
      priority: 2,
    );
    await repo.add(
      title: '今天中',
      dueAt: todoMs(DateTime(2026, 12, 21)),
      priority: 1,
    );
    await repo.add(title: '旧明天也进今天', dueAt: todoMs(DateTime(2026, 12, 22, 8)));
    await repo.add(title: '旧无截止也进今天');
    await repo.add(
      title: '未来开始不显示',
      startAt: todoMs(DateTime(2026, 12, 22)),
      dueAt: todoMs(DateTime(2026, 12, 22, 8)),
    );
    final doneId = await repo.add(
      title: '已完成不显示',
      dueAt: todoMs(DateTime(2026, 12, 21)),
    );
    await repo.setDone(doneId, true);

    await pumpCard(tester);

    final high = tester.getTopLeft(find.text('逾期高')).dy;
    final mid = tester.getTopLeft(find.text('逾期中')).dy;
    final low = tester.getTopLeft(find.text('逾期低')).dy;
    expect(high, lessThan(mid));
    expect(mid, lessThan(low));
    expect(find.textContaining('已逾期 ·'), findsNWidgets(3));
    expect(find.text('今天高'), findsNothing, reason: '前 3 条都是逾期');
    expect(find.text('今天中'), findsNothing);
    expect(find.byKey(const Key('home-todo-more')), findsOneWidget);
    expect(find.text('还有 4 条'), findsOneWidget);
    expect(find.text('旧明天也进今天'), findsNothing);
    expect(find.text('旧无截止也进今天'), findsNothing);
    expect(find.text('未来开始不显示'), findsNothing);
    expect(find.text('已完成不显示'), findsNothing);
  });

  testWidgets('空态轻量显示；快速添加回车即建，默认今天/中优先级', (tester) async {
    await pumpCard(tester);
    expect(find.byKey(const Key('home-todo-empty')), findsOneWidget);
    expect(find.text('今天没有待办'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('home-todo-quick-add-field')),
      '买牛奶',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    var rows = await db.select(db.todos).get();
    expect(rows, hasLength(1));
    expect(rows.single.title, '买牛奶');
    expect(rows.single.dueAt, todoMs(DateTime(2026, 12, 21)));
    expect(rows.single.dueLabel, isNull);
    expect(rows.single.priority, 1);
    expect(rows.single.done, isFalse);
    expect(find.byKey(const Key('home-todo-empty')), findsNothing);
    expect(find.text('买牛奶'), findsOneWidget);
    final field = tester.widget<TextField>(
      find.byKey(const Key('home-todo-quick-add-field')),
    );
    expect(field.controller!.text, isEmpty);

    // 右侧按钮也能添加；空标题不落库。
    await tester.enterText(
      find.byKey(const Key('home-todo-quick-add-field')),
      '   ',
    );
    await tester.tap(find.byKey(const Key('home-todo-quick-add-button')));
    await tester.pumpAndSettle();
    expect(await db.select(db.todos).get(), hasLength(1));

    await tester.enterText(
      find.byKey(const Key('home-todo-quick-add-field')),
      '买面包',
    );
    await tester.tap(find.byKey(const Key('home-todo-quick-add-button')));
    await tester.pumpAndSettle();
    rows = await db.select(db.todos).get();
    expect(rows.map((t) => t.title), containsAll(['买牛奶', '买面包']));
  });

  testWidgets('行内勾选即完成并刷新；今天没有剩余就回到轻量空态', (tester) async {
    final id = await repo.add(
      title: '取快递',
      dueAt: todoMs(DateTime(2026, 12, 21)),
    );
    await pumpCard(tester);

    await tester.tap(find.byKey(Key('home-todo-check-$id')));
    await tester.pumpAndSettle();

    final row = (await repo.byId(id))!;
    expect(row.done, isTrue);
    expect(row.doneAt, isNotNull);
    expect(find.text('取快递'), findsNothing);
    expect(find.text('今天没有待办'), findsOneWidget);
  });

  testWidgets('顶栏无待办入口；「查看全部」独立场景 push 待办页、壳层内切待办 Tab', (
    tester,
  ) async {
    usePhoneSize(tester);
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

    // D2 顶栏收敛：今天顶栏只 `?` + 刷新天气，旧待办入口已移除。
    expect(find.byKey(const Key('home-todo-button')), findsNothing);
    expect(find.byTooltip('待办'), findsNothing);
    expect(find.byKey(const Key('home-refresh-weather')), findsOneWidget);

    // 独立 pump（无壳层）：「查看全部」回退 push 待办页，返回回今天。
    await tester.ensureVisible(find.byKey(const Key('home-todo-view-all')));
    await tester.tap(find.byKey(const Key('home-todo-view-all')));
    await tester.pumpAndSettle();
    expect(find.byType(TodoPage), findsOneWidget);
    expect(find.text('还没有待办'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(TodoPage), findsNothing);

    // 壳层内：「查看全部」切到待办 Tab（不 push 新页）。
    ShellTab? selected;
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          dbProvider.overrideWithValue(db),
          todoClockProvider.overrideWithValue(() => clock),
        ],
        child: MaterialApp(
          home: ShellScope(
            currentTab: ShellTab.today,
            onSelect: (tab) => selected = tab,
            child: const HomePage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('home-todo-view-all')));
    await tester.tap(find.byKey(const Key('home-todo-view-all')));
    await tester.pumpAndSettle();
    expect(selected, ShellTab.todo);
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(TodoPage), findsNothing);
  });
}
