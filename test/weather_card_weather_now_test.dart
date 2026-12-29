import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/datasources/weather/hourly_point.dart';
import 'package:student_overview/data/repositories/weather_repository.dart';
import 'package:student_overview/domain/weather_condition.dart';
import 'package:student_overview/domain/weather_merger.dart';
import 'package:student_overview/features/home/widgets/weather_card.dart';
import 'package:student_overview/features/home/widgets/weather_now_row.dart';
import 'package:student_overview/app/icons/unipage_icons.dart';

HourlyPoint _h(
  int hour, {
  required double temp,
  required double feels,
  int? code,
  String? condition,
  int day = 21,
}) =>
    HourlyPoint(
      localTime: DateTime(2026, 12, day, hour),
      tempC: temp,
      feelsC: feels,
      humidityPct: 40,
      windScale: 3,
      windSpeedMs: 4,
      precipProbPct: 20,
      condition: condition,
      weatherCode: code,
    );

WeatherLoadResult _result(List<HourlyPoint> hours) => WeatherLoadResult(
      status: WeatherLoadStatus.fresh,
      weather: MergedWeather(
        hours: hours,
        feelsUsed: -10.0,
        feelsRef: -10.0,
        feelsQw: -10.0,
        sourceDelta: 0,
        tempDelta: 0,
        confidence: Confidence.high,
        mode: WeatherSourceMode.singleOpenMeteo,
        notes: const [],
      ),
      age: Duration.zero,
    );

Future<void> _pump(
  WidgetTester tester,
  WeatherLoadResult result, {
  DateTime? now,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: WeatherCard(
            result: result,
            cityName: '大连',
            now: now ?? DateTime(2026, 12, 21, 18, 10),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// R28 2B：WeatherCard 改为 Mochi hero 后，`weather-now` 迁到 kicker
/// （`城市 · 天气 · 现象 · N 级风`）；大数字是当前整点气温、现象在右侧、
/// 体感在 sub。**「现象 · 当前 X℃ · 体感 Y℃」口径仍由 [weatherNowOf] +
/// [formatWeatherNow] 承载**（穿搭卡 `outfit-weather-now` 的 [WeatherNowRow] 用），
/// 因此这里同时断言该共享口径与 hero 映射，保证「当前/昨天/未知」不互相冒充。
String _kicker(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('weather-now'))).data!;

void main() {
  testWidgets('按当前整点映射 hero：kicker=城市·天气·现象·风级，大数字=当前气温，体感口径保留（雨）', (
    tester,
  ) async {
    final hours = [
      _h(10, temp: -4, feels: -12, code: 0),
      _h(14, temp: -2, feels: -6, code: 3),
      _h(18, temp: -5, feels: -9, code: 61),
    ];
    final now = DateTime(2026, 12, 21, 18, 10);
    await _pump(
      tester,
      _result(hours),
      now: now,
    );

    // 「当前现象 · 当前气温 · 体感」共享口径（穿搭卡 outfit-weather-now 用）。
    final weatherNow = weatherNowOf(hours, now);
    expect(weatherNow, isNotNull);
    expect(formatWeatherNow(weatherNow!), '雨 · 当前 -5℃ · 体感 -9℃');

    // hero：kicker 承载现象 + 风级；大数字为当前气温 -5°（不是体感均值 -10.0）。
    expect(find.byKey(const Key('weather-now')), findsOneWidget);
    expect(_kicker(tester), '大连 · 天气 · 雨 · 3 级风');
    expect(find.text('-5°'), findsOneWidget);
    expect(find.text('雨'), findsOneWidget);
    expect(find.text('体感 -10° · 气温 -5 ~ -2 ℃'), findsOneWidget);
    expect(find.text('降水 20%'), findsOneWidget);
    expect(find.text('单源'), findsOneWidget);
    expect(find.text('-10.0'), findsNothing);
    expect(find.text('℃ 体感'), findsNothing);
    expect(
      find.text('雨 · 当前 -5℃ · 体感 -9℃'),
      findsNothing,
      reason: '「现象·当前℃·体感℃」只在穿搭卡 outfit-weather-now，不在 hero 重复',
    );
  });

  testWidgets('最近整点切换现象：14 点附近显示「阴」', (tester) async {
    final hours = [
      _h(10, temp: -4, feels: -12, code: 0),
      _h(14, temp: -2, feels: -6, code: 3),
      _h(18, temp: -5, feels: -9, code: 61),
    ];
    final now = DateTime(2026, 12, 21, 14, 5);
    await _pump(
      tester,
      _result(hours),
      now: now,
    );

    expect(formatWeatherNow(weatherNowOf(hours, now)!), '阴 · 当前 -2℃ · 体感 -6℃');
    expect(_kicker(tester), '大连 · 天气 · 阴 · 3 级风');
    expect(find.text('-2°'), findsOneWidget);
    expect(find.text('阴'), findsOneWidget);
    expect(find.textContaining('雨'), findsNothing);
    expect(find.text('雨'), findsNothing);
  });

  testWidgets('无 weather_code 且无 condition 文本：hero kicker 用「天气」兜底不冒充现象；穿搭卡当前天气行不显示', (
    tester,
  ) async {
    final hours = [
      _h(10, temp: -4, feels: -12),
      _h(14, temp: -2, feels: -6),
    ];
    final now = DateTime(2026, 12, 21, 14, 5);
    await _pump(
      tester,
      _result(hours),
      now: now,
    );

    // 无现象 → weatherNowOf 为 null：穿搭卡 outfit-weather-now 因此不显示（不硬编占位）。
    expect(weatherNowOf(hours, now), isNull);
    // hero 仍渲染（weather-now 键在 kicker），但 kicker 用「天气」兜底、不冒充现象。
    expect(find.byKey(const Key('weather-now')), findsOneWidget);
    expect(_kicker(tester), '大连 · 天气 · 天气 · 3 级风');
    for (final p in const ['晴', '多云', '阴', '雾', '雨', '雪', '雷雨']) {
      expect(find.textContaining(p), findsNothing, reason: '无现象时不应出现「$p」');
    }
    expect(find.textContaining('当前'), findsNothing);
    // 缺当前气温 → 大数字退回白天体感；sub 退回气温区间。
    expect(find.text('-10°'), findsOneWidget);
    expect(find.text('体感 -10° · 气温 -4 ~ -2 ℃'), findsOneWidget);
  });

  testWidgets('未知 weather_code（85）不冒充现象；和风 condition 文本可兜底', (tester) async {
    final now = DateTime(2026, 12, 21, 14, 5);
    final unknown = [_h(14, temp: -2, feels: -6, code: 85)];
    await _pump(
      tester,
      _result(unknown),
      now: now,
    );
    expect(weatherNowOf(unknown, now), isNull);
    expect(find.byKey(const Key('weather-now')), findsOneWidget);
    expect(_kicker(tester), '大连 · 天气 · 天气 · 3 级风');
    expect(find.textContaining('晴'), findsNothing);
    expect(find.text('-10°'), findsOneWidget);
    expect(find.text('体感 -10° · 气温 -2 ~ -2 ℃'), findsOneWidget);

    final fallback = [_h(14, temp: -2, feels: -6, condition: '雷阵雨')];
    await _pump(
      tester,
      _result(fallback),
      now: now,
    );
    expect(formatWeatherNow(weatherNowOf(fallback, now)!), '雷雨 · 当前 -2℃ · 体感 -6℃');
    expect(find.byKey(const Key('weather-now')), findsOneWidget);
    expect(_kicker(tester), '大连 · 天气 · 雷雨 · 3 级风');
    expect(find.text('-2°'), findsOneWidget);
    expect(find.text('雷雨'), findsOneWidget);
  });

  testWidgets('只有昨天的数据：hero 不冒充实时天气；当前天气口径为 null', (tester) async {
    final hours = [_h(14, temp: -2, feels: -6, code: 0, day: 20)];
    final now = DateTime(2026, 12, 21, 14, 5);
    await _pump(
      tester,
      _result(hours),
      now: now,
    );
    // 昨天数据不冒充当前天气：weatherNowOf 为 null（穿搭卡不显示）；
    // hero 的 kicker 也不写「晴」（不写当前现象/当前气温）。
    expect(weatherNowOf(hours, now), isNull);
    expect(find.byKey(const Key('weather-now')), findsOneWidget);
    expect(_kicker(tester), '大连 · 天气 · 天气 · 3 级风');
    expect(find.textContaining('晴'), findsNothing);
    expect(find.textContaining('当前'), findsNothing);
    expect(find.text('-2°'), findsNothing, reason: '不把昨天的当前气温当今天');
    expect(find.text('-10°'), findsOneWidget, reason: '大数字退回白天体感聚合');
    expect(find.text('体感 -10° · 气温 -2 ~ -2 ℃'), findsOneWidget);
  });

  test('现象图标映射稳定（晴/多云/阴/雾/雨/雪/雷雨/未知）', () {
    expect(WeatherNowRow.iconFor('晴'), UnipageIcons.sun);
    expect(WeatherNowRow.iconFor('多云'), UnipageIcons.partlyCloudy);
    expect(WeatherNowRow.iconFor('阴'), UnipageIcons.cloudy);
    expect(WeatherNowRow.iconFor('雾'), UnipageIcons.fog);
    expect(WeatherNowRow.iconFor('毛毛雨'), UnipageIcons.rain);
    expect(WeatherNowRow.iconFor('雨'), UnipageIcons.rain);
    expect(WeatherNowRow.iconFor('阵雨'), UnipageIcons.rain);
    expect(WeatherNowRow.iconFor('雪'), UnipageIcons.snow);
    expect(WeatherNowRow.iconFor('雷雨'), UnipageIcons.thunder);
    expect(WeatherNowRow.iconFor('浮尘'), UnipageIcons.cloudy);
  });
}
