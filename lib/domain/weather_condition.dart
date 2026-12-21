import '../data/datasources/weather/hourly_point.dart';

/// R18：天气现象（WMO `weather_code` 口径）。
///
/// 只有一处映射，天气卡与穿搭卡共用，避免"天气卡写晴、穿搭卡写多云"：
/// 0 晴 / 1–2 多云 / 3 阴 / 45,48 雾 / 51–57 毛毛雨 / 61–67 雨 /
/// 71–77 雪 / 80–82 阵雨 / 95–99 雷雨；不在表内的码返回 null（不硬猜）。
String? weatherCodeLabel(int? code) {
  if (code == null) return null;
  if (code == 0) return '晴';
  if (code == 1 || code == 2) return '多云';
  if (code == 3) return '阴';
  if (code == 45 || code == 48) return '雾';
  if (code >= 51 && code <= 57) return '毛毛雨';
  if (code >= 61 && code <= 67) return '雨';
  if (code >= 71 && code <= 77) return '雪';
  if (code >= 80 && code <= 82) return '阵雨';
  if (code >= 95 && code <= 99) return '雷雨';
  return null;
}

/// 和风 `condition.text` 兜底：把自由文本归一到同一组天气现象词。
///
/// 只在没有 WMO `weather_code` 时用（例如只配了和风、或旧缓存）。
String? qweatherConditionLabel(String? raw) {
  final text = raw?.trim();
  if (text == null || text.isEmpty) return null;
  if (text.contains('雷')) return '雷雨';
  if (text.contains('阵雨')) return '阵雨';
  if (text.contains('毛毛雨') || text.contains('细雨')) return '毛毛雨';
  if (text.contains('雨')) return '雨';
  if (text.contains('雪')) return '雪';
  if (text.contains('雾')) return '雾';
  if (text.contains('多云') || text.contains('少云')) return '多云';
  if (text.contains('晴')) return '晴';
  if (text.contains('阴')) return '阴';
  return text;
}

/// 天气现象：优先 WMO `weather_code`，缺失/不在表内退回和风文本。
String? weatherPhenomenonLabel({int? code, String? condition}) =>
    weatherCodeLabel(code) ?? qweatherConditionLabel(condition);

/// "当前天气"：某一个整点的天气现象 + 气温 + 体感。
///
/// 天气卡与穿搭卡共用同一份（[weatherNowOf] + [formatWeatherNow]），
/// 所以两处显示的"当前天气"口径完全一致。
class WeatherNow {
  const WeatherNow({
    required this.phenomenon,
    this.tempC,
    this.feelsC,
  });

  /// 已归一化的天气现象（晴 / 多云 / 阴 / 雾 / 毛毛雨 / 雨 / 雪 / 阵雨 / 雷雨）。
  final String phenomenon;
  final double? tempC;
  final double? feelsC;

  @override
  String toString() => formatWeatherNow(this);
}

/// 取"现在"对应的那个整点：**只认同一天**的逐时数据；同一时刻取最近整点
/// （距离相同取较早的），没有同一天数据或没有天气现象时返回 null（不显示）。
///
/// 为什么要限制同一天：缓存停在昨天且刷新失败时，把昨天的 23 点当成
/// "当前天气"会误导；此时宁可不显示，天气卡仍有"较旧"角标。
WeatherNow? weatherNowOf(List<HourlyPoint> hours, DateTime now) {
  HourlyPoint? pick;
  var bestDiff = 0;
  for (final h in hours) {
    final t = h.localTime;
    if (t.year != now.year || t.month != now.month || t.day != now.day) {
      continue;
    }
    final diff = t.difference(now).inSeconds.abs();
    if (pick == null ||
        diff < bestDiff ||
        (diff == bestDiff && t.isBefore(pick.localTime))) {
      pick = h;
      bestDiff = diff;
    }
  }
  if (pick == null) return null;

  final label = weatherPhenomenonLabel(
    code: pick.weatherCode,
    condition: pick.condition,
  );
  if (label == null) return null;
  return WeatherNow(
    phenomenon: label,
    tempC: pick.tempC,
    feelsC: pick.feelsC,
  );
}

/// 体感/气温取整：-0.4℃ 显示 0℃，不要出现「-0℃」。
String formatWeatherTemp(double value) {
  final rounded = value.round();
  return rounded == 0 ? '0' : '$rounded';
}

/// 统一文案：`晴 · 当前 -4℃ · 体感 -12℃`（缺体感/气温时省略对应项）。
String formatWeatherNow(WeatherNow now) {
  final parts = <String>[now.phenomenon];
  if (now.tempC != null) parts.add('当前 ${formatWeatherTemp(now.tempC!)}℃');
  if (now.feelsC != null) parts.add('体感 ${formatWeatherTemp(now.feelsC!)}℃');
  return parts.join(' · ');
}
