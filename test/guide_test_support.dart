import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/app.dart';
import 'package:student_overview/app/city_providers.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/app/shell_tab.dart';
import 'package:student_overview/app/widgets/mochi_bottom_nav.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/features/guide/guide_content.dart';

import 'city_test_support.dart';
import 'support/reminder_fakes.dart';

/// R21 引导测试共用的固定「现在」：周一 2026-12-21 20:00。
///
/// 与 `probeWeather()`（2026-12-21 的 08/12/18 点）和城市测试时钟对齐，
/// 避免跨天/跨周导致首页内容抖动。
final DateTime kGuideNow = DateTime(2026, 12, 21, 20);

/// 测试种子时间（远早于真实 `DateTime.now()`，便于断言 `updated_at` 被更新）。
final DateTime kGuideSeedTime = DateTime(2020, 1, 1, 8);

AppDatabase newGuideDb() => AppDatabase.forTesting(NativeDatabase.memory());

/// 插入一个默认城市（大连·凌水），返回城市行。
Future<City> seedGuideCity(AppDatabase db) async {
  final id = await db
      .into(db.cities)
      .insert(
        CitiesCompanion.insert(
          name: '大连·凌水',
          latitude: 38.95,
          longitude: 121.58,
          createdAt: kGuideSeedTime,
        ),
      );
  return (db.select(db.cities)..where((c) => c.id.equals(id))).getSingle();
}

/// 插入一条用户档案（id=1）。默认「新用户」`guide_version = 0`。
///
/// 可指定 `guideVersion`（1 = 老用户）与其它列，用来断言引导完成只写
/// `guide_version` + `updated_at`、不动提醒/温度单位/默认城市等列。
Future<void> seedGuideProfile(
  AppDatabase db, {
  int guideVersion = 0,
  int? defaultCityId,
  bool notifyEnabled = true,
  int notifyHour = 7,
  int notifyMinute = 0,
  String tempUnit = 'C',
  double tempBiasC = 0,
  String algoVersion = 'v1',
  DateTime? createdAt,
  DateTime? updatedAt,
}) async {
  await db
      .into(db.userProfiles)
      .insert(
        UserProfilesCompanion.insert(
          id: const Value(1),
          defaultCityId: Value(defaultCityId),
          notifyEnabled: Value(notifyEnabled),
          notifyHour: Value(notifyHour),
          notifyMinute: Value(notifyMinute),
          tempUnit: Value(tempUnit),
          tempBiasC: Value(tempBiasC),
          algoVersion: Value(algoVersion),
          guideVersion: Value(guideVersion),
          createdAt: createdAt ?? kGuideSeedTime,
          updatedAt: updatedAt ?? kGuideSeedTime,
        ),
      );
}

/// 默认「新用户」种子：城市 + 档案（guide_version=0）。
Future<City> seedNewUser(AppDatabase db) async {
  final city = await seedGuideCity(db);
  await seedGuideProfile(db, defaultCityId: city.id);
  return city;
}

/// 默认「老用户」种子：城市 + 档案（guide_version=1）→ 启动不自动弹引导。
Future<City> seedOldUser(AppDatabase db) async {
  final city = await seedGuideCity(db);
  await seedGuideProfile(db, defaultCityId: city.id, guideVersion: 1);
  return city;
}

/// pump 完整 `StudentOverviewApp`（真实主题/本地化/路由/启动副作用）。
///
/// - 每次调用都用新的 `ProviderScope`（默认新 `UniqueKey`）→ 模拟一次「重启」；
/// - 时钟全部固定到 [kGuideNow]；天气换成首页同款假数据（不联网）；
/// - 定位/逆地理/地理编码/凭据/提醒平台都用内存假实现（不碰平台通道）；
/// - 传 `size` 可改测试视口（默认 800×600）。
Future<void> pumpGuideApp(
  WidgetTester tester, {
  required AppDatabase db,
  FakeCredentialStore? store,
  FakeReminderPlatform? reminderPlatform,
  Key? scopeKey,
  Size? size,
}) async {
  if (size != null) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }
  final fakeStore = store ?? FakeCredentialStore();
  final platform = reminderPlatform ?? FakeReminderPlatform();
  await tester.pumpWidget(
    ProviderScope(
      key: scopeKey ?? UniqueKey(),
      overrides: [
        dbProvider.overrideWithValue(db),
        credentialStoreProvider.overrideWithValue(fakeStore),
        reminderPlatformProvider.overrideWithValue(platform),
        locationServiceProvider.overrideWithValue(FakeLocationService()),
        reverseGeocoderProvider.overrideWithValue(FakeReverseGeocoder()),
        geocodingClientProvider.overrideWithValue(FakeGeocodingClient()),
        laundryClockProvider.overrideWithValue(() => kGuideNow),
        todoClockProvider.overrideWithValue(() => kGuideNow),
        focusClockProvider.overrideWithValue(() => kGuideNow),
        weatherProvider.overrideWith((ref) async => probeWeather()),
      ],
      child: const StudentOverviewApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// 读 `user_profiles` 唯一一行（引导完成/跳过后的落库断言）。
Future<UserProfile> readGuideProfile(AppDatabase db) =>
    (db.select(db.userProfiles)..where((t) => t.id.equals(1))).getSingle();

/// 断言当前显示的是引导第 [index] 步（标题 / 进度 / 正文 / 按钮文案）。
void expectGuideStep(WidgetTester tester, int index) {
  final step = kGuideSteps[index];
  expect(find.byKey(const Key('quick-start-guide')), findsOneWidget);
  expect(find.text(step.title), findsOneWidget, reason: '应显示第 ${index + 1} 步标题');
  expect(find.text(step.body), findsOneWidget);
  expect(find.text(guideProgressLabel(index)), findsOneWidget);
  expect(find.byKey(const Key('guide-title')), findsOneWidget);
  expect(find.byKey(const Key('guide-body')), findsOneWidget);
  expect(find.byKey(const Key('guide-progress')), findsOneWidget);
  expect(find.byKey(const Key('guide-card')), findsOneWidget);
  expect(find.byKey(const Key('guide-skip')), findsOneWidget);
  expect(find.byKey(const Key('guide-prev')), findsOneWidget);
  expect(find.byKey(const Key('guide-next')), findsOneWidget);
  // 末步按钮文案是「完成」，其余是「下一步」。
  expect(
    find.descendant(
      of: find.byKey(const Key('guide-next')),
      matching: find.text(index == kGuideSteps.length - 1 ? '完成' : '下一步'),
    ),
    findsOneWidget,
  );
}

/// 点「下一步」并等转场/测量结束。
Future<void> tapGuideNext(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('guide-next')));
  await tester.pumpAndSettle();
}

/// 点「上一步」并等转场/测量结束。
Future<void> tapGuidePrev(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('guide-prev')));
  await tester.pumpAndSettle();
}

/// 点「跳过」并等落库/回今天 Tab 结束。
Future<void> tapGuideSkip(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('guide-skip')));
  await tester.pumpAndSettle();
}

/// 从当前步一路点「下一步」走到最后一步（不点完成）。
Future<void> advanceGuideToLastStep(WidgetTester tester) async {
  while (find.text('完成').evaluate().isEmpty) {
    await tapGuideNext(tester);
  }
}

/// 当前壳层选中的 Tab（读底栏 `MochiBottomNav.selectedIndex`；壳层未挂载时 null）。
///
/// R28 2B：`StudentOverviewApp` 的首页是五 Tab 壳层 `AppShell`（今天/试衣间/
/// 课表/待办/设置），当前页 = 底栏选中的 Tab；IndexedStack 会把访问过的 Tab
/// 保留在树里，因此「现在在哪一页」以底栏选中项为准。
ShellTab? currentShellTab(WidgetTester tester) {
  final finder = find.byType(MochiBottomNav);
  if (finder.evaluate().isEmpty) return null;
  final index = tester.widget<MochiBottomNav>(finder).selectedIndex;
  return ShellTab.values[index];
}

/// 进入设置 Tab（R28 2B：设置入口从首页 AppBar 迁到底栏「设置」Tab）。
Future<void> openSettingsFromHome(WidgetTester tester) async {
  final tab = find.byKey(const ValueKey('shell-tab-settings'));
  expect(tab, findsOneWidget, reason: '底栏应有「设置」Tab');
  await tester.tap(tab);
  await tester.pumpAndSettle();
}

/// 设置页「新手引导」重放入口（在「帮助」分组，可能需滚动到可见）。
Future<void> tapSettingsGuideReplay(WidgetTester tester) async {
  final finder = find.byKey(const Key('settings-guide-replay'));
  expect(finder, findsOneWidget, reason: '设置页应有「新手引导」重放入口');
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
