import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Feedback;
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/datasources/weather/hourly_point.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/outfit_repository.dart';
import 'package:student_overview/data/repositories/wardrobe_repository.dart';
import 'package:student_overview/data/repositories/weather_repository.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/outfit_view.dart';
import 'package:student_overview/domain/weather_merger.dart';
import 'package:student_overview/features/home/home_page.dart';

WeatherLoadResult fakeWeather({int? code, String? condition}) {
  final hours = [
    HourlyPoint(
      localTime: DateTime(2026, 12, 21, 8),
      tempC: -8,
      feelsC: -10,
      humidityPct: 45,
      windScale: 3,
      windSpeedMs: 5,
      precipProbPct: 20,
      weatherCode: code == null ? null : 0,
      condition: code == null ? null : '晴',
    ),
    HourlyPoint(
      localTime: DateTime(2026, 12, 21, 12),
      tempC: -8,
      feelsC: -10,
      humidityPct: 45,
      windScale: 3,
      windSpeedMs: 5,
      precipProbPct: 20,
      weatherCode: code == null ? null : 3,
      condition: code == null ? null : '阴',
    ),
    HourlyPoint(
      localTime: DateTime(2026, 12, 21, 18),
      tempC: -8,
      feelsC: -10,
      humidityPct: 45,
      windScale: 3,
      windSpeedMs: 5,
      precipProbPct: 20,
      weatherCode: code,
      condition: condition ?? (code == null ? null : '天气'),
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

/// R18 W3 首页联动：穿搭卡显示实时天气现象 + 当前气温/体感，
/// 与天气卡同口径；锁定/手动/重启/刷新都保持正确。
void main() {
  late AppDatabase db;
  late DateTime now;
  late WeatherLoadResult currentWeather;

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
    currentWeather = fakeWeather(code: 61);
  });

  tearDown(() => db.close());

  Future<void> pumpHome(WidgetTester tester) async {
    tester.view.physicalSize = const Size(600, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          dbProvider.overrideWithValue(db),
          laundryClockProvider.overrideWithValue(() => now),
          weatherProvider.overrideWith((ref) async => currentWeather),
        ],
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(HomePage)));

  String nowTextIn(WidgetTester tester, String key) {
    final row = find.byKey(Key(key));
    expect(row, findsOneWidget, reason: '缺少天气行 $key');
    final texts = tester.widgetList<Text>(
      find.descendant(of: row, matching: find.byType(Text)),
    );
    return texts.map((t) => t.data ?? '').join();
  }

  testWidgets('穿搭卡与天气卡显示同一实时天气（天气现象 + 当前气温/体感）', (tester) async {
    await pumpHome(tester);

    expect(find.byKey(const Key('weather-now')), findsOneWidget);
    expect(find.byKey(const Key('outfit-weather-now')), findsOneWidget);
    expect(nowTextIn(tester, 'weather-now'), '雨 · 当前 -8℃ · 体感 -10℃');
    expect(nowTextIn(tester, 'outfit-weather-now'), '雨 · 当前 -8℃ · 体感 -10℃');
    expect(find.text('雨 · 当前 -8℃ · 体感 -10℃'), findsNWidgets(2));
    // 原有天气卡/穿搭卡内容仍在。
    expect(find.text('-10.0'), findsOneWidget);
    expect(find.text('今天穿什么'), findsOneWidget);
  });

  testWidgets('刷新天气：code 0 晴 → code 3 阴，两张卡一起跟着变', (tester) async {
    currentWeather = fakeWeather(code: 0);
    await pumpHome(tester);
    expect(find.text('晴 · 当前 -8℃ · 体感 -10℃'), findsNWidgets(2));

    currentWeather = fakeWeather(code: 3);
    containerOf(tester).invalidate(weatherProvider);
    await tester.pumpAndSettle();

    expect(nowTextIn(tester, 'weather-now'), '阴 · 当前 -8℃ · 体感 -10℃');
    expect(nowTextIn(tester, 'outfit-weather-now'), '阴 · 当前 -8℃ · 体感 -10℃');
    expect(find.text('晴 · 当前 -8℃ · 体感 -10℃'), findsNothing);
  });

  testWidgets('无天气现象数据时两卡都不显示天气行（不硬编占位）', (tester) async {
    currentWeather = fakeWeather(code: null);
    await pumpHome(tester);

    expect(find.byKey(const Key('weather-now')), findsNothing);
    expect(find.byKey(const Key('outfit-weather-now')), findsNothing);
    expect(find.textContaining('当前 -8℃'), findsNothing);
    // 卡本身照常显示。
    expect(find.text('今天穿什么'), findsOneWidget);
    expect(find.text('-10.0'), findsOneWidget);
  });

  testWidgets('和风 condition 文本兜底：无 weather_code 也能显示「雷雨」', (tester) async {
    currentWeather = fakeWeather(code: null, condition: '雷阵雨');
    await pumpHome(tester);

    expect(nowTextIn(tester, 'outfit-weather-now'), '雷雨 · 当前 -8℃ · 体感 -10℃');
    expect(nowTextIn(tester, 'weather-now'), '雷雨 · 当前 -8℃ · 体感 -10℃');
  });

  testWidgets('手动换装后天气行仍在（manualView 带 weatherNow），重启仍在', (tester) async {
    await pumpHome(tester);
    final container = containerOf(tester);
    final rec = (await container.read(outfitDeckProvider.future)).first;
    final view = OutfitView.fromRecommendation(rec);
    final target = view.firstInSlot(OutfitPartSlot.upperOuter)!;
    final available = (await container.read(wardrobeRowsProvider.future))
        .map(clothingToDomain)
        .toList();
    final used = view.parts.map((p) => p.id).toSet();
    final candidate = available.firstWhere(
      (c) =>
          (c.role == LayerRole.outerLight || c.role == LayerRole.insulation) &&
          !used.contains(c.id),
    );
    final manual = view.replaceTarget(
      targetPartId: target.id,
      replacement: outfitPartFromClothing(candidate, OutfitPartSlot.upperOuter),
    );
    await OutfitRepository(db).saveManualOutfit(
      view: manual,
      day: now,
      cityName: '大连',
    );

    // 重启（新 ProviderScope）：手动视图经 manualView 重新拼装，天气字段来自 weatherNow。
    await pumpHome(tester);
    expect(find.byKey(const Key('outfit-manual-hint')), findsOneWidget);
    // R22：手动方案卡片不再固定「手动搭配」，改为冷热结论 +「手动」徽标。
    // 按 -10℃ 这套（薄长袖 + 卫衣 + 薄外套替换小羽绒外套 + 加绒冬裤）= 上身偏薄 → 可能偏冷。
    expect(find.text('可能偏冷'), findsOneWidget);
    expect(find.text('手动'), findsOneWidget);
    expect(find.text('手动搭配'), findsNothing);
    final manualRestored = await containerOf(
      tester,
    ).read(manualOutfitProvider.future);
    expect(manualRestored, isNotNull);
    expect(manualRestored!.fitLabel, '可能偏冷');
    expect(manualRestored.rNeed, closeTo(0.56625, 1e-9));
    expect(manualRestored.rWear, closeTo(0.500240625, 1e-9));
    expect(find.text(candidate.name), findsOneWidget);
    expect(nowTextIn(tester, 'outfit-weather-now'), '雨 · 当前 -8℃ · 体感 -10℃');
    expect(nowTextIn(tester, 'weather-now'), '雨 · 当前 -8℃ · 体感 -10℃');
    expect(find.text('雨 · 当前 -8℃ · 体感 -10℃'), findsNWidgets(2));
  });

  testWidgets('锁定后刷新天气不改锁定卡（快照带天气）；重启仍锁旧天气；解锁按新天气重算', (
    tester,
  ) async {
    currentWeather = fakeWeather(code: 61);
    await pumpHome(tester);
    expect(find.text('雨 · 当前 -8℃ · 体感 -10℃'), findsNWidgets(2));

    await tester.tap(find.byKey(const Key('outfit-lock-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('outfit-locked-hint')), findsOneWidget);

    final snapshot = jsonDecode(
      (await db.select(db.outfitLocks).getSingle()).snapshotJson,
    ) as Map<String, dynamic>;
    expect(snapshot['weatherLabel'], '雨');
    expect((snapshot['currentTempC'] as num).toDouble(), -8.0);
    expect((snapshot['currentFeelsC'] as num).toDouble(), -10.0);

    // 天气刷新为晴：天气卡更新，锁定卡仍是锁定时的「雨」。
    currentWeather = fakeWeather(code: 0);
    containerOf(tester).invalidate(weatherProvider);
    await tester.pumpAndSettle();
    expect(nowTextIn(tester, 'weather-now'), '晴 · 当前 -8℃ · 体感 -10℃');
    expect(nowTextIn(tester, 'outfit-weather-now'), '雨 · 当前 -8℃ · 体感 -10℃');
    expect(find.byKey(const Key('outfit-locked-hint')), findsOneWidget);

    // 重启仍锁旧快照。
    await pumpHome(tester);
    expect(find.byKey(const Key('outfit-locked-hint')), findsOneWidget);
    expect(nowTextIn(tester, 'weather-now'), '晴 · 当前 -8℃ · 体感 -10℃');
    expect(nowTextIn(tester, 'outfit-weather-now'), '雨 · 当前 -8℃ · 体感 -10℃');

    // 解锁 → 按当前天气重算推荐，穿搭卡天气行回到「晴」。
    await tester.tap(find.byKey(const Key('outfit-lock-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('outfit-locked-hint')), findsNothing);
    expect(nowTextIn(tester, 'outfit-weather-now'), '晴 · 当前 -8℃ · 体感 -10℃');
    expect(nowTextIn(tester, 'weather-now'), '晴 · 当前 -8℃ · 体感 -10℃');
    expect(find.text('雨 · 当前 -8℃ · 体感 -10℃'), findsNothing);
  });
}
