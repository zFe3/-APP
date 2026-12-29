import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/widgets/app_widgets.dart';
import 'package:student_overview/data/datasources/geo/reverse_geocoder.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/location/location_service.dart';

import 'city_test_support.dart';
import 'support/reminder_fakes.dart';

/// 设置页「使用当前位置」：成功/降级/拒绝/服务关闭/超时/去重/loading。
void main() {
  late AppDatabase db;
  late FakeCredentialStore store;
  late FakeReminderPlatform platform;
  late FakeLocationService location;
  late FakeReverseGeocoder reverse;
  late FakeGeocodingClient geocoder;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    store = FakeCredentialStore();
    platform = FakeReminderPlatform();
    location = FakeLocationService();
    reverse = FakeReverseGeocoder();
    geocoder = FakeGeocodingClient();
  });

  tearDown(() => db.close());

  Future<CityProbeCalls> pump(WidgetTester tester) => pumpSettingsWithCity(
    tester,
    db: db,
    store: store,
    platform: platform,
    location: location,
    reverseGeocoder: reverse,
    geocodingClient: geocoder,
  );

  Future<void> tapUseCurrentLocation(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('city-use-current-location')));
    await tester.pumpAndSettle();
  }

  /// 点「使用当前位置」并等引导对话框出现。
  ///
  /// 对话框打开期间按钮上的 loading 动画还在转，pumpAndSettle 会一直等动画
  /// 直到超时；这里用两次定时 pump 让对话框入场动画走完即可。
  Future<void> tapUseCurrentLocationToDialog(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('city-use-current-location')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  String currentCity(WidgetTester tester) => tester
      .widget<Text>(find.byKey(const ValueKey('city-current-label')))
      .data!;

  /// 行式城市（R28 2B）：当前城市值在行尾 `city-current-label`，不再有
  /// 「当前城市：X」前缀。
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

  MochiListRow useCurrentLocationRow(WidgetTester tester) => tester.widget<MochiListRow>(
        find.byKey(const ValueKey('city-use-current-location')),
      );

  testWidgets('使用当前位置成功：写最近城市名+默认、刷新天气/穿搭、重排每日通知', (tester) async {
    await seedProfile(db, notifyEnabled: true);
    location.next = const LocationOutcome.success(
      latitude: 38.914,
      longitude: 121.614,
    );
    reverse.result = const ReverseGeocodeResult(
      name: '大连市',
      admin1: '辽宁省',
      country: '中国',
    );
    final calls = await pump(tester);
    expect(calls.weather, 1);
    expect(calls.outfit, 1);
    expectCurrentCity(tester, '未选择');

    await tapUseCurrentLocation(tester);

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
    expect(profile.defaultCityId, city.id);

    expectCurrentCity(tester, '大连市');
    expect(find.text('已定位：大连市'), findsOneWidget);
    expect(calls.weather, 2, reason: '选城市后天气应重算');
    expect(calls.outfit, 2, reason: '穿搭随天气重算');
    expect(platform.scheduled, hasLength(1), reason: '每日通知应重排');
    expect(platform.calls, contains('scheduleDaily'));
    expect(platform.calls, contains('ensurePrefetchWork'));
    expect(location.locateCalls, 1);
    expect(reverse.calls, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('逆地理失败降级：写「当前位置」+ 坐标 + 默认，提示降级文案', (tester) async {
    await seedProfile(db, notifyEnabled: false);
    location.next = const LocationOutcome.success(
      latitude: 31.23,
      longitude: 121.47,
    );
    reverse.error = const ReverseGeocodeException('逆地理编码失败');
    final calls = await pump(tester);

    await tapUseCurrentLocation(tester);

    final city = (await db.select(db.cities).get()).single;
    expect(city.name, '当前位置');
    expect(city.admArea, isNull);
    expect(city.latitude, closeTo(31.23, 1e-9));
    expect(city.longitude, closeTo(121.47, 1e-9));
    final profile = await db.select(db.userProfiles).getSingle();
    expect(profile.defaultCityId, city.id);

    expectCurrentCity(tester, '当前位置');
    expect(find.text('已定位到当前位置（未能识别城市名）'), findsOneWidget);
    expect(calls.weather, 2);
    expect(calls.outfit, 2);
    expect(reverse.calls, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('逆地理超时降级：不阻塞定位成功，仍写「当前位置」+ 坐标 + 默认', (tester) async {
    await seedProfile(db, notifyEnabled: true);
    location.next = const LocationOutcome.success(
      latitude: 45.80,
      longitude: 126.53,
    );
    reverse.error = const ReverseGeocodeException(
      '逆地理编码超时',
      kind: ReverseGeocodeFailure.timeout,
    );
    final calls = await pump(tester);

    await tapUseCurrentLocation(tester);

    final city = (await db.select(db.cities).get()).single;
    expect(city.name, '当前位置');
    expect(city.latitude, closeTo(45.80, 1e-9));
    expect(city.longitude, closeTo(126.53, 1e-9));
    expect(
      (await db.select(db.userProfiles).getSingle()).defaultCityId,
      city.id,
    );
    expectCurrentCity(tester, '当前位置');
    expect(find.text('已定位到当前位置（未能识别城市名）'), findsOneWidget);
    expect(calls.weather, 2);
    expect(calls.outfit, 2);
    expect(platform.scheduled, hasLength(1), reason: '降级也算定位成功，应重排通知');
    expect(tester.takeException(), isNull);
  });

  testWidgets('拒绝/永久拒绝：弹引导对话框，去设置调用 openAppSettings，不写库', (tester) async {
    await seedProfile(db, notifyEnabled: true);
    location.next = const LocationOutcome.failure(
      LocationFailureKind.denied,
      LocationMessages.denied,
    );
    final calls = await pump(tester);

    await tapUseCurrentLocationToDialog(tester);

    expect(
      find.byKey(const ValueKey('city-location-denied-dialog')),
      findsOneWidget,
    );
    expect(find.textContaining('未授权定位权限'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('city-open-app-settings')),
      findsOneWidget,
    );
    expect(await db.select(db.cities).get(), isEmpty);
    expect(
      (await db.select(db.userProfiles).getSingle()).defaultCityId,
      isNull,
    );
    expectCurrentCity(tester, '未选择');
    expect(calls.weather, 1, reason: '失败不触发天气重算');

    await tester.tap(find.byKey(const ValueKey('city-open-app-settings')));
    await tester.pumpAndSettle();
    expect(location.openAppSettingsCalls, 1);
    expect(
      find.byKey(const ValueKey('city-location-denied-dialog')),
      findsNothing,
    );
    expect(await db.select(db.cities).get(), isEmpty);

    // 永久拒绝：同样弹引导对话框（文案说明已被拒绝）。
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
    await tester.tap(find.byKey(const ValueKey('city-open-app-settings')));
    await tester.pumpAndSettle();
    expect(location.openAppSettingsCalls, 2);
    expect(await db.select(db.cities).get(), isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('定位服务关闭：弹「去开启」对话框，调用 openLocationSettings，不写库', (tester) async {
    await seedProfile(db, notifyEnabled: false);
    location.next = const LocationOutcome.failure(
      LocationFailureKind.serviceDisabled,
      LocationMessages.serviceDisabled,
    );
    await pump(tester);

    await tapUseCurrentLocationToDialog(tester);

    expect(
      find.byKey(const ValueKey('city-location-settings-off-dialog')),
      findsOneWidget,
    );
    expect(find.text('定位服务未开启'), findsOneWidget, reason: '对话框标题');
    expect(find.text(LocationMessages.serviceDisabled), findsOneWidget);
    expect(find.text('去开启'), findsOneWidget);
    expect(await db.select(db.cities).get(), isEmpty);

    await tester.tap(find.byKey(const ValueKey('city-open-location-settings')));
    await tester.pumpAndSettle();
    expect(location.openLocationSettingsCalls, 1);
    expect(location.openAppSettingsCalls, 0);
    expect(
      find.byKey(const ValueKey('city-location-settings-off-dialog')),
      findsNothing,
    );
    expect(await db.select(db.cities).get(), isEmpty);
    expect(
      (await db.select(db.userProfiles).getSingle()).defaultCityId,
      isNull,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('定位超时：中文提示，不弹窗、不写库', (tester) async {
    await seedProfile(db, notifyEnabled: false);
    location.next = const LocationOutcome.failure(
      LocationFailureKind.timeout,
      LocationMessages.timeout,
    );
    final calls = await pump(tester);

    await tapUseCurrentLocation(tester);

    expect(find.textContaining('定位超时'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('city-location-denied-dialog')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('city-location-settings-off-dialog')),
      findsNothing,
    );
    expect(await db.select(db.cities).get(), isEmpty);
    expect(
      (await db.select(db.userProfiles).getSingle()).defaultCityId,
      isNull,
    );
    expect(calls.weather, 1);
    expectCurrentCity(tester, '未选择');
    expect(tester.takeException(), isNull);
  });

  testWidgets('GPS 坐标近似去重：复用已有预设城市行，不重复插入', (tester) async {
    final preset = await seedCity(
      db,
      name: '大连·市区',
      admArea: '辽宁',
      latitude: 38.91,
      longitude: 121.61,
    );
    await seedProfile(db, defaultCityId: preset.id, notifyEnabled: true);
    location.next = const LocationOutcome.success(
      latitude: 38.914,
      longitude: 121.614,
    );
    reverse.result = const ReverseGeocodeResult(
      name: '大连',
      admin1: '辽宁省',
      country: '中国',
    );
    final calls = await pump(tester);
    expectCurrentCity(tester, '大连·市区');

    await tapUseCurrentLocation(tester);

    final cities = await db.select(db.cities).get();
    expect(cities, hasLength(1), reason: '同城近似坐标复用，不新增行');
    final city = cities.single;
    expect(city.id, preset.id);
    expect(city.name, '大连');
    expect(city.admArea, '辽宁省 · 中国');
    expect(city.latitude, closeTo(38.914, 1e-9));
    expect(city.longitude, closeTo(121.614, 1e-9));
    expect(
      (await db.select(db.userProfiles).getSingle()).defaultCityId,
      preset.id,
    );
    expectCurrentCity(tester, '大连');
    expect(find.text('已定位：大连'), findsOneWidget);
    expect(calls.weather, 2);
    expect(calls.outfit, 2);
    expect(platform.scheduled, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('定位中：按钮禁用并显示进度，完成后恢复', (tester) async {
    await seedProfile(db, notifyEnabled: false);
    final completer = Completer<LocationOutcome>();
    location.pending = completer;
    reverse.result = const ReverseGeocodeResult(
      name: '大连市',
      admin1: '辽宁省',
      country: '中国',
    );
    await pump(tester);

    await tester.tap(find.byKey(const ValueKey('city-use-current-location')));
    await tester.pump();

    // 行式「使用当前位置」：定位中整行禁用（不可再触发）、进度在行尾 trailing。
    expect(
      find.byKey(const ValueKey('city-location-progress')),
      findsOneWidget,
    );
    final locatingRow = useCurrentLocationRow(tester);
    expect(locatingRow.enabled, isFalse, reason: '定位中整行应禁用');
    expect(locatingRow.onTap, isNull, reason: '定位中不再触发定位');
    expect(locatingRow.showChevron, isFalse, reason: '定位中不显示箭头');
    expect(find.text('定位中…'), findsOneWidget);

    // 定位中再点也不应重复触发。
    await tester.tap(
      find.byKey(const ValueKey('city-use-current-location')),
      warnIfMissed: false,
    );
    await tester.pump();
    expect(location.locateCalls, 1, reason: '定位中不可重复触发');

    completer.complete(
      const LocationOutcome.success(latitude: 38.914, longitude: 121.614),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('city-location-progress')), findsNothing);
    expect(find.text('定位中…'), findsNothing);
    final restoredRow = useCurrentLocationRow(tester);
    expect(restoredRow.enabled, isTrue, reason: '定位完成后行恢复可点');
    expect(restoredRow.onTap, isNotNull);
    expectCurrentCity(tester, '大连市');
    final profile = await db.select(db.userProfiles).getSingle();
    expect(profile.defaultCityId, isNotNull);
    expect(tester.takeException(), isNull);
  });
}
