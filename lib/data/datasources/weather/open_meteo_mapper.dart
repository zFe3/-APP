import 'hourly_point.dart';
import 'weather_exception.dart';

/// Open-Meteo 逐小时解析。
///
/// ⚠️ 必读坑：`wind_speed_10m` 默认单位是 **km/h**，请求时必须显式
/// `wind_speed_unit=ms`，否则风速与和风差 3.6 倍，进而让体感对比全是噪声
/// （这个 bug 在标定脚本里真实踩过）。
///
/// `apparent_temperature` 是服务端算好的，不受单位参数影响。
class OpenMeteoMapper {
  const OpenMeteoMapper();

  List<HourlyPoint> parse(Map<String, dynamic> json) {
    final h = json['hourly'];
    if (h is! Map) throw const WeatherParseException('Open-Meteo 返回缺少 hourly');
    final hourly = h.cast<String, dynamic>();

    final times = _list(hourly['time']);
    if (times.isEmpty) return const [];

    final temps = _list(hourly['temperature_2m']);
    final feels = _list(hourly['apparent_temperature']);
    final winds = _list(hourly['wind_speed_10m']);
    final hums = _list(hourly['relative_humidity_2m']);
    final pops = _list(hourly['precipitation_probability']);
    // R18：WMO 天气现象码（0 晴 / 3 阴 / 61 雨 …），旧缓存没有该字段时为 null。
    final codes = _list(hourly['weather_code']);

    final out = <HourlyPoint>[];
    for (var i = 0; i < times.length; i++) {
      final time = DateTime.tryParse(times[i].toString());
      if (time == null) continue;
      final wind = _num(winds, i) ?? 0;
      out.add(HourlyPoint(
        localTime: time,
        tempC: _num(temps, i) ?? 0,
        feelsC: _num(feels, i),
        humidityPct: _num(hums, i) ?? 0,
        // 由 m/s 反推蒲福风级，保证两源可比
        windScale: beaufort(wind),
        windSpeedMs: wind,
        precipProbPct: _num(pops, i) ?? 0,
        weatherCode: _num(codes, i)?.round(),
      ));
    }
    return out;
  }

  /// 蒲福风级（m/s → 级）。用于把 Open-Meteo 的风速换算成和风的口径。
  static int beaufort(double ms) {
    const thresholds = [0.3, 1.6, 3.4, 5.5, 8.0, 10.8, 13.9, 17.2, 20.8, 24.5, 28.5, 32.7];
    for (var i = 0; i < thresholds.length; i++) {
      if (ms < thresholds[i]) return i;
    }
    return 12;
  }

  static List<Object?> _list(Object? v) => v is List ? v : const [];

  static double? _num(List<Object?> list, int i) {
    if (i >= list.length) return null;
    final v = list[i];
    return v is num ? v.toDouble() : null;
  }
}
