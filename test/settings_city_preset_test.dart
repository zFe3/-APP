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

/// R21 W4：设置页城市卡只保留「使用当前位置 + 搜索城市」，不再有内置预设。
///
/// 覆盖：
/// - 城市卡只有 当前城市 / 使用当前位置 / 搜索城市：无 ChoiceChip、无预设文本/提示；
/// - 底部「保存」只写/清凭据：无城市时不造城市、不写档案；已有城市时不改城市/档案；
/// - 搜索选定后保存不覆盖城市、不新增行，凭据照常落库；
/// - 800×600 无 overflow；无城市点「测试连接」先提示选城市，不进入测试中、不写库。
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

  testWidgets('城市卡只有 当前城市/使用当前位置/搜索城市：无 ChoiceChip、无预设文本/提示', (tester) async {
    await pump(tester, emptyClient());

    expect(find.byKey(const ValueKey('city-card')), findsOneWidget);
    expect(find.byKey(const ValueKey('city-current-label')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('city-use-current-location')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('city-search-open')), findsOneWidget);
    expect(find.text('当前城市：未选择'), findsOneWidget);
    expect(find.text('使用当前位置'), findsOneWidget);
    expect(find.text('搜索城市'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing, reason: 'R21 起不再有预设 chip');
    for (final preset in const [
      '大连·凌水',
      '大连·市区',
      '北京',
      '上海',
      '广州',
      '成都',
      '哈尔滨',
      '西安',
    ]) {
      expect(find.text(preset), findsNothing, reason: '不应再出现预设城市「$preset」');
    }
    expect(find.textContaining('预设'), findsNothing);
    expect(find.text('定位或搜索选城市会立即生效；搜索只输入城市名（中文或拼音）。'), findsOneWidget);
    expect(find.text('切城市会重新取数，缓存同时作废。'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('无城市保存凭据：凭据落库，cities 与 user_profiles 均为空', (tester) async {
    await pump(tester, emptyClient());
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
    expect(await db.select(db.cities).get(), isEmpty, reason: '保存凭据不得造城市');
    expect(
      await db.select(db.userProfiles).get(),
      isEmpty,
      reason: '保存凭据不得写档案',
    );
    expect(find.text('当前城市：未选择'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('已有城市保存凭据：城市行/默认城市/档案不变，凭据照常落库', (tester) async {
    final seeded = await seedCity(
      db,
      name: '上海',
      admArea: '上海',
      latitude: 31.23,
      longitude: 121.47,
    );
    await seedProfile(db, defaultCityId: seeded.id, notifyEnabled: false);
    await pump(tester, emptyClient());
    expect(find.text('当前城市：上海'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'abc.qweatherapi.com');
    await tester.enterText(find.byType(TextField).at(1), 'k');
    await tester.pump();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final cities = await db.select(db.cities).get();
    expect(cities, hasLength(1), reason: '保存不得新增/覆盖城市');
    expect(cities.single.id, seeded.id);
    expect(cities.single.name, '上海');
    expect(cities.single.admArea, '上海');
    final profile = await db.select(db.userProfiles).getSingle();
    expect(profile.defaultCityId, seeded.id, reason: '默认城市不变');
    expect(store.saves, 1);
    expect(find.text('当前城市：上海'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('搜索选定上海后保存：城市保持上海且不新增行，凭据落库', (tester) async {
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
    expect(cities, hasLength(1), reason: '保存不得把搜索城市覆盖/追加成别的城市');
    expect(cities.single.name, '上海');
    expect(cities.single.admArea, '上海市 · 中国');
    final profile = await db.select(db.userProfiles).getSingle();
    expect(profile.defaultCityId, cities.single.id);
    expect(store.saves, 1);
    expect(find.text('当前城市：上海'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('800×600 无 overflow；城市卡入口可见；无城市点「测试连接」先提示选城市、不发请求、不写库', (
    tester,
  ) async {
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
    expect(find.text('使用当前位置'), findsOneWidget);
    expect(find.text('搜索城市'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.textContaining('预设'), findsNothing);
    expect(tester.takeException(), isNull);

    // 填好 Host/Key 后点「测试连接」：没有城市时必须先提示选城市，不进入测试中、
    // 不发起 QWeather 请求、不写任何库。
    await tester.scrollUntilVisible(
      find.text('和风天气（可选）'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(TextField).at(0));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'abc.qweatherapi.com');
    await tester.ensureVisible(find.byType(TextField).at(1));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1), 'k');
    await tester.pump();
    await tester.ensureVisible(find.text('测试连接'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('测试连接'));
    await tester.pump();

    // 同步就给出「请先选城市」：没有进入测试中、也没有任何网络结果文案。
    expect(find.text('请先设置城市（使用当前位置或搜索城市）'), findsOneWidget);
    expect(find.text('测试中…'), findsNothing, reason: '未发请求，不应进入测试中');
    await tester.pumpAndSettle();
    expect(find.textContaining('连接成功'), findsNothing);
    expect(await db.select(db.cities).get(), isEmpty);
    expect(await db.select(db.userProfiles).get(), isEmpty);
    expect(store.saves, 0);
    expect(store.clears, 0);
    expect(tester.takeException(), isNull);
  });
}
