import 'dart:async';
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/data/datasources/geo/open_meteo_geocoding_client.dart';
import 'package:student_overview/data/db/app_database.dart';

import 'city_test_support.dart';
import 'support/reminder_fakes.dart';

http.Response _jsonResponse(Object body, {int status = 200}) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, dynamic> _dalianBody() => {
  'results': [
    {
      'id': 2034937,
      'name': '大连',
      'latitude': 38.9122,
      'longitude': 121.6022,
      'timezone': 'Asia/Shanghai',
      'country': '中国',
      'admin1': '辽宁省',
    },
  ],
};

Map<String, dynamic> _chaoyangBody() => {
  'results': [
    {
      'id': 1001,
      'name': '朝阳',
      'latitude': 41.57,
      'longitude': 120.45,
      'timezone': 'Asia/Shanghai',
      'country': '中国',
      'admin1': '辽宁省',
    },
    {
      'id': 1002,
      'name': '朝阳',
      'latitude': 39.92,
      'longitude': 116.44,
      'timezone': 'Asia/Shanghai',
      'country': '中国',
      'admin1': '北京市',
    },
  ],
};

/// 设置页「搜索城市」：空输入/列表/同名区分/无结果/网络失败/关闭/loading。
void main() {
  late AppDatabase db;
  late FakeCredentialStore store;
  late FakeReminderPlatform platform;
  late FakeLocationService location;
  late FakeReverseGeocoder reverse;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    store = FakeCredentialStore();
    platform = FakeReminderPlatform();
    location = FakeLocationService();
    reverse = FakeReverseGeocoder();
  });

  tearDown(() => db.close());

  Future<CityProbeCalls> pump(WidgetTester tester, MockClient httpClient) =>
      pumpSettingsWithCity(
        tester,
        db: db,
        store: store,
        platform: platform,
        location: location,
        reverseGeocoder: reverse,
        geocodingClient: OpenMeteoGeocodingClient(client: httpClient),
      );

  Future<void> openSearch(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('city-search-open')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('city-search-dialog')), findsOneWidget);
  }

  Future<void> submitSearch(WidgetTester tester, String query) async {
    await tester.enterText(
      find.byKey(const ValueKey('city-search-input')),
      query,
    );
    await tester.tap(find.byKey(const ValueKey('city-search-submit')));
    await tester.pumpAndSettle();
  }

  String currentCity(WidgetTester tester) => tester
      .widget<Text>(find.byKey(const ValueKey('city-current-label')))
      .data!;

  /// 行式城市（R28 2B）：`city-search-open` 是「当前城市」整行，选中后值写
  /// 行尾 `city-current-label`，不再有「当前城市：」前缀。
  void expectCurrentCity(WidgetTester tester, String name) {
    expect(
      find.byKey(const ValueKey('city-current-label')),
      findsOneWidget,
      reason: '当前城市值应在「当前城市」行尾',
    );
    expect(currentCity(tester), name);
    expect(
      find.textContaining('当前城市：'),
      findsNothing,
      reason: '行式城市不再有「当前城市：」前缀',
    );
  }

  testWidgets('搜索空输入：提示「请输入城市名」，不发请求、不写库', (tester) async {
    await seedProfile(db, notifyEnabled: false);
    final requests = <Uri>[];
    final httpClient = MockClient((request) async {
      requests.add(request.url);
      return _jsonResponse({'results': []});
    });
    await pump(tester, httpClient);

    await openSearch(tester);
    await tester.tap(find.byKey(const ValueKey('city-search-submit')));
    await tester.pumpAndSettle();

    expect(find.text('请输入城市名'), findsOneWidget);
    expect(requests, isEmpty, reason: '空输入不应发请求');
    expect(await db.select(db.cities).get(), isEmpty);
    expect(find.byKey(const ValueKey('city-search-dialog')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('搜索大连：loading→列表（城市名+省份·国家）→选中写库设默认、刷新天气/穿搭/通知', (tester) async {
    await seedProfile(db, notifyEnabled: true);
    final requests = <Uri>[];
    final gate = Completer<http.Response>();
    final httpClient = MockClient((request) async {
      requests.add(request.url);
      return gate.future;
    });
    final calls = await pump(tester, httpClient);
    expect(calls.weather, 1);
    expect(calls.outfit, 1);

    await openSearch(tester);
    await tester.enterText(
      find.byKey(const ValueKey('city-search-input')),
      '大连',
    );
    await tester.tap(find.byKey(const ValueKey('city-search-submit')));
    await tester.pump();
    expect(find.byKey(const ValueKey('city-search-loading')), findsOneWidget);
    expect(find.text('搜索中…'), findsOneWidget);

    gate.complete(_jsonResponse(_dalianBody()));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('city-search-result-0')), findsOneWidget);
    // 输入框里也有「大连」两个字，这里限定在结果项里找。
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('city-search-result-0')),
        matching: find.text('大连'),
      ),
      findsOneWidget,
    );
    expect(find.text('辽宁省 · 中国'), findsOneWidget);
    expect(requests, hasLength(1));
    expect(requests.single.queryParameters['name'], '大连');
    expect(requests.single.queryParameters['language'], 'zh');
    expect(requests.single.queryParameters['count'], '8');
    expect(requests.single.queryParameters.containsKey('latitude'), isFalse);

    await tester.tap(find.byKey(const ValueKey('city-search-result-0')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('city-search-dialog')), findsNothing);
    final city = (await db.select(db.cities).get()).single;
    expect(city.name, '大连');
    expect(city.admArea, '辽宁省 · 中国');
    expect(city.latitude, closeTo(38.9122, 1e-9));
    expect(city.longitude, closeTo(121.6022, 1e-9));
    expect(city.timezone, 'Asia/Shanghai');
    expect(city.remoteId, '2034937');
    expect(
      (await db.select(db.userProfiles).getSingle()).defaultCityId,
      city.id,
    );

    expectCurrentCity(tester, '大连');
    expect(find.text('已切换到：大连'), findsOneWidget);
    expect(calls.weather, 2, reason: '选城市后天气应重算');
    expect(calls.outfit, 2, reason: '穿搭随天气重算');
    expect(platform.scheduled, hasLength(1), reason: '每日通知应重排');
    expect(platform.calls, contains('scheduleDaily'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('拼音搜索 dalian 也能出候选', (tester) async {
    await seedProfile(db, notifyEnabled: false);
    final requests = <Uri>[];
    final httpClient = MockClient((request) async {
      requests.add(request.url);
      return _jsonResponse(_dalianBody());
    });
    await pump(tester, httpClient);

    await openSearch(tester);
    await submitSearch(tester, 'dalian');

    expect(requests.single.queryParameters['name'], 'dalian');
    expect(find.byKey(const ValueKey('city-search-result-0')), findsOneWidget);
    expect(find.text('大连'), findsOneWidget);
    expect(find.text('辽宁省 · 中国'), findsOneWidget);
  });

  testWidgets('同名城市按省份/国家区分：分别写入不同行，default 指向最后选中', (tester) async {
    await seedProfile(db, notifyEnabled: false);
    final httpClient = MockClient((_) async => _jsonResponse(_chaoyangBody()));
    await pump(tester, httpClient);

    await openSearch(tester);
    await submitSearch(tester, '朝阳');
    expect(find.byKey(const ValueKey('city-search-result-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('city-search-result-1')), findsOneWidget);
    expect(find.text('辽宁省 · 中国'), findsOneWidget);
    expect(find.text('北京市 · 中国'), findsOneWidget);

    // 选北京朝阳。
    await tester.tap(find.byKey(const ValueKey('city-search-result-1')));
    await tester.pumpAndSettle();
    var cities = await db.select(db.cities).get();
    expect(cities, hasLength(1));
    expect(cities.single.name, '朝阳');
    expect(cities.single.admArea, '北京市 · 中国');
    expect(cities.single.remoteId, '1002');
    expectCurrentCity(tester, '朝阳');

    // 再搜一次选辽宁朝阳：同名不同省必须新建一行，不能复用北京那行。
    await openSearch(tester);
    await submitSearch(tester, '朝阳');
    await tester.tap(find.byKey(const ValueKey('city-search-result-0')));
    await tester.pumpAndSettle();

    cities = await db.select(db.cities).get();
    expect(cities, hasLength(2));
    expect(cities.map((c) => c.name), everyElement('朝阳'));
    expect(cities.map((c) => c.admArea).toSet(), {'辽宁省 · 中国', '北京市 · 中国'});
    final profile = await db.select(db.userProfiles).getSingle();
    final defaultCity = cities.firstWhere((c) => c.id == profile.defaultCityId);
    expect(defaultCity.admArea, '辽宁省 · 中国');
    expectCurrentCity(tester, '朝阳');
    expect(find.text('已切换到：朝阳'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('无结果：中文提示，不写库', (tester) async {
    await seedProfile(db, notifyEnabled: false);
    final httpClient = MockClient(
      (_) async => _jsonResponse({'generationtime_ms': 0.8}),
    );
    await pump(tester, httpClient);

    await openSearch(tester);
    await submitSearch(tester, '不存在的地方');

    expect(find.byKey(const ValueKey('city-search-empty')), findsOneWidget);
    expect(find.text('没有找到这个城市，换个城市名试试'), findsOneWidget);
    expect(find.byKey(const ValueKey('city-search-error')), findsNothing);
    expect(await db.select(db.cities).get(), isEmpty);
    expect(
      (await db.select(db.userProfiles).getSingle()).defaultCityId,
      isNull,
    );
    expect(find.byKey(const ValueKey('city-search-dialog')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('网络失败：中文提示，不写库、不崩', (tester) async {
    await seedProfile(db, notifyEnabled: false);
    final httpClient = MockClient((_) async => http.Response('', 500));
    await pump(tester, httpClient);

    await openSearch(tester);
    await submitSearch(tester, '大连');

    expect(find.byKey(const ValueKey('city-search-error')), findsOneWidget);
    expect(find.text('搜索失败，请检查网络后重试'), findsOneWidget);
    expect(find.byKey(const ValueKey('city-search-empty')), findsNothing);
    expect(await db.select(db.cities).get(), isEmpty);
    expect(find.byKey(const ValueKey('city-search-dialog')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('关闭对话框：不写库、不改默认城市', (tester) async {
    await seedProfile(db, notifyEnabled: false);
    final httpClient = MockClient((_) async => _jsonResponse(_dalianBody()));
    await pump(tester, httpClient);

    await openSearch(tester);
    await submitSearch(tester, '大连');
    expect(find.byKey(const ValueKey('city-search-result-0')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('city-search-close')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('city-search-dialog')), findsNothing);
    expect(await db.select(db.cities).get(), isEmpty);
    expect(
      (await db.select(db.userProfiles).getSingle()).defaultCityId,
      isNull,
    );
    expectCurrentCity(tester, '未选择');
    expect(find.textContaining('已切换到'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
