import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/city_providers.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/data/datasources/geo/city_search_result.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/location/location_service.dart';
import 'package:student_overview/features/onboarding/onboarding_page.dart';

import 'city_test_support.dart';
import 'support/reminder_fakes.dart';

/// R21 W4：首启页城市选择精简为「使用当前位置 + 搜索城市」，先选后落库。
///
/// 覆盖：
/// - 城市卡只有两个入口，无预设 chip / 预设文本；
/// - 未选城市点「开始使用」/「测试连接」→ 中文提示，不写任何库、不跳转；
/// - 定位成功只记住 pending，不写库；「开始使用」才落城市 + 档案（guide_version=0）；
/// - 定位被拒/定位关闭 → 共享引导弹窗，不写库；
/// - 搜索选定只记住 pending；「开始使用」才写搜索结果 + 档案；
/// - 重新定位/重搜后一次覆盖前一次，按最后一次落库；
/// - 填 Host+Key 后开始使用 → 凭据 + 城市 + 档案都写入；
/// - 800×600 与 320×480 无 overflow，底栏「开始使用」完整可见。
void main() {
  late AppDatabase db;
  late FakeCredentialStore store;
  late FakeLocationService location;
  late FakeReverseGeocoder reverse;
  late FakeGeocodingClient geocoder;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    store = FakeCredentialStore();
    location = FakeLocationService();
    reverse = FakeReverseGeocoder();
    geocoder = FakeGeocodingClient();
  });

  tearDown(() => db.close());

  Future<void> pumpOnboarding(
    WidgetTester tester, {
    Size size = const Size(800, 1600),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dbProvider.overrideWithValue(db),
          credentialStoreProvider.overrideWithValue(store),
          locationServiceProvider.overrideWithValue(location),
          reverseGeocoderProvider.overrideWithValue(reverse),
          geocodingClientProvider.overrideWithValue(geocoder),
        ],
        child: const MaterialApp(home: OnboardingPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapStart(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(FilledButton, '开始使用'));
    await tester.pumpAndSettle();
  }

  Future<void> tapUseCurrentLocation(WidgetTester tester) async {
    await tester.tap(
      find.byKey(const ValueKey('onboarding-use-current-location')),
    );
    await tester.pumpAndSettle();
  }

  /// 点「使用当前位置」并等引导对话框出现（loading 动画仍在转，不能 settle）。
  Future<void> tapUseCurrentLocationToDialog(WidgetTester tester) async {
    await tester.tap(
      find.byKey(const ValueKey('onboarding-use-current-location')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> fillCredentials(
    WidgetTester tester, {
    String host = 'abc123.qweatherapi.com',
    String key = 'secret-key',
  }) async {
    await tester.enterText(find.byType(TextField).at(0), host);
    await tester.enterText(find.byType(TextField).at(1), key);
    await tester.pump();
  }

  const shanghai = CitySearchResult(
    name: '上海',
    admin1: '上海市',
    country: '中国',
    latitude: 31.2304,
    longitude: 121.4737,
    timezone: 'Asia/Shanghai',
    remoteId: '1796236',
  );

  Future<void> searchAndSelect(WidgetTester tester, String query) async {
    await tester.tap(find.byKey(const ValueKey('onboarding-search-city')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('city-search-dialog')), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('city-search-input')),
      query,
    );
    await tester.tap(find.byKey(const ValueKey('city-search-submit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('city-search-result-0')));
    await tester.pumpAndSettle();
  }

  testWidgets('城市卡只有「使用当前位置」「搜索城市」入口：无预设文本/ChoiceChip', (tester) async {
    await pumpOnboarding(tester);

    expect(find.text('所在城市'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('onboarding-city-selected')),
      findsOneWidget,
    );
    expect(find.text('还没有选择城市'), findsOneWidget);
    expect(find.text('先定位或搜索选一个城市，再点「开始使用」。'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('onboarding-use-current-location')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('onboarding-search-city')),
      findsOneWidget,
    );
    expect(find.text('使用当前位置'), findsOneWidget);
    expect(find.text('搜索城市'), findsOneWidget);
    expect(
      tester.widget(
        find.byKey(const ValueKey('onboarding-use-current-location')),
      ),
      isA<FilledButton>(),
    );
    expect(
      tester.widget(find.byKey(const ValueKey('onboarding-search-city'))),
      isA<OutlinedButton>(),
    );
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

  testWidgets('未选城市点「开始使用」：提示选城市，不写城市/档案/凭据，不跳转', (tester) async {
    await pumpOnboarding(tester);

    await tapStart(tester);

    expect(find.text('请先选择城市（使用当前位置或搜索城市）'), findsOneWidget);
    expect(find.text('保存中…'), findsNothing, reason: '未选城市不应进入保存中');
    expect(await db.select(db.cities).get(), isEmpty);
    expect(await db.select(db.userProfiles).get(), isEmpty);
    expect(store.saves, 0);
    expect(store.clears, 0);
    expect(store.creds, isNull);
    expect(find.byType(OnboardingPage), findsOneWidget, reason: '不应跳转');
    expect(tester.takeException(), isNull);
  });

  testWidgets('未选城市点「测试连接」（已填 Host/Key）：提示选城市，不发请求，不写库', (tester) async {
    await pumpOnboarding(tester);
    await fillCredentials(tester);

    await tester.tap(find.text('测试连接'));
    await tester.pump();

    // 同步就给出「请先选城市」：没有进入测试中、也没有任何网络结果文案。
    expect(find.text('请先选择城市（使用当前位置或搜索城市）'), findsOneWidget);
    expect(find.text('测试中…'), findsNothing, reason: '未选城市不应进入测试中');
    await tester.pumpAndSettle();
    expect(find.textContaining('连接成功'), findsNothing);
    expect(await db.select(db.cities).get(), isEmpty);
    expect(await db.select(db.userProfiles).get(), isEmpty);
    expect(store.saves, 0);
    expect(store.creds, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    '使用当前位置成功：只记住 pending 不写库；开始使用才写大连市城市+档案（guide_version=0），未填 Key 不写凭据',
    (tester) async {
      await pumpOnboarding(tester);

      await tapUseCurrentLocation(tester);

      expect(find.text('已选城市：大连市'), findsOneWidget);
      expect(await db.select(db.cities).get(), isEmpty, reason: '未点开始使用前不写库');
      expect(await db.select(db.userProfiles).get(), isEmpty);
      expect(store.saves, 0, reason: '未填 Key 不写凭据');
      expect(store.creds, isNull);

      await tapStart(tester);

      final cities = await db.select(db.cities).get();
      expect(cities, hasLength(1));
      final city = cities.single;
      expect(city.name, '大连市');
      expect(city.admArea, '辽宁省 · 中国');
      expect(city.latitude, closeTo(38.914, 1e-9));
      expect(city.longitude, closeTo(121.614, 1e-9));
      expect(city.timezone, 'Asia/Shanghai');
      expect(city.remoteId, isNull);

      final profile = await db.select(db.userProfiles).getSingle();
      expect(profile.id, 1);
      expect(profile.defaultCityId, city.id);
      expect(profile.guideVersion, 0, reason: '新用户档案 guide_version=0，首启引导才会弹');
      expect(store.saves, 0, reason: '未填 Key 不写凭据');
      expect(store.clears, 0);
      expect(store.creds, isNull);
      expect(location.locateCalls, 1);
      expect(reverse.calls, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('使用当前位置被拒/永久拒绝：弹权限引导弹窗，不写库；去设置调用 openAppSettings', (
    tester,
  ) async {
    location.next = const LocationOutcome.failure(
      LocationFailureKind.denied,
      LocationMessages.denied,
    );
    await pumpOnboarding(tester);

    await tapUseCurrentLocationToDialog(tester);

    expect(
      find.byKey(const ValueKey('city-location-denied-dialog')),
      findsOneWidget,
    );
    expect(find.text('无法使用当前位置'), findsOneWidget);
    expect(find.textContaining('未授权定位权限'), findsOneWidget);
    expect(await db.select(db.cities).get(), isEmpty);
    expect(await db.select(db.userProfiles).get(), isEmpty);
    expect(find.text('还没有选择城市'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('city-open-app-settings')));
    await tester.pumpAndSettle();
    expect(location.openAppSettingsCalls, 1);
    expect(
      find.byKey(const ValueKey('city-location-denied-dialog')),
      findsNothing,
    );
    expect(await db.select(db.cities).get(), isEmpty);

    // 永久拒绝：同样弹引导弹窗；点「取消」不打开系统设置、不写库。
    location.next = const LocationOutcome.failure(
      LocationFailureKind.deniedForever,
      LocationMessages.deniedForever,
    );
    await tapUseCurrentLocationToDialog(tester);
    expect(
      find.byKey(const ValueKey('city-location-denied-dialog')),
      findsOneWidget,
    );
    expect(find.textContaining('定位权限已被拒绝'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(location.openAppSettingsCalls, 1, reason: '取消不打开系统设置');
    expect(await db.select(db.cities).get(), isEmpty);
    expect(find.text('还没有选择城市'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('定位服务关闭：弹「去开启」引导弹窗，不写库；去开启调用 openLocationSettings', (
    tester,
  ) async {
    location.next = const LocationOutcome.failure(
      LocationFailureKind.serviceDisabled,
      LocationMessages.serviceDisabled,
    );
    await pumpOnboarding(tester);

    await tapUseCurrentLocationToDialog(tester);

    expect(
      find.byKey(const ValueKey('city-location-settings-off-dialog')),
      findsOneWidget,
    );
    expect(find.text('定位服务未开启'), findsOneWidget);
    expect(find.text(LocationMessages.serviceDisabled), findsOneWidget);
    expect(find.text('去开启'), findsOneWidget);
    expect(await db.select(db.cities).get(), isEmpty);
    expect(await db.select(db.userProfiles).get(), isEmpty);

    await tester.tap(find.byKey(const ValueKey('city-open-location-settings')));
    await tester.pumpAndSettle();
    expect(location.openLocationSettingsCalls, 1);
    expect(location.openAppSettingsCalls, 0);
    expect(
      find.byKey(const ValueKey('city-location-settings-off-dialog')),
      findsNothing,
    );
    expect(await db.select(db.cities).get(), isEmpty);
    expect(await db.select(db.userProfiles).get(), isEmpty);
    expect(find.text('还没有选择城市'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('搜索选定上海：只记住 pending 不写库；开始使用才写上海城市+档案', (tester) async {
    geocoder.results = const [shanghai];
    await pumpOnboarding(tester);

    await searchAndSelect(tester, '上海');

    expect(find.text('已选城市：上海'), findsOneWidget);
    expect(geocoder.queries, ['上海']);
    expect(await db.select(db.cities).get(), isEmpty, reason: '未点开始使用前不写库');
    expect(await db.select(db.userProfiles).get(), isEmpty);

    await tapStart(tester);

    final cities = await db.select(db.cities).get();
    expect(cities, hasLength(1));
    final city = cities.single;
    expect(city.name, '上海');
    expect(city.admArea, '上海市 · 中国');
    expect(city.latitude, closeTo(31.2304, 1e-9));
    expect(city.longitude, closeTo(121.4737, 1e-9));
    expect(city.timezone, 'Asia/Shanghai');
    expect(city.remoteId, '1796236');
    final profile = await db.select(db.userProfiles).getSingle();
    expect(profile.defaultCityId, city.id);
    expect(profile.guideVersion, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('重新定位/重搜：后一次覆盖前一次 pending，最终按最后一次落库', (tester) async {
    geocoder.results = const [shanghai];
    await pumpOnboarding(tester);

    // 先定位（大连市）→ 再搜索上海（覆盖）→ 再定位（大连市，覆盖）。
    await tapUseCurrentLocation(tester);
    expect(find.text('已选城市：大连市'), findsOneWidget);

    await searchAndSelect(tester, '上海');
    expect(find.text('已选城市：上海'), findsOneWidget);
    expect(find.text('已选城市：大连市'), findsNothing);
    expect(await db.select(db.cities).get(), isEmpty);

    await tapUseCurrentLocation(tester);
    expect(find.text('已选城市：大连市'), findsOneWidget);
    expect(find.text('已选城市：上海'), findsNothing);
    expect(await db.select(db.cities).get(), isEmpty);
    expect(await db.select(db.userProfiles).get(), isEmpty);

    await tapStart(tester);

    final cities = await db.select(db.cities).get();
    expect(cities, hasLength(1), reason: '只落最后一次选择，不落前两次');
    expect(cities.single.name, '大连市');
    final profile = await db.select(db.userProfiles).getSingle();
    expect(profile.defaultCityId, cities.single.id);
    expect(location.locateCalls, 2);
    expect(geocoder.queries, ['上海']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('填 Host+Key 后开始使用：凭据保存 + 城市 + 档案都写入', (tester) async {
    await pumpOnboarding(tester);
    await fillCredentials(tester);

    await tapUseCurrentLocation(tester);
    expect(find.text('已选城市：大连市'), findsOneWidget);

    await tapStart(tester);

    expect(store.saves, 1);
    expect(store.creds!.host, 'abc123.qweatherapi.com');
    expect(store.creds!.apiKey, 'secret-key');
    final city = (await db.select(db.cities).get()).single;
    expect(city.name, '大连市');
    final profile = await db.select(db.userProfiles).getSingle();
    expect(profile.defaultCityId, city.id);
    expect(profile.guideVersion, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('800×600 无 overflow；城市卡入口可见、可滚到测试连接', (tester) async {
    await pumpOnboarding(tester, size: const Size(800, 600));
    expect(tester.takeException(), isNull);

    expect(
      find.byKey(const ValueKey('onboarding-use-current-location')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('onboarding-search-city')),
      findsOneWidget,
    );
    expect(find.text('还没有选择城市'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);

    await tester.scrollUntilVisible(
      find.text('测试连接'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('测试连接'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('320×480 无 overflow；底栏「开始使用」完整可见、高 ≥48', (tester) async {
    await pumpOnboarding(tester, size: const Size(320, 480));
    expect(tester.takeException(), isNull);

    final button = find.widgetWithText(FilledButton, '开始使用');
    expect(button, findsOneWidget);
    expect(
      find.ancestor(of: button, matching: find.byType(Scrollable)),
      findsNothing,
      reason: '开始使用固定在底栏，不能放进滚动区',
    );
    final rect = tester.getRect(button);
    expect(rect.top, greaterThanOrEqualTo(0));
    expect(rect.bottom, lessThanOrEqualTo(480.5));
    expect(rect.height, greaterThanOrEqualTo(47.5));

    await tester.scrollUntilVisible(
      find.text('测试连接'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('测试连接'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
