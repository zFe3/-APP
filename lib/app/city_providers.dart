import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/city_service.dart';
import '../data/datasources/geo/city_search_result.dart';
import '../data/datasources/geo/open_meteo_geocoding_client.dart';
import '../data/datasources/geo/reverse_geocoder.dart';
import '../data/location/location_service.dart';
import '../data/repositories/city_repository.dart';
import 'providers.dart';

/// 城市搜索（Open-Meteo Geocoding）。测试可 override 成假实现。
final geocodingClientProvider = Provider<GeocodingClient>((ref) {
  final client = OpenMeteoGeocodingClient();
  ref.onDispose(client.close);
  return client;
});

/// 逆地理（BigDataCloud，无 Key，默认 4s 超时）。测试可 override。
final reverseGeocoderProvider = Provider<ReverseGeocoder>((ref) {
  final client = BigDataCloudReverseGeocoder();
  ref.onDispose(client.close);
  return client;
});

/// 定位服务（geolocator）。测试可 override 成假实现，不碰真实平台通道。
final locationServiceProvider = Provider<LocationService>(
  (ref) => GeolocatorLocationService(),
);

/// 城市仓储（复用 `cities` 表，不改 schema）。
final cityRepositoryProvider = Provider<CityRepository>(
  (ref) => CityRepository(ref.watch(dbProvider)),
);

/// 城市定位/搜索业务编排。
final cityServiceProvider = Provider<CityService>(
  (ref) => CityService(
    repository: ref.watch(cityRepositoryProvider),
    location: ref.watch(locationServiceProvider),
    geocoder: ref.watch(geocodingClientProvider),
    reverseGeocoder: ref.watch(reverseGeocoderProvider),
  ),
);
