import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/core/constants/city_presets.dart';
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

  group('CityService.selectSearchResult / selectPreset', () {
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

    test('selectPreset：写预设城市并设默认', () async {
      final h = CityTestHarness.create();
      addTearDown(h.dispose);

      final city = await h.service.selectPreset(kCityPresets[2]);
      expect(city.name, '北京');
      expect(city.admArea, '北京');
      expect(city.latitude, kCityPresets[2].latitude);
      expect((await h.repository.defaultCity())?.id, city.id);
    });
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
      final preset = await h2.repository.upsertPreset(kCityPresets[1]);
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
}
