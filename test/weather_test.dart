import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/datasources/weather/hourly_point.dart';
import 'package:student_overview/data/datasources/weather/open_meteo_mapper.dart';
import 'package:student_overview/data/datasources/weather/qweather_mapper.dart';
import 'package:student_overview/data/datasources/weather/weather_clients.dart';
import 'package:student_overview/data/datasources/weather/weather_exception.dart';
import 'package:student_overview/domain/weather_merger.dart';

/// 和风 v1 真实返回形状（取自官方文档示例结构）
final _qweatherJson = <String, dynamic>{
  'hours': [
    {
      'forecastTime': '2026-12-07T10:00+08:00',
      'condition': {'text': '晴', 'code': '100'},
      'temperature': {'value': -4.5, 'unit': '°C'},
      'feelsLike': {'value': -11.5, 'unit': '°C'},
      'humidity': 0.42,
      'wind': {
        'direction': {'degree': 300, 'compass': 'nw'},
        'speed': {'value': 7.8, 'unit': 'm/s'},
        'scale': 4,
      },
      'windGust': {'value': 12.0, 'unit': 'm/s'},
      'precipitation': {
        'amount': {'value': 0.0},
        'probability': 0.31,
        'type': 'none',
      },
    },
    {
      'forecastTime': '2026-12-07T14:00+08:00',
      'condition': {'text': '多云', 'code': '101'},
      'temperature': {'value': -2.0, 'unit': '°C'},
      'feelsLike': {'value': -6.0, 'unit': '°C'},
      'humidity': 0.5,
      'wind': {
        'speed': {'value': 3.2, 'unit': 'm/s'},
        'scale': 2,
      },
      'precipitation': {'probability': 0.0, 'type': 'none'},
    },
  ],
};

final _openMeteoJson = <String, dynamic>{
  'hourly': {
    'time': ['2026-12-07T10:00', '2026-12-07T14:00'],
    'temperature_2m': [-4.3, -2.1],
    'apparent_temperature': [-12.0, -6.4],
    'wind_speed_10m': [7.6, 3.1],
    'relative_humidity_2m': [41, 52],
    'precipitation_probability': [30, 0],
  },
};

void main() {
  group('和风解析', () {
    const mapper = QWeatherMapper();

    test('{value,unit} 对象能解包，0–1 小数能转百分数', () {
      final hours = mapper.parseHours(_qweatherJson);
      expect(hours, hasLength(2));

      final h = hours.first;
      expect(h.tempC, -4.5);
      expect(h.feelsC, -11.5);
      expect(h.humidityPct, closeTo(42, 1e-9), reason: '0.42 → 42%');
      expect(h.precipProbPct, closeTo(31, 1e-9), reason: '0.31 → 31%');
      expect(h.windScale, 4);
      expect(h.windSpeedMs, 7.8);
      expect(h.condition, '晴');
      expect(h.key, '2026-12-07T10');
    });

    test('缺少 hours 字段时抛类型化异常', () {
      expect(() => mapper.parseHours({'code': '401'}),
          throwsA(isA<WeatherParseException>()));
    });
  });

  group('Open-Meteo 解析', () {
    const mapper = OpenMeteoMapper();

    test('数组按下标对齐，null 不崩', () {
      final hours = mapper.parse(_openMeteoJson);
      expect(hours, hasLength(2));
      expect(hours.first.tempC, -4.3);
      expect(hours.first.feelsC, -12.0);
      expect(hours.first.humidityPct, 41);
      expect(hours.last.precipProbPct, 0);
    });

    test('m/s 换算蒲福风级，与和风口径一致', () {
      expect(OpenMeteoMapper.beaufort(7.6), 4);
      expect(OpenMeteoMapper.beaufort(3.1), 2);
      expect(OpenMeteoMapper.beaufort(0.1), 0);
      expect(OpenMeteoMapper.beaufort(30), 11);
    });
  });

  group('请求构造（防回归）', () {
    test('Open-Meteo 必须带 wind_speed_unit=ms', () async {
      Uri? captured;
      final client = MockClient((req) async {
        captured = req.url;
        return http.Response(jsonEncode(_openMeteoJson), 200,
            headers: {'content-type': 'application/json'});
      });

      await OpenMeteoClient(client: client)
          .fetchHourly(latitude: 38.951, longitude: 121.581);

      expect(captured!.queryParameters['wind_speed_unit'], 'ms',
          reason: '漏掉这个参数会让风速差 3.6 倍，体感对比全是噪声');
      expect(captured!.queryParameters['latitude'], '38.95',
          reason: '坐标只保留两位小数');
      expect(captured!.queryParameters['hourly'], contains('apparent_temperature'));
    });

    test('和风请求带 key 头、专属 Host、两位小数坐标', () async {
      http.Request? captured;
      final client = MockClient((req) async {
        captured = req;
        // 必须声明 charset=utf-8：http.Response 默认按 latin1 编码 body，
        // 中文会直接抛 "Contains invalid characters"
        return http.Response(jsonEncode(_qweatherJson), 200, headers: {
          'content-type': 'application/json; charset=utf-8',
        });
      });

      await QWeatherClient(
        credentials: const WeatherCredentials(
            host: 'https://abc123.qweatherapi.com/', apiKey: 'test-key'),
        client: client,
      ).fetchHourly(latitude: 38.951, longitude: 121.581);

      expect(captured!.headers['X-QW-Api-Key'], 'test-key');
      expect(captured!.url.host, 'abc123.qweatherapi.com',
          reason: '协议头与尾斜杠都应被清掉');
      expect(captured!.url.path, '/weather/v1/hourly/38.95/121.58');
      expect(captured!.url.queryParameters['localTime'], 'true');
    });

    test('403 映射成凭据错误，错误文案不暴露内部细节', () async {
      final client = MockClient((req) async => http.Response('', 403));
      try {
        await QWeatherClient(
          credentials:
              const WeatherCredentials(host: 'x.qweatherapi.com', apiKey: 'k'),
          client: client,
        ).fetchHourly(latitude: 38.95, longitude: 121.58);
        fail('应当抛异常');
      } on WeatherException catch (e) {
        expect(e.statusCode, 403);
        expect(e.userMessage, contains('凭据'));
        expect(e.userMessage, isNot(contains('403')));
      }
    });
  });

  group('双源合并', () {
    const merger = WeatherMerger();

    List<HourlyPoint> points({
      required List<double> temps,
      required List<double> feels,
      int startHour = 8,
    }) =>
        [
          for (var i = 0; i < temps.length; i++)
            HourlyPoint(
              localTime: DateTime(2026, 12, 7, startHour + i),
              tempC: temps[i],
              feelsC: feels[i],
              humidityPct: 40,
              windScale: 3,
              windSpeedMs: 4,
              precipProbPct: 0,
            ),
        ];

    test('气温接近时取均值，置信度高', () {
      final m = merger.merge(
        ref: points(temps: [-4.3, -4.1], feels: [-12.0, -11.8]),
        qw: points(temps: [-4.5, -4.2], feels: [-11.5, -11.6]),
      );
      expect(m.tempDelta, lessThanOrEqualTo(0.5));
      expect(m.confidence, Confidence.high);
      expect(m.feelsUsed, closeTo((-11.9 + -11.55) / 2, 0.01));
      expect(m.notes.join(), contains('取均值'));
    });

    test('气温差超过闸门时不取均值，回退和风并降置信度', () {
      final m = merger.merge(
        ref: points(temps: [-4.3, -4.1], feels: [-12.0, -11.8]),
        qw: points(temps: [1.5, 1.7], feels: [-11.5, -11.6]),
      );
      expect(m.tempDelta, greaterThan(0.5));
      expect(m.confidence, Confidence.low);
      expect(m.feelsUsed, closeTo(-11.55, 0.01), reason: '回退到和风均值');
      expect(m.notes.join(), contains('回退'));
    });

    test('参考源缺失、只有和风时降级为单源并标低置信度', () {
      final m = merger.merge(
        ref: const [],
        qw: points(temps: [-4.5], feels: [-11.5]),
      );
      expect(m.mode, WeatherSourceMode.singleQWeather);
      expect(m.confidence, Confidence.low);
      expect(m.feelsQw, closeTo(-11.5, 0.01));
      expect(m.feelsRef, isNull);
    });

    test('体感分歧 ≥2℃ 时提示多带一件', () {
      final m = merger.merge(
        ref: points(temps: [-4.3], feels: [-14.0]),
        qw: points(temps: [-4.5], feels: [-11.0]),
      );
      expect(m.sourceDelta, greaterThanOrEqualTo(2.0));
      expect(m.notes.join(), contains('多带一件'));
    });

    test('逐小时取降水概率较大者，避免低估', () {
      final m = merger.merge(
        ref: [
          HourlyPoint(
            localTime: DateTime(2026, 12, 7, 10),
            tempC: -4.3,
            feelsC: -12,
            humidityPct: 40,
            windScale: 3,
            windSpeedMs: 4,
            precipProbPct: 70,
          ),
        ],
        qw: [
          HourlyPoint(
            localTime: DateTime(2026, 12, 7, 10),
            tempC: -4.5,
            feelsC: -11.5,
            humidityPct: 45,
            windScale: 3,
            windSpeedMs: 4,
            precipProbPct: 30,
          ),
        ],
      );
      expect(m.hours.single.precipProbPct, 70);
    });

    test('白天窗口 08–18 之外的样本不参与均值', () {
      HourlyPoint p(int hour, double feels) => HourlyPoint(
            localTime: DateTime(2026, 12, 7, hour),
            tempC: -4,
            feelsC: feels,
            humidityPct: 40,
            windScale: 3,
            windSpeedMs: 4,
            precipProbPct: 0,
          );

      final m = merger.merge(
        ref: [p(10, -10), p(23, -30)],
        qw: [p(10, -10), p(23, -30)],
      );
      expect(m.feelsUsed, closeTo(-10, 0.01), reason: '23 点不在 08–18 窗口内');
    });
  });
}
