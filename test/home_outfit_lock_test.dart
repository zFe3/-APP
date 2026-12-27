import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Feedback;
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/datasources/weather/hourly_point.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/outfit_repository.dart';
import 'package:student_overview/data/repositories/wardrobe_repository.dart';
import 'package:student_overview/data/repositories/weather_repository.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/laundry.dart';
import 'package:student_overview/domain/models.dart';
import 'package:student_overview/domain/outfit_service.dart';
import 'package:student_overview/domain/outfit_view.dart';
import 'package:student_overview/domain/weather_merger.dart';
import 'package:student_overview/features/fitting/fitting_room_page.dart';
import 'package:student_overview/features/home/home_page.dart';

/// R17 W2/W4 + R22：首页锁定按钮、待洗徽标、脏衣篓拖拽、试衣间换装、
/// 持久化/重启/锁定快照与手动反馈边界。
///
/// R22 变更（已按授权清单报批）：旧 R18 长按候选面板退役；原 4 条面板用例
/// 改写为试衣间流程（L297–535 对应），锁定长按断言改「不开试衣间」。
void main() {
  late AppDatabase db;
  late DateTime now;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    now = DateTime(2026, 12, 21, 20);
    final wardrobe = WardrobeRepository(db, clock: () => now);
    for (final item in demoWardrobe) {
      await wardrobe.addClothing(item);
    }
    for (final shoe in demoShoes) {
      await wardrobe.addShoe(shoe);
    }
  });

  tearDown(() => db.close());

  WeatherLoadResult fakeWeather() {
    final hours = [
      for (final h in [8, 12, 18])
        HourlyPoint(
          localTime: DateTime(2026, 12, 21, h),
          tempC: -8,
          feelsC: -10,
          humidityPct: 45,
          windScale: 3,
          windSpeedMs: 5,
          precipProbPct: 20,
        ),
    ];
    return WeatherLoadResult(
      status: WeatherLoadStatus.fresh,
      weather: MergedWeather(
        hours: hours,
        feelsUsed: -10,
        feelsRef: -10,
        feelsQw: -10,
        sourceDelta: 0,
        tempDelta: 0,
        confidence: Confidence.high,
        mode: WeatherSourceMode.singleOpenMeteo,
        notes: const [],
      ),
      age: Duration.zero,
    );
  }

  Future<void> pumpHome(WidgetTester tester) async {
    // 天气卡在 Ahem 测试字体下 420 宽会溢出（真实字体不会）；用宽一点测穿搭交互。
    tester.view.physicalSize = const Size(600, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          dbProvider.overrideWithValue(db),
          laundryClockProvider.overrideWithValue(() => now),
          weatherProvider.overrideWith((ref) async => fakeWeather()),
        ],
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(HomePage)));

  Future<List<ClothingItem>> availableClothes(WidgetTester tester) async {
    final rows = await containerOf(tester).read(wardrobeRowsProvider.future);
    return rows.map(clothingToDomain).toList();
  }

  Future<OutfitRecommendation> currentRec(WidgetTester tester) async {
    final deck = await containerOf(tester).read(outfitDeckProvider.future);
    expect(deck, isNotEmpty, reason: '未锁定/未手动时应能出推荐');
    return deck.first;
  }

  Future<void> longPressDrag(
    WidgetTester tester,
    Finder from,
    Offset to,
  ) async {
    final gesture = await tester.startGesture(tester.getCenter(from));
    await tester.pump(const Duration(milliseconds: 650));
    await gesture.moveTo(to);
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up();
    await tester.pumpAndSettle();
  }

  /// 试衣间：打开右栏 upperOuter 子衣柜（旧测试直接找卡片；R27 右栏默认 closed）。
  Future<void> openGroup(WidgetTester tester, String group) async {
    final door = find.byKey(const Key('fitting-wardrobe-door'));
    if (door.evaluate().isNotEmpty) {
      await tester.tap(door);
      await tester.pumpAndSettle();
    }
    final cats = find.byKey(const Key('fitting-wardrobe-categories'));
    if (cats.evaluate().isNotEmpty) {
      await tester.tap(find.byKey(Key('fitting-group-$group')));
      await tester.pumpAndSettle();
    }
  }

  /// 试衣间：长按右栏衣柜卡片起拖，拖到左侧落点区松手。
  Future<void> dragItemToZone(
    WidgetTester tester,
    String itemId,
    String zone,
  ) async {
    if (find.byKey(Key('fitting-item-$itemId')).evaluate().isEmpty) {
      await openGroup(tester, 'upperOuter');
    }
    final from = tester.getCenter(
      find.byKey(Key('fitting-item-$itemId')),
    );
    final to = tester.getCenter(find.byKey(Key('fitting-zone-$zone')));
    final gesture = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 650));
    await gesture.moveTo(to);
    await tester.pump(const Duration(milliseconds: 120));
    await gesture.up();
    await tester.pumpAndSettle();
  }

  Future<void> closeFitting(WidgetTester tester) async {
    // 底部悬浮 SnackBar（锁定提示/越规则提示）会短暂盖住「完成」按钮；先等它收起。
    if (find.byType(SnackBar).evaluate().isNotEmpty) {
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const Key('fitting-done-button')));
    await tester.pumpAndSettle();
    expect(find.byType(FittingRoomPage), findsNothing);
  }

  testWidgets('锁定按钮：已锁定提示、换一套/反馈/换装禁用；锁定中天气/体育课不改卡；重启仍锁、解锁恢复', (
    tester,
  ) async {
    await pumpHome(tester);
    final outer = (await currentRec(tester)).solution.outer!;
    final rowBefore = await db.select(db.outfits).getSingle();
    final itemsBefore = await db.select(db.outfitItems).get();

    expect(
      tester.widget<Text>(find.byKey(const Key('outfit-lock-status'))).data,
      '锁定',
    );
    await tester.tap(find.byKey(const Key('outfit-lock-button')));
    await tester.pumpAndSettle();

    expect(await db.select(db.outfitLocks).get(), hasLength(1));
    expect(
      tester.widget<Text>(find.byKey(const Key('outfit-lock-status'))).data,
      '已锁定',
    );
    expect(find.byKey(const Key('outfit-locked-hint')), findsOneWidget);
    expect(find.text('已锁定：解锁后可换一套、反馈和换装'), findsOneWidget);
    expect(
      find.byKey(const Key('outfit-feedback-locked-hint')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<TextButton>(find.byKey(const Key('outfit-shuffle-button')))
          .onPressed,
      isNull,
    );
    // R22：锁定时「换装」按钮禁用（不可进试衣间）。
    expect(
      tester
          .widget<TextButton>(find.byKey(const Key('outfit-fitting-button')))
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<ActionChip>(
            find.byKey(const Key('outfit-feedback-slightlyCold')),
          )
          .onPressed,
      isNull,
    );
    expect(find.text(outer.name), findsOneWidget);

    // 锁定时长按模型部位：不开试衣间，只给中文提示（R22：旧候选面板退役）。
    await tester.longPress(find.byKey(Key('mannequin-part-${outer.id}')));
    await tester.pumpAndSettle();
    expect(find.byType(FittingRoomPage), findsNothing);
    expect(find.byKey(const Key('outfit-candidate-tray')), findsNothing);
    expect(find.text('已锁定，解锁后才能换一套、反馈或换装'), findsOneWidget);

    // 重算入口：切体育课 + 刷新天气，锁定卡都不变、不 saveToday。
    await tester.tap(find.text('体育课 · 室内'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('刷新天气'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('outfit-locked-hint')), findsOneWidget);
    expect(find.text(outer.name), findsOneWidget);
    final itemsAfter = await db.select(db.outfitItems).get();
    expect(
      itemsAfter.map((e) => e.nameSnapshot),
      itemsBefore.map((e) => e.nameSnapshot),
    );
    expect((await db.select(db.outfits).getSingle()).rNeed, rowBefore.rNeed);

    // 重启（新 ProviderScope）仍锁定同一套。
    await pumpHome(tester);
    expect(
      tester.widget<Text>(find.byKey(const Key('outfit-lock-status'))).data,
      '已锁定',
    );
    expect(find.byKey(const Key('outfit-locked-hint')), findsOneWidget);
    expect(find.text(outer.name), findsOneWidget);

    // 解锁 → 重算第 1 套，锁定提示消失。
    await tester.tap(find.byKey(const Key('outfit-lock-button')));
    await tester.pumpAndSettle();
    expect(await db.select(db.outfitLocks).get(), isEmpty);
    expect(
      tester.widget<Text>(find.byKey(const Key('outfit-lock-status'))).data,
      '锁定',
    );
    expect(find.byKey(const Key('outfit-locked-hint')), findsNothing);
    expect(find.byKey(const Key('outfit-manual-hint')), findsNothing);
    expect(
      await containerOf(tester).read(outfitDeckProvider.future),
      isNotEmpty,
    );
    expect(
      (await db.select(db.outfitItems).get()).isNotEmpty,
      isTrue,
      reason: '解锁重算通过同一 saveToday 入口落库',
    );
    expect(
      (await OutfitRepository(db).today(outfitDateKey(now)))!.isManual,
      isFalse,
    );
  });

  testWidgets('锁定后拖外套进脏衣篓：原位保留并标待洗；洗衣服→晾晒中；可穿→徽标消失且恢复可拖', (tester) async {
    await pumpHome(tester);
    final outer = (await currentRec(tester)).solution.outer!;
    final outerId = int.parse(outer.id.substring(1));
    await tester.tap(find.byKey(const Key('outfit-lock-button')));
    await tester.pumpAndSettle();
    final rowBefore = await db.select(db.outfits).getSingle();
    final itemsBefore = await db.select(db.outfitItems).get();

    final dragSource = find.byKey(Key('outfit-drag-clothing-$outerId'));
    expect(dragSource, findsOneWidget);
    final basket = tester.getCenter(
      find.byKey(const Key('laundry-basket-button')),
    );
    await longPressDrag(tester, dragSource, basket);

    final row = await (db.select(
      db.clothings,
    )..where((t) => t.id.equals(outerId))).getSingle();
    expect(row.status, WearStatus.laundry);
    expect(row.laundryDoneAt, isNull);
    expect(find.text(outer.name), findsOneWidget, reason: '锁定卡里仍在原位');
    expect(find.byKey(Key('outfit-badge-c$outerId')), findsOneWidget);
    expect(find.byKey(Key('mannequin-badge-c$outerId')), findsOneWidget);
    expect(find.text('待洗'), findsNWidgets(2), reason: '卡片与模型各一处');
    expect(find.byKey(const Key('laundry-basket-count')), findsOneWidget);
    expect(
      find.byKey(Key('outfit-drag-clothing-$outerId')),
      findsNothing,
      reason: '已进篓的件不再可拖',
    );
    expect((await db.select(db.outfits).getSingle()).id, rowBefore.id);
    expect(
      (await db.select(db.outfitItems).get()).map((e) => e.nameSnapshot),
      itemsBefore.map((e) => e.nameSnapshot),
    );

    final laundryRef = LaundryRef(
      kind: LaundryKind.clothing,
      id: outerId,
      name: outer.name,
    );
    await containerOf(tester).read(laundryProvider.notifier).washAll();
    await tester.pumpAndSettle();
    expect(find.text('晾晒中（剩 2 天）'), findsNWidgets(2));
    expect(find.text('待洗'), findsNothing);
    expect(find.byKey(Key('outfit-badge-c$outerId')), findsOneWidget);
    expect(
      find.byKey(Key('outfit-drag-clothing-$outerId')),
      findsNothing,
    );

    await containerOf(tester)
        .read(laundryProvider.notifier)
        .markAvailable(laundryRef);
    await tester.pumpAndSettle();
    expect(find.byKey(Key('outfit-badge-c$outerId')), findsNothing);
    expect(find.byKey(Key('mannequin-badge-c$outerId')), findsNothing);
    expect(find.textContaining('晾晒中'), findsNothing);
    expect(find.text(outer.name), findsOneWidget);
    expect(
      find.byKey(Key('outfit-drag-clothing-$outerId')),
      findsOneWidget,
      reason: '回可穿后恢复可拖',
    );
  });

  testWidgets('长按外层进试衣间（排除清洗中）→ 拖小羽绒外套到上身替换 → 冷热结论 + 手动/落库/重启仍在 → 手动反馈不破坏手动', (
    tester,
  ) async {
    await pumpHome(tester);
    var rec = await currentRec(tester);
    var view = OutfitView.fromRecommendation(rec);
    final firstOuter = view.firstInSlot(OutfitPartSlot.upperOuter)!;

    // 先挑一件外层候选（薄外套）送洗，验证试衣间右栏实时排除「清洗中」。
    final usedIds = view.parts.map((p) => p.id).toSet();
    final outerPool = (await availableClothes(tester)).where(
      (c) =>
          (c.role == LayerRole.outerLight ||
              c.role == LayerRole.insulation ||
              c.role == LayerRole.shell) &&
          !usedIds.contains(c.id),
    ).toList();
    expect(outerPool.length, greaterThanOrEqualTo(2));
    final toWash = outerPool.firstWhere((c) => c.name == '厚外套（抓绒）');
    expect(toWash.name, '厚外套（抓绒）');
    await containerOf(tester)
        .read(laundryProvider.notifier)
        .sendToLaundry(
          LaundryRef(
            kind: LaundryKind.clothing,
            id: int.parse(toWash.id.substring(1)),
            name: toWash.name,
          ),
        );
    await tester.pumpAndSettle();

    rec = await currentRec(tester);
    view = OutfitView.fromRecommendation(rec);
    final target = view.firstInSlot(OutfitPartSlot.upperOuter)!;
    final usedAfter = view.parts.map((p) => p.id).toSet();
    final candidate = (await availableClothes(tester)).firstWhere(
      (c) => c.name == '薄外套' && !usedAfter.contains(c.id),
    );

    await tester.longPress(find.byKey(Key('mannequin-part-${target.id}')));
    await tester.pumpAndSettle();
    expect(find.byType(FittingRoomPage), findsOneWidget);
    // 长按进入带入定位该部位/层（外层）。
    expect(
      tester.widget<Text>(find.byKey(const Key('fitting-focus-label'))).data,
      '定位：上身外层',
    );
    // 右栏：清洗中的件不列；已穿在身上的件不列；薄外套/厚羽绒服在列。
    expect(
      find.byKey(Key('fitting-item-${toWash.id}')),
      findsNothing,
      reason: '清洗中的件不列进试衣间衣柜列表',
    );
    expect(
      find.byKey(Key('fitting-item-${target.id}')),
      findsNothing,
      reason: '已穿在身上的件不在右栏',
    );
    expect(find.byKey(Key('fitting-item-${candidate.id}')), findsOneWidget);

    await dragItemToZone(tester, candidate.id, 'upper');
    // 替换生效：右栏/摘要更新；-10℃ 这套（薄长袖 + 卫衣 + 小羽绒 + 加绒冬裤）+
    // 薄外套替换小羽绒 = 上身偏薄 → 可能偏冷；保暖 0.50 / 需要 0.57 clo。
    expect(
      find.byKey(Key('fitting-item-${candidate.id}')),
      findsNothing,
      reason: '换上的件从右栏消失（已穿在身上）',
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('fitting-summary')),
        matching: find.text('可能偏冷'),
      ),
      findsOneWidget,
    );
    expect(find.text('保暖 0.50 / 需要 0.57 clo'), findsOneWidget);
    expect(find.text('上身偏薄，建议加一件'), findsOneWidget);
    final log = await OutfitRepository(db).today(outfitDateKey(now));
    expect(log!.isManual, isTrue);
    expect(log.rNeed, closeTo(0.56625, 1e-9));
    expect(log.rWear, closeTo(0.500240625, 1e-9));
    final items = await db.select(db.outfitItems).get();
    expect(items.map((e) => e.nameSnapshot), contains('薄外套'));
    expect(
      items.map((e) => e.nameSnapshot),
      isNot(contains(firstOuter.name)),
      reason: '被换下的小羽绒外套回衣柜',
    );

    // 完成回首页：手动卡显示冷热结论 +「手动」徽标 + 非阻塞提示；旧固定
    // 「手动搭配」不再出现。
    await closeFitting(tester);
    expect(find.byKey(const Key('outfit-manual-hint')), findsOneWidget);
    expect(find.text(kManualOutfitHint), findsOneWidget);
    expect(find.byKey(const Key('outfit-fit-badge')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('outfit-fit-badge')),
        matching: find.text('可能偏冷'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('outfit-manual-badge')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('outfit-manual-badge')),
        matching: find.text('手动'),
      ),
      findsOneWidget,
    );
    expect(find.text('手动搭配'), findsNothing);
    expect(find.text(candidate.name), findsOneWidget);

    // 手动方案上反馈：写 calibration，但手动这套不能被重算掉。
    await tester.tap(find.byKey(const Key('outfit-feedback-slightlyCold')));
    await tester.pumpAndSettle();
    final cal = await db.select(db.calibrationBins).get();
    expect(cal, isNotEmpty);
    final afterFeedback = await OutfitRepository(db).today(outfitDateKey(now));
    expect(afterFeedback!.isManual, isTrue);
    expect(afterFeedback.feedback, Feedback.slightlyCold);
    expect(find.text(candidate.name), findsOneWidget);
    expect(find.textContaining('会用于之后推荐校准'), findsOneWidget);

    // 重启仍在：仍显示手动这套、冷热结论与提示。
    await pumpHome(tester);
    expect(find.byKey(const Key('outfit-manual-hint')), findsOneWidget);
    expect(find.text(candidate.name), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('outfit-fit-badge')),
        matching: find.text('可能偏冷'),
      ),
      findsOneWidget,
    );
    expect(find.text('手动搭配'), findsNothing);
    expect(
      (await OutfitRepository(db).today(outfitDateKey(now)))!.isManual,
      isTrue,
    );
  });

  testWidgets('试衣间：拖到别处松手不变；「完成」关闭不写手动、普通卡恢复；旧面板/旧入口不存在', (
    tester,
  ) async {
    await pumpHome(tester);
    expect(find.byKey(const Key('outfit-candidate-tray')), findsNothing);
    final rec = await currentRec(tester);
    final view = OutfitView.fromRecommendation(rec);
    final used = view.parts.map((p) => p.id).toSet();
    final candidate = (await availableClothes(tester)).firstWhere(
      (c) =>
          (c.role == LayerRole.outerLight || c.role == LayerRole.insulation) &&
          !used.contains(c.id),
    );
    final itemsBefore = await db.select(db.outfitItems).get();

    await tester.tap(find.byKey(const Key('outfit-fitting-button')));
    await tester.pumpAndSettle();
    expect(find.byType(FittingRoomPage), findsOneWidget);
    // 按钮进入不带定位。
    expect(find.byKey(const Key('fitting-focus-label')), findsNothing);

    await openGroup(tester, 'upperOuter');
    final from = tester.getCenter(
      find.byKey(Key('fitting-item-${candidate.id}')),
    );
    final elsewhere = tester.getCenter(
      find.byKey(const Key('fitting-summary')),
    );
    final gesture = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 650));
    await gesture.moveTo(elsewhere);
    await tester.pump(const Duration(milliseconds: 120));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.byType(FittingRoomPage), findsOneWidget);
    expect(find.byKey(const Key('outfit-manual-hint')), findsNothing);
    expect(
      (await OutfitRepository(db).today(outfitDateKey(now)))!.isManual,
      isFalse,
    );
    expect(
      (await db.select(db.outfitItems).get()).map((e) => e.nameSnapshot),
      itemsBefore.map((e) => e.nameSnapshot),
    );

    await closeFitting(tester);
    expect(find.byKey(const Key('outfit-manual-hint')), findsNothing);
    expect(find.byKey(const Key('outfit-candidate-tray')), findsNothing);
    expect(find.text('手动搭配'), findsNothing);
    expect(
      (await OutfitRepository(db).today(outfitDateKey(now)))!.isManual,
      isFalse,
    );
  });

  testWidgets('试衣间手动换装后点锁定：锁的是当前手动这套；重启仍锁；解锁回推荐第 1 套', (
    tester,
  ) async {
    await pumpHome(tester);
    final rec = await currentRec(tester);
    final view = OutfitView.fromRecommendation(rec);
    final target = view.firstInSlot(OutfitPartSlot.upperOuter)!;
    final used = view.parts.map((p) => p.id).toSet();
    final candidate = (await availableClothes(tester)).firstWhere(
      (c) => c.name == '薄外套' && !used.contains(c.id),
    );

    await tester.tap(find.byKey(const Key('outfit-fitting-button')));
    await tester.pumpAndSettle();
    await dragItemToZone(tester, candidate.id, 'upper');
    expect(find.byKey(Key('fitting-item-${candidate.id}')), findsNothing);
    await closeFitting(tester);
    expect(find.text(candidate.name), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('outfit-fit-badge')),
        matching: find.text('可能偏冷'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('outfit-lock-button')));
    await tester.pumpAndSettle();
    final lockRow = await db.select(db.outfitLocks).getSingle();
    final snapshot = jsonDecode(lockRow.snapshotJson) as Map<String, dynamic>;
    final parts = (snapshot['parts'] as List).cast<Map<String, dynamic>>();
    expect(
      parts.any((p) => p['id'] == candidate.id && p['name'] == candidate.name),
      isTrue,
      reason: '锁定快照包含试衣间换装后的当前这套',
    );
    expect(parts.any((p) => p['id'] == target.id), isFalse);
    expect(snapshot['isManual'], isTrue);
    expect(snapshot['fitLabel'], '可能偏冷');
    expect(
      (await db.select(db.outfits).getSingle()).isManual,
      isTrue,
      reason: '锁定不覆盖手动行',
    );

    await pumpHome(tester);
    expect(find.byKey(const Key('outfit-locked-hint')), findsOneWidget);
    expect(find.text(candidate.name), findsOneWidget);
    expect(find.byKey(const Key('outfit-manual-hint')), findsOneWidget);
    expect(find.byKey(const Key('outfit-manual-badge')), findsOneWidget);

    await tester.tap(find.byKey(const Key('outfit-lock-button')));
    await tester.pumpAndSettle();
    expect(await db.select(db.outfitLocks).get(), isEmpty);
    expect(find.byKey(const Key('outfit-manual-hint')), findsNothing);
    final repo = OutfitRepository(db);
    expect(await repo.manualView(now), isNull);
    expect((await repo.today(outfitDateKey(now)))!.isManual, isFalse);
    expect(
      await containerOf(tester).read(outfitDeckProvider.future),
      isNotEmpty,
    );
    expect(
      (await db.select(db.outfitItems).get()).any(
        (i) => i.nameSnapshot == candidate.name,
      ),
      isFalse,
      reason: '解锁重算第 1 套覆盖了手动明细',
    );
  });

  testWidgets('试衣间手动换装后点「换一套」：覆盖手动结果并给提示，恢复推荐可继续换', (
    tester,
  ) async {
    await pumpHome(tester);
    final rec = await currentRec(tester);
    final view = OutfitView.fromRecommendation(rec);
    final used = view.parts.map((p) => p.id).toSet();
    final candidate = (await availableClothes(tester)).firstWhere(
      (c) => c.name == '薄外套' && !used.contains(c.id),
    );

    await tester.tap(find.byKey(const Key('outfit-fitting-button')));
    await tester.pumpAndSettle();
    await dragItemToZone(tester, candidate.id, 'upper');
    await closeFitting(tester);
    expect(find.byKey(const Key('outfit-manual-hint')), findsOneWidget);
    expect(find.text(candidate.name), findsOneWidget);

    final shuffle = find.byKey(const Key('outfit-shuffle-button'));
    expect(tester.widget<TextButton>(shuffle).onPressed, isNotNull);
    await tester.tap(shuffle);
    await tester.pumpAndSettle();

    expect(find.text('已换回推荐搭配，手动调整已覆盖'), findsOneWidget);
    expect(find.byKey(const Key('outfit-notice')), findsOneWidget);
    expect(find.byKey(const Key('outfit-manual-hint')), findsNothing);
    final repo = OutfitRepository(db);
    expect(await repo.manualView(now), isNull);
    final log = await repo.today(outfitDateKey(now));
    expect(log!.isManual, isFalse);
    // 手动套后按「换一套」跳到推荐第 2 套（2/6）= 保暖秋衣 + 薄外套 + 小羽绒
    // 外套 + 加绒冬裤（DB 口径）；手动套里的薄长袖/卫衣不应再出现在卡上。
    expect(
      find.text('小羽绒外套'),
      findsOneWidget,
      reason: '换一套后的推荐含小羽绒外套',
    );
    expect(find.text('卫衣'), findsNothing, reason: '换一套后的推荐不含手动套的卫衣');
    expect(find.byKey(const Key('outfit-manual-badge')), findsNothing);
    expect(find.byKey(const Key('outfit-manual-hint')), findsNothing);
    expect(find.byKey(const Key('outfit-feedback-locked-hint')), findsNothing);
  });

  testWidgets('未锁定：换一套切换卡片/模型内容；反馈 chip 仍写 calibration', (tester) async {
    await pumpHome(tester);
    final deck = await containerOf(tester).read(outfitDeckProvider.future);
    expect(deck.length, greaterThan(1));
    final before = deck.first.solution.garments.map((g) => g.name).toSet();
    final after = deck[1].solution.garments.map((g) => g.name).toSet();
    final enters = after.difference(before);
    final leaves = before.difference(after);
    expect(enters, isNotEmpty);
    expect(leaves, isNotEmpty);

    expect(find.text('换一套 1/${deck.length}'), findsOneWidget);
    await tester.tap(find.byKey(const Key('outfit-shuffle-button')));
    await tester.pumpAndSettle();
    expect(find.text('换一套 2/${deck.length}'), findsOneWidget);
    expect(find.text(enters.first), findsOneWidget, reason: '模型/卡片切到下一套');
    expect(find.text(leaves.first), findsNothing);

    await tester.tap(find.byKey(const Key('outfit-feedback-slightlyCold')));
    await tester.pumpAndSettle();
    expect(await db.select(db.calibrationBins).get(), isNotEmpty);
    expect(containerOf(tester).read(outfitFeedbackProvider), isNotNull);
  });
}
