import '../data/datasources/weather/hourly_point.dart';
import 'weather_merger.dart';

/// 一天里的三个时段。穿搭只在"人真的会出门"的窗口上求解。
enum DayPeriod {
  morning('早上出门', 6, 9),
  midday('中午', 11, 15),
  evening('傍晚放学', 17, 20);

  const DayPeriod(this.label, this.fromHour, this.toHour);

  final String label;
  final int fromHour;
  final int toHour;
}

/// 从逐小时数据里提炼出"决策用"的一组数。
///
/// 卡片和穿搭算法**必须用同一份聚合**，否则会看到"卡片写 6 级风、
/// 推荐却说无风"这种自相矛盾。
class WeatherDigest {
  const WeatherDigest({
    required this.feels,
    required this.windScale,
    required this.precipProb,
    this.tempLow,
    this.tempHigh,
    this.morningFeels,
    this.middayFeels,
    this.eveningFeels,
  });

  /// 白天平均体感（合并后的值）。只在缺逐时数据时兜底。
  final double feels;

  /// 白天窗口内最大风级（不是首小时）
  final int windScale;

  /// 白天窗口内最大降水概率，**0–100 的百分数**（与 `HourlyPoint.precipProbPct`
  /// 同一口径）。进 `WeatherInput` 前要除以 100。
  final double precipProb;

  final double? tempLow;
  final double? tempHigh;

  /// 三个时段的平均体感。窗口内没数据时为 null。
  ///
  /// 单一个日均值会把「早上 6℃、中午 20℃」抹平成 13℃，
  /// 于是推荐一件全天都合不上身的衣服——这是最早诊断里"只对日均体感求解"
  /// 的那一条。
  final double? morningFeels;
  final double? middayFeels;
  final double? eveningFeels;

  static const _start = 8;
  static const _end = 18;

  /// 求解基准：早上出门那一刻的体感（没有逐时数据就退回日均）。
  ///
  /// 这个 App 的定位是"早上看一眼今天穿什么"，所以基准取最冷的那次出门，
  /// 而不是全天平均——宁可早上一件外套，中午脱掉。
  double get commuteFeels => morningFeels ?? feels;

  /// 时段间最大温差，用来判断"值不值得给一条时间线"
  double get swing {
    final values = [
      morningFeels,
      middayFeels,
      eveningFeels,
    ].whereType<double>().toList();
    if (values.length < 2) return 0;
    var lo = values.first;
    var hi = values.first;
    for (final v in values) {
      if (v < lo) lo = v;
      if (v > hi) hi = v;
    }
    return hi - lo;
  }

  /// 某个时段的体感，缺数据时退回 [commuteFeels]
  double feelsFor(DayPeriod period) => switch (period) {
        DayPeriod.morning => morningFeels ?? feels,
        DayPeriod.midday => middayFeels ?? feels,
        DayPeriod.evening => eveningFeels ?? feels,
      };

  factory WeatherDigest.from(MergedWeather weather) =>
      WeatherDigest.ofHours(weather.feelsUsed, weather.hours);

  /// 唯一入口：先按 08–18 截取，窗口为空才退回全天。
  ///
  /// 之前 `from` 和 `ofHours` 各写一套过滤，导致"卡片用窗口内峰值、
  /// 测试用全时段峰值"这种同一概念两种语义的坑。
  factory WeatherDigest.ofHours(double feels, List<HourlyPoint> hours) {
    final day = hours.where((h) => h.hour >= _start && h.hour <= _end).toList();
    return WeatherDigest._aggregate(
      feels,
      day.isEmpty ? hours : day,
      // 时段均值要看全天：早上 6–7 点、晚上 19–20 点都在 8–18 的决策窗口外
      hours,
    );
  }

  factory WeatherDigest._aggregate(
    double feels,
    List<HourlyPoint> window,
    List<HourlyPoint> all,
  ) {
    var wind = 0;
    var pop = 0.0;
    double? lo;
    double? hi;
    for (final h in window) {
      if (h.windScale > wind) wind = h.windScale;
      if (h.precipProbPct > pop) pop = h.precipProbPct;
      lo = lo == null || h.tempC < lo ? h.tempC : lo;
      hi = hi == null || h.tempC > hi ? h.tempC : hi;
    }
    return WeatherDigest(
      feels: feels,
      windScale: wind,
      precipProb: pop,
      tempLow: lo,
      tempHigh: hi,
      morningFeels: _periodMean(all, DayPeriod.morning),
      middayFeels: _periodMean(all, DayPeriod.midday),
      eveningFeels: _periodMean(all, DayPeriod.evening),
    );
  }

  /// 窗口内体感均值。有逐时体感用体感，没有就退化用气温。
  static double? _periodMean(List<HourlyPoint> hours, DayPeriod period) {
    var sum = 0.0;
    var n = 0;
    for (final h in hours) {
      if (h.hour < period.fromHour || h.hour > period.toHour) continue;
      sum += h.feelsC ?? h.tempC;
      n++;
    }
    return n == 0 ? null : sum / n;
  }
}
