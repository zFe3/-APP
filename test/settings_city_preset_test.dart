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

http.Response _jsonResponse(Object body) => http.Response(
  jsonEncode(body),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, dynamic> _shanghaiBody() => {
  'results': [
    {
      'id': 1796236,
      'name': '上海',
      'latitude': 31.2304,
      'longitude': 121.4737,
      'timezone': 'Asia/Shanghai',
      'country': '中国',
      'admin1': '上海市',
    },
  ],
};

/// 预设 chip 仍待保存；GPS/搜索选定立即生效后，保存不得覆盖回预设。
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

  MockClient emptyClient() =>
      MockClient((_) async => _jsonResponse({'results': []}));

  MockClient shanghaiClient() =>
      MockClient((_) async => _jsonResponse(_shanghaiBody()));

  Future<CityProbeCalls> pump(
    WidgetTester tester,
    MockClient httpClient, {
    bool largeSurface = true,
  }) => pumpSettingsWithCity(
    tester,
    db: db,
    store: store,
    platform: platform,
    location: location,
    reverseGeocoder: reverse,
    geocodingClient: OpenMeteoGeocodingClient(client: httpClient),
    largeSurface: largeSurface,
  );

  Future<void> searchAndSelectShanghai(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('city-search-open')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('city-search-input')),
      '上海',
    );
    await tester.tap(find.byKey(const ValueKey('city-search-submit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('city-search-result-0')));
    await tester.pumpAndSettle();
    expect(find.text('当前城市：上海'), findsOneWidget);
  }

  testWidgets('预设仍是待保存：点「北京」chip 不写库，点「保存」才写城市+凭据', (tester) async {
    await pump(tester, emptyClient());
    expect(find.text('当前城市：未选择'), findsOneWidget);

    await tester.tap(find.text('北京'));
    await tester.pump();
    expect(await db.select(db.cities).get(), isEmpty, reason: '点 chip 只是待保存');
    expect(await db.select(db.userProfiles).get(), isEmpty);
    expect(find.text('当前城市：未选择'), findsOneWidget);

    await tester.enterText(
      find.byType(TextField).at(0),
      'abc123.qweatherapi.com',
    );
    await tester.enterText(find.byType(TextField).at(1), 'secret-key');
    await tester.pump();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(store.saves, 1);
    expect(store.creds!.host, 'abc123.qweatherapi.com');
    expect(store.creds!.apiKey, 'secret-key');
    final city = (await db.select(db.cities).get()).single;
    expect(city.name, '北京');
    expect(city.admArea, '北京');
    final profile = await db.select(db.userProfiles).getSingle();
    expect(profile.defaultCityId, city.id);
    expect(find.text('当前城市：北京'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('没有城市时直接保存仍按旧语义写第 0 个预设（大连·凌水）', (tester) async {
    await pump(tester, emptyClient());
    expect(find.text('当前城市：未选择'), findsOneWidget);

    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final city = (await db.select(db.cities).get()).single;
    expect(city.name, '大连·凌水');
    expect(city.admArea, '辽宁');
    final profile = await db.select(db.userProfiles).getSingle();
    expect(profile.defaultCityId, city.id);
    expect(store.clears, 1, reason: '空凭据走清除逻辑，与旧行为一致');
    expect(find.text('当前城市：大连·凌水'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('搜索选定后按「保存」不覆盖回预设（保留搜索城市）', (tester) async {
    await seedProfile(db, notifyEnabled: false);
    await pump(tester, shanghaiClient());

    await searchAndSelectShanghai(tester);
    expect((await db.select(db.cities).get()).single.name, '上海');

    await tester.enterText(find.byType(TextField).at(0), 'abc.qweatherapi.com');
    await tester.enterText(find.byType(TextField).at(1), 'k');
    await tester.pump();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final cities = await db.select(db.cities).get();
    expect(cities, hasLength(1), reason: '保存不得把搜索城市覆盖/追加成预设');
    expect(cities.single.name, '上海');
    final profile = await db.select(db.userProfiles).getSingle();
    expect(profile.defaultCityId, cities.single.id);
    expect(store.saves, 1);
    expect(find.text('当前城市：上海'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('搜索选定后重新点预设 chip 再保存 → 预设覆盖生效', (tester) async {
    await seedProfile(db, notifyEnabled: false);
    await pump(tester, shanghaiClient());

    await searchAndSelectShanghai(tester);
    await tester.tap(find.text('北京'));
    await tester.pump();

    await tester.enterText(find.byType(TextField).at(0), 'abc.qweatherapi.com');
    await tester.enterText(find.byType(TextField).at(1), 'k');
    await tester.pump();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final cities = await db.select(db.cities).get();
    expect(cities, hasLength(2));
    expect(cities.map((c) => c.name).toSet(), {'上海', '北京'});
    final profile = await db.select(db.userProfiles).getSingle();
    final defaultCity = cities.firstWhere((c) => c.id == profile.defaultCityId);
    expect(defaultCity.name, '北京');
    expect(defaultCity.admArea, '北京');
    expect(find.text('当前城市：北京'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('800x600 默认窗口：滚动到城市卡片无 overflow，入口/预设可见', (tester) async {
    await pump(tester, emptyClient(), largeSurface: false);
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('city-use-current-location')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('city-use-current-location')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('city-search-open')), findsOneWidget);
    expect(find.text('当前城市：未选择'), findsOneWidget);
    expect(find.text('大连·凌水'), findsOneWidget);
    expect(find.text('搜索城市'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
