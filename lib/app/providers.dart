import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/datasources/weather/weather_clients.dart';
import '../data/db/app_database.dart';
import '../data/repositories/wardrobe_repository.dart';
import '../data/repositories/weather_repository.dart';
import '../data/secure_key_store.dart';
import '../data/weather_service.dart';
import '../domain/outfit_service.dart';
import '../domain/weather_digest.dart';

final dbProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// 用接口类型暴露，测试里可替换成内存实现（secure storage 在单测里没有平台通道）
final credentialStoreProvider = Provider<CredentialStore>(
  (ref) => SecureKeyStore(),
);

final weatherRepositoryProvider = Provider<WeatherRepository>(
  (ref) => WeatherRepository(
    db: ref.watch(dbProvider),
    service: WeatherService(reference: OpenMeteoClient()),
  ),
);

final wardrobeRepositoryProvider = Provider<WardrobeRepository>(
  (ref) => WardrobeRepository(ref.watch(dbProvider)),
);

/// UI 用（需要行 id 做删除）
final wardrobeRowsProvider = FutureProvider<List<Clothing>>(
  (ref) => ref.watch(wardrobeRepositoryProvider).rows(),
);

final shoeRowsProvider = FutureProvider<List<Shoe>>(
  (ref) => ref.watch(wardrobeRepositoryProvider).shoeRows(),
);

/// 今日穿搭；null 表示"还算不出来"（没天气或衣柜为空）
final outfitProvider = FutureProvider<OutfitRecommendation?>((ref) async {
  final result = await ref.watch(weatherProvider.future);
  if (result == null || !result.hasData) return null;

  final rows = await ref.watch(wardrobeRowsProvider.future);
  if (rows.isEmpty) return null;
  final shoes = await ref.watch(shoeRowsProvider.future);

  return const OutfitService().recommend(
    digest: WeatherDigest.from(result.weather!),
    wardrobe: rows.map(clothingToDomain).toList(),
    shoes: shoes.map(shoeToDomain).toList(),
  );
});

/// 单行用户档案；null 表示还没走完引导
final profileProvider = FutureProvider<UserProfile?>((ref) async {
  final db = ref.watch(dbProvider);
  final rows = await db.select(db.userProfiles).get();
  return rows.isEmpty ? null : rows.first;
});

final defaultCityProvider = FutureProvider<City?>((ref) async {
  final profile = await ref.watch(profileProvider.future);
  final cityId = profile?.defaultCityId;
  if (cityId == null) return null;
  final db = ref.watch(dbProvider);
  return (db.select(db.cities)..where((t) => t.id.equals(cityId)))
      .getSingleOrNull();
});

final credentialsProvider = FutureProvider<WeatherCredentials?>(
  (ref) => ref.watch(credentialStoreProvider).read(),
);

/// 首页的天气：null 表示还没选城市
final weatherProvider = FutureProvider<WeatherLoadResult?>((ref) async {
  final city = await ref.watch(defaultCityProvider.future);
  if (city == null) return null;
  final creds = await ref.watch(credentialsProvider.future);
  final repo = ref.watch(weatherRepositoryProvider);
  return repo.load(
    city: city,
    qweather: creds == null ? null : QWeatherClient(credentials: creds),
  );
});
