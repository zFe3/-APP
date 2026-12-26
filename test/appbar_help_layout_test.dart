import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/icons/phosphor_icons.dart';
import 'package:student_overview/app/providers.dart';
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

/// R26 W3：AppBar 统一（`?` 左上 / 操作右上）+ 帮助/引导文案同步。
///
/// 口径：
/// - 7 页（home/todo/wardrobe/laundry/settings/timetable/focus）的 `?` 都在 AppBar
///   左侧（`app-help-button` 在 AppBar 内且 center.dx < 屏宽/2）；
/// - 二级页（push 后 canPop=true）：返回键在最左、`?` 紧随其右（`app-page-back` 在
///   AppBar 内且 center.dx < help.center.dx，help.left ≥ back.right - 0.5），两键
///   各 48×48 热区、都在 AppBar 高度内；返回键仍可用 `tester.pageBack()`（英文
///   tooltip=Back）；正式中文 App tooltip=「返回」；
/// - 根路由（首页 / 直接 pump 的课表）：不画返回键；首页仍 4 个、课表仍 2 个
///   `IconButton`（既有 R20 计数契约），`?` 不是 `IconButton`；
/// - 首页 4 个动作顺序 衣柜→刷新天气→待办→设置，锚点仍在 actions 上（右半屏，
///   设置最右）；课表 import-action + 清空在右侧且顺序不变；
/// - 7 页点 `?` 仍打开 `page-help-sheet`（标题 `X怎么用`），可关闭；新文案断言：
///   首页入口、课表 R29 口径、每页正文 ≤80 字、引导第 5 步（左上角问号可重看 +
///   右上角衣柜/设置），引导 5 步 title/id/anchors 等不变。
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
      find.byIcon(PhosphorRegular.arrowLeft),
      findsOneWidget,
      reason: '$name：返回键应为 Phosphor arrowLeft',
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
  testWidgets('首页（根路由）：? 在左；4 个 IconButton 顺序 衣柜→刷新天气→待办→设置；锚点在右半屏且设置最右', (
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

    // 4 个 IconButton：数量不变、按 center.dx 递增、tooltip 顺序 衣柜→刷新天气→待办→设置。
    final actions = find.descendant(of: bar, matching: find.byType(IconButton));
    expect(actions, findsNWidgets(4), reason: '首页既有 4 个 IconButton 契约不变');
    const tooltips = ['衣柜', '刷新天气', '待办', '设置'];
    final centers = <Offset>[];
    for (var i = 0; i < tooltips.length; i++) {
      final button = actions.at(i);
      expect(
        find.descendant(of: button, matching: find.byTooltip(tooltips[i])),
        findsOneWidget,
        reason: '第 ${i + 1} 个动作应为「${tooltips[i]}」',
      );
      centers.add(tester.getCenter(button));
    }
    for (var i = 1; i < centers.length; i++) {
      expect(
        centers[i].dx,
        greaterThan(centers[i - 1].dx),
        reason: '动作顺序应按 center.dx 递增：${tooltips[i - 1]} → ${tooltips[i]}',
      );
    }
    expect(
      helpRect.center.dx,
      lessThan(centers.first.dx),
      reason: '? 应在第一个动作（衣柜）左侧',
    );

    // 既有 Key 仍在：home-todo-button 就是第 3 个动作（待办）。
    final todoButton = find.byKey(const Key('home-todo-button'));
    expect(todoButton, findsOneWidget);
    expect(tester.getCenter(todoButton), centers[2]);

    // 引导锚点仍在 actions 上：右半屏、设置最右。
    final wardrobe = GuideAnchors.rectOf(GuideAnchorIds.homeAppBarWardrobe);
    final settings = GuideAnchors.rectOf(GuideAnchorIds.homeAppBarSettings);
    expect(wardrobe, isNotNull, reason: 'homeAppBarWardrobe 锚点应可测');
    expect(settings, isNotNull, reason: 'homeAppBarSettings 锚点应可测');
    expect(
      wardrobe!.center.dx,
      greaterThan(phone.width / 2),
      reason: '衣柜锚点应在右半屏',
    );
    expect(
      settings!.center.dx,
      greaterThan(phone.width / 2),
      reason: '设置锚点应在右半屏',
    );
    expect(
      settings.center.dx,
      greaterThan(wardrobe.center.dx),
      reason: '设置在衣柜右侧',
    );
    for (var i = 0; i < 3; i++) {
      expect(
        settings.center.dx,
        greaterThan(centers[i].dx),
        reason: '设置应是最右动作',
      );
    }
    expect(
      settings.right,
      greaterThanOrEqualTo(tester.getRect(bar).right - 0.5),
      reason: '设置贴右边缘',
    );
    expect(
      wardrobe.center.dx,
      closeTo(tester.getCenter(actions.at(0)).dx, 0.5),
    );
    expect(
      settings.center.dx,
      closeTo(tester.getCenter(actions.at(3)).dx, 0.5),
    );

    // 帮助弹层：标题「首页怎么用」，第 6 条新文案可见，点「知道了」关闭。
    final homeEntries = pageHelpEntries[HelpPage.home]!;
    await openHelpAndClose(
      tester,
      HelpPage.home,
      whileOpen: () {
        final sheet = find.byKey(const ValueKey('page-help-sheet'));
        expect(
          find.descendant(of: sheet, matching: find.text(homeEntries[5].body)),
          findsOneWidget,
          reason: '首页帮助弹层应显示左上角问号新文案',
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

  testWidgets('课表（直接 pump 为根路由）：不画返回键；? 在左；IconButton 仍 2 个（导入/清空）在右', (
    tester,
  ) async {
    await pumpAsRoot(tester, const TimetablePage());

    final bar = appBar();
    final barRect = tester.getRect(bar);
    expect(
      find.byKey(const ValueKey('app-page-back')),
      findsNothing,
      reason: '根路由不画返回键，保留旧计数契约',
    );
    expect(find.byType(BackButton), findsNothing);
    expectHelpOnLeft(tester, HelpPage.timetable);

    final actions = find.descendant(of: bar, matching: find.byType(IconButton));
    expect(actions, findsNWidgets(2), reason: '课表既有 2 个 IconButton 契约不变');
    final importFinder = find.byKey(const ValueKey('import-action'));
    final clearFinder = find.byTooltip('清空课表');
    expect(
      find.descendant(of: bar, matching: find.byTooltip('导入课表')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: bar, matching: find.byTooltip('清空课表')),
      findsOneWidget,
    );

    final importCenter = tester.getCenter(importFinder);
    final clearCenter = tester.getCenter(clearFinder);
    // 动作 1 = import-action、动作 2 = 清空（顺序与既有契约一致）。
    expect(tester.getCenter(actions.at(0)), importCenter);
    expect(tester.getCenter(actions.at(1)), clearCenter);
    expect(tester.widget<IconButton>(importFinder).tooltip, '导入课表');
    expect(importCenter.dx, greaterThan(phone.width / 2), reason: '导入应在右半屏');
    expect(clearCenter.dx, greaterThan(phone.width / 2), reason: '清空应在右半屏');
    expect(importCenter.dx, lessThan(clearCenter.dx), reason: '导入在清空左侧');
    expect(tester.getRect(helpButton()).center.dx, lessThan(importCenter.dx));

    // 导入锚点仍挂在 import-action 上、位于右半屏。
    final importAnchor = GuideAnchors.rectOf(GuideAnchorIds.timetableImport);
    expect(importAnchor, isNotNull);
    expect(importAnchor!.center.dx, greaterThan(phone.width / 2));
    expect(importAnchor.center.dx, closeTo(importCenter.dx, 0.5));

    // 根路由下帮助弹层仍可打开。
    await openHelpAndClose(tester, HelpPage.timetable);
    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(bar).bottom,
      closeTo(barRect.bottom, 0.5),
      reason: '弹层关闭后 AppBar 位置不变',
    );
  });

  testWidgets('课表（push 后）：返回键 + ? 在左；import-action/清空在右且顺序不变；tooltip/Key 保留', (
    tester,
  ) async {
    await pumpAsPushed(tester, const TimetablePage());

    expectBackAndHelpSideBySide(tester, HelpPage.timetable);
    final bar = appBar();
    final actions = find.descendant(of: bar, matching: find.byType(IconButton));
    expect(actions, findsNWidgets(3), reason: 'push 后 = 返回键 + 导入 + 清空');

    final importFinder = find.byKey(const ValueKey('import-action'));
    final clearFinder = find.byTooltip('清空课表');
    final importCenter = tester.getCenter(importFinder);
    final clearCenter = tester.getCenter(clearFinder);
    expect(importCenter.dx, greaterThan(phone.width / 2), reason: '导入应在右半屏');
    expect(clearCenter.dx, greaterThan(phone.width / 2), reason: '清空应在右半屏');
    expect(importCenter.dx, lessThan(clearCenter.dx), reason: '导入在清空左侧');
    expect(
      find.descendant(of: bar, matching: find.byTooltip('导入课表')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: bar, matching: find.byTooltip('清空课表')),
      findsOneWidget,
    );
    expect(tester.widget<IconButton>(importFinder).tooltip, '导入课表');

    final importAnchor = GuideAnchors.rectOf(GuideAnchorIds.timetableImport);
    expect(importAnchor, isNotNull);
    expect(importAnchor!.center.dx, greaterThan(phone.width / 2));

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
    test('帮助首页入口：改为左上角问号 + 右上角入口；不再说「最右边的问号」', () {
      final home = pageHelpEntries[HelpPage.home]!;
      expect(home, hasLength(6), reason: '首页帮助仍 6 条（不加第 7 条）');
      final entry = home[5];
      expect(entry.title, '左上角问号与右上角入口');
      expect(entry.body, '左上角的问号就是这份说明；右上角从左到右是衣柜、刷新天气、待办和设置。');
      expect(entry.body, contains('左上角的问号'));
      expect(entry.body, contains('右上角从左到右是衣柜、刷新天气、待办和设置'));
      expect(entry.body, isNot(contains('最右边的问号')));
      expect(entry.body.length, lessThanOrEqualTo(80));
      // 其它首页条目不动：「点右上角的刷新图标」仍成立（刷新仍在右上 actions）。
      expect(home[0].body, contains('点右上角的刷新图标'));
      expect(home[1].title, '今天穿什么');
      expect(home[2].title, '长按换装和拖进脏衣篓');
      expect(home[3].title, '随手记待办');
      expect(home[4].title, '开一段专注');
    });

    test('帮助课表段：补 R29 口径（截图导入周次二选一 + 周视图只改当前周/全部）', () {
      final entries = pageHelpEntries[HelpPage.timetable]!;
      expect(entries, hasLength(6), reason: '课表帮助仍 6 条（不加第 7 条）');
      final all = entries.map((e) => '${e.title}\n${e.body}').join('\n');
      for (final text in const ['暂按每周都上', '只排到某一周', '只改当前周', '全部']) {
        expect(all, contains(text), reason: '课表帮助应含「$text」');
      }
      expect(entries[1].title, '先校对再保存');
      expect(
        entries[1].body,
        '识别不会全对：导入后逐条核对课程名、时间、地点和周次，确认没问题再点保存；'
        '截图导入保存前会问「暂按每周都上」还是「只排到某一周」。',
      );
      expect(entries[3].title, '学期和周次');
      expect(
        entries[3].body,
        '周次栏可左右切周；点「学期设置」填开学日期和总周数，周次和单双周才算得准。'
        '周视图里改或删旧课默认只改当前周，显式选「全部」才整门改。',
      );
      // 其它课表条目/标题不动。
      expect(entries[0].title, '导入课表');
      expect(entries[0].body, contains('从截图导入（OCR）'));
      expect(entries[2].title, '体育课自动判断');
      expect(entries[4].title, '手动加一门课');
      expect(entries[5].title, '空课表也能开始');
    });

    test('7 页帮助：每页 3–6 条、每条正文 ≤80 字；帮助中心类目下标映射不变', () {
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
      // 帮助中心 8 类主题的标题与下标映射保持：课表主题仍取课表前 4 条、首页主题仍取前 3 条。
      final topics = helpCenterTopics;
      expect(topics, hasLength(8));
      expect(topics[0].title, '天气与穿搭');
      expect(
        topics[0].entries,
        pageHelpEntries[HelpPage.home]!.take(3).toList(),
      );
      expect(topics[3].title, '课表');
      expect(
        topics[3].entries,
        pageHelpEntries[HelpPage.timetable]!.take(4).toList(),
      );
    });

    test('引导第 5 步：文案含左上角问号可重看 + 右上角衣柜/设置；5 步 title/id/锚点/页/滚动锚点不变', () {
      expect(kGuideSteps, hasLength(5));
      expect(kGuideSteps.map((s) => s.id).toList(), [
        'home',
        'outfit',
        'timetable',
        'todo',
        'wardrobe-settings',
      ]);
      expect(kGuideSteps.map((s) => s.title).toList(), [
        '首页：天气和今天穿什么',
        '穿搭卡：换一套、锁定、换装、拖进脏衣篓',
        '课表：截图或 PDF 导入，自动判断体育课',
        '待办和专注：随手记、专注钟',
        '衣柜、脏衣篓和设置',
      ]);
      expect(kGuideSteps.map((s) => s.anchors).toList(), [
        [GuideAnchorIds.homeWeather],
        [GuideAnchorIds.homeOutfit],
        [GuideAnchorIds.timetableImport, GuideAnchorIds.timetableBody],
        [GuideAnchorIds.homeTodo, GuideAnchorIds.homeFocus],
        [GuideAnchorIds.homeAppBarWardrobe, GuideAnchorIds.homeAppBarSettings],
      ]);
      expect(kGuideSteps.map((s) => s.page).toList(), [
        GuideStepPage.home,
        GuideStepPage.home,
        GuideStepPage.timetable,
        GuideStepPage.home,
        GuideStepPage.home,
      ]);
      expect(kGuideSteps.map((s) => s.scrollAnchor).toList(), [
        GuideAnchorIds.homeWeather,
        GuideAnchorIds.homeOutfit,
        null,
        GuideAnchorIds.homeTodo,
        GuideAnchorIds.homeWeather,
      ]);

      // 其它 4 步文案逐字不变。
      expect(
        kGuideSteps[0].body,
        '最上面是此刻天气，下面「今天穿什么」已经按天气和衣柜替你搭好一套；往下还有待办和专注。',
      );
      expect(
        kGuideSteps[1].body,
        '点「换一套」看别的搭配，点「锁定」把这套定下来；长按身上任一部位可单独换装。'
        '把不穿的衣服拖进脏衣篓，锁定后拖进去只会标「待洗」。',
      );
      expect(
        kGuideSteps[2].body,
        '在右上角点导入：截一张课表图，或导入 PDF / Excel / CSV / ICS；导入后先逐条校对，'
        '首页会自动判断今天有没有体育课、在哪上。',
      );
      expect(
        kGuideSteps[3].body,
        '待办卡里直接输入就能快速添加，点「查看全部」可设起止日期和优先级；'
        '专注卡点「开始专注」启动专注钟，到点提醒你休息。',
      );

      // 第 5 步：id/title/anchors 不变；body 同步为「右上角衣柜/设置 + 左上角问号可重看」。
      final step5 = kGuideSteps[4];
      expect(step5.id, 'wardrobe-settings');
      expect(step5.title, '衣柜、脏衣篓和设置');
      expect(step5.anchors, [
        GuideAnchorIds.homeAppBarWardrobe,
        GuideAnchorIds.homeAppBarSettings,
      ]);
      for (final text in const ['左上角', '问号', '重看', '右上角', '衣柜', '设置']) {
        expect(step5.body, contains(text), reason: '第 5 步正文应含「$text」');
      }
      expect(
        step5.body,
        '右上角「衣柜」管理衣物和鞋，脏衣篓收着要洗的衣服；「设置」里可以重新定位城市、'
        '开启每日提醒。想重看这份引导，点左上角的问号。',
      );
      expect(step5.body, isNot(contains('也能随时重看这份引导')));
      // 第 3 步「在右上角点导入」仍成立（导入仍在右上 actions）。
      expect(kGuideSteps[2].body, contains('在右上角点导入'));
    });
  });
}
