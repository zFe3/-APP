import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'city_search_result.dart' show formatAdmArea;

/// 逆地理失败类型（用于测试断言与降级判断）。
enum ReverseGeocodeFailure { timeout, network, http, parse, empty }

/// 逆地理失败。调用方（`CityService`）捕获后降级为「当前位置」+ 坐标，不阻塞定位。
class ReverseGeocodeException implements Exception {
  const ReverseGeocodeException(
    this.userMessage, {
    this.kind = ReverseGeocodeFailure.network,
  });

  final String userMessage;
  final ReverseGeocodeFailure kind;

  @override
  String toString() => 'ReverseGeocodeException($kind, $userMessage)';
}

/// 逆地理结果：最近城市名 + 省/国家（拼 `adm_area`）。
class ReverseGeocodeResult {
  const ReverseGeocodeResult({
    required this.name,
    this.admin1,
    this.country,
    this.timezone,
    this.remoteId,
  });

  /// 城市名（优先 `city`，为空回退 `locality`，已去空白）。
  final String name;
  final String? admin1;
  final String? country;
  final String? timezone;
  final String? remoteId;

  String get admArea => formatAdmArea(admin1, country);

  @override
  String toString() => 'ReverseGeocodeResult(name=$name, admArea=$admArea)';
}

/// 逆地理接口。生产实现：`BigDataCloudReverseGeocoder`。
abstract interface class ReverseGeocoder {
  Future<ReverseGeocodeResult> lookup(double latitude, double longitude);
}

/// BigDataCloud 无密钥逆地理：取最近城市名。
///
/// 语言参数用 `zh-Hans`（简体中文）：实测 `localityLanguage=zh` 对大连返回
/// 繁体/混合「大連市 / 西崗區」，`zh-Hans` 返回「大连市 / 西岗区」；接口、
/// 字段与「只取最近城市名、不自造城市名」的约定不变。
///
/// **总超时默认 4s**（R18 要求）：超时/失败/空名一律抛
/// [ReverseGeocodeException]，由 `CityService` 降级，不阻塞定位成功。
class BigDataCloudReverseGeocoder implements ReverseGeocoder {
  BigDataCloudReverseGeocoder({
    http.Client? client,
    this.timeout = const Duration(seconds: 4),
  }) : _client = client ?? http.Client();

  /// 测试可注入更短超时，避免真等 4 秒。
  final Duration timeout;
  final http.Client _client;

  static const _host = 'api.bigdatacloud.net';
  static const _path = '/data/reverse-geocode-client';

  @override
  Future<ReverseGeocodeResult> lookup(double latitude, double longitude) async {
    final uri = Uri.https(_host, _path, {
      'latitude': '$latitude',
      'longitude': '$longitude',
      'localityLanguage': 'zh-Hans',
    });

    late http.Response resp;
    try {
      resp = await _client.get(uri).timeout(timeout);
    } on TimeoutException {
      throw const ReverseGeocodeException(
        '逆地理编码超时',
        kind: ReverseGeocodeFailure.timeout,
      );
    } on SocketException {
      throw const ReverseGeocodeException(
        '逆地理编码网络不可达',
        kind: ReverseGeocodeFailure.network,
      );
    } on http.ClientException {
      throw const ReverseGeocodeException(
        '逆地理编码网络不可达',
        kind: ReverseGeocodeFailure.network,
      );
    } catch (_) {
      throw const ReverseGeocodeException(
        '逆地理编码失败',
        kind: ReverseGeocodeFailure.network,
      );
    }

    if (resp.statusCode != 200) {
      throw ReverseGeocodeException(
        '逆地理编码返回 ${resp.statusCode}',
        kind: ReverseGeocodeFailure.http,
      );
    }

    try {
      final decoded = jsonDecode(utf8.decode(resp.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('响应不是 JSON 对象');
      }
      // 最近城市名：优先 city（如「大连市」），没有就回退 locality（如「中山区」）。
      final city = _text(decoded['city']);
      final locality = _text(decoded['locality']);
      final name = city ?? locality ?? '';
      if (name.isEmpty) {
        throw const ReverseGeocodeException(
          '未能识别城市名',
          kind: ReverseGeocodeFailure.empty,
        );
      }
      return ReverseGeocodeResult(
        name: name,
        admin1: _text(decoded['principalSubdivision']),
        country: _shortCountry(_text(decoded['countryName'])),
      );
    } on ReverseGeocodeException {
      rethrow;
    } on FormatException {
      throw const ReverseGeocodeException(
        '逆地理编码返回异常',
        kind: ReverseGeocodeFailure.parse,
      );
    } catch (_) {
      throw const ReverseGeocodeException(
        '逆地理编码返回异常',
        kind: ReverseGeocodeFailure.parse,
      );
    }
  }

  static String? _text(Object? value) {
    if (value == null) return null;
    final s = value.toString().trim();
    return s.isEmpty ? null : s;
  }

  /// 国家名用通用简称，和城市搜索（Open-Meteo 返回「中国」）保持同一展示口径；
  /// 只做「中华人民共和国 → 中国」这一处缩写，不改其它值、不自造地名。
  static String? _shortCountry(String? value) =>
      value == '中华人民共和国' ? '中国' : value;

  void close() => _client.close();
}
