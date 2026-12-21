import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/outfit_repository.dart';
import 'package:student_overview/data/repositories/wardrobe_repository.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/outfit_service.dart';
import 'package:student_overview/domain/outfit_view.dart';
import 'package:student_overview/domain/weather_condition.dart';
import 'package:student_overview/domain/weather_digest.dart';

const _now = WeatherNow(phenomenon: '雨', tempC: -4.0, feelsC: -9.0);

OutfitRecommendation _recAt(double feels, {WeatherNow? weatherNow}) =>
    const OutfitService().recommend(
      digest: WeatherDigest(feels: feels, windScale: 3, precipProb: 20),
      wardrobe: demoWardrobe,
      shoes: demoShoes,
      weatherNow: weatherNow,
    )!;

/// R18 W3：天气现象随推荐 → OutfitView → 手动视图 / 锁定快照全链路保留。
void main() {
  group('推荐 → OutfitView 天气字段', () {
    test('recommend 带 weatherNow：视图携带现象/当前气温/体感，文案与天气卡同源', () {
      final rec = _recAt(-10, weatherNow: _now);
      expect(rec.weatherNow, same(_now));
      expect(rec.weatherNow!.phenomenon, '雨');

      final view = OutfitView.fromRecommendation(rec);
      expect(view.weatherLabel, '雨');
      expect(view.currentTempC, -4.0);
      expect(view.currentFeelsC, -9.0);
      expect(view.weatherNow!.phenomenon, '雨');
      expect(formatWeatherNow(view.weatherNow!), '雨 · 当前 -4℃ · 体感 -9℃');
    });

    test('没有 weatherNow（无现象数据）时字段为空，卡片不显示天气行', () {
      final rec = _recAt(-10);
      expect(rec.weatherNow, isNull);
      final view = OutfitView.fromRecommendation(rec);
      expect(view.weatherLabel, isNull);
      expect(view.currentTempC, isNull);
      expect(view.currentFeelsC, isNull);
      expect(view.weatherNow, isNull);
    });

    test('recommendAll 每一项都带同一个 weatherNow；不传则全为 null', () {
      final deck = const OutfitService().recommendAll(
        digest: const WeatherDigest(feels: -10, windScale: 3, precipProb: 20),
        wardrobe: demoWardrobe,
        shoes: demoShoes,
        weatherNow: _now,
      );
      expect(deck, isNotEmpty);
      expect(deck.every((r) => r.weatherNow?.phenomenon == '雨'), isTrue);

      final plain = const OutfitService().recommendAll(
        digest: const WeatherDigest(feels: -10, windScale: 3, precipProb: 20),
        wardrobe: demoWardrobe,
        shoes: demoShoes,
      );
      expect(plain.every((r) => r.weatherNow == null), isTrue);
    });
  });

  group('手动替换 / 快照 JSON 保留天气字段', () {
    test('replaceTarget 后天气现象/当前气温/体感原样保留（天气不随手动换衣消失）', () {
      final rec = _recAt(-10, weatherNow: _now);
      final view = OutfitView.fromRecommendation(rec);
      final target = view.firstInSlot(OutfitPartSlot.upperOuter)!;
      final replacement = outfitPartFromClothing(
        demoWardrobe.firstWhere((c) => c.id == 'out-light'),
        OutfitPartSlot.upperOuter,
      );
      final next = view.replaceTarget(
        targetPartId: target.id,
        replacement: replacement,
      );
      expect(next.isManual, isTrue);
      expect(next.weatherLabel, '雨');
      expect(next.currentTempC, -4.0);
      expect(next.currentFeelsC, -9.0);
      expect(formatWeatherNow(next.weatherNow!), '雨 · 当前 -4℃ · 体感 -9℃');
    });

    test('toJson/fromJson 往返保留天气字段；R17 旧快照缺字段降级为 null', () {
      final view = OutfitView.fromRecommendation(_recAt(-10, weatherNow: _now));
      final json = view.toJson();
      expect(json['weatherLabel'], '雨');
      expect(json['currentTempC'], -4.0);
      expect(json['currentFeelsC'], -9.0);

      final restored = OutfitView.fromJson(json);
      expect(restored.weatherLabel, '雨');
      expect(restored.currentTempC, -4.0);
      expect(restored.currentFeelsC, -9.0);
      expect(formatWeatherNow(restored.weatherNow!), '雨 · 当前 -4℃ · 体感 -9℃');

      final legacy = Map<String, dynamic>.from(json)
        ..remove('weatherLabel')
        ..remove('currentTempC')
        ..remove('currentFeelsC');
      final old = OutfitView.fromJson(legacy);
      expect(old.weatherLabel, isNull);
      expect(old.currentTempC, isNull);
      expect(old.currentFeelsC, isNull);
      expect(old.weatherNow, isNull);
    });
  });

  group('仓储：手动视图与锁定快照带天气字段', () {
    late AppDatabase db;
    final day = DateTime(2026, 12, 21, 20);

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      final wardrobe = WardrobeRepository(db, clock: () => day);
      for (final item in demoWardrobe) {
        await wardrobe.addClothing(item);
      }
      for (final shoe in demoShoes) {
        await wardrobe.addShoe(shoe);
      }
    });

    tearDown(() => db.close());

    test('manualView 传入 weatherNow → 视图带现象/气温/体感；不传 → 为空', () async {
      final repo = OutfitRepository(db);
      final view = OutfitView.fromRecommendation(_recAt(-10, weatherNow: _now));
      await repo.saveManualOutfit(view: view, day: day, cityName: '大连');

      final withWeather = await repo.manualView(
        day,
        digest: const WeatherDigest(feels: -10, windScale: 3, precipProb: 20),
        weatherNow: _now,
      );
      expect(withWeather, isNotNull);
      expect(withWeather!.isManual, isTrue);
      expect(withWeather.weatherLabel, '雨');
      expect(withWeather.currentTempC, -4.0);
      expect(withWeather.currentFeelsC, -9.0);
      expect(formatWeatherNow(withWeather.weatherNow!), '雨 · 当前 -4℃ · 体感 -9℃');

      final noWeather = await repo.manualView(
        day,
        digest: const WeatherDigest(feels: -10, windScale: 3, precipProb: 20),
      );
      expect(noWeather, isNotNull);
      expect(noWeather!.weatherLabel, isNull);
      expect(noWeather.weatherNow, isNull);
    });

    test('saveLock → activeLock 快照保留天气字段', () async {
      final repo = OutfitRepository(db);
      final view = OutfitView.fromRecommendation(_recAt(-10, weatherNow: _now));
      await repo.saveLock(day: day, view: view);

      final locked = await repo.activeLock(day);
      expect(locked, isNotNull);
      expect(locked!.weatherLabel, '雨');
      expect(locked.currentTempC, -4.0);
      expect(locked.currentFeelsC, -9.0);
      expect(formatWeatherNow(locked.weatherNow!), '雨 · 当前 -4℃ · 体感 -9℃');
    });
  });
}
