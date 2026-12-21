import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/data/datasources/weather/hourly_point.dart';
import 'package:student_overview/domain/weather_condition.dart';

HourlyPoint _h(
  int hour, {
  double temp = -4,
  double? feels = -12,
  int? code,
  String? condition,
}) =>
    HourlyPoint(
      localTime: DateTime(2026, 12, 21, hour),
      tempC: temp,
      feelsC: feels,
      humidityPct: 40,
      windScale: 3,
      windSpeedMs: 4,
      precipProbPct: 20,
      condition: condition,
      weatherCode: code,
    );

/// R18 W3：weather_code 映射、当前天气取点与统一文案。
void main() {
  group('weather_code 映射（WMO → 天气现象）', () {
    test('0 晴 / 1–2 多云 / 3 阴', () {
      expect(weatherCodeLabel(0), '晴');
      expect(weatherCodeLabel(1), '多云');
      expect(weatherCodeLabel(2), '多云');
      expect(weatherCodeLabel(3), '阴');
    });

    test('45,48 雾；51–57 毛毛雨；61–67 雨', () {
      expect(weatherCodeLabel(45), '雾');
      expect(weatherCodeLabel(48), '雾');
      for (final c in [51, 53, 55, 56, 57]) {
        expect(weatherCodeLabel(c), '毛毛雨', reason: 'code=$c');
      }
      for (final c in [61, 63, 65, 66, 67]) {
        expect(weatherCodeLabel(c), '雨', reason: 'code=$c');
      }
    });

    test('71–77 雪；80–82 阵雨；95–99 雷雨', () {
      for (final c in [71, 73, 75, 77]) {
        expect(weatherCodeLabel(c), '雪', reason: 'code=$c');
      }
      for (final c in [80, 81, 82]) {
        expect(weatherCodeLabel(c), '阵雨', reason: 'code=$c');
      }
      for (final c in [95, 96, 99]) {
        expect(weatherCodeLabel(c), '雷雨', reason: 'code=$c');
      }
    });

    test('不在表内 / null 不硬猜（返回 null）', () {
      expect(weatherCodeLabel(null), isNull);
      expect(weatherCodeLabel(4), isNull);
      expect(weatherCodeLabel(50), isNull);
      expect(weatherCodeLabel(60), isNull);
      expect(weatherCodeLabel(85), isNull);
      expect(weatherCodeLabel(100), isNull);
    });
  });

  group('和风 condition 文本兜底', () {
    test('常见文本归一到同一组现象词', () {
      expect(qweatherConditionLabel('晴'), '晴');
      expect(qweatherConditionLabel('多云'), '多云');
      expect(qweatherConditionLabel('少云'), '多云');
      expect(qweatherConditionLabel('阴'), '阴');
      expect(qweatherConditionLabel('雾'), '雾');
      expect(qweatherConditionLabel('毛毛雨'), '毛毛雨');
      expect(qweatherConditionLabel('小雨'), '雨');
      expect(qweatherConditionLabel('大雨'), '雨');
      expect(qweatherConditionLabel('阵雨'), '阵雨');
      expect(qweatherConditionLabel('雷阵雨'), '雷雨');
      expect(qweatherConditionLabel('小雪'), '雪');
      expect(qweatherConditionLabel('中雪'), '雪');
    });

    test('空文本返回 null；未知文本原样保留', () {
      expect(qweatherConditionLabel(null), isNull);
      expect(qweatherConditionLabel('  '), isNull);
      expect(qweatherConditionLabel('浮尘'), '浮尘');
    });

    test('weather_code 优先于 condition 文本', () {
      expect(
        weatherPhenomenonLabel(code: 0, condition: '大雨'),
        '晴',
        reason: '有 WMO 码时以 weather_code 为准',
      );
      expect(
        weatherPhenomenonLabel(code: 85, condition: '多云'),
        '多云',
        reason: '码不在表内才退回文本',
      );
      expect(weatherPhenomenonLabel(code: null, condition: '小雨'), '雨');
      expect(weatherPhenomenonLabel(code: null, condition: null), isNull);
    });
  });

  group('当前天气取点（同一天最近整点）', () {
    final now = DateTime(2026, 12, 21, 20, 10);

    test('取最近整点；精确整点命中自身；同距取较早', () {
      final hours = [
        _h(8, code: 0, temp: -6, feels: -9),
        _h(12, code: 3, temp: -4, feels: -7),
        _h(18, code: 61, temp: -2, feels: -5),
      ];
      final w = weatherNowOf(hours, now)!;
      expect(w.phenomenon, '雨');
      expect(w.tempC, -2);
      expect(w.feelsC, -5);

      final exact = weatherNowOf(hours, DateTime(2026, 12, 21, 12))!;
      expect(exact.phenomenon, '阴');

      // 15:00 距 12 点与 18 点都是 3 小时 → 取较早的 12 点（阴）。
      final tie = weatherNowOf(hours, DateTime(2026, 12, 21, 15))!;
      expect(tie.phenomenon, '阴');
    });

    test('只用同一天数据：跨天缓存不冒充"当前"', () {
      final yesterday = [
        HourlyPoint(
          localTime: DateTime(2026, 12, 20, 23),
          tempC: -6,
          feelsC: -9,
          humidityPct: 40,
          windScale: 2,
          windSpeedMs: 3,
          precipProbPct: 0,
          weatherCode: 0,
        ),
        HourlyPoint(
          localTime: DateTime(2026, 12, 20, 22),
          tempC: -5,
          feelsC: -8,
          humidityPct: 40,
          windScale: 2,
          windSpeedMs: 3,
          precipProbPct: 0,
          weatherCode: 3,
        ),
      ];
      expect(weatherNowOf(yesterday, now), isNull);

      final tomorrow = [
        HourlyPoint(
          localTime: DateTime(2026, 12, 22, 8),
          tempC: -5,
          feelsC: -8,
          humidityPct: 40,
          windScale: 2,
          windSpeedMs: 3,
          precipProbPct: 0,
          weatherCode: 0,
        ),
      ];
      expect(weatherNowOf(tomorrow, now), isNull);
    });

    test('没有天气现象数据（无 code 无文本 / 未知 code）返回 null', () {
      final noCode = [_h(18, temp: -2, feels: -5)];
      expect(weatherNowOf(noCode, now), isNull);

      final unknown = [_h(18, code: 85, temp: -2, feels: -5)];
      expect(weatherNowOf(unknown, now), isNull);

      final textOnly = [_h(18, condition: '小雨', temp: -2, feels: -5)];
      expect(weatherNowOf(textOnly, now)!.phenomenon, '雨');
    });

    test('空列表返回 null；体感缺失时仍显示现象与气温', () {
      expect(weatherNowOf(const [], now), isNull);
      final w = weatherNowOf([_h(18, code: 0, temp: -3, feels: null)], now)!;
      expect(w.phenomenon, '晴');
      expect(w.tempC, -3);
      expect(w.feelsC, isNull);
      expect(formatWeatherNow(w), '晴 · 当前 -3℃');
    });
  });

  group('统一文案 formatWeatherNow', () {
    test('现象 + 当前气温 + 体感', () {
      expect(
        formatWeatherNow(
          const WeatherNow(phenomenon: '晴', tempC: -4.4, feelsC: -11.6),
        ),
        '晴 · 当前 -4℃ · 体感 -12℃',
      );
    });

    test('体感/气温缺失时省略对应项；-0.4 不显示 -0', () {
      expect(
        formatWeatherNow(const WeatherNow(phenomenon: '阴')),
        '阴',
      );
      expect(
        formatWeatherNow(
          const WeatherNow(phenomenon: '多云', tempC: -0.4, feelsC: 0.4),
        ),
        '多云 · 当前 0℃ · 体感 0℃',
      );
      expect(formatWeatherTemp(-0.4), '0');
      expect(formatWeatherTemp(-0.6), '-1');
    });
  });
}
