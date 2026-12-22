import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/app/widgets/app_widgets.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/features/settings/settings_page.dart';

import 'support/reminder_fakes.dart';

/// R20 W3 + R21 W4：设置页 7 分组（城市与定位 / 提醒 / 课表 / 天气源 /
/// 使用贴士 / 帮助 / 关于）。
///
/// 覆盖：
/// - 7 个组标题各恰好 1 个、从上到下按固定顺序；「帮助」组含「新手引导」
///   「使用帮助」两个入口，位置在「使用贴士」之后、「关于」之前；
/// - 页面用 `SingleChildScrollView + Column` 非懒构建（默认 800×600 首屏外的
///   天气源/贴士/帮助/关于也已构建，`ListView` 不存在）；
/// - 「使用贴士」3 条与「关于」静态文案逐字存在、无版本号、静态卡无可点控件；
/// - 旧入口/Key/文案全部保留，底部「保存」仍恰好 1 个且不在滚动区内。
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

  const groupTitles = ['城市与定位', '提醒', '课表', '天气源', '使用贴士', '帮助', '关于'];

  const tipTitles = ['课表导入', '城市与天气', '提醒与后台'];
  const tipBodies = [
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

  testWidgets('7 个分组标题各 1 个、顺序固定；帮助组入口在贴士之后、关于之前；非懒构建', (tester) async {
    await pumpSettings(tester);

    for (final title in groupTitles) {
      expect(find.text(title), findsOneWidget, reason: '分组标题「$title」应恰好 1 个');
    }
    // R21：「帮助」组含「新手引导」「使用帮助」两个入口（原「使用帮助留给 R21」已落地）。
    expect(find.text('新手引导'), findsOneWidget, reason: '帮助组应有「新手引导」入口');
    expect(find.text('使用帮助'), findsOneWidget, reason: '帮助组应有「使用帮助」入口');
    expect(find.byKey(const ValueKey('settings-guide-replay')), findsOneWidget);
    expect(find.byKey(const ValueKey('settings-help-center')), findsOneWidget);

    // 7 组标题都在同一个非懒滚动视图里；顺序：城市与定位 → 提醒 → 课表 →
    // 天气源 → 使用贴士 → 帮助 → 关于。
    final pageScroll = find.byType(SingleChildScrollView);
    expect(pageScroll, findsOneWidget);
    expect(
      find.byType(ListView),
      findsNothing,
      reason: '设置页必须非懒构建（SingleChildScrollView + Column），不得用懒 ListView',
    );
    double? previousTop;
    for (final title in groupTitles) {
      expect(
        find.descendant(of: pageScroll, matching: find.text(title)),
        findsOneWidget,
        reason: '「$title」应在页面滚动视图内',
      );
      final top = tester.getTopLeft(find.text(title)).dy;
      if (previousTop != null) {
        expect(top, greaterThan(previousTop), reason: '「$title」应在上一组下方');
      }
      previousTop = top;
    }
    // 帮助组在「使用贴士」之后、「关于」之前，两个入口也在同一区间内。
    final tipsTop = tester.getTopLeft(find.text('使用贴士')).dy;
    final helpTop = tester.getTopLeft(find.text('帮助')).dy;
    final aboutTop = tester.getTopLeft(find.text('关于')).dy;
    expect(helpTop, greaterThan(tipsTop), reason: '帮助组应在使用贴士之后');
    expect(helpTop, lessThan(aboutTop), reason: '帮助组应在关于之前');
    expect(tester.getTopLeft(find.text('新手引导')).dy, greaterThan(tipsTop));
    expect(tester.getTopLeft(find.text('新手引导')).dy, lessThan(aboutTop));
    expect(tester.takeException(), isNull);
  });

  testWidgets('使用贴士 3 条与关于文案逐字存在；无版本号；静态卡无点击入口', (tester) async {
    await pumpSettings(tester);

    for (final title in tipTitles) {
      expect(find.text(title), findsOneWidget, reason: '贴士小标题「$title」');
    }
    for (final body in tipBodies) {
      expect(find.text(body), findsOneWidget, reason: '贴士正文应逐字一致');
    }
    expect(find.text('学生每日总览'), findsOneWidget);
    expect(find.text(aboutBody), findsOneWidget);
    expect(find.text(privacyBody), findsOneWidget);

    // 关于不显示版本号、不引依赖。
    expect(find.textContaining('版本'), findsNothing);
    expect(find.textContaining('0.4.0'), findsNothing);
    expect(find.textContaining('0.3.7'), findsNothing);

    // 贴士卡与关于卡均为纯静态：AppCard 无 onTap → 内部没有 InkWell。
    for (final anchor in ['课表导入', '学生每日总览']) {
      final card = find.ancestor(
        of: find.text(anchor),
        matching: find.byType(AppCard),
      );
      expect(card, findsOneWidget, reason: '「$anchor」所在静态卡');
      expect(
        find.descendant(of: card, matching: find.byType(InkWell)),
        findsNothing,
        reason: '「$anchor」静态卡不应有可点击控件',
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('旧入口/Key/文案仍在；保存仍恰好 1 个且不在滚动区；输入框顺序不变', (tester) async {
    await pumpSettings(tester);

    // 首屏外也全部构建（800×600 不滚动即可找到）：原设置页 Key 一个不少。
    for (final key in const [
      'city-card',
      'city-current-label',
      'city-use-current-location',
      'city-search-open',
      'daily-reminder-card',
      'daily-reminder-switch',
      'daily-reminder-time',
      'reminder-permission-notification',
      'reminder-permission-exact',
      'reminder-battery-optimization',
      'reminder-autostart',
      'semester-settings-entry',
    ]) {
      expect(
        find.byKey(ValueKey(key)),
        findsOneWidget,
        reason: '旧 Key $key 应保留',
      );
    }

    // 旧文案逐字保留（含分组后仍在的入口、状态与说明）。
    for (final text in const [
      '我的课表',
      '学期设置',
      '还没设开学日 · 最大第 18 周',
      '当前城市：未选择',
      '使用当前位置',
      '搜索城市',
      '每日提醒',
      '通知时间',
      '电池优化白名单',
      '自启动',
      '和风天气（可选）',
      '未配置 · 单源',
      '测试连接',
      '清除凭据',
    ]) {
      expect(find.text(text), findsOneWidget, reason: '旧文案「$text」应保留');
    }

    // 两个无 Key 输入框顺序不变：Host = 0、Key = 1。
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));
    expect(
      tester.widget<TextField>(fields.at(0)).decoration?.labelText,
      'API Host',
    );
    expect(
      tester.widget<TextField>(fields.at(1)).decoration?.labelText,
      'API Key',
    );

    // 底部保存栏保持唯一，且仍固定在 bottomNavigationBar（不在滚动区内）。
    expect(find.text('保存'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, '保存'), findsOneWidget);
    expect(
      find.ancestor(
        of: find.text('保存'),
        matching: find.byType(SingleChildScrollView),
      ),
      findsNothing,
      reason: '「保存」不得挪进滚动区',
    );
    expect(tester.takeException(), isNull);
  });
}
