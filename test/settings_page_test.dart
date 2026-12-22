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

  testWidgets('未配置时显示单源状态', (tester) async {
    await pumpSettings(tester);
    expect(find.text('未配置 · 单源'), findsOneWidget);
  });

  testWidgets('填报 Host + Key 后保存进加密存储，并写档城市', (tester) async {
    await pumpSettings(tester);

    await tester.enterText(
        find.byType(TextField).at(0), 'abc123.qweatherapi.com');
    await tester.enterText(find.byType(TextField).at(1), 'secret-key');
    await tester.pump();

    // 状态标签随输入即时变化
    expect(find.text('已配置 · 双源'), findsOneWidget);

    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(store.saves, 1);
    expect(store.creds!.host, 'abc123.qweatherapi.com');
    expect(store.creds!.apiKey, 'secret-key');

    final profile = await db.select(db.userProfiles).getSingleOrNull();
    expect(profile, isNotNull, reason: '保存应写入用户档案');
    expect(profile!.defaultCityId, isNotNull);
    final city = await db.select(db.cities).getSingle();
    expect(city.name, '大连·凌水');
  });

  testWidgets('清除凭据立刻生效', (tester) async {
    store.creds = const WeatherCredentials(host: 'a.qweatherapi.com', apiKey: 'k');
    await pumpSettings(tester);
    expect(find.text('已配置 · 双源'), findsOneWidget);

    await tester.ensureVisible(find.text('清除凭据'));
    await tester.tap(find.text('清除凭据'));
    await tester.pumpAndSettle();

    expect(store.clears, 1);
    expect(store.creds, isNull);
    expect(find.text('未配置 · 单源'), findsOneWidget);
    expect(find.textContaining('已清除'), findsOneWidget);
  });

  testWidgets('只填一半时拒绝保存并给出提示', (tester) async {
    await pumpSettings(tester);

    await tester.enterText(find.byType(TextField).at(0), 'abc.qweatherapi.com');
    await tester.pump();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(store.saves, 0, reason: '半填不该落库');
    expect(find.text('Host 和 Key 要么都填，要么都清空'), findsOneWidget);
  });

  testWidgets('学期设置：入口显示当前开学日/最大周，改完保存落库，取消不改库',
      (tester) async {
    final repo = ScheduleRepository(db);
    await repo.saveSemester(start: '2026-08-31', maxWeek: 19);
    await pumpSettings(tester);

    expect(find.text('学期设置'), findsOneWidget);
    expect(find.text('开学日 2026-08-31 · 最大第 19 周'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('semester-settings-entry')));
    await tester.tap(find.byKey(const ValueKey('semester-settings-entry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('semester-settings-hint')), findsOneWidget);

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
    expect(find.text('开学日 2026-09-07 · 最大第 17 周'), findsOneWidget);
    expect(find.text('学期设置已保存'), findsOneWidget);

    // 再打开，取消不改库。
    await tester.ensureVisible(find.byKey(const ValueKey('semester-settings-entry')));
    await tester.tap(find.byKey(const ValueKey('semester-settings-entry')));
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
  });
}
