import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/data/datasources/geo/city_search_result.dart';
import 'package:student_overview/data/datasources/geo/reverse_geocoder.dart';
import 'package:student_overview/data/location/location_service.dart';

import 'city_test_support.dart';

void main() {
  group('CityService.search', () {
    test('空输入返回「请输入城市名」，不发请求', () async {
      final h = CityTestHarness.create();
      addTearDown(h.dispose);

      final outcome = await h.service.search('   ');
      expect(outcome.ok, isFalse);
      expect(outcome.isEmptyQuery, isTrue);
      expect(outcome.message, '请输入城市名');
      expect(h.geocoder.queries, isEmpty);
    });

    test('有结果返回候选（query 去空白）；无结果 ok 且 isEmptyResult', () async {
      final h = CityTestHarness.create();
      addTearDown(h.dispose);

      h.geocoder.results = const [
        CitySearchResult(
          name: '大连',
          admin1: '辽宁省',
          country: '中国',
          latitude: 38.9122,
          longitude: 121.6022,
          remoteId: '2034937',
        ),
        CitySearchResult(
          name: '大连',
          admin1: '辽宁省',
          country: '中国',
          latitude: 39.0,
          longitude: 121.7,
          remoteId: '2034938',
        ),
      ];
      final ok = await h.service.search(' 大连 ');
      expect(ok.ok, isTrue);
      expect(ok.isEmptyResult, isFalse);
      expect(ok.results, hasLength(2));
      expect(h.geocoder.queries, ['大连']);

      h.geocoder.results = const [];
      final none = await h.service.search('不存在');
      expect(none.ok, isTrue);
      expect(none.isEmptyResult, isTrue);
      expect(none.results, isEmpty);
    });

    test('网络/服务异常转中文提示', () async {
      final h = CityTestHarness.create();
      addTearDown(h.dispose);

      h.geocoder.error = const GeocodingException(kGeocodingFailureMessage);
      final failed = await h.service.search('大连');
      expect(failed.ok, isFalse);
      expect(failed.message, kGeocodingFailureMessage);
      expect(failed.message, contains('搜索失败'));

      h.geocoder.error = StateError('boom');
      final unexpected = await h.service.search('大连');
      expect(unexpected.ok, isFalse);
      expect(unexpected.message, kGeocodingFailureMessage);
    });
  });

  group('CityService.selectSearchResult', () {
    test(
      'selectSearchResult：写 cities + 设 defaultCityId；同 remoteId 再选只更新',
      () async {
        final h = CityTestHarness.create();
        addTearDown(h.dispose);

        final city = await h.service.selectSearchResult(
          const CitySearchResult(
            name: '大连',
            admin1: '辽宁省',
            country: '中国',
            latitude: 38.9122,
            longitude: 121.6022,
            timezone: 'Asia/Shanghai',
            remoteId: '2034937',
          ),
        );
        expect(city.name, '大连');
        expect(city.admArea, '辽宁省 · 中国');
        expect((await h.repository.defaultCity())?.id, city.id);

        final again = await h.service.selectSearchResult(
          const CitySearchResult(
            name: '大连市',
            admin1: '辽宁省',
            country: '中国',
            latitude: 38.92,
            longitude: 121.61,
            remoteId: '2034937',
          ),
        );
        expect(again.id, city.id);
        expect(again.name, '大连市');
        expect(await h.repository.allCities(), hasLength(1));
        expect((await h.repository.defaultCity())?.id, city.id);
      },
    );
  });

  group('CityService.useCurrentLocation', () {
    test('成功：最近城市名+省/国家+坐标写库并设默认；默认逆地理总超时 4s', () async {
      final h = CityTestHarness.create();
      addTearDown(h.dispose);
      expect(h.service.reverseTimeout, const Duration(seconds: 4));

      h.location.next = const LocationOutcome.success(
        latitude: 38.914,
        longitude: 121.614,
      );
      h.reverse.result = const ReverseGeocodeResult(
        name: '大连市',
        admin1: '辽宁省',
        country: '中国',
      );

      final outcome = await h.service.useCurrentLocation();
      expect(outcome.ok, isTrue);
      expect(outcome.fallback, isFalse);
      expect(outcome.message, '已定位：大连市');
      final city = outcome.city!;
      expect(city.name, '大连市');
      expect(city.admArea, '辽宁省 · 中国');
      expect(city.latitude, closeTo(38.914, 1e-9));
      expect(city.longitude, closeTo(121.614, 1e-9));
      expect(city.timezone, 'Asia/Shanghai');
      expect(city.remoteId, isNull);
      expect((await h.repository.defaultCity())?.id, city.id);
      expect(h.location.locateCalls, 1);
      expect(h.reverse.calls, 1);
    });

    test('逆地理失败/空名/超时 → 降级「当前位置」+ 坐标，不阻塞定位成功', () async {
      // 失败
      final h1 = CityTestHarness.create();
      h1.location.next = const LocationOutcome.success(
        latitude: 31.23,
        longitude: 121.47,
      );
      h1.reverse.error = const ReverseGeocodeException('逆地理编码失败');
      final failed = await h1.service.useCurrentLocation();
      expect(failed.ok, isTrue);
      expect(failed.fallback, isTrue);
      expect(failed.message, LocationMessages.reverseFallback);
      expect(failed.city!.name, '当前位置');
      expect(failed.city!.admArea, isNull);
      expect(failed.city!.latitude, closeTo(31.23, 1e-9));
      expect(failed.city!.longitude, closeTo(121.47, 1e-9));
      expect((await h1.repository.defaultCity())?.id, failed.city!.id);
      await h1.dispose();

      // 空名
      final h2 = CityTestHarness.create();
      h2.reverse.result = const ReverseGeocodeResult(name: '   ');
      final empty = await h2.service.useCurrentLocation();
      expect(empty.ok, isTrue);
      expect(empty.fallback, isTrue);
      expect(empty.city!.name, '当前位置');
      expect(empty.message, LocationMessages.reverseFallback);
      await h2.dispose();

      // 超时：逆地理延迟 200ms，service 只等 30ms（模拟 4s 总超时）。
      final h3 = CityTestHarness.create(
        reverseTimeout: const Duration(milliseconds: 30),
      );
      h3.reverse.delay = const Duration(milliseconds: 200);
      final timedOut = await h3.service.useCurrentLocation();
      expect(timedOut.ok, isTrue);
      expect(timedOut.fallback, isTrue);
      expect(timedOut.city!.name, '当前位置');
      expect(timedOut.city!.latitude, closeTo(38.914, 1e-9));
      expect((await h3.repository.defaultCity())?.id, timedOut.city!.id);
      // 等延迟响应落地，避免留下未完成定时器。
      await Future<void>.delayed(const Duration(milliseconds: 250));
      await h3.dispose();
    });

    test('权限被拒/永久拒绝/服务关闭/超时/失败/抛异常：对应类型+中文提示，不写库', () async {
      final scenarios = <(LocationOutcome, LocationFailureKind, String)>[
        (
          const LocationOutcome.failure(
            LocationFailureKind.denied,
            LocationMessages.denied,
          ),
          LocationFailureKind.denied,
          LocationMessages.denied,
        ),
        (
          const LocationOutcome.failure(
            LocationFailureKind.deniedForever,
            LocationMessages.deniedForever,
          ),
          LocationFailureKind.deniedForever,
          LocationMessages.deniedForever,
        ),
        (
          const LocationOutcome.failure(
            LocationFailureKind.serviceDisabled,
            LocationMessages.serviceDisabled,
          ),
          LocationFailureKind.serviceDisabled,
          LocationMessages.serviceDisabled,
        ),
        (
          const LocationOutcome.failure(
            LocationFailureKind.timeout,
            LocationMessages.timeout,
          ),
          LocationFailureKind.timeout,
          LocationMessages.timeout,
        ),
        (
          const LocationOutcome.failure(
            LocationFailureKind.failed,
            LocationMessages.failed,
          ),
          LocationFailureKind.failed,
          LocationMessages.failed,
        ),
      ];

      for (final s in scenarios) {
        final h = CityTestHarness.create();
        h.location.next = s.$1;
        final outcome = await h.service.useCurrentLocation();
        expect(outcome.ok, isFalse);
        expect(outcome.failure, s.$2);
        expect(outcome.message, s.$3);
        expect(outcome.message, isNotEmpty);
        expect(await h.repository.allCities(), isEmpty, reason: '失败不写库');
        expect(await h.repository.defaultCity(), isNull);
        expect(h.reverse.calls, 0, reason: '没拿到坐标不该调逆地理');
        await h.dispose();
      }

      // locate() 自己抛异常 → 归为 failed，中文提示，不写库。
      final h = CityTestHarness.create();
      addTearDown(h.dispose);
      h.location.error = StateError('platform channel missing');
      final thrown = await h.service.useCurrentLocation();
      expect(thrown.ok, isFalse);
      expect(thrown.failure, LocationFailureKind.failed);
      expect(thrown.message, LocationMessages.failed);
      expect(await h.repository.allCities(), isEmpty);
    });

    test('降级行再定位成功复用「当前位置」行并改名；预设近似行同样复用', () async {
      final h = CityTestHarness.create();
      addTearDown(h.dispose);
      h.location.next = const LocationOutcome.success(
        latitude: 38.914,
        longitude: 121.614,
      );
      h.reverse.error = const ReverseGeocodeException('逆地理编码失败');
      final fallback = await h.service.useCurrentLocation();
      expect(fallback.city!.name, '当前位置');

      h.reverse.error = null;
      h.reverse.result = const ReverseGeocodeResult(
        name: '大连市',
        admin1: '辽宁省',
        country: '中国',
      );
      final located = await h.service.useCurrentLocation();
      expect(located.fallback, isFalse);
      expect(located.city!.id, fallback.city!.id, reason: '同一坐标复用降级行');
      expect(located.city!.name, '大连市');
      expect(located.city!.admArea, '辽宁省 · 中国');
      expect(await h.repository.allCities(), hasLength(1));
      expect((await h.repository.defaultCity())?.name, '大连市');
      await h.dispose();

      // 预设「大连·市区」38.91/121.61 与定位 38.914/121.614 视为同一城市。
      final h2 = CityTestHarness.create();
      addTearDown(h2.dispose);
      final preset = await seedCity(
        h2.db,
        name: '大连·市区',
        admArea: '辽宁',
        latitude: 38.91,
        longitude: 121.61,
      );
      h2.location.next = const LocationOutcome.success(
        latitude: 38.914,
        longitude: 121.614,
      );
      h2.reverse.result = const ReverseGeocodeResult(
        name: '大连',
        admin1: '辽宁省',
        country: '中国',
      );
      final near = await h2.service.useCurrentLocation();
      expect(near.city!.id, preset.id);
      expect(near.city!.name, '大连');
      expect(await h2.repository.allCities(), hasLength(1));
      expect((await h2.repository.defaultCity())?.id, preset.id);
    });
  });

  group('CityService.resolveCurrentLocation / commitResolvedLocation', () {
    test('resolve：定位+逆地理成功只返回候选，不写 cities / user_profiles、不设默认', () async {
      final h = CityTestHarness.create();
      addTearDown(h.dispose);
      h.location.next = const LocationOutcome.success(
        latitude: 38.914,
        longitude: 121.614,
      );
      h.reverse.result = const ReverseGeocodeResult(
        name: '大连市',
        admin1: '辽宁省',
        country: '中国',
        timezone: 'Asia/Shanghai',
      );

      final outcome = await h.service.resolveCurrentLocation();

      expect(outcome.ok, isTrue);
      expect(outcome.fallback, isFalse);
      expect(outcome.message, '已定位：大连市');
      final resolved = outcome.resolved!;
      expect(resolved.name, '大连市');
      expect(resolved.admArea, '辽宁省 · 中国');
      expect(resolved.latitude, closeTo(38.914, 1e-9));
      expect(resolved.longitude, closeTo(121.614, 1e-9));
      expect(resolved.timezone, 'Asia/Shanghai');
      expect(resolved.remoteId, isNull);
      expect(resolved.fallback, isFalse);
      expect(h.location.locateCalls, 1);
      expect(h.reverse.calls, 1);
      expect(await h.repository.allCities(), isEmpty, reason: 'resolve 不写库');
      expect(await h.repository.defaultCity(), isNull, reason: 'resolve 不设默认');
      expect(await h.db.select(h.db.userProfiles).get(), isEmpty);
    });

    test('commit：候选写 cities + 设默认；同候选再次 commit 复用同一行', () async {
      final h = CityTestHarness.create();
      addTearDown(h.dispose);
      h.location.next = const LocationOutcome.success(
        latitude: 38.914,
        longitude: 121.614,
      );
      h.reverse.result = const ReverseGeocodeResult(
        name: '大连市',
        admin1: '辽宁省',
        country: '中国',
      );
      final resolved = (await h.service.resolveCurrentLocation()).resolved!;
      expect(await h.repository.allCities(), isEmpty);

      final city = await h.service.commitResolvedLocation(resolved);

      expect(city.name, '大连市');
      expect(city.admArea, '辽宁省 · 中国');
      expect(city.latitude, closeTo(38.914, 1e-9));
      expect(city.longitude, closeTo(121.614, 1e-9));
      expect(city.timezone, 'Asia/Shanghai');
      expect(city.remoteId, isNull);
      expect((await h.repository.defaultCity())?.id, city.id);
      final profile = await h.db.select(h.db.userProfiles).getSingle();
      expect(profile.id, 1);
      expect(profile.defaultCityId, city.id);
      expect(await h.repository.allCities(), hasLength(1));

      final again = await h.service.commitResolvedLocation(resolved);
      expect(again.id, city.id, reason: '同候选复用同一行');
      expect(await h.repository.allCities(), hasLength(1));
    });

    test('降级：resolve 返回「当前位置」候选且不写库；commit 写「当前位置」+ 坐标 + 默认', () async {
      final h = CityTestHarness.create();
      addTearDown(h.dispose);
      h.location.next = const LocationOutcome.success(
        latitude: 31.23,
        longitude: 121.47,
      );
      h.reverse.error = const ReverseGeocodeException('逆地理编码失败');

      final outcome = await h.service.resolveCurrentLocation();

      expect(outcome.ok, isTrue);
      expect(outcome.fallback, isTrue);
      expect(outcome.message, LocationMessages.reverseFallback);
      final resolved = outcome.resolved!;
      expect(resolved.name, '当前位置');
      expect(resolved.admArea, isNull);
      expect(resolved.latitude, closeTo(31.23, 1e-9));
      expect(resolved.longitude, closeTo(121.47, 1e-9));
      expect(resolved.fallback, isTrue);
      expect(await h.repository.allCities(), isEmpty, reason: 'resolve 不写库');
      expect(await h.repository.defaultCity(), isNull);

      final city = await h.service.commitResolvedLocation(resolved);

      expect(city.name, '当前位置');
      expect(city.admArea, isNull);
      expect(city.latitude, closeTo(31.23, 1e-9));
      expect(city.longitude, closeTo(121.47, 1e-9));
      expect(city.timezone, 'Asia/Shanghai');
      expect((await h.repository.defaultCity())?.id, city.id);
      expect(await h.repository.allCities(), hasLength(1));
      expect(
        (await h.db.select(h.db.userProfiles).getSingle()).defaultCityId,
        city.id,
      );
    });
  });
}
