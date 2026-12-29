import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/data/repositories/schedule_repository.dart';
import 'package:student_overview/domain/timetable/course_parser.dart';
import 'package:student_overview/domain/timetable/period_times.dart';
import 'package:student_overview/domain/timetable/timetable_entry.dart';
import 'package:student_overview/domain/timetable/week_mask.dart';
import 'package:student_overview/features/guide/guide_anchors.dart';
import 'package:student_overview/features/guide/guide_content.dart';
import 'package:student_overview/features/guide/quick_start_guide_overlay.dart';
import 'package:student_overview/features/home/home_page.dart';
import 'package:student_overview/features/settings/settings_page.dart';
import 'package:student_overview/features/timetable/timetable_page.dart';
import 'package:student_overview/features/todo/todo_page.dart';
import 'package:student_overview/features/wardrobe/wardrobe_page.dart';

import 'guide_test_support.dart';

/// R21 补丁（引导期间可滚 + 高亮洞跟随 + 目标完整可见 + 系统返回键）验收。
///
/// 真机尺寸 360×800（PPA-AL20 / 1080×2400@3x）、规划口径 393×835 与矮屏 320×480。
/// 既有 921 条断言不动；本文件只加验收用例。
void main() {
  GuideSpotlightPainter spotlight(WidgetTester tester) =>
      tester
              .widget<CustomPaint>(find.byKey(const Key('guide-spotlight')))
              .painter!
          as GuideSpotlightPainter;

  double cardTop(WidgetTester tester) =>
      tester.getTopLeft(find.byKey(const Key('guide-card'))).dy;

  /// 首页主滚动位置（不含引导卡片正文区的 Scrollable）。
  ScrollPosition homePosition(WidgetTester tester) {
    final finder = find.descendant(
      of: find.byType(HomePage),
      matching: find.byType(Scrollable),
    );
    return tester.state<ScrollableState>(finder.first).position;
  }

  /// 课表页主滚动位置（网格 / 空态；没有滚动体时 null）。
  ScrollPosition? timetablePosition(WidgetTester tester) {
    final finder = find.descendant(
      of: find.byType(TimetablePage),
      matching: find.byType(Scrollable),
    );
    if (finder.evaluate().isEmpty) return null;
    return tester.state<ScrollableState>(finder.first).position;
  }

  Rect unionOf(List<Rect> rects) =>
      rects.reduce((a, b) => a.expandToInclude(b));

  /// 模拟系统返回键（与引擎发的 `popRoute` 平台消息一致）。
  Future<void> systemBack(WidgetTester tester) async {
    final message = const JSONMethodCodec().encodeMethodCall(
      const MethodCall('popRoute'),
    );
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'flutter/navigation',
      message,
      (_) {},
    );
    await tester.pumpAndSettle();
  }

  testWidgets('W1：引导中在蒙层上竖直拖动可滚首页；下层点击仍被拦截；卡片按钮可用', (tester) async {
    final db = newGuideDb();
    addTearDown(db.close);
    await seedNewUser(db);
    await pumpGuideApp(tester, db: db, size: const Size(360, 800));

    // 第 1 步 → 第 2 步（穿搭卡）：首页已按卡片顶边滚到穿搭卡。
    await tapGuideNext(tester);
    expectGuideStep(tester, 1);
    final pos = homePosition(tester);
    final start = pos.pixels;
    expect(start, greaterThan(0), reason: '第 2 步应先滚到穿搭卡');

    // 蒙层上（卡片以上，y=200 < 卡片顶）向上拖 → 滚动当前页。
    await tester.dragFrom(const Offset(180, 200), const Offset(0, -90));
    await tester.pumpAndSettle();
    final up = pos.pixels;
    expect(up, greaterThan(start + 30), reason: '蒙层上向上拖应滚动当前页');

    // 向下拖 → 滚回。
    await tester.dragFrom(const Offset(180, 200), const Offset(0, 120));
    await tester.pumpAndSettle();
    expect(pos.pixels, lessThan(up - 40), reason: '蒙层上向下拖应往回滚');
    expect(find.byKey(const Key('quick-start-guide')), findsOneWidget);

    // 点下层穿搭卡里的「去衣橱添加」：被蒙层拦住，不跳衣橱页、引导还在。
    // （空衣柜时穿搭卡是「还不能给出搭配」引导卡；它整张在卡片以上可见。）
    final wardrobeEntry = find.text('去衣橱添加');
    expect(wardrobeEntry, findsOneWidget, reason: '空衣柜穿搭卡应有衣橱入口');
    await tester.tapAt(tester.getCenter(wardrobeEntry));
    await tester.pumpAndSettle();
    expect(find.byType(WardrobePage), findsNothing, reason: '引导期间下层点击必须被拦截');
    expectGuideStep(tester, 1);

    // 卡片里的按钮仍可点：下一步 → 第 3 步（课表 Tab）。
    await tapGuideNext(tester);
    expectGuideStep(tester, 2);
    expect(find.byType(TimetablePage), findsOneWidget);
    expect(find.byType(HomePage), findsNothing);
    await tapGuideSkip(tester);
    expect(find.byKey(const Key('quick-start-guide')), findsNothing);
    expect((await readGuideProfile(db)).guideVersion, 1);
  });

  testWidgets('W2：滚动后高亮洞 = 新锚点矩形（不是旧坐标）；滚动停止后能稳定', (tester) async {
    final db = newGuideDb();
    addTearDown(db.close);
    await seedNewUser(db);
    await pumpGuideApp(tester, db: db, size: const Size(360, 800));
    await tapGuideNext(tester); // 第 2 步穿搭卡

    final before = GuideAnchors.rectOf(GuideAnchorIds.homeOutfit)!;
    expect(spotlight(tester).holes, [before]);

    await tester.dragFrom(const Offset(180, 200), const Offset(0, -90));
    await tester.pumpAndSettle();

    final after = GuideAnchors.rectOf(GuideAnchorIds.homeOutfit)!;
    expect(after, isNot(before), reason: '拖动后锚点矩形应变化');
    expect(spotlight(tester).holes, [
      after,
    ], reason: '高亮洞必须等于滚动后的新锚点矩形，不能停在旧坐标');
    expect(homePosition(tester).pixels, greaterThan(0));
    expect(
      tester.binding.hasScheduledFrame,
      isFalse,
      reason: '滚动停止后不应再排帧（pumpAndSettle 可结束）',
    );
    expect(tester.takeException(), isNull);
    await tapGuideSkip(tester);
  });

  testWidgets('W2：引导空闲不排帧；布局变化（视口变矮）后重测锚点与洞', (tester) async {
    final db = newGuideDb();
    addTearDown(db.close);
    await seedNewUser(db);
    await pumpGuideApp(tester, db: db, size: const Size(360, 800));
    await tapGuideNext(tester); // 第 2 步穿搭卡
    await tester.pumpAndSettle();

    expect(
      tester.binding.hasScheduledFrame,
      isFalse,
      reason: '引导稳定后不应有排队帧（空闲不排帧）',
    );

    var frames = 0;
    SchedulerBinding.instance.addPersistentFrameCallback((_) => frames++);
    final before = frames;
    await tester.pump(const Duration(milliseconds: 120));
    expect(frames, before, reason: '空闲时没有帧被调度（pump 不会画新帧），更没有自排帧');
    expect(tester.binding.hasScheduledFrame, isFalse);

    // 连续拖动后也能自己稳定下来（不会无限排帧）。
    await tester.dragFrom(const Offset(180, 200), const Offset(0, -70));
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);

    // 视口变矮 → 布局变化：洞重新量到当前锚点（不是旧矩形）。
    tester.view.physicalSize = const Size(360, 700);
    await tester.pumpAndSettle();
    final resized = GuideAnchors.rectOf(GuideAnchorIds.homeOutfit)!;
    expect(spotlight(tester).holes, [resized], reason: '布局变化后洞应重新量到新锚点矩形');
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
    await tapGuideSkip(tester);
  });

  testWidgets('W3：真机尺寸 360×800 前 4 步目标都在卡片以上可见（含课表空态入口）；末步回今天高亮底栏', (
    tester,
  ) async {
    final db = newGuideDb();
    addTearDown(db.close);
    await seedNewUser(db);
    await pumpGuideApp(tester, db: db, size: const Size(360, 800));

    for (var i = 0; i < kGuideSteps.length; i++) {
      final step = kGuideSteps[i];
      final top = cardTop(tester);
      final holes = spotlight(tester).holes;
      expect(
        holes,
        hasLength(step.anchors.length),
        reason: '第 ${i + 1} 步应量到全部锚点',
      );
      for (var a = 0; a < step.anchors.length; a++) {
        expect(
          holes[a],
          GuideAnchors.rectOf(step.anchors[a]),
          reason: '第 ${i + 1} 步洞应等于当前锚点',
        );
      }
      if (i == 2) {
        // 课表步：导入按钮 + 主体；空态三个入口都应在卡片以上（不被卡片盖住）。
        expect(find.byType(TimetablePage), findsOneWidget);
        expect(holes[0], GuideAnchors.rectOf(GuideAnchorIds.timetableImport));
        expect(holes[1], GuideAnchors.rectOf(GuideAnchorIds.timetableBody));
        expect(holes[0].bottom, lessThanOrEqualTo(top));
        for (final key in const [
          'import-screenshot-empty',
          'import-file-empty',
        ]) {
          expect(
            tester.getRect(find.byKey(ValueKey(key))).bottom,
            lessThanOrEqualTo(top),
            reason: '课表空态入口 $key 不应被引导卡片盖住',
          );
        }
        expect(
          tester.getRect(find.text('或者手动加一门课')).bottom,
          lessThanOrEqualTo(top),
        );
      } else if (i == 4) {
        // 末步：切回今天 Tab，高亮底栏（shellBottomNav，固定在屏幕底部）；
        // 今天页按 scrollAnchor（homeWeather）回到顶部，天气卡在卡片以上可见。
        expect(find.byType(HomePage), findsOneWidget, reason: '末步应回今天 Tab');
        expect(find.byType(TodoPage), findsNothing);
        final bottomNav = GuideAnchors.rectOf(GuideAnchorIds.shellBottomNav);
        expect(bottomNav, isNotNull, reason: '末步应量到底栏锚点');
        expect(holes, [bottomNav], reason: '末步 1 个洞 = 底栏锚点');
        expect(bottomNav!.top, greaterThanOrEqualTo(0));
        expect(bottomNav.bottom, lessThanOrEqualTo(800 + 0.5));
        final weather = GuideAnchors.rectOf(GuideAnchorIds.homeWeather);
        expect(weather, isNotNull, reason: '末步今天页天气锚点应已挂载');
        expect(
          weather!.bottom,
          lessThanOrEqualTo(top - 12 + 0.5),
          reason: '末步应把今天页滚回顶部，天气卡在卡片以上可见',
        );
        expect(weather.top, greaterThanOrEqualTo(56), reason: '天气卡在 AppBar 之下');
      } else {
        final target = unionOf(holes);
        expect(
          target.bottom,
          lessThanOrEqualTo(top - 12 + 0.5),
          reason: '第 ${i + 1} 步目标应完整落在卡片以上可见区（留边距）',
        );
        expect(
          target.top,
          greaterThanOrEqualTo(56),
          reason: '目标顶部应在 AppBar 之下可见',
        );
      }
      expect(tester.takeException(), isNull, reason: '第 ${i + 1} 步不应 overflow');
      if (i < kGuideSteps.length - 1) await tapGuideNext(tester);
    }
    await tapGuideSkip(tester);
    expect(find.byKey(const Key('quick-start-guide')), findsNothing);
  });

  testWidgets('W3：矮屏 320×480 超高目标对齐顶部；继续拖动可看全余下且洞跟随', (tester) async {
    final db = newGuideDb();
    addTearDown(db.close);
    await seedNewUser(db);
    await pumpGuideApp(tester, db: db, size: const Size(320, 480));
    await tapGuideNext(tester); // 第 2 步穿搭卡（比可见区高）

    final top = cardTop(tester);
    final before = GuideAnchors.rectOf(GuideAnchorIds.homeOutfit)!;
    expect(
      before.top,
      lessThanOrEqualTo(68.5),
      reason: '超高目标应对齐可见区顶部（AppBar 下 56 + 边距 12）',
    );
    expect(before.top, greaterThanOrEqualTo(56));
    expect(
      before.bottom,
      greaterThan(top),
      reason: '320×480 穿搭卡比「卡片以上可见区」高，进入时底部先被卡片挡住',
    );
    expect(spotlight(tester).holes, [before]);

    // 继续往上拖 → 穿搭卡底部滚到卡片上方（余下能看全），洞跟着走。
    await tester.dragFrom(const Offset(160, 140), const Offset(0, -260));
    await tester.pumpAndSettle();
    final after = GuideAnchors.rectOf(GuideAnchorIds.homeOutfit)!;
    expect(
      after.bottom,
      lessThanOrEqualTo(top - 12 + 0.5),
      reason: '继续拖动后目标应完整露在卡片以上',
    );
    expect(after.top, lessThan(before.top), reason: '目标应随滚动上移');
    expect(spotlight(tester).holes, [after], reason: '洞应跟随到新位置');
    expect(tester.takeException(), isNull, reason: '矮屏不应 overflow');
    await tapGuideSkip(tester);
  });

  testWidgets('W1/W3：课表步（矮屏）空态入口可拖到卡片上方；高亮仍是导入+主体', (tester) async {
    final db = newGuideDb();
    addTearDown(db.close);
    await seedNewUser(db);
    await pumpGuideApp(tester, db: db, size: const Size(320, 480));
    await tapGuideNext(tester);
    await tapGuideNext(tester); // 第 3 步课表
    expect(find.byType(TimetablePage), findsOneWidget);
    expectGuideStep(tester, 2);

    final top = cardTop(tester);
    final pos = timetablePosition(tester)!;
    expect(pos.pixels, 0);
    final holesBefore = spotlight(tester).holes;
    expect(holesBefore, hasLength(2));
    expect(
      tester.getRect(find.byKey(const ValueKey('import-file-empty'))).bottom,
      greaterThan(top),
      reason: '320×480 课表空态入口初始在卡片下方，需要能拖动查看',
    );

    // 蒙层上向上拖两次 → 课表空态滚到卡片上方。
    await tester.dragFrom(const Offset(160, 130), const Offset(0, -260));
    await tester.pumpAndSettle();
    await tester.dragFrom(const Offset(160, 130), const Offset(0, -260));
    await tester.pumpAndSettle();
    expect(pos.pixels, greaterThan(0), reason: '蒙层竖直拖动应滚动课表页');
    expect(
      tester.getRect(find.byKey(const ValueKey('import-file-empty'))).bottom,
      lessThanOrEqualTo(top),
      reason: '拖动后空态入口应露在卡片以上',
    );
    expect(
      tester.getRect(find.byKey(const ValueKey('import-screenshot-empty'))).bottom,
      lessThanOrEqualTo(top),
      reason: '截图导入入口也应拖到卡片上方（2B：壳层底栏 + 新空态更高，顶部可滚到屏外）',
    );
    final holesAfter = spotlight(tester).holes;
    expect(holesAfter, hasLength(2));
    expect(holesAfter[0], holesBefore[0], reason: '导入按钮锚点不变');
    expect(
      holesAfter[1],
      GuideAnchors.rectOf(GuideAnchorIds.timetableBody),
      reason: '课表主体洞仍等于主体锚点',
    );
    expect(tester.takeException(), isNull);
    await tapGuideSkip(tester);
  });

  testWidgets('W1：课表有内容时蒙层拖动滚网格；高亮仍是导入+主体', (tester) async {
    final db = newGuideDb();
    addTearDown(db.close);
    await seedNewUser(db);
    final p = kDefaultPeriodTimes;
    final monday = mondayOfWeek(DateTime.now());
    String two(int v) => v.toString().padLeft(2, '0');
    final start =
        '${monday.year.toString().padLeft(4, '0')}-${two(monday.month)}-${two(monday.day)}';
    await ScheduleRepository(db).replaceAllDetailed(
      slots: [
        for (var d = 1; d <= 5; d++)
          TimetableSlotDraft(
            course: ParsedCourse(
              weekday: d,
              startMin: p[8].startMin,
              endMin: p[11].endMin,
              title: '课程$d',
              location: '教学楼',
            ),
            fromPeriod: 9,
            toPeriod: 12,
          ),
      ],
      semesterStart: start,
      maxWeek: 20,
    );
    await pumpGuideApp(tester, db: db, size: const Size(360, 800));
    await tapGuideNext(tester);
    await tapGuideNext(tester); // 第 3 步课表（有课表：网格）
    expect(find.byType(TimetablePage), findsOneWidget);
    expect(find.byKey(const ValueKey('import-screenshot-empty')), findsNothing);

    final pos = timetablePosition(tester)!;
    expect(pos.maxScrollExtent, greaterThan(20), reason: '12 节课的网格应可滚动');
    final before = pos.pixels;
    await tester.dragFrom(const Offset(180, 220), const Offset(0, -160));
    await tester.pumpAndSettle();
    expect(pos.pixels, greaterThan(before), reason: '蒙层上拖动应滚动课表网格');
    expect(spotlight(tester).holes, hasLength(2));
    expect(
      spotlight(tester).holes[0],
      GuideAnchors.rectOf(GuideAnchorIds.timetableImport),
    );
    expect(
      spotlight(tester).holes[1],
      GuideAnchors.rectOf(GuideAnchorIds.timetableBody),
    );
    expect(tester.takeException(), isNull);
    await tapGuideSkip(tester);
  });

  testWidgets('W4：课表步按系统返回不切 Tab、不退化整屏遮罩；上一步/下一步照常', (tester) async {
    final db = newGuideDb();
    addTearDown(db.close);
    await seedNewUser(db);
    await pumpGuideApp(tester, db: db, size: const Size(360, 800));
    await tapGuideNext(tester);
    await tapGuideNext(tester); // 第 3 步课表
    expectGuideStep(tester, 2);
    expect(find.byType(TimetablePage), findsOneWidget);
    final holesBefore = spotlight(tester).holes;
    expect(holesBefore, hasLength(2));

    // 系统返回：仍在课表步、仍在课表 Tab，洞没退化成整屏遮罩。
    await systemBack(tester);
    expect(
      find.byType(TimetablePage),
      findsOneWidget,
      reason: '系统返回不应离开课表 Tab',
    );
    expectGuideStep(tester, 2);
    expect(find.byType(HomePage), findsNothing);
    expect(spotlight(tester).holes, holesBefore, reason: '不应退化为整屏遮罩（洞仍为 2 个）');

    // 再按一次仍被吞掉。
    await systemBack(tester);
    expect(find.byType(TimetablePage), findsOneWidget);
    expectGuideStep(tester, 2);
    expect(tester.takeException(), isNull);

    // 上一步 → 第 2 步今天 Tab；下一步 → 回课表 Tab；再到第 4 步待办 Tab。
    await tapGuidePrev(tester);
    expectGuideStep(tester, 1);
    expect(find.byType(TimetablePage), findsNothing);
    expect(find.byType(HomePage), findsOneWidget);
    await tapGuideNext(tester);
    expectGuideStep(tester, 2);
    expect(find.byType(TimetablePage), findsOneWidget);
    await tapGuideNext(tester);
    expectGuideStep(tester, 3);
    expect(find.byType(TodoPage), findsOneWidget, reason: '第 4 步应切到待办 Tab');
    expect(find.byType(TimetablePage), findsNothing);
    expect(find.byType(HomePage), findsNothing);
    await tapGuideSkip(tester);
    expect(find.byType(HomePage), findsOneWidget, reason: '跳过后回今天 Tab');
  });

  testWidgets('W4：首页步骤返回键被吞掉（不触发系统退出）；跳过后返回恢复', (tester) async {
    final db = newGuideDb();
    addTearDown(db.close);
    await seedNewUser(db);
    await pumpGuideApp(tester, db: db, size: const Size(360, 800));

    var systemPops = 0;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') systemPops++;
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    // 首页（第 1 步）按系统返回：被吞掉，不退出 App、引导还在。
    await systemBack(tester);
    expect(systemPops, 0, reason: '引导期间返回键应被吞掉，不触发系统退出');
    expectGuideStep(tester, 0);
    expect(find.byType(HomePage), findsOneWidget);

    // 跳过 → 引导关闭；返回键恢复：首页按返回 = 系统退出。
    await tapGuideSkip(tester);
    await systemBack(tester);
    expect(systemPops, 1, reason: '跳过引导后返回键应恢复正常');

    // 设置 Tab 按返回 → 回今天 Tab（根 Tab 返回语义；设置入口已从首页 AppBar 迁到底栏）。
    await openSettingsFromHome(tester);
    expect(find.byType(SettingsPage), findsOneWidget);
    await systemBack(tester);
    expect(find.byType(SettingsPage), findsNothing);
    expect(find.byType(HomePage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('W3：老用户在设置里重放，回到首页同样按卡片顶边定位（第 1/2 步完整可见）', (tester) async {
    final db = newGuideDb();
    addTearDown(db.close);
    await seedOldUser(db);
    await pumpGuideApp(tester, db: db, size: const Size(360, 800));
    await openSettingsFromHome(tester);
    await tapSettingsGuideReplay(tester);
    expectGuideStep(tester, 0);
    expect(find.byType(HomePage), findsOneWidget);
    expect(
      find.byType(SettingsPage),
      findsNothing,
      reason: '重放开始时应由引导宿主切回今天 Tab',
    );

    // 第 1 步：天气卡完整在卡片以上。
    final top0 = cardTop(tester);
    final weather = GuideAnchors.rectOf(GuideAnchorIds.homeWeather)!;
    expect(weather.bottom, lessThanOrEqualTo(top0 - 12 + 0.5));
    expect(spotlight(tester).holes, [weather]);

    // 第 2 步：穿搭卡按卡片顶边滚进可见区（完整可见）。
    await tapGuideNext(tester);
    final top1 = cardTop(tester);
    final outfit = GuideAnchors.rectOf(GuideAnchorIds.homeOutfit)!;
    expect(
      outfit.bottom,
      lessThanOrEqualTo(top1 - 12 + 0.5),
      reason: '重放第 2 步穿搭卡应在卡片以上完整可见',
    );
    expect(homePosition(tester).pixels, greaterThan(0), reason: '应滚动到穿搭卡');
    expect(spotlight(tester).holes, [outfit]);
    expect(tester.takeException(), isNull);

    // 重放结束不写库、不改已看状态。
    await tapGuideSkip(tester);
    final profile = await readGuideProfile(db);
    expect(profile.guideVersion, 1);
    expect(profile.updatedAt, kGuideSeedTime, reason: '重放不写库');
  });
}
