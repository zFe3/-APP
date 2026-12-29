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

/// R18 W3 首页联动（R28 2B 口径迁移）：
/// - 天气 hero 的 kicker（`weather-now`）= `城市 · 天气 · 现象 · N 级风`；
/// - 穿搭卡保留 `WeatherNowRow`（`outfit-weather-now`）= `现象 · 当前 X℃ · 体感 Y℃`，
///   与 hero 共用同一个 `now` / `weatherNowOf`；无现象时穿搭卡不显示该行、hero 用
///   「天气」兜底而不冒充当前现象；
/// - 锁定快照仍存天气，但今天紧凑卡不读快照天气（锁定/解锁入口在试衣间概览）；
/// - 手动/重启/刷新都保持正确。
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

  /// 取 key 对应的 Text 文案：`weather-now` 直接挂在 kicker Text 上，
  /// `outfit-weather-now` 在 Row 容器上（取后代 Text）。
  String keyText(WidgetTester tester, String key) {
    final finder = find.byKey(Key(key));
    expect(finder, findsOneWidget, reason: '缺少 $key');
    final widget = tester.widget(finder);
    if (widget is Text) return widget.data ?? '';
    final texts = tester.widgetList<Text>(
      find.descendant(of: finder, matching: find.byType(Text)),
    );
    return texts.map((t) => t.data ?? '').join();
  }

  testWidgets('穿搭卡与天气卡显示同一实时天气（hero kicker=现象/风级；穿搭行=当前气温/体感）', (
    tester,
  ) async {
    await pumpHome(tester);

    // hero kicker：保留 weather-now 键；夹具无默认城市 → 省略城市前缀。
    expect(find.byKey(const Key('weather-now')), findsOneWidget);
    expect(keyText(tester, 'weather-now'), '天气 · 雨 · 3 级风');
    // 穿搭卡当前天气行仍走 WeatherNowRow：现象 + 当前气温 + 体感。
    expect(find.byKey(const Key('outfit-weather-now')), findsOneWidget);
    expect(keyText(tester, 'outfit-weather-now'), '雨 · 当前 -8℃ · 体感 -10℃');
    expect(find.text('雨 · 当前 -8℃ · 体感 -10℃'), findsOneWidget);
    // hero：大数字为当前气温 -8°（不是体感 -10.0）；现象在右侧；体感在 sub。
    expect(find.text('-8°'), findsOneWidget);
    expect(find.text('雨'), findsOneWidget);
    expect(find.text('体感 -10° · 早 -10 / 午 -10 / 晚 -10'), findsOneWidget);
    expect(find.text('降水 20%'), findsOneWidget);
    expect(find.text('-10.0'), findsNothing);
    // 原有穿搭卡内容仍在：区头 + 真实件名合并标题。
    expect(find.text('今天穿什么'), findsOneWidget);
    expect(find.text('小羽绒外套 + 卫衣 + 薄长袖'), findsOneWidget);
  });

  testWidgets('刷新天气：code 0 晴 → code 3 阴，两张卡一起跟着变', (tester) async {
    currentWeather = fakeWeather(code: 0);
    await pumpHome(tester);
    expect(keyText(tester, 'weather-now'), '天气 · 晴 · 3 级风');
    expect(keyText(tester, 'outfit-weather-now'), '晴 · 当前 -8℃ · 体感 -10℃');
    expect(find.text('晴 · 当前 -8℃ · 体感 -10℃'), findsOneWidget);

    currentWeather = fakeWeather(code: 3);
    containerOf(tester).invalidate(weatherProvider);
    await tester.pumpAndSettle();

    expect(keyText(tester, 'weather-now'), '天气 · 阴 · 3 级风');
    expect(keyText(tester, 'outfit-weather-now'), '阴 · 当前 -8℃ · 体感 -10℃');
    expect(find.text('晴 · 当前 -8℃ · 体感 -10℃'), findsNothing);
    expect(find.textContaining('晴'), findsNothing);
  });

  testWidgets('无天气现象数据时：hero kicker 用「天气」兜底不冒充现象，穿搭卡不显示当前天气行', (
    tester,
  ) async {
    currentWeather = fakeWeather(code: null);
    await pumpHome(tester);

    // 穿搭卡当前天气行（WeatherNowRow）：无现象 → 不显示、不硬编占位。
    expect(find.byKey(const Key('outfit-weather-now')), findsNothing);
    expect(find.textContaining('当前 -8℃'), findsNothing);
    // hero 的 weather-now 键仍在 kicker，但用「天气」兜底，不冒充任何现象。
    expect(find.byKey(const Key('weather-now')), findsOneWidget);
    expect(keyText(tester, 'weather-now'), '天气 · 天气 · 3 级风');
    for (final p in const ['晴', '多云', '阴', '雾', '雨', '雪', '雷雨']) {
      expect(find.textContaining(p), findsNothing, reason: '不应硬编现象「$p」');
    }
    expect(find.textContaining('当前'), findsNothing);
    // 缺当前气温 → 大数字退回白天体感。
    expect(find.text('-10°'), findsOneWidget);
    expect(find.text('体感 -10° · 早 -10 / 午 -10 / 晚 -10'), findsOneWidget);
    // 卡本身照常显示：区头 + 冷热徽标。
    expect(find.text('今天穿什么'), findsOneWidget);
    expect(find.byKey(const Key('outfit-fit-badge')), findsOneWidget);
  });

  testWidgets('和风 condition 文本兜底：无 weather_code 也能显示「雷雨」', (tester) async {
    currentWeather = fakeWeather(code: null, condition: '雷阵雨');
    await pumpHome(tester);

    expect(keyText(tester, 'outfit-weather-now'), '雷雨 · 当前 -8℃ · 体感 -10℃');
    expect(keyText(tester, 'weather-now'), '天气 · 雷雨 · 3 级风');
    expect(find.text('雷雨'), findsOneWidget);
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
    // 标题合并为单 Text（真实件名 外→内 最多 3 件），手动替换的薄外套在标题内。
    expect(find.text('薄外套 + 卫衣 + 薄长袖'), findsOneWidget);
    expect(find.textContaining(candidate.name), findsOneWidget);
    // 手动视图的天气行仍跟当前天气（manualView 带 weatherNow=雨）。
    expect(keyText(tester, 'outfit-weather-now'), '雨 · 当前 -8℃ · 体感 -10℃');
    expect(keyText(tester, 'weather-now'), '天气 · 雨 · 3 级风');
    expect(find.text('雨 · 当前 -8℃ · 体感 -10℃'), findsOneWidget);
  });

  testWidgets('锁定快照存天气；锁后今天页天气行跟当前天气；重启仍锁；解锁按新天气重算', (
    tester,
  ) async {
    currentWeather = fakeWeather(code: 61);
    await pumpHome(tester);

    // 锁定入口已从今天页迁到试衣间概览（outfit-lock-button 不在今天）：
    // 用与概览同口径的 saveLock 夹具锁定当前这套（快照带天气字段）。
    expect(find.byKey(const Key('outfit-lock-button')), findsNothing);
    final deck = await containerOf(tester).read(outfitDeckProvider.future);
    expect(deck, isNotEmpty);
    await OutfitRepository(db).saveLock(
      day: now,
      view: OutfitView.fromRecommendation(deck.first),
    );
    containerOf(tester).invalidate(outfitLockProvider);
    await tester.pumpAndSettle();

    final snapshot = jsonDecode(
      (await db.select(db.outfitLocks).getSingle()).snapshotJson,
    ) as Map<String, dynamic>;
    expect(snapshot['weatherLabel'], '雨');
    expect((snapshot['currentTempC'] as num).toDouble(), -8.0);
    expect((snapshot['currentFeelsC'] as num).toDouble(), -10.0);

    expect(
      tester.widget<Text>(find.byKey(const Key('outfit-lock-status'))).data,
      '已锁定',
    );
    expect(find.byKey(const Key('outfit-locked-hint')), findsOneWidget);
    expect(find.byKey(const Key('outfit-feedback-locked-hint')), findsOneWidget);
    // 锁定态文案仍写明去试衣间解锁（§5-7）；天气行读当前天气（=雨）。
    expect(find.textContaining('去试衣间'), findsOneWidget);
    expect(keyText(tester, 'weather-now'), '天气 · 雨 · 3 级风');
    expect(keyText(tester, 'outfit-weather-now'), '雨 · 当前 -8℃ · 体感 -10℃');

    // 天气刷新为晴：hero 与穿搭卡天气行都跟当前天气（快照仍存旧天气，今天卡不读）。
    currentWeather = fakeWeather(code: 0);
    containerOf(tester).invalidate(weatherProvider);
    await tester.pumpAndSettle();
    expect(keyText(tester, 'weather-now'), '天气 · 晴 · 3 级风');
    expect(keyText(tester, 'outfit-weather-now'), '晴 · 当前 -8℃ · 体感 -10℃');
    expect(find.byKey(const Key('outfit-locked-hint')), findsOneWidget);
    final snapshotAfterRefresh = jsonDecode(
      (await db.select(db.outfitLocks).getSingle()).snapshotJson,
    ) as Map<String, dynamic>;
    expect(
      snapshotAfterRefresh['weatherLabel'],
      '雨',
      reason: '锁快照仍存锁定时的天气，不因刷新而改',
    );

    // 重启仍锁旧快照；天气行仍跟当前天气（晴）。
    await pumpHome(tester);
    expect(find.byKey(const Key('outfit-locked-hint')), findsOneWidget);
    expect(find.text('已锁定'), findsOneWidget);
    expect(keyText(tester, 'weather-now'), '天气 · 晴 · 3 级风');
    expect(keyText(tester, 'outfit-weather-now'), '晴 · 当前 -8℃ · 体感 -10℃');
    expect(find.textContaining('雨 · 当前'), findsNothing);

    // 解锁（试衣间概览入口；这里直接清锁并失效）→ 按当前天气重算推荐。
    await OutfitRepository(db).clearLock(now);
    containerOf(tester).invalidate(outfitLockProvider);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('outfit-lock-status')), findsNothing);
    expect(find.byKey(const Key('outfit-locked-hint')), findsNothing);
    final unlockedDeck = await containerOf(
      tester,
    ).read(outfitDeckProvider.future);
    expect(unlockedDeck, isNotEmpty, reason: '解锁后按当前天气重算推荐');
    expect(unlockedDeck.first.weatherNow?.phenomenon, '晴');
    expect(keyText(tester, 'outfit-weather-now'), '晴 · 当前 -8℃ · 体感 -10℃');
    expect(keyText(tester, 'weather-now'), '天气 · 晴 · 3 级风');
    expect(find.textContaining('雨'), findsNothing);
  });
}
