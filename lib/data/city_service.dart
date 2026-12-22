import 'dart:async';

import 'datasources/geo/city_search_result.dart';
import 'datasources/geo/reverse_geocoder.dart';
import 'db/app_database.dart';
import 'location/location_service.dart';
import 'repositories/city_repository.dart';

/// 搜索失败类型（空输入 / 网络或服务失败）。
enum CitySearchFailureKind { emptyQuery, failed }

/// 一次城市搜索的结果与中文提示。
class CitySearchOutcome {
  const CitySearchOutcome._({
    this.results = const [],
    this.failure,
    this.message,
  });

  const CitySearchOutcome.success(List<CitySearchResult> results)
    : this._(results: results);

  const CitySearchOutcome.emptyQuery()
    : this._(failure: CitySearchFailureKind.emptyQuery, message: '请输入城市名');

  const CitySearchOutcome.failure(String message)
    : this._(failure: CitySearchFailureKind.failed, message: message);

  final List<CitySearchResult> results;
  final CitySearchFailureKind? failure;
  final String? message;

  bool get ok => failure == null;
  bool get isEmptyQuery => failure == CitySearchFailureKind.emptyQuery;
  bool get isEmptyResult => ok && results.isEmpty;
}

/// 使用当前位置的结果：成功带城市与是否降级；失败带类型与中文提示。
class LocationCityOutcome {
  const LocationCityOutcome._({
    this.city,
    this.fallback = false,
    this.message = '',
    this.failure,
  });

  factory LocationCityOutcome.success({
    required City city,
    required bool fallback,
  }) => LocationCityOutcome._(
    city: city,
    fallback: fallback,
    message: fallback ? LocationMessages.reverseFallback : '已定位：${city.name}',
  );

  const LocationCityOutcome.failure(LocationFailureKind failure, String message)
    : this._(failure: failure, message: message);

  final City? city;
  final bool fallback;
  final String message;
  final LocationFailureKind? failure;

  bool get ok => failure == null && city != null;
}

/// 一次「定位 + 逆地理」得到的候选城市（**尚未写库、未设默认**）。
///
/// 逆地理成功：[name]/[admArea]/[latitude]/[longitude]/[timezone]/[remoteId]
/// 来自逆地理结果；逆地理失败/空名/超时：降级为 [name] = 「当前位置」+
/// 坐标，[fallback] = true。
class ResolvedLocation {
  const ResolvedLocation({
    required this.name,
    this.admArea,
    required this.latitude,
    required this.longitude,
    this.timezone,
    this.remoteId,
    this.fallback = false,
  });

  final String name;
  final String? admArea;
  final double latitude;
  final double longitude;
  final String? timezone;
  final String? remoteId;

  /// true = 逆地理没识别出城市名，用的是「当前位置」+ 坐标降级候选。
  final bool fallback;
}

/// [CityService.resolveCurrentLocation] 的结果：成功带未落库候选，失败带类型
/// 与中文提示。与 [LocationCityOutcome] 的区别是**还没有写库**：首启页先让用户
/// 确认城市，点「开始使用」后再用 [CityService.commitResolvedLocation] 落库。
class LocationResolveOutcome {
  const LocationResolveOutcome._({
    this.resolved,
    this.failure,
    this.message = '',
  });

  factory LocationResolveOutcome.resolved(ResolvedLocation resolved) =>
      LocationResolveOutcome._(
        resolved: resolved,
        message: resolved.fallback
            ? LocationMessages.reverseFallback
            : '已定位：${resolved.name}',
      );

  const LocationResolveOutcome.failure(
    LocationFailureKind failure,
    String message,
  ) : this._(failure: failure, message: message);

  final ResolvedLocation? resolved;
  final LocationFailureKind? failure;
  final String message;

  bool get ok => failure == null && resolved != null;
  bool get fallback => resolved?.fallback ?? false;
}

/// 城市定位/搜索编排：组合城市仓储、定位、地理编码与逆地理。
///
/// 写库后由调用方（设置页）invalidate 相关 providers 并重排每日通知；
/// 本类只负责数据与中文结果，不依赖 Flutter/Riverpod。
class CityService {
  CityService({
    required this.repository,
    required this.location,
    required this.geocoder,
    required this.reverseGeocoder,
    this.reverseTimeout = const Duration(seconds: 4),
  });

  final CityRepository repository;
  final LocationService location;
  final GeocodingClient geocoder;
  final ReverseGeocoder reverseGeocoder;

  /// 逆地理总超时（R18 要求 ≤4s）：超时就降级「当前位置」+ 坐标，不阻塞定位。
  final Duration reverseTimeout;

  /// 按城市名搜索（中文/拼音）。空输入不发请求；失败转中文提示。
  Future<CitySearchOutcome> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return const CitySearchOutcome.emptyQuery();
    try {
      final results = await geocoder.search(q);
      return CitySearchOutcome.success(results);
    } on GeocodingException catch (e) {
      return CitySearchOutcome.failure(e.userMessage);
    } catch (_) {
      return const CitySearchOutcome.failure(kGeocodingFailureMessage);
    }
  }

  /// 选中一条搜索结果：写 `cities` + 设 `default_city_id` → 返回城市行。
  Future<City> selectSearchResult(CitySearchResult result) async {
    final city = await repository.upsertSearchResult(result);
    await repository.setDefaultCity(city.id);
    return city;
  }

  /// 使用当前位置：权限流程 → 定位 → 逆地理（≤4s）→ 写城市并设默认。
  ///
  /// - 逆地理成功：城市名/省/国家 + 坐标写 `cities`（坐标近似去重）；
  /// - 逆地理失败/超时/空名：降级「当前位置」+ 坐标（复用固定行），不阻塞；
  /// - 权限被拒/永久拒绝/定位关闭/超时/失败：不写库，返回对应类型与中文提示。
  ///
  /// 等价于 [resolveCurrentLocation] + [commitResolvedLocation]：设置页等
  /// 「选了就立即生效」的场景直接用它；首启页要先选后确认，分两步调用。
  Future<LocationCityOutcome> useCurrentLocation() async {
    final resolved = await resolveCurrentLocation();
    if (!resolved.ok) {
      return LocationCityOutcome.failure(
        resolved.failure ?? LocationFailureKind.failed,
        resolved.message,
      );
    }
    try {
      final city = await commitResolvedLocation(resolved.resolved!);
      return LocationCityOutcome.success(
        city: city,
        fallback: resolved.resolved!.fallback,
      );
    } catch (_) {
      return const LocationCityOutcome.failure(
        LocationFailureKind.saveFailed,
        LocationMessages.saveFailed,
      );
    }
  }

  /// 定位 + 逆地理（前半段，**不写库、不设默认**）：供首启页先拿到候选城市。
  ///
  /// 与 [useCurrentLocation] 的权限/服务失败类型、中文提示、逆地理 4s 超时与
  /// 「当前位置」降级逻辑完全一致；成功只返回 [ResolvedLocation] 候选，用户
  /// 点「开始使用」时再由 [commitResolvedLocation] 落库。
  Future<LocationResolveOutcome> resolveCurrentLocation() async {
    LocationOutcome located;
    try {
      located = await location.locate();
    } catch (_) {
      located = const LocationOutcome.failure(
        LocationFailureKind.failed,
        LocationMessages.failed,
      );
    }
    if (!located.isSuccess) {
      return LocationResolveOutcome.failure(
        located.failure ?? LocationFailureKind.failed,
        located.message ?? LocationMessages.failed,
      );
    }
    final latitude = located.latitude!;
    final longitude = located.longitude!;

    // 逆地理：成功 → 最近城市名；失败/超时/空名 → 降级「当前位置」+ 坐标。
    ReverseGeocodeResult? geo;
    try {
      final result = await reverseGeocoder
          .lookup(latitude, longitude)
          .timeout(reverseTimeout);
      if (result.name.trim().isNotEmpty) geo = result;
    } catch (_) {
      geo = null;
    }

    if (geo != null) {
      return LocationResolveOutcome.resolved(
        ResolvedLocation(
          name: geo.name.trim(),
          admArea: geo.admArea.isEmpty ? null : geo.admArea,
          latitude: latitude,
          longitude: longitude,
          timezone: geo.timezone,
          remoteId: geo.remoteId,
        ),
      );
    }

    return LocationResolveOutcome.resolved(
      ResolvedLocation(
        name: CityRepository.currentPositionName,
        latitude: latitude,
        longitude: longitude,
        fallback: true,
      ),
    );
  }

  /// 把 [resolveCurrentLocation] 得到的候选落库并设默认，返回城市行。
  ///
  /// 正常候选 → [CityRepository.upsertLocatedCity]（坐标近似去重）；
  /// 降级候选 → [CityRepository.upsertCurrentPositionFallback]（复用固定行）。
  /// 写库失败向上抛，由调用方转成中文提示（[useCurrentLocation] 会归为
  /// `saveFailed`，首启页提示「保存失败，请重试」）。
  Future<City> commitResolvedLocation(ResolvedLocation resolved) async {
    final City city;
    if (resolved.fallback) {
      city = await repository.upsertCurrentPositionFallback(
        latitude: resolved.latitude,
        longitude: resolved.longitude,
      );
    } else {
      city = await repository.upsertLocatedCity(
        name: resolved.name,
        admArea: resolved.admArea,
        latitude: resolved.latitude,
        longitude: resolved.longitude,
        timezone: resolved.timezone,
        remoteId: resolved.remoteId,
      );
    }
    await repository.setDefaultCity(city.id);
    return city;
  }
}
