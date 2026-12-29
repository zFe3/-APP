import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/icons/unipage_icons.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/app/widgets/app_widgets.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/features/focus/focus_controller.dart';
import 'package:student_overview/features/focus/focus_page.dart';
import 'package:student_overview/features/guide/guide_anchors.dart';
import 'package:student_overview/features/guide/guide_content.dart';
import 'package:student_overview/features/help/help_content.dart';
import 'package:student_overview/features/home/home_page.dart';
import 'package:student_overview/features/laundry/laundry_page.dart';
import 'package:student_overview/features/settings/settings_page.dart';
import 'package:student_overview/features/timetable/timetable_page.dart';
import 'package:student_overview/features/todo/todo_page.dart';
import 'package:student_overview/features/wardrobe/wardrobe_page.dart';

import 'support/focus_fakes.dart';
import 'support/reminder_fakes.dart';

/// R26 W3：AppBar 统一（`?` 左上 / 操作右上）+ 帮助/引导文案同步；
/// R28 2B：顶栏按「今天只留 ? + 刷新 / 课表 2 pill + ⋯ / 二级页返回 + ?」收敛，
/// 帮助新增 fitting 页、衣橱命名、8 类主题映射与引导 5 步文案/锚点同步。
///
/// 口径：
/// - 8 页（home/fitting/todo/wardrobe/laundry/settings/timetable/focus）的 `?` 都在
///   AppBar 左侧（`app-help-button` 在 AppBar 内且 center.dx < 屏宽/2）；
/// - 二级页（push 后 canPop=true）：返回键在最左、`?` 紧随其右（`app-page-back` 在
///   AppBar 内且 center.dx < help.center.dx，help.left ≥ back.right - 0.5），两键
///   各 48×48 热区、都在 AppBar 高度内；返回键仍可用 `tester.pageBack()`（英文
///   tooltip=Back）；正式中文 App tooltip=「返回」；
/// - 根路由（今天 / 直接 pump 的课表）：不画返回键；今天顶栏 = `?` + 刷新天气
///   （`home-refresh-weather`；0 个 `IconButton`，无衣柜/待办/设置入口）；
///   课表顶栏 = `?` + `semester-settings`、`import-action` 2 pill + `timetable-more`
///   （0 个 `IconButton`，清空移入 ⋯ 菜单）；`?` 不是 `IconButton`；
/// - 今天页引导锚点改 `homeWeather/homeOutfit/homeTodo`（卡片 GlobalKey）；旧
///   `homeAppBarWardrobe/homeAppBarSettings` 锚点不再挂载；
/// - 8 页点 `?` 仍打开 `page-help-sheet`（标题 `X怎么用`），可关闭；新文案断言：
///   首页入口（左上角问号与底部 Tab）、课表段 R29 口径、8 页帮助（含 fitting）、
///   每页正文 ≤80 字、帮助中心主题映射、引导 5 步（`tabs`/`shellBottomNav`）。
///
/// 本文件为 R26 W3 唯一新增测试；既有测试 0 改动。
void main() {
  late AppDatabase db;
  late DateTime now;
  late FakeFocusAlertPlatform alert;
  late FakeCredentialStore store;
  late FakeReminderPlatform reminder;

  const phone = Size(420, 950);

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    now = DateTime(2026, 12, 21, 20);
    alert = FakeFocusAlertPlatform();
    store = FakeCredentialStore();
    reminder = FakeReminderPlatform();
  });

  tearDown(() => db.close());

  ProviderScope scoped(Widget child) => ProviderScope(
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
    child: child,
  );

  void usePhoneSize(WidgetTester tester) {
    tester.view.physicalSize = phone;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  /// 直接 pump 为根路由（canPop=false）：用于首页 / 直接 pump 的课表页。
  Future<void> pumpAsRoot(WidgetTester tester, Widget page) async {
    usePhoneSize(tester);
    await tester.pumpWidget(scoped(MaterialApp(home: page)));
    await tester.pumpAndSettle();
  }

  /// push 成二级页（canPop=true）；宿主只放一行文字、没有 AppBar / `?`，
  /// 便于在 AppBar 内独占断言 `app-help-button` / `app-page-back`。
  Future<void> pumpAsPushed(
    WidgetTester tester,
    Widget page, {
    bool chinese = false,
  }) async {
    usePhoneSize(tester);
    final navigatorKey = GlobalKey<NavigatorState>();
    const host = Scaffold(body: Center(child: Text('root-host')));
    final app = chinese
        ? MaterialApp(
            navigatorKey: navigatorKey,
            locale: const Locale('zh', 'CN'),
            supportedLocales: const [Locale('zh', 'CN')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: host,
          )
        : MaterialApp(navigatorKey: navigatorKey, home: host);
    await tester.pumpWidget(scoped(app));
    await tester.pumpAndSettle();
    unawaited(
      navigatorKey.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => page),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder helpButton() => find.byKey(const ValueKey('app-help-button'));

  Finder appBar() => find.byType(AppBar);

  /// 断言：`?` 在 AppBar 内、左半屏、不是 `IconButton`、不是最右侧动作。
  void expectHelpOnLeft(WidgetTester tester, HelpPage page) {
    final name = helpPageTitle(page);
    final bar = appBar();
    expect(bar, findsOneWidget, reason: '$name：应有一个 AppBar');
    final help = helpButton();
    expect(
      find.descendant(of: bar, matching: help),
      findsOneWidget,
      reason: '$name：? 应在 AppBar 内',
    );
    expect(
      find.ancestor(of: help, matching: find.byType(IconButton)),
      findsNothing,
      reason: '$name：? 仍不是 IconButton（既有计数契约）',
    );
    final helpRect = tester.getRect(help);
    expect(
      helpRect.center.dx,
      lessThan(phone.width / 2),
      reason: '$name：? 应在左半屏',
    );
    expect(tester.takeException(), isNull, reason: '$name：不应有布局异常');
  }

  /// 断言：二级页 leading = 返回键 + `?` 并排（返回键最左、`?` 紧随其右）；
  /// 两键各 48×48、都在 AppBar 高度内；tooltip=Back（英文测试环境）。
  void expectBackAndHelpSideBySide(WidgetTester tester, HelpPage page) {
    final name = helpPageTitle(page);
    final bar = appBar();
    final appBarRect = tester.getRect(bar);
    final backFinder = find.byKey(const ValueKey('app-page-back'));
    final helpFinder = helpButton();

    expect(
      find.descendant(of: bar, matching: backFinder),
      findsOneWidget,
      reason: '$name：返回键应在 AppBar 内',
    );
    expect(
      find.descendant(of: bar, matching: helpFinder),
      findsOneWidget,
      reason: '$name：? 应在 AppBar 内',
    );

    final back = tester.getRect(backFinder);
    final help = tester.getRect(helpFinder);

    // 位置：返回键在最左、`?` 紧随其右；两键都在左半屏。
    expect(back.center.dx, lessThan(help.center.dx), reason: '$name：? 应在返回键右侧');
    expect(
      help.left,
      greaterThanOrEqualTo(back.right - 0.5),
      reason: '$name：返回键与 ? 应并排相邻',
    );
    expect(help.center.dx, lessThan(phone.width / 2), reason: '$name：? 应在左半屏');
    expect(back.center.dx, lessThan(phone.width / 2), reason: '$name：返回键应在左半屏');
    expect(back.left, closeTo(appBarRect.left, 0.5), reason: '$name：返回键应在最左');

    // 热区：48×48，高度落在 AppBar 内（56 高）。
    expect(back.width, closeTo(48, 0.5), reason: '$name：返回键热区宽 48');
    expect(back.height, closeTo(48, 0.5), reason: '$name：返回键热区高 48');
    expect(help.width, closeTo(48, 0.5), reason: '$name：? 热区宽 48');
    expect(help.height, closeTo(48, 0.5), reason: '$name：? 热区高 48');
    for (final entry in {'返回键': back, '?': help}.entries) {
      expect(
        entry.value.top,
        greaterThanOrEqualTo(appBarRect.top - 0.5),
        reason: '${entry.key} 应在 AppBar 内',
      );
      expect(
        entry.value.bottom,
        lessThanOrEqualTo(appBarRect.bottom + 0.5),
        reason: '${entry.key} 应在 AppBar 内',
      );
    }

    // 返回键实现：Phosphor arrowLeft + IconButton（不用 BackButton，不引 Material Icons.*）。
    expect(
      find.byType(BackButton),
      findsNothing,
      reason: '$name：不得用 BackButton',
    );
    expect(
      find.byIcon(UnipageIcons.chevronLeft),
      findsOneWidget,
      reason: '$name：返回键应为 UnipageIcons.chevronLeft',
    );
    final backIconButton = tester.widget<IconButton>(backFinder);
    expect(
      backIconButton.tooltip,
      'Back',
      reason: '$name：英文环境 tooltip=Back（tester.pageBack 兼容）',
    );
    expect(
      find.byTooltip('Back'),
      findsOneWidget,
      reason: '$name：应有且只有一个 Back tooltip',
    );

    expectHelpOnLeft(tester, page);
  }

  /// 点 `?` → 打开对应 `X怎么用` 弹层 → `whileOpen` 断言 → 点「知道了」关闭。
  Future<void> openHelpAndClose(
    WidgetTester tester,
    HelpPage page, {
    void Function()? whileOpen,
  }) async {
    final name = helpPageTitle(page);
    final help = helpButton();
    await tester.tap(help);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('page-help-sheet')),
      findsOneWidget,
      reason: '$name：应打开帮助弹层',
    );
    expect(
      find.text('$name怎么用'),
      findsOneWidget,
      reason: '$name：弹层标题应为「$name怎么用」',
    );
    whileOpen?.call();

    final close = find.byKey(const ValueKey('help-sheet-close'));
    await tester.ensureVisible(close);
    await tester.pumpAndSettle();
    await tester.tap(close);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('page-help-sheet')),
      findsNothing,
      reason: '$name：点「知道了」应关闭弹层',
    );
    expect(tester.takeException(), isNull, reason: '$name：弹层开关不应抛异常');
  }

  /// 首页（根路由）：`?` 在左且位于第一个动作（衣柜）左侧；4 个动作顺序不变；
  /// 锚点仍在 actions 上（右半屏、设置最右）；`?` 打开帮助且能看到新首页文案。
  testWidgets('今天（根路由）：? 在左；0 个 IconButton，仅刷新天气在右；无衣柜/待办/设置入口；锚点改 homeWeather/homeOutfit/homeTodo', (
    tester,
  ) async {
    await pumpAsRoot(tester, const HomePage());

    final bar = appBar();
    expect(tester.getRect(bar).height, closeTo(56, 0.5), reason: 'AppBar 高 56');
    expect(
      find.byKey(const ValueKey('app-page-back')),
      findsNothing,
      reason: '根页不画返回键',
    );
    expectHelpOnLeft(tester, HelpPage.home);

    final helpRect = tester.getRect(helpButton());
    expect(
      helpRect.left,
      lessThanOrEqualTo(tester.getRect(bar).left + 0.5),
      reason: '? 应在最左',
    );

    // 2B 顶栏收敛：今天 0 个 IconButton；唯一动作是刷新天气（MochiCircleIconButton）。
    expect(
      find.descendant(of: bar, matching: find.byType(IconButton)),
      findsNothing,
      reason: '今天顶栏 = ? + 刷新天气，不再有 4 个 IconButton',
    );
    final refresh = find.byKey(const ValueKey('home-refresh-weather'));
    expect(
      find.descendant(of: bar, matching: refresh),
      findsOneWidget,
      reason: '刷新天气仍在顶栏',
    );
    expect(tester.widget(refresh), isA<MochiCircleIconButton>());
    expect(tester.widget<MochiCircleIconButton>(refresh).tooltip, '刷新天气');
    final refreshRect = tester.getRect(refresh);
    expect(
      refreshRect.center.dx,
      greaterThan(phone.width / 2),
      reason: '刷新天气在右半屏',
    );
    expect(
      refreshRect.right,
      greaterThanOrEqualTo(tester.getRect(bar).right - 8.5),
      reason: '刷新天气贴右边缘（唯一动作；actions 右侧留 8dp 呼吸）',
    );
    expect(
      helpRect.center.dx,
      lessThan(refreshRect.center.dx),
      reason: '? 在刷新天气左侧',
    );

    // 旧 4 图标入口（衣柜/待办/设置）已随顶栏收敛移除；Key home-todo-button 不再有。
    for (final old in const ['衣柜', '衣橱', '待办', '设置']) {
      expect(
        find.descendant(of: bar, matching: find.byTooltip(old)),
        findsNothing,
        reason: '今天顶栏不应再有「$old」入口',
      );
    }
    expect(find.byKey(const Key('home-todo-button')), findsNothing);

    // 引导锚点改今天页的三个卡片：homeWeather/homeOutfit/homeTodo（均在屏内且自上而下）；
    // 旧 home-appbar-* 锚点不再挂载。
    final weather = GuideAnchors.rectOf(GuideAnchorIds.homeWeather);
    final outfit = GuideAnchors.rectOf(GuideAnchorIds.homeOutfit);
    final todo = GuideAnchors.rectOf(GuideAnchorIds.homeTodo);
    expect(weather, isNotNull, reason: 'homeWeather 锚点应可测');
    expect(outfit, isNotNull, reason: 'homeOutfit 锚点应可测');
    expect(todo, isNotNull, reason: 'homeTodo 锚点应可测');
    expect(weather!.top, lessThan(outfit!.top), reason: '天气卡在穿搭卡之上');
    expect(outfit.top, lessThan(todo!.top), reason: '穿搭卡在待办卡之上');
    for (final rect in [weather, outfit, todo]) {
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(phone.width + 0.5));
    }
    expect(
      GuideAnchors.rectOf(GuideAnchorIds.homeAppBarWardrobe),
      isNull,
      reason: '旧 homeAppBarWardrobe 锚点已不挂载',
    );
    expect(
      GuideAnchors.rectOf(GuideAnchorIds.homeAppBarSettings),
      isNull,
      reason: '旧 homeAppBarSettings 锚点已不挂载',
    );

    // 帮助弹层：标题「今天怎么用」，第 6 条新文案（左上角问号与底部 Tab）可见，点「知道了」关闭。
    final homeEntries = pageHelpEntries[HelpPage.home]!;
    expect(homeEntries[5].title, '左上角问号与底部 Tab');
    await openHelpAndClose(
      tester,
      HelpPage.home,
      whileOpen: () {
        final sheet = find.byKey(const ValueKey('page-help-sheet'));
        expect(
          find.descendant(of: sheet, matching: find.text(homeEntries[5].body)),
          findsOneWidget,
          reason: '今天帮助弹层应显示「左上角问号与底部 Tab」新文案',
        );
      },
    );
  });

  // 6 个二级页：push 后返回键 + `?` 并排；点 `?` 开帮助；pageBack 可回宿主。
  final secondaryCases = <({HelpPage page, Widget widget})>[
    (page: HelpPage.todo, widget: const TodoPage()),
    (page: HelpPage.wardrobe, widget: const WardrobePage()),
    (page: HelpPage.laundry, widget: const LaundryPage()),
    (page: HelpPage.settings, widget: const SettingsPage()),
    (page: HelpPage.timetable, widget: const TimetablePage()),
    (page: HelpPage.focus, widget: const FocusPage()),
  ];

  for (final c in secondaryCases) {
    final name = helpPageTitle(c.page);
    testWidgets(
      '$name（二级页）：返回键 + ? 并排在最左（? 在返回键右侧）；? 开「$name怎么用」；pageBack 可回',
      (tester) async {
        await pumpAsPushed(tester, c.widget);

        expectBackAndHelpSideBySide(tester, c.page);
        await openHelpAndClose(tester, c.page);

        // 既有返回方式兼容：tester.pageBack() 找 byTooltip('Back') 点返回键。
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(
          find.byType(c.widget.runtimeType),
          findsNothing,
          reason: '$name：pageBack 后应回到宿主',
        );
        expect(find.text('root-host'), findsOneWidget);
        expect(find.byKey(const ValueKey('app-page-back')), findsNothing);
        expect(find.byKey(const ValueKey('app-help-button')), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('课表（直接 pump 为根路由）：不画返回键；? 在左；0 个 IconButton；2 pill + ⋯ 在右', (
    tester,
  ) async {
    await pumpAsRoot(tester, const TimetablePage());

    final bar = appBar();
    final barRect = tester.getRect(bar);
    expect(
      find.byKey(const ValueKey('app-page-back')),
      findsNothing,
      reason: '根路由不画返回键',
    );
    expect(find.byType(BackButton), findsNothing);
    expectHelpOnLeft(tester, HelpPage.timetable);

    // 2B 顶栏：? + 学期设置/导入课表 2 pill + ⋯（0 个 IconButton）；不再有顶栏清空。
    expect(
      find.descendant(of: bar, matching: find.byType(IconButton)),
      findsNothing,
      reason: '课表顶栏 2 pill + ⋯ 都是 Mochi 按钮，不再是 IconButton',
    );
    final semester = find.byKey(const ValueKey('semester-settings'));
    final importFinder = find.byKey(const ValueKey('import-action'));
    final moreFinder = find.byKey(const ValueKey('timetable-more'));
    for (final finder in [semester, importFinder, moreFinder]) {
      expect(
        find.descendant(of: bar, matching: finder),
        findsOneWidget,
        reason: '课表顶栏动作应在 AppBar 内',
      );
    }
    expect(tester.widget(semester), isA<MochiPillButton>());
    expect(tester.widget(importFinder), isA<MochiPillButton>());
    expect(tester.widget(moreFinder), isA<MochiCircleIconButton>());
    expect(tester.widget<MochiPillButton>(semester).label, '学期设置');
    expect(tester.widget<MochiPillButton>(importFinder).label, '导入课表');
    expect(tester.widget<MochiCircleIconButton>(moreFinder).tooltip, '更多');
    expect(
      find.descendant(of: bar, matching: find.byTooltip('清空课表')),
      findsNothing,
      reason: '顶栏不再单独放清空按钮（已移入 ⋯ 菜单）',
    );

    final semesterCenter = tester.getCenter(semester);
    final importCenter = tester.getCenter(importFinder);
    final moreCenter = tester.getCenter(moreFinder);
    expect(semesterCenter.dx, greaterThan(phone.width / 2), reason: '学期设置应在右半屏');
    expect(importCenter.dx, greaterThan(phone.width / 2), reason: '导入应在右半屏');
    expect(moreCenter.dx, greaterThan(phone.width / 2), reason: '⋯ 应在右半屏');
    expect(semesterCenter.dx, lessThan(importCenter.dx), reason: '学期设置在导入左侧');
    expect(importCenter.dx, lessThan(moreCenter.dx), reason: '⋯ 在最右');
    expect(tester.getRect(helpButton()).center.dx, lessThan(semesterCenter.dx));

    // 导入锚点仍挂在 import-action 上、位于右半屏。
    final importAnchor = GuideAnchors.rectOf(GuideAnchorIds.timetableImport);
    expect(importAnchor, isNotNull);
    expect(importAnchor!.center.dx, greaterThan(phone.width / 2));
    expect(importAnchor.center.dx, closeTo(importCenter.dx, 0.5));

    // ⋯ 菜单只放「清空课表」（红字 + 二次确认）；点外部可关菜单、不触发清空。
    await tester.tap(moreFinder);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('timetable-clear-menu-item')),
      findsOneWidget,
      reason: '清空课表移入 ⋯ 菜单',
    );
    expect(find.text('清空课表'), findsOneWidget);
    await tester.tapAt(const Offset(20, 400));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('timetable-clear-menu-item')), findsNothing);
    expect(find.byKey(const ValueKey('timetable-clear-confirm')), findsNothing);

    // 根路由下帮助弹层仍可打开。
    await openHelpAndClose(tester, HelpPage.timetable);
    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(bar).bottom,
      closeTo(barRect.bottom, 0.5),
      reason: '弹层关闭后 AppBar 位置不变',
    );
  });

  testWidgets('课表（push 后）：返回键 + ? 在左；学期设置/导入课表/⋯ 在右且顺序不变；清空移入 ⋯ 菜单', (
    tester,
  ) async {
    await pumpAsPushed(tester, const TimetablePage());

    expectBackAndHelpSideBySide(tester, HelpPage.timetable);
    final bar = appBar();
    // 唯一 IconButton = 返回键；学期设置/导入课表/⋯ 都是 Mochi 按钮。
    final iconButtons = find.descendant(
      of: bar,
      matching: find.byType(IconButton),
    );
    expect(iconButtons, findsOneWidget, reason: 'push 后 IconButton 只剩返回键');
    expect(
      tester.widget<IconButton>(iconButtons.first).key,
      const ValueKey('app-page-back'),
    );

    final semester = find.byKey(const ValueKey('semester-settings'));
    final importFinder = find.byKey(const ValueKey('import-action'));
    final moreFinder = find.byKey(const ValueKey('timetable-more'));
    for (final finder in [semester, importFinder, moreFinder]) {
      expect(find.descendant(of: bar, matching: finder), findsOneWidget);
    }
    expect(tester.widget(semester), isA<MochiPillButton>());
    expect(tester.widget(importFinder), isA<MochiPillButton>());
    expect(tester.widget(moreFinder), isA<MochiCircleIconButton>());
    expect(tester.widget<MochiPillButton>(semester).label, '学期设置');
    expect(tester.widget<MochiPillButton>(importFinder).label, '导入课表');
    expect(tester.widget<MochiCircleIconButton>(moreFinder).tooltip, '更多');

    final semesterCenter = tester.getCenter(semester);
    final importCenter = tester.getCenter(importFinder);
    final moreCenter = tester.getCenter(moreFinder);
    expect(semesterCenter.dx, greaterThan(phone.width / 2), reason: '学期设置应在右半屏');
    expect(importCenter.dx, greaterThan(phone.width / 2), reason: '导入应在右半屏');
    expect(moreCenter.dx, greaterThan(phone.width / 2), reason: '⋯ 应在右半屏');
    expect(semesterCenter.dx, lessThan(importCenter.dx), reason: '学期设置在导入左侧');
    expect(importCenter.dx, lessThan(moreCenter.dx), reason: '⋯ 在最右');
    expect(
      find.descendant(of: bar, matching: find.byTooltip('清空课表')),
      findsNothing,
      reason: '顶栏不再单独放清空按钮',
    );

    final importAnchor = GuideAnchors.rectOf(GuideAnchorIds.timetableImport);
    expect(importAnchor, isNotNull);
    expect(importAnchor!.center.dx, greaterThan(phone.width / 2));

    // 清空在 ⋯ 菜单里（`timetable-clear-menu-item`）；点外部关闭。
    await tester.tap(moreFinder);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('timetable-clear-menu-item')), findsOneWidget);
    expect(find.text('清空课表'), findsOneWidget);
    await tester.tapAt(const Offset(20, 400));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('timetable-clear-menu-item')), findsNothing);

    await openHelpAndClose(tester, HelpPage.timetable);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(TimetablePage), findsNothing);
    expect(find.text('root-host'), findsOneWidget);
  });

  testWidgets('正式中文 App：二级页返回键 tooltip 为「返回」（不是英文 Back）', (tester) async {
    await pumpAsPushed(tester, const TodoPage(), chinese: true);

    final backFinder = find.byKey(const ValueKey('app-page-back'));
    expect(backFinder, findsOneWidget);
    expect(tester.widget<IconButton>(backFinder).tooltip, '返回');
    expect(find.byTooltip('返回'), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);

    // 点返回键（maybePop）回宿主。
    await tester.tap(backFinder);
    await tester.pumpAndSettle();
    expect(find.byType(TodoPage), findsNothing);
    expect(find.text('root-host'), findsOneWidget);
  });

  group('R26 W3 文案同步', () {
    test('帮助首页入口：改为「左上角问号与底部 Tab」；不再说「最右边的问号」', () {
      final home = pageHelpEntries[HelpPage.home]!;
      expect(home, hasLength(6), reason: '首页帮助仍 6 条（不加第 7 条）');
      final entry = home[5];
      expect(entry.title, '左上角问号与底部 Tab');
      expect(
        entry.body,
        '左上角问号就是这份说明；右上角是刷新天气；底部五个 Tab：今天/试衣间/课表/待办/设置。',
      );
      expect(entry.body, contains('左上角问号'));
      expect(entry.body, contains('右上角是刷新天气'));
      expect(entry.body, contains('底部五个 Tab'));
      expect(entry.body, contains('今天/试衣间/课表/待办/设置'));
      expect(entry.body, isNot(contains('最右边的问号')));
      expect(entry.body, isNot(contains('右上角从左到右是衣柜')));
      expect(entry.body.length, lessThanOrEqualTo(80));
      // 其它首页条目按新入口改写：刷新仍在右上；穿搭卡进试衣间；今日安排；待办和专注。
      expect(home[0].body, contains('点右上角的刷新图标'));
      expect(home[1].title, '今天穿什么');
      expect(home[2].title, '进入试衣间换装');
      expect(home[3].title, '今日安排');
      expect(home[4].title, '待办和专注');
    });

    test('帮助课表段：底栏课表 Tab 入口 + R29 口径（截图导入周次二选一 + 周视图只改当前周/全部）', () {
      final entries = pageHelpEntries[HelpPage.timetable]!;
      expect(entries, hasLength(6), reason: '课表帮助仍 6 条（不加第 7 条）');
      final all = entries.map((e) => '${e.title}\n${e.body}').join('\n');
      for (final text in const ['暂按每周都上', '只排到某一周', '只改当前周', '全部']) {
        expect(all, contains(text), reason: '课表帮助应含「$text」');
      }
      // 2B：课表是底栏第三个 Tab；首条说明入口，其后才是导入/校对/学期/体育/空态。
      expect(entries[0].title, '课表是底栏 Tab');
      expect(entries[0].body, contains('底栏第三个 Tab'));
      expect(entries[0].body, contains('导入课表'));
      expect(entries[0].body, contains('学期设置'));
      expect(entries[0].body, contains('⋯'));
      expect(entries[1].title, '导入课表');
      expect(entries[1].body, contains('从截图导入（OCR）'));
      expect(entries[1].body, contains('从文件导入'));
      expect(entries[1].body, contains('PDF / Excel / CSV / ICS'));
      expect(entries[2].title, '先校对再保存');
      expect(
        entries[2].body,
        '识别不会全对：导入后逐条核对课程名、时间、地点和周次，确认没问题再点保存；'
        '截图导入保存前会问「暂按每周都上」还是「只排到某一周」。',
      );
      expect(entries[3].title, '学期和周次');
      expect(
        entries[3].body,
        '周次栏可左右切周；点右上角「学期设置」填开学日期和总周数，周次和单双周才算得准。'
        '改或删旧课默认只改当前周，选「全部」才整门改。',
      );
      expect(entries[4].title, '体育课自动判断');
      expect(entries[5].title, '空课表也能开始');
      // 旧入口描述清零（设置里找课表 / 首页自动判断体育课）。
      expect(all, isNot(contains('设置里找课表')));
      expect(all, isNot(contains('在设置')));
      expect(all, isNot(contains('我的课表')));
    });

    test('8 页帮助（含 fitting）：每页 3–6 条、每条正文 ≤80 字；帮助中心类目条目映射随 8 页更新', () {
      expect(HelpPage.values, hasLength(8));
      for (final page in HelpPage.values) {
        final entries = pageHelpEntries[page]!;
        expect(
          entries.length,
          inInclusiveRange(3, 6),
          reason: '${page.name} 每页 3–6 条',
        );
        for (final e in entries) {
          expect(
            e.body.length,
            lessThanOrEqualTo(80),
            reason: '${page.name}/${e.title} 正文过长（${e.body.length}）',
          );
        }
      }
      // 帮助中心 8 类主题标题/顺序固定；「衣橱」命名统一；fitting 条目并入
      // 「天气与穿搭」（home[0..1]+fitting[0..1]）与「衣橱」（wardrobe[0..2]+fitting[2]）。
      final topics = helpCenterTopics;
      expect(topics, hasLength(8));
      expect(topics.map((t) => t.title).toList(), const [
        '天气与穿搭',
        '衣橱',
        '洗衣·脏衣篓',
        '课表',
        '待办',
        '专注',
        '提醒',
        '常见问题',
      ]);
      final home = pageHelpEntries[HelpPage.home]!;
      final fitting = pageHelpEntries[HelpPage.fitting]!;
      final wardrobe = pageHelpEntries[HelpPage.wardrobe]!;
      expect(topics[0].entries, [home[0], home[1], fitting[0], fitting[1]]);
      expect(topics[1].entries, [
        wardrobe[0],
        wardrobe[1],
        wardrobe[2],
        fitting[2],
      ]);
      expect(
        topics[2].entries,
        pageHelpEntries[HelpPage.laundry]!.take(4).toList(),
      );
      expect(topics[3].title, '课表');
      expect(
        topics[3].entries,
        pageHelpEntries[HelpPage.timetable]!.take(4).toList(),
      );
      expect(
        topics[4].entries,
        pageHelpEntries[HelpPage.todo]!.take(4).toList(),
      );
      expect(
        topics[5].entries,
        pageHelpEntries[HelpPage.focus]!.take(4).toList(),
      );
      // 「提醒」= 设置每日提醒 + 专注到点提醒 + 补一条提醒没响；FAQ 5 问。
      final settings = pageHelpEntries[HelpPage.settings]!;
      final focus = pageHelpEntries[HelpPage.focus]!;
      expect(topics[6].entries.first, settings[1]);
      expect(topics[6].entries[1], focus[2]);
      expect(topics[6].entries.length, 3);
      expect(topics[7].entries.length, 5);
    });

    test('引导 5 步：标题/正文/锚点/页/滚动锚点按 2B 五 Tab 口径；第 5 步 id=tabs、锚点=shellBottomNav', () {
      expect(kGuideSteps, hasLength(5));
      expect(kGuideSteps.map((s) => s.id).toList(), [
        'home',
        'outfit',
        'timetable',
        'todo',
        'tabs',
      ]);
      expect(kGuideSteps.map((s) => s.title).toList(), [
        '今天：天气和今天穿什么',
        '今天穿什么：反馈冷热、进入试衣间',
        '课表：独立 Tab，截图或文件导入',
        '待办和专注：随手记、专注钟',
        '底栏：试衣间、课表、待办、设置',
      ]);
      expect(kGuideSteps.map((s) => s.anchors).toList(), [
        [GuideAnchorIds.homeWeather],
        [GuideAnchorIds.homeOutfit],
        [GuideAnchorIds.timetableImport, GuideAnchorIds.timetableBody],
        [GuideAnchorIds.todoFocusStrip, GuideAnchorIds.todoProgress],
        [GuideAnchorIds.shellBottomNav],
      ]);
      expect(kGuideSteps.map((s) => s.page).toList(), [
        GuideStepPage.home,
        GuideStepPage.home,
        GuideStepPage.timetable,
        GuideStepPage.todo,
        GuideStepPage.home,
      ]);
      expect(kGuideSteps.map((s) => s.scrollAnchor).toList(), [
        GuideAnchorIds.homeWeather,
        GuideAnchorIds.homeOutfit,
        null,
        null,
        GuideAnchorIds.homeWeather,
      ]);

      // 5 步文案逐字按 2B 新入口改写（课表/待办/底栏/试衣间）。
      expect(
        kGuideSteps[0].body,
        '最上面是此刻天气，下面「今天穿什么」已经按天气和衣柜替你搭好一套；'
        '往下是今天和明天的课与待办。',
      );
      expect(
        kGuideSteps[1].body,
        '觉得有点冷、正好或有点热，点一下反馈，之后会按你的体感校准推荐；'
        '想换衣服就点「进入试衣间」，在试衣间概览里换装、锁定这套或换个方案。',
      );
      expect(
        kGuideSteps[2].body,
        '课表是底栏的第三个 Tab：右上角「导入课表」可以截一张课表图，'
        '或导入 PDF / Excel / CSV / ICS；导入后先逐条校对再保存。'
        '右上角「⋯」里可以清空课表。',
      );
      expect(
        kGuideSteps[3].body,
        '待办在底栏第四个 Tab：顶部绿色小条点「开始」就能开一段专注钟，'
        '到点提醒你休息；下面直接勾选完成或点右上角「＋」新建待办。',
      );

      // 第 5 步：id=tabs、锚点=底栏；body 讲清五个页面（试衣间三栏/设置/重看引导/帮助中心）。
      final step5 = kGuideSteps[4];
      expect(step5.id, 'tabs');
      expect(step5.title, '底栏：试衣间、课表、待办、设置');
      expect(step5.anchors, [GuideAnchorIds.shellBottomNav]);
      expect(step5.page, GuideStepPage.home);
      expect(
        step5.body,
        '底栏随时切换五个页面：试衣间里点「换装」进三栏编辑，可拖穿脱、换方案与保存；'
        '设置里能切换当前城市、开启每日提醒、重看这份引导或打开使用帮助中心。',
      );
      for (final text in const [
        '底栏',
        '五个页面',
        '试衣间',
        '换装',
        '三栏',
        '设置',
        '重看这份引导',
        '使用帮助中心',
      ]) {
        expect(step5.body, contains(text), reason: '第 5 步正文应含「$text」');
      }
      expect(step5.body, isNot(contains('也能随时重看这份引导')));
      // 第 3 步导入入口仍按新顶栏口径描述；旧「右上角衣柜/设置」入口文案清零。
      expect(kGuideSteps[2].body, contains('右上角「导入课表」'));
      expect(kGuideSteps[2].body, contains('右上角「⋯」'));
      expect(step5.body, isNot(contains('右上角「衣柜」')));
    });
  });
}
