import 'package:drift/drift.dart';

import '../../core/constants/city_presets.dart';
import '../datasources/geo/city_search_result.dart';
import '../db/app_database.dart';

/// 城市写库的唯一入口（复用 `cities` 表，不改 schema，仍 v9）。
///
/// 去重规则（R18 已定）：
/// 1. 同 `remoteId`（Open-Meteo 地点 id）直接复用；
/// 2. 同名且 `admArea` 不冲突（相同或一方为空）视为同一城市——同名不同省
///    （如辽宁朝阳 / 北京朝阳）会各自成行，保证「同名城市能区分」；
/// 3. 坐标近似（纬度、经度各差 ≤0.1°）视为同一地点，复用并更新名称/坐标。
class CityRepository {
  CityRepository(this.db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase db;
  final DateTime Function() _clock;

  /// 坐标近似阈值（度）。0.1° 约 11km：覆盖同城不同定位点，又不会把相邻
  /// 城市混成一个。
  static const double coordinateTolerance = 0.1;

  /// 逆地理失败时降级用的固定城市行名称。
  static const String currentPositionName = '当前位置';

  static const String defaultTimezone = 'Asia/Shanghai';

  /// 当前默认城市；没有档案或未设默认时返回 null。
  Future<City?> defaultCity() async {
    final profile = await (db.select(
      db.userProfiles,
    )..where((t) => t.id.equals(1))).getSingleOrNull();
    final cityId = profile?.defaultCityId;
    if (cityId == null) return null;
    return cityById(cityId);
  }

  Future<City?> cityById(int id) async {
    return (db.select(
      db.cities,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<City>> allCities() async {
    return (db.select(
      db.cities,
    )..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
  }

  /// 写入/复用一条搜索选中的城市（按 remoteId / 同名同省 / 近似坐标去重）。
  Future<City> upsertSearchResult(CitySearchResult result) {
    return _upsertCandidate(
      name: result.name,
      admArea: result.admArea.isEmpty ? null : result.admArea,
      latitude: result.latitude,
      longitude: result.longitude,
      timezone: result.timezone,
      remoteId: result.remoteId,
    );
  }

  /// 写入/复用一条 GPS 逆地理得到的城市（坐标近似去重）。
  Future<City> upsertLocatedCity({
    required String name,
    String? admArea,
    required double latitude,
    required double longitude,
    String? timezone,
    String? remoteId,
  }) {
    return _upsertCandidate(
      name: name,
      admArea: admArea,
      latitude: latitude,
      longitude: longitude,
      timezone: timezone,
      remoteId: remoteId,
    );
  }

  /// 写入/复用一条内置预设城市（设置页「保存」用；与搜索/GPS 共用去重）。
  Future<City> upsertPreset(CityPreset preset) {
    return _upsertCandidate(
      name: preset.name,
      admArea: preset.admArea,
      latitude: preset.latitude,
      longitude: preset.longitude,
      timezone: null,
      remoteId: null,
    );
  }

  /// 逆地理失败/超时的降级：复用 name='当前位置' 的固定行并更新坐标。
  ///
  /// 不复用真实城市行：用户可能只是暂时没网/没识别出城市名，不应把已有的
  /// 「大连」行改成「当前位置」。
  Future<City> upsertCurrentPositionFallback({
    required double latitude,
    required double longitude,
    String timezone = defaultTimezone,
  }) async {
    final existing =
        await (db.select(db.cities)
              ..where((t) => t.name.equals(currentPositionName))
              ..orderBy([(t) => OrderingTerm.asc(t.id)])
              ..limit(1))
            .getSingleOrNull();
    if (existing != null) {
      await (db.update(
        db.cities,
      )..where((t) => t.id.equals(existing.id))).write(
        CitiesCompanion(
          latitude: Value(latitude),
          longitude: Value(longitude),
          timezone: Value(timezone),
        ),
      );
      return (await cityById(existing.id))!;
    }
    final id = await db
        .into(db.cities)
        .insert(
          CitiesCompanion.insert(
            name: currentPositionName,
            latitude: latitude,
            longitude: longitude,
            timezone: Value(timezone),
            createdAt: _clock(),
          ),
        );
    return (await cityById(id))!;
  }

  /// 把 `user_profiles.default_city_id` 指向 [cityId]；没有档案则插入 id=1。
  Future<void> setDefaultCity(int cityId) async {
    final now = _clock();
    await db.transaction(() async {
      final profile = await (db.select(
        db.userProfiles,
      )..where((t) => t.id.equals(1))).getSingleOrNull();
      if (profile == null) {
        await db
            .into(db.userProfiles)
            .insert(
              UserProfilesCompanion.insert(
                id: const Value(1),
                defaultCityId: Value(cityId),
                createdAt: now,
                updatedAt: now,
              ),
            );
      } else {
        await (db.update(db.userProfiles)..where((t) => t.id.equals(1))).write(
          UserProfilesCompanion(
            defaultCityId: Value(cityId),
            updatedAt: Value(now),
          ),
        );
      }
    });
  }

  Future<City> _upsertCandidate({
    required String name,
    String? admArea,
    required double latitude,
    required double longitude,
    String? timezone,
    String? remoteId,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError.value(name, 'name', '城市名不能为空');
    }
    final normalizedArea = _normalizeArea(admArea);
    final all = await allCities();

    City? match;

    // 1) remoteId 相同：Geocoding 的同一个地点，直接复用。
    if (remoteId != null && remoteId.trim().isNotEmpty) {
      for (final c in all) {
        if (c.remoteId == remoteId) {
          match = c;
          break;
        }
      }
    }

    // 2) 同名 + admArea 不冲突（优先完全一致）。
    if (match == null) {
      City? sameNameFallback;
      for (final c in all) {
        if (c.name != trimmedName) continue;
        final existingArea = _normalizeArea(c.admArea);
        if (normalizedArea == null ||
            existingArea == null ||
            normalizedArea == existingArea) {
          if (normalizedArea != null && existingArea == normalizedArea) {
            match = c;
            break;
          }
          sameNameFallback ??= c;
        }
      }
      match ??= sameNameFallback;
    }

    // 3) 坐标近似：取最近的一行（覆盖预设城市与「当前位置」固定行）。
    if (match == null) {
      double? best;
      for (final c in all) {
        final dLat = (c.latitude - latitude).abs();
        final dLon = (c.longitude - longitude).abs();
        if (dLat <= coordinateTolerance && dLon <= coordinateTolerance) {
          final d = dLat + dLon;
          if (best == null || d < best) {
            best = d;
            match = c;
          }
        }
      }
    }

    if (match != null) {
      await (db.update(db.cities)..where((t) => t.id.equals(match!.id))).write(
        CitiesCompanion(
          name: Value(trimmedName),
          admArea: Value(admArea ?? match.admArea),
          latitude: Value(latitude),
          longitude: Value(longitude),
          timezone: Value(timezone ?? match.timezone),
          remoteId: Value(remoteId ?? match.remoteId),
        ),
      );
      return (await cityById(match.id))!;
    }

    final id = await db
        .into(db.cities)
        .insert(
          CitiesCompanion.insert(
            name: trimmedName,
            admArea: Value(admArea),
            latitude: latitude,
            longitude: longitude,
            timezone: Value(timezone ?? defaultTimezone),
            remoteId: Value(remoteId),
            createdAt: _clock(),
          ),
        );
    return (await cityById(id))!;
  }

  static String? _normalizeArea(String? area) {
    if (area == null) return null;
    final s = area.replaceAll(RegExp(r'[\s·,，]'), '').toLowerCase();
    return s.isEmpty ? null : s;
  }
}
