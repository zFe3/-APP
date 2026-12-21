import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'city_search_result.dart';

/// Open-Meteo Geocoding：无 Key、支持中文/拼音城市名搜索。
///
/// 只按城市名查（`name=...`），不带经纬度；`language=zh` 让返回的城市名/
/// 省份/国家是中文，`count=8` 控制候选数量。
class OpenMeteoGeocodingClient implements GeocodingClient {
  OpenMeteoGeocodingClient({
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
  }) : _client = client ?? http.Client();

  final Duration timeout;
  final http.Client _client;

  static const _host = 'geocoding-api.open-meteo.com';
  static const _path = '/v1/search';

  @override
  Future<List<CitySearchResult>> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    // Uri.https 会按 UTF-8 编码查询参数（中文城市名也能正确拼进 URL）。
    final uri = Uri.https(_host, _path, {
      'name': q,
      'language': 'zh',
      'count': '8',
    });

    late http.Response resp;
    try {
      resp = await _client.get(uri).timeout(timeout);
    } on TimeoutException {
      throw const GeocodingException(kGeocodingFailureMessage);
    } on SocketException {
      throw const GeocodingException(kGeocodingFailureMessage);
    } on http.ClientException {
      throw const GeocodingException(kGeocodingFailureMessage);
    } catch (_) {
      // 内部诊断信息不直接给用户看，统一转中文提示。
      throw const GeocodingException(kGeocodingFailureMessage);
    }

    if (resp.statusCode != 200) {
      throw GeocodingException(
        kGeocodingFailureMessage,
        statusCode: resp.statusCode,
      );
    }

    try {
      final decoded = jsonDecode(utf8.decode(resp.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('响应不是 JSON 对象');
      }
      final raw = decoded['results'];
      if (raw == null) return const [];
      if (raw is! List) {
        throw const FormatException('results 不是数组');
      }
      final results = <CitySearchResult>[];
      for (final item in raw) {
        if (item is! Map) continue;
        final name = (item['name'] ?? '').toString().trim();
        final lat = item['latitude'];
        final lon = item['longitude'];
        if (name.isEmpty || lat is! num || lon is! num) continue;
        final id = item['id'];
        results.add(
          CitySearchResult(
            name: name,
            admin1: _text(item['admin1']),
            country: _text(item['country']),
            latitude: lat.toDouble(),
            longitude: lon.toDouble(),
            timezone: _text(item['timezone']),
            remoteId: id == null ? null : '$id',
          ),
        );
      }
      return results;
    } on FormatException {
      throw const GeocodingException(
        kGeocodingFailureMessage,
        retryable: false,
      );
    } catch (_) {
      throw const GeocodingException(
        kGeocodingFailureMessage,
        retryable: false,
      );
    }
  }

  static String? _text(Object? value) {
    if (value == null) return null;
    final s = value.toString().trim();
    return s.isEmpty ? null : s;
  }

  void close() => _client.close();
}
