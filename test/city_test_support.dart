import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/city_providers.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/city_service.dart';
import 'package:student_overview/data/datasources/geo/city_search_result.dart';
import 'package:student_overview/data/datasources/geo/reverse_geocoder.dart';
import 'package:student_overview/data/datasources/weather/hourly_point.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/location/location_service.dart';
import 'package:student_overview/data/repositories/city_repository.dart';
import 'package:student_overview/data/repositories/weather_repository.dart';
import 'package:student_overview/domain/outfit_service.dart';
import 'package:student_overview/domain/weather_merger.dart';
import 'package:student_overview/features/settings/settings_page.dart';

import 'support/reminder_fakes.dart';

/// 内存定位服务：记录调用，可配置返回/挂起（测 loading 状态）。
class FakeLocationService implements LocationService {
  LocationOutcome next = LocationOutcome.success(
    latitude: 38.914,
    longitude: 121.614,
  );

  /// 非空时 `locate()` 挂起，等测试手动 complete。
  Completer<LocationOutcome>? pending;

  /// 非空时 `locate()` 直接抛出（模拟平台异常）。
  Object? error;

  int locateCalls = 0;
  int openAppSettingsCalls = 0;
  int openLocationSettingsCalls = 0;
  bool openAppSettingsResult = true;
  bool openLocationSettingsResult = true;

  @override
  Future<LocationOutcome> locate() {
    locateCalls++;
    final e = error;
    if (e != null) return Future<LocationOutcome>.error(e);
    final p = pending;
    if (p != null) return p.future;
    return Future.value(next);
  }

  @override
  Future<bool> openAppSettings() async {
    openAppSettingsCalls++;
    return openAppSettingsResult;
  }

  @override
  Future<bool> openLocationSettings() async {
    openLocationSettingsCalls++;
    return openLocationSettingsResult;
  }
}

/// 假逆地理：可返回结果、抛异常或延迟（延迟用于测超时降级）。
class FakeReverseGeocoder implements ReverseGeocoder {
  ReverseGeocodeResult result = const ReverseGeocodeResult(
    name: '大连市',
    admin1: '辽宁省',
    country: '中国',
  );
  Object? error;
  Duration? delay;
  int calls = 0;

  @override
  Future<ReverseGeocodeResult> lookup(double latitude, double longitude) async {
    calls++;
    final d = delay;
    if (d != null) await Future<void>.delayed(d);
    final e = error;
    if (e != null) throw e;
    return result;
  }
}

/// 假地理编码：可返回候选或抛异常。
class FakeGeocodingClient implements GeocodingClient {
  List<CitySearchResult> results = const [];
  Object? error;
  final List<String> queries = [];

  @override
  Future<List<CitySearchResult>> search(String query) async {
    queries.add(query);
    final e = error;
    if (e != null) throw e;
    return results;
  }
}

/// 单测用的装配：内存库 + CityRepository + 假定位/逆地理/地理编码 + CityService。
class CityTestHarness {
  CityTestHarness._(
    this.db,
    this.repository,
    this.location,
    this.reverse,
    this.geocoder,
    this.service,
  );

  factory CityTestHarness.create({
    AppDatabase? db,
    FakeLocationService? location,
    FakeReverseGeocoder? reverse,
    FakeGeocodingClient? geocoder,
    Duration reverseTimeout = const Duration(seconds: 4),
  }) {
    final database = db ?? AppDatabase.forTesting(NativeDatabase.memory());
    final repo = CityRepository(
      database,
      clock: () => DateTime(2026, 12, 21, 9),
    );
    final loc = location ?? FakeLocationService();
    final rev = reverse ?? FakeReverseGeocoder();
    final geo = geocoder ?? FakeGeocodingClient();
    return CityTestHarness._(
      database,
      repo,
      loc,
      rev,
      geo,
      CityService(
        repository: repo,
        location: loc,
        geocoder: geo,
        reverseGeocoder: rev,
        reverseTimeout: reverseTimeout,
      ),
    );
  }

  final AppDatabase db;
  final CityRepository repository;
  final FakeLocationService location;
  final FakeReverseGeocoder reverse;
  final FakeGeocodingClient geocoder;
  final CityService service;

  Future<void> dispose() => db.close();
}

/// 插入一条用户档案（可带默认城市、可开每日提醒）。
Future<void> seedProfile(
  AppDatabase db, {
  int? defaultCityId,
  bool notifyEnabled = true,
  int hour = 7,
  int minute = 0,
}) async {
  final t = DateTime(2026, 12, 21, 6, 40);
  await db
      .into(db.userProfiles)
      .insert(
        UserProfilesCompanion.insert(
          id: const Value(1),
          defaultCityId: Value(defaultCityId),
          notifyEnabled: Value(notifyEnabled),
          notifyHour: Value(hour),
          notifyMinute: Value(minute),
          createdAt: t,
          updatedAt: t,
        ),
      );
}

/// 插入一条城市行（测试预设/已有城市）。
Future<City> seedCity(
  AppDatabase db, {
  required String name,
  String? admArea,
  required double latitude,
  required double longitude,
  String? remoteId,
}) async {
  final id = await db
      .into(db.cities)
      .insert(
        CitiesCompanion.insert(
          name: name,
          admArea: Value(admArea),
          latitude: latitude,
          longitude: longitude,
          remoteId: Value(remoteId),
          createdAt: DateTime(2026, 12, 21, 6, 40),
        ),
      );
  return (db.select(db.cities)..where((c) => c.id.equals(id))).getSingle();
}

/// 首页同款假天气：让被 override 的 weatherProvider 有内容可返回。
WeatherLoadResult probeWeather() {
  final hours = [
    for (final h in [8, 12, 18])
      HourlyPoint(
        localTime: DateTime(2026, 12, 21, h),
        tempC: -8,
        feelsC: -10,
        humidityPct: 45,
        windScale: 3,
        windSpeedMs: 5,
        precipProbPct: 20,
      ),
  ];
  return WeatherLoadResult(
    status: WeatherLoadStatus.fresh,
    weather: MergedWeather(
      hours: hours,
      feelsUsed: -10,
      feelsRef: -10,
      feelsQw: -10,
      sourceDelta: 0,
      tempDelta: 0,
      confidence: Confidence.high,
      mode: WeatherSourceMode.singleOpenMeteo,
      notes: const [],
    ),
    age: Duration.zero,
  );
}

/// 记录 weatherProvider / outfitDeckProvider 被重算的次数。
class CityProbeCalls {
  int weather = 0;
  int outfit = 0;
}

/// 挂一个常驻监听者，让 weather/outfit 在 invalidate 后真的重算。
class CityProbe extends ConsumerWidget {
  const CityProbe({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(defaultCityProvider);
    ref.watch(weatherProvider);
    ref.watch(outfitDeckProvider);
    return const SizedBox.shrink();
  }
}

/// 泵起设置页 + 城市服务依赖 + 探针；返回 weather/outfit 重算计数。
///
/// [largeSurface] 为 true 时把测试窗口加高到 800x1600，让底部城市卡片
/// 直接可见；为 false 时用默认 800x600（验证无 overflow / 可滚动）。
Future<CityProbeCalls> pumpSettingsWithCity(
  WidgetTester tester, {
  required AppDatabase db,
  required FakeCredentialStore store,
  required FakeReminderPlatform platform,
  required FakeLocationService location,
  required ReverseGeocoder reverseGeocoder,
  required GeocodingClient geocodingClient,
  bool largeSurface = true,
}) async {
  if (largeSurface) {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }
  final calls = CityProbeCalls();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        dbProvider.overrideWithValue(db),
        credentialStoreProvider.overrideWithValue(store),
        reminderPlatformProvider.overrideWithValue(platform),
        locationServiceProvider.overrideWithValue(location),
        reverseGeocoderProvider.overrideWithValue(reverseGeocoder),
        geocodingClientProvider.overrideWithValue(geocodingClient),
        weatherProvider.overrideWith((ref) async {
          calls.weather++;
          final city = await ref.watch(defaultCityProvider.future);
          if (city == null) return null;
          return probeWeather();
        }),
        outfitDeckProvider.overrideWith((ref) async {
          calls.outfit++;
          await ref.watch(weatherProvider.future);
          return const <OutfitRecommendation>[];
        }),
      ],
      child: MaterialApp(
        home: Column(
          children: const [
            Expanded(child: SettingsPage()),
            CityProbe(),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return calls;
}
