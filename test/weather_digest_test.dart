import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/data/datasources/weather/hourly_point.dart';
import 'package:student_overview/domain/weather_digest.dart';

HourlyPoint _h(int hour, {int wind = 2, double pop = 0, double temp = 0}) =>
    HourlyPoint(
      localTime: DateTime(2026, 12, 7, hour),
      tempC: temp,
      feelsC: temp,
      humidityPct: 40,
      windScale: wind,
      windSpeedMs: 3,
      precipProbPct: pop,
    );

void main() {
  group('白天聚合', () {
    test('风与降水取 08–18 窗口内的峰值', () {
      final d = WeatherDigest.ofHours(-10, [
        _h(3, wind: 1, pop: 0), // 窗口外
        _h(9, wind: 3, pop: 10),
        _h(15, wind: 6, pop: 65),
        _h(21, wind: 8, pop: 100), // 窗口外
      ]);

      expect(d.windScale, 6);
      expect(d.precipProb, 65);
      expect(d.feels, -10);
    });

    test('气温取窗口内最低/最高', () {
      final d = WeatherDigest.ofHours(-8, [
        _h(10, temp: -7),
        _h(14, temp: -5),
        _h(2, temp: -20, wind: 9), // 窗口外，不参与任何统计
      ]);

      expect(d.tempLow, -7);
      expect(d.tempHigh, -5);
      expect(d.windScale, 2, reason: '凌晨的 9 级风不该参与白天统计');
    });

    test('窗口内无数据时退回全天，而不是给出 0', () {
      final d = WeatherDigest.ofHours(-8, [
        _h(1, wind: 5, pop: 40, temp: -9),
        _h(23, wind: 4, pop: 30, temp: -11),
      ]);

      expect(d.windScale, 5);
      expect(d.precipProb, 40);
      expect(d.tempLow, -11);
    });
  });
}
