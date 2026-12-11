import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/datasources/weather/weather_clients.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/weather_repository.dart';
import 'package:student_overview/data/weather_service.dart';

final _refJson = <String, dynamic>{
  'hourly': {
    'time': ['2026-12-07T10:00', '2026-12-07T11:00', '2026-12-07T12:00'],
    'temperature_2m': [-4.3, -4.1, -3.9],
    'apparent_temperature': [-12.0, -11.8, -11.6],
    'wind_speed_10m': [7.5, 7.4, 7.3],
    'relative_humidity_2m': [41, 42, 43],
    'precipitation_probability': [20, 20, 30],
  },
};

final _qwJson = <String, dynamic>{
  'hours': [
    for (var i = 0; i < 3; i++)
      {
        'forecastTime': '2026-12-07T${10 + i}:00+08:00',
        'condition': {'text': '晴', 'code': '100'},
        'temperature': {'value': -4.2 - i * 0.1, 'unit': '°C'},
        'feelsLike': {'value': -11.5 - i * 0.1, 'unit': '°C'},
        'humidity': 0.4,
        'wind': {
          'speed': {'value': 7.4, 'unit': 'm/s'},
          'scale': 4,
        },
        'precipitation': {'probability': 0.2, 'type': 'none'},
      },
  ],
};

http.Response _json(Map<String, dynamic> body) => http.Response(
      jsonEncode(body),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

void main() {
  late AppDatabase db;
  late DateTime now;
  var refCalls = 0;
  var qwCalls = 0;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await db.customStatement('PRAGMA foreign_keys = ON');
    now = DateTime(2026, 12, 7, 7, 0);
    refCalls = 0;
    qwCalls = 0;
  });

  tearDown(() => db.close());

  Future<City> seedCity() async {
    final id = await db.into(db.cities).insert(CitiesCompanion.insert(
          name: '大连',
          latitude: 38.95,
          longitude: 121.58,
          createdAt: now,
        ));
    return (db.select(db.cities)..where((t) => t.id.equals(id))).getSingle();
  }

  WeatherRepository buildRepo({
    bool failing = false,
    bool withQWeather = true,
    int refLimit = 100,
    int qwLimit = 40,
    Duration ttl = const Duration(hours: 6),
  }) {
    final refClient = MockClient((_) async {
      refCalls++;
      if (failing) return http.Response('', 500);
      return _json(_refJson);
    });
    return WeatherRepository(
      db: db,
      service: WeatherService(reference: OpenMeteoClient(client: refClient)),
      ttl: ttl,
      referenceDailyLimit: refLimit,
      qweatherDailyLimit: qwLimit,
      clock: () => now,
    );
  }

  QWeatherClient qw({bool failing = false}) => QWeatherClient(
        credentials:
            const WeatherCredentials(host: 'abc.qweatherapi.com', apiKey: 'k'),
        client: MockClient((_) async {
          qwCalls++;
          if (failing) return http.Response('', 500);
          return _json(_qwJson);
        }),
      );

  group('主路径', () {
    test('首次取数返回 fresh，并落库 + 记配额', () async {
      final city = await seedCity();
      final repo = buildRepo();
      final r = await repo.load(city: city, qweather: qw());

      expect(r.status, WeatherLoadStatus.fresh);
      expect(r.hasData, isTrue);
      expect(r.weather!.mode, WeatherSourceMode.dual);
      expect(refCalls, 1);
      expect(qwCalls, 1);

      final rows = await db.select(db.weatherSnapshots).get();
      expect(rows, hasLength(1));
      expect(rows.single.feelsUsed, r.weather!.feelsUsed);

      final usage = await db.select(db.apiUsages).get();
      expect(usage.firstWhere((u) => u.source == 'openMeteo').calls, 1);
      expect(usage.firstWhere((u) => u.source == 'qweather').calls, 1);
    });

    test('TTL 内再次调用走缓存，不再打接口', () async {
      final city = await seedCity();
      final repo = buildRepo();
      await repo.load(city: city, qweather: qw());

      now = now.add(const Duration(minutes: 30));
      final r = await repo.load(city: city, qweather: qw());

      expect(r.status, WeatherLoadStatus.cachedFresh);
      expect(refCalls, 1, reason: '缓存命中不该再请求');
      expect(r.badge, contains('缓存'));
    });

    test('超过 TTL 会重新取数', () async {
      final city = await seedCity();
      final repo = buildRepo();
      await repo.load(city: city, qweather: qw());

      now = now.add(const Duration(hours: 7));
      final r = await repo.load(city: city, qweather: qw());

      expect(r.status, WeatherLoadStatus.fresh);
      expect(refCalls, 2);
      expect(await db.select(db.weatherSnapshots).get(), hasLength(1),
          reason: '同一天只保留一条快照');
    });

    test('缓存能完整还原逐小时数据', () async {
      final city = await seedCity();
      final repo = buildRepo();
      await repo.load(city: city, qweather: qw());

      now = now.add(const Duration(minutes: 10));
      final r = await repo.load(city: city, qweather: qw());

      expect(r.weather!.hours, hasLength(3));
      expect(r.weather!.hours.first.tempC, closeTo(-4.2, 0.01));
      expect(r.weather!.hours.first.windScale, 4);
    });
  });

  group('降级', () {
    test('取数失败但有缓存 → cachedStale，并说明时效', () async {
      final city = await seedCity();
      final ok = buildRepo();
      await ok.load(city: city, qweather: qw());

      final bad = buildRepo(failing: true);
      now = now.add(const Duration(hours: 8));
      // 两源都挂，才会走"用旧缓存"的降级路径
      final r = await bad.load(city: city, qweather: qw(failing: true));

      expect(r.status, WeatherLoadStatus.cachedStale);
      expect(r.hasData, isTrue);
      expect(r.userMessage, contains('前的数据'));
      expect(r.badge, contains('较旧'));
    });

    test('取数失败且无缓存 → failed，weather 为空', () async {
      final city = await seedCity();
      final repo = buildRepo(failing: true);
      final r = await repo.load(city: city);

      expect(r.status, WeatherLoadStatus.failed);
      expect(r.weather, isNull);
      expect(r.hasData, isFalse);
      expect(r.userMessage, isNotNull);
    });

    test('不配和风时标 accuracyReduced，配额只记参考源', () async {
      final city = await seedCity();
      final repo = buildRepo();
      final r = await repo.load(city: city);

      expect(r.status, WeatherLoadStatus.fresh);
      expect(r.accuracyReduced, isTrue);
      expect(r.weather!.mode, WeatherSourceMode.singleOpenMeteo);
      final usage = await db.select(db.apiUsages).get();
      expect(usage.map((u) => u.source), contains('openMeteo'));
      expect(usage.map((u) => u.source), isNot(contains('qweather')));
    });
  });

  group('配额熔断', () {
    test('配额用完但有缓存 → 返回过期缓存而不是报错', () async {
      final city = await seedCity();
      final repo = buildRepo(refLimit: 5);
      await repo.load(city: city);

      final limited = buildRepo(refLimit: 1);
      now = now.add(const Duration(hours: 9));
      final r = await limited.load(city: city);

      expect(r.status, WeatherLoadStatus.cachedStale);
      expect(r.hasData, isTrue);
      expect(r.userMessage, contains('次数已用完'));
    });

    test('配额用完且无缓存 → quotaExhausted', () async {
      final city = await seedCity();
      final repo = buildRepo(refLimit: 0);
      final r = await repo.load(city: city);

      expect(r.status, WeatherLoadStatus.quotaExhausted);
      expect(r.weather, isNull);
      expect(r.userMessage, contains('明天'));
      expect(refCalls, 0, reason: '熔断后不应发起请求');
    });
  });
}
