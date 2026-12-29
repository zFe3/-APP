import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/app_theme.dart';
import 'package:student_overview/app/city_providers.dart';
import 'package:student_overview/app/icons/unipage_icons.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/app/widgets/app_widgets.dart';
import 'package:student_overview/data/datasources/geo/city_search_result.dart';
import 'package:student_overview/data/datasources/geo/reverse_geocoder.dart';
import 'package:student_overview/data/datasources/weather/weather_clients.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/location/location_service.dart';
import 'package:student_overview/data/reminders/reminder_platform.dart';
import 'package:student_overview/data/reminders/reminder_settings_repository.dart';
import 'package:student_overview/features/guide/guide_controller.dart';
import 'package:student_overview/features/help/help_center_page.dart';
import 'package:student_overview/features/settings/about_page.dart';
import 'package:student_overview/features/settings/settings_page.dart';

import 'city_test_support.dart';
import 'support/reminder_fakes.dart';

/// R28 2B 设置页（A：4 组 9 行）验收：
/// - 组标题 4 个逐字唯一、顺序固定；9 行标题逐字唯一；无课表/我的课表/学期设置/导入；
/// - 非懒构建（SingleChildScrollView + Column，无 ListView）；`?` 在 AppBar；
///   `保存` 唯一且固定在 bottomNavigationBar（不在滚动区）；
/// - 锁定换装提醒：Switch 禁用（onChanged == null）+ 副文「暂未开放」；
/// - 城市：当前城市行打开搜索对话框并写库；使用当前位置走定位（进度/禁用/写库）；
/// - 凭据弹层：Host/Key 输入 → 保存只写凭据（不造城市/档案）、半填拒绝、清除含「已清除」；
/// - 提醒权限弹层：保留全部权限行/按钮 Key；缺权限提示来自真实状态；开关/时间选择可用；
/// - 引导重放、帮助中心、关于页入口；320×480 / 360×800 无 overflow；暗色无异常。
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

  Future<void> pumpSettings(
    WidgetTester tester, {
    Size size = const Size(360, 800),
    ThemeData? theme,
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
          reminderPlatformProvider.overrideWithValue(platform),
          locationServiceProvider.overrideWithValue(location),
          reverseGeocoderProvider.overrideWithValue(reverse),
          geocodingClientProvider.overrideWithValue(geocoder),
        ],
        child: MaterialApp(
          theme: theme ?? AppTheme.light(),
          home: const SettingsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapRow(WidgetTester tester, String key) async {
    final finder = find.byKey(ValueKey(key));
    expect(finder, findsOneWidget, reason: '缺少可点行 $key');
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// 弹层内控件可能滚出视口（MochiSheet 头部随内容滚动）：先滚到可见再点。
  Future<void> tapVisibleKey(WidgetTester tester, String key) async {
    final finder = find.byKey(ValueKey(key));
    expect(finder, findsOneWidget, reason: '缺少可点控件 $key');
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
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

  const groupTitles = ['城市与定位', '提醒与天气', '使用贴士 · 帮助', '关于'];
  const rowTitles = [
    '当前城市',
    '使用当前位置',
    '每日晨报提醒',
    '锁定换装提醒',
    '天气源',
    '和风天气 Key',
    '重看新手引导',
    '使用帮助中心',
    '关于 Unipage',
  ];

  group('A · 4 组 9 行（无课表）', () {
    testWidgets('4 组标题/9 行标题逐字唯一且顺序固定；非懒构建；无课表旧入口；保存栏固定', (tester) async {
      await pumpSettings(tester);

      for (final title in groupTitles) {
        expect(find.text(title), findsOneWidget, reason: '分组标题「$title」应恰好 1 个');
        expect(
          find.descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.text(title),
          ),
          findsOneWidget,
          reason: '分组标题「$title」应在页面滚动视图内',
        );
      }
      // 顺序：城市与定位 → 提醒与天气 → 使用贴士 · 帮助 → 关于。
      double? previousTop;
      for (final title in groupTitles) {
        final top = tester.getTopLeft(find.text(title)).dy;
        if (previousTop != null) {
          expect(top, greaterThan(previousTop), reason: '「$title」应在上一组下方');
        }
        previousTop = top;
      }
      // 提醒权限入口在「提醒与天气」组头，不计入 9 行。
      final permissionsEntry = find.byKey(
        const ValueKey('reminder-permissions-open'),
      );
      expect(permissionsEntry, findsOneWidget);
      expect(find.text('提醒权限'), findsOneWidget);
      expect(
        tester.getTopLeft(permissionsEntry).dy,
        lessThan(tester.getTopLeft(find.text('每日晨报提醒')).dy),
        reason: '「提醒权限」应在组头（每日晨报提醒行之上）',
      );

      for (final title in rowTitles) {
        expect(find.text(title), findsOneWidget, reason: '行标题「$title」应恰好 1 个');
      }

      // 非懒构建：SingleChildScrollView + Column，无 ListView。
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(find.byType(ListView), findsNothing);
      expect(find.byType(MochiListSection), findsNWidgets(4));

      // 课表入口彻底移除：设置页不得出现课表/我的课表/学期设置/导入等字样。
      for (final oldText in const ['课表', '我的课表', '学期设置', '导入', '导入课表']) {
        expect(find.text(oldText), findsNothing, reason: '设置页不应出现「$oldText」');
      }
      expect(find.textContaining('课表'), findsNothing);
      expect(find.textContaining('学期设置'), findsNothing);
      expect(find.textContaining('我的课表'), findsNothing);
      expect(find.textContaining('导入'), findsNothing);
      expect(find.byKey(const ValueKey('semester-settings-entry')), findsNothing);

      // `?` 在 AppBar 左上（根页无返回键）。
      final helpButton = find.byKey(const ValueKey('app-help-button'));
      expect(helpButton, findsOneWidget);
      expect(
        find.descendant(of: find.byType(AppBar), matching: helpButton),
        findsOneWidget,
        reason: '`?` 应在 AppBar 里',
      );
      expect(find.byKey(const ValueKey('app-page-back')), findsNothing);
      expect(find.text('Unipage'), findsOneWidget);
      expect(find.text('设置'), findsOneWidget);
      expect(find.text('把一页调成你的 · v0.5.0'), findsOneWidget);
      expect(find.text('v0.5.0'), findsOneWidget);

      // 真实初始状态（不写死示例）：未选城市 / Open-Meteo / 未填写。
      expect(find.text('未选择'), findsOneWidget);
      expect(find.text('Open-Meteo'), findsOneWidget);
      expect(find.text('未填写'), findsOneWidget);
      expect(find.text('和风天气'), findsNothing);

      // 锁定换装提醒：禁用占位（Switch 禁用 + 副文说明 + 行禁用）。
      final lockedSwitch = tester.widget<Switch>(
        find.byKey(const ValueKey('locked-outfit-reminder-switch')),
      );
      expect(lockedSwitch.onChanged, isNull, reason: '锁定换装提醒开关必须禁用');
      expect(lockedSwitch.value, isFalse);
      final lockedRow = find.byKey(const ValueKey('locked-outfit-reminder-card'));
      expect(lockedRow, findsOneWidget);
      expect(
        find.descendant(of: lockedRow, matching: find.text('暂未开放 · 后续版本接入')),
        findsOneWidget,
      );
      expect(
        tester.widget<MochiListRow>(lockedRow).enabled,
        isFalse,
        reason: '锁定换装提醒行整体禁用（不做死按钮）',
      );
      // 整行不可点直证：行本身没有 onTap（不包 InkWell），不是「可点但被 enabled 兜住」。
      expect(
        tester.widget<MochiListRow>(lockedRow).onTap,
        isNull,
        reason: '锁定换装提醒整行不可点（不传 onTap）',
      );
      expect(
        find.descendant(of: lockedRow, matching: find.byType(InkWell)),
        findsNothing,
        reason: '行内无 InkWell：点行/点开关都无波纹、无路由、无弹层',
      );

      // 底部保存栏：唯一「保存」+ FilledButton + 不在滚动区。
      expect(find.text('保存'), findsOneWidget);
      final saveButton = find.byKey(const ValueKey('settings-save-button'));
      expect(saveButton, findsOneWidget);
      expect(tester.widget(saveButton), isA<FilledButton>());
      expect(find.widgetWithText(FilledButton, '保存'), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text('保存'),
          matching: find.byType(SingleChildScrollView),
        ),
        findsNothing,
        reason: '「保存」不得挪进滚动区',
      );

      // 旧内联输入框不再出现在页面（改在凭据弹层内）。
      expect(find.byType(TextField), findsNothing);
      expect(find.text('未配置 · 单源'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('旧入口文案清零：设置页无「首页专注卡」「右下角添加待办」等旧描述', (tester) async {
      await pumpSettings(tester);
      for (final oldText in const [
        '首页专注卡',
        '专注卡',
        '我的课表',
        '在设置里找课表',
        '右下角「添加待办」',
        '课表导入',
      ]) {
        expect(find.textContaining(oldText), findsNothing, reason: '旧文案「$oldText」应清零');
      }
      expect(tester.takeException(), isNull);
    });
  });

  group('B · 城市与定位', () {
    testWidgets('当前城市行打开搜索对话框；搜索选中后写库并更新当前城市', (tester) async {
      await seedProfile(db, notifyEnabled: false);
      geocoder.results = const [shanghai];
      await pumpSettings(tester);

      expect(find.text('未选择'), findsOneWidget);
      await tapRow(tester, 'city-search-open');

      expect(find.byKey(const ValueKey('city-search-dialog')), findsOneWidget);
      expect(find.text('搜索城市'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('city-search-input')),
        '上海',
      );
      await tester.tap(find.byKey(const ValueKey('city-search-submit')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('city-search-result-0')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('city-search-result-0')));
      await tester.pumpAndSettle();

      final city = (await db.select(db.cities).get()).single;
      expect(city.name, '上海');
      expect(city.admArea, '上海市 · 中国');
      final profile = await db.select(db.userProfiles).getSingle();
      expect(profile.defaultCityId, city.id);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('city-current-label'))).data,
        '上海',
      );
      expect(find.text('已切换到：上海'), findsOneWidget);
      expect(find.text('未选择'), findsNothing);
      expect(geocoder.queries, ['上海']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('使用当前位置：定位中禁用并显示进度；成功后写库设默认并更新当前城市', (tester) async {
      await seedProfile(db, notifyEnabled: false);
      reverse.result = const ReverseGeocodeResult(
        name: '大连市',
        admin1: '辽宁省',
        country: '中国',
      );
      await pumpSettings(tester);
      expect(find.text('未选择'), findsOneWidget);

      final completer = Completer<LocationOutcome>();
      location.pending = completer;
      await tester.tap(find.byKey(const ValueKey('city-use-current-location')));
      await tester.pump();

      expect(find.byKey(const ValueKey('city-location-progress')), findsOneWidget);
      expect(find.text('定位中…'), findsOneWidget);
      final row = tester.widget<MochiListRow>(
        find.byKey(const ValueKey('city-use-current-location')),
      );
      expect(row.enabled, isFalse, reason: '定位中行应禁用');
      expect(row.onTap, isNull, reason: '定位中不再触发定位');
      expect(row.showChevron, isFalse);

      // 定位中再点不应重复触发。
      await tester.tap(
        find.byKey(const ValueKey('city-use-current-location')),
        warnIfMissed: false,
      );
      await tester.pump();

      completer.complete(
        const LocationOutcome.success(latitude: 38.914, longitude: 121.614),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('city-location-progress')), findsNothing);
      final city = (await db.select(db.cities).get()).single;
      expect(city.name, '大连市');
      expect(city.admArea, '辽宁省 · 中国');
      expect(city.latitude, closeTo(38.914, 1e-9));
      expect(city.longitude, closeTo(121.614, 1e-9));
      final profile = await db.select(db.userProfiles).getSingle();
      expect(profile.defaultCityId, city.id);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('city-current-label'))).data,
        '大连市',
      );
      expect(find.text('已定位：大连市'), findsOneWidget);
      expect(location.locateCalls, 1);
      expect(reverse.calls, 1);
      expect(tester.takeException(), isNull);
    });
  });

  group('C · 凭据弹层（天气源 / 和风天气 Key）', () {
    testWidgets('行打开 settings-credentials-sheet；输入并保存只写凭据，不造城市/档案', (tester) async {
      await pumpSettings(tester);
      expect(find.byKey(const ValueKey('settings-credentials-sheet')), findsNothing);

      // 天气源行也能打开同一个弹层；关闭按钮可关。
      await tapRow(tester, 'weather-source-row');
      expect(
        find.byKey(const ValueKey('settings-credentials-sheet')),
        findsOneWidget,
      );
      final sheet = find.byKey(const ValueKey('settings-credentials-sheet'));
      expect(
        find.descendant(of: sheet, matching: find.text('天气源')),
        findsOneWidget,
      );
      expect(find.text('未配置 · 单源'), findsOneWidget);
      await tapVisibleKey(tester, 'settings-credentials-close');
      expect(find.byKey(const ValueKey('settings-credentials-sheet')), findsNothing);

      await tapRow(tester, 'weather-key-row');
      expect(
        find.byKey(const ValueKey('settings-credentials-sheet')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('weather-host-field')), findsOneWidget);
      expect(find.byKey(const ValueKey('weather-key-field')), findsOneWidget);
      expect(find.byKey(const ValueKey('weather-test-button')), findsOneWidget);
      expect(find.byKey(const ValueKey('weather-clear-button')), findsOneWidget);
      expect(find.byKey(const ValueKey('weather-save-button')), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('weather-host-field')),
        'abc123.qweatherapi.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey('weather-key-field')),
        'secret-key',
      );
      await tester.pump();
      expect(find.text('已配置 · 双源'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('weather-save-button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('settings-credentials-sheet')), findsNothing);
      expect(store.saves, 1);
      expect(store.creds!.host, 'abc123.qweatherapi.com');
      expect(store.creds!.apiKey, 'secret-key');
      expect(await db.select(db.cities).get(), isEmpty, reason: '保存凭据不得造城市');
      expect(await db.select(db.userProfiles).get(), isEmpty, reason: '保存凭据不得写档案');
      expect(find.text('已保存'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('weather-key-status'))).data,
        '已配置',
      );
      expect(find.text('和风天气'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('半填拒绝保存：留在弹层并给出原提示，不落库', (tester) async {
      await pumpSettings(tester);
      await tapRow(tester, 'weather-key-row');

      await tester.enterText(
        find.byKey(const ValueKey('weather-host-field')),
        'abc.qweatherapi.com',
      );
      await tester.pump();
      expect(find.text('未配置 · 单源'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('weather-save-button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('settings-credentials-sheet')),
        findsOneWidget,
        reason: '半填不关闭弹层',
      );
      expect(find.text('Host 和 Key 要么都填，要么都清空'), findsOneWidget);
      expect(store.saves, 0);
      expect(store.clears, 0);
      expect(await db.select(db.cities).get(), isEmpty);
      expect(await db.select(db.userProfiles).get(), isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('清除凭据：立刻清空存储、状态回到单源并提示含「已清除」', (tester) async {
      store.creds = const WeatherCredentials(
        host: 'a.qweatherapi.com',
        apiKey: 'k',
      );
      await pumpSettings(tester);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('weather-key-status'))).data,
        '已配置',
      );
      expect(find.text('和风天气'), findsOneWidget);

      await tapRow(tester, 'weather-key-row');
      expect(find.text('已配置 · 双源'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('weather-clear-button')));
      await tester.pumpAndSettle();

      expect(store.clears, 1);
      expect(store.creds, isNull);
      expect(
        find.byKey(const ValueKey('settings-credentials-sheet')),
        findsOneWidget,
      );
      expect(find.textContaining('已清除'), findsOneWidget);
      expect(find.text('未配置 · 单源'), findsOneWidget);
      expect(find.text('Open-Meteo'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('weather-key-status'))).data,
        '未填写',
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('D · 提醒与权限', () {
    testWidgets('每日晨报提醒开关：开启申请权限并排程、关闭取消；行副文/时间真实更新', (tester) async {
      await seedProfile(db, notifyEnabled: false);
      await pumpSettings(tester);

      final switchFinder = find.byKey(const ValueKey('daily-reminder-switch'));
      expect(tester.widget<Switch>(switchFinder).value, isFalse);
      expect(find.text('已关闭 · 打开后每天 07:00 一条今日总览'), findsOneWidget);
      expect(find.text('07:00'), findsOneWidget);

      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      expect((await ReminderSettingsRepository(db).read()).enabled, isTrue);
      expect(tester.widget<Switch>(switchFinder).value, isTrue);
      expect(
        platform.calls,
        containsAll([
          'requestNotificationsPermission',
          'requestExactAlarmsPermission',
          'scheduleDaily',
          'replacePrefetchWork',
        ]),
      );
      expect(platform.pending, isTrue);
      expect(platform.last.when.hour, 7);
      expect(platform.last.when.minute, 0);
      expect(find.textContaining('每日提醒已开启'), findsOneWidget);
      expect(find.text('每天 07:00 一条今日总览'), findsOneWidget);
      expect(find.textContaining('通知权限未授权'), findsNothing);

      // 等第一条 SnackBar 自动消失，避免第二条被排队。
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      expect((await ReminderSettingsRepository(db).read()).enabled, isFalse);
      expect(tester.widget<Switch>(switchFinder).value, isFalse);
      expect(platform.pending, isFalse);
      expect(platform.cancelDailyCalls, 1);
      expect(platform.cancelWorkCalls, 1);
      expect(find.textContaining('每日提醒已关闭'), findsOneWidget);
      expect(find.text('已关闭 · 打开后每天 07:00 一条今日总览'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('提醒权限弹层：保留全部权限行/按钮 Key；缺权限提示来自真实状态；动作调用 fake 平台并刷新', (
      tester,
    ) async {
      await seedProfile(db, notifyEnabled: true);
      platform.permissions = const ReminderPermissionState(
        notificationsEnabled: false,
        exactAlarmsAllowed: false,
        requiresExactAlarmPermission: true,
        androidSdkInt: 33,
      );
      await pumpSettings(tester);

      // 已开启且权限缺失：组头 + 行副文均有真实提示（不写死）。
      expect(
        find.text('通知权限未授权，点「提醒权限」去开启 · 精确闹钟未授权，可能晚几分钟'),
        findsOneWidget,
        reason: '组头提示应来自真实权限状态',
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('daily-reminder-card')),
          matching: find.textContaining('通知权限未授权'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('daily-reminder-card')),
          matching: find.textContaining('精确闹钟未授权'),
        ),
        findsOneWidget,
      );

      await tapRow(tester, 'reminder-permissions-open');
      final sheet = find.byKey(const ValueKey('settings-reminder-permissions'));
      expect(sheet, findsOneWidget);
      expect(
        find.descendant(of: sheet, matching: find.text('提醒权限')),
        findsOneWidget,
      );
      for (final key in const [
        'reminder-permission-notification',
        'reminder-permission-exact',
        'reminder-battery-optimization',
        'reminder-autostart',
      ]) {
        expect(find.byKey(ValueKey(key)), findsOneWidget, reason: '权限弹层缺少 $key');
      }
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('reminder-permission-notification')),
          matching: find.text('未授权，去开启'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('reminder-permission-exact')),
          matching: find.text('未授权精确闹钟，可能晚几分钟'),
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('提醒已开启，但通知权限未授权'),
        findsOneWidget,
      );
      expect(find.textContaining('将降级为不精确'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('reminder-notification-settings')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('reminder-exact-alarm-settings')),
        findsOneWidget,
      );

      // 去开启：调用平台打开通知设置。
      await tester.ensureVisible(
        find.byKey(const ValueKey('reminder-notification-settings')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('reminder-notification-settings')));
      await tester.pumpAndSettle();
      expect(platform.calls, contains('openNotificationSettings'));

      // 去授权：申请精确闹钟 → 授权成功 → 弹层刷新为已授权 + 提示。
      await tester.tap(find.byKey(const ValueKey('reminder-exact-alarm-settings')));
      await tester.pumpAndSettle();
      expect(platform.calls, contains('requestExactAlarmsPermission'));
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('reminder-permission-exact')),
          matching: find.text('已授权'),
        ),
        findsOneWidget,
      );
      expect(find.text('精确闹钟已授权'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('reminder-exact-alarm-settings')),
        findsNothing,
        reason: '已授权后不再显示「去授权」',
      );

      // 电池优化白名单 / 自启动 按钮调用平台。
      await tester.ensureVisible(
        find.byKey(const ValueKey('reminder-battery-optimization')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('reminder-battery-optimization')));
      await tester.pumpAndSettle();
      expect(platform.calls, contains('openBatteryOptimizationSettings'));

      await tester.ensureVisible(find.byKey(const ValueKey('reminder-autostart')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('reminder-autostart')));
      await tester.pumpAndSettle();
      expect(platform.calls, contains('openAutoStartSettings'));

      // 关闭弹层：通知仍未授权，组头只剩通知权限提示。
      await tapVisibleKey(tester, 'settings-reminder-permissions-close');
      expect(
        find.byKey(const ValueKey('settings-reminder-permissions')),
        findsNothing,
      );
      expect(
        find.text('通知权限未授权，点「提醒权限」去开启'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('点击行内时间打开中文时间选择器（可取消，不改设置）', (tester) async {
      await seedProfile(db, notifyEnabled: false);
      await pumpSettings(tester);

      await tester.tap(find.byKey(const ValueKey('daily-reminder-time')));
      await tester.pumpAndSettle();

      expect(find.text('选择通知时间'), findsOneWidget);
      expect(find.text('取消'), findsOneWidget);
      expect(find.text('确定'), findsOneWidget);

      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();

      expect(find.text('选择通知时间'), findsNothing);
      expect((await ReminderSettingsRepository(db).read()).enabled, isFalse);
      expect(tester.takeException(), isNull);
    });
  });

  group('E · 帮助 / 关于 / 引导', () {
    testWidgets('重看新手引导 → replay 第 1 步（无宿主不跳路由）；帮助中心与关于页可进入', (
      tester,
    ) async {
      await pumpSettings(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SettingsPage)),
        listen: false,
      );
      expect(container.read(guideControllerProvider), isNull);

      await tapRow(tester, 'settings-guide-replay');
      final session = container.read(guideControllerProvider);
      expect(session, isNotNull, reason: '点「重看新手引导」应开启 replay 会话');
      expect(session!.stepIndex, 0);
      expect(session.replay, isTrue);
      expect(find.byType(SettingsPage), findsOneWidget, reason: '无宿主时设置页不跳转');

      // 帮助中心：push 二级页（返回 + ? 并排；? 打开设置页帮助）。
      await tapRow(tester, 'settings-help-center');
      expect(find.byType(HelpCenterPage), findsOneWidget);
      expect(find.byKey(const ValueKey('help-center-page')), findsOneWidget);
      expect(find.text('使用帮助'), findsOneWidget);
      expect(find.byKey(const ValueKey('app-page-back')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('app-help-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('page-help-sheet')), findsOneWidget);
      expect(find.text('设置怎么用'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('help-sheet-close')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('app-page-back')));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsPage), findsOneWidget);

      // 关于：push AboutPage。
      await tapRow(tester, 'settings-about-row');
      expect(find.byType(AboutPage), findsOneWidget);
      expect(find.byKey(const ValueKey('about-page')), findsOneWidget);
      expect(find.text('关于 Unipage'), findsOneWidget);
      expect(find.text('Unipage'), findsOneWidget);
      expect(find.text('学生每日总览'), findsOneWidget);
      expect(find.text('v0.5.0'), findsOneWidget);
      expect(
        find.text('数据只保存在本机；天气来自 Open-Meteo 与和风天气；无需登录、不上传。'),
        findsOneWidget,
      );
      expect(
        find.text('姓名、学号只在本机解析，不进数据库、不进日志、不上传。'),
        findsOneWidget,
      );
      expect(find.textContaining('自绘原创'), findsOneWidget);
      expect(find.textContaining('Unipage Icons'), findsOneWidget);
      expect(find.textContaining('PaddleOCR'), findsOneWidget);
      expect(find.textContaining('Flutter'), findsOneWidget);
      expect(find.textContaining('Drift'), findsOneWidget);
      expect(find.textContaining('Riverpod'), findsOneWidget);
      // 关于页也承担「使用贴士」与 lightbulb 图标（85/85 图标全部被引用）。
      expect(find.text('使用贴士'), findsOneWidget);
      expect(find.byIcon(UnipageIcons.lightbulb), findsOneWidget);
      expect(find.textContaining('底栏「课表」Tab'), findsOneWidget);
      expect(find.byKey(const ValueKey('app-page-back')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('F · 小屏 / 暗色', () {
    for (final size in const [Size(320, 480), Size(360, 800)]) {
      testWidgets(
        '${size.width.toInt()}×${size.height.toInt()}：页面与凭据/权限弹层可滚动、无 overflow',
        (tester) async {
          await pumpSettings(tester, size: size);
          expect(tester.takeException(), isNull);

          // 滚到底（第四组）也不溢出。
          await tester.drag(
            find.byType(SingleChildScrollView).first,
            const Offset(0, -700),
          );
          await tester.pumpAndSettle();
          expect(find.text('关于 Unipage'), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tapRow(tester, 'weather-key-row');
          expect(
            find.byKey(const ValueKey('settings-credentials-sheet')),
            findsOneWidget,
          );
          await tester.ensureVisible(
            find.byKey(const ValueKey('weather-save-button')),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tapVisibleKey(tester, 'settings-credentials-close');

          await tapRow(tester, 'reminder-permissions-open');
          expect(
            find.byKey(const ValueKey('settings-reminder-permissions')),
            findsOneWidget,
          );
          await tester.ensureVisible(
            find.byKey(const ValueKey('reminder-autostart')),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.tap(find.byKey(const ValueKey('reminder-autostart')));
          await tester.pumpAndSettle();
          expect(platform.calls, contains('openAutoStartSettings'));
          await tapVisibleKey(tester, 'settings-reminder-permissions-close');
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('暗色：设置 / 凭据弹层 / 权限弹层 / 关于页可渲染、无异常', (tester) async {
      await pumpSettings(tester, theme: AppTheme.dark());
      expect(
        Theme.of(tester.element(find.byType(SettingsPage))).brightness,
        Brightness.dark,
      );
      expect(tester.takeException(), isNull);

      await tapRow(tester, 'weather-key-row');
      expect(
        find.byKey(const ValueKey('settings-credentials-sheet')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tapVisibleKey(tester, 'settings-credentials-close');

      await tapRow(tester, 'reminder-permissions-open');
      expect(
        find.byKey(const ValueKey('settings-reminder-permissions')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tapVisibleKey(tester, 'settings-reminder-permissions-close');

      await tapRow(tester, 'settings-about-row');
      expect(find.byKey(const ValueKey('about-page')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
