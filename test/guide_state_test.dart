import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/app_theme.dart';
import 'package:student_overview/app/design_tokens.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/core/constants/guide_versions.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/features/guide/guide_content.dart';
import 'package:student_overview/features/guide/guide_controller.dart';
import 'package:student_overview/features/guide/quick_start_guide_overlay.dart';

import 'guide_test_support.dart';

/// R21 W2：引导状态机 / 持久化语义 / 覆盖层渲染。
///
/// 覆盖：
/// - 状态机边界（首步 prev 不动、末步 next = 完成、startFirstRun 不重开、
///   startReplay 重置第 1 步）；
/// - 首启完成/跳过：只写 `guide_version` + `updated_at`，其它列原样保留；
/// - 重放模式（老用户 1 / 新用户 0）结束不写库；
/// - 覆盖层 320×480 五步无 overflow、按钮可点、首步 prev 禁用、末步「完成」；
/// - 锚点洞（holes）画进 `GuideSpotlightPainter`，无锚点退化为整屏遮罩。
void main() {
  late AppDatabase db;

  setUp(() {
    db = newGuideDb();
  });

  tearDown(() async {
    await db.close();
  });

  ProviderContainer newContainer() {
    final container = ProviderContainer(
      overrides: [dbProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);
    return container;
  }

  group('GuideController 状态机', () {
    test('无会话操作无副作用；首步 prev 不动；startFirstRun 不重开；startReplay 重置；末步 next 完成', () async {
      await seedNewUser(db);
      final container = newContainer();
      final ctrl = container.read(guideControllerProvider.notifier);
      GuideSession? session() => container.read(guideControllerProvider);

      expect(session(), isNull);
      ctrl.prev();
      ctrl.next();
      await ctrl.skip();
      await ctrl.finish();
      expect(session(), isNull, reason: '无会话时 prev/next/skip/finish 均无副作用');
      expect((await readGuideProfile(db)).guideVersion, 0);

      ctrl.startFirstRun();
      expect(session()!.stepIndex, 0);
      expect(session()!.replay, isFalse);
      ctrl.prev();
      expect(session()!.stepIndex, 0, reason: '首步上一步不动');
      ctrl.next();
      expect(session()!.stepIndex, 1);
      ctrl.startFirstRun();
      expect(session()!.stepIndex, 1, reason: '已有会话时 startFirstRun 不重开');

      ctrl.startReplay();
      expect(session()!.stepIndex, 0, reason: '重放总是从第 1 步开始');
      expect(session()!.replay, isTrue);

      for (var i = 0; i < kGuideSteps.length - 1; i++) {
        ctrl.next();
      }
      expect(session()!.stepIndex, kGuideSteps.length - 1);
      ctrl.prev();
      expect(session()!.stepIndex, kGuideSteps.length - 2);
      ctrl.next();
      expect(session()!.stepIndex, kGuideSteps.length - 1);
      ctrl.next();
      expect(session(), isNull, reason: '末步 next = 完成并关闭会话');
      await Future<void>.delayed(Duration.zero);
      expect(
        (await readGuideProfile(db)).guideVersion,
        0,
        reason: '重放模式完成不写库',
      );
    });
  });

  group('持久化语义（ProviderContainer + 真实内存库）', () {
    test('首启完成：只写 guide_version + updated_at，提醒/温度单位/偏置/默认城市等列不动', () async {
      final city = await seedGuideCity(db);
      await seedGuideProfile(
        db,
        defaultCityId: city.id,
        notifyEnabled: true,
        notifyHour: 6,
        notifyMinute: 45,
        tempUnit: 'F',
        tempBiasC: 0.5,
        createdAt: kGuideSeedTime,
        updatedAt: kGuideSeedTime,
      );
      final container = newContainer();
      final ctrl = container.read(guideControllerProvider.notifier);
      ctrl.startFirstRun();
      for (var i = 0; i < kGuideSteps.length - 1; i++) {
        ctrl.next();
      }
      await ctrl.finish();

      final p = await readGuideProfile(db);
      expect(p.guideVersion, kCurrentGuideVersion);
      expect(p.guideVersion, 1);
      expect(p.updatedAt.isAfter(kGuideSeedTime), isTrue, reason: 'updated_at 应更新');
      expect(p.createdAt, kGuideSeedTime, reason: 'created_at 不动');
      // 其它列逐项保留。
      expect(p.notifyEnabled, isTrue);
      expect(p.notifyHour, 6);
      expect(p.notifyMinute, 45);
      expect(p.tempUnit, 'F');
      expect(p.tempBiasC, 0.5);
      expect(p.defaultCityId, city.id);
      expect(p.algoVersion, 'v1');
    });

    test('首启跳过：同样写 guide_version = 1', () async {
      await seedNewUser(db);
      final container = newContainer();
      final ctrl = container.read(guideControllerProvider.notifier);
      ctrl.startFirstRun();
      await ctrl.skip();

      final p = await readGuideProfile(db);
      expect(p.guideVersion, 1);
      expect(p.updatedAt.isAfter(kGuideSeedTime), isTrue);
    });

    test('重放不写库：老用户保持 1；新用户（guide_version=0）重放后仍为 0、updated_at 不变', () async {
      // 老用户：重放跳过/完成都不改已看版本与时间戳。
      await seedOldUser(db);
      final container = newContainer();
      final ctrl = container.read(guideControllerProvider.notifier);

      ctrl.startReplay();
      await ctrl.skip();
      var p = await readGuideProfile(db);
      expect(p.guideVersion, 1);
      expect(p.updatedAt, kGuideSeedTime, reason: '重放跳过不写库');

      ctrl.startReplay();
      for (var i = 0; i < kGuideSteps.length - 1; i++) {
        ctrl.next();
      }
      await ctrl.finish();
      p = await readGuideProfile(db);
      expect(p.guideVersion, 1);
      expect(p.updatedAt, kGuideSeedTime, reason: '重放完成不写库');

      // 新用户：手动重放（guided_version 仍 0）不把「已看」写进去。
      await (db.update(db.userProfiles)..where((t) => t.id.equals(1))).write(
        const UserProfilesCompanion(guideVersion: Value(0)),
      );
      ctrl.startReplay();
      await ctrl.skip();
      p = await readGuideProfile(db);
      expect(p.guideVersion, 0, reason: '重放不改变 guide_version（仍是未看 0）');
      expect(p.updatedAt, kGuideSeedTime);

      // 对照：首启模式跳过才写 1。
      ctrl.startFirstRun();
      await ctrl.skip();
      p = await readGuideProfile(db);
      expect(p.guideVersion, 1);
      expect(p.updatedAt.isAfter(kGuideSeedTime), isTrue);
    });
  });

  group('覆盖层', () {
    testWidgets('320×480 小屏：5 步都无 overflow；按钮都在视口内可点；首步上一步禁用；末步为「完成」', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final events = <String>[];
      for (var i = 0; i < kGuideSteps.length; i++) {
        events.clear();
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: QuickStartGuideOverlay(
              stepIndex: i,
              holes: const [],
              onSkip: () => events.add('skip'),
              onPrev: () => events.add('prev'),
              onNext: () => events.add('next'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: '第 ${i + 1} 步在 320×480 不应 RenderFlex overflow',
        );

        // 标题 / 进度 / 正文齐全。
        expect(find.text(kGuideSteps[i].title), findsOneWidget);
        expect(find.text(guideProgressLabel(i)), findsOneWidget);
        expect(find.byKey(const Key('guide-body')), findsOneWidget);

        // 三个按钮都完整落在 320×480 视口内（可点前提）。
        for (final key in const ['guide-skip', 'guide-prev', 'guide-next']) {
          final rect = tester.getRect(find.byKey(Key(key)));
          expect(rect.left, greaterThanOrEqualTo(-0.5), reason: '$key 左边越界');
          expect(rect.right, lessThanOrEqualTo(320.5), reason: '$key 右边越界');
          expect(rect.bottom, lessThanOrEqualTo(480.5), reason: '$key 在视口下方');
        }

        // 首步上一步禁用，其余步可用。
        final prev = tester.widget<TextButton>(
          find.byKey(const Key('guide-prev')),
        );
        expect(prev.onPressed == null, i == 0, reason: '只有首步禁用上一步');
        // 末步按钮文案「完成」，其余「下一步」。
        expect(
          find.descendant(
            of: find.byKey(const Key('guide-next')),
            matching: find.text(i == kGuideSteps.length - 1 ? '完成' : '下一步'),
          ),
          findsOneWidget,
        );

        // 跳过 / 下一步可点；非首步上一步也可点。
        await tester.tap(find.byKey(const Key('guide-skip')));
        await tester.tap(find.byKey(const Key('guide-next')));
        if (i > 0) {
          await tester.tap(find.byKey(const Key('guide-prev')));
        }
        await tester.pump();
        expect(events, contains('skip'));
        expect(events, contains('next'));
        if (i > 0) {
          expect(events, contains('prev'));
        } else {
          expect(events, isNot(contains('prev')));
        }
      }
    });

    testWidgets('锚点洞：holes 传给 GuideSpotlightPainter；无锚点退化为整屏遮罩仍显示卡片', (
      tester,
    ) async {
      const hole = Rect.fromLTWH(20, 60, 280, 120);
      Future<void> pumpOverlay(List<Rect> holes) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: QuickStartGuideOverlay(
              stepIndex: 1,
              holes: holes,
              onSkip: () {},
              onPrev: () {},
              onNext: () {},
            ),
          ),
        );
        await tester.pump();
      }

      await pumpOverlay(const [hole]);
      expect(find.byKey(const Key('quick-start-guide')), findsOneWidget);
      final custom = tester.widget<CustomPaint>(
        find.byKey(const Key('guide-spotlight')),
      );
      final painter = custom.painter! as GuideSpotlightPainter;
      expect(painter.holes, [hole]);
      // 有洞时卡片与按钮照常可点。
      expect(find.byKey(const Key('guide-card')), findsOneWidget);
      expect(find.text(kGuideSteps[1].title), findsOneWidget);

      // 多锚点 = 多洞。
      const hole2 = Rect.fromLTWH(20, 220, 280, 60);
      await pumpOverlay(const [hole, hole2]);
      final painter2 =
          tester.widget<CustomPaint>(
                find.byKey(const Key('guide-spotlight')),
              ).painter!
              as GuideSpotlightPainter;
      expect(painter2.holes, [hole, hole2]);

      // 锚点缺失（空）→ 仍正常显示卡片，不崩不卡。
      await pumpOverlay(const []);
      final painter3 =
          tester.widget<CustomPaint>(
                find.byKey(const Key('guide-spotlight')),
              ).painter!
              as GuideSpotlightPainter;
      expect(painter3.holes, isEmpty);
      expect(find.byKey(const Key('guide-card')), findsOneWidget);
      expect(find.text(kGuideSteps[1].title), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('遮罩阻断下层点击：点到卡片外不会触发下层按钮，卡片内按钮正常回调', (
      tester,
    ) async {
      var underTaps = 0;
      var skips = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Stack(
              fit: StackFit.expand,
              children: [
                Center(
                  child: FilledButton(
                    key: const Key('under-button'),
                    onPressed: () => underTaps++,
                    child: const Text('下层按钮'),
                  ),
                ),
                QuickStartGuideOverlay(
                  stepIndex: 0,
                  holes: const [],
                  onSkip: () => skips++,
                  onPrev: () {},
                  onNext: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 下层按钮在屏幕中央（卡片之外）：点它应被遮罩吞掉。
      final center = tester.getCenter(find.byKey(const Key('under-button')));
      await tester.tapAt(center);
      await tester.pump();
      expect(underTaps, 0, reason: '遮罩区域必须阻断下层点击');

      // 卡片里的「跳过」可点。
      await tester.tap(find.byKey(const Key('guide-skip')));
      await tester.pump();
      expect(skips, 1);
      expect(underTaps, 0);
    });

    testWidgets('深色主题下覆盖层可渲染（不写死亮色文字/底色）', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: QuickStartGuideOverlay(
            stepIndex: 0,
            holes: const [Rect.fromLTWH(16, 80, 300, 100)],
            onSkip: () {},
            onPrev: () {},
            onNext: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text(kGuideSteps.first.title), findsOneWidget);
      final title = tester.widget<Text>(find.byKey(const Key('guide-title')));
      expect(title.style?.color, AppColors.darkOn);
      final card = tester.widget<Material>(find.byKey(const Key('guide-card')));
      expect(card.color, AppColors.darkCard);
    });
  });

  group('首启真实链路（完整 App）', () {
    testWidgets('首启跳过：只改 guide_version + updated_at；提醒/温度/城市等列原样保留', (tester) async {
      final city = await seedGuideCity(db);
      await seedGuideProfile(
        db,
        defaultCityId: city.id,
        notifyEnabled: true,
        notifyHour: 6,
        notifyMinute: 45,
        tempUnit: 'F',
        tempBiasC: 0.5,
        createdAt: kGuideSeedTime,
        updatedAt: kGuideSeedTime,
      );
      await pumpGuideApp(tester, db: db);
      expectGuideStep(tester, 0);

      await tapGuideSkip(tester);
      expect(find.byKey(const Key('quick-start-guide')), findsNothing);

      final p = await readGuideProfile(db);
      expect(p.guideVersion, 1);
      expect(p.updatedAt.isAfter(kGuideSeedTime), isTrue);
      expect(p.createdAt, kGuideSeedTime);
      expect(p.notifyEnabled, isTrue, reason: '提醒开关不能被引导写库改掉');
      expect(p.notifyHour, 6);
      expect(p.notifyMinute, 45);
      expect(p.tempUnit, 'F');
      expect(p.tempBiasC, 0.5);
      expect(p.defaultCityId, city.id, reason: '默认城市不能被引导写库改掉');
      expect(p.algoVersion, 'v1');
    });
  });
}
