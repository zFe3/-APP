import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Feedback;

import 'package:student_overview/app/app_theme.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/datasources/weather/hourly_point.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/outfit_repository.dart';
import 'package:student_overview/data/repositories/wardrobe_repository.dart';
import 'package:student_overview/data/repositories/weather_repository.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/fitting.dart';
import 'package:student_overview/domain/models.dart';
import 'package:student_overview/domain/outfit_engine.dart';
import 'package:student_overview/domain/outfit_view.dart';
import 'package:student_overview/domain/weather_digest.dart';
import 'package:student_overview/domain/weather_merger.dart';
import 'package:student_overview/features/fitting/fitting_room_page.dart';

/// R28 阶段一：内置配件 `acc-*` 可拖穿脱。
///
/// 域部分直测纯函数；Widget 部分只用契约 Key/文案操作：
/// - 右栏子衣柜出现内置配件候选，可拖到空槽/已穿件行/模型；
/// - 中列内置 `acc-*` 已穿行可拖回右栏衣柜脱下（反馈「<名> → 脱下」）；
/// - 可选内置 `acc-cap`/`acc-sunglasses` 不参与保暖；
/// - 真实同品类存在时不出内置；真实配件旧行为不变；
/// - 锁定全部禁拖、拖到外部 no-op。
void main() {
  // ───────────────────────────── 域测试 ─────────────────────────────

  group('R28 阶段一 域：内置配件候选与可拖脱', () {
    FittingContext contextWithoutAccessories() =>
        FittingContext(wardrobe: demoWardrobe, shoes: demoShoes);

    ClothingItem realAccessory(
      String id,
      String name, {
      required String category,
      int warmth = 8,
    }) => ClothingItem(
      id: id,
      name: name,
      role: LayerRole.accessory,
      warmth: warmth,
      category: category,
    );

    List<String> idsOf(List<FittingItem> items) =>
        items.map((e) => e.id).toList();

    OutfitView viewOf(List<OutfitPartView> parts) => OutfitView(
      parts: parts,
      fitLabel: '',
      windScale: 3,
      precipProb: 20,
      hasWeather: true,
      isPe: false,
      peVenue: null,
      feels: -10,
      showFeels: false,
    );

    test('6 件内置配件按组列出：头部 3 件 / 配件 3 件；warmth、可选件与槽位正确', () {
      final ctx = contextWithoutAccessories();
      final head = fittingBuiltinAccessoryCandidates(
        group: FittingGroup.head,
        wornIds: const {},
        context: ctx,
      );
      final accessory = fittingBuiltinAccessoryCandidates(
        group: FittingGroup.accessory,
        wornIds: const {},
        context: ctx,
      );

      expect(idsOf(head), ['acc-beanie', 'acc-cap', 'acc-sunglasses']);
      expect(idsOf(accessory), ['acc-gloves', 'acc-scarf', 'acc-sleevelet']);
      for (final group in const [
        FittingGroup.upperInner,
        FittingGroup.upperOuter,
        FittingGroup.lower,
        FittingGroup.shoe,
      ]) {
        expect(
          fittingBuiltinAccessoryCandidates(
            group: group,
            wornIds: const {},
            context: ctx,
          ),
          isEmpty,
          reason: '${group.name} 组不应出现内置配件',
        );
      }

      final byId = {
        for (final i in [...head, ...accessory]) i.id: i,
      };
      expect(byId['acc-beanie']!.name, '棉帽');
      expect(byId['acc-beanie']!.warmth, 6);
      expect(byId['acc-beanie']!.group, FittingGroup.head);
      expect(byId['acc-beanie']!.accessoryKind, 'hat');
      expect(byId['acc-beanie']!.isOptionalAccessory, isFalse);
      expect(byId['acc-beanie']!.allowedSlots, [OutfitPartSlot.head]);
      expect(byId['acc-beanie']!.layerTag, '头部');
      expect(byId['acc-beanie']!.slotTag, '帽子/墨镜');

      expect(byId['acc-cap']!.name, '棒球帽');
      expect(byId['acc-cap']!.warmth, 1);
      expect(byId['acc-cap']!.group, FittingGroup.head);
      expect(byId['acc-cap']!.accessoryKind, 'hat');
      expect(byId['acc-cap']!.isOptionalAccessory, isTrue);
      expect(byId['acc-cap']!.clothing!.rOverride, 0);
      expect(byId['acc-cap']!.allowedSlots, [OutfitPartSlot.head]);

      expect(byId['acc-sunglasses']!.name, '墨镜');
      expect(byId['acc-sunglasses']!.warmth, 1);
      expect(byId['acc-sunglasses']!.group, FittingGroup.head);
      expect(byId['acc-sunglasses']!.accessoryKind, 'sunglasses');
      expect(byId['acc-sunglasses']!.isOptionalAccessory, isTrue);
      expect(byId['acc-sunglasses']!.clothing!.rOverride, 0);
      expect(byId['acc-sunglasses']!.allowedSlots, [OutfitPartSlot.head]);

      for (final id in const ['acc-gloves', 'acc-scarf', 'acc-sleevelet']) {
        final item = byId[id]!;
        expect(item.group, FittingGroup.accessory, reason: id);
        expect(item.allowedSlots, [OutfitPartSlot.accessory], reason: id);
        expect(item.layerTag, '配件', reason: id);
        expect(item.slotTag, '配件', reason: id);
        expect(item.isOptionalAccessory, isFalse, reason: id);
        expect(item.clothing!.rOverride, isNull, reason: id);
      }
      expect(byId['acc-gloves']!.warmth, 5);
      expect(byId['acc-scarf']!.warmth, 6);
      expect(byId['acc-sleevelet']!.warmth, 3);
      expect(byId['acc-scarf']!.accessoryKind, 'scarf');
      expect(byId['acc-gloves']!.accessoryKind, 'gloves');
      expect(byId['acc-sleevelet']!.accessoryKind, 'sleevelet');
    });

    test('同品类真实可穿件：参与保暖的真实件压制内置；rValue=0 真实可选件不压制', () {
      final realHat = realAccessory('c15', '毛线帽', category: 'hat');
      final ctxHatOnly = FittingContext(
        wardrobe: [...demoWardrobe, realHat],
        shoes: demoShoes,
      );
      final headHatOnly = fittingBuiltinAccessoryCandidates(
        group: FittingGroup.head,
        wornIds: const {},
        context: ctxHatOnly,
      );
      expect(idsOf(headHatOnly), [
        'acc-sunglasses',
      ], reason: '真实帽在柜里时，棉帽/棒球帽都不出；墨镜仍可出');
      expect(
        idsOf(
          fittingBuiltinAccessoryCandidates(
            group: FittingGroup.accessory,
            wornIds: const {},
            context: ctxHatOnly,
          ),
        ),
        ['acc-gloves', 'acc-scarf', 'acc-sleevelet'],
        reason: '真实帽不影响其它品类内置件',
      );

      final realScarf = realAccessory('c16', '羊绒围巾', category: 'scarf');
      final realGloves = realAccessory('c17', '皮手套', category: 'gloves');
      final realSunglasses = realAccessory('c18', '墨镜', category: 'sunglasses');
      final ctxAll = FittingContext(
        wardrobe: [
          ...demoWardrobe,
          realHat,
          realScarf,
          realGloves,
          realSunglasses,
        ],
        shoes: demoShoes,
      );
      expect(
        fittingBuiltinAccessoryCandidates(
          group: FittingGroup.head,
          wornIds: const {},
          context: ctxAll,
        ),
        isEmpty,
        reason: '真实帽 + 真实墨镜 → 头部内置件全压制',
      );
      expect(
        idsOf(
          fittingBuiltinAccessoryCandidates(
            group: FittingGroup.accessory,
            wornIds: const {},
            context: ctxAll,
          ),
        ),
        ['acc-sleevelet'],
        reason: '真实围巾/手套压制对应内置；袖套无真实件仍出',
      );

      final optionalHat = ClothingItem(
        id: 'c19',
        name: '装饰帽',
        role: LayerRole.accessory,
        warmth: 2,
        category: 'hat',
        rOverride: 0,
      );
      final optionalScarf = ClothingItem(
        id: 'c20',
        name: '装饰围巾',
        role: LayerRole.accessory,
        warmth: 2,
        category: 'scarf',
        rOverride: 0,
      );
      final optionalGloves = ClothingItem(
        id: 'c21',
        name: '装饰手套',
        role: LayerRole.accessory,
        warmth: 2,
        category: 'gloves',
        rOverride: 0,
      );
      final ctxOptional = FittingContext(
        wardrobe: [
          ...demoWardrobe,
          optionalHat,
          optionalScarf,
          optionalGloves,
        ],
        shoes: demoShoes,
      );
      expect(
        idsOf(
          fittingBuiltinAccessoryCandidates(
            group: FittingGroup.head,
            wornIds: const {},
            context: ctxOptional,
          ),
        ),
        ['acc-beanie', 'acc-cap', 'acc-sunglasses'],
        reason: '真实可选帽（rValue=0）不压制内置帽/墨镜',
      );
      expect(
        idsOf(
          fittingBuiltinAccessoryCandidates(
            group: FittingGroup.accessory,
            wornIds: const {},
            context: ctxOptional,
          ),
        ),
        ['acc-gloves', 'acc-scarf', 'acc-sleevelet'],
        reason: '真实可选围巾/手套（rValue=0）不压制对应内置件',
      );
    });

    test('已穿的内置件不列；未穿且无真实件时列出；脱下后回到候选', () {
      final ctx = contextWithoutAccessories();
      final headWorn = fittingBuiltinAccessoryCandidates(
        group: FittingGroup.head,
        wornIds: const {'acc-beanie'},
        context: ctx,
      );
      expect(idsOf(headWorn), ['acc-cap', 'acc-sunglasses']);

      final accWorn = fittingBuiltinAccessoryCandidates(
        group: FittingGroup.accessory,
        wornIds: const {'acc-scarf'},
        context: ctx,
      );
      expect(idsOf(accWorn), ['acc-gloves', 'acc-sleevelet']);

      // 模拟「已穿 → 脱下」：同一候选函数在 wornIds 去掉后恢复。
      expect(
        idsOf(
          fittingBuiltinAccessoryCandidates(
            group: FittingGroup.head,
            wornIds: const {},
            context: ctx,
          ),
        ),
        contains('acc-beanie'),
      );
      expect(
        idsOf(
          fittingBuiltinAccessoryCandidates(
            group: FittingGroup.accessory,
            wornIds: const {},
            context: ctx,
          ),
        ),
        contains('acc-scarf'),
      );
    });

    test(
      'fittingPartCanUnequip 真值表；旧 canRemove / removable / isRealId 语义不变',
      () {
        final realHat = realAccessory('c15', '毛线帽', category: 'hat');
        final ctx = FittingContext(
          wardrobe: [...demoWardrobe, realHat],
          shoes: demoShoes,
        );

        final garment = outfitPartFromClothing(
          demoWardrobe[1],
          OutfitPartSlot.upperInner,
        );
        final shoe = outfitPartFromShoe(demoShoes.first);
        final realHatPart = outfitPartFromClothing(
          realHat,
          OutfitPartSlot.head,
          accessory: true,
        );
        const builtInHead = OutfitPartView(
          id: 'acc-beanie',
          name: '棉帽',
          slot: OutfitPartSlot.head,
          category: 'hat',
          warmth: 6,
        );
        const builtInAcc = OutfitPartView(
          id: 'acc-scarf',
          name: '围巾',
          slot: OutfitPartSlot.accessory,
          category: 'scarf',
          warmth: 6,
        );
        const builtInWrongSlot = OutfitPartView(
          id: 'acc-beanie',
          name: '棉帽',
          slot: OutfitPartSlot.shoe,
          category: 'hat',
          warmth: 6,
        );
        const ghost = OutfitPartView(
          id: 'ghost',
          name: '幽灵配件',
          slot: OutfitPartSlot.accessory,
          category: 'other',
          warmth: 0,
        );

        // 旧语义：isRealId / fittingPartCanRemove / removable 只认真实件。
        expect(ctx.isRealId('acc-beanie'), isFalse);
        expect(ctx.isRealId('acc-scarf'), isFalse);
        expect(ctx.isRealId('c15'), isTrue);
        expect(fittingPartCanRemove(builtInHead, ctx), isFalse);
        expect(fittingPartCanRemove(builtInAcc, ctx), isFalse);
        expect(fittingPartCanRemove(realHatPart, ctx), isTrue);
        expect(fittingPartCanRemove(garment, ctx), isTrue);
        expect(fittingPartCanRemove(shoe, ctx), isTrue);
        expect(fittingPartCanRemove(ghost, ctx), isFalse);

        final view = viewOf([
          garment,
          realHatPart,
          shoe,
          builtInHead,
          builtInAcc,
        ]);
        final removable = fittingRemovableParts(view, ctx);
        expect(removable.map((p) => p.id), [
          demoWardrobe[1].id,
          'c15',
          demoShoes.first.id,
        ]);
        expect(removable.any((p) => p.id.startsWith('acc-')), isFalse);

        // 新语义：真实件 + 内置 acc-*（head/accessory 槽）可拖脱；其它仍不可。
        expect(fittingPartCanUnequip(garment, ctx), isTrue);
        expect(fittingPartCanUnequip(shoe, ctx), isTrue);
        expect(fittingPartCanUnequip(realHatPart, ctx), isTrue);
        expect(fittingPartCanUnequip(builtInHead, ctx), isTrue);
        expect(fittingPartCanUnequip(builtInAcc, ctx), isTrue);
        expect(fittingPartCanUnequip(builtInWrongSlot, ctx), isFalse);
        expect(fittingPartCanUnequip(ghost, ctx), isFalse);
      },
    );
  });

  // ───────────────────────────── Widget 测试 ─────────────────────────────

  group('R28 阶段一 Widget：内置配件可拖穿脱', () {
    late AppDatabase db;
    late DateTime now;
    late WardrobeRepository wardrobe;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      now = DateTime(2026, 12, 21, 20);
      wardrobe = WardrobeRepository(db, clock: () => now);
      for (final item in demoWardrobe) {
        await wardrobe.addClothing(item);
      }
      for (final shoe in demoShoes) {
        await wardrobe.addShoe(shoe);
      }
    });

    tearDown(() => db.close());

    // ───────────────────────────── fixtures ─────────────────────────────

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

    Future<List<ClothingItem>> clothes() async =>
        (await wardrobe.rows()).map(clothingToDomain).toList();

    Future<List<ShoeItem>> allShoes() async =>
        (await wardrobe.shoeRows()).map(shoeToDomain).toList();

    Future<ClothingItem> clothing(String name) async {
      final list = await clothes();
      return list.firstWhere((c) => c.name == name);
    }

    Future<ShoeItem> shoe(String name) async {
      final list = await allShoes();
      return list.firstWhere((s) => s.name == name);
    }

    Future<OutfitPartView> part(
      String name,
      OutfitPartSlot slot, {
      bool accessory = false,
    }) async => outfitPartFromClothing(
      await clothing(name),
      slot,
      accessory: accessory,
    );

    Future<OutfitPartView> shoePart(String name) async =>
        outfitPartFromShoe(await shoe(name));

    /// 追加真实衣柜配件（有 DB 行，可拖）；返回 `cN`。
    Future<String> addAccessory(
      String name, {
      required String category,
      int warmth = 8,
      String? color,
      double? rOverride,
    }) async {
      final id = await wardrobe.addClothing(
        ClothingItem(
          id: 'tmp',
          name: name,
          role: LayerRole.accessory,
          warmth: warmth,
          category: category,
          color: color,
          rOverride: rOverride,
        ),
      );
      return 'c$id';
    }

    /// 内置配件 → 可直接放进初始视图的 `OutfitPartView`（可选件带 isOptional）。
    OutfitPartView builtInPart(String id) {
      final base = OutfitEngine.accessoryPool.firstWhere((a) => a.id == id);
      final item = fittingBuiltinAccessoryItem(base);
      return outfitPartFromClothing(
        item.clothing!,
        item.allowedSlots.first,
        accessory: true,
        optional: item.isOptionalAccessory,
      );
    }

    OutfitView viewOf(List<OutfitPartView> parts) => OutfitView(
      parts: parts,
      fitLabel: '',
      windScale: 3,
      precipProb: 20,
      hasWeather: true,
      isPe: false,
      peVenue: null,
      feels: -10,
      showFeels: false,
    );

    Future<List<OutfitPartView>> fullParts() async => [
      await part('薄长袖', OutfitPartSlot.upperInner),
      await part('卫衣', OutfitPartSlot.upperMid),
      await part('厚羽绒服', OutfitPartSlot.upperOuter),
      await part('加绒冬裤', OutfitPartSlot.lowerOuter),
      await shoePart('棉靴'),
    ];

    Future<OutfitView> fullView() async => viewOf(await fullParts());

    Future<FittingEvaluation> evalOf(OutfitView view) async {
      final digest = WeatherDigest.from(fakeWeather().weather!);
      final input = fittingWeatherInput(
        commuteFeels: digest.commuteFeels,
        windScale: digest.windScale,
        precipProbPct: digest.precipProb,
        activity: Activity.lesson,
      );
      return evaluateFitting(
        view: view,
        context: FittingContext(
          wardrobe: await clothes(),
          shoes: await allShoes(),
        ),
        weather: input,
        rBias: 0,
      );
    }

    Future<void> pumpRoom(WidgetTester tester, OutfitView view) async {
      tester.view.physicalSize = const Size(393, 835);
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
          child: MaterialApp(
            theme: AppTheme.light(),
            home: FittingRoomPage(initialView: view),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    // ───────────────────────────── finders / helpers ─────────────────────────────

    Finder item(String id, {bool offstage = false}) =>
        find.byKey(Key('fitting-item-$id'), skipOffstage: !offstage);

    Finder worn(String id, {bool offstage = false}) =>
        find.byKey(Key('fitting-worn-$id'), skipOffstage: !offstage);

    Finder slotRow(OutfitPartSlot slot, {bool offstage = false}) =>
        find.byKey(Key('fitting-slot-${slot.name}'), skipOffstage: !offstage);

    Finder selected(String id) => find.byKey(Key('fitting-selected-$id'));

    Finder lifted(String id) => find.byKey(Key('fitting-lifted-$id'));

    Finder groupScrollable() => find
        .descendant(
          of: find.byKey(const Key('fitting-group-list')),
          matching: find.byType(Scrollable),
        )
        .first;

    Finder middleScrollable() => find
        .descendant(
          of: find.byKey(const Key('fitting-middle-list')),
          matching: find.byType(Scrollable),
        )
        .first;

    Future<void> longPressDrag(
      WidgetTester tester,
      Offset from,
      Offset to, {
      Future<void> Function()? whileDragging,
    }) async {
      final gesture = await tester.startGesture(from);
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pump();
      if (whileDragging != null) await whileDragging();
      await gesture.moveTo(to);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.up();
      await tester.pumpAndSettle();
    }

    Future<void> openGroup(WidgetTester tester, FittingGroup group) async {
      if (find
          .byKey(const Key('fitting-wardrobe-panel'))
          .evaluate()
          .isNotEmpty) {
        await tester.tap(find.byKey(const Key('fitting-wardrobe-back')));
        await tester.pumpAndSettle();
      }
      if (find
          .byKey(const Key('fitting-wardrobe-door'))
          .evaluate()
          .isNotEmpty) {
        await tester.tap(find.byKey(const Key('fitting-wardrobe-door')));
        await tester.pumpAndSettle();
      }
      final btn = find.byKey(Key('fitting-group-${group.name}'));
      if (btn.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          btn,
          60,
          scrollable: find
              .descendant(
                of: find.byKey(const Key('fitting-categories-list')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(btn);
      await tester.pumpAndSettle();
      await tester.tap(btn);
      await tester.pumpAndSettle();
    }

    Future<void> revealItem(WidgetTester tester, String id) async {
      final finder = item(id);
      if (finder.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          finder,
          80,
          scrollable: groupScrollable(),
        );
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
    }

    Future<void> revealWorn(WidgetTester tester, String id) async {
      final finder = worn(id);
      if (finder.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          finder,
          60,
          scrollable: middleScrollable(),
        );
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
    }

    Future<void> dragItemTo(
      WidgetTester tester,
      String itemId,
      Finder target, {
      Future<void> Function()? whileDragging,
    }) async {
      await revealItem(tester, itemId);
      final from = tester.getCenter(item(itemId));
      final to = tester.getCenter(target);
      await longPressDrag(tester, from, to, whileDragging: whileDragging);
    }

    Future<void> dragWornToWardrobe(
      WidgetTester tester,
      String partId, {
      Future<void> Function()? whileDragging,
    }) async {
      await revealWorn(tester, partId);
      final from = tester.getCenter(worn(partId));
      final to = tester.getCenter(find.byKey(const Key('fitting-wardrobe')));
      await longPressDrag(tester, from, to, whileDragging: whileDragging);
    }

    Future<void> tapWorn(WidgetTester tester, String id) async {
      await revealWorn(tester, id);
      await tester.tap(worn(id));
      await tester.pumpAndSettle();
    }

    void expectRightClosed() {
      expect(find.byKey(const Key('fitting-wardrobe-door')), findsOneWidget);
      expect(
        find.byKey(const Key('fitting-wardrobe-categories')),
        findsNothing,
      );
      expect(find.byKey(const Key('fitting-wardrobe-panel')), findsNothing);
    }

    void expectGroupOpen(WidgetTester tester, FittingGroup group) {
      expect(find.byKey(const Key('fitting-wardrobe-panel')), findsOneWidget);
      expect(
        find.byKey(const Key('fitting-wardrobe-categories')),
        findsNothing,
      );
      expect(find.byKey(const Key('fitting-wardrobe-door')), findsNothing);
      expect(
        tester.widget<Text>(find.byKey(const Key('fitting-group-title'))).data,
        fittingGroupLabel(group),
      );
    }

    Finder ruleKeys() => find.byWidgetPredicate((widget) {
      final key = widget.key;
      return key is ValueKey<String> && key.value.startsWith('fitting-rule-');
    });

    /// 摘要与 `evaluateFitting` 动态期望逐项对齐（结论/保暖行/建议/缺件/配件行/规则）。
    void expectSummary(WidgetTester tester, FittingEvaluation eval) {
      expect(find.byKey(const Key('fitting-conclusion')), findsOneWidget);
      expect(find.text(eval.conclusionLabel), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('fitting-warmth-line'))).data,
        eval.warmthLine,
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('fitting-suggestion'))).data,
        eval.suggestion,
      );
      if (eval.missing.isEmpty) {
        expect(find.byKey(const Key('fitting-missing')), findsNothing);
      } else {
        expect(
          tester.widget<Text>(find.byKey(const Key('fitting-missing'))).data,
          eval.missing.join('、'),
        );
      }
      for (final line in eval.accessoryLines) {
        expect(find.text(line), findsOneWidget, reason: '配件行应含「$line」');
      }
      expect(ruleKeys(), findsNWidgets(eval.ruleViolations.length));
    }

    Future<OutfitLog?> todayLog() => OutfitRepository(db).today('2026-12-21');

    Future<List<String>> itemNames() async =>
        (await db.select(db.outfitItems).get())
            .map((e) => e.nameSnapshot)
            .toList();

    Future<void> expectNoManualWrite() async {
      expect(await todayLog(), isNull, reason: '不应写手动方案');
      expect(await itemNames(), isEmpty);
      expect(await db.select(db.outfits).get(), isEmpty);
    }

    // ───────────────────────────── tests ─────────────────────────────

    testWidgets('右栏内置候选：头部/配件组按 6 件列出；可选卡「不参与保暖」，暖件显示保暖', (tester) async {
      final view = await fullView();
      await pumpRoom(tester, view);

      await openGroup(tester, FittingGroup.head);
      expectGroupOpen(tester, FittingGroup.head);
      expect(find.byKey(const Key('fitting-group-empty-head')), findsNothing);
      expect(find.byKey(const Key('fitting-group-list')), findsOneWidget);
      for (final id in const ['acc-beanie', 'acc-cap', 'acc-sunglasses']) {
        await revealItem(tester, id);
        expect(item(id), findsOneWidget, reason: '$id 应出现在头部组');
      }
      expect(find.byType(LongPressDraggable<FittingItem>), findsNWidgets(3));

      final beanieCard = item('acc-beanie');
      expect(
        find.descendant(of: beanieCard, matching: find.text('棉帽')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: beanieCard, matching: find.text('保暖 6')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: beanieCard, matching: find.text('头部 · 帽子/墨镜')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: beanieCard, matching: find.text('不参与保暖')),
        findsNothing,
      );

      final capCard = item('acc-cap');
      expect(
        find.descendant(of: capCard, matching: find.text('棒球帽')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: capCard, matching: find.text('不参与保暖')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: capCard, matching: find.textContaining('保暖 1')),
        findsNothing,
      );
      expect(
        find.descendant(of: capCard, matching: find.text('头部 · 帽子/墨镜')),
        findsOneWidget,
      );

      final sunglassesCard = item('acc-sunglasses');
      expect(
        find.descendant(of: sunglassesCard, matching: find.text('墨镜')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sunglassesCard, matching: find.text('不参与保暖')),
        findsOneWidget,
      );

      await openGroup(tester, FittingGroup.accessory);
      expectGroupOpen(tester, FittingGroup.accessory);
      expect(
        find.byKey(const Key('fitting-group-empty-accessory')),
        findsNothing,
      );
      for (final id in const ['acc-gloves', 'acc-scarf', 'acc-sleevelet']) {
        await revealItem(tester, id);
        expect(item(id), findsOneWidget, reason: '$id 应出现在配件组');
      }
      expect(find.byType(LongPressDraggable<FittingItem>), findsNWidgets(3));
      final scarfCard = item('acc-scarf');
      expect(
        find.descendant(of: scarfCard, matching: find.text('围巾')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: scarfCard, matching: find.text('保暖 6')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: scarfCard, matching: find.text('配件 · 配件')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: scarfCard, matching: find.text('不参与保暖')),
        findsNothing,
      );
      expect(
        find.descendant(of: item('acc-gloves'), matching: find.text('保暖 5')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: item('acc-sleevelet'), matching: find.text('保暖 3')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('真实同品类（参与保暖）压制内置；真实可选件不压制；真实配件拖穿/拖回旧行为不变', (
      tester,
    ) async {
      expect(await addAccessory('针织帽', category: 'hat', warmth: 8), 'c15');
      expect(await addAccessory('羊绒围巾', category: 'scarf', warmth: 6), 'c16');
      expect(
        await addAccessory('薄手套', category: 'gloves', warmth: 5, rOverride: 0),
        'c17',
      );
      final view = await fullView();
      await pumpRoom(tester, view);

      // 真实帽存在 → 头部组不出内置帽（棉帽/棒球帽）；无真实墨镜 → 墨镜仍出。
      await openGroup(tester, FittingGroup.head);
      expect(item('c15'), findsOneWidget);
      expect(item('acc-beanie'), findsNothing);
      expect(item('acc-cap', offstage: true), findsNothing);
      await revealItem(tester, 'acc-sunglasses');
      expect(item('acc-sunglasses'), findsOneWidget);

      // 配件组：真实围巾在列；围巾内置被压制，手套/袖套内置仍出。
      await openGroup(tester, FittingGroup.accessory);
      expect(item('c16'), findsOneWidget);
      await revealItem(tester, 'c17');
      expect(item('c17'), findsOneWidget, reason: '真实可选手套仍列右栏');
      expect(
        find.descendant(of: item('c17'), matching: find.text('不参与保暖')),
        findsOneWidget,
      );
      expect(item('acc-scarf', offstage: true), findsNothing);
      await revealItem(tester, 'acc-gloves');
      expect(
        item('acc-gloves'),
        findsOneWidget,
        reason: '真实同品类为 rValue=0 可选件时不压制内置手套',
      );
      await revealItem(tester, 'acc-sleevelet');
      expect(item('acc-sleevelet'), findsOneWidget);

      // 真实帽拖到空头部槽：穿上；摘要与 DB 正常（旧路径）。
      await openGroup(tester, FittingGroup.head);
      await dragItemTo(tester, 'c15', slotRow(OutfitPartSlot.head));
      expect(worn('c15'), findsOneWidget);
      expect(slotRow(OutfitPartSlot.head), findsNothing);
      expectRightClosed();
      final withHat = viewOf([
        ...await fullParts(),
        await part('针织帽', OutfitPartSlot.head, accessory: true),
      ]);
      expectSummary(tester, await evalOf(withHat));
      expect((await todayLog())!.isManual, isTrue);
      expect(await itemNames(), contains('针织帽'));

      // 真实围巾拖到空配件槽：与帽共存。
      await openGroup(tester, FittingGroup.accessory);
      await dragItemTo(tester, 'c16', slotRow(OutfitPartSlot.accessory));
      expect(worn('c15'), findsOneWidget);
      expect(worn('c16'), findsOneWidget);
      expect(slotRow(OutfitPartSlot.accessory), findsNothing);
      expectRightClosed();

      // 真实帽拖回右列衣柜：反馈仍是「放回衣柜」；脱下成功且 DB 更新。
      await dragWornToWardrobe(
        tester,
        'c15',
        whileDragging: () async {
          expect(
            find.byKey(const Key('fitting-wardrobe-drop-highlight')),
            findsOneWidget,
          );
          expect(find.text('针织帽 → 放回衣柜'), findsOneWidget);
        },
      );
      expect(worn('c15'), findsNothing);
      expect(worn('c16'), findsOneWidget);
      expect(slotRow(OutfitPartSlot.head), findsOneWidget);
      expect(await itemNames(), isNot(contains('针织帽')));
      expect(await itemNames(), contains('羊绒围巾'));
      final withoutHat = viewOf([
        ...await fullParts(),
        await part('羊绒围巾', OutfitPartSlot.accessory, accessory: true),
      ]);
      expectSummary(tester, await evalOf(withoutHat));
      expect(tester.takeException(), isNull);
    });

    testWidgets('右栏内置件可拖：空槽添加 → 已穿行同品类替换 → 不同品类共存 → 模型落点添加', (tester) async {
      final view = await fullView();
      await pumpRoom(tester, view);

      // 1) 内置棉帽 → 空头部槽：添加成功，落库 clothingId=null + 名称快照。
      await openGroup(tester, FittingGroup.head);
      await dragItemTo(tester, 'acc-beanie', slotRow(OutfitPartSlot.head));
      expect(worn('acc-beanie'), findsOneWidget);
      expect(slotRow(OutfitPartSlot.head), findsNothing);
      expectRightClosed();
      final rows1 = await db.select(db.outfitItems).get();
      final beanieRow = rows1.firstWhere((r) => r.nameSnapshot == '棉帽');
      expect(beanieRow.clothingId, isNull);
      expect(beanieRow.slot, ClothingSlot.accessory);
      expect((await todayLog())!.isManual, isTrue);
      final viewBeanie = viewOf([
        ...await fullParts(),
        builtInPart('acc-beanie'),
      ]);
      final evalBeanie = await evalOf(viewBeanie);
      expect(evalBeanie.accessoryLines, contains('头颈已保暖'));
      expectSummary(tester, evalBeanie);

      // 2) 已穿内置棉帽 + 右栏内置棒球帽 → 拖到已穿行：同品类替换（帽换帽）。
      await openGroup(tester, FittingGroup.head);
      expect(
        item('acc-beanie', offstage: true),
        findsNothing,
        reason: '已穿的内置件不出现在候选里',
      );
      expect(item('acc-cap'), findsOneWidget);
      await dragItemTo(tester, 'acc-cap', worn('acc-beanie'));
      expect(worn('acc-cap'), findsOneWidget);
      expect(worn('acc-beanie'), findsNothing);
      expectRightClosed();
      final names2 = await itemNames();
      expect(names2, contains('棒球帽'));
      expect(names2, isNot(contains('棉帽')));
      final viewCap = viewOf([...await fullParts(), builtInPart('acc-cap')]);
      final evalCap = await evalOf(viewCap);
      expect(
        evalCap.accessoryLines,
        isNot(contains('头颈已保暖')),
        reason: '棒球帽是可选项，不计入配件保暖',
      );
      expectSummary(tester, evalCap);

      // 3) 内置围巾（配件组）拖到已穿棒球帽行：不同品类共存（帽 + 围巾）。
      await openGroup(tester, FittingGroup.accessory);
      await dragItemTo(tester, 'acc-scarf', worn('acc-cap'));
      expect(worn('acc-cap'), findsOneWidget);
      expect(worn('acc-scarf'), findsOneWidget);
      expectRightClosed();
      final viewCapScarf = viewOf([
        ...await fullParts(),
        builtInPart('acc-cap'),
        builtInPart('acc-scarf'),
      ]);
      final evalCapScarf = await evalOf(viewCapScarf);
      expectSummary(tester, evalCapScarf);

      // 4) 内置墨镜（头部组）拖到模型头部落点：可选项，与棒球帽共存且不计暖。
      await openGroup(tester, FittingGroup.head);
      await dragItemTo(
        tester,
        'acc-sunglasses',
        find.byKey(const Key('fitting-zone-head')),
      );
      expect(worn('acc-cap'), findsOneWidget);
      expect(worn('acc-sunglasses'), findsOneWidget);
      expectRightClosed();
      final viewAll = viewOf([
        ...await fullParts(),
        builtInPart('acc-cap'),
        builtInPart('acc-scarf'),
        builtInPart('acc-sunglasses'),
      ]);
      expectSummary(tester, await evalOf(viewAll));
      expect(await itemNames(), containsAll(<String>['围巾', '棒球帽', '墨镜']));
      expect(tester.takeException(), isNull);
    });

    testWidgets('可选内置（墨镜/棒球帽）「不参与保暖」、不计 accessoryLines；重启 manualView 仍可还原', (
      tester,
    ) async {
      final view = await fullView();
      final eval0 = await evalOf(view);
      final beforeLines = List<String>.from(eval0.accessoryLines);
      await pumpRoom(tester, view);
      expectSummary(tester, eval0);

      await openGroup(tester, FittingGroup.head);
      expect(
        find.descendant(
          of: item('acc-sunglasses'),
          matching: find.text('不参与保暖'),
        ),
        findsOneWidget,
      );
      await dragItemTo(tester, 'acc-sunglasses', slotRow(OutfitPartSlot.head));
      expect(worn('acc-sunglasses'), findsOneWidget);
      expect(slotRow(OutfitPartSlot.head), findsNothing);
      expectRightClosed();

      // 可选墨镜不计保暖：摘要/配件行与初始完全一致（仍头颈偏薄、手偏冷）。
      expectSummary(tester, eval0);
      expect(eval0.accessoryLines, beforeLines);
      expect(find.text('头颈已保暖'), findsNothing);
      expect((await todayLog())!.isManual, isTrue);
      final rows = await db.select(db.outfitItems).get();
      final glassesRow = rows.firstWhere((r) => r.nameSnapshot == '墨镜');
      expect(glassesRow.clothingId, isNull);

      // 重启：manualView 按名称快照还原 acc-sunglasses，isOptional 保持 true。
      final restored = await OutfitRepository(db).manualView(now);
      expect(restored, isNotNull);
      final restoredGlasses = restored!.partById('acc-sunglasses');
      expect(restoredGlasses, isNotNull);
      expect(restoredGlasses!.isOptional, isTrue);
      expect(await evalOf(restored).then((e) => e.accessoryLines), beforeLines);

      await pumpRoom(tester, restored);
      expect(worn('acc-sunglasses'), findsOneWidget);
      expectSummary(tester, eval0);
      await openGroup(tester, FittingGroup.head);
      expect(item('acc-sunglasses', offstage: true), findsNothing);
      await revealItem(tester, 'acc-beanie');
      expect(item('acc-beanie'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('中列内置配件拖回衣柜脱下：反馈「<名> → 脱下」、摘要/DB/is_manual/重启还原、候选回列', (
      tester,
    ) async {
      final view = viewOf([...await fullParts(), builtInPart('acc-beanie')]);
      final eval0 = await evalOf(view);
      await pumpRoom(tester, view);
      expectSummary(tester, eval0);
      expect(worn('acc-beanie'), findsOneWidget);
      expect(eval0.accessoryLines, contains('头颈已保暖'));

      // 已穿的内置件不在候选里；未穿的同品类内置件（棒球帽）仍在。
      await openGroup(tester, FittingGroup.head);
      expect(item('acc-beanie', offstage: true), findsNothing);
      expect(item('acc-cap'), findsOneWidget);

      // 长按内置行拖向衣柜：高亮 + 反馈「棉帽 → 脱下」。
      await dragWornToWardrobe(
        tester,
        'acc-beanie',
        whileDragging: () async {
          expect(
            find.byKey(const Key('fitting-wardrobe-drop-highlight')),
            findsOneWidget,
          );
          expect(find.text('棉帽 → 脱下'), findsOneWidget);
          expect(find.text('棉帽 → 放回衣柜'), findsNothing);
        },
      );
      expect(worn('acc-beanie'), findsNothing);
      expect(slotRow(OutfitPartSlot.head), findsOneWidget);
      expect(find.byKey(const Key('fitting-empty-head')), findsOneWidget);
      final eval1 = await evalOf(await fullView());
      expect(eval1.accessoryLines, isNot(contains('头颈已保暖')));
      expectSummary(tester, eval1);
      expect((await todayLog())!.isManual, isTrue);
      expect(await itemNames(), isNot(contains('棉帽')));

      // 脱下后：manualView 无内置棉帽；再开头部组，棉帽回到候选列表。
      final restored = await OutfitRepository(db).manualView(now);
      expect(restored, isNotNull);
      expect(restored!.parts.any((p) => p.id == 'acc-beanie'), isFalse);
      await openGroup(tester, FittingGroup.head);
      await revealItem(tester, 'acc-beanie');
      expect(item('acc-beanie'), findsOneWidget);

      // 再重启：手动方案里没有内置棉帽，头部仍是空槽。
      await pumpRoom(tester, restored);
      expect(worn('acc-beanie'), findsNothing);
      expect(slotRow(OutfitPartSlot.head), findsOneWidget);
      expectSummary(tester, eval1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('空组提示：真实件与内置候选都空时才显示（配件组 3 件内置全穿）', (tester) async {
      final view = viewOf([
        ...await fullParts(),
        builtInPart('acc-gloves'),
        builtInPart('acc-scarf'),
        builtInPart('acc-sleevelet'),
      ]);
      await pumpRoom(tester, view);

      await openGroup(tester, FittingGroup.accessory);
      expectGroupOpen(tester, FittingGroup.accessory);
      expect(
        find.byKey(const Key('fitting-group-empty-accessory')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('fitting-group-list')), findsNothing);
      expect(
        tester
            .widget<Text>(
              find.byKey(const Key('fitting-group-empty-accessory')),
            )
            .data,
        '没有可穿的配件',
      );

      // 头部组仍有内置候选，不显示空提示。
      await openGroup(tester, FittingGroup.head);
      expectGroupOpen(tester, FittingGroup.head);
      expect(find.byKey(const Key('fitting-group-empty-head')), findsNothing);
      await revealItem(tester, 'acc-beanie');
      expect(item('acc-beanie'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('锁定：内置卡片/已穿内置行均不可拖；点选拎起与只读浏览照旧；不写库', (tester) async {
      final view = viewOf([
        ...await fullParts(),
        builtInPart('acc-beanie'),
        builtInPart('acc-scarf'),
      ]);
      await OutfitRepository(db).saveLock(day: now, view: view);
      await pumpRoom(tester, view);

      expect(find.byType(LongPressDraggable<FittingItem>), findsNothing);
      expect(find.byType(LongPressDraggable<OutfitPartView>), findsNothing);
      expect(find.byType(DragTarget<FittingItem>), findsNothing);
      expect(find.byType(DragTarget<OutfitPartView>), findsNothing);

      await openGroup(tester, FittingGroup.head);
      expectGroupOpen(tester, FittingGroup.head);
      await revealItem(tester, 'acc-cap');
      expect(item('acc-cap'), findsOneWidget, reason: '锁定仍可只读浏览内置候选');
      expect(find.byType(LongPressDraggable<FittingItem>), findsNothing);

      // 已穿内置行仍可点选/拎起；无任何拖拽。
      await tapWorn(tester, 'acc-beanie');
      expect(selected('acc-beanie'), findsOneWidget);
      expect(lifted('acc-beanie'), findsOneWidget);
      expect(find.byType(LongPressDraggable<OutfitPartView>), findsNothing);
      expect(find.byType(DragTarget<OutfitPartView>), findsNothing);
      expect(
        find.byKey(const Key('fitting-wardrobe-drop-highlight')),
        findsNothing,
      );
      expect(worn('acc-scarf'), findsOneWidget);
      expectSummary(tester, await evalOf(view));
      expect(await todayLog(), isNull);
      expect(await itemNames(), isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('拖到外部/摘要条 no-op：右栏内置卡片与中列内置行均不写库、不变化', (tester) async {
      final view = viewOf([...await fullParts(), builtInPart('acc-beanie')]);
      final eval0 = await evalOf(view);
      await pumpRoom(tester, view);
      expectSummary(tester, eval0);

      // 右栏内置卡片（棒球帽）→ 摘要条：不接收、不拒绝、不写库。
      await openGroup(tester, FittingGroup.head);
      final summary = find.byKey(const Key('fitting-summary'));
      await dragItemTo(tester, 'acc-cap', summary);
      expect(worn('acc-cap'), findsNothing);
      expect(
        item('acc-cap', offstage: true),
        findsOneWidget,
        reason: 'no-op 后卡片仍在原组',
      );
      expect(find.byKey(const Key('fitting-wardrobe-panel')), findsOneWidget);
      expectSummary(tester, eval0);
      await expectNoManualWrite();

      // 中列内置行（棉帽）→ 摘要条：不接收、仍穿着、无 drop 高亮、不写库。
      await revealWorn(tester, 'acc-beanie');
      await longPressDrag(
        tester,
        tester.getCenter(worn('acc-beanie')),
        tester.getCenter(summary),
        whileDragging: () async {
          expect(
            find.byKey(const Key('fitting-wardrobe-drop-highlight')),
            findsOneWidget,
          );
        },
      );
      expect(worn('acc-beanie'), findsOneWidget);
      expect(
        find.byKey(const Key('fitting-wardrobe-drop-highlight')),
        findsNothing,
      );
      expectSummary(tester, eval0);
      expect(await todayLog(), isNull);
      expect(await itemNames(), isEmpty);
      expect(tester.takeException(), isNull);
    });
  });
}
