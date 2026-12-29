import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/app/widgets/app_widgets.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/features/help/help_center_page.dart';
import 'package:student_overview/features/settings/about_page.dart';
import 'package:student_overview/features/settings/settings_page.dart';

import 'support/reminder_fakes.dart';

/// R28 2B：设置页 4 组 9 行（城市与定位 / 提醒与天气 / 使用贴士 · 帮助 / 关于）。
///
/// 覆盖：
/// - 4 个分组标题各恰好 1 个、从上到下按固定顺序；9 行标题逐字齐全；
/// - 4 张分组卡非懒构建（`SingleChildScrollView + Column`，无 `ListView`）；
/// - 无课表组/我的课表/学期设置/导入入口；帮助两入口在「使用贴士 · 帮助」组内、
///   「关于」之前；「提醒权限」在「提醒与天气」组头；
/// - §5-1 锁定换装提醒：明确禁用占位——整行不可点（无 onTap/InkWell）、
///   `Switch.onChanged == null`、副文「暂未开放 · 后续版本接入」；
/// - 旧 3 条贴士静态卡清零；关于行/关于页显示 `v0.5.0`（§5-9），关于页文案逐字、
///   静态卡无点击入口；帮助中心不显示版本号；
/// - 旧权限行/凭据输入框/内联文案迁入弹层（旧 Key 在弹层内保留），底部「保存」
///   仍恰好 1 个且固定在 `bottomNavigationBar`（不在滚动区）。
void main() {
  late AppDatabase db;
  late FakeCredentialStore store;
  late FakeReminderPlatform platform;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    store = FakeCredentialStore();
    platform = FakeReminderPlatform();
  });

  tearDown(() => db.close());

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

  const oldTipTitles = ['课表导入', '城市与天气', '提醒与后台'];
  const oldTipBodies = [
    '在「我的课表」右上角导入：截图 OCR，或 PDF / Excel / CSV / ICS；导入后先逐条校对再写入。',
    '不填和风 Key 也能用 Open-Meteo；填了会双源校验并更早取数。切城市后缓存与推荐会重算。',
    '提醒到点依赖通知权限；精确闹钟未授权可能晚几分钟。华为/荣耀手机建议加入电池优化白名单并允许自启动。',
  ];
  const aboutBody = '数据只保存在本机；天气来自 Open-Meteo 与和风天气；无需登录、不上传。';
  const privacyBody = '姓名、学号只在本机解析，不进数据库、不进日志、不上传。';

  Future<void> pumpSettings(
    WidgetTester tester, {
    Size size = const Size(800, 600),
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
        ],
        child: const MaterialApp(home: SettingsPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    expect(finder, findsOneWidget, reason: '缺少可点控件');
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('4 个分组标题与 9 行标题各 1 个、顺序固定；帮助入口位置；非懒构建；无课表入口；锁定换装提醒为禁用占位', (
    tester,
  ) async {
    await pumpSettings(tester);

    for (final title in groupTitles) {
      expect(find.text(title), findsOneWidget, reason: '分组标题「$title」应恰好 1 个');
      expect(
        find.descendant(
          of: find.byType(SingleChildScrollView),
          matching: find.text(title),
        ),
        findsOneWidget,
        reason: '「$title」应在页面滚动视图内',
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

    for (final title in rowTitles) {
      expect(find.text(title), findsOneWidget, reason: '行标题「$title」应恰好 1 个');
    }

    // 4 张分组卡；非懒构建（SingleChildScrollView + Column，无 ListView）。
    expect(find.byType(MochiListSection), findsNWidgets(4));
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(
      find.byType(ListView),
      findsNothing,
      reason: '设置页必须非懒构建（SingleChildScrollView + Column），不得用懒 ListView',
    );

    // 帮助两个入口在「使用贴士 · 帮助」组内、在「关于」之前。
    final helpGroupTop = tester.getTopLeft(find.text('使用贴士 · 帮助')).dy;
    final aboutTop = tester.getTopLeft(find.text('关于')).dy;
    for (final entry in const ['重看新手引导', '使用帮助中心']) {
      final top = tester.getTopLeft(find.text(entry)).dy;
      expect(top, greaterThan(helpGroupTop), reason: '「$entry」应在使用贴士 · 帮助组内');
      expect(top, lessThan(aboutTop), reason: '「$entry」应在关于之前');
    }

    // 「提醒权限」入口在「提醒与天气」组头（每日晨报提醒行之上），不计入 9 行。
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

    // 课表入口彻底移除：无课表组/我的课表/学期设置/导入。
    for (final oldText in const ['课表', '我的课表', '学期设置', '导入', '导入课表']) {
      expect(
        find.textContaining(oldText),
        findsNothing,
        reason: '设置页不应出现「$oldText」',
      );
    }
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

    // §5-1 锁定换装提醒：明确禁用占位（不做死按钮）。
    final lockedRow = find.byKey(const ValueKey('locked-outfit-reminder-card'));
    expect(lockedRow, findsOneWidget);
    expect(
      find.descendant(
        of: lockedRow,
        matching: find.text('暂未开放 · 后续版本接入'),
      ),
      findsOneWidget,
      reason: '§5-1 禁用副文「暂未开放 · 后续版本接入」',
    );
    final lockedSwitch = tester.widget<Switch>(
      find.byKey(const ValueKey('locked-outfit-reminder-switch')),
    );
    expect(
      lockedSwitch.onChanged,
      isNull,
      reason: '§5-1 开关必须禁用（onChanged == null）',
    );
    expect(lockedSwitch.value, isFalse);
    final lockedRowWidget = tester.widget<MochiListRow>(lockedRow);
    expect(lockedRowWidget.enabled, isFalse, reason: '§5-1 整行禁用');
    expect(lockedRowWidget.onTap, isNull, reason: '§5-1 整行不可点：无 onTap');
    expect(lockedRowWidget.showChevron, isFalse, reason: '§5-1 无进入箭头');
    expect(
      find.descendant(of: lockedRow, matching: find.byType(InkWell)),
      findsNothing,
      reason: '§5-1 整行不可点：行内不得有可点 InkWell',
    );

    // 点整行不应产生任何变化（不弹层、不切开关）。
    await tester.ensureVisible(lockedRow);
    await tester.pumpAndSettle();
    await tester.tap(lockedRow, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Switch>(
            find.byKey(const ValueKey('locked-outfit-reminder-switch')),
          )
          .value,
      isFalse,
      reason: '§5-1 点整行不得切换开关',
    );
    expect(
      find.byKey(const ValueKey('settings-reminder-permissions')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('旧 3 条贴士卡清零；关于行/关于页显示 v0.5.0、隐私文案逐字；帮助中心不显示版本号', (
    tester,
  ) async {
    await pumpSettings(tester);

    // 旧「使用贴士」3 条静态卡与旧「关于」静态卡已清零（并入帮助/关于页）。
    for (final title in oldTipTitles) {
      expect(find.text(title), findsNothing, reason: '旧贴士「$title」应清零');
    }
    for (final body in oldTipBodies) {
      expect(find.text(body), findsNothing, reason: '旧贴士正文应清零');
    }
    expect(find.text(aboutBody), findsNothing, reason: '关于正文已迁到关于页');
    expect(find.text(privacyBody), findsNothing);
    expect(find.text('学生每日总览'), findsNothing);
    expect(
      find.byType(AppCard),
      findsNothing,
      reason: '旧静态 AppCard 贴士/关于卡已移除',
    );

    // §5-9 版本口径：设置页副标题 + 关于行行尾显示 v0.5.0。
    expect(find.text('把一页调成你的 · v0.5.0'), findsOneWidget);
    expect(find.text('v0.5.0'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('settings-about-row')),
        matching: find.text('v0.5.0'),
      ),
      findsOneWidget,
      reason: '关于行行尾显示当前版本 v0.5.0',
    );

    // 关于页：品牌/版本/隐私与开源文案逐字存在；文案卡静态无点击入口。
    await tapVisible(tester, find.byKey(const ValueKey('settings-about-row')));
    expect(find.byType(AboutPage), findsOneWidget);
    expect(find.byKey(const ValueKey('about-page')), findsOneWidget);
    expect(find.text('关于 Unipage'), findsOneWidget);
    expect(find.text('Unipage'), findsOneWidget);
    expect(find.text('学生每日总览'), findsOneWidget);
    expect(find.text('v0.5.0'), findsOneWidget);
    expect(find.byKey(const ValueKey('about-version')), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('about-version')))
          .data,
      'v0.5.0',
    );
    expect(find.text(aboutBody), findsOneWidget);
    expect(find.text(privacyBody), findsOneWidget);
    expect(find.textContaining('自绘原创'), findsOneWidget);
    expect(find.textContaining('PaddleOCR'), findsOneWidget);
    expect(find.textContaining('Flutter'), findsOneWidget);
    expect(find.textContaining('Drift'), findsOneWidget);
    expect(find.textContaining('Riverpod'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('about-page')),
        matching: find.byType(InkWell),
      ),
      findsNothing,
      reason: '关于页文案卡为纯静态，无可点入口',
    );

    // 帮助中心：不显示版本号（§5-9）。
    await tapVisible(tester, find.byKey(const ValueKey('app-page-back')));
    expect(find.byKey(const ValueKey('about-page')), findsNothing);
    await tapVisible(tester, find.byKey(const ValueKey('settings-help-center')));
    expect(find.byType(HelpCenterPage), findsOneWidget);
    expect(find.byKey(const ValueKey('help-center-page')), findsOneWidget);
    expect(find.text('使用帮助'), findsOneWidget);
    expect(
      find.textContaining('v0.5.0'),
      findsNothing,
      reason: '帮助中心不显示版本号',
    );
    expect(
      find.textContaining('版本'),
      findsNothing,
      reason: '帮助中心不显示版本号',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('旧入口/Key/文案迁入弹层：页面无内联输入框/权限行；保存唯一且固定在底栏；弹层内输入框顺序不变', (
    tester,
  ) async {
    await pumpSettings(tester);

    // 页面行/入口 Key 一个不少（旧权限行已迁到弹层，故不在页面）。
    for (final key in const [
      'city-card',
      'city-current-label',
      'city-search-open',
      'city-use-current-location',
      'daily-reminder-card',
      'daily-reminder-switch',
      'daily-reminder-time',
      'locked-outfit-reminder-card',
      'locked-outfit-reminder-switch',
      'weather-source-row',
      'weather-key-row',
      'weather-key-status',
      'settings-guide-replay',
      'settings-help-center',
      'settings-about-row',
      'settings-save-button',
      'reminder-permissions-open',
    ]) {
      expect(
        find.byKey(ValueKey(key)),
        findsOneWidget,
        reason: '页面 Key $key 应保留',
      );
    }
    for (final key in const [
      'reminder-permission-notification',
      'reminder-permission-exact',
      'reminder-battery-optimization',
      'reminder-autostart',
    ]) {
      expect(
        find.byKey(ValueKey(key)),
        findsNothing,
        reason: '权限行 $key 收进「提醒权限」弹层，不应内联在页面',
      );
    }
    expect(find.byKey(const ValueKey('semester-settings-entry')), findsNothing);

    // 旧页面内联文案已迁出/换口径：不再出现在页面（课表/学期/导入、
    // 内联凭据与权限明细）。
    for (final text in const [
      '我的课表',
      '学期设置',
      '还没设开学日 · 最大第 18 周',
      '当前城市：未选择',
      '搜索城市',
      '每日提醒',
      '通知时间',
      '电池优化白名单',
      '自启动',
      '和风天气（可选）',
      '未配置 · 单源',
      '已配置 · 双源',
      '测试连接',
      '清除凭据',
    ]) {
      expect(
        find.text(text),
        findsNothing,
        reason: '旧内联文案「$text」不应再出现在页面',
      );
    }
    expect(
      find.byType(TextField),
      findsNothing,
      reason: 'Host/Key 输入框收进凭据弹层，页面不再内联',
    );
    expect(find.textContaining('当前城市：'), findsNothing);

    // 底部保存栏保持唯一，且固定在 bottomNavigationBar（不在滚动区内）。
    expect(find.text('保存'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, '保存'), findsOneWidget);
    final saveButton = find.byKey(const ValueKey('settings-save-button'));
    expect(saveButton, findsOneWidget);
    expect(tester.widget(saveButton), isA<FilledButton>());
    expect(
      find.ancestor(
        of: find.text('保存'),
        matching: find.byType(SingleChildScrollView),
      ),
      findsNothing,
      reason: '「保存」不得挪进滚动区',
    );
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(
      scaffold.bottomNavigationBar,
      isNotNull,
      reason: '保存栏固定在 bottomNavigationBar',
    );
    expect(
      find.descendant(
        of: find.byWidget(scaffold.bottomNavigationBar!),
        matching: find.byKey(const ValueKey('settings-save-button')),
      ),
      findsOneWidget,
      reason: '「保存」按钮应在 bottomNavigationBar 内',
    );

    // 凭据弹层：旧凭据 Key/文案保留；输入框顺序不变（Host = 0、Key = 1）。
    await tapVisible(tester, find.byKey(const ValueKey('weather-key-row')));
    expect(
      find.byKey(const ValueKey('settings-credentials-sheet')),
      findsOneWidget,
    );
    expect(find.text('和风天气（可选）'), findsOneWidget);
    expect(find.text('未配置 · 单源'), findsOneWidget);
    expect(find.text('测试连接'), findsOneWidget);
    expect(find.text('清除凭据'), findsOneWidget);
    expect(find.byKey(const ValueKey('weather-test-button')), findsOneWidget);
    expect(find.byKey(const ValueKey('weather-clear-button')), findsOneWidget);
    expect(find.byKey(const ValueKey('weather-save-button')), findsOneWidget);
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));
    expect(
      tester.widget<TextField>(fields.at(0)).key,
      const ValueKey('weather-host-field'),
    );
    expect(
      tester.widget<TextField>(fields.at(0)).decoration?.labelText,
      'API Host',
    );
    expect(
      tester.widget<TextField>(fields.at(1)).key,
      const ValueKey('weather-key-field'),
    );
    expect(
      tester.widget<TextField>(fields.at(1)).decoration?.labelText,
      'API Key',
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey('settings-credentials-close')),
    );
    expect(
      find.byKey(const ValueKey('settings-credentials-sheet')),
      findsNothing,
    );

    // 提醒权限弹层：旧权限行 Key/文案仍在弹层内保留。
    await tapVisible(
      tester,
      find.byKey(const ValueKey('reminder-permissions-open')),
    );
    expect(
      find.byKey(const ValueKey('settings-reminder-permissions')),
      findsOneWidget,
    );
    for (final key in const [
      'reminder-permission-notification',
      'reminder-permission-exact',
      'reminder-battery-optimization',
      'reminder-autostart',
    ]) {
      expect(
        find.byKey(ValueKey(key)),
        findsOneWidget,
        reason: '权限弹层缺少旧 Key $key',
      );
    }
    expect(find.text('通知权限'), findsOneWidget);
    expect(find.text('精确闹钟'), findsOneWidget);
    expect(find.text('电池优化白名单'), findsOneWidget);
    expect(find.text('自启动'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('reminder-permission-notification')),
        matching: find.text('已授权'),
      ),
      findsOneWidget,
      reason: '默认权限：通知已授权',
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey('settings-reminder-permissions-close')),
    );
    expect(
      find.byKey(const ValueKey('settings-reminder-permissions')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });
}
