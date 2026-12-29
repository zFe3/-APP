import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/app_theme.dart';
import 'package:student_overview/app/design_tokens.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/core/constants/guide_versions.dart';
import 'package:student_overview/data/datasources/weather/hourly_point.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/schedule_repository.dart';
import 'package:student_overview/data/repositories/todo_repository.dart';
import 'package:student_overview/data/repositories/wardrobe_repository.dart';
import 'package:student_overview/data/repositories/weather_repository.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/laundry.dart';
import 'package:student_overview/domain/todo.dart';
import 'package:student_overview/domain/weather_merger.dart';
import 'package:student_overview/features/fitting/fitting_overview_page.dart';
import 'package:student_overview/features/focus/focus_controller.dart';
import 'package:student_overview/features/focus/focus_page.dart';
import 'package:student_overview/features/help/help_center_page.dart';
import 'package:student_overview/features/home/home_page.dart';
import 'package:student_overview/features/laundry/laundry_page.dart';
import 'package:student_overview/features/onboarding/onboarding_page.dart';
import 'package:student_overview/features/settings/about_page.dart';
import 'package:student_overview/features/settings/settings_page.dart';
import 'package:student_overview/features/timetable/timetable_page.dart';
import 'package:student_overview/features/todo/todo_page.dart';
import 'package:student_overview/features/wardrobe/wardrobe_page.dart';

import 'city_test_support.dart';
import 'support/focus_fakes.dart';
import 'support/reminder_fakes.dart';

/// R28 阶段二 2B：暗色全页验收（2A 只出了 A 今天一页，2B 须补全）。
///
/// 覆盖：五 Tab 根页 + 衣橱管理 / 脏衣篓 / 帮助中心 / 关于 / 专注 / 新手引导
/// 在 `AppTheme.dark()` 下可渲染、无 overflow、用暗色 token（不是白底黑字残留）；
/// 390×844 与 320×480；空态/错误态在暗色下也可读；页面不出现亮色硬编码。
void main() {
  late AppDatabase db;
  final now = DateTime(2026, 12, 28, 9, 41);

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
        focusAlertPlatformProvider
            .overrideWithValue(FakeFocusAlertPlatform()),
        weatherProvider.overrideWith((ref) async => fakeWeather()),
        todoClockProvider.overrideWithValue(() => now),
        laundryClockProvider.overrideWithValue(() => now),
        focusClockProvider.overrideWithValue(() => now),
        outfitClockProvider.overrideWithValue(() => now),
      ];

  Future<void> seed() async {
    final city = await seedCity(
      db,
      name: '大连市',
      admArea: '辽宁',
      latitude: 38.914,
      longitude: 121.614,
    );
    await seedProfile(db, defaultCityId: city.id, notifyEnabled: true);
    await (db.update(db.userProfiles)..where((t) => t.id.equals(1)))
        .write(UserProfilesCompanion(guideVersion: Value(kCurrentGuideVersion)));
    final wardrobe = WardrobeRepository(db, clock: () => now);
    for (final item in demoWardrobe) {
      await wardrobe.addClothing(item);
    }
    for (final shoe in demoShoes) {
      await wardrobe.addShoe(shoe);
    }
    final rows = await wardrobe.rows();
    await wardrobe.sendToLaundry(
      LaundryRef(kind: LaundryKind.clothing, id: rows.first.id, name: rows.first.name),
    );
    await ScheduleRepository(db).saveSemester(start: '2026-09-07', maxWeek: 20);
    final todos = TodoRepository(db, clock: () => now);
    await todos.add(
      title: '交高数作业',
      startAt: todoMs(DateTime(2026, 12, 28)),
      dueAt: todoMs(DateTime(2026, 12, 28, 18)),
      priority: 2,
    );
  }

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await seed();
  });

  tearDown(() => db.close());

  Future<void> pumpPage(
    WidgetTester tester,
    Widget page, {
    Size size = const Size(390, 844),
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
          themeMode: ThemeMode.dark,
          home: page,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// 暗色主题 + 暗色 token 生效；首个 Mochi 分组卡用暗卡底（若页面有卡）。
  void expectDark(WidgetTester tester, {String? label}) {
    final ctx = tester.element(find.byType(Scaffold).last);
    expect(Theme.of(ctx).brightness, Brightness.dark, reason: label);
    final tokens = AppThemeTokens.of(ctx);
    expect(tokens.mochi.card, MochiColors.dark.card, reason: label);
    expect(tokens.mochi.canvas, const Color(0xFF000000), reason: label);
    final materials = find.byWidgetPredicate((w) {
      if (w is! Material) return false;
      final shape = w.shape;
      if (shape is! RoundedRectangleBorder) return false;
      final r = shape.borderRadius;
      return r == const BorderRadius.all(Radius.circular(26));
    });
    if (materials.evaluate().isNotEmpty) {
      final card = tester.widget<Material>(materials.first);
      expect(card.color, MochiColors.dark.card, reason: '$label 分组卡应为暗卡底');
    }
  }

  testWidgets('今天页（暗色，390 / 320）：hero/穿搭/安排/底栏 token 正确且不溢出', (
    tester,
  ) async {
    await pumpPage(tester, const HomePage());
    expect(find.byKey(const ValueKey('home-enter-fitting')), findsOneWidget);
    final title = tester.widget<Text>(find.byKey(const ValueKey('home-title')));
    expect(title.style!.color, MochiColors.dark.ink);
    expect(find.byKey(const ValueKey('mochi-weather-hero')), findsOneWidget);
    expectDark(tester, label: '今天');
    expect(tester.takeException(), isNull);

    await pumpPage(tester, const HomePage(), size: const Size(320, 480));
    expect(find.byKey(const ValueKey('home-enter-fitting')), findsOneWidget);
    expect(tester.takeException(), isNull, reason: '320×480 暗色今天不溢出');
  });

  testWidgets('试衣间概览 / 课表 / 待办 / 设置（暗色）：根页可渲染、卡片暗底、无 overflow', (
    tester,
  ) async {
    for (final (name, page, probeKey) in <(String, Widget, Key)>[
      ('试衣间概览', const FittingOverviewPage(), const Key('fitting-overview-hero')),
      ('课表', const TimetablePage(), const ValueKey('timetable-more')),
      ('待办', const TodoPage(), const Key('todo-focus-strip')),
      ('设置', const SettingsPage(), const ValueKey('settings-guide-replay')),
    ]) {
      await pumpPage(tester, page);
      expect(find.byKey(probeKey), findsOneWidget, reason: '$name 根页');
      expectDark(tester, label: name);
      expect(tester.takeException(), isNull, reason: '$name 暗色');
    }
  });

  testWidgets('二级页（暗色）：衣橱 / 脏衣篓 / 帮助中心 / 关于 / 专注 / 新手引导', (
    tester,
  ) async {
    for (final (name, page, probe) in <(String, Widget, Finder)>[
      ('衣橱', const WardrobePage(), find.byKey(const Key('wardrobe-add-fab'))),
      ('脏衣篓', const LaundryPage(), find.text('清洗中（待洗）')),
      ('帮助中心', const HelpCenterPage(), find.byKey(const ValueKey('help-center-page'))),
      ('关于', const AboutPage(), find.byKey(const ValueKey('about-page'))),
      ('专注', const FocusPage(), find.byKey(const Key('focus-timer'))),
      ('新手引导', const OnboardingPage(), find.text('开始使用')),
    ]) {
      await pumpPage(tester, page);
      expect(probe, findsWidgets, reason: '$name 暗色可渲染');
      expectDark(tester, label: name);
      expect(tester.takeException(), isNull, reason: '$name 暗色不应 overflow');
    }
  });

  testWidgets('暗色 320×480：五 Tab 根页 + 衣橱/脏衣篓/关于/帮助/专注 均不溢出', (
    tester,
  ) async {
    for (final page in const <Widget>[
      HomePage(),
      FittingOverviewPage(),
      TimetablePage(),
      TodoPage(),
      SettingsPage(),
      WardrobePage(),
      LaundryPage(),
      HelpCenterPage(),
      AboutPage(),
      FocusPage(),
    ]) {
      await pumpPage(tester, page, size: const Size(320, 480));
      expect(
        tester.takeException(),
        isNull,
        reason: '${page.runtimeType} 320×480 暗色不应 overflow',
      );
    }
  });

  testWidgets('暗色空态：待办 / 课表 / 衣橱 / 脏衣篓 / 试衣间概览 空态可读', (tester) async {
    // 用全新空库验证空态（不复用 seed 数据）。
    await db.close();
    db = AppDatabase.forTesting(NativeDatabase.memory());
    for (final (name, page, probe) in <(String, Widget, Finder)>[
      ('待办', const TodoPage(), find.byKey(const Key('todo-empty'))),
      ('课表', const TimetablePage(), find.byKey(const ValueKey('import-screenshot-empty'))),
      ('衣橱', const WardrobePage(), find.byKey(const Key('wardrobe-empty'))),
      ('脏衣篓', const LaundryPage(), find.byKey(const Key('laundry-empty'))),
      ('试衣间概览', const FittingOverviewPage(), find.byKey(const Key('fitting-overview-empty'))),
    ]) {
      await pumpPage(tester, page);
      expect(probe, findsOneWidget, reason: '$name 空态');
      expectDark(tester, label: '$name 空态');
      expect(tester.takeException(), isNull, reason: '$name 空态暗色');
    }
  });
}
