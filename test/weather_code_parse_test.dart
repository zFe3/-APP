import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:student_overview/data/datasources/weather/hourly_point.dart';
import 'package:student_overview/data/datasources/weather/open_meteo_mapper.dart';
import 'package:student_overview/data/datasources/weather/weather_clients.dart';
import 'package:student_overview/domain/weather_condition.dart';
import 'package:student_overview/domain/weather_merger.dart';

/// R18 W3：weather_code 取数 / 解析 / 缓存 JSON / 双源合并透传。
void main() {
  group('Open-Meteo weather_code 取数与解析', () {
    test('请求 hourly 带上 weather_code；解析成 weatherCode', () async {
      Uri? captured;
      final client = MockClient((req) async {
        captured = req.url;
        return http.Response(
          jsonEncode({
            'hourly': {
              'time': ['2026-12-21T10:00', '2026-12-21T14:00', '2026-12-21T18:00'],
              'temperature_2m': [-4.0, -2.0, -5.0],
              'apparent_temperature': [-10.0, -7.0, -11.0],
              'wind_speed_10m': [4.0, 3.0, 5.0],
              'relative_humidity_2m': [40, 45, 50],
              'precipitation_probability': [10, 60, 20],
              'weather_code': [0, 61, 3],
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final hours =
          await OpenMeteoClient(client: client).fetchHourly(latitude: 38.95, longitude: 121.58);

      expect(captured!.queryParameters['hourly'], contains('weather_code'));
      expect(hours.map((h) => h.weatherCode), [0, 61, 3]);
      expect(weatherPhenomenonLabel(code: hours[0].weatherCode), '晴');
      expect(weatherPhenomenonLabel(code: hours[1].weatherCode), '雨');
      expect(weatherPhenomenonLabel(code: hours[2].weatherCode), '阴');
    });

    test('响应缺 weather_code（旧接口/异常）时 weatherCode 为 null，不崩', () {
      const mapper = OpenMeteoMapper();
      final hours = mapper.parse({
        'hourly': {
          'time': ['2026-12-21T10:00'],
          'temperature_2m': [-4.0],
          'apparent_temperature': [-10.0],
          'wind_speed_10m': [4.0],
          'relative_humidity_2m': [40],
          'precipitation_probability': [10],
        },
      });
      expect(hours, hasLength(1));
      expect(hours.single.weatherCode, isNull);
      expect(hours.single.tempC, -4.0);
    });
  });

  group('HourlyPoint 缓存 JSON', () {
    test('weatherCode 写入 wc 并可往返；旧缓存无 wc 降级为 null', () {
      final p = HourlyPoint(
        localTime: DateTime(2026, 12, 21, 18),
        tempC: -5,
        feelsC: -11,
        humidityPct: 45,
        windScale: 4,
        windSpeedMs: 6,
        precipProbPct: 70,
        condition: '小雨',
        weatherCode: 61,
      );
      final json = p.toJson();
      expect(json['wc'], 61);
      final back = HourlyPoint.fromJson(json);
      expect(back.weatherCode, 61);
      expect(back.condition, '小雨');
      expect(back.tempC, -5);
      expect(back.feelsC, -11);

      // R17 及更早写入的缓存没有 wc 字段。
      final legacy = Map<String, dynamic>.from(json)..remove('wc');
      expect(HourlyPoint.fromJson(legacy).weatherCode, isNull);
      expect(HourlyPoint.fromJson(legacy).condition, '小雨');
    });
  });

  group('双源合并透传天气现象', () {
    HourlyPoint ref(int hour, int code) => HourlyPoint(
          localTime: DateTime(2026, 12, 21, hour),
          tempC: -4,
          feelsC: -10,
          humidityPct: 40,
          windScale: 3,
          windSpeedMs: 4,
          precipProbPct: 10,
          weatherCode: code,
        );
    HourlyPoint qw(int hour, String text, {double temp = -4.1}) => HourlyPoint(
          localTime: DateTime(2026, 12, 21, hour),
          tempC: temp,
          feelsC: -9.8,
          humidityPct: 42,
          windScale: 3,
          windSpeedMs: 4,
          precipProbPct: 20,
          condition: text,
        );

    test('可比时：WMO 码优先参考源，和风文本保留兜底', () {
      final m = const WeatherMerger().merge(
        ref: [ref(10, 0), ref(14, 61)],
        qw: [qw(10, '晴'), qw(14, '小雨')],
      );
      expect(m.hours, hasLength(2));
      expect(m.hours[0].weatherCode, 0);
      expect(m.hours[0].condition, '晴');
      expect(m.hours[1].weatherCode, 61);
      expect(m.hours[1].condition, '小雨');
      expect(weatherPhenomenonLabel(
        code: m.hours[1].weatherCode,
        condition: m.hours[1].condition,
      ), '雨');
      // 原有合并公式不变：体感取均值、降水取较大者。
      expect(m.hours[0].feelsC, closeTo(-9.9, 0.01));
      expect(m.hours[0].precipProbPct, 20);
    });

    test('不可比回退和风时仍带参考源 WMO 码；只有和风时用文本', () {
      final fallback = const WeatherMerger().merge(
        ref: [ref(10, 3)],
        qw: [qw(10, '阴', temp: 5)],
      );
      expect(fallback.hours.single.tempC, 5);
      expect(fallback.hours.single.weatherCode, 3, reason: '回退的是和风数据，但天气码从参考源带过来');
      expect(fallback.hours.single.condition, '阴');

      final qwOnly = const WeatherMerger().merge(
        ref: const [],
        qw: [qw(10, '雷阵雨')],
      );
      expect(qwOnly.mode.name, 'singleQWeather');
      expect(qwOnly.hours.single.weatherCode, isNull);
      expect(
        weatherPhenomenonLabel(
          code: qwOnly.hours.single.weatherCode,
          condition: qwOnly.hours.single.condition,
        ),
        '雷雨',
      );
    });

    test('单源参考源：weather_code 原样保留', () {
      final m = const WeatherMerger().merge(ref: [ref(10, 45), ref(14, 0)]);
      expect(m.hours.map((h) => h.weatherCode), [45, 0]);
      expect(weatherPhenomenonLabel(code: m.hours.first.weatherCode), '雾');
    });
  });
}
