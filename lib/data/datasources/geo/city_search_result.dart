// 城市名搜索的模型与接口。
//
// R18 已定：手动只搜**城市名**（中文/拼音），走 Open-Meteo Geocoding（无 Key）。
// 抽成接口后单测/Widget 测试可以注入假实现，不碰真实网络。

/// 搜索失败时给用户看的中文提示（网络不可达、超时、非 200、坏 JSON 共用）。
const String kGeocodingFailureMessage = '搜索失败，请检查网络后重试';

/// 把「省/州」与「国家」拼成 `cities.adm_area` 的展示文案（`省 · 国家`）。
/// 缺失的部分自动省略；都为空时返回空串。
String formatAdmArea(String? admin1, String? country) {
  final parts = <String>[
    if (admin1 != null && admin1.trim().isNotEmpty) admin1.trim(),
    if (country != null && country.trim().isNotEmpty) country.trim(),
  ];
  return parts.join(' · ');
}

/// 一条城市搜索结果（也用于 GPS 逆地理成功后写库的载体）。
class CitySearchResult {
  const CitySearchResult({
    required this.name,
    required this.latitude,
    required this.longitude,
    this.admin1,
    this.country,
    this.timezone,
    this.remoteId,
  });

  final String name;

  /// 省/州（Open-Meteo 的 admin1，或 BigDataCloud 的 principalSubdivision）。
  final String? admin1;

  /// 国家（Open-Meteo 的 country，或 BigDataCloud 的 countryName）。
  final String? country;

  final double latitude;
  final double longitude;

  /// IANA 时区（如 Asia/Shanghai）；缺失时写库用默认值。
  final String? timezone;

  /// Open-Meteo 的地点 id；逆地理与预设城市没有，为 null。
  final String? remoteId;

  /// 写 `cities.adm_area` 的文案：`省 · 国家`（缺失只写可得部分）。
  String get admArea => formatAdmArea(admin1, country);

  @override
  String toString() =>
      'CitySearchResult(name=$name, admArea=$admArea, '
      'lat=$latitude, lon=$longitude, remoteId=$remoteId)';
}

/// 地理编码失败。`userMessage` 是给用户看的中文提示。
class GeocodingException implements Exception {
  const GeocodingException(
    this.userMessage, {
    this.statusCode,
    this.retryable = true,
  });

  final String userMessage;
  final int? statusCode;
  final bool retryable;

  @override
  String toString() =>
      'GeocodingException($userMessage'
      '${statusCode == null ? '' : ', status=$statusCode'})';
}

/// 城市名搜索接口。生产实现：`OpenMeteoGeocodingClient`。
abstract interface class GeocodingClient {
  /// 空 query 直接返回空列表，不发请求。
  Future<List<CitySearchResult>> search(String query);
}
