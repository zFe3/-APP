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
import 'package:student_overview/domain/outfit_candidates.dart';
import 'package:student_overview/domain/outfit_service.dart';
import 'package:student_overview/domain/outfit_view.dart';
import 'package:student_overview/domain/weather_merger.dart';
import 'package:student_overview/features/home/home_page.dart';
import 'package:student_overview/features/home/widgets/outfit_mannequin.dart';
import 'package:student_overview/features/home/widgets/upper_outfit_candidates.dart';

/// R18 W4：首页上身换装面板（外层 + 内层全列）。
///
/// 覆盖：长按外层/内层任一部件弹「上身换装」面板、两组按占用槽位全列、
/// 排除当前/清洗中、同层换件（含跨槽位替换候选所属槽位）、错层/别处不生效、
/// 持久化与重启、锁定禁用、手动后锁定快照、下装/鞋/头/配件保持 R17 单槽位。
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
    // 与 R17 首页交互测试同窗口：上下面板两组候选（含内层）都在可视区内。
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

  Future<List<ShoeItem>> availableShoes(WidgetTester tester) async {
    final rows = await containerOf(tester).read(shoeRowsProvider.future);
    return rows.map(shoeToDomain).toList();
  }

  Future<OutfitRecommendation> currentRec(WidgetTester tester) async {
    final deck = await containerOf(tester).read(outfitDeckProvider.future);
    expect(deck, isNotEmpty, reason: '未锁定/未手动时应能出推荐');
    return deck.first;
  }

  Future<OutfitView> currentView(WidgetTester tester) async =>
      OutfitView.fromRecommendation(await currentRec(tester));

  Future<OutfitView?> manualView(WidgetTester tester) =>
      containerOf(tester).read(manualOutfitProvider.future);

  /// 与首页面板同源：当前套 + 可穿衣柜 → 外层/内层两组期望候选。
  Future<
    ({
      OutfitView view,
      List<ClothingItem> wardrobe,
      List<UpperSlotCandidates> outer,
      List<UpperSlotCandidates> inner,
    })
  >
  expectedUpper(WidgetTester tester) async {
    final view = await currentView(tester);
    final wardrobe = await availableClothes(tester);
    return (
      view: view,
      wardrobe: wardrobe,
      outer: upperLayerCandidates(
        current: view,
        wardrobe: wardrobe,
        outer: true,
      ),
      inner: upperLayerCandidates(
        current: view,
        wardrobe: wardrobe,
        outer: false,
      ),
    );
  }

  /// 面板里候选 chip 的 key 约定：外层沿用 R17，内层按槽位区分。
  String candidateKeyOf(OutfitCandidate c) => switch (c.part.slot) {
    OutfitPartSlot.upperInner => 'outfit-candidate-inner-${c.part.id}',
    OutfitPartSlot.upperMid => 'outfit-candidate-mid-${c.part.id}',
    _ => 'outfit-candidate-${c.part.id}',
  };

  /// 某组里「只在它这里出现」的候选（用于验证按槽位区分的 key）。
  OutfitCandidate onlyIn(
    UpperSlotCandidates group,
    List<UpperSlotCandidates> others,
  ) => group.candidates.firstWhere(
    (c) => !others.any((g) => g.candidates.any((o) => o.part.id == c.part.id)),
  );

  Future<void> openUpperPanel(WidgetTester tester, String partId) async {
    await tester.longPress(find.byKey(Key('mannequin-part-$partId')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('outfit-candidate-tray')), findsOneWidget);
  }

  Future<void> dragKeyToOffset(
    WidgetTester tester,
    String candidateKey,
    Offset to,
  ) async {
    final from = tester.getCenter(find.byKey(Key(candidateKey)));
    final gesture = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 80));
    await gesture.moveTo(to);
    await tester.pump(const Duration(milliseconds: 120));
    await gesture.up();
    await tester.pumpAndSettle();
  }

  Future<void> dragCandidateToPart(
    WidgetTester tester,
    String candidateKey,
    String targetPartId,
  ) async {
    await dragKeyToOffset(
      tester,
      candidateKey,
      tester.getCenter(find.byKey(Key('mannequin-target-$targetPartId'))),
    );
  }

  Future<Map<String, String>> itemNamesBySlotLayer() async {
    final items = await db.select(db.outfitItems).get();
    return {for (final i in items) '${i.slot.name}:${i.layer}': i.nameSnapshot};
  }

  Future<void> expectNotManual(
    WidgetTester tester, {
    required Map<String, String> itemsBefore,
  }) async {
    expect(find.byKey(const Key('outfit-manual-hint')), findsNothing);
    expect(find.text(kManualOutfitHint), findsNothing);
    final log = await OutfitRepository(db).today(outfitDateKey(now));
    expect(log, isNotNull);
    expect(log!.isManual, isFalse);
    expect(await itemNamesBySlotLayer(), itemsBefore);
    expect(await manualView(tester), isNull);
  }

  Future<void> expectManualHint(WidgetTester tester) async {
    expect(find.byKey(const Key('outfit-manual-hint')), findsOneWidget);
    expect(find.text(kManualOutfitHint), findsOneWidget);
    expect(find.text(kManualFitLabel), findsOneWidget);
    final log = await OutfitRepository(db).today(outfitDateKey(now));
    expect(log!.isManual, isTrue);
  }

  /// 面板里每个期望候选都在、key 正确、名称可查；当前已穿件不作为候选。
  Future<void> expectPanelCandidates(
    WidgetTester tester,
    ({
      OutfitView view,
      List<ClothingItem> wardrobe,
      List<UpperSlotCandidates> outer,
      List<UpperSlotCandidates> inner,
    })
    exp,
  ) async {
    final groups = [...exp.outer, ...exp.inner];
    var total = 0;
    for (final group in groups) {
      final row = find.byKey(Key('outfit-candidate-row-${group.target.id}'));
      expect(row, findsOneWidget, reason: '每个占用槽位一行：${group.target.slot.name}');
      expect(
        find.descendant(
          of: row,
          matching: find.text(
            '替换${outfitPartSlotLabel(group.target.slot)}：${group.target.name}',
          ),
        ),
        findsOneWidget,
      );
      for (final c in group.candidates) {
        total += 1;
        expect(
          find.byKey(Key(candidateKeyOf(c))),
          findsOneWidget,
          reason: '候选 ${c.part.name}（${c.part.slot.name}）应全列',
        );
        expect(
          find.descendant(of: row, matching: find.text(c.part.name)),
          findsOneWidget,
          reason: '候选 chip 显示名称 ${c.part.name}',
        );
      }
    }
    expect(
      find.descendant(
        of: find.byKey(const Key('outfit-candidate-tray')),
        matching: find.byType(Draggable<OutfitCandidate>),
      ),
      findsNWidgets(total),
      reason: '候选数量与期望一致（多件全列、不重复）',
    );
    // 当前已穿的上身件不作为候选（任何槽位的 key 都不该出现）。
    for (final p in exp.view.upperParts) {
      expect(find.byKey(Key('outfit-candidate-${p.id}')), findsNothing);
      expect(find.byKey(Key('outfit-candidate-inner-${p.id}')), findsNothing);
      expect(find.byKey(Key('outfit-candidate-mid-${p.id}')), findsNothing);
    }
  }

  testWidgets('长按外层 → 上身换装面板：外层/内层两组按占用槽位全列、多件全列、排除当前已穿件；长按内层/中层同一面板', (
    tester,
  ) async {
    await pumpHome(tester);
    final exp = await expectedUpper(tester);
    final outerTarget = exp.view.firstInSlot(OutfitPartSlot.upperOuter)!;
    final innerTarget = exp.view.firstInSlot(OutfitPartSlot.upperInner)!;
    final midTarget = exp.view.firstInSlot(OutfitPartSlot.upperMid)!;
    // 夹具前提：冷天推荐有四层，外层多件候选、内层两个槽位且都多件候选。
    expect(exp.outer, hasLength(1));
    expect(exp.outer.single.candidates.length, greaterThanOrEqualTo(2));
    expect(exp.inner, hasLength(2));
    expect(exp.inner[0].target.slot, OutfitPartSlot.upperInner);
    expect(exp.inner[1].target.slot, OutfitPartSlot.upperMid);
    expect(exp.inner[0].candidates.length, greaterThanOrEqualTo(2));
    expect(exp.inner[1].candidates.length, greaterThanOrEqualTo(2));

    await openUpperPanel(tester, outerTarget.id);

    // 标题与中文提示。
    expect(
      tester.widget<Text>(find.byKey(const Key('outfit-candidate-title'))).data,
      '上身换装',
    );
    expect(find.text('按住备选拖到模型对应层；松手别处不变'), findsOneWidget);
    // R20 小修：面板顶部三行说明收成一行，后两句不再出现（用户 12-22 批准）。
    expect(find.text('长按模型上身任一部件的同一面板'), findsNothing);
    expect(find.textContaining('内层候选拖到内层区、外层候选拖到外层区'), findsNothing);
    expect(find.byKey(const Key('outfit-candidate-close')), findsOneWidget);

    // 两组都在，外层在上、内层在下。
    final outerGroup = find.byKey(const Key('outfit-candidate-group-outer'));
    final innerGroup = find.byKey(const Key('outfit-candidate-group-inner'));
    expect(outerGroup, findsOneWidget);
    expect(innerGroup, findsOneWidget);
    expect(tester.widget<Text>(outerGroup).data, '外层');
    expect(tester.widget<Text>(innerGroup).data, '内层');
    expect(
      tester.getTopLeft(outerGroup).dy,
      lessThan(tester.getTopLeft(innerGroup).dy),
      reason: '外层组先、内层组后',
    );

    // 精确文本（R17 兼容）：替换上身外层/内层/中层：当前件名。
    expect(find.text('替换上身外层：${outerTarget.name}'), findsOneWidget);
    expect(find.text('替换上身内层：${innerTarget.name}'), findsOneWidget);
    expect(find.text('替换上身中层：${midTarget.name}'), findsOneWidget);
    expect(
      tester
          .getTopLeft(find.byKey(Key('outfit-candidate-row-${innerTarget.id}')))
          .dy,
      lessThan(
        tester
            .getTopLeft(find.byKey(Key('outfit-candidate-row-${midTarget.id}')))
            .dy,
      ),
      reason: '内层组内 upperInner 行在中层行之前',
    );

    await expectPanelCandidates(tester, exp);

    // 同一件长袖同时是两个内层槽位候选：key 按槽位区分，不重复。
    final shared = exp.inner[0].candidates
        .map((c) => c.part.id)
        .toSet()
        .intersection(exp.inner[1].candidates.map((c) => c.part.id).toSet());
    expect(shared, isNotEmpty, reason: '夹具里应有同时可换内层/中层的长袖');
    for (final id in shared) {
      expect(find.byKey(Key('outfit-candidate-inner-$id')), findsOneWidget);
      expect(find.byKey(Key('outfit-candidate-mid-$id')), findsOneWidget);
    }
    // 外层候选沿用 R17 key；同一件薄外套也可作中层候选，但 key 不同。
    final outerShared = exp.outer.single.candidates
        .map((c) => c.part.id)
        .toSet()
        .intersection(exp.inner[1].candidates.map((c) => c.part.id).toSet());
    expect(outerShared, isNotEmpty, reason: '薄外套可同时作中层/外层候选');
    for (final id in outerShared) {
      expect(find.byKey(Key('outfit-candidate-$id')), findsOneWidget);
      expect(find.byKey(Key('outfit-candidate-mid-$id')), findsOneWidget);
    }

    // 关闭按钮收起面板，不改任何状态。
    await tester.tap(find.byKey(const Key('outfit-candidate-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('outfit-candidate-tray')), findsNothing);
    expect(find.byKey(const Key('outfit-manual-hint')), findsNothing);

    // 长按中层同样弹同一面板（两组都列），高亮落在长按的部件上。
    await openUpperPanel(tester, midTarget.id);
    expect(
      find.byKey(const Key('outfit-candidate-group-outer')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('outfit-candidate-group-inner')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('mannequin-drop-highlight')), findsOneWidget);
    await tester.tap(find.byKey(const Key('outfit-candidate-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('outfit-candidate-tray')), findsNothing);
  });

  testWidgets('清洗中/晾晒中的件不进候选：送洗一件外层候选 + 一件仅内层候选后再开面板', (tester) async {
    await pumpHome(tester);
    final exp0 = await expectedUpper(tester);
    final innerInnerGroup = exp0.inner[0];
    final midGroup = exp0.inner[1];
    final outerCand = exp0.outer.single.candidates.first;
    final innerOnlyCand = onlyIn(innerInnerGroup, [midGroup]);
    expect(innerOnlyCand.part.slot, OutfitPartSlot.upperInner);

    Future<void> sendToLaundry(OutfitCandidate c) async {
      await containerOf(tester)
          .read(laundryProvider.notifier)
          .sendToLaundry(
            LaundryRef(
              kind: LaundryKind.clothing,
              id: int.parse(c.part.id.substring(1)),
              name: c.part.name,
            ),
          );
      await tester.pumpAndSettle();
    }

    await sendToLaundry(outerCand);
    await sendToLaundry(innerOnlyCand);

    final exp = await expectedUpper(tester);
    expect(
      exp.wardrobe.any((c) => c.id == outerCand.part.id),
      isFalse,
      reason: '送洗后不在可穿列表',
    );
    expect(exp.wardrobe.any((c) => c.id == innerOnlyCand.part.id), isFalse);
    expect(
      exp.outer.single.candidates.any((c) => c.part.id == outerCand.part.id),
      isFalse,
    );
    expect(
      exp.inner.any(
        (g) => g.candidates.any((c) => c.part.id == innerOnlyCand.part.id),
      ),
      isFalse,
    );

    final outerTarget = exp.view.firstInSlot(OutfitPartSlot.upperOuter)!;
    await openUpperPanel(tester, outerTarget.id);
    await expectPanelCandidates(tester, exp);

    // 清洗中的两件：外层 key、中层 key、内层 key 都不出现。
    for (final c in [outerCand, innerOnlyCand]) {
      expect(
        find.byKey(Key('outfit-candidate-${c.part.id}')),
        findsNothing,
        reason: '${c.part.name} 清洗中，不作外层候选',
      );
      expect(
        find.byKey(Key('outfit-candidate-mid-${c.part.id}')),
        findsNothing,
        reason: '${c.part.name} 清洗中，不作中层候选',
      );
      expect(
        find.byKey(Key('outfit-candidate-inner-${c.part.id}')),
        findsNothing,
        reason: '${c.part.name} 清洗中，不作内层候选',
      );
    }
    // 其余候选仍全列（没被清洗件挤掉）。
    expect(
      find.descendant(
        of: find.byKey(const Key('outfit-candidate-tray')),
        matching: find.byType(Draggable<OutfitCandidate>),
      ),
      findsNWidgets(
        [
          ...exp.outer,
          ...exp.inner,
        ].fold<int>(0, (sum, g) => sum + g.candidates.length),
      ),
    );
  });

  testWidgets(
    '拖中层候选到内层另一槽位目标 → 替换候选所属 upperMid（不是落点 upperInner）；is_manual=1、提示、重启仍在',
    (tester) async {
      await pumpHome(tester);
      final exp = await expectedUpper(tester);
      final innerTarget = exp.view.firstInSlot(OutfitPartSlot.upperInner)!;
      final midTarget = exp.view.firstInSlot(OutfitPartSlot.upperMid)!;
      // 挑一件只作为 upperMid 候选的件（薄外套/厚外套抓绒，也是外层候选但 key 不同）。
      final midCand = onlyIn(exp.inner[1], [exp.inner[0]]);
      expect(midCand.part.slot, OutfitPartSlot.upperMid);
      expect(midCand.targetPartId, midTarget.id);

      // 长按内层部件也能开面板。
      await openUpperPanel(tester, innerTarget.id);
      expect(find.byKey(Key(candidateKeyOf(midCand))), findsOneWidget);
      // 同一件若也是外层候选，外层 key 同时存在但不用于这次拖拽。
      if (exp.outer.single.candidates.any(
        (c) => c.part.id == midCand.part.id,
      )) {
        expect(
          find.byKey(Key('outfit-candidate-${midCand.part.id}')),
          findsOneWidget,
        );
      }

      // 拖到同层另一槽位（upperInner 目标的落点）：替换候选自己的 upperMid。
      await dragCandidateToPart(
        tester,
        candidateKeyOf(midCand),
        innerTarget.id,
      );

      expect(find.byKey(const Key('outfit-candidate-tray')), findsNothing);
      await expectManualHint(tester);

      final manual = await manualView(tester);
      expect(manual, isNotNull);
      expect(
        manual!.firstInSlot(OutfitPartSlot.upperMid)!.id,
        midCand.part.id,
        reason: '替换的是候选所属的 upperMid 槽位',
      );
      expect(
        manual.firstInSlot(OutfitPartSlot.upperMid)!.name,
        midCand.part.name,
      );
      expect(
        manual.firstInSlot(OutfitPartSlot.upperInner)!.id,
        innerTarget.id,
        reason: '落点槽位 upperInner 不变（不按落点替换）',
      );
      expect(
        manual.parts.length,
        exp.view.parts.length,
        reason: '不增删层：只替换一个槽位',
      );
      expect(
        manual.firstInSlot(OutfitPartSlot.upperOuter)!.id,
        exp.view.firstInSlot(OutfitPartSlot.upperOuter)!.id,
      );

      final items = await itemNamesBySlotLayer();
      expect(items['upper:0'], innerTarget.name, reason: '内层仍是原内搭');
      expect(items['upper:1'], midCand.part.name, reason: '中层换成候选');
      expect(
        items['outer:0'],
        exp.view.firstInSlot(OutfitPartSlot.upperOuter)!.name,
      );

      // 卡片上看到新中层件与手动标签。
      expect(find.text(midCand.part.name), findsOneWidget);
      expect(find.text(innerTarget.name), findsOneWidget);

      // 重启仍在。
      await pumpHome(tester);
      await expectManualHint(tester);
      expect(find.text(midCand.part.name), findsOneWidget);
      final afterRestart = await manualView(tester);
      expect(
        afterRestart!.firstInSlot(OutfitPartSlot.upperMid)!.id,
        midCand.part.id,
      );
      expect(
        afterRestart.firstInSlot(OutfitPartSlot.upperInner)!.id,
        innerTarget.id,
      );
    },
  );

  testWidgets('长按外层换内层：内层候选拖到同槽位内层目标 → upperInner 替换生效；is_manual=1、提示、重启仍在', (
    tester,
  ) async {
    await pumpHome(tester);
    final exp = await expectedUpper(tester);
    final outerTarget = exp.view.firstInSlot(OutfitPartSlot.upperOuter)!;
    final innerTarget = exp.view.firstInSlot(OutfitPartSlot.upperInner)!;
    final midTarget = exp.view.firstInSlot(OutfitPartSlot.upperMid)!;
    final innerCand = onlyIn(exp.inner[0], [exp.inner[1]]);
    expect(innerCand.part.slot, OutfitPartSlot.upperInner);
    expect(innerCand.targetPartId, innerTarget.id);

    // 长按外层打开面板，再拖内层候选（内层 key 带 inner- 前缀）。
    await openUpperPanel(tester, outerTarget.id);
    expect(
      find.byKey(Key('outfit-candidate-inner-${innerCand.part.id}')),
      findsOneWidget,
    );
    await dragCandidateToPart(
      tester,
      'outfit-candidate-inner-${innerCand.part.id}',
      innerTarget.id,
    );

    expect(find.byKey(const Key('outfit-candidate-tray')), findsNothing);
    await expectManualHint(tester);
    final manual = await manualView(tester);
    expect(manual, isNotNull);
    expect(
      manual!.firstInSlot(OutfitPartSlot.upperInner)!.id,
      innerCand.part.id,
    );
    expect(
      manual.firstInSlot(OutfitPartSlot.upperInner)!.name,
      innerCand.part.name,
    );
    expect(
      manual.firstInSlot(OutfitPartSlot.upperMid)!.id,
      midTarget.id,
      reason: '只换内层，中层不变',
    );
    expect(manual.firstInSlot(OutfitPartSlot.upperOuter)!.id, outerTarget.id);
    expect(manual.parts.length, exp.view.parts.length, reason: '不增删层：只替换一个槽位');

    final items = await itemNamesBySlotLayer();
    expect(items['upper:0'], innerCand.part.name);
    expect(items['upper:1'], midTarget.name);
    expect(find.text(innerCand.part.name), findsOneWidget);

    await pumpHome(tester);
    await expectManualHint(tester);
    final afterRestart = await manualView(tester);
    expect(
      afterRestart!.firstInSlot(OutfitPartSlot.upperInner)!.id,
      innerCand.part.id,
    );
    expect(find.text(innerCand.part.name), findsOneWidget);
  });

  testWidgets('拖外层候选到外层目标 → upperOuter 替换生效（沿用 R17 行为）；重启仍在', (tester) async {
    await pumpHome(tester);
    final exp = await expectedUpper(tester);
    final outerTarget = exp.view.firstInSlot(OutfitPartSlot.upperOuter)!;
    final midTarget = exp.view.firstInSlot(OutfitPartSlot.upperMid)!;
    final outerCand = exp.outer.single.candidates.first;
    expect(outerCand.part.slot, OutfitPartSlot.upperOuter);
    expect(outerCand.targetPartId, outerTarget.id);

    await openUpperPanel(tester, outerTarget.id);
    expect(
      find.byKey(Key('outfit-candidate-${outerCand.part.id}')),
      findsOneWidget,
    );
    await dragCandidateToPart(
      tester,
      'outfit-candidate-${outerCand.part.id}',
      outerTarget.id,
    );

    expect(find.byKey(const Key('outfit-candidate-tray')), findsNothing);
    await expectManualHint(tester);
    final manual = await manualView(tester);
    expect(manual, isNotNull);
    expect(
      manual!.firstInSlot(OutfitPartSlot.upperOuter)!.id,
      outerCand.part.id,
    );
    expect(manual.firstInSlot(OutfitPartSlot.upperMid)!.id, midTarget.id);
    expect(manual.parts.length, exp.view.parts.length, reason: '不增删层：只替换一个槽位');
    final items = await itemNamesBySlotLayer();
    expect(items['outer:0'], outerCand.part.name);
    expect(items['upper:1'], midTarget.name);
    expect(find.text(outerCand.part.name), findsOneWidget);

    await pumpHome(tester);
    await expectManualHint(tester);
    final afterRestart = await manualView(tester);
    expect(
      afterRestart!.firstInSlot(OutfitPartSlot.upperOuter)!.id,
      outerCand.part.id,
    );
    expect(find.text(outerCand.part.name), findsOneWidget);
  });

  testWidgets('错层/别处拖放不生效：内层候选→外层目标、外层候选→内层目标、拖到下装目标/卡片标题都不变', (tester) async {
    await pumpHome(tester);
    final exp = await expectedUpper(tester);
    final outerTarget = exp.view.firstInSlot(OutfitPartSlot.upperOuter)!;
    final innerTarget = exp.view.firstInSlot(OutfitPartSlot.upperInner)!;
    final lowerTarget = exp.view.firstInSlot(OutfitPartSlot.lowerOuter)!;
    final innerCand = onlyIn(exp.inner[0], [exp.inner[1]]);
    final outerCand = exp.outer.single.candidates.first;
    final itemsBefore = await itemNamesBySlotLayer();

    await openUpperPanel(tester, outerTarget.id);

    // 1) 内层候选 → 外层目标：错层，不接收。
    await dragCandidateToPart(
      tester,
      'outfit-candidate-inner-${innerCand.part.id}',
      outerTarget.id,
    );
    await expectNotManual(tester, itemsBefore: itemsBefore);
    expect(
      find.byKey(const Key('outfit-candidate-tray')),
      findsOneWidget,
      reason: '没接受就保持面板打开',
    );

    // 2) 外层候选 → 内层目标：错层，不接收。
    await dragCandidateToPart(
      tester,
      'outfit-candidate-${outerCand.part.id}',
      innerTarget.id,
    );
    await expectNotManual(tester, itemsBefore: itemsBefore);
    expect(find.byKey(const Key('outfit-candidate-tray')), findsOneWidget);

    // 3) 内层候选 → 下装目标：非同层、非同件，不接收。
    await dragCandidateToPart(
      tester,
      'outfit-candidate-inner-${innerCand.part.id}',
      lowerTarget.id,
    );
    await expectNotManual(tester, itemsBefore: itemsBefore);

    // 4) 拖到模型外（卡片标题）松手：不变。
    await dragKeyToOffset(
      tester,
      'outfit-candidate-${outerCand.part.id}',
      tester.getCenter(find.text('今天穿什么')),
    );
    await expectNotManual(tester, itemsBefore: itemsBefore);
    expect(find.byKey(const Key('outfit-candidate-tray')), findsOneWidget);

    // 关闭后仍不是手动套。
    await tester.tap(find.byKey(const Key('outfit-candidate-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('outfit-candidate-tray')), findsNothing);
    await expectNotManual(tester, itemsBefore: itemsBefore);
  });

  testWidgets('手动替换（内层+外层）后点锁定：快照含替换后的内层/外层件、isManual=true；重启仍锁；解锁回推荐', (
    tester,
  ) async {
    await pumpHome(tester);
    final exp = await expectedUpper(tester);
    final outerTarget = exp.view.firstInSlot(OutfitPartSlot.upperOuter)!;
    final innerTarget = exp.view.firstInSlot(OutfitPartSlot.upperInner)!;
    final innerCand = onlyIn(exp.inner[0], [exp.inner[1]]);
    final outerCand = exp.outer.single.candidates.first;

    // 先换内层。
    await openUpperPanel(tester, outerTarget.id);
    await dragCandidateToPart(
      tester,
      'outfit-candidate-inner-${innerCand.part.id}',
      innerTarget.id,
    );
    await expectManualHint(tester);
    final afterInner = await manualView(tester);
    expect(
      afterInner!.firstInSlot(OutfitPartSlot.upperInner)!.id,
      innerCand.part.id,
    );

    // 再换外层：此时上层部件仍在原槽位，候选排除刚换上的内层件。
    await openUpperPanel(tester, outerTarget.id);
    expect(
      find.byKey(Key('outfit-candidate-inner-${innerCand.part.id}')),
      findsNothing,
      reason: '刚换上的内层件已成为当前件，不再作候选',
    );
    await dragCandidateToPart(
      tester,
      'outfit-candidate-${outerCand.part.id}',
      outerTarget.id,
    );
    await expectManualHint(tester);
    final manual = await manualView(tester);
    expect(
      manual!.firstInSlot(OutfitPartSlot.upperInner)!.id,
      innerCand.part.id,
    );
    expect(
      manual.firstInSlot(OutfitPartSlot.upperOuter)!.id,
      outerCand.part.id,
    );

    // 锁定：锁当前手动这套。
    await tester.tap(find.byKey(const Key('outfit-lock-button')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('outfit-lock-status'))).data,
      '已锁定',
    );
    expect(find.byKey(const Key('outfit-locked-hint')), findsOneWidget);
    expect(find.byKey(const Key('outfit-manual-hint')), findsOneWidget);
    final lockRow = await db.select(db.outfitLocks).getSingle();
    final snapshot = jsonDecode(lockRow.snapshotJson) as Map<String, dynamic>;
    final parts = (snapshot['parts'] as List).cast<Map<String, dynamic>>();
    expect(
      parts.any(
        (p) => p['id'] == innerCand.part.id && p['name'] == innerCand.part.name,
      ),
      isTrue,
      reason: '锁定快照含替换后的内层件',
    );
    expect(
      parts.any(
        (p) => p['id'] == outerCand.part.id && p['name'] == outerCand.part.name,
      ),
      isTrue,
      reason: '锁定快照含替换后的外层件',
    );
    expect(
      parts.any((p) => p['id'] == innerTarget.id),
      isFalse,
      reason: '旧内层件已被替换，不在快照',
    );
    expect(
      parts.any((p) => p['id'] == outerTarget.id),
      isFalse,
      reason: '旧外层件已被替换，不在快照',
    );
    expect(snapshot['isManual'], isTrue);
    expect(
      (await db.select(db.outfits).getSingle()).isManual,
      isTrue,
      reason: '锁定不覆盖手动行',
    );
    expect(find.text(innerCand.part.name), findsOneWidget);
    expect(find.text(outerCand.part.name), findsOneWidget);

    // 重启仍锁该手动套。
    await pumpHome(tester);
    expect(
      tester.widget<Text>(find.byKey(const Key('outfit-lock-status'))).data,
      '已锁定',
    );
    expect(find.byKey(const Key('outfit-locked-hint')), findsOneWidget);
    expect(find.byKey(const Key('outfit-manual-hint')), findsOneWidget);
    expect(find.text(innerCand.part.name), findsOneWidget);
    expect(find.text(outerCand.part.name), findsOneWidget);

    // 解锁回推荐：清锁、清手动，重算第 1 套覆盖明细。
    await tester.tap(find.byKey(const Key('outfit-lock-button')));
    await tester.pumpAndSettle();
    expect(await db.select(db.outfitLocks).get(), isEmpty);
    expect(
      tester.widget<Text>(find.byKey(const Key('outfit-lock-status'))).data,
      '锁定',
    );
    expect(find.byKey(const Key('outfit-locked-hint')), findsNothing);
    expect(find.byKey(const Key('outfit-manual-hint')), findsNothing);
    final repo = OutfitRepository(db);
    expect(await repo.manualView(now), isNull);
    expect((await repo.today(outfitDateKey(now)))!.isManual, isFalse);
    expect(
      await containerOf(tester).read(outfitDeckProvider.future),
      isNotEmpty,
    );
    final itemsAfterUnlock = await db.select(db.outfitItems).get();
    expect(
      itemsAfterUnlock.any((i) => i.nameSnapshot == innerCand.part.name),
      isFalse,
      reason: '解锁重算第 1 套覆盖了手动明细（内层）',
    );
    expect(
      itemsAfterUnlock.any((i) => i.nameSnapshot == outerCand.part.name),
      isFalse,
      reason: '解锁重算第 1 套覆盖了手动明细（外层）',
    );
  });

  testWidgets('锁定时长按内层/外层：不弹上身换装面板，只给中文提示', (tester) async {
    await pumpHome(tester);
    final exp = await expectedUpper(tester);
    final outerTarget = exp.view.firstInSlot(OutfitPartSlot.upperOuter)!;
    final innerTarget = exp.view.firstInSlot(OutfitPartSlot.upperInner)!;
    final midTarget = exp.view.firstInSlot(OutfitPartSlot.upperMid)!;
    final itemsBefore = await itemNamesBySlotLayer();

    await tester.tap(find.byKey(const Key('outfit-lock-button')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('outfit-lock-status'))).data,
      '已锁定',
    );

    for (final id in [innerTarget.id, outerTarget.id, midTarget.id]) {
      await tester.longPress(find.byKey(Key('mannequin-part-$id')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('outfit-candidate-tray')),
        findsNothing,
        reason: '锁定时长按 $id 不弹面板',
      );
      expect(
        find.byKey(const Key('outfit-candidate-group-outer')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('outfit-candidate-group-inner')),
        findsNothing,
      );
      expect(find.text('已锁定，解锁后才能换一套、反馈或替换'), findsOneWidget);
      expect(await itemNamesBySlotLayer(), itemsBefore);
      expect(await db.select(db.outfitLocks).get(), hasLength(1));
    }
  });

  testWidgets('下装保持 R17 单槽位备选：长按裤子 → 替换下装，拖到裤子部位生效', (tester) async {
    await pumpHome(tester);
    final view = await currentView(tester);
    final lowerTarget = view.firstInSlot(OutfitPartSlot.lowerOuter)!;
    final wardrobe = await availableClothes(tester);
    final shoes = await availableShoes(tester);
    final expected = candidatesForPart(
      target: lowerTarget,
      current: view,
      wardrobe: wardrobe,
      shoes: shoes,
    );
    expect(expected.length, greaterThanOrEqualTo(2));
    final cand = expected.first;

    await tester.longPress(find.byKey(Key('mannequin-part-${lowerTarget.id}')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('outfit-candidate-tray')), findsOneWidget);
    expect(find.text('替换下装：${lowerTarget.name}'), findsOneWidget);
    // 不是上身换装面板：没有两组、没有上身标题。
    expect(find.byKey(const Key('outfit-candidate-group-outer')), findsNothing);
    expect(find.byKey(const Key('outfit-candidate-group-inner')), findsNothing);
    expect(find.byKey(const Key('outfit-candidate-title')), findsNothing);
    for (final c in expected) {
      expect(find.byKey(Key('outfit-candidate-${c.part.id}')), findsOneWidget);
    }
    expect(find.byKey(Key('outfit-candidate-${lowerTarget.id}')), findsNothing);

    await dragCandidateToPart(
      tester,
      'outfit-candidate-${cand.part.id}',
      lowerTarget.id,
    );
    expect(find.byKey(const Key('outfit-candidate-tray')), findsNothing);
    await expectManualHint(tester);
    final items = await itemNamesBySlotLayer();
    expect(items['lower:0'], cand.part.name);
    final manual = await manualView(tester);
    expect(manual!.firstInSlot(OutfitPartSlot.lowerOuter)!.id, cand.part.id);
    expect(find.text(cand.part.name), findsOneWidget);

    await pumpHome(tester);
    await expectManualHint(tester);
    final afterRestart = await manualView(tester);
    expect(
      afterRestart!.firstInSlot(OutfitPartSlot.lowerOuter)!.id,
      cand.part.id,
    );
  });

  testWidgets('鞋保持 R17 单槽位备选：长按鞋 → 替换鞋，拖到鞋部位生效', (tester) async {
    await pumpHome(tester);
    final view = await currentView(tester);
    final shoeTarget = view.shoe!;
    final shoes = await availableShoes(tester);
    final expected = candidatesForPart(
      target: shoeTarget,
      current: view,
      wardrobe: await availableClothes(tester),
      shoes: shoes,
    );
    expect(expected, isNotEmpty);
    final cand = expected.first;
    expect(cand.part.slot, OutfitPartSlot.shoe);

    await tester.longPress(find.byKey(Key('mannequin-part-${shoeTarget.id}')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('outfit-candidate-tray')), findsOneWidget);
    expect(find.text('替换鞋：${shoeTarget.name}'), findsOneWidget);
    expect(find.byKey(const Key('outfit-candidate-group-outer')), findsNothing);
    expect(find.byKey(const Key('outfit-candidate-group-inner')), findsNothing);
    for (final c in expected) {
      expect(find.byKey(Key('outfit-candidate-${c.part.id}')), findsOneWidget);
    }
    expect(find.byKey(Key('outfit-candidate-${shoeTarget.id}')), findsNothing);

    await dragCandidateToPart(
      tester,
      'outfit-candidate-${cand.part.id}',
      shoeTarget.id,
    );
    expect(find.byKey(const Key('outfit-candidate-tray')), findsNothing);
    await expectManualHint(tester);
    final shoeRow = await db.select(db.outfitShoes).getSingle();
    expect(shoeRow.nameSnapshot, cand.part.name);
    final manual = await manualView(tester);
    expect(manual!.shoe!.id, cand.part.id);
    expect(find.text(cand.part.name), findsOneWidget);

    await pumpHome(tester);
    await expectManualHint(tester);
    final afterRestart = await manualView(tester);
    expect(afterRestart!.shoe!.id, cand.part.id);
  });

  testWidgets('帽子/配件保持 R17 单槽位备选：长按头部/围巾弹单槽位面板，无候选给空提示', (tester) async {
    await pumpHome(tester);
    final view = await currentView(tester);
    final headTarget = view.firstInSlot(OutfitPartSlot.head)!;
    final accessoryTarget = view.firstInSlot(OutfitPartSlot.accessory)!;

    // 头部：demo 衣柜没有帽子/墨镜可换 → 单槽位空提示，不是上身面板。
    await tester.longPress(find.byKey(Key('mannequin-part-${headTarget.id}')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('outfit-candidate-tray')), findsOneWidget);
    expect(
      find.text('替换${outfitPartSlotLabel(headTarget.slot)}：${headTarget.name}'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('outfit-candidates-empty')), findsOneWidget);
    expect(find.byKey(const Key('outfit-candidate-group-outer')), findsNothing);
    expect(find.byKey(const Key('outfit-candidate-group-inner')), findsNothing);
    await tester.tap(find.byKey(const Key('outfit-candidate-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('outfit-candidate-tray')), findsNothing);

    // 配件（围巾）：同样走单槽位面板。
    await tester.longPress(
      find.byKey(Key('mannequin-part-${accessoryTarget.id}')),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('outfit-candidate-tray')), findsOneWidget);
    expect(
      find.text(
        '替换${outfitPartSlotLabel(accessoryTarget.slot)}：${accessoryTarget.name}',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('outfit-candidates-empty')), findsOneWidget);
    expect(find.byKey(const Key('outfit-candidate-group-outer')), findsNothing);
    expect(find.byKey(const Key('outfit-candidate-group-inner')), findsNothing);
    await tester.tap(find.byKey(const Key('outfit-candidate-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('outfit-candidate-tray')), findsNothing);
  });

  group('只有外层的 UpperCandidateTray（组件级）', () {
    const shell2 = ClothingItem(
      id: 'out-shell-2',
      name: '备用防风壳',
      role: LayerRole.shell,
      warmth: 6,
      category: 'coat',
    );
    final wardrobe = [...demoWardrobe, shell2];
    final onlyOuter = OutfitView(
      parts: [
        outfitPartFromClothing(
          demoWardrobe.firstWhere((c) => c.id == 'out-down-s'),
          OutfitPartSlot.upperOuter,
        ),
        outfitPartFromClothing(
          demoWardrobe.firstWhere((c) => c.id == 'out-shell'),
          OutfitPartSlot.upperShell,
        ),
        outfitPartFromClothing(
          demoWardrobe.firstWhere((c) => c.id == 'bot-winter'),
          OutfitPartSlot.lowerOuter,
        ),
        outfitPartFromShoe(demoShoes.first),
      ],
      fitLabel: '刚刚好',
      windScale: 3,
      precipProb: 20,
      isPe: false,
      feels: -10,
      showFeels: false,
    );
    final outerGroups = upperLayerCandidates(
      current: onlyOuter,
      wardrobe: wardrobe,
      outer: true,
    );
    final innerGroups = upperLayerCandidates(
      current: onlyOuter,
      wardrobe: wardrobe,
      outer: false,
    );

    Future<void> pumpTray(
      WidgetTester tester, {
      required List<(String, String, String)> accepted,
    }) async {
      tester.view.physicalSize = const Size(600, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  SizedBox(
                    height: 300,
                    child: OutfitMannequin(
                      view: onlyOuter,
                      highlightPartId: 'out-down-s',
                      onCandidateAccepted: (target, candidate) => accepted.add((
                        target.id,
                        candidate.targetPartId,
                        candidate.part.id,
                      )),
                    ),
                  ),
                  UpperCandidateTray(
                    current: onlyOuter,
                    outerGroups: outerGroups,
                    innerGroups: innerGroups,
                    loading: false,
                    highlightPartId: 'out-down-s',
                    onClose: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> dragKey(WidgetTester tester, String key, Offset to) async {
      final from = tester.getCenter(find.byKey(Key(key)));
      final gesture = await tester.startGesture(from);
      await tester.pump(const Duration(milliseconds: 80));
      await gesture.moveTo(to);
      await tester.pump(const Duration(milliseconds: 120));
      await gesture.up();
      await tester.pumpAndSettle();
    }

    testWidgets('只有外层：内层组显示空提示、外层两槽位多件全列；外层候选拖到同层另一槽位替换候选所属槽位', (tester) async {
      expect(innerGroups, isEmpty);
      expect(outerGroups, hasLength(2));
      expect(outerGroups[0].target.slot, OutfitPartSlot.upperOuter);
      expect(outerGroups[1].target.slot, OutfitPartSlot.upperShell);
      expect(outerGroups[0].candidates.map((c) => c.part.id), [
        'out-light',
        'out-coat',
        'out-down-l',
      ]);
      expect(outerGroups[1].candidates.map((c) => c.part.id), ['out-shell-2']);

      final accepted = <(String, String, String)>[];
      await pumpTray(tester, accepted: accepted);

      expect(find.byKey(const Key('outfit-candidate-tray')), findsOneWidget);
      expect(
        find.byKey(const Key('outfit-candidate-group-outer')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('outfit-candidate-group-inner')),
        findsOneWidget,
      );
      // 内层组：无占用槽位 → 空提示，不列候选、不增删层。
      expect(
        find.byKey(const Key('outfit-candidates-empty-inner')),
        findsOneWidget,
      );
      expect(find.text('当前没有穿内层（不增删层）'), findsOneWidget);
      expect(
        find.byKey(const Key('outfit-candidates-empty-outer')),
        findsNothing,
      );

      expect(find.text('替换上身外层：小羽绒外套'), findsOneWidget);
      expect(find.text('替换上身外壳：冲锋衣'), findsOneWidget);
      for (final id in ['out-light', 'out-coat', 'out-down-l', 'out-shell-2']) {
        expect(find.byKey(Key('outfit-candidate-$id')), findsOneWidget);
      }
      expect(
        find.descendant(
          of: find.byKey(const Key('outfit-candidate-tray')),
          matching: find.byType(Draggable<OutfitCandidate>),
        ),
        findsNWidgets(4),
      );
      expect(find.byKey(const Key('mannequin-drop-highlight')), findsOneWidget);

      // 外层候选拖到外层区另一槽位（upperShell 目标）：接收，回调落点与候选所属槽位。
      await dragKey(
        tester,
        'outfit-candidate-out-light',
        tester.getCenter(find.byKey(const Key('mannequin-target-out-shell'))),
      );
      expect(accepted, [('out-shell', 'out-down-s', 'out-light')]);

      // 外层候选拖到非上身（下装）目标：不接收。
      await dragKey(
        tester,
        'outfit-candidate-out-light',
        tester.getCenter(find.byKey(const Key('mannequin-target-bot-winter'))),
      );
      expect(accepted, hasLength(1), reason: '非同层目标不接收外层候选');

      // 拖回同槽位（upperOuter 目标）也接收。
      await dragKey(
        tester,
        'outfit-candidate-out-light',
        tester.getCenter(find.byKey(const Key('mannequin-target-out-down-s'))),
      );
      expect(accepted, [
        ('out-shell', 'out-down-s', 'out-light'),
        ('out-down-s', 'out-down-s', 'out-light'),
      ]);

      // 外壳候选拖到外层区另一槽位（upperOuter 目标）：替换候选所属的 upperShell。
      await dragKey(
        tester,
        'outfit-candidate-out-shell-2',
        tester.getCenter(find.byKey(const Key('mannequin-target-out-down-s'))),
      );
      expect(accepted, [
        ('out-shell', 'out-down-s', 'out-light'),
        ('out-down-s', 'out-down-s', 'out-light'),
        ('out-down-s', 'out-shell', 'out-shell-2'),
      ]);
    });

    testWidgets('加载中显示进度、不显示两组；关闭按钮回调生效', (tester) async {
      tester.view.physicalSize = const Size(600, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var closed = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UpperCandidateTray(
              current: onlyOuter,
              outerGroups: const [],
              innerGroups: const [],
              loading: true,
              onClose: () => closed = true,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('outfit-candidate-tray')), findsOneWidget);
      expect(find.byKey(const Key('outfit-candidate-title')), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(
        find.byKey(const Key('outfit-candidate-group-outer')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('outfit-candidate-group-inner')),
        findsNothing,
      );

      await tester.tap(find.byKey(const Key('outfit-candidate-close')));
      await tester.pump();
      expect(closed, isTrue);
    });

    testWidgets('某槽位没有可换备选时给中文空提示（不混入别的槽位候选）', (tester) async {
      // 衣柜里没有第二件外壳：upperShell 槽位无可换，但 upperOuter 的候选照列。
      final outerNoShell = upperLayerCandidates(
        current: onlyOuter,
        wardrobe: demoWardrobe,
        outer: true,
      );
      expect(outerNoShell, hasLength(2));
      expect(outerNoShell[0].candidates, hasLength(3));
      expect(outerNoShell[1].target.slot, OutfitPartSlot.upperShell);
      expect(outerNoShell[1].candidates, isEmpty);

      tester.view.physicalSize = const Size(600, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UpperCandidateTray(
              current: onlyOuter,
              outerGroups: outerNoShell,
              innerGroups: innerGroups,
              loading: false,
              highlightPartId: 'out-shell',
              onClose: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('替换上身外层：小羽绒外套'), findsOneWidget);
      expect(find.text('替换上身外壳：冲锋衣'), findsOneWidget);
      expect(
        find.byKey(const Key('outfit-candidates-empty-upperShell')),
        findsOneWidget,
      );
      expect(find.text('没有可换的上身外壳备选（清洗中、晾晒中的不列出）'), findsOneWidget);
      expect(
        find.byKey(const Key('outfit-candidates-empty-inner')),
        findsOneWidget,
      );
      // 只有 upperOuter 的三件候选；没有外壳候选。
      expect(find.byType(Draggable<OutfitCandidate>), findsNWidgets(3));
      for (final id in ['out-light', 'out-coat', 'out-down-l']) {
        expect(find.byKey(Key('outfit-candidate-$id')), findsOneWidget);
      }
      expect(
        find.byKey(const Key('outfit-candidate-out-shell-2')),
        findsNothing,
      );
    });
  });
}
