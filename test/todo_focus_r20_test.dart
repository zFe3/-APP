import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/app/widgets/app_widgets.dart';
import 'package:student_overview/data/datasources/weather/weather_clients.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/todo_repository.dart';
import 'package:student_overview/data/secure_key_store.dart';
import 'package:student_overview/domain/todo.dart';
import 'package:student_overview/features/focus/focus_controller.dart';
import 'package:student_overview/features/focus/focus_page.dart';
import 'package:student_overview/features/onboarding/onboarding_page.dart';
import 'package:student_overview/features/todo/todo_page.dart';

import 'support/focus_fakes.dart';
import 'package:student_overview/app/icons/unipage_icons.dart';

/// secure storage 在 widget test 里没有平台通道，用内存实现替身。
class _FakeStore implements CredentialStore {
  WeatherCredentials? creds;

  @override
  Future<WeatherCredentials?> read() async => creds;

  @override
  Future<void> save(WeatherCredentials c) async => creds = c;

  @override
  Future<void> clear() async => creds = null;

  @override
  Future<bool> get hasCredentials async => creds != null;
}

/// R20 W3/CP2：待办 / 专注 / 首启三页的结构统一验收。
///
/// 只钉「结构 + Key + 类型」的高价值契约（AppCard 行、SectionHeader 风格分组头、
/// 语义容器告警、底栏固定主按钮），细粒度行为仍由既有页面测试覆盖。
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

  Future<void> pumpTodo(WidgetTester tester) async {
    useSize(tester, const Size(420, 950));
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          dbProvider.overrideWithValue(db),
          todoClockProvider.overrideWithValue(() => now),
        ],
        child: const MaterialApp(home: TodoPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('待办：错误态保留「待办加载失败 / 重试」；空态 + 顶栏 + 在', (tester) async {
    useSize(tester, const Size(420, 950));
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          dbProvider.overrideWithValue(db),
          todoClockProvider.overrideWithValue(() => now),
          todoBoardProvider.overrideWithValue(
            AsyncValue<TodoBoard>.error(StateError('读取失败'), StackTrace.empty),
          ),
        ],
        child: const MaterialApp(home: TodoPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('待办加载失败'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, '重试'), findsOneWidget);

    await pumpTodo(tester);
    expect(find.byKey(const Key('todo-empty')), findsOneWidget);
    expect(find.text('还没有待办'), findsOneWidget);
    // §5-5：空库仍渲染专注小条 + 本周进度（空态在其下方；引导第 4 步锚点可用）。
    expect(find.byKey(const Key('todo-focus-strip')), findsOneWidget);
    expect(find.byKey(const Key('todo-week-progress')), findsOneWidget);
    // 顶栏 `+` 为纯图标：tooltip 不参与 find.text，空态文案也不再含「添加待办」。
    expect(find.text('添加待办'), findsNothing);
    final add = find.byKey(const Key('todo-add-fab'));
    expect(add, findsOneWidget);
    expect(tester.widget(add), isA<MochiCircleIconButton>());
    expect(
      find.descendant(of: find.byType(AppBar), matching: add),
      findsOneWidget,
      reason: '＋ 已从 FAB 移到顶栏',
    );
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets('待办：分组头 Key 在标题 Text 上；行卡 AppCard 无整卡按压、行高紧凑、内容区可进编辑', (
    tester,
  ) async {
    final repo = TodoRepository(db, clock: () => now);
    final id = await repo.add(
      title: '交高数作业',
      dueAt: todoMs(DateTime(2026, 12, 21, 9)),
      priority: 2,
    );
    await pumpTodo(tester);

    final section = find.byKey(const Key('todo-section-today'));
    expect(section, findsOneWidget);
    expect(tester.widget<Text>(section).data, '今天');
    expect(find.byKey(const Key('todo-list')), findsOneWidget);

    final row = find.byKey(Key('todo-row-$id'));
    expect(row, findsOneWidget);
    final card = tester.widget<AppCard>(row);
    expect(
      card.onTap,
      isNull,
      reason: '勾选是 100+/天操作：行卡不做整卡 0.985 按压，只有内容区 InkWell 进编辑',
    );
    expect(
      tester.getSize(row).height,
      lessThanOrEqualTo(88),
      reason: '行高保持紧凑：420×950 下 4 行顺序断言不能因掉出 cache 失败',
    );
    expect(
      find.descendant(of: row, matching: find.byKey(Key('todo-check-$id'))),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row, matching: find.byKey(Key('todo-priority-$id'))),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row, matching: find.byKey(Key('todo-due-$id'))),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row, matching: find.byIcon(UnipageIcons.chevronRight)),
      findsOneWidget,
    );

    // 点内容区 → 进编辑弹层；勾选不改行卡语义（不弹编辑）。
    await tester.tap(find.text('交高数作业'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('todo-title-field')), findsOneWidget);
  });

  testWidgets('专注：计时字号 ≥64；自定义时长仍是 OutlinedButton + AlertDialog 双输入', (
    tester,
  ) async {
    useSize(tester, const Size(420, 950));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dbProvider.overrideWithValue(db),
          focusClockProvider.overrideWithValue(() => now),
          focusAlertPlatformProvider.overrideWithValue(alert),
        ],
        child: const MaterialApp(home: FocusPage()),
      ),
    );
    await tester.pumpAndSettle();

    final timer = tester.widget<Text>(find.byKey(const Key('focus-timer')));
    expect(timer.style?.fontSize, greaterThanOrEqualTo(64));
    expect(find.byKey(const Key('focus-today-stats')), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsNothing);

    final customButton = find.byKey(const Key('focus-custom-button'));
    expect(tester.widget(customButton), isA<OutlinedButton>());
    await tester.ensureVisible(customButton);
    await tester.tap(customButton);
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.byKey(const Key('focus-custom-focus-field')), findsOneWidget);
    expect(find.byKey(const Key('focus-custom-rest-field')), findsOneWidget);
    await tester.tap(find.byKey(const Key('focus-custom-cancel')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('首启：开始使用 FilledButton 唯一、固定在底栏，350×480 可见且高 ≥48', (tester) async {
    useSize(tester, const Size(350, 480));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dbProvider.overrideWithValue(db),
          credentialStoreProvider.overrideWithValue(_FakeStore()),
        ],
        child: const MaterialApp(home: OnboardingPage()),
      ),
    );
    await tester.pumpAndSettle();

    final button = find.widgetWithText(FilledButton, '开始使用');
    expect(button, findsOneWidget);
    expect(
      find.ancestor(of: button, matching: find.byType(Scrollable)),
      findsNothing,
      reason: '开始使用固定在底栏，不能放进滚动区',
    );
    final rect = tester.getRect(button);
    expect(rect.top, greaterThanOrEqualTo(0));
    expect(rect.bottom, lessThanOrEqualTo(480.5));
    expect(rect.height, greaterThanOrEqualTo(47.5));

    // 卡片统一后两张分组卡仍在，Host/Key 输入顺序不变。
    expect(find.text('所在城市'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('和风天气（可选）'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('和风天气（可选）'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
  });
}
