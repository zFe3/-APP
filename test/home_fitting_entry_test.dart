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
import 'package:student_overview/domain/models.dart';
import 'package:student_overview/domain/outfit_service.dart';
import 'package:student_overview/domain/outfit_view.dart';
import 'package:student_overview/domain/weather_merger.dart';
import 'package:student_overview/features/fitting/fitting_room_page.dart';
import 'package:student_overview/features/home/home_page.dart';

/// R22 W1/W3：首页试衣间入口（穿搭卡「换装」按钮 + 长按模型部位带入定位）、
/// 旧 R18 面板退役、手动方案卡片「冷热结论 + 手动徽标」。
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

  WeatherLoadResult fakeWeather({double feels = -10, double temp = -8}) {
    final hours = [
      for (final h in [8, 12, 18])
        HourlyPoint(
          localTime: DateTime(2026, 12, 21, h),
          tempC: temp,
          feelsC: feels,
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
        feelsUsed: feels,
        feelsRef: feels,
        feelsQw: feels,
        sourceDelta: 0,
        tempDelta: 0,
        confidence: Confidence.high,
        mode: WeatherSourceMode.singleOpenMeteo,
        notes: const [],
      ),
      age: Duration.zero,
    );
  }

  Future<void> pumpHome(
    WidgetTester tester, {
    double feels = -10,
    double temp = -8,
  }) async {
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
          weatherProvider.overrideWith(
            (ref) async => fakeWeather(feels: feels, temp: temp),
          ),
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

  Future<void> dragItemToZone(
    WidgetTester tester,
    String itemId,
    String zone, {
    String group = 'upperOuter',
  }) async {
    if (find.byKey(Key('fitting-item-$itemId')).evaluate().isEmpty) {
      await openGroup(tester, group);
    }
    final from = tester.getCenter(find.byKey(Key('fitting-item-$itemId')));
    final to = tester.getCenter(find.byKey(Key('fitting-zone-$zone')));
    final gesture = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 650));
    await gesture.moveTo(to);
    await tester.pump(const Duration(milliseconds: 120));
    await gesture.up();
    await tester.pumpAndSettle();
  }

  Future<void> closeFitting(WidgetTester tester) async {
    // 非阻塞提示（kManualOutfitHint / 锁定提示）是底部悬浮 SnackBar，会短暂盖住
    // 底部「完成」按钮；等它自动收起再点，避免测试点空。
    if (find.byType(SnackBar).evaluate().isNotEmpty) {
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const Key('fitting-done-button')));
    await tester.pumpAndSettle();
    expect(find.byType(FittingRoomPage), findsNothing);
  }

  Finder badgeText(String badgeKey, String text) => find.descendant(
    of: find.byKey(Key(badgeKey)),
    matching: find.text(text),
  );

  testWidgets('穿搭卡「换装」按钮进入试衣间（不带定位）；完成返回；旧候选面板/旧入口不存在', (tester) async {
    await pumpHome(tester);
    expect(find.byKey(const Key('outfit-candidate-tray')), findsNothing);
    final fittingButton = find.byKey(const Key('outfit-fitting-button'));
    expect(fittingButton, findsOneWidget);
    expect(tester.widget<TextButton>(fittingButton).onPressed, isNotNull);
    expect(find.text('换装'), findsOneWidget);

    await tester.tap(fittingButton);
    await tester.pumpAndSettle();
    expect(find.byType(FittingRoomPage), findsOneWidget);
    expect(find.text('试衣间'), findsOneWidget);
    // 按钮进入不聚焦具体层。
    expect(find.byKey(const Key('fitting-focus-label')), findsNothing);
    // 旧面板 key 在首页与试衣间都不存在。
    expect(find.byKey(const Key('outfit-candidate-tray')), findsNothing);

    await closeFitting(tester);
    expect(find.byKey(const Key('outfit-manual-hint')), findsNothing);
    expect(
      (await OutfitRepository(db).today(outfitDateKey(now)))!.isManual,
      isFalse,
      reason: '未做任何变化不写手动',
    );
  });

  testWidgets('长按模型上身外层/内层：进入试衣间并带入定位「上身外层」「上身内层」', (tester) async {
    await pumpHome(tester);
    final view = OutfitView.fromRecommendation(await currentRec(tester));
    final outer = view.firstInSlot(OutfitPartSlot.upperOuter)!;
    final inner = view.firstInSlot(OutfitPartSlot.upperInner)!;

    await tester.longPress(find.byKey(Key('mannequin-part-${outer.id}')));
    await tester.pumpAndSettle();
    expect(find.byType(FittingRoomPage), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('fitting-focus-label'))).data,
      '定位：上身外层',
    );
    await closeFitting(tester);

    await tester.longPress(find.byKey(Key('mannequin-part-${inner.id}')));
    await tester.pumpAndSettle();
    expect(find.byType(FittingRoomPage), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('fitting-focus-label'))).data,
      '定位：上身内层',
    );
    await closeFitting(tester);
  });

  testWidgets('长按模型下装/鞋/头部/配件：进入试衣间并带入定位对应部位', (tester) async {
    await pumpHome(tester);
    final view = OutfitView.fromRecommendation(await currentRec(tester));
    final cases = <(OutfitPartSlot, String)>[
      (OutfitPartSlot.lowerOuter, '定位：下装'),
      (OutfitPartSlot.shoe, '定位：鞋'),
      (OutfitPartSlot.head, '定位：帽子/墨镜'),
      (OutfitPartSlot.accessory, '定位：配件'),
    ];
    for (final (slot, label) in cases) {
      final part = view.parts.firstWhere((p) => p.slot == slot);
      await tester.longPress(find.byKey(Key('mannequin-part-${part.id}')));
      await tester.pumpAndSettle();
      expect(find.byType(FittingRoomPage), findsOneWidget, reason: '$slot 应能进入试衣间');
      expect(
        tester.widget<Text>(find.byKey(const Key('fitting-focus-label'))).data,
        label,
      );
      await closeFitting(tester);
    }
  });

  testWidgets('锁定：换装按钮禁用、长按不开试衣间；解锁后按钮恢复可进试衣间', (tester) async {
    await pumpHome(tester);
    final view = OutfitView.fromRecommendation(await currentRec(tester));
    final outer = view.firstInSlot(OutfitPartSlot.upperOuter)!;

    await tester.tap(find.byKey(const Key('outfit-lock-button')));
    await tester.pumpAndSettle();
    final fittingButton = find.byKey(const Key('outfit-fitting-button'));
    expect(tester.widget<TextButton>(fittingButton).onPressed, isNull);
    await tester.longPress(find.byKey(Key('mannequin-part-${outer.id}')));
    await tester.pumpAndSettle();
    expect(find.byType(FittingRoomPage), findsNothing);
    expect(find.text('已锁定，解锁后才能换一套、反馈或换装'), findsOneWidget);

    await tester.tap(find.byKey(const Key('outfit-lock-button')));
    await tester.pumpAndSettle();
    expect(tester.widget<TextButton>(fittingButton).onPressed, isNotNull);
    await tester.tap(fittingButton);
    await tester.pumpAndSettle();
    expect(find.byType(FittingRoomPage), findsOneWidget);
    await closeFitting(tester);
  });

  testWidgets('暖天（20℃）试衣间拖厚羽绒服到上身：放行 + 越规则提示；回首页手动卡 =「可能偏热」+「手动」徽标 + 保暖值；重启仍在', (
    tester,
  ) async {
    await pumpHome(tester, feels: 20, temp: 22);
    final view = OutfitView.fromRecommendation(await currentRec(tester));
    expect(
      view.parts.map((p) => p.name),
      containsAll(<String>['薄长袖', '薄裤子']),
      reason: '20℃ 推荐套不含外套（探针夹具）',
    );
    final used = view.parts.map((p) => p.id).toSet();
    final down = (await availableClothes(tester)).firstWhere(
      (c) => c.name == '厚羽绒服' && !used.contains(c.id),
    );

    await tester.tap(find.byKey(const Key('outfit-fitting-button')));
    await tester.pumpAndSettle();
    await dragItemToZone(tester, down.id, 'upper');

    // 位置兼容 → 放行；按现有评估：rWear 0.48890... / rNeed 0.10625 → 上身偏厚 → 可能偏热。
    expect(
      find.descendant(
        of: find.byKey(const Key('fitting-summary')),
        matching: find.text('可能偏热'),
      ),
      findsOneWidget,
    );
    expect(find.text('保暖 0.49 / 需要 0.11 clo'), findsOneWidget);
    expect(find.text('上身偏厚，可以减一件'), findsOneWidget);
    expect(
      find.textContaining('20℃ 以上不用穿羽绒'),
      findsOneWidget,
      reason: '摘要条列出穿法/保暖越规则提示（非阻塞）',
    );
    expect(
      find.text(kManualOutfitHint),
      findsOneWidget,
      reason: '放行后给非阻塞提示（沿用 kManualOutfitHint 口径）',
    );
    final log = await OutfitRepository(db).today(outfitDateKey(now));
    expect(log!.isManual, isTrue);
    expect(log.rNeed, closeTo(0.10625, 1e-9));
    expect(log.rWear, closeTo(0.488908828125, 1e-9));

    await closeFitting(tester);
    // 手动卡：冷热结论 +「手动」徽标 + 非阻塞提示；不再显示固定「手动搭配」。
    expect(find.byKey(const Key('outfit-manual-hint')), findsOneWidget);
    expect(find.text(kManualOutfitHint), findsOneWidget);
    expect(badgeText('outfit-fit-badge', '可能偏热'), findsOneWidget);
    expect(badgeText('outfit-manual-badge', '手动'), findsOneWidget);
    expect(find.text('手动搭配'), findsNothing);
    expect(find.text('厚羽绒服'), findsOneWidget);
    final manual = await containerOf(tester).read(manualOutfitProvider.future);
    expect(manual, isNotNull);
    expect(manual!.fitLabel, '可能偏热');
    expect(manual.rNeed, closeTo(0.10625, 1e-9));
    expect(manual.rWear, closeTo(0.488908828125, 1e-9));

    // 重启（新 ProviderScope）：手动套经 manualView 重算，仍显示可能偏热 + 手动。
    await pumpHome(tester, feels: 20, temp: 22);
    expect(find.byKey(const Key('outfit-manual-hint')), findsOneWidget);
    expect(badgeText('outfit-fit-badge', '可能偏热'), findsOneWidget);
    expect(badgeText('outfit-manual-badge', '手动'), findsOneWidget);
    expect(find.text('厚羽绒服'), findsOneWidget);
    expect(find.text('手动搭配'), findsNothing);
  });

  testWidgets('手动套再次进试衣间：初始即当前手动套；右栏排除已穿、被换下件回列；摘要与首页一致', (
    tester,
  ) async {
    await pumpHome(tester);
    final firstView = OutfitView.fromRecommendation(await currentRec(tester));
    final wornDown = firstView.firstInSlot(OutfitPartSlot.upperOuter)!;
    expect(wornDown.name, '小羽绒外套');
    final used = firstView.parts.map((p) => p.id).toSet();
    final replacement = (await availableClothes(tester)).firstWhere(
      (c) => c.name == '薄外套' && !used.contains(c.id),
    );

    // 第一次：拖薄外套替换小羽绒外套 → 可能偏冷；回首页成手动套。
    await tester.tap(find.byKey(const Key('outfit-fitting-button')));
    await tester.pumpAndSettle();
    await dragItemToZone(tester, replacement.id, 'upper');
    await closeFitting(tester);
    expect(find.text('薄外套'), findsOneWidget);

    // 第二次：从手动套进试衣间。
    await tester.tap(find.byKey(const Key('outfit-fitting-button')));
    await tester.pumpAndSettle();
    expect(find.byType(FittingRoomPage), findsOneWidget);
    // 初始摘要 = 当前手动套的评估（-10℃ 薄外套版 = 上身偏薄 → 可能偏冷 / 0.50 vs 0.57）。
    expect(find.text('保暖 0.50 / 需要 0.57 clo'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('fitting-summary')),
        matching: find.text('可能偏冷'),
      ),
      findsOneWidget,
    );
    // 右栏：已穿的薄外套不在列；被换下的小羽绒外套回列可再穿。
    await openGroup(tester, 'upperOuter');
    expect(find.byKey(Key('fitting-item-${replacement.id}')), findsNothing);
    expect(find.byKey(Key('fitting-item-${wornDown.id}')), findsOneWidget);
    await closeFitting(tester);
    expect(
      (await OutfitRepository(db).today(outfitDateKey(now)))!.isManual,
      isTrue,
      reason: '只看不改不额外写库（仍是原来的手动行）',
    );
  });
}
