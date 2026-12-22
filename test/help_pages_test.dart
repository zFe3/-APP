import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/app/widgets/app_widgets.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/features/focus/focus_controller.dart';
import 'package:student_overview/features/focus/focus_page.dart';
import 'package:student_overview/features/guide/guide_anchors.dart';
import 'package:student_overview/features/guide/guide_controller.dart';
import 'package:student_overview/features/help/help_content.dart';
import 'package:student_overview/features/home/home_page.dart';
import 'package:student_overview/features/laundry/laundry_page.dart';
import 'package:student_overview/features/settings/settings_page.dart';
import 'package:student_overview/features/timetable/timetable_page.dart';
import 'package:student_overview/features/todo/todo_page.dart';
import 'package:student_overview/features/wardrobe/wardrobe_page.dart';

import 'support/focus_fakes.dart';
import 'support/reminder_fakes.dart';

/// R21 W3：各页「?」帮助弹层（7 页）+「重看引导」+ 首页/课表 AppBar 计数不变。
///
/// 契约：
/// - 7 页（含设置）点 `app-help-button` → `page-help-sheet`、标题 `X怎么用`、
///   条目 ≥3、`help-replay-guide` / `help-sheet-close` 在；点「知道了」关闭；
/// - 点「重看引导」→ 弹层关闭，引导会话非空且为 replay 第 1 步（无宿主时只验状态）；
/// - 首页 AppBar `IconButton` 仍 4 个、课表仍 2 个（帮助按钮不是 IconButton）；
/// - 首页引导换到待办步时能滚到待办卡，换到衣柜/设置步回到顶部。
void main() {
  late AppDatabase db;
  late DateTime now;
  late FakeFocusAlertPlatform alert;
  late FakeCredentialStore store;
  late FakeReminderPlatform reminder;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    now = DateTime(2026, 12, 21, 20);
    alert = FakeFocusAlertPlatform();
    store = FakeCredentialStore();
    reminder = FakeReminderPlatform();
  });

  tearDown(() => db.close());

  Future<void> pumpPage(
    WidgetTester tester,
    Widget page, {
    Size size = const Size(420, 950),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dbProvider.overrideWithValue(db),
          laundryClockProvider.overrideWithValue(() => now),
          todoClockProvider.overrideWithValue(() => now),
          focusClockProvider.overrideWithValue(() => now),
          outfitClockProvider.overrideWithValue(() => now),
          focusAlertPlatformProvider.overrideWithValue(alert),
          credentialStoreProvider.overrideWithValue(store),
          reminderPlatformProvider.overrideWithValue(reminder),
        ],
        child: MaterialApp(home: page),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openHelp(WidgetTester tester) async {
    final button = find.byKey(const ValueKey('app-help-button'));
    expect(button, findsOneWidget, reason: '每页 AppBar 应有一个「?」帮助按钮');
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  GuideSession? guideSession(WidgetTester tester) {
    final anchor = find.byKey(const ValueKey('app-help-button'));
    final container = ProviderScope.containerOf(tester.element(anchor));
    return container.read(guideControllerProvider);
  }

  final pageCases = <({HelpPage page, Widget pageWidget})>[
    (page: HelpPage.home, pageWidget: const HomePage()),
    (page: HelpPage.timetable, pageWidget: const TimetablePage()),
    (page: HelpPage.todo, pageWidget: const TodoPage()),
    (page: HelpPage.focus, pageWidget: const FocusPage()),
    (page: HelpPage.wardrobe, pageWidget: const WardrobePage()),
    (page: HelpPage.laundry, pageWidget: const LaundryPage()),
    (page: HelpPage.settings, pageWidget: const SettingsPage()),
  ];

  for (final c in pageCases) {
    final name = helpPageTitle(c.page);
    final entries = pageHelpEntries[c.page]!;

    testWidgets('$name：点「?」打开帮助弹层，标题/条目/按钮齐全，点「知道了」关闭', (tester) async {
      await pumpPage(tester, c.pageWidget);

      await openHelp(tester);

      expect(find.byKey(const ValueKey('page-help-sheet')), findsOneWidget);
      expect(find.text('$name怎么用'), findsOneWidget);
      expect(tester.takeException(), isNull);

      final sheet = find.byKey(const ValueKey('page-help-sheet'));
      // 条目一条不少（Column 非懒构建，滚动外也已建好）。
      for (var i = 0; i < entries.length; i++) {
        expect(
          find.byKey(ValueKey('help-entry-${c.page.name}-$i')),
          findsOneWidget,
          reason: '$name 第 ${i + 1} 条',
        );
        // 条目文案在弹层内唯一定位（页面本身可能有同名标题/按钮文案）。
        expect(
          find.descendant(of: sheet, matching: find.text(entries[i].title)),
          findsOneWidget,
          reason: '$name: ${entries[i].title}',
        );
        expect(
          find.descendant(of: sheet, matching: find.text(entries[i].body)),
          findsOneWidget,
          reason: '$name: ${entries[i].title} 正文',
        );
      }
      expect(entries.length, greaterThanOrEqualTo(3));
      expect(entries.length, lessThanOrEqualTo(6));

      // 两个动作：重看引导（次）+ 知道了（主）。
      expect(find.byKey(const ValueKey('help-replay-guide')), findsOneWidget);
      expect(find.byKey(const ValueKey('help-sheet-close')), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, '重看引导'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, '知道了'), findsOneWidget);

      final close = find.byKey(const ValueKey('help-sheet-close'));
      await tester.ensureVisible(close);
      await tester.pumpAndSettle();
      await tester.tap(close);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('page-help-sheet')), findsNothing);
      expect(guideSession(tester), isNull, reason: '仅关闭弹层不应开启引导');
    });

    testWidgets('$name：弹层点「重看引导」→ 弹层关闭并进入 replay 第 1 步', (tester) async {
      await pumpPage(tester, c.pageWidget);
      await openHelp(tester);

      final replay = find.byKey(const ValueKey('help-replay-guide'));
      await tester.ensureVisible(replay);
      await tester.pumpAndSettle();
      await tester.tap(replay);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('page-help-sheet')), findsNothing);
      final session = guideSession(tester);
      expect(session, isNotNull, reason: '重看引导应开启引导会话');
      expect(session!.stepIndex, 0);
      expect(session.replay, isTrue, reason: '帮助弹层入口是重放模式，不写已看状态');
    });
  }

  testWidgets('首页 AppBar：帮助按钮在、IconButton 仍 4 个、既有 tooltip 不变', (tester) async {
    await pumpPage(tester, const HomePage());

    final appBar = find.byType(AppBar);
    expect(
      find.descendant(of: appBar, matching: find.byType(IconButton)),
      findsNWidgets(4),
      reason: '帮助按钮不得用 IconButton，既有 4 个图标计数不变',
    );
    expect(
      find.descendant(
        of: appBar,
        matching: find.byKey(const ValueKey('app-help-button')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: appBar, matching: find.byType(AppHelpButton)),
      findsOneWidget,
    );
    for (final tooltip in const ['衣柜', '刷新天气', '待办', '设置', '怎么用']) {
      expect(
        find.descendant(of: appBar, matching: find.byTooltip(tooltip)),
        findsOneWidget,
        reason: tooltip,
      );
    }
  });

  testWidgets('课表 AppBar：帮助按钮在、IconButton 仍 2 个；导入/清空 tooltip 与 Key 不变', (tester) async {
    await pumpPage(tester, const TimetablePage());

    final appBar = find.byType(AppBar);
    expect(
      find.descendant(of: appBar, matching: find.byType(IconButton)),
      findsNWidgets(2),
      reason: '帮助按钮不得用 IconButton，既有 2 个图标计数不变',
    );
    expect(find.byKey(const ValueKey('import-action')), findsOneWidget);
    expect(
      find.descendant(of: appBar, matching: find.byTooltip('导入课表')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: appBar, matching: find.byTooltip('清空课表')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: appBar,
        matching: find.byKey(const ValueKey('app-help-button')),
      ),
      findsOneWidget,
    );
  });

  testWidgets('首页引导：换到待办步自动滚到待办卡，再换到衣柜/设置步回到顶部', (tester) async {
    await pumpPage(tester, const HomePage(), size: const Size(420, 420));

    final container = ProviderScope.containerOf(
      tester.element(find.byType(HomePage)),
    );
    final guide = container.read(guideControllerProvider.notifier);

    // 第 1 步会把天气卡对齐到视口顶部（约 12 的页顶内边距），不是 0。
    guide.startFirstRun();
    await tester.pumpAndSettle();

    final weather = find.byKey(GuideAnchors.keyOf(GuideAnchorIds.homeWeather));
    expect(weather, findsOneWidget);
    expect(tester.getTopLeft(weather).dy, lessThan(150));

    final scrollable = find.byType(Scrollable).first;
    final beforeScroll = tester.state<ScrollableState>(scrollable).position.pixels;
    expect(beforeScroll, lessThan(20));

    guide.next(); // 第 2 步：穿搭
    await tester.pumpAndSettle();
    guide.next(); // 第 3 步：课表（不在首页）
    await tester.pumpAndSettle();
    guide.next(); // 第 4 步：待办 + 专注
    await tester.pumpAndSettle();

    final todo = find.byKey(GuideAnchors.keyOf(GuideAnchorIds.homeTodo));
    expect(todo, findsOneWidget, reason: '待办锚点应已挂载');
    final todoTop = tester.getTopLeft(todo).dy;
    expect(todoTop, greaterThanOrEqualTo(0));
    expect(todoTop, lessThan(150), reason: '待办卡应被滚进视口顶部，实际 $todoTop');
    final afterScroll = tester.state<ScrollableState>(scrollable).position.pixels;
    expect(afterScroll, greaterThan(beforeScroll), reason: '应确实发生了滚动');

    guide.next(); // 第 5 步：衣柜/设置 → 滚回顶部
    await tester.pumpAndSettle();

    final weatherAgain = find.byKey(
      GuideAnchors.keyOf(GuideAnchorIds.homeWeather),
    );
    expect(weatherAgain, findsOneWidget);
    expect(tester.getTopLeft(weatherAgain).dy, lessThan(150));
    expect(
      tester.state<ScrollableState>(scrollable).position.pixels,
      lessThan(20),
      reason: '换到衣柜/设置步应回到首页顶部',
    );
    expect(tester.takeException(), isNull);
  });
}
