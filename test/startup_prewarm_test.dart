import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/app/startup_prewarm.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/weather_repository.dart';
import 'package:student_overview/domain/outfit_service.dart';

/// R19 补丁 W3：冷启动预热（`_prewarmCachedMorning`）不阻塞 `runApp`。
///
/// 覆盖四类契约：
/// 1. 正常 cachedFresh 路径仍「先预热完再返回」（保留首帧直接是数据的收益）；
/// 2. 某个 future 永不完成时，在超时内返回且不抛、只打超时日志；
/// 3. 预热链里的异常被吞、只打日志、不抛；
/// 4. 根因回归：`container.read(provider.future)` 之后 provider 无活跃监听，
///    body 运行期间依赖变化会把它 invalidate 但不会重建 → future 永不完成；
///    临时监听能修复它（`prewarmCachedMorning` 用 `container.listen` 保活）。
void main() {
  final now = DateTime(2026, 12, 25, 8);

  LatestWeatherCache cache(WeatherLoadStatus status) => LatestWeatherCache(
    result: WeatherLoadResult(status: status),
    observedFor: DateTime(2026, 12, 25),
    fetchedAt: now,
  );

  UserProfile profile() => UserProfile(
    id: 1,
    tempUnit: 'C',
    tempBiasC: 0,
    defaultCityId: 1,
    notifyEnabled: true,
    notifyHour: 7,
    notifyMinute: 0,
    algoVersion: 'v2',
    guideVersion: 1,
    createdAt: now,
    updatedAt: now,
  );

  City city() => City(
    id: 1,
    name: '北京',
    latitude: 39.9,
    longitude: 116.4,
    timezone: 'Asia/Shanghai',
    createdAt: now,
  );

  const cachedWeather = WeatherLoadResult(
    status: WeatherLoadStatus.cachedFresh,
  );

  overrides({
    LatestWeatherCache? cached,
    Future<WeatherLoadResult?> Function(Ref ref)? weather,
    Future<List<OutfitRecommendation>> Function(Ref ref)? deck,
  }) {
    return [
      profileProvider.overrideWith((ref) async => profile()),
      defaultCityProvider.overrideWith((ref) async => city()),
      weatherRepositoryProvider.overrideWithValue(
        _FakeWeatherRepository(cached),
      ),
      weatherProvider.overrideWith(weather ?? (ref) async => cachedWeather),
      outfitDeckProvider.overrideWith(
        deck ?? (ref) async => const <OutfitRecommendation>[],
      ),
    ];
  }

  group('prewarmCachedMorning 编排', () {
    test('cachedFresh 正常路径：等天气与穿搭都算完才返回（保留先预热收益）', () async {
      final logs = <String>[];
      var weatherDone = false;
      var deckDone = false;
      final container = ProviderContainer(
        overrides: overrides(
          cached: cache(WeatherLoadStatus.cachedFresh),
          weather: (ref) async {
            await Future<void>.delayed(const Duration(milliseconds: 20));
            weatherDone = true;
            return cachedWeather;
          },
          deck: (ref) async {
            await Future<void>.delayed(const Duration(milliseconds: 30));
            deckDone = true;
            return const <OutfitRecommendation>[];
          },
        ),
      );
      addTearDown(container.dispose);

      final stopwatch = Stopwatch()..start();
      await prewarmCachedMorning(
        container,
        timeout: const Duration(seconds: 2),
        log: logs.add,
      );
      stopwatch.stop();

      expect(weatherDone, isTrue);
      expect(deckDone, isTrue);
      // 两个 future 串行完成（20ms + 30ms），返回时都已落地。
      expect(stopwatch.elapsedMilliseconds, greaterThanOrEqualTo(40));
      expect(
        logs.where((line) => line.contains('morning prewarm done')),
        hasLength(1),
      );
      expect(logs.where((line) => line.contains('timed out')), isEmpty);
      expect(logs.where((line) => line.contains('skipped')), isEmpty);

      // 缓存不是 cachedFresh（旧缓存/没有缓存）：直接早退，不联网、不触发
      // 天气与穿搭，也不打 done/timeout/skip 日志（保留「旧缓存不拖启动」语义）。
      for (final status in [WeatherLoadStatus.cachedStale, null]) {
        final earlyLogs = <String>[];
        var weatherCalled = false;
        var deckCalled = false;
        final earlyContainer = ProviderContainer(
          overrides: overrides(
            cached: status == null ? null : cache(status),
            weather: (ref) async {
              weatherCalled = true;
              return cachedWeather;
            },
            deck: (ref) async {
              deckCalled = true;
              return const <OutfitRecommendation>[];
            },
          ),
        );
        addTearDown(earlyContainer.dispose);

        await prewarmCachedMorning(
          earlyContainer,
          timeout: const Duration(seconds: 1),
          log: earlyLogs.add,
        );

        expect(weatherCalled, isFalse, reason: 'status=$status');
        expect(deckCalled, isFalse, reason: 'status=$status');
        expect(earlyLogs, isEmpty, reason: 'status=$status');
      }
    });

    test('某个 future 永不完成：在超时内返回、不抛、只打超时日志', () async {
      final logs = <String>[];
      final never = Completer<List<OutfitRecommendation>>();
      var weatherDone = false;
      final container = ProviderContainer(
        overrides: overrides(
          cached: cache(WeatherLoadStatus.cachedFresh),
          weather: (ref) async {
            weatherDone = true;
            return cachedWeather;
          },
          deck: (ref) => never.future,
        ),
      );
      addTearDown(container.dispose);

      final stopwatch = Stopwatch()..start();
      await prewarmCachedMorning(
        container,
        timeout: const Duration(milliseconds: 120),
        log: logs.add,
      );
      stopwatch.stop();

      expect(weatherDone, isTrue);
      expect(stopwatch.elapsedMilliseconds, greaterThanOrEqualTo(100));
      expect(stopwatch.elapsedMilliseconds, lessThan(1500));
      expect(
        logs.where((line) => line.contains('timed out after 120ms')),
        hasLength(1),
      );
      expect(logs.where((line) => line.contains('skipped')), isEmpty);
      expect(logs.where((line) => line.contains('done in')), isEmpty);
    });

    test('预热链任意一步抛异常：被吞掉、只打日志、不抛', () async {
      for (final stage in ['weather', 'deck']) {
        final logs = <String>[];
        var deckCalled = false;
        final container = ProviderContainer(
          overrides: overrides(
            cached: cache(WeatherLoadStatus.cachedFresh),
            weather: (ref) async {
              if (stage == 'weather') throw StateError('weather boom');
              return cachedWeather;
            },
            deck: (ref) async {
              deckCalled = true;
              if (stage == 'deck') throw StateError('deck boom');
              return const <OutfitRecommendation>[];
            },
          ),
        );
        addTearDown(container.dispose);

        // 不抛：预热的异常只记录日志，不能拦着 runApp。
        await prewarmCachedMorning(
          container,
          timeout: const Duration(seconds: 2),
          log: logs.add,
        );

        final skipped = logs
            .where((line) => line.contains('morning prewarm skipped'))
            .toList();
        expect(skipped, hasLength(1), reason: 'stage=$stage');
        expect(skipped.single, contains('$stage boom'));
        expect(logs.where((line) => line.contains('done in')), isEmpty);
        if (stage == 'weather') {
          // 天气就失败时不该再继续算穿搭。
          expect(deckCalled, isFalse);
        } else {
          expect(deckCalled, isTrue);
        }
      }
    });
  });

  group('根因：paused provider 的 future 不完成（Riverpod 3.5 语义）', () {
    /// 构造最小依赖图（不碰 DB/插件）：
    /// - `asyncSource`：异步 FutureProvider（对应 scheduleSlotsProvider）；
    /// - `syncDep`：同步 Provider watch 它（对应 todayPeProvider）；
    /// - `deckLike`：FutureProvider，先 await 一次再 watch `syncDep`，随后
    ///   还有一段更长的工作（对应 outfitDeckProvider 在 body 里 watch
    ///   todayPeProvider 后继续 biasFor/落库）。
    ///
    /// 返回的 record 里 `releaseFirstBody` 用于让第一轮 body 收尾。
    ({
      FutureProvider<String> asyncSource,
      Provider<String?> syncDep,
      FutureProvider<int> deckLike,
      Completer<String> source,
      Completer<void> firstWatch,
      Completer<void> releaseFirstBody,
      int Function() bodyRuns,
      ProviderContainer container,
    })
    buildGraph() {
      final source = Completer<String>();
      final firstWatch = Completer<void>();
      final releaseFirstBody = Completer<void>();
      var bodyRuns = 0;
      final asyncSource = FutureProvider<String>((ref) => source.future);
      final syncDep = Provider<String?>(
        (ref) => ref.watch(asyncSource).value,
      );
      final deckLike = FutureProvider<int>((ref) async {
        bodyRuns++;
        // 先 await 一次：与真实 outfitDeckProvider 一样，body 先挂起，等
        // container.read(.future) 的临时监听关闭之后才去 watch 同步依赖。
        await Future<void>.delayed(Duration.zero);
        ref.watch(syncDep);
        if (bodyRuns == 1) {
          firstWatch.complete();
          await releaseFirstBody.future;
        }
        return 1;
      });
      final container = ProviderContainer();
      addTearDown(container.dispose);
      return (
        asyncSource: asyncSource,
        syncDep: syncDep,
        deckLike: deckLike,
        source: source,
        firstWatch: firstWatch,
        releaseFirstBody: releaseFirstBody,
        bodyRuns: () => bodyRuns,
        container: container,
      );
    }

    /// 让 syncDep 由 null → 'x'，即「body 运行期间依赖变化」。
    Future<void> bumpDependency(
      ({
        FutureProvider<String> asyncSource,
        Provider<String?> syncDep,
        FutureProvider<int> deckLike,
        Completer<String> source,
        Completer<void> firstWatch,
        Completer<void> releaseFirstBody,
        int Function() bodyRuns,
        ProviderContainer container,
      }) graph,
    ) async {
      final syncChanged = Completer<void>();
      final watcher = graph.container.listen(graph.syncDep, (prev, next) {
        if (prev != next && !syncChanged.isCompleted) syncChanged.complete();
      });
      addTearDown(watcher.close);
      graph.source.complete('x');
      await syncChanged.future.timeout(const Duration(seconds: 2));
    }

    test('无活跃监听：body 中途依赖变化后被 cancel，read(future) 永不完成', () async {
      final graph = buildGraph();
      final pending = graph.container.read(graph.deckLike.future);
      await graph.firstWatch.future.timeout(const Duration(seconds: 2));

      await bumpDependency(graph);
      graph.releaseFirstBody.complete();

      // paused 的 provider 被 invalidate 后只标记待重算、不调度重建，旧 body
      // 的返回值被丢弃 → 这里 await 的 future 一直不完成。
      await expectLater(
        pending.timeout(const Duration(milliseconds: 150)),
        throwsA(isA<TimeoutException>()),
      );
      expect(graph.bodyRuns(), 1);
    });

    test('持临时监听：同样的依赖变化会触发重建，future 正常完成', () async {
      final graph = buildGraph();
      final keepAlive = graph.container.listen(
        graph.deckLike,
        (_, _) {},
        fireImmediately: true,
      );
      addTearDown(keepAlive.close);
      final pending = graph.container.read(graph.deckLike.future);
      await graph.firstWatch.future.timeout(const Duration(seconds: 2));

      await bumpDependency(graph);
      graph.releaseFirstBody.complete();

      await expectLater(
        pending.timeout(const Duration(seconds: 2)),
        completion(1),
      );
      expect(graph.bodyRuns(), 2);
    });
  });

  test(
    '预热回归：cachedFresh 下穿搭 body 运行期间 todayPeProvider 变化，预热不被挂起',
    () async {
      final logs = <String>[];
      final firstRunWatching = Completer<void>();
      var deckRuns = 0;
      final container = ProviderContainer(
        overrides: [
          ...overrides(
            cached: cache(WeatherLoadStatus.cachedFresh),
            deck: (ref) async {
              deckRuns++;
              // 与真实 outfitDeckProvider 一致：先 await，再 watch
              // todayPeProvider，然后还有一段工作（这里用永不完成的 await
              // 模拟 body 仍在运行）。
              await Future<void>.delayed(Duration.zero);
              ref.watch(todayPeProvider);
              if (deckRuns == 1) {
                firstRunWatching.complete();
                await Completer<void>().future;
              }
              return const <OutfitRecommendation>[];
            },
          ),
          // 让真实 todayPeProvider 的异步依赖（课表/学期）可控且不碰 DB。
          scheduleSlotsProvider.overrideWith(
            (ref) async => const <ScheduleSlot>[],
          ),
          scheduleSemesterProvider.overrideWith(
            (ref) async => (start: null, maxWeek: null),
          ),
        ],
      );
      addTearDown(container.dispose);

      final prewarm = prewarmCachedMorning(
        container,
        timeout: const Duration(milliseconds: 800),
        log: logs.add,
      );
      await firstRunWatching.future.timeout(const Duration(seconds: 2));

      // 模拟课表/学期查询完成：todayPeProvider 由 null 变为有体育课，穿搭
      // provider 在 body 运行期间被 invalidate。
      container.read(peTodayProvider.notifier).choose(PeVenue.indoor);

      await prewarm.timeout(const Duration(seconds: 3));

      expect(deckRuns, greaterThanOrEqualTo(2));
      expect(logs.where((line) => line.contains('timed out')), isEmpty);
      expect(
        logs.where((line) => line.contains('morning prewarm done')),
        hasLength(1),
      );
    },
  );
}

/// 只用到 `readLatestCached`；其余成员在预热路径里不会调用。
class _FakeWeatherRepository implements WeatherRepository {
  _FakeWeatherRepository(this.cached);

  final LatestWeatherCache? cached;

  @override
  Future<LatestWeatherCache?> readLatestCached(City city, {DateTime? at}) async =>
      cached;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
