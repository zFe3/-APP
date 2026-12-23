import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/datasources/weather/hourly_point.dart';
import 'package:student_overview/data/repositories/weather_repository.dart';
import 'package:student_overview/domain/weather_merger.dart';
import 'package:student_overview/features/home/widgets/weather_card.dart';
import 'package:student_overview/features/home/widgets/weather_now_row.dart';
import 'package:student_overview/app/icons/phosphor_icons.dart';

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

/// R18 W3：天气卡上的当前天气现象行（与穿搭卡共用）。
void main() {
  testWidgets('按当前整点显示天气现象 + 当前气温/体感（雨）', (tester) async {
    await _pump(
      tester,
      _result([
        _h(10, temp: -4, feels: -12, code: 0),
        _h(14, temp: -2, feels: -6, code: 3),
        _h(18, temp: -5, feels: -9, code: 61),
      ]),
      now: DateTime(2026, 12, 21, 18, 10),
    );

    expect(find.byKey(const Key('weather-now')), findsOneWidget);
    expect(find.text('雨 · 当前 -5℃ · 体感 -9℃'), findsOneWidget);
    // 原有天气卡口径保持：体感大数字仍是白天均值，不因新增行改变。
    expect(find.text('-10.0'), findsOneWidget);
    expect(find.text('℃ 体感'), findsOneWidget);
  });

  testWidgets('最近整点切换现象：14 点附近显示「阴」', (tester) async {
    await _pump(
      tester,
      _result([
        _h(10, temp: -4, feels: -12, code: 0),
        _h(14, temp: -2, feels: -6, code: 3),
        _h(18, temp: -5, feels: -9, code: 61),
      ]),
      now: DateTime(2026, 12, 21, 14, 5),
    );

    expect(find.text('阴 · 当前 -2℃ · 体感 -6℃'), findsOneWidget);
    expect(find.textContaining('雨 · 当前'), findsNothing);
  });

  testWidgets('无 weather_code 且无 condition 文本：不显示天气现象行', (tester) async {
    await _pump(
      tester,
      _result([
        _h(10, temp: -4, feels: -12),
        _h(14, temp: -2, feels: -6),
      ]),
      now: DateTime(2026, 12, 21, 14, 5),
    );

    expect(find.byKey(const Key('weather-now')), findsNothing);
    expect(find.textContaining('晴'), findsNothing);
    expect(find.textContaining('多云'), findsNothing);
    // 旧断言仍成立。
    expect(find.text('-10.0'), findsOneWidget);
  });

  testWidgets('未知 weather_code（85）不显示；和风 condition 文本可兜底', (tester) async {
    await _pump(
      tester,
      _result([_h(14, temp: -2, feels: -6, code: 85)]),
      now: DateTime(2026, 12, 21, 14, 5),
    );
    expect(find.byKey(const Key('weather-now')), findsNothing);

    await _pump(
      tester,
      _result([_h(14, temp: -2, feels: -6, condition: '雷阵雨')]),
      now: DateTime(2026, 12, 21, 14, 5),
    );
    expect(find.byKey(const Key('weather-now')), findsOneWidget);
    expect(find.text('雷雨 · 当前 -2℃ · 体感 -6℃'), findsOneWidget);
  });

  testWidgets('只有昨天的数据：不冒充实时天气', (tester) async {
    await _pump(
      tester,
      _result([_h(14, temp: -2, feels: -6, code: 0, day: 20)]),
      now: DateTime(2026, 12, 21, 14, 5),
    );
    expect(find.byKey(const Key('weather-now')), findsNothing);
  });

  test('现象图标映射稳定（晴/多云/阴/雾/雨/雪/雷雨/未知）', () {
    expect(WeatherNowRow.iconFor('晴'), PhosphorRegular.sun);
    expect(WeatherNowRow.iconFor('多云'), PhosphorRegular.cloudSun);
    expect(WeatherNowRow.iconFor('阴'), PhosphorRegular.cloud);
    expect(WeatherNowRow.iconFor('雾'), PhosphorRegular.cloudFog);
    expect(WeatherNowRow.iconFor('毛毛雨'), PhosphorRegular.cloudRain);
    expect(WeatherNowRow.iconFor('雨'), PhosphorRegular.cloudRain);
    expect(WeatherNowRow.iconFor('阵雨'), PhosphorRegular.cloudRain);
    expect(WeatherNowRow.iconFor('雪'), PhosphorRegular.cloudSnow);
    expect(WeatherNowRow.iconFor('雷雨'), PhosphorRegular.cloudLightning);
    expect(WeatherNowRow.iconFor('浮尘'), PhosphorRegular.cloud);
  });
}
