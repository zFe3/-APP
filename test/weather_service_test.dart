import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/datasources/weather/weather_clients.dart';
import 'package:student_overview/data/datasources/weather/weather_exception.dart';
import 'package:student_overview/data/weather_service.dart';

/// 两源同一时段、气温差 0.1℃，应判为可比
final _refJson = <String, dynamic>{
  'hourly': {
    'time': ['2026-12-07T10:00', '2026-12-07T11:00', '2026-12-07T12:00'],
    'temperature_2m': [0.0, 0.1, 0.2],
    'apparent_temperature': [-5.0, -5.1, -5.2],
    'wind_speed_10m': [3.0, 3.1, 3.2],
    'relative_humidity_2m': [40, 41, 42],
    'precipitation_probability': [10, 10, 10],
  },
};

final _qwJson = <String, dynamic>{
  'hours': [
    for (var i = 0; i < 3; i++)
      {
        'forecastTime': '2026-12-07T1${i + 0}:00+08:00',
        'condition': {'text': '晴', 'code': '100'},
        'temperature': {'value': 0.1 + i * 0.1, 'unit': '°C'},
        'feelsLike': {'value': -4.9 - i * 0.1, 'unit': '°C'},
        'humidity': 0.4,
        'wind': {
          'speed': {'value': 3.0, 'unit': 'm/s'},
          'scale': 2,
        },
        'precipitation': {'probability': 0.1, 'type': 'none'},
      },
  ],
};

MockClient _ok(Map<String, dynamic> json) => MockClient((_) async =>
    http.Response(jsonEncode(json), 200,
        headers: {'content-type': 'application/json; charset=utf-8'}));

MockClient _fail(int code) => MockClient((_) async => http.Response('', code));

WeatherService _service(http.Client reference) => WeatherService(
      reference: OpenMeteoClient(client: reference),
    );

QWeatherClient _qw(http.Client client) => QWeatherClient(
      credentials: const WeatherCredentials(
          host: 'abc.qweatherapi.com', apiKey: 'k'),
      client: client,
    );

void main() {
  group('和风是可选增强', () {
    test('不配和风时单源运行，并明确提示精度可能降低', () async {
      final w = await _service(_ok(_refJson)).load(
        latitude: 38.95,
        longitude: 121.58,
        qweather: null,
      );

      expect(w.mode, WeatherSourceMode.singleOpenMeteo);
      expect(w.isDualSource, isFalse);
      expect(w.feelsQw, isNull);
      expect(w.notes.join(), contains('未配置和风天气'));
      expect(w.notes.join(), contains('气温精度可能降低'));
    });

    test('和风配了但报 403，不抛异常，降级为单源并如实告知', () async {
      final w = await _service(_ok(_refJson)).load(
        latitude: 38.95,
        longitude: 121.58,
        qweather: _qw(_fail(403)),
      );

      expect(w.mode, WeatherSourceMode.singleOpenMeteo);
      expect(w.feelsQw, isNull);
      // 故障文案要能区分"没配"和"配了但失败"
      expect(w.notes.join(), contains('不可用'));
      expect(w.notes.join(), contains('精度可能降低'));
      expect(w.feelsUsed, closeTo(-5.1, 0.01), reason: '应仍能用单源算出结果');
    });

    test('两源都可用时走双源，置信度高', () async {
      final w = await _service(_ok(_refJson)).load(
        latitude: 38.95,
        longitude: 121.58,
        qweather: _qw(_ok(_qwJson)),
      );

      expect(w.mode, WeatherSourceMode.dual);
      expect(w.confidence, Confidence.high);
      expect(w.feelsRef, isNotNull);
      expect(w.feelsQw, isNotNull);
      // 两源均值：ref -5.1 / qw -5.0 → -5.05
      expect(w.feelsUsed, closeTo(-5.05, 0.01));
    });

    test('参考源挂掉但配了和风时，用和风兜底', () async {
      final w = await _service(_fail(500)).load(
        latitude: 38.95,
        longitude: 121.58,
        qweather: _qw(_ok(_qwJson)),
      );

      expect(w.mode, WeatherSourceMode.singleQWeather);
      expect(w.feelsRef, isNull);
      expect(w.feelsQw, isNotNull);
      expect(w.notes.join(), contains('精度可能降低'));
    });

    test('两源都挂才抛异常', () async {
      await expectLater(
        _service(_fail(500)).load(
          latitude: 38.95,
          longitude: 121.58,
          qweather: _qw(_fail(503)),
        ),
        throwsA(isA<WeatherException>()),
      );
    });
  });

  group('精度提示开关', () {
    test('单源要提示，双源不提示', () async {
      final single = await _service(_ok(_refJson))
          .load(latitude: 38.95, longitude: 121.58);
      final dual = await _service(_ok(_refJson))
          .load(latitude: 38.95, longitude: 121.58, qweather: _qw(_ok(_qwJson)));

      expect(needsAccuracyNotice(single), isTrue);
      expect(needsAccuracyNotice(dual), isFalse);
    });
  });
}
