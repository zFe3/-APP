/// 逐小时天气点。两源解析后统一成这个形状，合并逻辑才对两者一视同仁。
class HourlyPoint {
  const HourlyPoint({
    required this.localTime,
    required this.tempC,
    required this.humidityPct,
    required this.windScale,
    required this.windSpeedMs,
    required this.precipProbPct,
    this.feelsC,
    this.condition,
    this.weatherCode,
  });

  /// 本地时间，精确到小时（配对键 = 前 13 位字符）
  final DateTime localTime;
  final double tempC;
  final double? feelsC;

  /// 百分数 0–100。和风原始值是 0–1 小数，**在 mapper 里已经乘过 100**，
  /// 下游一律按百分数处理，避免"乘两次"这种经典错误。
  final double humidityPct;
  final int windScale;
  final double windSpeedMs;
  final double precipProbPct;
  final String? condition;

  /// WMO 天气现象码（Open-Meteo `weather_code`；和风没有该码，保持 null，
  /// 由 `condition` 文本兜底归一到同一组天气现象词）。
  final int? weatherCode;

  String get key =>
      '${localTime.year.toString().padLeft(4, '0')}-'
      '${localTime.month.toString().padLeft(2, '0')}-'
      '${localTime.day.toString().padLeft(2, '0')}T'
      '${localTime.hour.toString().padLeft(2, '0')}';

  int get hour => localTime.hour;

  HourlyPoint copyWith({
    double? feelsC,
    double? precipProbPct,
    int? weatherCode,
    String? condition,
  }) =>
      HourlyPoint(
        localTime: localTime,
        tempC: tempC,
        feelsC: feelsC ?? this.feelsC,
        humidityPct: humidityPct,
        windScale: windScale,
        windSpeedMs: windSpeedMs,
        precipProbPct: precipProbPct ?? this.precipProbPct,
        condition: condition,
        weatherCode: weatherCode ?? this.weatherCode,
      );

  @override
  String toString() =>
      '$key ${tempC.toStringAsFixed(1)}℃ 体感${feelsC?.toStringAsFixed(1) ?? "—"} '
      '$windScale级 降水${precipProbPct.toStringAsFixed(0)}%';

  /// 缓存用。字段名刻意缩短（一天 24 条，长期存会积累）。
  Map<String, dynamic> toJson() => {
        't': localTime.toIso8601String(),
        'temp': tempC,
        if (feelsC != null) 'feels': feelsC,
        'rh': humidityPct,
        'ws': windScale,
        'wms': windSpeedMs,
        'pop': precipProbPct,
        if (condition != null) 'cond': condition,
        if (weatherCode != null) 'wc': weatherCode,
      };

  factory HourlyPoint.fromJson(Map<String, dynamic> json) => HourlyPoint(
        localTime: DateTime.parse(json['t'] as String),
        tempC: (json['temp'] as num).toDouble(),
        feelsC: (json['feels'] as num?)?.toDouble(),
        humidityPct: (json['rh'] as num?)?.toDouble() ?? 0,
        windScale: (json['ws'] as num?)?.toInt() ?? 0,
        windSpeedMs: (json['wms'] as num?)?.toDouble() ?? 0,
        precipProbPct: (json['pop'] as num?)?.toDouble() ?? 0,
        condition: json['cond'] as String?,
        weatherCode: (json['wc'] as num?)?.toInt(),
      );
}
