import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/core/constants/city_presets.dart';
import 'package:student_overview/data/datasources/geo/city_search_result.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/city_repository.dart';

import 'city_test_support.dart';

void main() {
  late AppDatabase db;
  late CityRepository repo;
  final now = DateTime(2026, 12, 21, 9);

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = CityRepository(db, clock: () => now);
  });

  tearDown(() => db.close());

  CitySearchResult searchResult({
    String name = '大连',
    String? admin1 = '辽宁省',
    String? country = '中国',
    double latitude = 38.9122,
    double longitude = 121.6022,
    String? timezone = 'Asia/Shanghai',
    String? remoteId = '2034937',
  }) => CitySearchResult(
    name: name,
    admin1: admin1,
    country: country,
    latitude: latitude,
    longitude: longitude,
    timezone: timezone,
    remoteId: remoteId,
  );

  test('新搜索城市：插入 cities 行，admArea=省 · 国家，保留时区/remoteId', () async {
    final city = await repo.upsertSearchResult(searchResult());

    expect(city.name, '大连');
    expect(city.admArea, '辽宁省 · 中国');
    expect(city.latitude, closeTo(38.9122, 1e-9));
    expect(city.longitude, closeTo(121.6022, 1e-9));
    expect(city.timezone, 'Asia/Shanghai');
    expect(city.remoteId, '2034937');
    expect(city.createdAt, now);
    expect(await repo.allCities(), hasLength(1));
  });

  test('相同 remoteId 再次写入：复用并更新，不重复插行', () async {
    final first = await repo.upsertSearchResult(searchResult());
    final second = await repo.upsertSearchResult(
      searchResult(
        name: '大连市',
        latitude: 38.92,
        longitude: 121.61,
        timezone: 'Asia/Shanghai',
      ),
    );

    expect(second.id, first.id);
    expect(second.name, '大连市');
    expect(second.latitude, closeTo(38.92, 1e-9));
    expect(await repo.allCities(), hasLength(1));
  });

  test('同名同省复用（即使坐标超出近似阈值）；同名不同省各自成行', () async {
    final first = await repo.upsertSearchResult(
      searchResult(
        name: '朝阳',
        admin1: '辽宁省',
        latitude: 41.57,
        longitude: 120.45,
        remoteId: '1001',
      ),
    );

    // 同名 + 同 admArea：即使坐标差 >0.1° 也按同一城市复用。
    final sameArea = await repo.upsertSearchResult(
      searchResult(
        name: '朝阳',
        admin1: '辽宁省',
        latitude: 41.90,
        longitude: 120.90,
        remoteId: '1002',
      ),
    );
    expect(sameArea.id, first.id);
    expect(sameArea.remoteId, '1002');
    expect(await repo.allCities(), hasLength(1));

    // 同名不同省（北京朝阳）：必须新建一行，保证同名城市能区分。
    final otherArea = await repo.upsertSearchResult(
      searchResult(
        name: '朝阳',
        admin1: '北京市',
        latitude: 39.92,
        longitude: 116.44,
        remoteId: '1003',
      ),
    );
    expect(otherArea.id, isNot(first.id));
    expect(otherArea.admArea, '北京市 · 中国');
    final all = await repo.allCities();
    expect(all, hasLength(2));
    expect(all.map((c) => c.name), everyElement('朝阳'));
    expect(all.map((c) => c.admArea).toSet(), {'辽宁省 · 中国', '北京市 · 中国'});
  });

  test('坐标近似去重：复用已有预设行并更新名称/坐标/省份', () async {
    final preset = await seedCity(
      db,
      name: '大连·凌水',
      admArea: '辽宁',
      latitude: 38.95,
      longitude: 121.58,
    );

    final located = await repo.upsertLocatedCity(
      name: '大连',
      admArea: '辽宁省 · 中国',
      latitude: 38.914,
      longitude: 121.614,
    );

    expect(located.id, preset.id, reason: '同城不同定位点应复用同一行');
    expect(located.name, '大连');
    expect(located.admArea, '辽宁省 · 中国');
    expect(located.latitude, closeTo(38.914, 1e-9));
    expect(located.longitude, closeTo(121.614, 1e-9));
    expect(await repo.allCities(), hasLength(1));
  });

  test('坐标超出阈值（>0.1°）视为不同城市，新建一行', () async {
    await repo.upsertLocatedCity(
      name: '大连',
      admArea: '辽宁省 · 中国',
      latitude: 38.914,
      longitude: 121.614,
    );
    final beijing = await repo.upsertLocatedCity(
      name: '北京',
      admArea: '北京市 · 中国',
      latitude: 39.9042,
      longitude: 116.4074,
    );

    expect(beijing.name, '北京');
    expect(await repo.allCities(), hasLength(2));
  });

  test('逆地理降级：复用 name=当前位置 固定行并更新坐标', () async {
    final first = await repo.upsertCurrentPositionFallback(
      latitude: 31.23,
      longitude: 121.47,
    );
    expect(first.name, CityRepository.currentPositionName);
    expect(first.admArea, isNull);
    expect(first.remoteId, isNull);
    expect(first.timezone, 'Asia/Shanghai');

    final second = await repo.upsertCurrentPositionFallback(
      latitude: 39.90,
      longitude: 116.41,
    );
    expect(second.id, first.id, reason: '固定行复用，不随坐标变化新增');
    expect(second.latitude, closeTo(39.90, 1e-9));
    expect(second.longitude, closeTo(116.41, 1e-9));
    expect(await repo.allCities(), hasLength(1));
  });

  test('预设城市写入：首次插入；再次保存/搜索后保存复用同一行', () async {
    final preset = kCityPresets[2]; // 北京
    final first = await repo.upsertPreset(preset);
    expect(first.name, '北京');
    expect(first.admArea, '北京');
    expect(first.latitude, preset.latitude);
    expect(first.longitude, preset.longitude);
    expect(first.timezone, 'Asia/Shanghai');
    expect(first.remoteId, isNull);

    final second = await repo.upsertPreset(preset);
    expect(second.id, first.id);
    expect(await repo.allCities(), hasLength(1));

    // 先搜索过北京（admArea=北京市 · 中国），再保存预设北京：按坐标复用同一行。
    final searched = await repo.upsertSearchResult(
      searchResult(
        name: '北京',
        admin1: '北京市',
        latitude: 39.9042,
        longitude: 116.4074,
        remoteId: '1816670',
      ),
    );
    expect(searched.id, first.id);
    final saved = await repo.upsertPreset(preset);
    expect(saved.id, first.id);
    expect(saved.name, '北京');
    expect(saved.admArea, '北京');
    expect(await repo.allCities(), hasLength(1));
  });

  test('setDefaultCity：无档案时插入 id=1；有档案时更新并保留提醒设置；defaultCity 查询', () async {
    expect(await repo.defaultCity(), isNull, reason: '没有档案时应为 null');
    final a = await repo.upsertPreset(kCityPresets[0]);
    final b = await repo.upsertPreset(kCityPresets[2]);

    await repo.setDefaultCity(a.id);
    var profile = await db.select(db.userProfiles).getSingle();
    expect(profile.id, 1);
    expect(profile.defaultCityId, a.id);
    expect((await repo.defaultCity())?.name, '大连·凌水');

    // 已有档案（带提醒设置）时更新 default_city_id，不能丢通知设置。
    await (db.update(db.userProfiles)..where((t) => t.id.equals(1))).write(
      const UserProfilesCompanion(
        notifyEnabled: Value(true),
        notifyHour: Value(6),
        notifyMinute: Value(30),
      ),
    );
    await repo.setDefaultCity(b.id);
    profile = await db.select(db.userProfiles).getSingle();
    expect(profile.defaultCityId, b.id);
    expect(profile.notifyEnabled, isTrue);
    expect(profile.notifyHour, 6);
    expect(profile.notifyMinute, 30);
    expect((await repo.defaultCity())?.name, '北京');
    expect(await db.select(db.userProfiles).get(), hasLength(1));
  });
}
