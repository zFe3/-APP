import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/enums.dart';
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

/// 今天有没有体育课、在哪上。null = 没有体育课。
///
/// 只存在内存里：这是"今天"的事实，明天本来就该重新选一次。
/// 场馆必须由用户给——零下的室外体育课不是常态，但室内一定有供暖，
/// 两者的穿法是两套，猜错比不猜更糟。
class PeToday extends Notifier<PeVenue?> {
  @override
  PeVenue? build() => null;

  void choose(PeVenue? venue) => state = venue;
}

final peTodayProvider = NotifierProvider<PeToday, PeVenue?>(PeToday.new);

/// 今日穿搭的候选队列（第一项就是推荐的那套，后面的供「换一套」）。
///
/// 只保留**换了衣服**的候选：配件和鞋不算换了一套，否则按一下按钮看起来
/// 什么都没变。
final outfitDeckProvider = FutureProvider<List<OutfitRecommendation>>((ref) async {
  final result = await ref.watch(weatherProvider.future);
  if (result == null || !result.hasData) return const [];

  final rows = await ref.watch(wardrobeRowsProvider.future);
  if (rows.isEmpty) return const [];
  final shoes = await ref.watch(shoeRowsProvider.future);
  final peVenue = ref.watch(peTodayProvider);

  return const OutfitService().recommendAll(
    digest: WeatherDigest.from(result.weather!),
    wardrobe: rows.map(clothingToDomain).toList(),
    shoes: shoes.map(shoeToDomain).toList(),
    activity: peVenue == null ? Activity.lesson : Activity.pe,
    peVenue: peVenue,
  );
});

/// 今日穿搭；null 表示"还算不出来"（没天气或衣柜为空）
final outfitProvider = FutureProvider<OutfitRecommendation?>((ref) async {
  final deck = await ref.watch(outfitDeckProvider.future);
  return deck.isEmpty ? null : deck.first;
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
