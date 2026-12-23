import 'package:drift/drift.dart' show Value;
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
import 'package:student_overview/domain/laundry.dart';
import 'package:student_overview/domain/models.dart';
import 'package:student_overview/domain/outfit_service.dart';
import 'package:student_overview/domain/outfit_view.dart';
import 'package:student_overview/domain/weather_digest.dart';
import 'package:student_overview/domain/weather_merger.dart';
import 'package:student_overview/features/fitting/fitting_room_page.dart';

/// R22 试衣间（`FittingRoomPage`）页面级 widget 测试：双栏/拖放/拒绝/重算/持久化/
/// 锁定/高亮/定位/配件/小屏布局。直接 pump 页面，不经过 HomePage。
///
/// 数据夹具：DB 里放 `demoWardrobe` + `demoShoes`（与首页同一套），初始套由
/// `OutfitService().recommendAll` 按与首页同口径生成；另有按需追加的真实配件。
void main() {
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

  /// 追加一个真实衣柜配件（有 DB 行，可拖）；返回 DB 行 id 的领域 id（`cN`）。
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

  OutfitView viewOf(List<OutfitPartView> parts, {double feels = -10}) =>
      OutfitView(
        parts: parts,
        fitLabel: '',
        windScale: 3,
        precipProb: 20,
        hasWeather: true,
        isPe: false,
        peVenue: null,
        feels: feels,
        showFeels: false,
      );

  /// 与首页同口径的初始推荐套（`initialView` 的来源）。
  Future<OutfitView> recommendedView({
    double feels = -10,
    double temp = -8,
  }) async {
    final digest = WeatherDigest.from(
      fakeWeather(feels: feels, temp: temp).weather!,
    );
    final deck = OutfitService().recommendAll(
      digest: digest,
      wardrobe: await clothes(),
      shoes: await allShoes(),
      activity: Activity.lesson,
      peVenue: null,
      rBias: 0,
    );
    return OutfitView.fromRecommendation(deck.first);
  }

  Future<ProviderContainer> pumpRoom(
    WidgetTester tester, {
    required OutfitView view,
    Size size = const Size(393, 835),
    double feels = -10,
    double temp = -8,
    OutfitPartView? focusPart,
    OutfitPartSlot? focusSlot,
    bool noWeather = false,
    bool weatherThrows = false,
    OutfitRepository? outfitRepository,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          dbProvider.overrideWithValue(db),
          laundryClockProvider.overrideWithValue(() => now),
          weatherProvider.overrideWith((ref) async {
            if (weatherThrows) throw StateError('weather down');
            return noWeather ? null : fakeWeather(feels: feels, temp: temp);
          }),
          if (outfitRepository != null)
            outfitRepositoryProvider.overrideWithValue(outfitRepository),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: FittingRoomPage(
            initialView: view,
            focusPart: focusPart,
            focusSlot: focusSlot,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(
      tester.element(find.byType(FittingRoomPage)),
    );
  }

  // ───────────────────────────── finders / gestures ─────────────────────────────

  Finder scrollableOf() => find
      .descendant(
        of: find.byKey(const Key('fitting-wardrobe')),
        matching: find.byType(Scrollable),
      )
      .first;

  /// 右栏卡片（默认只找屏上可见的；`offstage: true` 时连缓存里的也找）。
  Finder item(String id, {bool offstage = false}) => find.byKey(
    Key('fitting-item-$id'),
    skipOffstage: !offstage,
  );

  /// 把右栏某张卡片滚到可见（分组/卡片在 ListView 缓存里但不在视口时）。
  Future<void> revealItem(WidgetTester tester, String id) async {
    final finder = item(id);
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        120,
        scrollable: scrollableOf(),
      );
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }

  Future<void> longPressDrag(
    WidgetTester tester,
    Offset from,
    Offset to, {
    Future<void> Function()? whileDragging,
  }) async {
    final gesture = await tester.startGesture(from);
    // LongPressDraggable 延迟 500ms 起拖；650ms 后已进入拖拽态。
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pump();
    if (whileDragging != null) await whileDragging();
    await gesture.moveTo(to);
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up();
    await tester.pumpAndSettle();
  }

  /// 右栏卡片 → 模型落点区（先滚到可见）。
  Future<void> dragItemToZone(
    WidgetTester tester,
    String itemId,
    String zoneKey, {
    Future<void> Function()? whileDragging,
  }) async {
    await revealItem(tester, itemId);
    final from = tester.getCenter(item(itemId));
    final to = tester.getCenter(find.byKey(Key(zoneKey)));
    await longPressDrag(tester, from, to, whileDragging: whileDragging);
  }

  /// 模型上的真实穿着件 → 右栏（任意区域）卸下。
  Future<void> dragWornToWardrobe(
    WidgetTester tester,
    String partId, {
    Future<void> Function()? whileDragging,
  }) async {
    final from = tester.getCenter(find.byKey(Key('fitting-worn-$partId')));
    final to = tester.getCenter(find.byKey(const Key('fitting-wardrobe')));
    await longPressDrag(tester, from, to, whileDragging: whileDragging);
  }

  List<String?> summaryTexts(WidgetTester tester) => tester
      .widgetList<Text>(
        find.descendant(
          of: find.byKey(const Key('fitting-summary')),
          matching: find.byType(Text),
        ),
      )
      .map((t) => t.data)
      .toList();

  Future<OutfitLog?> todayLog() => OutfitRepository(db).today('2026-12-21');

  Future<List<String>> itemNames() async =>
      (await db.select(db.outfitItems).get()).map((e) => e.nameSnapshot).toList();

  Future<List<String>> shoeNames() async =>
      (await db.select(db.outfitShoes).get()).map((e) => e.nameSnapshot).toList();

  // ───────────────────────────── 1. 布局 / 内容 / 初始摘要 ─────────────────────────────

  testWidgets('双栏与关键 key：左模型/5 落点/6 分组/卡片内容/层图例/空槽占位/摘要初始值', (
    tester,
  ) async {
    final view = await recommendedView();
    // 追加一件带颜色的外套（在初始套算好之后加，不影响初始套）：验证卡片色块+色名。
    final coloredId = await addAccessory(
      '藏青外套',
      category: 'coat',
      warmth: 6,
      color: '藏青',
    );
    // 上面 addAccessory 建的是 accessory 角色，这里改成真正的外套（直接入库）。
    expect(coloredId, 'c15');
    await (db.update(db.clothings)..where((t) => t.id.equals(15))).write(
      const ClothingsCompanion(layerRole: Value(LayerRole.outerLight)),
    );

    await pumpRoom(tester, view: view);
    expect(tester.takeException(), isNull);

    // 标题与五个落点 + 右栏 + 摘要 + 完成。
    expect(find.text('试衣间'), findsOneWidget);
    for (final zone in kFittingZoneOrder) {
      expect(find.byKey(Key('fitting-zone-${zone.name}')), findsOneWidget);
    }
    expect(find.byKey(const Key('fitting-wardrobe')), findsOneWidget);
    expect(find.byKey(const Key('fitting-summary')), findsOneWidget);
    expect(find.byKey(const Key('fitting-done-button')), findsOneWidget);
    expect(find.text('完成'), findsOneWidget);
    expect(find.byKey(const Key('fitting-focus-label')), findsNothing);
    expect(find.byKey(const Key('fitting-lock-hint')), findsNothing);

    // 6 个分组按固定顺序出现，标签取 fittingGroupLabel。
    final groupYs = <double>[];
    for (final group in kFittingGroupOrder) {
      final header = find.byKey(
        Key('fitting-group-${group.name}'),
        skipOffstage: false,
      );
      expect(header, findsOneWidget, reason: '分组 ${group.name} 应存在');
      expect(tester.widget<Text>(header).data, fittingGroupLabel(group));
      groupYs.add(tester.getTopLeft(header).dy);
    }
    for (var i = 0; i < groupYs.length - 1; i++) {
      expect(groupYs[i], lessThan(groupYs[i + 1]), reason: '分组顺序应为 kFittingGroupOrder');
    }

    // 空组提示：demo 衣柜没有真实头部/配件 → 两组显示空提示；有货的组不显示。
    expect(
      find.byKey(const Key('fitting-group-empty-head'), skipOffstage: false),
      findsOneWidget,
    );
    expect(
      find.byKey(
        const Key('fitting-group-empty-accessory'),
        skipOffstage: false,
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('fitting-group-empty-upperInner'), skipOffstage: false),
      findsNothing,
    );
    expect(
      find.byKey(const Key('fitting-group-empty-shoe'), skipOffstage: false),
      findsNothing,
    );

    // 右栏只列「可穿且未穿」的真实件：已穿的 c2/c4/c9/c14/s5 不列；内置 acc-* 不列。
    expect(item('c9', offstage: true), findsNothing, reason: '厚羽绒服已穿');
    expect(item('c2', offstage: true), findsNothing);
    expect(item('c14', offstage: true), findsNothing);
    expect(item('s5', offstage: true), findsNothing);
    expect(item('c1', offstage: true), findsOneWidget);
    expect(item('c8', offstage: true), findsOneWidget);
    expect(item('s1', offstage: true), findsOneWidget);
    expect(find.byKey(const Key('fitting-item-acc-beanie'), skipOffstage: false), findsNothing);
    expect(find.byKey(const Key('fitting-item-acc-scarf'), skipOffstage: false), findsNothing);

    // 模型上：真实 DB 件有 `fitting-worn-*`；内置 acc-* 只展示不可拖（无 key）。
    expect(find.byKey(const Key('fitting-worn-c2')), findsOneWidget);
    expect(find.byKey(const Key('fitting-worn-c4')), findsOneWidget);
    expect(find.byKey(const Key('fitting-worn-c9')), findsOneWidget);
    expect(find.byKey(const Key('fitting-worn-c14')), findsOneWidget);
    expect(find.byKey(const Key('fitting-worn-s5')), findsOneWidget);
    expect(find.byKey(const Key('fitting-worn-acc-beanie')), findsNothing);
    expect(find.byKey(const Key('fitting-worn-acc-scarf')), findsNothing);
    expect(find.byKey(const Key('fitting-worn-acc-gloves')), findsNothing);

    // 层图例（内层/外层/配件）与分层顺序。
    for (final (key, label) in const [
      ('fitting-legend-inner', '内层'),
      ('fitting-legend-outer', '外层'),
      ('fitting-legend-accessory', '配件'),
    ]) {
      expect(find.byKey(Key(key)), findsOneWidget);
      expect(
        find.descendant(of: find.byKey(Key(key)), matching: find.text(label)),
        findsOneWidget,
      );
    }
    final layerOrder = tester.widget<Text>(
      find.byKey(const Key('fitting-layer-order')),
    );
    expect(layerOrder.data, startsWith('分层：'));
    expect(layerOrder.data, contains('内层'));
    expect(layerOrder.data, contains('外层'));
    expect(layerOrder.data, contains('配件'));

    // 空槽虚线占位：外层壳与秋裤空着；内层/中层/外层/下装/鞋/头饰/配件都有件。
    expect(find.byKey(const Key('fitting-empty-upperShell')), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-lowerInner')), findsOneWidget);
    for (final slot in const [
      OutfitPartSlot.head,
      OutfitPartSlot.upperInner,
      OutfitPartSlot.upperMid,
      OutfitPartSlot.upperOuter,
      OutfitPartSlot.lowerOuter,
      OutfitPartSlot.accessory,
      OutfitPartSlot.shoe,
    ]) {
      expect(
        find.byKey(Key('fitting-empty-${slot.name}')),
        findsNothing,
        reason: '${slot.name} 有件时不应有空槽占位',
      );
    }

    // 摘要初始值（-10℃ 推荐套）：正好 + 保暖 0.66/0.63 + 配件已保暖；无缺件。
    expect(find.text('正好'), findsOneWidget);
    expect(find.text('保暖 0.66 / 需要 0.63 clo'), findsOneWidget);
    expect(find.text('刚刚好，按当前天气不用调整'), findsOneWidget);
    expect(find.text('头颈已保暖'), findsOneWidget);
    expect(find.text('手已保暖'), findsOneWidget);
    expect(find.byKey(const Key('fitting-missing')), findsNothing);
    expect(find.byKey(const Key('fitting-no-weather')), findsNothing);

    // 卡片内容：名称 / 保暖 N / 层·槽位标签（无颜色则省略色名）。
    await revealItem(tester, 'c8');
    final c8 = item('c8');
    expect(find.descendant(of: c8, matching: find.text('小羽绒外套')), findsOneWidget);
    expect(find.descendant(of: c8, matching: find.text('保暖 8')), findsOneWidget);
    expect(
      find.descendant(of: c8, matching: find.text('外层 · 上身外层')),
      findsOneWidget,
    );

    // 带颜色的卡片：色块（藏青 = #1B2A4A）+ 色名 + 保暖 + 标签。
    await revealItem(tester, 'c15');
    final colored = item('c15');
    expect(find.descendant(of: colored, matching: find.text('藏青外套')), findsOneWidget);
    expect(find.descendant(of: colored, matching: find.text('藏青')), findsOneWidget);
    expect(find.descendant(of: colored, matching: find.text('保暖 6')), findsOneWidget);
    expect(
      find.descendant(of: colored, matching: find.text('外层/中层 · 上身外层')),
      findsOneWidget,
    );
    final swatch = tester
        .widgetList<Container>(
          find.descendant(of: colored, matching: find.byType(Container)),
        )
        .any((c) {
          final d = c.decoration;
          return d is BoxDecoration && d.color == const Color(0xFF1B2A4A);
        });
    expect(swatch, isTrue, reason: '颜色应渲染色块');
    expect(tester.takeException(), isNull);
  });

  // ───────────────────────────── 2. 小屏 320×480 无 overflow ─────────────────────────────

  testWidgets('320×480：满套+定位/全空缺件/规则+缺件长摘要 均不 overflow，摘要可内滚且完成按钮可见', (
    tester,
  ) async {
    const small = Size(320, 480);

    // (a) 满套 + 顶部定位条（最高占用）。
    final full = await recommendedView();
    await pumpRoom(
      tester,
      view: full,
      size: small,
      focusSlot: OutfitPartSlot.upperOuter,
    );
    expect(tester.takeException(), isNull, reason: '320×480 满套+定位条不应 overflow');
    expect(find.byKey(const Key('fitting-done-button')), findsOneWidget);
    expect(
      tester.getCenter(find.byKey(const Key('fitting-done-button'))).dy,
      lessThan(480),
    );
    expect(
      tester.getRect(find.byKey(const Key('fitting-summary'))).bottom,
      lessThanOrEqualTo(480),
    );
    expect(find.byKey(const Key('fitting-focus-label')), findsOneWidget);
    expect(find.byKey(const Key('fitting-zone-upper')), findsOneWidget);
    expect(find.byKey(const Key('fitting-wardrobe')), findsOneWidget);

    // (b) 全空：9 个空槽占位 + 缺件/缺件建议长文案。
    await pumpRoom(tester, view: viewOf(const []), size: small);
    expect(tester.takeException(), isNull, reason: '320×480 全空不应 overflow');
    for (final slot in OutfitPartSlot.values) {
      expect(
        find.byKey(Key('fitting-empty-${slot.name}')),
        findsOneWidget,
        reason: '全空时 ${slot.name} 应有空槽占位',
      );
    }
    expect(find.text('缺上衣、缺下装、缺鞋'), findsOneWidget);
    expect(find.text('缺上衣、缺下装，先穿上再判断冷热'), findsOneWidget);
    expect(find.text('可能偏冷'), findsOneWidget);
    expect(
      tester.getCenter(find.byKey(const Key('fitting-done-button'))).dy,
      lessThan(480),
    );

    // (c) 规则 + 缺件 + 配件行 + 建议：摘要内容超出可滚区时内部滚动，不撑破页面。
    final shortCold = viewOf([
      await part('薄短袖', OutfitPartSlot.upperInner),
      await part('薄裤子', OutfitPartSlot.lowerOuter),
      await shoePart('帆布鞋'),
    ]);
    await pumpRoom(
      tester,
      view: shortCold,
      size: small,
      focusSlot: OutfitPartSlot.head,
    );
    expect(tester.takeException(), isNull, reason: '320×480 规则+缺件长摘要不应 overflow');
    expect(find.text('缺外层'), findsOneWidget);
    expect(find.text('14℃ 以下短袖太冷'), findsOneWidget);
    expect(find.text('头颈偏薄，建议戴帽子或围巾'), findsOneWidget);
    expect(find.text('手偏冷，建议戴手套'), findsOneWidget);
    expect(
      tester.getCenter(find.byKey(const Key('fitting-done-button'))).dy,
      lessThan(480),
    );
    final summaryScroll = find.descendant(
      of: find.byKey(const Key('fitting-summary-scroll')),
      matching: find.byType(Scrollable),
    );
    expect(summaryScroll, findsOneWidget);
    final before = tester
        .state<ScrollableState>(summaryScroll)
        .position
        .pixels;
    await tester.drag(
      find.byKey(const Key('fitting-summary-scroll')),
      const Offset(0, -60),
    );
    await tester.pumpAndSettle();
    final after = tester
        .state<ScrollableState>(summaryScroll)
        .position
        .pixels;
    expect(after, greaterThan(before), reason: '摘要文字过多时应能内部滚动');
    expect(tester.takeException(), isNull);
  });

  // ───────────────────────────── 3. 定位（focusSlot=upperOuter / focusPart） ─────────────────────────────

  testWidgets('定位上身外层：fitting-focus-label 为直接 Text、upper 区高亮、upperOuter 分组滚到可见', (
    tester,
  ) async {
    final view = await recommendedView();
    final outer = view.parts.firstWhere((p) => p.slot == OutfitPartSlot.upperOuter);

    await pumpRoom(
      tester,
      view: view,
      focusPart: outer,
      focusSlot: OutfitPartSlot.upperOuter,
    );
    expect(tester.takeException(), isNull);
    final label = tester.widget<Text>(
      find.byKey(const Key('fitting-focus-label')),
    );
    expect(label.data, '定位：上身外层');
    expect(find.byKey(const Key('fitting-focus-highlight')), findsOneWidget);
    expect(
      tester.getRect(find.byKey(const Key('fitting-focus-highlight'))),
      tester.getRect(find.byKey(const Key('fitting-zone-upper'))),
      reason: '焦点高亮用 Positioned.fill 覆盖落点区，几何与落点区一致',
    );
    final group = find.byKey(const Key('fitting-group-upperOuter'));
    expect(group, findsOneWidget, reason: '定位分组应滚到屏内');
    final gr = tester.getRect(group);
    final sr = tester.getRect(scrollableOf());
    expect(gr.top, greaterThanOrEqualTo(sr.top - 0.5));
    expect(gr.top, lessThan(sr.bottom));

    // 只传 focusPart（首页长按模型部位进入的另一种调用）：槽位从部件推导。
    await pumpRoom(tester, view: view, focusPart: outer);
    final label2 = tester.widget<Text>(
      find.byKey(const Key('fitting-focus-label')),
    );
    expect(label2.data, '定位：上身外层');
    expect(find.byKey(const Key('fitting-focus-highlight')), findsOneWidget);
    expect(
      tester.getRect(find.byKey(const Key('fitting-focus-highlight'))),
      tester.getRect(find.byKey(const Key('fitting-zone-upper'))),
    );
    expect(find.byKey(const Key('fitting-group-upperOuter')), findsOneWidget);
  });

  // ───────────────────────────── 4. 空槽 / 缺件 / 穿上第一件 ─────────────────────────────

  testWidgets('全空：9 个空槽占位 + 缺上衣/缺下装/缺鞋；拖薄长袖进 upper 后占位消失、摘要重算', (
    tester,
  ) async {
    await pumpRoom(tester, view: viewOf(const []));
    expect(tester.takeException(), isNull);

    for (final slot in OutfitPartSlot.values) {
      expect(find.byKey(Key('fitting-empty-${slot.name}')), findsOneWidget);
    }
    // 缺件摘要：缺上衣、缺下装、缺鞋；建议句按缺核心件给。
    expect(find.text('可能偏冷'), findsOneWidget);
    expect(find.text('缺上衣、缺下装、缺鞋'), findsOneWidget);
    expect(find.text('缺上衣、缺下装，先穿上再判断冷热'), findsOneWidget);
    expect(find.text('保暖 0.00 / 需要 0.63 clo'), findsOneWidget);
    expect(find.text('头颈偏薄，建议戴帽子或围巾'), findsOneWidget);
    expect(find.text('手偏冷，建议戴手套'), findsOneWidget);
    // 全空时大于 0 的缺件来自三区：缺上衣（无上身）、缺下装、缺鞋。
    expect(find.byKey(const Key('fitting-missing')), findsOneWidget);

    // 拖薄长袖（c2）到上身：落在空的内层槽 → 穿上。
    await dragItemToZone(tester, 'c2', 'fitting-zone-upper');
    expect(find.byKey(const Key('fitting-worn-c2')), findsOneWidget);
    expect(item('c2', offstage: true), findsNothing);
    expect(find.byKey(const Key('fitting-empty-upperInner')), findsNothing);
    expect(find.byKey(const Key('fitting-empty-upperMid')), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-upperOuter')), findsOneWidget);

    // 摘要即时重算：还有缺下装/缺鞋；缺外层（上身有内层但缺外层且不够暖）。
    expect(find.text('缺外层、缺下装、缺鞋'), findsOneWidget);
    expect(find.text('缺下装，先穿上再判断冷热'), findsOneWidget);
    expect(find.text('保暖 0.15 / 需要 0.63 clo'), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-upperInner')), findsNothing);

    // 写库：手动方案 + 明细含新穿的薄长袖。
    final log = await todayLog();
    expect(log, isNotNull);
    expect(log!.isManual, isTrue);
    expect(await itemNames(), contains('薄长袖'));
    expect(tester.takeException(), isNull);
  });

  // ───────────────────────────── 5. 上衣穿 / 中层叠穿 ─────────────────────────────

  testWidgets('上衣穿/换：拖薄长袖进内层；再拖卫衣到 upper 落中层；摘要/模型/DB 即时刷新', (
    tester,
  ) async {
    final initial = viewOf([
      await part('加绒冬裤', OutfitPartSlot.lowerOuter),
      await shoePart('棉靴'),
    ]);
    await pumpRoom(tester, view: initial);
    // 只缺上衣 → 缺上衣。
    expect(find.text('缺上衣'), findsOneWidget);
    expect(find.text('缺上衣，先穿上再判断冷热'), findsOneWidget);

    // 第一件：薄长袖（长袖 base，内层空）→ 内层。
    await dragItemToZone(tester, 'c2', 'fitting-zone-upper');
    expect(find.byKey(const Key('fitting-worn-c2')), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-upperInner')), findsNothing);
    expect(find.byKey(const Key('fitting-empty-upperMid')), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-upperOuter')), findsOneWidget);
    final afterFirst = summaryTexts(tester);
    expect(afterFirst, contains('可能偏冷'));
    expect(afterFirst, contains('缺外层'));
    expect(afterFirst, contains('上身偏薄，建议加一件'));
    final firstWarmth = afterFirst.firstWhere(
      (t) => t != null && t.startsWith('保暖 ') && t.contains('clo'),
    );
    expect(firstWarmth, '保暖 0.15 / 需要 0.63 clo');
    expect(await itemNames(), contains('薄长袖'));
    expect((await todayLog())!.isManual, isTrue);

    // 第二件：卫衣（长袖 base）→ 内层已占、中层空 → 中层（不替换内层）。
    await dragItemToZone(tester, 'c4', 'fitting-zone-upper');
    expect(find.byKey(const Key('fitting-worn-c2')), findsOneWidget);
    expect(find.byKey(const Key('fitting-worn-c4')), findsOneWidget);
    expect(item('c4', offstage: true), findsNothing);
    expect(find.byKey(const Key('fitting-empty-upperMid')), findsNothing);
    expect(find.byKey(const Key('fitting-empty-upperOuter')), findsOneWidget);
    final afterSecond = summaryTexts(tester);
    final secondWarmth = afterSecond.firstWhere(
      (t) => t != null && t.startsWith('保暖 ') && t.contains('clo'),
    );
    expect(secondWarmth, isNot(firstWarmth), reason: '中层叠穿后保暖值应上升');
    expect(afterSecond, contains('可能偏冷'));
    expect(afterSecond, contains('缺外层'));
    final layerOrder = tester
        .widget<Text>(find.byKey(const Key('fitting-layer-order')))
        .data!;
    expect(layerOrder, contains('内层'));
    expect(layerOrder, contains('中层'));
    // 两件都在手动方案明细里；内层仍是薄长袖、中层是卫衣。
    final names = await itemNames();
    expect(names, containsAll(<String>['薄长袖', '卫衣']));
    final log = await todayLog();
    expect(log!.isManual, isTrue);
    final rows = await db.select(db.outfitItems).get();
    final c2Row = rows.firstWhere((r) => r.nameSnapshot == '薄长袖');
    final c4Row = rows.firstWhere((r) => r.nameSnapshot == '卫衣');
    expect(c2Row.slot, ClothingSlot.upper);
    expect(c2Row.layer, 0);
    expect(c4Row.slot, ClothingSlot.upper);
    expect(c4Row.layer, 1);
    expect(tester.takeException(), isNull);
  });

  // ───────────────────────────── 6. 下装 / 鞋 / 头饰 / 配件落点 ─────────────────────────────

  testWidgets('下半身与配件落点：拖裤子→lower、鞋→feet、真实帽→head、围巾→accessory', (
    tester,
  ) async {
    final hatId = await addAccessory('针织帽', category: 'hat', warmth: 8);
    final scarfId = await addAccessory('羊绒围巾', category: 'scarf', warmth: 6);
    expect(hatId, 'c15');
    expect(scarfId, 'c16');

    final initial = viewOf([
      await part('薄长袖', OutfitPartSlot.upperInner),
      await part('卫衣', OutfitPartSlot.upperMid),
      await part('厚羽绒服', OutfitPartSlot.upperOuter),
    ]);
    await pumpRoom(tester, view: initial);
    expect(find.text('缺下装、缺鞋'), findsOneWidget);
    expect(find.text('缺下装，先穿上再判断冷热'), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-lowerOuter')), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-shoe')), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-head')), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-accessory')), findsOneWidget);

    // 下装。
    await dragItemToZone(tester, 'c14', 'fitting-zone-lower');
    expect(find.byKey(const Key('fitting-worn-c14')), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-lowerOuter')), findsNothing);
    expect(find.byKey(const Key('fitting-empty-lowerInner')), findsOneWidget);

    // 鞋。
    await dragItemToZone(tester, 's5', 'fitting-zone-feet');
    expect(find.byKey(const Key('fitting-worn-s5')), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-shoe')), findsNothing);
    expect(await shoeNames(), contains('棉靴'));

    // 真实帽 → 头部区；锁进 head 槽。
    await dragItemToZone(tester, 'c15', 'fitting-zone-head');
    expect(find.byKey(const Key('fitting-worn-c15')), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-head')), findsNothing);
    expect(find.text('头颈已保暖'), findsOneWidget);
    expect(find.text('手偏冷，建议戴手套'), findsOneWidget);

    // 真实围巾 → 配件区（整张画布兜底）；落 accessory 槽，与帽共存。
    await dragItemToZone(tester, 'c16', 'fitting-zone-accessory');
    expect(find.byKey(const Key('fitting-worn-c16')), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-accessory')), findsNothing);

    // 全部穿齐：缺件消失、正好、配件行更新（有帽+围巾 → 头颈已保暖；无手套 → 手偏冷）。
    expect(find.byKey(const Key('fitting-missing')), findsNothing);
    expect(find.text('正好'), findsOneWidget);
    expect(find.text('保暖 0.66 / 需要 0.63 clo'), findsOneWidget);
    expect(find.text('头颈已保暖'), findsOneWidget);
    expect(find.text('手偏冷，建议戴手套'), findsOneWidget);
    expect(summaryTexts(tester), isNot(contains('缺下装')));
    final names = await itemNames();
    expect(names, containsAll(<String>['加绒冬裤', '针织帽', '羊绒围巾']));
    expect((await todayLog())!.isManual, isTrue);
    expect(tester.takeException(), isNull);
  });

  // ───────────────────────────── 7. 同槽替换 + 越规则提示（零下薄外套） ─────────────────────────────

  testWidgets('同槽替换：薄外套换下厚羽绒服（外层换外层）；c9 回右栏；规则提示放行 + kManualOutfitHint', (
    tester,
  ) async {
    final view = await recommendedView();
    await pumpRoom(tester, view: view);
    expect(item('c9', offstage: true), findsNothing);
    expect(find.byKey(const Key('fitting-worn-c9')), findsOneWidget);

    await dragItemToZone(tester, 'c5', 'fitting-zone-upper');

    // 外层换外层：c5 上身，c9 被换下回右栏。
    expect(find.byKey(const Key('fitting-worn-c5')), findsOneWidget);
    expect(find.byKey(const Key('fitting-worn-c9')), findsNothing);
    expect(item('c5', offstage: true), findsNothing);
    expect(item('c9', offstage: true), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-upperOuter')), findsNothing);

    // 位置兼容但越规则（零下薄外套）→ 放行 + 摘要列提示 + SnackBar kManualOutfitHint。
    expect(find.text('可能偏冷'), findsOneWidget);
    expect(find.text('保暖 0.50 / 需要 0.63 clo'), findsOneWidget);
    expect(find.text('上身偏薄，建议加一件'), findsOneWidget);
    expect(find.text('零下薄外套挡不住风'), findsOneWidget);
    expect(find.text(kManualOutfitHint), findsOneWidget);

    final log = await todayLog();
    expect(log!.isManual, isTrue);
    final names = await itemNames();
    expect(names, contains('薄外套'));
    expect(names, isNot(contains('厚羽绒服')));
    expect(tester.takeException(), isNull);
  });

  // ───────────────────────────── 8. 不兼容拒绝 ─────────────────────────────

  testWidgets('不兼容落点：外套拖到 feet、鞋拖到 upper → 拒绝 SnackBar，DB/模型/摘要不变', (
    tester,
  ) async {
    final view = await recommendedView();
    await pumpRoom(tester, view: view);
    final before = summaryTexts(tester);
    expect(find.text('正好'), findsOneWidget);

    // 外套 → 脚：位置不兼容。
    await dragItemToZone(tester, 'c5', 'fitting-zone-feet');
    expect(find.text('这件外套不能放到脚'), findsOneWidget);
    expect(await todayLog(), isNull, reason: '拒绝不写手动方案');
    expect(find.byKey(const Key('fitting-worn-c9')), findsOneWidget);
    expect(find.byKey(const Key('fitting-worn-c5')), findsNothing);
    expect(item('c5', offstage: true), findsOneWidget);
    expect(summaryTexts(tester), before);
    expect(find.byKey(const Key('fitting-highlight-feet')), findsNothing);

    // 鞋 → 上身：位置不兼容。
    await dragItemToZone(tester, 's1', 'fitting-zone-upper');
    expect(find.text('这双鞋不能放到上身'), findsOneWidget);
    expect(await todayLog(), isNull, reason: '拒绝不写手动方案');
    expect(find.byKey(const Key('fitting-worn-c9')), findsOneWidget);
    expect(item('s1', offstage: true), findsOneWidget);
    expect(summaryTexts(tester), before);
    expect(await itemNames(), isEmpty);
    expect(tester.takeException(), isNull);
  });

  // ───────────────────────────── 9. 越规则：短袖 + 厚羽绒 ─────────────────────────────

  testWidgets('越规则放行：短袖内层 + 拖厚羽绒到 upper → 成功、摘要列穿法提示、SnackBar', (
    tester,
  ) async {
    final initial = viewOf([
      await part('薄短袖', OutfitPartSlot.upperInner),
      await part('加绒冬裤', OutfitPartSlot.lowerOuter),
      await shoePart('棉靴'),
    ]);
    await pumpRoom(tester, view: initial);
    expect(find.text('保暖 0.09 / 需要 0.63 clo'), findsOneWidget);
    expect(find.text('缺外层'), findsOneWidget);
    expect(find.text('14℃ 以下短袖太冷'), findsOneWidget);
    // 初始加载只展示，不弹提示。
    expect(find.text(kManualOutfitHint), findsNothing);

    await dragItemToZone(tester, 'c9', 'fitting-zone-upper');

    // 放行：厚羽绒穿到外层（空槽）。
    expect(find.byKey(const Key('fitting-worn-c9')), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-upperOuter')), findsNothing);
    expect(item('c9', offstage: true), findsNothing);

    // 摘要：可能偏冷 + 新的保暖值 + 两条规则提示；SnackBar 给 kManualOutfitHint。
    expect(find.text('可能偏冷'), findsOneWidget);
    expect(find.text('保暖 0.42 / 需要 0.63 clo'), findsOneWidget);
    expect(find.text('上身偏薄，建议加一件'), findsOneWidget);
    expect(find.text('短袖配羽绒，胳膊会冻着'), findsOneWidget);
    expect(find.text('14℃ 以下短袖太冷'), findsOneWidget);
    expect(find.byKey(const Key('fitting-missing')), findsNothing);
    expect(find.text(kManualOutfitHint), findsOneWidget);

    // 仍然成功落库（放行不拦）。
    final log = await todayLog();
    expect(log!.isManual, isTrue);
    expect(await itemNames(), contains('厚羽绒服'));
    expect(tester.takeException(), isNull);
  });

  // ───────────────────────────── 10. 摘要三档（偏冷/正好/可能偏热） ─────────────────────────────

  testWidgets('摘要三档：-10 少穿→可能偏冷；推荐套→正好；20℃ 加厚羽绒→可能偏热（含建议/规则/保暖行）', (
    tester,
  ) async {
    // (a) 偏冷：-10℃ 只穿短袖 + 薄裤。
    final cold = viewOf([
      await part('薄短袖', OutfitPartSlot.upperInner),
      await part('薄裤子', OutfitPartSlot.lowerOuter),
      await shoePart('帆布鞋'),
    ]);
    await pumpRoom(tester, view: cold);
    expect(find.text('可能偏冷'), findsOneWidget);
    expect(find.text('缺外层'), findsOneWidget);
    expect(find.text('上身偏薄，建议加一件'), findsOneWidget);
    expect(find.text('保暖 0.09 / 需要 0.63 clo'), findsOneWidget);
    expect(find.text('14℃ 以下短袖太冷'), findsOneWidget);

    // (b) 正好：-10℃ 推荐套。
    final right = await recommendedView();
    await pumpRoom(tester, view: right);
    expect(find.text('正好'), findsOneWidget);
    expect(find.text('可能偏冷'), findsNothing);
    expect(find.text('可能偏热'), findsNothing);
    expect(find.text('保暖 0.66 / 需要 0.63 clo'), findsOneWidget);
    expect(find.text('刚刚好，按当前天气不用调整'), findsOneWidget);

    // (c) 可能偏热：20℃ 推荐套（秋衣+牛仔裤+棒球帽/墨镜+帆布鞋），再拖厚羽绒到 upper。
    final warm = await recommendedView(feels: 20, temp: 22);
    await pumpRoom(tester, view: warm, feels: 20, temp: 22);
    expect(find.text('正好'), findsOneWidget);
    expect(find.text('保暖 0.19 / 需要 0.17 clo'), findsOneWidget);

    await dragItemToZone(tester, 'c9', 'fitting-zone-upper');
    expect(find.text('可能偏热'), findsOneWidget);
    expect(find.text('保暖 0.52 / 需要 0.17 clo'), findsOneWidget);
    expect(find.text('上身偏厚，可以减一件'), findsOneWidget);
    expect(find.textContaining('20℃ 以上不用穿羽绒'), findsOneWidget);
    // 越规则仍放行 + 提示。
    expect(find.text(kManualOutfitHint), findsOneWidget);
    expect(find.byKey(const Key('fitting-worn-c9')), findsOneWidget);
    final log = await todayLog();
    expect(log!.isManual, isTrue);
    expect(log.rWear, closeTo(0.520980703125, 1e-9));
    expect(log.rNeed, closeTo(0.16625, 1e-9));
    expect(await itemNames(), contains('厚羽绒服'));
    expect(tester.takeException(), isNull);
  });

  // ───────────────────────────── 11. 左→右卸下 + 再穿回 ─────────────────────────────

  testWidgets('左→右卸下：拖厚羽绒回右栏 → 空槽占位/卡片回列表/摘要变冷/DB 更新；再拖回空槽可穿回', (
    tester,
  ) async {
    final view = await recommendedView();
    await pumpRoom(tester, view: view);

    await dragWornToWardrobe(
      tester,
      'c9',
      whileDragging: () async {
        expect(
          find.byKey(const Key('fitting-wardrobe-drop-highlight')),
          findsOneWidget,
          reason: '拖模型件时右栏应出现 drop 高亮',
        );
        expect(
          tester.getRect(find.byKey(const Key('fitting-wardrobe-drop-highlight'))),
          tester.getRect(find.byKey(const Key('fitting-wardrobe'))),
          reason: '高亮覆盖整栏，几何与右栏一致',
        );
      },
    );

    // 卸下：外层空 → 空槽占位 + 卡片回右栏 + 占位/摘要/DB 更新。
    expect(find.byKey(const Key('fitting-wardrobe-drop-highlight')), findsNothing);
    expect(find.byKey(const Key('fitting-worn-c9')), findsNothing);
    expect(find.byKey(const Key('fitting-empty-upperOuter')), findsOneWidget);
    expect(item('c9', offstage: true), findsOneWidget);
    expect(find.text('可能偏冷'), findsOneWidget);
    expect(find.text('保暖 0.33 / 需要 0.63 clo'), findsOneWidget);
    expect(find.text('缺外层'), findsOneWidget);
    expect(find.text('上身偏薄，建议加一件'), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-upperOuter')), findsOneWidget);
    var names = await itemNames();
    expect(names, isNot(contains('厚羽绒服')));
    expect(names, containsAll(<String>['薄长袖', '卫衣', '加绒冬裤']));
    expect((await todayLog())!.isManual, isTrue);
    expect(await shoeNames(), contains('棉靴'));

    // 再拖回空槽：外层重新穿上，摘要回到正好。
    await dragItemToZone(tester, 'c9', 'fitting-zone-upper');
    expect(find.byKey(const Key('fitting-worn-c9')), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-upperOuter')), findsNothing);
    expect(item('c9', offstage: true), findsNothing);
    expect(find.text('正好'), findsOneWidget);
    expect(find.text('保暖 0.66 / 需要 0.63 clo'), findsOneWidget);
    names = await itemNames();
    expect(names, contains('厚羽绒服'));
    expect(tester.takeException(), isNull);
  });

  // ───────────────────────────── 12. 拖到别处松手不变 ─────────────────────────────

  testWidgets('拖到摘要条等两栏之外松手：不变、不写手动、不弹拒绝（衣柜件与模型件都不生效）', (
    tester,
  ) async {
    final view = await recommendedView();
    await pumpRoom(tester, view: view);
    final before = summaryTexts(tester);

    // 衣柜件（小羽绒 c8）拖到摘要条松手。
    await dragItemToZone(tester, 'c8', 'fitting-summary');
    expect(find.textContaining('不能放到'), findsNothing);
    expect(find.byKey(const Key('fitting-highlight-upper')), findsNothing);
    expect(await todayLog(), isNull, reason: '拖到两栏之外不应写手动方案');
    expect(await itemNames(), isEmpty);
    expect(summaryTexts(tester), before);
    expect(find.byKey(const Key('fitting-worn-c9')), findsOneWidget);
    expect(item('c8', offstage: true), findsOneWidget);

    // 模型件（厚羽绒 c9）拖到摘要条松手。
    await longPressDrag(
      tester,
      tester.getCenter(find.byKey(const Key('fitting-worn-c9'))),
      tester.getCenter(find.byKey(const Key('fitting-summary'))),
      whileDragging: () async {
        expect(
          find.byKey(const Key('fitting-wardrobe-drop-highlight')),
          findsOneWidget,
        );
      },
    );
    expect(
      find.byKey(const Key('fitting-wardrobe-drop-highlight')),
      findsNothing,
    );
    expect(find.textContaining('不能放到'), findsNothing);
    expect(await todayLog(), isNull);
    expect(await itemNames(), isEmpty);
    expect(summaryTexts(tester), before);
    expect(find.byKey(const Key('fitting-worn-c9')), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-upperOuter')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  // ───────────────────────────── 13. 持久化 / 重启 / invalidate ─────────────────────────────

  testWidgets('持久化：拖放后 outfits.is_manual=1 + 明细含新件；invalidate 手动方案；新 ProviderScope 重启仍在', (
    tester,
  ) async {
    final view = await recommendedView();
    final container = await pumpRoom(tester, view: view);

    // 拖放前：今天没有手动方案。
    expect(await container.read(manualOutfitProvider.future), isNull);

    await dragItemToZone(tester, 'c8', 'fitting-zone-upper');

    // DB：手动行 + 明细 + 鞋；旧外层被换下、新外层入库。
    final row = await db.select(db.outfits).getSingle();
    expect(row.isManual, isTrue);
    expect(row.rNeed, closeTo(0.62625, 1e-9));
    expect(row.rWear, closeTo(0.6013801171875001, 1e-9));
    final names = await itemNames();
    expect(names, contains('小羽绒外套'));
    expect(names, isNot(contains('厚羽绒服')));
    expect(await shoeNames(), contains('棉靴'));

    // 保存成功后已 invalidate manualOutfitProvider → 重读拿到新手动套。
    final manual = await container.read(manualOutfitProvider.future);
    expect(manual, isNotNull);
    expect(manual!.isManual, isTrue);
    expect(manual.parts.any((p) => p.id == 'c8'), isTrue);
    expect(manual.parts.any((p) => p.id == 'c9'), isFalse);

    // 重启：用持久化的手动套（等价于首页重启后读 manualOutfitProvider）重新打开试衣间。
    final restored = await OutfitRepository(db).manualView(now);
    expect(restored, isNotNull);
    await pumpRoom(tester, view: restored!);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('fitting-worn-c8')), findsOneWidget);
    expect(find.byKey(const Key('fitting-worn-c9')), findsNothing);
    expect(find.byKey(const Key('fitting-empty-upperOuter')), findsNothing);
    expect(find.text('可能偏冷'), findsOneWidget);
    expect(find.text('保暖 0.60 / 需要 0.63 clo'), findsOneWidget);
    expect(find.text('上身略薄，建议加一件'), findsOneWidget);
    expect(find.text('头颈已保暖'), findsOneWidget);
    expect(find.text('手已保暖'), findsOneWidget);
    expect(item('c9', offstage: true), findsOneWidget, reason: '重启后旧外层回到右栏');
    expect(item('c8', offstage: true), findsNothing);
    expect((await todayLog())!.isManual, isTrue);
  });

  // ───────────────────────────── 14. 锁定禁拖 ─────────────────────────────

  testWidgets('锁定：显示已锁定提示、不包拖拽、长按不产生高亮/变化、DB 不变', (tester) async {
    final view = await recommendedView();
    await OutfitRepository(db).saveLock(day: now, view: view);

    await pumpRoom(tester, view: view);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('fitting-lock-badge')), findsOneWidget);
    final hint = tester.widget<Text>(
      find.byKey(const Key('fitting-lock-hint')),
    );
    expect(hint.data, '已锁定，解锁后才能换装');
    expect(find.text('已锁定，暂不能拖拽换装'), findsOneWidget);

    // 禁拖：没有任何 LongPressDraggable（衣柜件/穿着件都不包），模型上也没有 worn 拖出 key。
    expect(find.byType(LongPressDraggable<FittingItem>), findsNothing);
    expect(find.byType(LongPressDraggable<OutfitPartView>), findsNothing);
    expect(find.byKey(const Key('fitting-worn-c9')), findsNothing);
    expect(find.byKey(const Key('fitting-worn-c2')), findsNothing);
    // 卡片仍展示（只读）。
    expect(item('c8', offstage: true), findsOneWidget);
    expect(find.text('正好'), findsOneWidget);

    // 长按卡片再拖到 upper：无高亮、无变化、不写库。
    final from = tester.getCenter(item('c8'));
    final to = tester.getCenter(find.byKey(const Key('fitting-zone-upper')));
    final gesture = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pump();
    expect(find.byKey(const Key('fitting-highlight-upper')), findsNothing);
    expect(find.byKey(const Key('fitting-wardrobe-drop-highlight')), findsNothing);
    await gesture.moveTo(to);
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('fitting-highlight-upper')), findsNothing);
    expect(find.textContaining('不能放到'), findsNothing);
    expect(await todayLog(), isNull);
    expect(await itemNames(), isEmpty);
    // 仍穿着厚羽绒服（锁定时不渲染 worn 拖出 key，用「不在右栏 + 外层无空槽占位」验证）。
    expect(item('c9', offstage: true), findsNothing);
    expect(find.byKey(const Key('fitting-empty-upperOuter')), findsNothing);
    expect(item('c8', offstage: true), findsOneWidget);
    expect(find.text('正好'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // ───────────────────────────── 15. 拖拽高亮只变色不改几何 ─────────────────────────────

  testWidgets('高亮（衣柜件）：只对兼容落点显示 fitting-highlight-*、不兼容无；高亮与落点 rect 相同且拖拽前后不变；松手消失', (
    tester,
  ) async {
    final view = await recommendedView();
    await pumpRoom(tester, view: view);

    Map<FittingZone, Rect> zoneRects() => {
      for (final z in kFittingZoneOrder)
        z: tester.getRect(find.byKey(Key('fitting-zone-${z.name}'))),
    };
    final before = zoneRects();

    // 小羽绒（外层，只能放上身）：起拖后只有 upper 高亮。
    await revealItem(tester, 'c8');
    final gesture = await tester.startGesture(tester.getCenter(item('c8')));
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pump();

    expect(find.byKey(const Key('fitting-highlight-upper')), findsOneWidget);
    for (final z in const [
      FittingZone.head,
      FittingZone.lower,
      FittingZone.feet,
      FittingZone.accessory,
    ]) {
      expect(
        find.byKey(Key('fitting-highlight-${z.name}')),
        findsNothing,
        reason: '不兼容落点 ${z.name} 不应高亮',
      );
    }
    expect(
      tester.getRect(find.byKey(const Key('fitting-highlight-upper'))),
      before[FittingZone.upper],
      reason: '高亮只变色，几何与落点区完全一致',
    );
    expect(zoneRects(), before, reason: '拖拽中落点区几何不变');
    expect(find.byKey(const Key('fitting-wardrobe-drop-highlight')), findsNothing);

    // 移到 upper 上方：几何仍不变，仍只有 upper 高亮。
    await gesture.moveTo(tester.getCenter(find.byKey(const Key('fitting-zone-upper'))));
    await tester.pump(const Duration(milliseconds: 100));
    expect(zoneRects(), before);
    expect(find.byKey(const Key('fitting-highlight-upper')), findsOneWidget);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fitting-highlight-upper')), findsNothing);
    expect(zoneRects(), before, reason: '拖放完成后模型几何不变');
    expect(find.byKey(const Key('fitting-worn-c8')), findsOneWidget);

    // 鞋（只能放脚）：起拖后只有 feet 高亮。
    final beforeShoe = zoneRects();
    await revealItem(tester, 's1');
    final g2 = await tester.startGesture(tester.getCenter(item('s1')));
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pump();
    expect(find.byKey(const Key('fitting-highlight-feet')), findsOneWidget);
    for (final z in const [
      FittingZone.head,
      FittingZone.upper,
      FittingZone.lower,
      FittingZone.accessory,
    ]) {
      expect(find.byKey(Key('fitting-highlight-${z.name}')), findsNothing);
    }
    expect(
      tester.getRect(find.byKey(const Key('fitting-highlight-feet'))),
      beforeShoe[FittingZone.feet],
    );
    expect(zoneRects(), beforeShoe);
    await g2.moveTo(tester.getCenter(find.byKey(const Key('fitting-zone-feet'))));
    await tester.pump(const Duration(milliseconds: 100));
    await g2.up();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fitting-highlight-feet')), findsNothing);
    // 运动鞋换下棉靴：鞋槽替换。
    expect(find.byKey(const Key('fitting-worn-s1')), findsOneWidget);
    expect(find.byKey(const Key('fitting-worn-s5')), findsNothing);
    expect(await shoeNames(), contains('运动鞋'));
    expect(tester.takeException(), isNull);
  });

  // ───────────────────────────── 16. 长按起拖 vs 短滑滚动（320×480） ─────────────────────────────

  testWidgets('长按起拖 vs 短滑滚动：短距离拖动只滚列表不起拖；长按后移动才起拖并换装', (
    tester,
  ) async {
    final view = await recommendedView();
    await pumpRoom(tester, view: view, size: const Size(320, 480));
    final list = scrollableOf();
    final state = tester.state<ScrollableState>(list);
    expect(state.position.pixels, 0);

    // 在可见卡片上短滑：列表滚动，不起拖、不写库、无高亮。
    await revealItem(tester, 'c5');
    final beforeScroll = state.position.pixels;
    await tester.drag(item('c5'), const Offset(0, -90));
    await tester.pumpAndSettle();
    expect(
      state.position.pixels,
      greaterThan(beforeScroll + 20),
      reason: '短滑应滚动右栏列表',
    );
    expect(find.byKey(const Key('fitting-highlight-upper')), findsNothing);
    expect(find.byKey(const Key('fitting-wardrobe-drop-highlight')), findsNothing);
    expect(find.byKey(const Key('fitting-worn-c8')), findsNothing);
    expect(await todayLog(), isNull);
    expect(find.text('正好'), findsOneWidget);

    // 长按 c8 起拖：高亮出现 → 移到 upper 松手 → 换装成功。
    await revealItem(tester, 'c8');
    final g = await tester.startGesture(tester.getCenter(item('c8')));
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pump();
    expect(find.byKey(const Key('fitting-highlight-upper')), findsOneWidget);
    await g.moveTo(tester.getCenter(find.byKey(const Key('fitting-zone-upper'))));
    await tester.pump(const Duration(milliseconds: 100));
    await g.up();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('fitting-highlight-upper')), findsNothing);
    expect(find.byKey(const Key('fitting-worn-c8')), findsOneWidget);
    expect(find.byKey(const Key('fitting-worn-c9')), findsNothing);
    expect(item('c8', offstage: true), findsNothing);
    expect((await todayLog())!.isManual, isTrue);
    expect(await itemNames(), contains('小羽绒外套'));
    expect(tester.takeException(), isNull);
  });

  // ───────────────────────────── 17. 真实配件：穿上/卸下 + accessoryLines ─────────────────────────────

  testWidgets('真实配件：暖手套/针织帽拖上 → accessoryLines 变化；拖回卸下恢复建议、空槽占位回来', (
    tester,
  ) async {
    // c15 手套、c16 帽（真实 DB 行，参与保暖）。
    expect(await addAccessory('羊毛手套', category: 'gloves', warmth: 8), 'c15');
    expect(await addAccessory('针织帽', category: 'hat', warmth: 8), 'c16');

    final initial = viewOf([
      await part('薄长袖', OutfitPartSlot.upperInner),
      await part('卫衣', OutfitPartSlot.upperMid),
      await part('厚羽绒服', OutfitPartSlot.upperOuter),
      await part('加绒冬裤', OutfitPartSlot.lowerOuter),
      await shoePart('棉靴'),
    ]);
    await pumpRoom(tester, view: initial);
    expect(find.text('头颈偏薄，建议戴帽子或围巾'), findsOneWidget);
    expect(find.text('手偏冷，建议戴手套'), findsOneWidget);
    expect(find.text('头颈已保暖'), findsNothing);
    expect(find.text('手已保暖'), findsNothing);

    // 先戴帽（head 槽）：头颈变已保暖，手仍偏冷。
    await dragItemToZone(tester, 'c16', 'fitting-zone-head');
    expect(find.byKey(const Key('fitting-worn-c16')), findsOneWidget);
    expect(find.text('头颈已保暖'), findsOneWidget);
    expect(find.text('头颈偏薄，建议戴帽子或围巾'), findsNothing);
    expect(find.text('手偏冷，建议戴手套'), findsOneWidget);

    // 再戴手套（accessory 槽）：手也变已保暖。
    await dragItemToZone(tester, 'c15', 'fitting-zone-accessory');
    expect(find.byKey(const Key('fitting-worn-c15')), findsOneWidget);
    expect(find.text('头颈已保暖'), findsOneWidget);
    expect(find.text('手已保暖'), findsOneWidget);
    expect(find.text('手偏冷，建议戴手套'), findsNothing);
    expect((await todayLog())!.isManual, isTrue);
    var names = await itemNames();
    expect(names, containsAll(<String>['针织帽', '羊毛手套']));
    expect(find.byKey(const Key('fitting-empty-head')), findsNothing);
    expect(find.byKey(const Key('fitting-empty-accessory')), findsNothing);

    // 拖手套回右栏卸下：手恢复偏冷建议；手套卡片回列表、配件空槽占位回来。
    await dragWornToWardrobe(tester, 'c15');
    expect(find.byKey(const Key('fitting-worn-c15')), findsNothing);
    expect(item('c15', offstage: true), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-accessory')), findsOneWidget);
    expect(find.text('头颈已保暖'), findsOneWidget);
    expect(find.text('手偏冷，建议戴手套'), findsOneWidget);
    expect(find.text('手已保暖'), findsNothing);
    names = await itemNames();
    expect(names, contains('针织帽'));
    expect(names, isNot(contains('羊毛手套')));
    expect(tester.takeException(), isNull);
  });

  // ───────────────────────────── 18. 配件同品类替换 / 不同品类共存 ─────────────────────────────

  testWidgets('配件：同品类（帽）替换、不同品类（帽+围巾+手套）共存；被换下的帽回右栏', (
    tester,
  ) async {
    expect(await addAccessory('针织帽', category: 'hat', warmth: 8), 'c15');
    expect(await addAccessory('毛线帽', category: 'hat', warmth: 9), 'c16');
    expect(await addAccessory('羊绒围巾', category: 'scarf', warmth: 6), 'c17');
    expect(await addAccessory('羊毛手套', category: 'gloves', warmth: 8), 'c18');

    final initial = viewOf([
      await part('薄长袖', OutfitPartSlot.upperInner),
      await part('卫衣', OutfitPartSlot.upperMid),
      await part('厚羽绒服', OutfitPartSlot.upperOuter),
      await part('加绒冬裤', OutfitPartSlot.lowerOuter),
      await shoePart('棉靴'),
      await part('针织帽', OutfitPartSlot.head, accessory: true),
    ]);
    await pumpRoom(tester, view: initial);
    expect(find.byKey(const Key('fitting-worn-c15')), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-head')), findsNothing);
    expect(find.byKey(const Key('fitting-empty-accessory')), findsOneWidget);
    expect(find.text('头颈已保暖'), findsOneWidget);
    expect(find.text('手偏冷，建议戴手套'), findsOneWidget);

    // 同品类替换：毛线帽（c16）换下针织帽（c15）→ 头部仍只有一顶；c15 回右栏。
    await dragItemToZone(tester, 'c16', 'fitting-zone-head');
    expect(find.byKey(const Key('fitting-worn-c16')), findsOneWidget);
    expect(find.byKey(const Key('fitting-worn-c15')), findsNothing);
    expect(item('c15', offstage: true), findsOneWidget);
    expect(item('c16', offstage: true), findsNothing);
    expect(find.byKey(const Key('fitting-empty-head')), findsNothing);
    expect(find.text('头颈已保暖'), findsOneWidget);
    var names = await itemNames();
    expect(names, contains('毛线帽'));
    expect(names, isNot(contains('针织帽')));

    // 不同品类共存：围巾进 accessory 槽（与帽不同槽/不同品类），手套再进 → 三者共存。
    await dragItemToZone(tester, 'c17', 'fitting-zone-accessory');
    expect(find.byKey(const Key('fitting-worn-c16')), findsOneWidget);
    expect(find.byKey(const Key('fitting-worn-c17')), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-accessory')), findsNothing);
    expect(find.text('头颈已保暖'), findsOneWidget);
    expect(find.text('手偏冷，建议戴手套'), findsOneWidget);

    await dragItemToZone(tester, 'c18', 'fitting-zone-accessory');
    expect(find.byKey(const Key('fitting-worn-c16')), findsOneWidget);
    expect(find.byKey(const Key('fitting-worn-c17')), findsOneWidget);
    expect(find.byKey(const Key('fitting-worn-c18')), findsOneWidget);
    expect(find.text('头颈已保暖'), findsOneWidget);
    expect(find.text('手已保暖'), findsOneWidget);
    expect(find.text('手偏冷，建议戴手套'), findsNothing);
    names = await itemNames();
    expect(names, containsAll(<String>['毛线帽', '羊绒围巾', '羊毛手套']));
    expect(names, isNot(contains('针织帽')));
    expect((await todayLog())!.isManual, isTrue);
    expect(tester.takeException(), isNull);
  });

  // ───────────────────────────── 19. 可选配件（不参与保暖） + 内置 acc-* 只展示 ─────────────────────────────

  testWidgets('可选配件 rValue=0：卡片显示「不参与保暖」、穿上不计入 accessoryLines；内置 acc-* 只展示不可拖', (
    tester,
  ) async {
    expect(
      await addAccessory(
        '薄手套',
        category: 'gloves',
        warmth: 5,
        rOverride: 0,
      ),
      'c15',
    );
    final builtInBeanie = outfitPartFromClothing(
      const ClothingItem(
        id: 'acc-beanie',
        name: '棉帽',
        role: LayerRole.accessory,
        warmth: 6,
        category: 'hat',
      ),
      OutfitPartSlot.head,
      accessory: true,
    );
    final initial = viewOf([
      await part('薄长袖', OutfitPartSlot.upperInner),
      await part('卫衣', OutfitPartSlot.upperMid),
      await part('厚羽绒服', OutfitPartSlot.upperOuter),
      await part('加绒冬裤', OutfitPartSlot.lowerOuter),
      await shoePart('棉靴'),
      builtInBeanie,
    ]);
    await pumpRoom(tester, view: initial);

    // 内置 acc-*（棉帽）：有绘制、无 worn 拖出 key、不上右栏。真实棉帽 6 档 → 头颈已保暖。
    expect(find.byKey(const Key('fitting-worn-acc-beanie')), findsNothing);
    expect(
      find.byKey(const Key('fitting-item-acc-beanie'), skipOffstage: false),
      findsNothing,
    );
    expect(find.byKey(const Key('fitting-empty-head')), findsNothing);
    expect(find.text('头颈已保暖'), findsOneWidget);
    expect(find.text('手偏冷，建议戴手套'), findsOneWidget);

    // 可选手套卡片：名称 + 「不参与保暖」+ 配件·配件 标签；带颜色也显示色名。
    await revealItem(tester, 'c15');
    final card = item('c15');
    expect(find.descendant(of: card, matching: find.text('薄手套')), findsOneWidget);
    expect(
      find.descendant(of: card, matching: find.text('不参与保暖')),
      findsOneWidget,
    );
    expect(find.descendant(of: card, matching: find.text('配件 · 配件')), findsOneWidget);
    expect(find.descendant(of: card, matching: find.textContaining('保暖 5')), findsNothing);

    // 拖上：可穿/可拖（真实 DB 件），但 rValue=0 不参与保暖 → accessoryLines 不变。
    await dragItemToZone(tester, 'c15', 'fitting-zone-accessory');
    expect(find.byKey(const Key('fitting-worn-c15')), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-accessory')), findsNothing);
    expect(find.text('头颈已保暖'), findsOneWidget);
    expect(find.text('手偏冷，建议戴手套'), findsOneWidget);
    expect(find.text('手已保暖'), findsNothing);
    expect(await itemNames(), contains('薄手套'));
    // 快照里该件标 isOptional（不参与评估）。
    final rows = await db.select(db.outfitItems).get();
    final row = rows.firstWhere((r) => r.nameSnapshot == '薄手套');
    expect(row.clothingId, 15);

    // 拖回卸下：卡片回右栏、空槽占位回来、仍不改变 accessoryLines。
    await dragWornToWardrobe(tester, 'c15');
    expect(find.byKey(const Key('fitting-worn-c15')), findsNothing);
    expect(item('c15', offstage: true), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-accessory')), findsOneWidget);
    expect(find.text('头颈已保暖'), findsOneWidget);
    expect(find.text('手偏冷，建议戴手套'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // ───────────────────────────── 20. 定位鞋（320×480） ─────────────────────────────

  testWidgets('定位鞋（320×480）：标签「定位：鞋」、feet 区高亮、shoe 分组滚到可见、无 overflow', (
    tester,
  ) async {
    final view = await recommendedView();
    await pumpRoom(
      tester,
      view: view,
      size: const Size(320, 480),
      focusPart: view.shoe,
      focusSlot: OutfitPartSlot.shoe,
    );
    expect(tester.takeException(), isNull);
    final label = tester.widget<Text>(
      find.byKey(const Key('fitting-focus-label')),
    );
    expect(label.data, '定位：鞋');
    expect(find.byKey(const Key('fitting-focus-highlight')), findsOneWidget);
    expect(
      tester.getRect(find.byKey(const Key('fitting-focus-highlight'))),
      tester.getRect(find.byKey(const Key('fitting-zone-feet'))),
    );

    // shoe 分组被 ensureVisible 滚到右栏视口内。
    final group = find.byKey(const Key('fitting-group-shoe'));
    expect(group, findsOneWidget, reason: '定位分组应滚到屏内');
    final gr = tester.getRect(group);
    final sr = tester.getRect(scrollableOf());
    expect(gr.top, greaterThanOrEqualTo(sr.top - 0.5));
    expect(gr.top, lessThan(sr.bottom));
    expect(
      tester.getCenter(find.byKey(const Key('fitting-done-button'))).dy,
      lessThan(480),
    );
    expect(find.byKey(const Key('fitting-summary')), findsOneWidget);
    expect(find.text('正好'), findsOneWidget);
  });

  // ───────────────────────────── 21. 保存失败回滚 ─────────────────────────────

  testWidgets('保存失败：UI 回滚到拖放前（模型/右栏/摘要）+ 提示「换装没成功，请再试一次」+ DB 无变化', (
    tester,
  ) async {
    final view = await recommendedView();
    final repo = _FailingOutfitRepository(db);
    await pumpRoom(tester, view: view, outfitRepository: repo);
    expect(find.text('正好'), findsOneWidget);
    expect(find.byKey(const Key('fitting-worn-c9')), findsOneWidget);
    final before = summaryTexts(tester);

    await dragItemToZone(tester, 'c8', 'fitting-zone-upper');

    // 回滚：模型仍是 c9，c8 回右栏，摘要恢复拖放前；提示失败；不弹 kManualOutfitHint。
    expect(find.byKey(const Key('fitting-worn-c9')), findsOneWidget);
    expect(find.byKey(const Key('fitting-worn-c8')), findsNothing);
    expect(item('c8', offstage: true), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-upperOuter')), findsNothing);
    expect(summaryTexts(tester), before);
    expect(find.text('正好'), findsOneWidget);
    expect(find.text('可能偏冷'), findsNothing);
    expect(find.text('换装没成功，请再试一次'), findsOneWidget);
    expect(find.text(kManualOutfitHint), findsNothing);

    // DB 无变化：没有手动行 / 没有明细。
    expect(await todayLog(), isNull);
    expect(await itemNames(), isEmpty);
    expect(await shoeNames(), isEmpty);
    expect((await db.select(db.outfits).get()), isEmpty);
    expect(tester.takeException(), isNull);
  });

  // ───────────────────────────── 22. 无天气降级 ─────────────────────────────

  testWidgets('无天气：摘要提示无天气、不崩、仍可拖放保存；fitLabel 留空；天气读取抛错也优雅降级', (
    tester,
  ) async {
    final view = await recommendedView();
    final recording = _RecordingOutfitRepository(db);
    await pumpRoom(tester, view: view, noWeather: true, outfitRepository: recording);

    expect(tester.takeException(), isNull);
    expect(
      tester.widget<Text>(find.byKey(const Key('fitting-no-weather'))).data,
      '暂无天气数据，无法评估冷热；仍可换装并保存',
    );
    expect(find.byKey(const Key('fitting-conclusion')), findsNothing);
    expect(find.byKey(const Key('fitting-warmth-line')), findsNothing);
    expect(find.text('正好'), findsNothing);
    expect(find.byKey(const Key('fitting-done-button')), findsOneWidget);

    // 仍可拖放：模型/右栏/DB 都生效；保存的是手动方案且 fitLabel 留空。
    await dragItemToZone(tester, 'c8', 'fitting-zone-upper');
    expect(find.byKey(const Key('fitting-worn-c8')), findsOneWidget);
    expect(find.byKey(const Key('fitting-worn-c9')), findsNothing);
    expect(find.byKey(const Key('fitting-no-weather')), findsOneWidget);
    expect(find.byKey(const Key('fitting-warmth-line')), findsNothing);
    expect(find.text(kManualOutfitHint), findsNothing, reason: '无天气不评估规则，不弹提示');

    final log = await todayLog();
    expect(log, isNotNull);
    expect(log!.isManual, isTrue);
    expect(await itemNames(), contains('小羽绒外套'));
    expect(recording.saved, hasLength(1));
    final saved = recording.saved.single;
    expect(saved.fitLabel, isEmpty, reason: '无天气时 fitLabel 留空');
    expect(saved.isManual, isTrue);
    expect(saved.manualHint, kManualOutfitHint);
    expect(saved.parts.any((p) => p.id == 'c8'), isTrue);

    // 天气读取抛异常：同样降级为「无天气」，不崩、仍能打开。
    await pumpRoom(tester, view: view, weatherThrows: true);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('fitting-no-weather')), findsOneWidget);
    expect(find.byKey(const Key('fitting-done-button')), findsOneWidget);
    expect(find.byKey(const Key('fitting-zone-upper')), findsOneWidget);
  });

  // ───────────────────────────── 23. 完成按钮 pop ─────────────────────────────

  testWidgets('完成按钮：Navigator.pop 回上一页（试衣间关闭）', (tester) async {
    tester.view.physicalSize = const Size(393, 835);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final view = await recommendedView();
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
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  key: const Key('open-fitting'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => FittingRoomPage(initialView: view),
                    ),
                  ),
                  child: const Text('打开试衣间'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-fitting')));
    await tester.pumpAndSettle();
    expect(find.text('试衣间'), findsOneWidget);
    expect(find.byKey(const Key('fitting-summary')), findsOneWidget);

    await tester.tap(find.byKey(const Key('fitting-done-button')));
    await tester.pumpAndSettle();
    expect(find.text('试衣间'), findsNothing);
    expect(find.byKey(const Key('fitting-summary')), findsNothing);
    expect(find.byKey(const Key('open-fitting')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // ───────────────────────────── 24. 右栏过滤：只列可穿且未穿的真实件 ─────────────────────────────

  testWidgets('右栏只列可穿且未穿的真实件：清洗中/晾晒中/已归档/已删除/已穿/内置 都不列', (
    tester,
  ) async {
    final view = await recommendedView();
    // 薄外套 c5 → 清洗中；运动鞋 s1 → 清洗中。
    await wardrobe.sendToLaundry(
      const LaundryRef(kind: LaundryKind.clothing, id: 5, name: '薄外套'),
    );
    await wardrobe.sendToLaundry(
      const LaundryRef(kind: LaundryKind.shoe, id: 1, name: '运动鞋'),
    );
    // 冲锋衣 c7 → 归档；雨靴 s6 → 归档。
    await wardrobe.archiveClothing(7);
    await wardrobe.archiveShoe(6);
    // 小羽绒 c8 → 软删除（deletedAt 非空）。
    await (db.update(db.clothings)..where((t) => t.id.equals(8))).write(
      ClothingsCompanion(deletedAt: Value(DateTime(2026, 12, 21, 9))),
    );

    await pumpRoom(tester, view: view);
    expect(tester.takeException(), isNull);

    // 被过滤的件都不在右栏。
    for (final id in const ['c5', 'c7', 'c8', 's1', 's6']) {
      expect(
        item(id, offstage: true),
        findsNothing,
        reason: '不可穿/已删除的 $id 不应出现在右栏',
      );
    }
    // 已穿在身上的 c2/c4/c9/c14/s5 也不在右栏。
    for (final id in const ['c2', 'c4', 'c9', 'c14', 's5']) {
      expect(item(id, offstage: true), findsNothing, reason: '已穿的 $id 不在右栏');
      expect(find.byKey(Key('fitting-worn-$id')), findsOneWidget);
    }
    // 内置 acc-*（无 DB 行）不上右栏；normal 可穿真实件仍在。
    for (final id in const ['acc-beanie', 'acc-scarf', 'acc-gloves']) {
      expect(
        find.byKey(Key('fitting-item-$id'), skipOffstage: false),
        findsNothing,
      );
    }
    expect(item('c6', offstage: true), findsOneWidget);
    expect(item('c10', offstage: true), findsOneWidget);
    expect(item('c13', offstage: true), findsOneWidget);
    expect(item('s2', offstage: true), findsOneWidget);
    expect(item('s3', offstage: true), findsOneWidget);
    // 鞋分组：s1 清洗、s6 归档、s5 已穿 → 只剩 s2/s3/s4。
    expect(item('s4', offstage: true), findsOneWidget);
    // 摘要仍按初始套（c9 等）评估：正好。
    expect(find.text('正好'), findsOneWidget);
    expect(find.text('保暖 0.66 / 需要 0.63 clo'), findsOneWidget);
  });

  // ───────────────────────────── 25. 连续换装：摘要/模型/DB 逐步刷新 ─────────────────────────────

  testWidgets('连续换装：c8 换下 c9 → 再穿回 c9 → 再换 c5（规则）→ 卸下外层；每步摘要/模型/DB 同步', (
    tester,
  ) async {
    final view = await recommendedView();
    await pumpRoom(tester, view: view);

    // ① 小羽绒 c8 换下厚羽绒 c9 → 0.60 可能偏冷。
    await dragItemToZone(tester, 'c8', 'fitting-zone-upper');
    expect(find.byKey(const Key('fitting-worn-c8')), findsOneWidget);
    expect(find.byKey(const Key('fitting-worn-c9')), findsNothing);
    expect(find.text('可能偏冷'), findsOneWidget);
    expect(find.text('保暖 0.60 / 需要 0.63 clo'), findsOneWidget);
    expect(await itemNames(), contains('小羽绒外套'));
    expect(await itemNames(), isNot(contains('厚羽绒服')));
    expect(item('c9', offstage: true), findsOneWidget);

    // ② 再穿回厚羽绒 c9 → 换回 c8，回到正好 0.66。
    await dragItemToZone(tester, 'c9', 'fitting-zone-upper');
    expect(find.byKey(const Key('fitting-worn-c9')), findsOneWidget);
    expect(find.byKey(const Key('fitting-worn-c8')), findsNothing);
    expect(find.text('正好'), findsOneWidget);
    expect(find.text('保暖 0.66 / 需要 0.63 clo'), findsOneWidget);
    expect(await itemNames(), contains('厚羽绒服'));
    expect(await itemNames(), isNot(contains('小羽绒外套')));
    expect(item('c8', offstage: true), findsOneWidget);

    // ③ 薄外套 c5 换下厚羽绒 c9（零下越规则）→ 0.50 可能偏冷 + 规则提示 + 提示 SnackBar。
    await dragItemToZone(tester, 'c5', 'fitting-zone-upper');
    expect(find.byKey(const Key('fitting-worn-c5')), findsOneWidget);
    expect(find.byKey(const Key('fitting-worn-c9')), findsNothing);
    expect(find.text('可能偏冷'), findsOneWidget);
    expect(find.text('保暖 0.50 / 需要 0.63 clo'), findsOneWidget);
    expect(find.text('零下薄外套挡不住风'), findsOneWidget);
    expect(find.text(kManualOutfitHint), findsOneWidget);
    expect(await itemNames(), contains('薄外套'));
    expect(await itemNames(), isNot(contains('厚羽绒服')));

    // ④ 把薄外套拖回右栏卸下 → 外层空槽占位 + 0.33 可能偏冷 + 缺外层 + 卡片回列表。
    await dragWornToWardrobe(tester, 'c5');
    expect(find.byKey(const Key('fitting-worn-c5')), findsNothing);
    expect(find.byKey(const Key('fitting-empty-upperOuter')), findsOneWidget);
    expect(item('c5', offstage: true), findsOneWidget);
    expect(find.text('可能偏冷'), findsOneWidget);
    expect(find.text('保暖 0.33 / 需要 0.63 clo'), findsOneWidget);
    expect(find.text('缺外层'), findsOneWidget);
    expect(find.text('上身偏薄，建议加一件'), findsOneWidget);
    final names = await itemNames();
    expect(names, containsAll(<String>['薄长袖', '卫衣', '加绒冬裤']));
    expect(names, isNot(contains('薄外套')));
    expect(names, isNot(contains('厚羽绒服')));
    expect(names, isNot(contains('小羽绒外套')));
    expect((await todayLog())!.isManual, isTrue);
    expect(tester.takeException(), isNull);
  });
}

/// 保存手动方案必抛异常：验证乐观更新后的回滚与失败提示。
class _FailingOutfitRepository extends OutfitRepository {
  _FailingOutfitRepository(super.db);

  @override
  Future<int> saveManualOutfit({
    required OutfitView view,
    required DateTime day,
    String cityName = '',
    int? cityId,
  }) async {
    throw StateError('save failed');
  }
}

/// 记录保存进来的 manual view（验证无天气时 fitLabel 留空等字段）。
class _RecordingOutfitRepository extends OutfitRepository {
  _RecordingOutfitRepository(super.db);

  final List<OutfitView> saved = <OutfitView>[];

  @override
  Future<int> saveManualOutfit({
    required OutfitView view,
    required DateTime day,
    String cityName = '',
    int? cityId,
  }) {
    saved.add(view);
    return super.saveManualOutfit(
      view: view,
      day: day,
      cityName: cityName,
      cityId: cityId,
    );
  }
}
