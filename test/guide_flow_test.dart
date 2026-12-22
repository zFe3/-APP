import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/features/guide/guide_anchors.dart';
import 'package:student_overview/features/guide/guide_content.dart';
import 'package:student_overview/features/guide/quick_start_guide_overlay.dart';
import 'package:student_overview/features/home/home_page.dart';
import 'package:student_overview/features/onboarding/onboarding_page.dart';
import 'package:student_overview/features/settings/settings_page.dart';
import 'package:student_overview/features/timetable/timetable_page.dart';

import 'guide_test_support.dart';

/// R21 W1/W2 全流程：完整 `StudentOverviewApp`（真实主题/本地化/路由/启动副作用）
/// + 内存库 + 假定位/逆地理/凭据/提醒平台/天气。
///
/// 覆盖：
/// - 新用户首启自动弹 → 5 步走完 → 写库 → 重启不弹；
/// - 跳过 → 写库 → 重启不弹；
/// - 老用户不自动弹 → 设置「新手引导」重放（可重复、不写库）；
/// - 首页「?」帮助弹层 → 重看引导；
/// - 空库端到端：onboarding 定位选城 → 开始使用 → 首页自动弹引导；
/// - 课表步 push/pop 路由联动；锚点测量（guide-spotlight 的洞）。
void main() {
  late AppDatabase db;

  setUp(() {
    db = newGuideDb();
  });

  tearDown(() async {
    await db.close();
  });

  GuideSpotlightPainter spotlight(WidgetTester tester) {
    final paint = tester.widget<CustomPaint>(
      find.byKey(const Key('guide-spotlight')),
    );
    return paint.painter! as GuideSpotlightPainter;
  }

  testWidgets('新用户：启动自动弹第 1 步；可上一步/下一步走完 5 步；完成后写 guide_version=1 且重启不再弹', (
    tester,
  ) async {
    await seedNewUser(db);
    await pumpGuideApp(tester, db: db);

    // 第 1 步：标题/进度/正文/按钮 + 首步上一步禁用 + 锚点量到（home-weather 洞）。
    expectGuideStep(tester, 0);
    expect(
      tester.widget<TextButton>(find.byKey(const Key('guide-prev'))).onPressed,
      isNull,
      reason: '首步「上一步」应禁用但仍显示',
    );
    final weatherAnchor = GuideAnchors.rectOf(GuideAnchorIds.homeWeather);
    expect(weatherAnchor, isNotNull, reason: '首页天气锚点应已挂载');
    expect(
      spotlight(tester).holes,
      [weatherAnchor],
      reason: '第 1 步应量到 home-weather 锚点并挖洞',
    );

    // 下一步 → 第 2 步；上一步 → 回第 1 步。
    await tapGuideNext(tester);
    expectGuideStep(tester, 1);
    await tapGuidePrev(tester);
    expectGuideStep(tester, 0);

    // 重新走到第 5 步：0→1→2（课表）→3（待办/专注）→4（衣柜/设置）。
    await tapGuideNext(tester);
    expectGuideStep(tester, 1);
    await tapGuideNext(tester);
    expectGuideStep(tester, 2);
    expect(find.byType(TimetablePage), findsOneWidget, reason: '第 3 步应自动进入课表页');
    await tapGuideNext(tester);
    expectGuideStep(tester, 3);
    expect(find.byType(TimetablePage), findsNothing, reason: '第 4 步应回首页');
    expect(
      spotlight(tester).holes,
      hasLength(2),
      reason: '第 4 步应量到待办 + 专注两个锚点（首页需滚到待办区）',
    );
    await tapGuideNext(tester);
    expectGuideStep(tester, 4);
    expect(
      spotlight(tester).holes,
      hasLength(2),
      reason: '第 5 步应量到衣柜 + 设置两个 AppBar 锚点',
    );

    // 最后一步点「完成」→ 引导消失、回首页。
    await tapGuideNext(tester);
    expect(find.byKey(const Key('quick-start-guide')), findsNothing);
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(TimetablePage), findsNothing);
    final profile = await readGuideProfile(db);
    expect(profile.guideVersion, 1, reason: '首启完成写 guide_version=1');
    expect(profile.updatedAt.isAfter(kGuideSeedTime), isTrue);

    // 重启（新 ProviderScope + 同一 DB）→ 不再自动弹。
    await pumpGuideApp(tester, db: db);
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byKey(const Key('quick-start-guide')), findsNothing);
    expect(find.text(kGuideSteps.first.title), findsNothing);
    expect((await readGuideProfile(db)).guideVersion, 1);
  });

  testWidgets('新用户：第 1 步点「跳过」→ 引导消失、guide_version=1；重启不弹', (tester) async {
    await seedNewUser(db);
    await pumpGuideApp(tester, db: db);
    expectGuideStep(tester, 0);

    await tapGuideSkip(tester);
    expect(find.byKey(const Key('quick-start-guide')), findsNothing);
    expect(find.byType(HomePage), findsOneWidget);
    final profile = await readGuideProfile(db);
    expect(profile.guideVersion, 1, reason: '首启跳过也视为已看当前版本');

    await pumpGuideApp(tester, db: db);
    expect(find.byKey(const Key('quick-start-guide')), findsNothing);
    expect((await readGuideProfile(db)).guideVersion, 1);
  });

  testWidgets('老用户：启动不自动弹；设置「新手引导」可重复重放（走完/跳过都不写库）', (tester) async {
    await seedOldUser(db);
    await pumpGuideApp(tester, db: db);
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byKey(const Key('quick-start-guide')), findsNothing);

    // 第一次重放：首页 → 设置 → 新手引导 → 回首页弹第 1 步。
    await openSettingsFromHome(tester);
    expect(find.byType(SettingsPage), findsOneWidget);
    await tapSettingsGuideReplay(tester);
    expectGuideStep(tester, 0);
    expect(
      find.byType(SettingsPage),
      findsNothing,
      reason: '重放开始时应由引导宿主 pop 回首页',
    );
    expect(find.byType(HomePage), findsOneWidget);

    // 走完 5 步并点「完成」。
    await advanceGuideToLastStep(tester);
    expectGuideStep(tester, 4);
    await tapGuideNext(tester);
    expect(find.byKey(const Key('quick-start-guide')), findsNothing);
    expect(find.byType(HomePage), findsOneWidget);
    var profile = await readGuideProfile(db);
    expect(profile.guideVersion, 1, reason: '重放不改变已看版本');
    expect(profile.updatedAt, kGuideSeedTime, reason: '重放结束不写库（updated_at 不变）');

    // 第二次重放：再次进设置 → 新手引导 → 跳过；DB 仍为 1。
    await openSettingsFromHome(tester);
    await tapSettingsGuideReplay(tester);
    expectGuideStep(tester, 0);
    expect(find.byType(SettingsPage), findsNothing);
    await tapGuideSkip(tester);
    expect(find.byKey(const Key('quick-start-guide')), findsNothing);
    profile = await readGuideProfile(db);
    expect(profile.guideVersion, 1);
    expect(profile.updatedAt, kGuideSeedTime, reason: '再次重放仍不写库');
  });

  testWidgets('帮助「重看引导」：首页「?」→ 帮助弹层 → 关弹层并弹第 1 步；跳过不写库', (tester) async {
    await seedOldUser(db);
    await pumpGuideApp(tester, db: db);
    expect(find.byKey(const Key('quick-start-guide')), findsNothing);

    // 首页右上角「?」→ 帮助弹层。
    final helpButton = find.byKey(const Key('app-help-button'));
    expect(helpButton, findsOneWidget);
    await tester.tap(helpButton);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('page-help-sheet')), findsOneWidget);

    // 弹层里点「重看引导」：弹层关闭 + 引导第 1 步出现。
    final replay = find.byKey(const Key('help-replay-guide'));
    expect(replay, findsOneWidget);
    await tester.ensureVisible(replay);
    await tester.pumpAndSettle();
    await tester.tap(replay);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('page-help-sheet')), findsNothing);
    expectGuideStep(tester, 0);
    expect(find.byType(HomePage), findsOneWidget);

    await tapGuideSkip(tester);
    expect(find.byKey(const Key('quick-start-guide')), findsNothing);
    final profile = await readGuideProfile(db);
    expect(profile.guideVersion, 1, reason: '帮助里重看引导不写库');
    expect(profile.updatedAt, kGuideSeedTime);
  });

  testWidgets('端到端：空库首启 → 使用当前位置选城 → 开始使用 → 进首页自动弹引导 → 跳过写库', (
    tester,
  ) async {
    await pumpGuideApp(tester, db: db);
    expect(find.byType(OnboardingPage), findsOneWidget);
    expect(find.byKey(const Key('quick-start-guide')), findsNothing);

    // 使用当前位置（假定位 + 假逆地理 → 大连市）。
    final useLocation = find.byKey(
      const Key('onboarding-use-current-location'),
    );
    await tester.ensureVisible(useLocation);
    await tester.pumpAndSettle();
    await tester.tap(useLocation);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Text>(find.byKey(const Key('onboarding-city-selected')))
          .data,
      contains('大连市'),
    );

    // 开始使用：落城市 + 档案（guide_version=0）→ 首页。
    final start = find.widgetWithText(FilledButton, '开始使用');
    expect(start, findsOneWidget);
    await tester.tap(start);
    await tester.pumpAndSettle();

    expect(find.byType(OnboardingPage), findsNothing);
    expect(find.byType(HomePage), findsOneWidget);
    expectGuideStep(tester, 0);

    // 首次进首页：档案已写入（新用户 guide_version=0、城市已落库）。
    var profile = await readGuideProfile(db);
    expect(profile.guideVersion, 0);
    expect(profile.defaultCityId, isNotNull);
    final city = await (db.select(
      db.cities,
    )..where((c) => c.id.equals(profile.defaultCityId!))).getSingle();
    expect(city.name, '大连市');

    await tapGuideSkip(tester);
    expect(find.byKey(const Key('quick-start-guide')), findsNothing);
    profile = await readGuideProfile(db);
    expect(profile.guideVersion, 1);
  });

  testWidgets('路由联动：第 3 步 push 课表页并量到 2 个锚点；上一步回第 2 步 pop；下一步到第 4 步回首页', (
    tester,
  ) async {
    await seedNewUser(db);
    await pumpGuideApp(tester, db: db);
    expectGuideStep(tester, 0);

    await tapGuideNext(tester); // 第 2 步（首页）
    expectGuideStep(tester, 1);
    expect(find.byType(TimetablePage), findsNothing);

    await tapGuideNext(tester); // 第 3 步（课表）
    expectGuideStep(tester, 2);
    expect(find.byType(TimetablePage), findsOneWidget);
    expect(
      spotlight(tester).holes,
      hasLength(2),
      reason: '课表步应量到导入按钮 + 课表主体两个锚点',
    );

    // 上一步 → 回第 2 步：课表页 pop，首页回来。
    await tapGuidePrev(tester);
    expectGuideStep(tester, 1);
    expect(find.byType(TimetablePage), findsNothing);
    expect(find.byType(HomePage), findsOneWidget);

    // 再进一步 → 重新 push 课表页（_timetablePushed 已清）。
    await tapGuideNext(tester);
    expectGuideStep(tester, 2);
    expect(find.byType(TimetablePage), findsOneWidget);

    // 下一步 → 第 4 步：回首页，课表页 pop。
    await tapGuideNext(tester);
    expectGuideStep(tester, 3);
    expect(find.byType(TimetablePage), findsNothing);
    expect(find.byType(HomePage), findsOneWidget);

    // 直接跳过后 DB 写 1，引导层消失且仍在首页。
    await tapGuideSkip(tester);
    expect(find.byKey(const Key('quick-start-guide')), findsNothing);
    expect(find.byType(TimetablePage), findsNothing);
    expect((await readGuideProfile(db)).guideVersion, 1);
  });

  testWidgets('小屏 320×480：完整 App 首启弹第 1 步无 overflow；下一步/跳过可点', (tester) async {
    await seedNewUser(db);
    await pumpGuideApp(tester, db: db, size: const Size(320, 480));
    expect(tester.takeException(), isNull, reason: '320×480 首启应无 RenderFlex overflow');
    expectGuideStep(tester, 0);

    await tapGuideNext(tester);
    expect(tester.takeException(), isNull, reason: '320×480 第 2 步应无 overflow');
    expectGuideStep(tester, 1);

    await tapGuideSkip(tester);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('quick-start-guide')), findsNothing);
    expect((await readGuideProfile(db)).guideVersion, 1);
  });
}
