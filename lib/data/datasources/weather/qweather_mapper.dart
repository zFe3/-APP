import 'hourly_point.dart';
import 'weather_exception.dart';

/// 和风天气 v1 逐小时解析。
///
/// 三个必须处理的坑（都来自官方文档，不是猜的）：
/// 1. 温度/风速/体感是 `{value, unit}` 对象，不是裸数字；
/// 2. `humidity` 与 `precipitation.probability` 都是 0–1 小数，要 ×100；
/// 3. 温度单位跟随条件，只信 `value`，不做二次换算。
class QWeatherMapper {
  const QWeatherMapper();

  List<HourlyPoint> parseHours(Map<String, dynamic> json) {
    final hours = json['hours'];
    if (hours is! List) {
      throw WeatherParseException('和风返回缺少 hours 字段');
    }
    final out = <HourlyPoint>[];
    for (final raw in hours) {
      if (raw is! Map) continue;
      final node = raw.cast<String, dynamic>();
      final time = _parseTime(node['forecastTime']);
      if (time == null) continue;
      final wind = (node['wind'] as Map?)?.cast<String, dynamic>();
      final precip =
          (node['precipitation'] as Map?)?.cast<String, dynamic>();
      out.add(HourlyPoint(
        localTime: time,
        tempC: _value(node['temperature']) ?? 0,
        feelsC: _value(node['feelsLike']),
        humidityPct: (node['humidity'] as num?)?.toDouble() != null
            ? (node['humidity'] as num).toDouble() * 100
            : 0,
        windScale: (wind?['scale'] as num?)?.toInt() ?? 0,
        windSpeedMs: _value(wind?['speed']) ?? 0,
        precipProbPct: (precip?['probability'] as num?) != null
            ? (precip!['probability'] as num).toDouble() * 100
            : 0,
        condition: (node['condition'] as Map?)?['text'] as String?,
      ));
    }
    return out;
  }

  /// 兼容 `{value, unit}` 与裸数字两种形态：不同字段/版本可能不一致。
  static double? _value(Object? node) {
    if (node is num) return node.toDouble();
    if (node is Map) {
      final v = node['value'];
      if (v is num) return v.toDouble();
    }
    return null;
  }

  static DateTime? _parseTime(Object? raw) {
    if (raw is! String) return null;
    // 形如 2026-12-07T10:00+08:00，取本地墙钟时间用于配对
    return DateTime.tryParse(raw.substring(0, raw.length >= 16 ? 16 : raw.length));
  }
}
