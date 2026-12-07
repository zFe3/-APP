import '../core/constants/enums.dart';
import '../domain/weather_merger.dart';
import 'datasources/weather/hourly_point.dart';
import 'datasources/weather/weather_clients.dart';
import 'datasources/weather/weather_exception.dart';

/// 天气取数编排层。
///
/// 设计前提：**和风是可选增强，Open-Meteo 是必需基础**。
/// - 没配和风 Key：只取 Open-Meteo，合并器返回单源结果并提示精度下降
/// - 配了但和风失败：降级为单源，不把异常抛给 UI
/// - Open-Meteo 失败但配了和风：反过来用和风兜底
/// - 只有两个都失败才抛异常
///
/// 这样"要不要申请 API Key"就变成一个纯可选决策，不影响 App 能用。
class WeatherService {
  const WeatherService({
    required this.reference,
    this.merger = const WeatherMerger(),
    this.hours = 24,
  });

  final OpenMeteoClient reference;
  final WeatherMerger merger;
  final int hours;

  Future<MergedWeather> load({
    required double latitude,
    required double longitude,
    QWeatherClient? qweather,
  }) async {
    List<HourlyPoint>? refHours;
    WeatherException? refError;

    try {
      refHours = await reference.fetchHourly(
        latitude: latitude,
        longitude: longitude,
        hours: hours,
      );
    } on WeatherException catch (e) {
      refError = e;
    }

    // 参考源失败：有和风就用和风，否则如实抛错
    if (refHours == null) {
      if (qweather == null) throw refError!;
      final qwHours = await qweather.fetchHourly(
        latitude: latitude,
        longitude: longitude,
        hours: hours,
      );
      return merger.merge(ref: const [], qw: qwHours);
    }

    // 没配和风：直接单源，这是正常路径，不是错误
    if (qweather == null) {
      return merger.merge(ref: refHours);
    }

    try {
      final qwHours = await qweather.fetchHourly(
        latitude: latitude,
        longitude: longitude,
        hours: hours,
      );
      return merger.merge(ref: refHours, qw: qwHours);
    } on WeatherException catch (e) {
      // 可选增强失败不该影响主流程，降级并告知
      return merger.merge(
        ref: refHours,
        qw: const [],
        qwUnavailableReason: e.userMessage,
      );
    }
  }
}

/// 供 UI 判断是否展示"单源模式"提示
bool needsAccuracyNotice(MergedWeather weather) =>
    weather.mode != WeatherSourceMode.dual;
