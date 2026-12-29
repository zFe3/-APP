import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/data/datasources/weather/weather_clients.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/schedule_repository.dart';
import 'package:student_overview/data/secure_key_store.dart';
import 'package:student_overview/features/settings/settings_page.dart';
import 'package:student_overview/features/timetable/timetable_page.dart';

import 'city_test_support.dart';

/// secure storage 在 widget test 里没有平台通道，用内存实现替身
class _FakeStore implements CredentialStore {
  WeatherCredentials? creds;
  int saves = 0;
  int clears = 0;

  @override
  Future<WeatherCredentials?> read() async => creds;

  @override
  Future<void> save(WeatherCredentials c) async {
    creds = c;
    saves++;
  }

  @override
  Future<void> clear() async {
    creds = null;
    clears++;
  }

  @override
  Future<bool> get hasCredentials async => creds != null;
}

/// R28 2B：设置页 4 组 9 行 + 凭据弹层。
///
/// 覆盖：
/// - 单源/双源状态徽标与凭据编辑收进 `settings-credentials-sheet`（行尾只显示
///   `weather-key-status`「未填写/已配置」）；
/// - 保存凭据只写加密存储，不造城市/档案；已有城市/档案时原样不动；
/// - 清凭据立刻生效（弹层内状态回到单源 + 页面行尾同步为未填写）；
/// - 半填拒绝保存并提示，弹层不关闭；
/// - 课表/学期设置/导入入口已迁出设置页（课表顶栏 pill 可打开学期设置），
///   保存落库/取消不改库由课表顶栏流程与 `semester_settings_test` 承接。
void main() {
  late AppDatabase db;
  late _FakeStore store;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    store = _FakeStore();
  });

  tearDown(() => db.close());

  Future<void> pumpSettings(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dbProvider.overrideWithValue(db),
          credentialStoreProvider.overrideWithValue(store),
        ],
        child: const MaterialApp(home: SettingsPage()),
      ),
    );
    await tester.pumpAndSettle();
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

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    expect(finder, findsOneWidget);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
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

  String currentCity(WidgetTester tester) => tester
      .widget<Text>(find.byKey(const ValueKey('city-current-label')))
      .data!;

  String keyStatus(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const ValueKey('weather-key-status'))).data!;

  testWidgets('未配置时显示单源状态', (tester) async {
    await pumpSettings(tester);

    // 页面行尾是真实状态；「未配置 · 单源」状态徽标在凭据弹层内。
    expect(find.byKey(const ValueKey('weather-key-row')), findsOneWidget);
    expect(keyStatus(tester), '未填写');
    expect(find.text('未配置 · 单源'), findsNothing, reason: '单源徽标收进凭据弹层');
    expect(find.text('已配置 · 双源'), findsNothing);

    await openCredentials(tester);
    expect(find.text('未配置 · 单源'), findsOneWidget);
    expect(find.text('已配置 · 双源'), findsNothing);
    expect(find.byKey(const ValueKey('weather-host-field')), findsOneWidget);
    expect(find.byKey(const ValueKey('weather-key-field')), findsOneWidget);
    expect(find.byKey(const ValueKey('weather-test-button')), findsOneWidget);
    expect(find.byKey(const ValueKey('weather-clear-button')), findsOneWidget);
    expect(find.byKey(const ValueKey('weather-save-button')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('保存凭据不写/不改城市（只写加密存储；城市与档案不被创建或覆盖）', (tester) async {
    // 场景 1：没有城市/档案时保存凭据 → 只写加密存储，不造城市、不写档案。
    await pumpSettings(tester);
    expect(currentCity(tester), '未选择');

    await openCredentials(tester);
    await fillCredentials(tester, 'abc123.qweatherapi.com', 'secret-key');

    // 弹层内状态徽标随输入即时变化。
    expect(find.text('已配置 · 双源'), findsOneWidget);
    expect(find.text('未配置 · 单源'), findsNothing);

    await tapVisible(tester, find.byKey(const ValueKey('weather-save-button')));
    expect(
      find.byKey(const ValueKey('settings-credentials-sheet')),
      findsNothing,
      reason: '保存凭据后关闭弹层',
    );
    expect(find.text('已保存'), findsOneWidget);

    expect(store.saves, 1);
    expect(store.creds!.host, 'abc123.qweatherapi.com');
    expect(store.creds!.apiKey, 'secret-key');

    expect(await db.select(db.cities).get(), isEmpty, reason: '保存凭据不得造城市');
    expect(
      await db.select(db.userProfiles).get(),
      isEmpty,
      reason: '保存凭据不得写档案',
    );
    expect(currentCity(tester), '未选择', reason: '保存凭据不改当前城市');
    expect(keyStatus(tester), '已配置');

    // 场景 2：已有城市/档案时保存凭据 → 城市行、默认城市、档案原样不动。
    final seeded = await seedCity(
      db,
      name: '大连·凌水',
      admArea: '辽宁',
      latitude: 38.95,
      longitude: 121.58,
    );
    await seedProfile(db, defaultCityId: seeded.id, notifyEnabled: false);
    // 先卸掉旧页面（否则 SettingsPage 的 State 会被复用，不会重新 _load）；
    // 再重新 pump 一个全新的 ProviderScope + SettingsPage。
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await pumpSettings(tester);
    expect(currentCity(tester), '大连·凌水');
    expect(
      find.textContaining('当前城市：'),
      findsNothing,
      reason: '当前城市值放行尾，不再有「当前城市：」前缀',
    );
    // 上一场景保存的凭据已回填：页面行尾为已配置。
    expect(keyStatus(tester), '已配置');
    expect(find.text('和风天气'), findsOneWidget);

    await openCredentials(tester);
    expect(find.text('已配置 · 双源'), findsOneWidget);
    await fillCredentials(tester, 'new.qweatherapi.com', 'new-key');
    await tapVisible(tester, find.byKey(const ValueKey('weather-save-button')));
    expect(find.byKey(const ValueKey('settings-credentials-sheet')), findsNothing);

    final cities = await db.select(db.cities).get();
    expect(cities, hasLength(1), reason: '保存不得新增/覆盖城市');
    expect(cities.single.id, seeded.id);
    expect(cities.single.name, '大连·凌水');
    final profile = await db.select(db.userProfiles).getSingle();
    expect(profile.defaultCityId, seeded.id, reason: '默认城市不变');
    expect(store.saves, 2);
    expect(store.creds!.host, 'new.qweatherapi.com');
    expect(store.creds!.apiKey, 'new-key');
    expect(currentCity(tester), '大连·凌水');
    expect(tester.takeException(), isNull);
  });

  testWidgets('清除凭据立刻生效', (tester) async {
    store.creds = const WeatherCredentials(host: 'a.qweatherapi.com', apiKey: 'k');
    await pumpSettings(tester);
    expect(keyStatus(tester), '已配置');
    expect(find.text('已配置 · 双源'), findsNothing, reason: '徽标在弹层内');

    await openCredentials(tester);
    expect(find.text('已配置 · 双源'), findsOneWidget);

    await tapVisible(tester, find.byKey(const ValueKey('weather-clear-button')));
    expect(store.clears, 1);
    expect(store.creds, isNull);
    // 清除后弹层留在原地显示单源状态与提示，页面行尾同步为未填写。
    expect(find.byKey(const ValueKey('settings-credentials-sheet')), findsOneWidget);
    expect(find.text('未配置 · 单源'), findsOneWidget);
    expect(find.textContaining('已清除'), findsOneWidget);
    expect(keyStatus(tester), '未填写');

    await tapVisible(
      tester,
      find.byKey(const ValueKey('settings-credentials-close')),
    );
    expect(find.byKey(const ValueKey('settings-credentials-sheet')), findsNothing);
    expect(find.text('未配置 · 单源'), findsNothing);
    expect(keyStatus(tester), '未填写');
    expect(find.text('Open-Meteo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('只填一半时拒绝保存并给出提示', (tester) async {
    await pumpSettings(tester);

    await openCredentials(tester);
    await tester.enterText(
      find.byKey(const ValueKey('weather-host-field')),
      'abc.qweatherapi.com',
    );
    await tester.pump();
    expect(find.text('未配置 · 单源'), findsOneWidget);

    await tapVisible(tester, find.byKey(const ValueKey('weather-save-button')));

    expect(store.saves, 0, reason: '半填不该落库');
    expect(store.clears, 0);
    expect(
      find.byKey(const ValueKey('settings-credentials-sheet')),
      findsOneWidget,
      reason: '半填不关闭弹层',
    );
    expect(find.text('Host 和 Key 要么都填，要么都清空'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('settings-credentials-message')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('学期设置已迁出设置页：设置页无课表/学期入口，课表顶栏 pill 可打开并保存/取消',
      (tester) async {
    final repo = ScheduleRepository(db);
    await repo.saveSemester(start: '2026-08-31', maxWeek: 19);
    await pumpSettings(tester);

    // 设置页已移除「我的课表 / 学期设置 / 导入」入口（迁到课表顶栏）。
    expect(find.byKey(const ValueKey('semester-settings-entry')), findsNothing);
    for (final oldText in const ['课表', '我的课表', '学期设置', '导入', '导入课表']) {
      expect(
        find.textContaining(oldText),
        findsNothing,
        reason: '设置页不应再出现「$oldText」',
      );
    }

    // 课表顶栏 pill 仍可打开学期设置：入口在顶栏，弹窗显示当前开学日/最大周。
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dbProvider.overrideWithValue(db),
          credentialStoreProvider.overrideWithValue(store),
        ],
        child: const MaterialApp(home: TimetablePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('semester-settings-entry')),
      findsOneWidget,
      reason: '学期设置入口在课表顶栏',
    );
    expect(find.byKey(const ValueKey('semester-settings')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('semester-settings')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('学期设置'),
      ),
      findsOneWidget,
      reason: '弹窗标题「学期设置」',
    );
    expect(
      find.text('学期设置'),
      findsNWidgets(2),
      reason: '顶栏 pill + 弹窗标题同名两处',
    );
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('semester-settings-start')))
          .controller!
          .text,
      '2026-08-31',
    );
    expect(
      tester
          .widget<TextField>(
              find.byKey(const ValueKey('semester-settings-max-week')))
          .controller!
          .text,
      '19',
    );

    // 改完保存落库。
    await tester.enterText(
      find.byKey(const ValueKey('semester-settings-start')),
      '2026-09-07',
    );
    await tester.enterText(
      find.byKey(const ValueKey('semester-settings-max-week')),
      '17',
    );
    await tester.tap(find.byKey(const ValueKey('semester-settings-save')));
    await tester.pumpAndSettle();
    var sem = await repo.semesterInfo();
    expect(sem.start, '2026-09-07');
    expect(sem.maxWeek, 17);
    expect(find.text('学期设置已保存'), findsOneWidget);

    // 再打开，取消不改库。
    await tester.tap(find.byKey(const ValueKey('semester-settings')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('semester-settings-start')),
      '2027-01-01',
    );
    await tester.tap(find.byKey(const ValueKey('semester-settings-cancel')));
    await tester.pumpAndSettle();
    sem = await repo.semesterInfo();
    expect(sem.start, '2026-09-07');
    expect(sem.maxWeek, 17);
    expect(tester.takeException(), isNull);
  });
}
