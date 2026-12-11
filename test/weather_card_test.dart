import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/datasources/weather/hourly_point.dart';
import 'package:student_overview/data/repositories/weather_repository.dart';
import 'package:student_overview/domain/weather_merger.dart';
import 'package:student_overview/features/home/widgets/weather_card.dart';

HourlyPoint _hourAt(int h, {int wind = 4, double pop = 20}) => HourlyPoint(
      localTime: DateTime(2026, 12, 7, h),
      tempC: -4.0,
      feelsC: -12.0,
      humidityPct: 41,
      windScale: wind,
      windSpeedMs: 7.4,
      precipProbPct: pop,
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

Future<void> _pump(WidgetTester tester, WeatherLoadResult result) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: WeatherCard(
            result: result,
            cityName: '大连·凌水',
            onRetry: () {},
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('fresh：展示体感、双源标记，无角标', (tester) async {
    await _pump(
      tester,
      WeatherLoadResult(
        status: WeatherLoadStatus.fresh,
        weather: _weather(),
        age: Duration.zero,
      ),
    );

    expect(find.text('大连·凌水'), findsOneWidget);
    expect(find.text('-12.0'), findsOneWidget);
    expect(find.text('℃ 体感'), findsOneWidget);
    expect(find.text('双源校验'), findsOneWidget);
    expect(find.text('4 级风'), findsOneWidget);
    expect(find.text('降水 20%'), findsOneWidget);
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

    expect(find.text('6 级风'), findsOneWidget);
    expect(find.text('降水 65%'), findsOneWidget);
    expect(find.text('2 级风'), findsNothing,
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
