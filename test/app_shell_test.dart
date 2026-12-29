import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/app_shell.dart';
import 'package:student_overview/app/app_theme.dart';
import 'package:student_overview/app/design_tokens.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/app/shell_tab.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/core/constants/guide_versions.dart';
import 'package:student_overview/data/datasources/weather/hourly_point.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/schedule_repository.dart';
import 'package:student_overview/data/repositories/todo_repository.dart';
import 'package:student_overview/data/repositories/wardrobe_repository.dart';
import 'package:student_overview/data/repositories/weather_repository.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/todo.dart';
import 'package:student_overview/domain/weather_merger.dart';
import 'package:student_overview/features/guide/guide_anchors.dart';
import 'package:student_overview/features/guide/guide_controller.dart';
import 'package:student_overview/features/guide/quick_start_guide_host.dart';
import 'package:student_overview/features/help/help_center_page.dart';
import 'package:student_overview/features/wardrobe/wardrobe_page.dart';

import 'city_test_support.dart';
import 'support/reminder_fakes.dart';

/// R28 阶段二 2B：五 Tab 壳层验收。
///
/// 覆盖：五 Tab 切换与页面内容、IndexedStack 状态保留、根页 `?` 左上（每 Tab）、
/// 根 Tab 返回键回今天、二级页 pop 回原 Tab、引导按 Tab 切换（今天/课表/待办）、
/// 320×480 / 360×800 不溢出、暗色渲染。
void main() {
  late AppDatabase db;
  final now = DateTime(2026, 12, 28, 9, 41); // 周一 · 第 17 周

  WeatherLoadResult fakeWeather() {
    final hours = [
      for (final h in [8, 12, 18])
        HourlyPoint(
          localTime: DateTime(2026, 12, 28, h),
          tempC: -1,
          feelsC: -5,
          humidityPct: 45,
          windScale: 3,
          windSpeedMs: 5,
          precipProbPct: 20,
          weatherCode: 0,
          condition: '晴',
        ),
    ];
    return WeatherLoadResult(
      status: WeatherLoadStatus.fresh,
      weather: MergedWeather(
        hours: hours,
        feelsUsed: -5,
        feelsRef: -5,
        feelsQw: -5,
        sourceDelta: 0,
        tempDelta: 0,
        confidence: Confidence.high,
        mode: WeatherSourceMode.singleOpenMeteo,
        notes: const [],
      ),
      age: Duration.zero,
    );
  }

  overrides() => [
        dbProvider.overrideWithValue(db),
        credentialStoreProvider.overrideWithValue(FakeCredentialStore()),
        reminderPlatformProvider.overrideWithValue(FakeReminderPlatform()),
        weatherProvider.overrideWith((ref) async => fakeWeather()),
        todoClockProvider.overrideWithValue(() => now),
        laundryClockProvider.overrideWithValue(() => now),
        focusClockProvider.overrideWithValue(() => now),
        outfitClockProvider.overrideWithValue(() => now),
      ];

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    final city = await seedCity(
      db,
      name: '大连市',
      admArea: '辽宁',
      latitude: 38.914,
      longitude: 121.614,
    );
    await seedProfile(db, defaultCityId: city.id, notifyEnabled: true);
    await (db.update(db.userProfiles)
          ..where((t) => t.id.equals(1)))
        .write(UserProfilesCompanion(guideVersion: Value(kCurrentGuideVersion)));
    final wardrobe = WardrobeRepository(db, clock: () => now);
    for (final item in demoWardrobe) {
      await wardrobe.addClothing(item);
    }
    for (final shoe in demoShoes) {
      await wardrobe.addShoe(shoe);
    }
    await ScheduleRepository(db).saveSemester(start: '2026-09-07', maxWeek: 20);
    final todos = TodoRepository(db, clock: () => now);
    await todos.add(
      title: '交高数作业',
      startAt: todoMs(DateTime(2026, 12, 28)),
      dueAt: todoMs(DateTime(2026, 12, 28, 18)),
      priority: 2,
    );
  });

  tearDown(() => db.close());

  Future<void> pumpShell(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    Brightness brightness = Brightness.light,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: overrides(),
        child: MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: brightness == Brightness.dark
              ? ThemeMode.dark
              : ThemeMode.light,
          home: const AppShell(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapTab(WidgetTester tester, String name) async {
    await tester.tap(find.byKey(ValueKey('shell-tab-$name')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pumpAndSettle();
  }

  /// 等异步 DB Future 完成（pumpAndSettle 不会等未排帧的 pending Future）。
  Future<void> pumpUntilFound(
    WidgetTester tester,
    Finder finder, {
    Duration timeout = const Duration(seconds: 4),
  }) async {
    final end = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(end)) {
      if (finder.evaluate().isNotEmpty) return;
      await tester.pump(const Duration(milliseconds: 40));
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  testWidgets('五 Tab 可切、每 Tab 内容正确；底栏 5 项稳定 key', (tester) async {
    await pumpShell(tester);
    // 默认今天。
    for (final k in const [
      'shell-tab-today',
      'shell-tab-fitting',
      'shell-tab-timetable',
      'shell-tab-todo',
      'shell-tab-settings',
    ]) {
      expect(find.byKey(ValueKey(k)), findsOneWidget, reason: '底栏 $k');
    }
    expect(find.byKey(const ValueKey('home-enter-fitting')), findsOneWidget);

    await tapTab(tester, 'fitting');
    expect(find.byKey(const ValueKey('fitting-overview-hero')), findsOneWidget);

    await tapTab(tester, 'timetable');
    await pumpUntilFound(
      tester,
      find.byKey(const ValueKey('timetable-view-week')),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('timetable-view-week')), findsOneWidget);
    expect(find.byKey(const ValueKey('timetable-more')), findsOneWidget);

    await tapTab(tester, 'todo');
    expect(find.byKey(const ValueKey('todo-focus-strip')), findsOneWidget);
    expect(find.byKey(const ValueKey('todo-list')), findsOneWidget);

    await tapTab(tester, 'settings');
    expect(find.byKey(const ValueKey('settings-guide-replay')), findsOneWidget);
    expect(find.byKey(const ValueKey('settings-about-row')), findsOneWidget);
    // 设置无课表入口。
    expect(find.text('我的课表'), findsNothing);
    expect(find.text('学期设置'), findsNothing);

    await tapTab(tester, 'today');
    expect(find.byKey(const ValueKey('home-enter-fitting')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('IndexedStack 保状态：今天快速添加输入在不切 Tab 后仍保留', (tester) async {
    await pumpShell(tester);
    final field = find.byKey(const ValueKey('home-todo-quick-add-field'));
    await tester.scrollUntilVisible(
      field,
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.enterText(field, '保持状态');
    await tester.pump();
    await tapTab(tester, 'settings');
    await tapTab(tester, 'today');
    expect(find.text('保持状态'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('每个根 Tab 左上都有 ?、无返回键；点 ? 打开对应帮助弹层', (tester) async {
    await pumpShell(tester);
    for (final tab in const ['today', 'fitting', 'timetable', 'todo', 'settings']) {
      await tapTab(tester, tab);
      expect(
        find.byKey(const ValueKey('app-help-button')),
        findsOneWidget,
        reason: '$tab 根页 ?',
      );
      expect(
        find.byKey(const ValueKey('app-page-back')),
        findsNothing,
        reason: '$tab 根页不应有返回键',
      );
      final helpCenter =
          tester.getCenter(find.byKey(const ValueKey('app-help-button')));
      expect(helpCenter.dx, lessThan(100), reason: '$tab 根页 ? 在左上');
      await tester.tap(find.byKey(const ValueKey('app-help-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('page-help-sheet')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('help-sheet-close')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('page-help-sheet')), findsNothing);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('根 Tab 返回键：非今天 → 回今天；今天 → 交系统（不崩溃）', (tester) async {
    await pumpShell(tester);
    await tapTab(tester, 'todo');
    expect(find.byKey(const ValueKey('todo-focus-strip')), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-enter-fitting')), findsOneWidget,
        reason: '待办 Tab 返回 → 回今天');

    await tapTab(tester, 'settings');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-enter-fitting')), findsOneWidget,
        reason: '设置 Tab 返回 → 回今天');

    // 今天 Tab：返回键交系统（根路由不可 pop，不抛异常、不切 Tab）。
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-enter-fitting')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('二级页 pop 回原 Tab：试衣间 → 衣橱管理 → 返回；设置 → 帮助中心 → 返回', (
    tester,
  ) async {
    await pumpShell(tester);
    await tapTab(tester, 'fitting');
    await tester.tap(find.byKey(const ValueKey('fitting-overview-wardrobe-manage')));
    await tester.pumpAndSettle();
    expect(find.byType(WardrobePage), findsOneWidget);
    expect(find.byKey(const ValueKey('app-page-back')), findsOneWidget);
    expect(find.byKey(const ValueKey('app-help-button')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('app-page-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('fitting-overview-hero')), findsOneWidget,
        reason: '返回后仍在试衣间 Tab');

    await tapTab(tester, 'settings');
    final helpRow = find.byKey(const ValueKey('settings-help-center'));
    await tester.scrollUntilVisible(
      helpRow,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(helpRow);
    await tester.pumpAndSettle();
    expect(find.byType(HelpCenterPage), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('app-page-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('settings-guide-replay')), findsOneWidget,
        reason: '返回后仍在设置 Tab');
    expect(tester.takeException(), isNull);
  });

  testWidgets('引导按 Tab 切换：今天 → 今天 → 课表 → 待办 → 今天（底栏）；结束回今天', (
    tester,
  ) async {
    final container = ProviderContainer(overrides: overrides());
    addTearDown(container.dispose);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final navKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          navigatorKey: navKey,
          theme: AppTheme.light(),
          builder: (context, child) => QuickStartGuideHost(
            navigatorKey: navKey,
            child: child ?? const SizedBox.shrink(),
          ),
          home: const AppShell(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('quick-start-guide')), findsNothing);

    container.read(guideControllerProvider.notifier).startReplay();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));
    expect(find.byKey(const ValueKey('quick-start-guide')), findsOneWidget);
    expect(find.byKey(const ValueKey('guide-title')), findsOneWidget);
    // 第 1 步：今天页（引导锚点是 GlobalKey，用 GuideAnchors.rectOf 定位）。
    expect(GuideAnchors.rectOf(GuideAnchorIds.homeWeather), isNotNull);

    Future<void> next() async {
      await tester.tap(find.byKey(const Key('guide-next')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 360));
      await tester.pump(const Duration(milliseconds: 360));
    }

    await next(); // 第 2 步：今天（穿搭）
    expect(GuideAnchors.rectOf(GuideAnchorIds.homeOutfit), isNotNull);
    await next(); // 第 3 步：课表 Tab
    expect(GuideAnchors.rectOf(GuideAnchorIds.timetableBody), isNotNull);
    expect(find.byKey(const ValueKey('timetable-more')), findsOneWidget);
    await next(); // 第 4 步：待办 Tab（专注小条）
    expect(find.byKey(const ValueKey('todo-focus-strip')), findsOneWidget);
    await next(); // 第 5 步：底栏（今天）
    expect(find.byKey(const ValueKey('home-enter-fitting')), findsOneWidget);
    expect(GuideAnchors.rectOf(GuideAnchorIds.shellBottomNav), isNotNull);
    await next(); // 完成
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('quick-start-guide')), findsNothing);
    expect(find.byKey(const ValueKey('home-enter-fitting')), findsOneWidget,
        reason: '引导结束回今天 Tab');
    expect(container.read(shellTabProvider), ShellTab.today);
    expect(tester.takeException(), isNull);
  });

  for (final size in const [Size(360, 800), Size(320, 480)]) {
    testWidgets('${size.width.toInt()}×${size.height.toInt()}：五 Tab 切换无 overflow', (
      tester,
    ) async {
      await pumpShell(tester, size: size);
      expect(tester.takeException(), isNull, reason: '今天首屏');
      for (final tab in const ['fitting', 'timetable', 'todo', 'settings', 'today']) {
        await tapTab(tester, tab);
        expect(
          tester.takeException(),
          isNull,
          reason: '$tab 在 ${size.width.toInt()}×${size.height.toInt()} 不应 overflow',
        );
      }
    });
  }

  testWidgets('暗色：五 Tab 切换无异常，底栏/卡片用暗色 token', (tester) async {
    await pumpShell(tester, brightness: Brightness.dark);
    expect(find.byKey(const ValueKey('home-enter-fitting')), findsOneWidget);
    await tapTab(tester, 'todo');
    expect(find.byKey(const ValueKey('todo-focus-strip')), findsOneWidget);
    await tapTab(tester, 'settings');
    expect(find.byKey(const ValueKey('settings-guide-replay')), findsOneWidget);
    expect(tester.takeException(), isNull);
    // 暗色画布 = #000000。
    final scaffold = tester.widget<Scaffold>(
      find.descendant(of: find.byType(AppShell), matching: find.byType(Scaffold)).first,
    );
    expect(scaffold.backgroundColor, isNull); // 走主题暗色画布
    expect(AppTheme.dark().scaffoldBackgroundColor, MochiColors.dark.canvas);
  });
}
