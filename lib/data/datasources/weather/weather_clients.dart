import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'hourly_point.dart';
import 'open_meteo_mapper.dart';
import 'qweather_mapper.dart';
import 'weather_exception.dart';

/// 和风凭据。`host` 是账号专属的 API Host，形如 xxxx.qweatherapi.com。
class WeatherCredentials {
  const WeatherCredentials({required this.host, required this.apiKey});

  final String host;
  final String apiKey;

  bool get isComplete => host.trim().isNotEmpty && apiKey.trim().isNotEmpty;

  @override
  String toString() => 'WeatherCredentials(host=$host, key=***)';
}

class QWeatherClient {
  QWeatherClient({
    required this.credentials,
    http.Client? client,
    this.timeout = const Duration(seconds: 12),
  }) : _client = client ?? http.Client();

  final WeatherCredentials credentials;
  final Duration timeout;
  final http.Client _client;
  static const _mapper = QWeatherMapper();

  Future<List<HourlyPoint>> fetchHourly({
    required double latitude,
    required double longitude,
    int hours = 24,
  }) async {
    if (!credentials.isComplete) {
      throw const WeatherException('缺少和风凭据', statusCode: 401);
    }
    final host = credentials.host
        .replaceAll('https://', '')
        .replaceAll('http://', '')
        .trim()
        .replaceAll(RegExp(r'/+$'), '');
    // 坐标只保留两位小数：和风路径参数上限就是两位
    final uri = Uri.https(host, '/weather/v1/hourly/'
        '${latitude.toStringAsFixed(2)}/${longitude.toStringAsFixed(2)}', {
      'hours': '${hours.clamp(1, 240)}',
      'localTime': 'true',
    });

    late http.Response resp;
    try {
      resp = await _client.get(uri, headers: {
        'X-QW-Api-Key': credentials.apiKey,
        'Accept-Encoding': 'gzip',
      }).timeout(timeout);
    } on SocketException {
      throw const WeatherException('网络不可达', retryable: true);
    } catch (e) {
      // 内部诊断信息，UI 只展示 userMessage，不会把这段给用户看
      throw WeatherException('请求和风失败：$e', retryable: true);
    }

    if (resp.statusCode != 200) {
      throw WeatherException('和风返回 ${resp.statusCode}',
          statusCode: resp.statusCode, retryable: resp.statusCode >= 500);
    }

    final json = jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    return _mapper.parseHours(json);
  }

  void close() => _client.close();
}

class OpenMeteoClient {
  OpenMeteoClient({http.Client? client, this.timeout = const Duration(seconds: 12)})
      : _client = client ?? http.Client();

  final Duration timeout;
  final http.Client _client;
  static const _mapper = OpenMeteoMapper();

  Future<List<HourlyPoint>> fetchHourly({
    required double latitude,
    required double longitude,
    int hours = 24,
  }) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': latitude.toStringAsFixed(2),
      'longitude': longitude.toStringAsFixed(2),
      'timezone': 'Asia/Shanghai',
      'forecast_days': '${((hours + 23) ~/ 24).clamp(1, 16)}',
      // 关键：不指定就是 km/h，会让体感对比全是噪声
      'wind_speed_unit': 'ms',
      'hourly': 'temperature_2m,apparent_temperature,wind_speed_10m,'
          'precipitation_probability,relative_humidity_2m,weather_code',
    });

    late http.Response resp;
    try {
      resp = await _client.get(uri).timeout(timeout);
    } on SocketException {
      throw const WeatherException('网络不可达', retryable: true);
    } catch (e) {
      throw WeatherException('请求 Open-Meteo 失败：${e.runtimeType}', retryable: true);
    }
    if (resp.statusCode != 200) {
      throw WeatherException('Open-Meteo 返回 ${resp.statusCode}',
          statusCode: resp.statusCode, retryable: resp.statusCode >= 500);
    }
    final json = jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    return _mapper.parse(json);
  }

  void close() => _client.close();
}
