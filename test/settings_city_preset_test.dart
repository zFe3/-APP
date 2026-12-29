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

/// R28 2B：设置页行式城市卡 + 凭据弹层。
///
/// 覆盖：
/// - 城市卡只有 当前城市（整行打开搜索）/ 使用当前位置：无 ChoiceChip、无预设文本/提示；
/// - 底部「保存」栏只写/清凭据：无城市时不造城市、不写档案；已有城市时不改城市/档案；
/// - 搜索选定后保存不覆盖城市、不新增行，凭据照常落库；
/// - 800×600 无 overflow；无城市点「测试连接」先提示选城市（弹层内），不进入测试中、不写库。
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

  String currentCity(WidgetTester tester) => tester
      .widget<Text>(find.byKey(const ValueKey('city-current-label')))
      .data!;

  /// 行式城市：当前城市值在行尾 `city-current-label`，不再有「当前城市：」前缀。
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

  /// 打开凭据弹层：点行式「和风天气 Key」（整行可点）。
  Future<void> openCredentials(WidgetTester tester) async {
    final row = find.byKey(const ValueKey('weather-key-row'));
    expect(row, findsOneWidget, reason: '缺少「和风天气 Key」行');
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('settings-credentials-sheet')),
      findsOneWidget,
      reason: '点行应打开凭据弹层',
    );
  }

  Future<void> fillCredentials(
    WidgetTester tester,
    String host,
    String key,
  ) async {
    final hostField = find.byKey(const ValueKey('weather-host-field'));
    final keyField = find.byKey(const ValueKey('weather-key-field'));
    await tester.ensureVisible(hostField);
    await tester.pumpAndSettle();
    await tester.enterText(hostField, host);
    await tester.ensureVisible(keyField);
    await tester.pumpAndSettle();
    await tester.enterText(keyField, key);
    await tester.pump();
  }

  Future<void> saveCredentials(WidgetTester tester) async {
    final save = find.byKey(const ValueKey('weather-save-button'));
    expect(save, findsOneWidget);
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('settings-credentials-sheet')),
      findsNothing,
      reason: '保存凭据后关闭弹层',
    );
  }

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
    expectCurrentCity(tester, '上海');
  }

  testWidgets('城市卡只有 当前城市/使用当前位置/搜索城市：无 ChoiceChip、无预设文本/提示', (tester) async {
    await pump(tester, emptyClient());

    // 行式城市卡：当前城市行（整行打开搜索）+ 使用当前位置行。
    expect(find.byKey(const ValueKey('city-card')), findsOneWidget);
    expect(find.byKey(const ValueKey('city-current-label')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('city-use-current-location')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('city-search-open')), findsOneWidget);
    expect(find.text('当前城市'), findsOneWidget);
    expect(find.text('使用当前位置'), findsOneWidget);
    expect(
      find.text('搜索城市'),
      findsNothing,
      reason: '搜索城市入口已并入「当前城市」整行，页面不再有独立搜索按钮',
    );
    expectCurrentCity(tester, '未选择');

    // 点「当前城市」整行打开搜索对话框（标题「搜索城市」）；关闭不写库。
    await tester.tap(find.byKey(const ValueKey('city-search-open')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('city-search-dialog')), findsOneWidget);
    expect(find.text('搜索城市'), findsOneWidget, reason: '搜索对话框标题');
    await tester.tap(find.byKey(const ValueKey('city-search-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('city-search-dialog')), findsNothing);
    expect(await db.select(db.cities).get(), isEmpty);
    expectCurrentCity(tester, '未选择');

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
    expect(tester.takeException(), isNull);
  });

  testWidgets('无城市保存凭据：凭据落库，cities 与 user_profiles 均为空', (tester) async {
    await pump(tester, emptyClient());
    expectCurrentCity(tester, '未选择');

    await openCredentials(tester);
    await fillCredentials(tester, 'abc123.qweatherapi.com', 'secret-key');
    expect(find.text('已配置 · 双源'), findsOneWidget);
    await saveCredentials(tester);

    expect(store.saves, 1);
    expect(store.creds!.host, 'abc123.qweatherapi.com');
    expect(store.creds!.apiKey, 'secret-key');
    expect(await db.select(db.cities).get(), isEmpty, reason: '保存凭据不得造城市');
    expect(
      await db.select(db.userProfiles).get(),
      isEmpty,
      reason: '保存凭据不得写档案',
    );
    expectCurrentCity(tester, '未选择');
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
    expectCurrentCity(tester, '上海');

    await openCredentials(tester);
    await fillCredentials(tester, 'abc.qweatherapi.com', 'k');
    await saveCredentials(tester);

    final cities = await db.select(db.cities).get();
    expect(cities, hasLength(1), reason: '保存不得新增/覆盖城市');
    expect(cities.single.id, seeded.id);
    expect(cities.single.name, '上海');
    expect(cities.single.admArea, '上海');
    final profile = await db.select(db.userProfiles).getSingle();
    expect(profile.defaultCityId, seeded.id, reason: '默认城市不变');
    expect(store.saves, 1);
    expectCurrentCity(tester, '上海');
    expect(tester.takeException(), isNull);
  });

  testWidgets('搜索选定上海后保存：城市保持上海且不新增行，凭据落库', (tester) async {
    await seedProfile(db, notifyEnabled: false);
    await pump(tester, shanghaiClient());

    await searchAndSelectShanghai(tester);
    expect((await db.select(db.cities).get()).single.name, '上海');

    await openCredentials(tester);
    await fillCredentials(tester, 'abc.qweatherapi.com', 'k');
    await saveCredentials(tester);

    final cities = await db.select(db.cities).get();
    expect(cities, hasLength(1), reason: '保存不得把搜索城市覆盖/追加成别的城市');
    expect(cities.single.name, '上海');
    expect(cities.single.admArea, '上海市 · 中国');
    final profile = await db.select(db.userProfiles).getSingle();
    expect(profile.defaultCityId, cities.single.id);
    expect(store.saves, 1);
    expectCurrentCity(tester, '上海');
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
    expect(find.byKey(const ValueKey('city-current-label')), findsOneWidget);
    expect(find.text('当前城市'), findsOneWidget);
    expect(find.text('使用当前位置'), findsOneWidget);
    expectCurrentCity(tester, '未选择');
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.textContaining('预设'), findsNothing);
    expect(tester.takeException(), isNull);

    // 打开凭据弹层，填好 Host/Key 后点「测试连接」：没有城市时必须先提示选城市，
    // 不进入测试中、不发起 QWeather 请求、不写任何库。
    await openCredentials(tester);
    expect(find.byKey(const ValueKey('weather-test-button')), findsOneWidget);
    expect(find.text('测试连接'), findsOneWidget);
    await fillCredentials(tester, 'abc.qweatherapi.com', 'k');
    expect(find.text('已配置 · 双源'), findsOneWidget);

    final testButton = find.byKey(const ValueKey('weather-test-button'));
    await tester.ensureVisible(testButton);
    await tester.pumpAndSettle();
    await tester.tap(testButton);
    await tester.pump();

    // 同步就给出「请先选城市」：没有进入测试中、也没有任何网络结果文案。
    expect(find.text('请先设置城市（使用当前位置或搜索城市）'), findsOneWidget);
    expect(find.text('测试中…'), findsNothing, reason: '未发请求，不应进入测试中');
    await tester.pumpAndSettle();
    expect(find.textContaining('连接成功'), findsNothing);
    expect(
      find.byKey(const ValueKey('settings-credentials-sheet')),
      findsOneWidget,
      reason: '提示留在弹层内',
    );
    expect(await db.select(db.cities).get(), isEmpty);
    expect(await db.select(db.userProfiles).get(), isEmpty);
    expect(store.saves, 0);
    expect(store.clears, 0);
    expect(tester.takeException(), isNull);
  });
}
