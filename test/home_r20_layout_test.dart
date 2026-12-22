import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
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
/// 覆盖：
/// - 420×950 / 420×1200 首屏无 RenderFlex overflow（天气卡大数字 + 高低温分层）；
/// - 天气/穿搭/锁定/脏衣篓/PE/待办/专注关键 Key 都在；PE 三枚 ChoiceChip 同一行；
/// - 锁定 → `outfit-locked-hint` + `outfit-lock-status` == `已锁定`；解锁恢复；
/// - 滚到待办/专注卡仍无 overflow（ListView 懒构建，需滚动后断言）。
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

  Future<void> pumpHome(WidgetTester tester, Size size) async {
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
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final size in const [Size(420, 950), Size(420, 1200)]) {
    final label = '${size.width.toInt()}×${size.height.toInt()}';

    testWidgets('$label：真实天气 + demo 衣柜无 overflow；PE 一行；锁定/解锁与关键入口可用', (
      tester,
    ) async {
      await pumpHome(tester, size);
      expect(
        tester.takeException(),
        isNull,
        reason: '$label 首屏不应 RenderFlex overflow',
      );

      // 首屏关键入口（天气 → PE → 穿搭卡头/篮子）。
      expect(find.byKey(const Key('weather-now')), findsOneWidget);
      expect(find.byKey(const Key('outfit-weather-now')), findsOneWidget);
      expect(find.byKey(const Key('outfit-lock-button')), findsOneWidget);
      expect(find.byKey(const Key('laundry-basket-button')), findsOneWidget);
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

      // 锁定 → 状态文字 + 提示；再解锁恢复。
      await tester.tap(find.byKey(const Key('outfit-lock-button')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$label 锁定时不应 overflow');
      expect(
        tester.widget<Text>(find.byKey(const Key('outfit-lock-status'))).data,
        '已锁定',
      );
      expect(find.byKey(const Key('outfit-locked-hint')), findsOneWidget);

      await tester.tap(find.byKey(const Key('outfit-lock-button')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$label 解锁后不应 overflow');
      expect(
        tester.widget<Text>(find.byKey(const Key('outfit-lock-status'))).data,
        '锁定',
      );
      expect(find.byKey(const Key('outfit-locked-hint')), findsNothing);

      // 待办卡/专注卡在下方：滚到可见后仍无 overflow（ListView 懒构建）。
      final scrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.byKey(const Key('home-todo-card')),
        240,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home-todo-card')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: '$label 待办卡不应 overflow');

      await tester.scrollUntilVisible(
        find.byKey(const Key('home-focus-card')),
        240,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home-focus-card')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: '$label 专注卡不应 overflow');
      expect(find.text('开始专注'), findsOneWidget);
    });
  }
}
