import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/datasources/weather/hourly_point.dart';
import 'package:student_overview/data/repositories/weather_repository.dart';
import 'package:student_overview/domain/weather_merger.dart';
import 'package:student_overview/features/home/widgets/weather_card.dart';

/// R28 2B：WeatherCard 改为 Mochi hero——
/// - kicker（`weather-now`）：`城市 · 天气 · 现象 · N 级风`；
/// - 大数字：当前整点气温（缺当前现象/气温时退回白天体感）；
/// - sub：`体感 …` + 早/午/晚分时段（缺时段退回 `气温 x ~ y ℃`）；
/// - footer：缓存角标 / 降水 / 单双源 / 提示 / 刷新。
///
/// 夹具固定「当前」= 2026-12-07 14:00 且逐时带 WMO code 61（雨），
/// 让当前整点命中 —— 大数字断言的是**当前气温**（-5°）而不是体感 -12.0。
HourlyPoint _hourAt(int h, {int wind = 4, double pop = 20}) => HourlyPoint(
      localTime: DateTime(2026, 12, 7, h),
      tempC: -5.0,
      feelsC: -12.0,
      humidityPct: 41,
      windScale: wind,
      windSpeedMs: 7.4,
      precipProbPct: pop,
      weatherCode: 61,
      condition: '雨',
    );

HourlyPoint _hour(int h) => _hourAt(h);

MergedWeather _weather({
  WeatherSourceMode mode = WeatherSourceMode.dual,
  String firstNote = '',
  List<HourlyPoint>? hours,
}) =>
    MergedWeather(
      hours: hours ?? [_hour(10), _hour(14)],
      feelsUsed: -12.0,
      feelsRef: -11.0,
      feelsQw: -13.0,
      sourceDelta: 2.0,
      tempDelta: 0.4,
      confidence: Confidence.high,
      mode: mode,
      notes: firstNote.isEmpty ? const [] : [firstNote],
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
            cityName: '大连·凌水',
            onRetry: () {},
            now: now ?? DateTime(2026, 12, 7, 14),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('fresh：kicker=城市·天气·现象·风级，大数字为当前气温，体感/双源/降水，无角标', (
    tester,
  ) async {
    await _pump(
      tester,
      WeatherLoadResult(
        status: WeatherLoadStatus.fresh,
        weather: _weather(),
        age: Duration.zero,
      ),
    );

    // 城市名/现象/风级都在 kicker（weather-now 键保留）。
    expect(find.byKey(const Key('weather-now')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('weather-now'))).data,
      '大连·凌水 · 天气 · 雨 · 4 级风',
    );
    expect(find.textContaining('大连·凌水'), findsOneWidget);
    expect(find.textContaining('4 级风'), findsOneWidget);
    // 大数字是当前整点气温 -5°（不是旧布局的体感 -12.0 /「℃ 体感」）。
    expect(find.text('-5°'), findsOneWidget);
    expect(find.text('-12.0'), findsNothing);
    expect(find.text('℃ 体感'), findsNothing);
    // 现象在大数字右侧；体感在 sub；降水在 footer 徽标。
    expect(find.text('雨'), findsOneWidget);
    expect(find.text('体感 -12° · 气温 -5 ~ -5 ℃'), findsOneWidget);
    expect(find.text('降水 20%'), findsOneWidget);
    expect(find.text('双源校验'), findsOneWidget);
    // fresh 不加角标
    expect(find.textContaining('缓存'), findsNothing);
  });

  testWidgets('cachedFresh：角标说明缓存时效', (tester) async {
    await _pump(
      tester,
      WeatherLoadResult(
        status: WeatherLoadStatus.cachedFresh,
        weather: _weather(),
        age: const Duration(minutes: 30),
      ),
    );

    expect(find.textContaining('缓存'), findsOneWidget);
    expect(find.textContaining('30 分钟'), findsOneWidget);
  });

  testWidgets('风级与降水取白天峰值，而不是首小时', (tester) async {
    await _pump(
      tester,
      WeatherLoadResult(
        status: WeatherLoadStatus.fresh,
        weather: _weather(hours: [
          _hourAt(4, wind: 2, pop: 0), // 窗口外，不参与
          _hourAt(10, wind: 3, pop: 10),
          _hourAt(15, wind: 6, pop: 65),
        ]),
      ),
    );

    // 风级在 kicker（取白天峰值 6 级，不是凌晨 4 点的 2 级）；降水在 footer 徽标。
    expect(
      tester.widget<Text>(find.byKey(const Key('weather-now'))).data,
      '大连·凌水 · 天气 · 雨 · 6 级风',
    );
    expect(find.textContaining('6 级风'), findsOneWidget);
    expect(find.text('降水 65%'), findsOneWidget);
    expect(find.textContaining('2 级风'), findsNothing,
        reason: '凌晨的风不该代表白天');
  });

  testWidgets('cachedFresh 且不足 2 分钟时不打扰用户', (tester) async {
    await _pump(
      tester,
      WeatherLoadResult(
        status: WeatherLoadStatus.cachedFresh,
        weather: _weather(),
        age: const Duration(seconds: 20),
      ),
    );

    // 冷启动时缓存往往只有几十秒，弹"缓存 · 0 分钟前"纯属噪音
    expect(find.textContaining('缓存'), findsNothing);
  });

  testWidgets('cachedStale：角标 + 原因同时可见', (tester) async {
    await _pump(
      tester,
      WeatherLoadResult(
        status: WeatherLoadStatus.cachedStale,
        weather: _weather(),
        age: const Duration(hours: 8),
        userMessage: '网络不稳定，稍后重试，显示 8 小时前的数据',
      ),
    );

    expect(find.textContaining('较旧'), findsOneWidget);
    expect(find.textContaining('8 小时'), findsWidgets);
    expect(find.textContaining('网络'), findsOneWidget);
    // 有数据 + 非 fresh → 给刷新入口
    expect(find.text('刷新'), findsOneWidget);
  });

  testWidgets('quotaExhausted：无数据时给空态而不是报错', (tester) async {
    await _pump(
      tester,
      const WeatherLoadResult(
        status: WeatherLoadStatus.quotaExhausted,
        userMessage: '今日天气查询次数已用完，明天自动恢复',
      ),
    );

    expect(find.text('今日查询次数已用完'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
  });

  testWidgets('failed：给出失败原因与重试', (tester) async {
    await _pump(
      tester,
      const WeatherLoadResult(
        status: WeatherLoadStatus.failed,
        userMessage: '网络不稳定，稍后重试',
      ),
    );

    expect(find.text('天气获取失败'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
  });

  testWidgets('单源模式显示「单源」而不是「双源校验」', (tester) async {
    await _pump(
      tester,
      WeatherLoadResult(
        status: WeatherLoadStatus.fresh,
        weather: _weather(
          mode: WeatherSourceMode.singleOpenMeteo,
          firstNote: '未配置和风天气：当前只用一个数据源，气温精度可能降低',
        ),
        accuracyReduced: true,
        // 真实流程里 repository 会把 notes.first 塞进 userMessage
        userMessage: '未配置和风天气：当前只用一个数据源，气温精度可能降低',
      ),
    );

    expect(find.text('单源'), findsOneWidget);
    expect(find.text('双源校验'), findsNothing);
    expect(find.textContaining('精度可能降低'), findsOneWidget);
  });
}
