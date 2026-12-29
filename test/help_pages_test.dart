import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/app/shell_tab.dart';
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
import 'guide_test_support.dart';

/// R21 W3：各页「?」帮助弹层（7 页）+「重看引导」+ 今天/课表 AppBar 顶栏契约。
///
/// 契约：
/// - 7 页（含设置；fitting 页弹层见 `help_mochi_test`）点 `app-help-button` → `page-help-sheet`、标题 `X怎么用`、
///   条目 ≥3、`help-replay-guide` / `help-sheet-close` 在；点「知道了」关闭；
/// - 点「重看引导」→ 弹层关闭，引导会话非空且为 replay 第 1 步（无宿主时只验状态）；
/// - R28 2B 顶栏：今天 = `?` + 刷新天气（0 个 `IconButton`，旧衣柜/待办/设置入口
///   移除）；课表 = `?` + 学期设置/导入课表 2 pill + ⋯（0 个 `IconButton`，清空进 ⋯ 菜单）；
/// - 首页引导：第 2 步滚到穿搭卡、第 3 步切课表 Tab、第 4 步切待办 Tab（专注小条+
///   本周进度滚到卡片以上）、第 5 步回今天并把天气卡对齐可见区顶部。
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

  testWidgets('今天 AppBar：帮助按钮在、? 不是 IconButton；0 个 IconButton，仅刷新天气在右；旧入口不再有', (
    tester,
  ) async {
    await pumpPage(tester, const HomePage());

    final appBar = find.byType(AppBar);
    expect(
      find.descendant(of: appBar, matching: find.byType(IconButton)),
      findsNothing,
      reason: '2B 今天顶栏收敛为 ? + 刷新（刷新是 MochiCircleIconButton，不是 IconButton）',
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
    final refresh = find.byKey(const ValueKey('home-refresh-weather'));
    expect(
      find.descendant(of: appBar, matching: refresh),
      findsOneWidget,
      reason: '刷新天气仍是顶栏动作',
    );
    expect(tester.widget(refresh), isA<MochiCircleIconButton>());
    expect(tester.widget<MochiCircleIconButton>(refresh).tooltip, '刷新天气');
    expect(
      tester.getCenter(refresh).dx,
      greaterThan(420 / 2),
      reason: '刷新天气在右半屏',
    );
    expect(
      tester.getCenter(find.byKey(const ValueKey('app-help-button'))).dx,
      lessThan(420 / 2),
      reason: '? 在左上',
    );
    expect(
      find.descendant(of: appBar, matching: find.byTooltip('怎么用')),
      findsOneWidget,
    );
    // 旧 4 图标契约（衣柜/待办/设置）已随 2B 顶栏收敛移除，入口改到底栏 Tab。
    for (final old in const ['衣柜', '衣橱', '待办', '设置']) {
      expect(
        find.descendant(of: appBar, matching: find.byTooltip(old)),
        findsNothing,
        reason: '今天顶栏不应再有「$old」入口',
      );
    }
    expect(find.byKey(const Key('home-todo-button')), findsNothing);
  });

  testWidgets('课表 AppBar：帮助按钮在、0 个 IconButton；2 pill（学期设置/导入课表）+ ⋯ 在右；清空移入菜单', (
    tester,
  ) async {
    await pumpPage(tester, const TimetablePage());

    final appBar = find.byType(AppBar);
    expect(
      find.descendant(of: appBar, matching: find.byType(IconButton)),
      findsNothing,
      reason: '2B 课表顶栏 = ? + 学期设置/导入课表 2 pill + ⋯，不再有 IconButton',
    );
    expect(
      find.descendant(
        of: appBar,
        matching: find.byKey(const ValueKey('app-help-button')),
      ),
      findsOneWidget,
    );
    final semester = find.byKey(const ValueKey('semester-settings'));
    final import = find.byKey(const ValueKey('import-action'));
    final more = find.byKey(const ValueKey('timetable-more'));
    for (final finder in [semester, import, more]) {
      expect(
        find.descendant(of: appBar, matching: finder),
        findsOneWidget,
        reason: '课表顶栏动作应在 AppBar 内',
      );
    }
    expect(tester.widget(semester), isA<MochiPillButton>());
    expect(tester.widget(import), isA<MochiPillButton>());
    expect(tester.widget(more), isA<MochiCircleIconButton>());
    expect(tester.widget<MochiPillButton>(semester).label, '学期设置');
    expect(tester.widget<MochiPillButton>(import).label, '导入课表');
    expect(tester.widget<MochiCircleIconButton>(more).tooltip, '更多');
    final xs = [
      tester.getCenter(semester).dx,
      tester.getCenter(import).dx,
      tester.getCenter(more).dx,
    ];
    expect(xs[0], lessThan(xs[1]), reason: '学期设置在导入课表左侧');
    expect(xs[1], lessThan(xs[2]), reason: '⋯ 在最右');
    for (final x in xs) {
      expect(x, greaterThan(420 / 2), reason: '三个动作都在右半屏');
    }
    expect(
      find.descendant(of: appBar, matching: find.byTooltip('清空课表')),
      findsNothing,
      reason: '顶栏不再单独放清空按钮',
    );

    // 清空移入 ⋯ 菜单：只有一项「清空课表」。
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('timetable-clear-menu-item')), findsOneWidget);
    expect(find.text('清空课表'), findsOneWidget);
    await tester.tapAt(const Offset(20, 400));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('timetable-clear-menu-item')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('首页引导：第 4 步切待办 Tab（专注小条+本周进度在卡片上方），第 5 步回今天并回到顶部', (
    tester,
  ) async {
    await seedNewUser(db);
    await pumpGuideApp(tester, db: db, size: const Size(360, 800));
    expectGuideStep(tester, 0);

    double cardTop() =>
        tester.getTopLeft(find.byKey(const Key('guide-card'))).dy;
    ScrollPosition homeScroll() => tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(HomePage),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position;

    // 第 1 步：天气卡对齐可见区顶部（约 12 的页顶内边距），今天页在顶部。
    final weather = find.byKey(GuideAnchors.keyOf(GuideAnchorIds.homeWeather));
    expect(weather, findsOneWidget);
    expect(tester.getTopLeft(weather).dy, lessThan(150));
    final beforeScroll = homeScroll().pixels;
    expect(beforeScroll, lessThan(20));

    // 第 2 步：穿搭卡（今天页为它滚动，整张在卡片以上）。
    await tapGuideNext(tester);
    expectGuideStep(tester, 1);
    final outfitTop = tester
        .getTopLeft(find.byKey(GuideAnchors.keyOf(GuideAnchorIds.homeOutfit)))
        .dy;
    expect(outfitTop, greaterThanOrEqualTo(56));
    expect(outfitTop, lessThan(cardTop() - 12 + 0.5));
    expect(
      homeScroll().pixels,
      greaterThan(beforeScroll),
      reason: '第 2 步应滚动到今天穿什么',
    );
    final afterStep2 = homeScroll().pixels;

    // 第 3 步：课表 Tab（今天页隐藏）。
    await tapGuideNext(tester);
    expectGuideStep(tester, 2);
    expect(find.byType(TimetablePage), findsOneWidget);
    expect(find.byType(HomePage), findsNothing);

    // 第 4 步：待办 Tab；专注小条 + 本周进度都滚进卡片以上可见区。
    await tapGuideNext(tester);
    expectGuideStep(tester, 3);
    expect(find.byType(TodoPage), findsOneWidget);
    expect(find.byType(HomePage), findsNothing);
    final top4 = cardTop();
    for (final id in const [
      GuideAnchorIds.todoFocusStrip,
      GuideAnchorIds.todoProgress,
    ]) {
      final rect = GuideAnchors.rectOf(id);
      expect(rect, isNotNull, reason: '$id 锚点应已挂载');
      expect(rect!.top, greaterThanOrEqualTo(56), reason: '$id 应在 AppBar 之下');
      expect(
        rect.bottom,
        lessThanOrEqualTo(top4 - 12 + 0.5),
        reason: '$id 应在卡片以上可见',
      );
    }

    // 第 5 步：回今天 Tab；按 homeWeather 滚回顶部（天气卡在卡片以上），高亮底栏。
    await tapGuideNext(tester);
    expectGuideStep(tester, 4);
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(TodoPage), findsNothing);
    expect(currentShellTab(tester), ShellTab.today);
    final top5 = cardTop();
    final weatherAgain = GuideAnchors.rectOf(GuideAnchorIds.homeWeather);
    expect(weatherAgain, isNotNull);
    expect(
      weatherAgain!.top,
      closeTo(68, 1.0),
      reason: '第 5 步应把天气卡对齐可见区顶部（视口顶 56 + 边距 12）',
    );
    expect(
      weatherAgain.bottom,
      lessThanOrEqualTo(top5 - 12 + 0.5),
      reason: '第 5 步应回到今天页顶部',
    );
    expect(
      homeScroll().pixels,
      lessThanOrEqualTo(afterStep2 + 0.5),
      reason: '换到底栏步不应把今天页再往下滚（天气卡已在可见区顶部）',
    );
    expect(GuideAnchors.rectOf(GuideAnchorIds.shellBottomNav), isNotNull);
    expect(tester.takeException(), isNull);

    await tapGuideSkip(tester);
    expect(find.byKey(const Key('quick-start-guide')), findsNothing);
    expect(currentShellTab(tester), ShellTab.today);
    expect((await readGuideProfile(db)).guideVersion, 1);
  });
}
