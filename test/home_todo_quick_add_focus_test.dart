import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/app/route_observer.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/domain/todo.dart';
import 'package:student_overview/features/home/widgets/todo_card.dart';

/// R15 W1：首页快速添加待办不能「粘住」。
///
/// 聚焦后点别处/提交/页面被盖住返回/切后台，都应退出编辑、收起键盘；
/// 返回首页时不再自动把输入框顶起来。快速添加入口本身必须保留。
void main() {
  late AppDatabase db;
  late DateTime clock;
  late GlobalKey<NavigatorState> navigatorKey;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    clock = DateTime(2026, 12, 21, 10); // 周一
    navigatorKey = GlobalKey<NavigatorState>();
  });

  tearDown(() => db.close());

  Future<void> pumpCard(WidgetTester tester) async {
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
        child: MaterialApp(
          navigatorKey: navigatorKey,
          navigatorObservers: [appRouteObserver],
          home: const Scaffold(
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

  FocusNode focusOf(WidgetTester tester) => tester
      .widget<TextField>(find.byKey(const Key('home-todo-quick-add-field')))
      .focusNode!;

  Future<void> focusQuickAdd(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('home-todo-quick-add-field')));
    await tester.pump();
    expect(focusOf(tester).hasFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);
  }

  testWidgets('点别处：退出编辑并收起键盘，输入框仍在', (tester) async {
    await pumpCard(tester);
    await focusQuickAdd(tester);
    await tester.enterText(
      find.byKey(const Key('home-todo-quick-add-field')),
      '还没写完的草稿',
    );
    await tester.pump();

    // 点卡片空态文案（输入框之外、非按钮；R19 起卡头改为「今天 | 明天」分段）。
    await tester.tap(find.byKey(const Key('home-todo-empty')));
    await tester.pumpAndSettle();

    expect(focusOf(tester).hasFocus, isFalse);
    expect(tester.testTextInput.isVisible, isFalse);
    expect(find.byKey(const Key('home-todo-quick-add-field')), findsOneWidget);
    expect(find.text('还没写完的草稿'), findsOneWidget, reason: '只收键盘，不丢草稿');

    // 再点输入框仍能正常继续编辑；点别处也不影响快速添加入口。
    await tester.tap(find.byKey(const Key('home-todo-quick-add-field')));
    await tester.pump();
    expect(focusOf(tester).hasFocus, isTrue);
  });

  testWidgets('提交后：收起键盘并清空输入框，仍可继续添加', (tester) async {
    await pumpCard(tester);
    await focusQuickAdd(tester);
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
    expect(focusOf(tester).hasFocus, isFalse);
    expect(tester.testTextInput.isVisible, isFalse);
    expect(find.byKey(const Key('home-todo-quick-add-field')), findsOneWidget);
    final field = tester.widget<TextField>(
      find.byKey(const Key('home-todo-quick-add-field')),
    );
    expect(field.controller!.text, isEmpty);
    expect(find.text('买牛奶'), findsOneWidget);

    // 继续加第二条，说明快速添加入口没有被删掉。
    await focusQuickAdd(tester);
    await tester.enterText(
      find.byKey(const Key('home-todo-quick-add-field')),
      '买面包',
    );
    await tester.tap(find.byKey(const Key('home-todo-quick-add-button')));
    await tester.pumpAndSettle();
    expect((await db.select(db.todos).get()).map((t) => t.title), [
      '买牛奶',
      '买面包',
    ]);
    expect(focusOf(tester).hasFocus, isFalse);
  });

  testWidgets('页面被盖住再返回：重建首页不再自动打开，键盘不弹', (tester) async {
    await pumpCard(tester);
    await focusQuickAdd(tester);
    await tester.enterText(
      find.byKey(const Key('home-todo-quick-add-field')),
      '不提交就返回',
    );
    await tester.pump();

    // 模拟切到待办页/别处：盖住首页。
    navigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Center(child: Text('别的页面'))),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('别的页面'), findsOneWidget);

    // 返回首页：焦点不能被 Navigator 恢复，键盘不能自己弹出来。
    navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-todo-quick-add-field')), findsOneWidget);
    expect(focusOf(tester).hasFocus, isFalse);
    expect(tester.testTextInput.isVisible, isFalse);
    expect(find.text('不提交就返回'), findsOneWidget, reason: '草稿保留，但不自动进入编辑');

    // 返回后仍可手动点开继续添加。
    await focusQuickAdd(tester);
  });

  testWidgets('切后台再回来：退出编辑，回来不自动弹键盘', (tester) async {
    await pumpCard(tester);
    await focusQuickAdd(tester);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(focusOf(tester).hasFocus, isFalse);
    expect(tester.testTextInput.isVisible, isFalse);
    expect(find.byKey(const Key('home-todo-quick-add-field')), findsOneWidget);
  });
}
