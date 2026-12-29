import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/app/shell_tab.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/datasources/weather/hourly_point.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/wardrobe_repository.dart';
import 'package:student_overview/data/repositories/weather_repository.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/weather_merger.dart';
import 'package:student_overview/features/home/home_page.dart';

/// R20 W4：首页在 420 宽（真实天气 + demo 衣柜，Ahem 测试字体）的布局验收。
///
/// R28 2B 口径：今天页只保留天气 hero → PE → 紧凑穿搭卡 → 今日安排。
/// 锁定/换一套/脏衣篓/专注卡已迁出今天页（锁定→试衣间概览、专注→待办 Tab；
/// 由 `fitting_overview_test` / `home_mochi_test` / `todo_focus_strip_test` 覆盖），
/// 本文件改验仍成立且最易在 420 宽回归的场景：
/// - 420×950 / 420×1200 首屏无 RenderFlex overflow；
/// - 天气 hero（kicker=weather-now）、穿搭天气行、PE 三枚 ChoiceChip 同一行；
/// - 反馈分段（有点冷 | 正好 | 有点热）三键齐全可点、顺序不变，重置可见；
/// - 关键入口 `home-enter-fitting` 可点（壳层内切试衣间 Tab）；
/// - 滚到待办卡仍无 overflow；待办卡/查看全部可见。
///
/// 契约：只用裸 `MaterialApp`（不套 AppTheme），时钟全部固定，避免跨天抖动。
WeatherLoadResult _fakeWeather() {
  final hours = [
    HourlyPoint(
      localTime: DateTime(2026, 12, 21, 8),
      tempC: -8,
      feelsC: -10,
      humidityPct: 45,
      windScale: 3,
      windSpeedMs: 5,
      precipProbPct: 20,
      weatherCode: 0,
      condition: '晴',
    ),
    HourlyPoint(
      localTime: DateTime(2026, 12, 21, 12),
      tempC: -8,
      feelsC: -10,
      humidityPct: 45,
      windScale: 3,
      windSpeedMs: 5,
      precipProbPct: 20,
      weatherCode: 3,
      condition: '阴',
    ),
    HourlyPoint(
      localTime: DateTime(2026, 12, 21, 18),
      tempC: -8,
      feelsC: -10,
      humidityPct: 45,
      windScale: 3,
      windSpeedMs: 5,
      precipProbPct: 20,
      weatherCode: 61,
      condition: '天气',
    ),
  ];
  return WeatherLoadResult(
    status: WeatherLoadStatus.fresh,
    weather: MergedWeather(
      hours: hours,
      feelsUsed: -10,
      feelsRef: -10,
      feelsQw: -10,
      sourceDelta: 0,
      tempDelta: 0,
      confidence: Confidence.high,
      mode: WeatherSourceMode.singleOpenMeteo,
      notes: const [],
    ),
    age: Duration.zero,
  );
}

void main() {
  late AppDatabase db;
  late DateTime now;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    now = DateTime(2026, 12, 21, 20);
    final wardrobe = WardrobeRepository(db, clock: () => now);
    for (final item in demoWardrobe) {
      await wardrobe.addClothing(item);
    }
    for (final shoe in demoShoes) {
      await wardrobe.addShoe(shoe);
    }
  });

  tearDown(() => db.close());

  Future<void> pumpHome(
    WidgetTester tester,
    Size size, {
    required ValueChanged<ShellTab> onSelect,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          dbProvider.overrideWithValue(db),
          laundryClockProvider.overrideWithValue(() => now),
          todoClockProvider.overrideWithValue(() => now),
          focusClockProvider.overrideWithValue(() => now),
          weatherProvider.overrideWith((ref) async => _fakeWeather()),
        ],
        child: MaterialApp(
          home: ShellScope(
            currentTab: ShellTab.today,
            onSelect: onSelect,
            child: const HomePage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final size in const [Size(420, 950), Size(420, 1200)]) {
    final label = '${size.width.toInt()}×${size.height.toInt()}';

    testWidgets('$label：真实天气 + demo 衣柜无 overflow；PE 一行；反馈分段/试衣间入口/待办卡可用', (
      tester,
    ) async {
      ShellTab? selected;
      await pumpHome(tester, size, onSelect: (tab) => selected = tab);
      expect(
        tester.takeException(),
        isNull,
        reason: '$label 首屏不应 RenderFlex overflow',
      );

      // 首屏关键入口：天气 hero（kicker=天气现象/风级）+ 穿搭卡当前天气行。
      expect(find.byKey(const Key('weather-now')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('weather-now'))).data,
        '天气 · 雨 · 3 级风',
      );
      expect(find.byKey(const Key('outfit-weather-now')), findsOneWidget);
      expect(find.text('雨 · 当前 -8℃ · 体感 -10℃'), findsOneWidget);
      // 已迁出今天页的旧控件不在了（锁定/换一套/脏衣篓/专注卡）。
      expect(find.byKey(const Key('outfit-lock-button')), findsNothing);
      expect(find.byKey(const Key('outfit-shuffle-button')), findsNothing);
      expect(find.byKey(const Key('laundry-basket-button')), findsNothing);
      expect(find.byKey(const Key('home-focus-card')), findsNothing);
      expect(find.text('今天没体育课'), findsOneWidget);

      // 420 宽下 PE 三枚 chip 同一行（图标不孤行、不拆两行）且都在视口内。
      final none = find.widgetWithText(ChoiceChip, '今天没体育课');
      final indoor = find.widgetWithText(ChoiceChip, '体育课 · 室内');
      final outdoor = find.widgetWithText(ChoiceChip, '体育课 · 室外');
      expect(none, findsOneWidget);
      expect(indoor, findsOneWidget);
      expect(outdoor, findsOneWidget);
      expect(tester.getTopLeft(indoor).dy, tester.getTopLeft(none).dy);
      expect(tester.getTopLeft(outdoor).dy, tester.getTopLeft(none).dy);
      expect(tester.getCenter(none).dy, lessThan(size.height));

      // R26 反馈分段（MochiSegmented）：三键都在、可点，顺序 冷 < 正好 < 热；重置常显。
      for (final key in const [
        'outfit-feedback-slightlyCold',
        'outfit-feedback-justRight',
        'outfit-feedback-slightlyHot',
      ]) {
        final finder = find.byKey(Key(key));
        expect(finder, findsOneWidget, reason: '$label 缺反馈分段 $key');
        expect(
          tester.widget<InkWell>(finder).onTap,
          isNotNull,
          reason: '$label 反馈分段应可点',
        );
      }
      expect(find.byKey(const Key('outfit-feedback-reset')), findsOneWidget);
      expect(find.byKey(const Key('outfit-feedback-result')), findsNothing);
      final coldX = tester
          .getCenter(find.byKey(const Key('outfit-feedback-slightlyCold')))
          .dx;
      final rightX = tester
          .getCenter(find.byKey(const Key('outfit-feedback-justRight')))
          .dx;
      final hotX = tester
          .getCenter(find.byKey(const Key('outfit-feedback-slightlyHot')))
          .dx;
      expect(coldX, lessThan(rightX));
      expect(rightX, lessThan(hotX));
      expect(tester.takeException(), isNull, reason: '$label 穿搭卡不应 overflow');

      // 关键入口：进入试衣间可点 → 壳层内切到试衣间 Tab（不 push 新页）。
      final enter = find.byKey(const Key('home-enter-fitting'));
      await tester.ensureVisible(enter);
      await tester.pumpAndSettle();
      expect(tester.widget<InkWell>(enter).onTap, isNotNull);
      await tester.tap(enter);
      await tester.pumpAndSettle();
      expect(selected, ShellTab.fitting);
      expect(find.byType(HomePage), findsOneWidget);
      expect(tester.takeException(), isNull, reason: '$label 点入口后不应 overflow');

      // 待办卡在下方：滚到可见后仍无 overflow（ListView 懒构建）。
      final scrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.byKey(const Key('home-todo-card')),
        240,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home-todo-card')), findsOneWidget);
      expect(find.byKey(const Key('home-todo-view-all')), findsOneWidget);
      expect(find.text('今天没有待办'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: '$label 待办卡不应 overflow');
    });
  }
}
