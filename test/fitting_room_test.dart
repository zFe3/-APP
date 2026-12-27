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

/// R27 W2 试衣间三栏（`FittingRoomPage`）页面级 widget 测试（37 条）。
///
/// 覆盖 `R27-计划.md`「二、试衣间三栏」+ `E:\dev\_tools\r27\W2-契约.md` §4 验收清单：
/// 三栏/key/门→类别→子衣柜/点选拎起+toggle/自动展开/拖换/拖加/拒绝/no-op/拖回脱下/
/// 高亮/内置不可拖/越规则放行/锁定只读/定位 focusPart·focusSlot/配件替换共存/
/// 可选 rValue=0/持久化/保存失败回滚/无天气/320×480+360×800/完成按钮/连续换装。
///
/// 与旧 `test/fitting_room_test.dart`（双栏 25 条）的逐条映射见
/// `E:\dev\_tools\r27\groupA_mapping.md`；旧文件在授权前保留不动，批准后整体替换。
///
/// 数值口径（R27 穿衣标准 −0.06 clo；W1 起）：
/// - 本文所有摘要文案（保暖行/结论/建议/缺件/规则）默认用 `evaluateFitting`
///   动态算期望（`evalOf`），不写死旧值；确需写死的只有 3 个锚点，均标注「−0.06」：
///   - −10℃ 干燥冷：躯干 `rNeed = 0.56625`（旧 0.62625）→「保暖 0.09 / 需要 0.57 clo」；
///   - −10℃ 满套推荐：绑定腿 `rNeed = 0.28`（旧 0.63）→「保暖 0.36 / 需要 0.28 clo」；
///   - 20℃ 推荐 + 厚羽绒：绑定躯干 `rNeed = 0.10625`（旧 0.16625）→「需要 0.11 clo」。
/// - 推荐套夹具 `recommendedView()` 用 DB 行（与首页同口径）：−10℃ 现为
///   薄长袖 + 卫衣 + 小羽绒外套 + 加绒冬裤 + 内置帽/围巾/手套 + 棉靴；
///   20℃ 现为 薄长袖 + 薄裤子 + 棒球帽 + 墨镜 + 帆布鞋。
/// - 测试只按契约 key/文案操作：进右栏先 `openGroup`（门→类别→group）或点已穿行
///   自动展开；中列用 `fitting-middle-list` 滚动、右栏用 `fitting-group-list` 滚动。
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

  /// 追加一件真实衣物（非配件；用于「右栏长列表滚动」用例）。
  Future<String> addClothing(
    String name, {
    required LayerRole role,
    int warmth = 8,
    String category = 'coat',
  }) async {
    final id = await wardrobe.addClothing(
      ClothingItem(
        id: 'tmp',
        name: name,
        role: role,
        warmth: warmth,
        category: category,
      ),
    );
    return 'c$id';
  }

  /// 内置展示配件（无 DB 行）：`acc-beanie` 棉帽。
  OutfitPartView builtInBeanie() => outfitPartFromClothing(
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

  /// 基准「−10℃ 满套」：薄长袖 + 卫衣 + 厚羽绒服 + 加绒冬裤 + 棉靴（正好 0.36/0.28）。
  Future<List<OutfitPartView>> fullParts() async => [
    await part('薄长袖', OutfitPartSlot.upperInner),
    await part('卫衣', OutfitPartSlot.upperMid),
    await part('厚羽绒服', OutfitPartSlot.upperOuter),
    await part('加绒冬裤', OutfitPartSlot.lowerOuter),
    await shoePart('棉靴'),
  ];

  Future<OutfitView> fullView() async => viewOf(await fullParts());

  /// 与首页同口径的初始推荐套（DB 行 id；−10℃ 现为 薄长袖+卫衣+小羽绒+加绒冬裤+内置+棉靴）。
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

  /// 动态算期望：与页面同口径（DB 快照 + fakeWeather + 无偏置 + 文化课）。
  Future<FittingEvaluation> evalOf(
    OutfitView view, {
    double feels = -10,
    double temp = -8,
  }) async {
    final digest = WeatherDigest.from(
      fakeWeather(feels: feels, temp: temp).weather!,
    );
    final input = fittingWeatherInput(
      commuteFeels: digest.commuteFeels,
      windScale: digest.windScale,
      precipProbPct: digest.precipProb,
      activity: Activity.lesson,
    );
    return evaluateFitting(
      view: view,
      context: FittingContext(wardrobe: await clothes(), shoes: await allShoes()),
      weather: input,
      rBias: 0,
    );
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

  // ───────────────────────────── finders ─────────────────────────────

  Finder item(String id, {bool offstage = false}) =>
      find.byKey(Key('fitting-item-$id'), skipOffstage: !offstage);

  Finder worn(String id, {bool offstage = false}) =>
      find.byKey(Key('fitting-worn-$id'), skipOffstage: !offstage);

  Finder slotRow(OutfitPartSlot slot, {bool offstage = false}) =>
      find.byKey(Key('fitting-slot-${slot.name}'), skipOffstage: !offstage);

  Finder lifted(String id) => find.byKey(Key('fitting-lifted-$id'));

  Finder selected(String id) => find.byKey(Key('fitting-selected-$id'));

  Finder ruleKeys() => find.byWidgetPredicate((widget) {
    final key = widget.key;
    return key is ValueKey<String> && key.value.startsWith('fitting-rule-');
  });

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

  Finder categoriesScrollable() => find
      .descendant(
        of: find.byKey(const Key('fitting-categories-list')),
        matching: find.byType(Scrollable),
      )
      .first;

  Finder summaryScrollable() => find
      .descendant(
        of: find.byKey(const Key('fitting-summary-scroll')),
        matching: find.byType(Scrollable),
      )
      .first;

  // ───────────────────────────── gestures / helpers ─────────────────────────────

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

  /// 打开右栏到某个子衣柜：closed→门→类别→group；已在别的 group 先 back。
  Future<void> openGroup(WidgetTester tester, FittingGroup group) async {
    if (find.byKey(const Key('fitting-wardrobe-panel')).evaluate().isNotEmpty) {
      await tester.tap(find.byKey(const Key('fitting-wardrobe-back')));
      await tester.pumpAndSettle();
    }
    if (find.byKey(const Key('fitting-wardrobe-door')).evaluate().isNotEmpty) {
      await tester.tap(find.byKey(const Key('fitting-wardrobe-door')));
      await tester.pumpAndSettle();
    }
    final btn = find.byKey(Key('fitting-group-${group.name}'));
    if (btn.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        btn,
        60,
        scrollable: categoriesScrollable(),
      );
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(btn);
    await tester.pumpAndSettle();
    await tester.tap(btn);
    await tester.pumpAndSettle();
  }

  /// 把右栏某张卡片滚到可见。
  Future<void> revealItem(WidgetTester tester, String id) async {
    final finder = item(id);
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(finder, 80, scrollable: groupScrollable());
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }

  /// 把中列某行已穿件滚到可见。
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

  /// 右栏卡片 → 目标（模型落点区 / 已穿件行 / 空槽行 / 其它）。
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

  /// 中列真实已穿件行 → 右栏衣柜（脱下）。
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

  /// 点中列已穿件行（选中/拎起/切换；再点同件取消）。
  Future<void> tapWorn(WidgetTester tester, String id) async {
    await revealWorn(tester, id);
    await tester.tap(worn(id));
    await tester.pumpAndSettle();
  }

  /// 已穿件行作为落点：先滚到可见再返回 finder。
  Future<Finder> wornTarget(WidgetTester tester, String id) async {
    await revealWorn(tester, id);
    return worn(id);
  }

  /// 长按起拖一张右栏卡片，返回手势（调用方 move / up）。
  Future<TestGesture> startItemDrag(WidgetTester tester, String itemId) async {
    await revealItem(tester, itemId);
    final gesture = await tester.startGesture(tester.getCenter(item(itemId)));
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pump();
    return gesture;
  }

  void expectRightClosed() {
    expect(find.byKey(const Key('fitting-wardrobe-door')), findsOneWidget);
    expect(find.byKey(const Key('fitting-wardrobe-categories')), findsNothing);
    expect(find.byKey(const Key('fitting-wardrobe-panel')), findsNothing);
  }

  void expectGroupOpen(WidgetTester tester, FittingGroup group) {
    expect(find.byKey(const Key('fitting-wardrobe-panel')), findsOneWidget);
    expect(find.byKey(const Key('fitting-wardrobe-categories')), findsNothing);
    expect(find.byKey(const Key('fitting-wardrobe-door')), findsNothing);
    expect(
      tester.widget<Text>(find.byKey(const Key('fitting-group-title'))).data,
      fittingGroupLabel(group),
    );
  }

  bool groupOpenNow(WidgetTester tester, FittingGroup group) {
    if (find.byKey(const Key('fitting-wardrobe-panel')).evaluate().isEmpty) {
      return false;
    }
    final title = find.byKey(const Key('fitting-group-title'));
    if (title.evaluate().isEmpty) return false;
    return tester.widget<Text>(title).data == fittingGroupLabel(group);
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

  void expectSelected(WidgetTester tester, String id, {required bool on}) {
    expect(
      selected(id),
      on ? findsOneWidget : findsNothing,
      reason: '${on ? '应' : '不应'}选中 $id',
    );
    expect(
      lifted(id),
      on ? findsOneWidget : findsNothing,
      reason: '${on ? '应' : '不应'}拎起 $id',
    );
  }

  /// 摘要与 `evaluateFitting` 动态期望逐项对齐（结论/保暖行/建议/缺件/配件行/规则）。
  void expectSummary(WidgetTester tester, FittingEvaluation eval) {
    expect(find.byKey(const Key('fitting-conclusion')), findsOneWidget);
    expect(
      find.text(eval.conclusionLabel),
      findsOneWidget,
      reason: '摘要结论应为 ${eval.conclusionLabel}',
    );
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
    for (final rule in eval.ruleViolations) {
      expect(find.byKey(Key('fitting-rule-$rule')), findsOneWidget);
    }
  }

  Future<OutfitLog?> todayLog() => OutfitRepository(db).today('2026-12-21');

  Future<List<String>> itemNames() async =>
      (await db.select(db.outfitItems).get()).map((e) => e.nameSnapshot).toList();

  Future<List<String>> shoeNames() async =>
      (await db.select(db.outfitShoes).get()).map((e) => e.nameSnapshot).toList();

  Future<void> expectNoManualWrite() async {
    expect(await todayLog(), isNull, reason: '不应写手动方案');
    expect(await itemNames(), isEmpty);
    expect(await shoeNames(), isEmpty);
    expect(await db.select(db.outfits).get(), isEmpty);
  }

  // ═══════════════════════════ T1 ═══════════════════════════

  testWidgets('三栏与关键 key：左模型/中已穿清单/右闭门窄条；无选中无定位', (tester) async {
    final view = await fullView();
    final eval = await evalOf(view);
    await pumpRoom(tester, view: view);
    expect(tester.takeException(), isNull);

    // AppBar / 三栏 / 摘要 / 完成。
    expect(find.text('试衣间'), findsOneWidget);
    for (final zone in kFittingZoneOrder) {
      expect(find.byKey(Key('fitting-zone-${zone.name}')), findsOneWidget);
    }
    expect(find.byKey(const Key('fitting-middle-list')), findsOneWidget);
    expect(find.byKey(const Key('fitting-wardrobe')), findsOneWidget);
    expect(find.byKey(const Key('fitting-summary')), findsOneWidget);
    expect(find.byKey(const Key('fitting-done-button')), findsOneWidget);
    expect(find.text('完成'), findsOneWidget);
    expect(find.byKey(const Key('fitting-focus-label')), findsNothing);
    expect(find.byKey(const Key('fitting-lock-hint')), findsNothing);

    // 无选中/拎起；右栏默认 closed（门按钮，无类别/子衣柜）。
    expect(find.byKey(const Key('fitting-selected-c9')), findsNothing);
    expect(find.byKey(const Key('fitting-lifted-c9')), findsNothing);
    expectRightClosed();
    expect(find.byKey(const Key('fitting-wardrobe-door')), findsOneWidget);
    expect(find.text('衣柜'), findsOneWidget);
    expect(find.byKey(const Key('fitting-group-list')), findsNothing);

    // 左列：层图例 + 分层顺序 + 提示；空槽占位只给没件的槽。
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
    expect(layerOrder.data, contains('中层'));
    expect(layerOrder.data, contains('外层'));
    expect(layerOrder.data, contains('下装'));
    expect(layerOrder.data, contains('鞋'));
    for (final slot in const [
      OutfitPartSlot.upperShell,
      OutfitPartSlot.lowerInner,
      OutfitPartSlot.head,
      OutfitPartSlot.accessory,
    ]) {
      expect(find.byKey(Key('fitting-empty-${slot.name}')), findsOneWidget);
    }
    for (final slot in const [
      OutfitPartSlot.upperInner,
      OutfitPartSlot.upperMid,
      OutfitPartSlot.upperOuter,
      OutfitPartSlot.lowerOuter,
      OutfitPartSlot.shoe,
    ]) {
      expect(
        find.byKey(Key('fitting-empty-${slot.name}')),
        findsNothing,
        reason: '${slot.name} 有件时不应有空槽占位',
      );
    }

    // 中列：5 条已穿行 + 4 条空槽行；计数 5。
    for (final id in const ['c2', 'c4', 'c9', 'c14', 's5']) {
      expect(worn(id), findsOneWidget);
      expect(find.byKey(Key('fitting-worn-swatch-$id')), findsOneWidget);
    }
    for (final slot in const [
      OutfitPartSlot.upperShell,
      OutfitPartSlot.lowerInner,
      OutfitPartSlot.head,
      OutfitPartSlot.accessory,
    ]) {
      expect(slotRow(slot), findsOneWidget);
    }
    expect(
      tester.widget<Text>(find.byKey(const Key('fitting-worn-count'))).data,
      '5',
    );
    // 行内名称 / 层标签可见。
    expect(
      find.descendant(of: worn('c2'), matching: find.text('薄长袖')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: worn('c2'), matching: find.text('内层/中层')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: worn('c9'), matching: find.text('外层')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: worn('c14'), matching: find.text('下装')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: worn('s5'), matching: find.text('鞋')),
      findsOneWidget,
    );

    // 9 行顺序 = upperInner, upperMid, upperOuter, upperShell, lowerInner,
    // lowerOuter, shoe, head, accessory。
    final rows = <Finder>[
      worn('c2'),
      worn('c4'),
      worn('c9'),
      slotRow(OutfitPartSlot.upperShell),
      slotRow(OutfitPartSlot.lowerInner),
      worn('c14'),
      worn('s5'),
      slotRow(OutfitPartSlot.head),
      slotRow(OutfitPartSlot.accessory),
    ];
    final ys = [for (final f in rows) tester.getTopLeft(f).dy];
    for (var i = 0; i < ys.length - 1; i++) {
      expect(ys[i], lessThan(ys[i + 1]), reason: '中列第 ${i + 1} 行应在第 ${i + 2} 行之上');
    }

    // 摘要初始值（−0.06 后：−10℃ 满套绑定腿 → 0.36 / 0.28 正好）。
    expect(eval.rNeed, closeTo(0.28, 1e-9));
    expect(eval.warmthLine, '保暖 0.36 / 需要 0.28 clo');
    expectSummary(tester, eval);
    expect(find.byKey(const Key('fitting-no-weather')), findsNothing);
    expect(find.text('刚刚好，按当前天气不用调整'), findsOneWidget);
    expect(find.text('头颈偏薄，建议戴帽子或围巾'), findsOneWidget);
    expect(find.text('手偏冷，建议戴手套'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T2 ═══════════════════════════

  testWidgets('中列 9 槽：已穿行（含多件配件）与空槽行一一对应；模型空槽占位；行序/色块/层标签', (tester) async {
    expect(await addAccessory('针织帽', category: 'hat', warmth: 8), 'c15');
    expect(await addAccessory('羊绒围巾', category: 'scarf', warmth: 6), 'c16');
    expect(await addAccessory('羊毛手套', category: 'gloves', warmth: 8), 'c17');
    final view = viewOf([
      ...await fullParts(),
      await part('针织帽', OutfitPartSlot.head, accessory: true),
      await part('羊绒围巾', OutfitPartSlot.accessory, accessory: true),
      await part('羊毛手套', OutfitPartSlot.accessory, accessory: true),
    ]);
    final eval = await evalOf(view);
    await pumpRoom(tester, view: view);
    expect(tester.takeException(), isNull);

    // 8 件已穿：upperInner c2 / upperMid c4 / upperOuter c9 / lowerOuter c14 /
    // shoe s5 / head c15 / accessory c16+c17；空槽只有 upperShell 与 lowerInner。
    expect(
      tester.widget<Text>(find.byKey(const Key('fitting-worn-count'))).data,
      '8',
    );
    final order = <Finder>[
      worn('c2'),
      worn('c4'),
      worn('c9'),
      slotRow(OutfitPartSlot.upperShell),
      slotRow(OutfitPartSlot.lowerInner),
      worn('c14'),
      worn('s5'),
      worn('c15'),
      worn('c16'),
      worn('c17'),
    ];
    final ys = [for (final f in order) tester.getTopLeft(f).dy];
    for (var i = 0; i < ys.length - 1; i++) {
      expect(ys[i], lessThan(ys[i + 1]), reason: '中列行序错位（第 ${i + 1} 行）');
    }
    // 有件槽不显示空槽行；空槽行文案含「＋<槽名>」+「空」。
    expect(slotRow(OutfitPartSlot.head), findsNothing);
    expect(slotRow(OutfitPartSlot.accessory), findsNothing);
    expect(
      find.descendant(
        of: slotRow(OutfitPartSlot.upperShell),
        matching: find.text('＋外壳'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: slotRow(OutfitPartSlot.upperShell),
        matching: find.text('空'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: slotRow(OutfitPartSlot.lowerInner),
        matching: find.text('＋秋裤'),
      ),
      findsOneWidget,
    );

    // 模型空槽占位：空的两个有；已穿的头/配件/上装等无。
    expect(find.byKey(const Key('fitting-empty-upperShell')), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-lowerInner')), findsOneWidget);
    for (final slot in const [
      OutfitPartSlot.head,
      OutfitPartSlot.accessory,
      OutfitPartSlot.upperInner,
      OutfitPartSlot.upperMid,
      OutfitPartSlot.upperOuter,
      OutfitPartSlot.lowerOuter,
      OutfitPartSlot.shoe,
    ]) {
      expect(
        find.byKey(Key('fitting-empty-${slot.name}')),
        findsNothing,
        reason: '${slot.name} 有件时不应有空槽占位',
      );
    }

    // 行内色块/名称/层标签：真实件取 FittingItem.layerTag；内置/按槽兜底。
    for (final id in const [
      'c2',
      'c4',
      'c9',
      'c14',
      's5',
      'c15',
      'c16',
      'c17',
    ]) {
      expect(
        find.byKey(Key('fitting-worn-swatch-$id')),
        findsOneWidget,
        reason: '$id 应有色块占位（无颜色用中性色）',
      );
    }
    expect(
      find.descendant(of: worn('c15'), matching: find.text('头部')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: worn('c16'), matching: find.text('配件')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: worn('c17'), matching: find.text('配件')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: worn('c17'), matching: find.text('羊毛手套')),
      findsOneWidget,
    );

    expectSummary(tester, eval);
    expect(eval.accessoryLines, contains('头颈已保暖'));
    expect(eval.accessoryLines, contains('手已保暖'));
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T3 ═══════════════════════════

  testWidgets('三栏宽度：闭门右栏 60dp；展开后右栏约 40% 宽、中列让位；三列不重叠', (tester) async {
    final view = await fullView();
    await pumpRoom(tester, view: view);
    expect(tester.takeException(), isNull);

    final zoneUpperClosed = tester.getRect(
      find.byKey(const Key('fitting-zone-upper')),
    );
    final middleClosed = tester.getRect(
      find.byKey(const Key('fitting-middle-list')),
    );
    final wardrobeClosed = tester.getRect(
      find.byKey(const Key('fitting-wardrobe')),
    );
    expect(wardrobeClosed.width, closeTo(60, 1.0), reason: 'closed 门宽 60dp');
    expect(wardrobeClosed.right, closeTo(393, 1.0));
    expect(zoneUpperClosed.right, lessThan(middleClosed.left));
    expect(middleClosed.right, lessThanOrEqualTo(wardrobeClosed.left + 0.5));

    // 门 → categories：右栏展开到 40% 总宽，中列让位，三列不重叠。
    await tester.tap(find.byKey(const Key('fitting-wardrobe-door')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fitting-wardrobe-categories')), findsOneWidget);
    final wardrobeExpanded = tester.getRect(
      find.byKey(const Key('fitting-wardrobe')),
    );
    final middleExpanded = tester.getRect(
      find.byKey(const Key('fitting-middle-list')),
    );
    final zoneUpperExpanded = tester.getRect(
      find.byKey(const Key('fitting-zone-upper')),
    );
    expect(wardrobeExpanded.width, closeTo(393 * 0.40, 1.0));
    expect(wardrobeExpanded.width, greaterThan(wardrobeClosed.width * 1.5));
    expect(middleExpanded.right, lessThanOrEqualTo(wardrobeExpanded.left + 0.5));
    expect(zoneUpperExpanded.right, lessThan(middleExpanded.left));
    expect(middleExpanded.width, lessThan(middleClosed.width));
    expect(zoneUpperExpanded.width, lessThan(zoneUpperClosed.width),
        reason: '展开时左列 36%→34%，模型整体略缩');
    expect(tester.takeException(), isNull);

    // 关闭 → 回到 60dp 窄条，中列吃回宽度。
    await tester.tap(find.byKey(const Key('fitting-wardrobe-close')));
    await tester.pumpAndSettle();
    expectRightClosed();
    final wardrobeBack = tester.getRect(
      find.byKey(const Key('fitting-wardrobe')),
    );
    final middleBack = tester.getRect(
      find.byKey(const Key('fitting-middle-list')),
    );
    expect(wardrobeBack.width, closeTo(60, 1.0));
    expect(middleBack.width, closeTo(middleClosed.width, 1.0));
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T4 ═══════════════════════════

  testWidgets('点已穿件 → 拎起+selected+自动展开对应 group；点不同槽切到对应 group', (tester) async {
    final view = await fullView();
    await pumpRoom(tester, view: view);

    Future<void> tapAndExpect(
      String id,
      FittingGroup group,
      List<String> listed,
    ) async {
      await tapWorn(tester, id);
      expectSelected(tester, id, on: true);
      expectGroupOpen(tester, group);
      expect(
        find.descendant(of: worn(id), matching: selected(id)),
        findsOneWidget,
        reason: '选中态 key 应挂在已穿行内',
      );
      expect(tester.getRect(selected(id)).top,
          greaterThanOrEqualTo(tester.getRect(worn(id)).top - 0.5));
      for (final listedId in listed) {
        await revealItem(tester, listedId);
        expect(item(listedId), findsOneWidget, reason: '$listedId 应在 ${group.name} 组');
      }
      expect(item(id, offstage: true), findsNothing, reason: '已穿件不应列右栏');
    }

    // 厚羽绒服（upperOuter）→ 上身外层组：c5/c6/c8 可选，c9 不列。
    await tapAndExpect('c9', FittingGroup.upperOuter, ['c5', 'c6', 'c8']);
    expect(item('c9', offstage: true), findsNothing);

    // 棉靴（shoe）→ 鞋组；选中切到 s5，c9 撤拎起。
    await tapWorn(tester, 's5');
    expectSelected(tester, 'c9', on: false);
    expectSelected(tester, 's5', on: true);
    expectGroupOpen(tester, FittingGroup.shoe);
    for (final id in const ['s1', 's2', 's3', 's4', 's6']) {
      await revealItem(tester, id);
      expect(item(id), findsOneWidget, reason: '$id 应在鞋组');
    }
    expect(item('s5', offstage: true), findsNothing);

    // 薄长袖（upperInner）→ 上身内层组：c1/c3 可选（c2/c4 已穿）。
    await tapWorn(tester, 'c2');
    expectSelected(tester, 's5', on: false);
    expectSelected(tester, 'c2', on: true);
    expectGroupOpen(tester, FittingGroup.upperInner);
    expect(item('c1'), findsOneWidget);
    expect(item('c3'), findsOneWidget);
    expect(item('c2', offstage: true), findsNothing);
    expect(item('c4', offstage: true), findsNothing);

    // 加绒冬裤（lowerOuter）→ 下装组：c10/c11/c12/c13。
    await tapWorn(tester, 'c14');
    expectSelected(tester, 'c2', on: false);
    expectSelected(tester, 'c14', on: true);
    expectGroupOpen(tester, FittingGroup.lower);
    for (final id in const ['c10', 'c11', 'c12', 'c13']) {
      await revealItem(tester, id);
      expect(item(id), findsOneWidget, reason: '$id 应在下装组');
    }

    // 中列仍 5 件 + 4 空槽行；模型 5 件均仍有 mannequin-shape。
    expect(
      tester.widget<Text>(find.byKey(const Key('fitting-worn-count'))).data,
      '5',
    );
    for (final id in const ['c2', 'c4', 'c9', 'c14', 's5']) {
      expect(find.byKey(Key('mannequin-shape-$id')), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T5 ═══════════════════════════

  testWidgets('拎起几何：同一宽度下选中件上移约 13px/放大 1.05，未选中件不动；fitting-lifted 存在', (tester) async {
    final view = await fullView();
    final outer = view.parts.firstWhere((p) => p.id == 'c9');

    // A：同宽展开（focusSlot）且选中（focusPart 在套内）→ 拎起。
    await pumpRoom(
      tester,
      view: view,
      focusPart: outer,
      focusSlot: OutfitPartSlot.upperOuter,
    );
    expect(tester.takeException(), isNull);
    expect(lifted('c9'), findsOneWidget);
    expect(selected('c9'), findsOneWidget);
    expect(lifted('c4'), findsNothing);
    final selRect = tester.getRect(find.byKey(const Key('mannequin-shape-c9')));
    final selC4 = tester.getRect(find.byKey(const Key('mannequin-shape-c4')));
    final liftRect = tester.getRect(lifted('c9'));
    expect(liftRect.width, greaterThan(0));

    // B：同一布局（右栏同样展开 upperOuter）但不选中 → 对照。
    await pumpRoom(
      tester,
      view: view,
      focusSlot: OutfitPartSlot.upperOuter,
    );
    expect(tester.takeException(), isNull);
    expect(lifted('c9'), findsNothing);
    expect(selected('c9'), findsNothing);
    expectGroupOpen(tester, FittingGroup.upperOuter);
    final plainRect = tester.getRect(find.byKey(const Key('mannequin-shape-c9')));
    final plainC4 = tester.getRect(find.byKey(const Key('mannequin-shape-c4')));

    // 同一左列宽度下：选中件明显上移 + 尺寸放大 ~5%；未选中件保持原位。
    expect(selRect.top, lessThan(plainRect.top - 3),
        reason: '拎起应上移（画布 13px × FittedBox 缩放 ≈ 8px）');
    expect(selRect.center.dy, lessThan(plainRect.center.dy - 3));
    expect(selRect.width, greaterThan(plainRect.width * 1.03),
        reason: '拎起应放大 1.05');
    expect(selRect.height, greaterThan(plainRect.height * 1.03));
    expect(selC4.top, closeTo(plainC4.top, 0.5));
    expect(selC4.left, closeTo(plainC4.left, 0.5));
    expect(selC4.width, closeTo(plainC4.width, 0.5));
    expect(selC4.height, closeTo(plainC4.height, 0.5));
    // 光晕/描边框跟随拎起（尺寸为 hit.rect.inflate(4) 变换后的框，非整件轮廓）。
    expect(liftRect.width, greaterThan(0));
    expect(liftRect.height, greaterThan(0));
    expect(find.byKey(const Key('fitting-focus-highlight')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T6 ═══════════════════════════

  testWidgets('再点同件取消：lifted/selected 消失、右栏回 closed；点另一件切换选中与 group', (tester) async {
    final view = await fullView();
    await pumpRoom(tester, view: view);

    // 点 c9 → 选中 + 展开。
    await tapWorn(tester, 'c9');
    expectSelected(tester, 'c9', on: true);
    expectGroupOpen(tester, FittingGroup.upperOuter);

    // 再点同件 → 取消选中/拎起 + 右栏回 closed。
    await tapWorn(tester, 'c9');
    expectSelected(tester, 'c9', on: false);
    expectRightClosed();
    expect(worn('c9'), findsOneWidget, reason: '取消选中不脱衣');
    expect(await todayLog(), isNull, reason: '选中/取消纯 UI，不写库');

    // 点 c9 选中后再点另一件 c4：选中切换、group 换到上身内层。
    await tapWorn(tester, 'c9');
    expectSelected(tester, 'c9', on: true);
    await tapWorn(tester, 'c4');
    expectSelected(tester, 'c9', on: false);
    expectSelected(tester, 'c4', on: true);
    expectGroupOpen(tester, FittingGroup.upperInner);
    expect(find.byKey(Key('fitting-rule-零下薄外套挡不住风')), findsNothing);
    expect(await todayLog(), isNull);
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T7 ═══════════════════════════

  testWidgets('门 → categories（6 类别顺序/标签）→ group（标题/返回/关闭）；手动 back/close 保留选中/拎起', (tester) async {
    final view = await fullView();
    await pumpRoom(tester, view: view);

    // 门 → 类别态：6 个类别按 kFittingGroupOrder，标签取 fittingGroupLabel；可关。
    await tester.tap(find.byKey(const Key('fitting-wardrobe-door')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fitting-wardrobe-categories')), findsOneWidget);
    expect(find.byKey(const Key('fitting-wardrobe-close')), findsOneWidget);
    expect(find.byKey(const Key('fitting-wardrobe-door')), findsNothing);
    expect(find.byKey(const Key('fitting-categories-list')), findsOneWidget);
    final catYs = <double>[];
    for (final group in kFittingGroupOrder) {
      final btn = find.byKey(Key('fitting-group-${group.name}'));
      expect(btn, findsOneWidget, reason: '类别 ${group.name} 应存在');
      expect(
        find.descendant(of: btn, matching: find.text(fittingGroupLabel(group))),
        findsOneWidget,
      );
      catYs.add(tester.getTopLeft(btn).dy);
    }
    for (var i = 0; i < catYs.length - 1; i++) {
      expect(catYs[i], lessThan(catYs[i + 1]), reason: '类别顺序应为 kFittingGroupOrder');
    }

    // 点类别 → group：标题 + back/close + 该类可穿未穿卡片（c9 已穿不列）。
    await tester.tap(find.byKey(const Key('fitting-group-upperOuter')));
    await tester.pumpAndSettle();
    expectGroupOpen(tester, FittingGroup.upperOuter);
    expect(find.byKey(const Key('fitting-wardrobe-back')), findsOneWidget);
    expect(find.byKey(const Key('fitting-wardrobe-close')), findsOneWidget);
    for (final id in const ['c5', 'c6', 'c8']) {
      await revealItem(tester, id);
      expect(item(id), findsOneWidget);
    }
    expect(item('c9', offstage: true), findsNothing);

    // 头部组：真实件为空时列内置配件候选（R28 新口径；不再显示空提示）。
    await tester.tap(find.byKey(const Key('fitting-wardrobe-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fitting-wardrobe-categories')), findsOneWidget);
    await tester.tap(find.byKey(const Key('fitting-group-head')));
    await tester.pumpAndSettle();
    expectGroupOpen(tester, FittingGroup.head);
    expect(find.byKey(const Key('fitting-group-empty-head')), findsNothing);
    expect(find.byKey(const Key('fitting-group-list')), findsOneWidget);
    await revealItem(tester, 'acc-beanie');
    expect(item('acc-beanie'), findsOneWidget);
    await tester.tap(find.byKey(const Key('fitting-wardrobe-close')));
    await tester.pumpAndSettle();
    expectRightClosed();

    // 选中 c9 自动展开；手动 back / close 只收右栏，保留选中/拎起。
    await tapWorn(tester, 'c9');
    expectSelected(tester, 'c9', on: true);
    expectGroupOpen(tester, FittingGroup.upperOuter);
    await tester.tap(find.byKey(const Key('fitting-wardrobe-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fitting-wardrobe-categories')), findsOneWidget);
    expectSelected(tester, 'c9', on: true);
    await tester.tap(find.byKey(const Key('fitting-wardrobe-close')));
    await tester.pumpAndSettle();
    expectRightClosed();
    expectSelected(tester, 'c9', on: true);
    expect(worn('c9'), findsOneWidget);

    // 再点门 → 类别 → 类别 → group：选中/拎起仍在，只读浏览不写库。
    await tester.tap(find.byKey(const Key('fitting-wardrobe-door')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('fitting-group-lower')));
    await tester.pumpAndSettle();
    expectGroupOpen(tester, FittingGroup.lower);
    expectSelected(tester, 'c9', on: true);
    expect(await todayLog(), isNull);
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T8 ═══════════════════════════

  testWidgets('头部/配件组无真实件时列内置候选、不显示空提示；有货组不显示', (tester) async {
    final view = await fullView();
    await pumpRoom(tester, view: view);

    // 头部组：真实件空 → 列 3 件内置候选（R28）；不再显示空提示。
    await openGroup(tester, FittingGroup.head);
    expectGroupOpen(tester, FittingGroup.head);
    expect(find.byKey(const Key('fitting-group-empty-head')), findsNothing);
    expect(find.byKey(const Key('fitting-group-list')), findsOneWidget);
    for (final id in const ['acc-beanie', 'acc-cap', 'acc-sunglasses']) {
      await revealItem(tester, id);
      expect(item(id), findsOneWidget, reason: '$id 应出现在头部组');
    }

    // 配件组：同理列 3 件内置候选（围巾/手套/袖套）；无空提示。
    await openGroup(tester, FittingGroup.accessory);
    expectGroupOpen(tester, FittingGroup.accessory);
    expect(find.byKey(const Key('fitting-group-empty-accessory')), findsNothing);
    expect(find.byKey(const Key('fitting-group-list')), findsOneWidget);
    for (final id in const ['acc-gloves', 'acc-scarf', 'acc-sleevelet']) {
      await revealItem(tester, id);
      expect(item(id), findsOneWidget, reason: '$id 应出现在配件组');
    }
    expect(find.text('没有可穿的配件'), findsNothing);

    // 上身内层组有货（c1/c3）：不显示空提示，列表存在。
    await openGroup(tester, FittingGroup.upperInner);
    expectGroupOpen(tester, FittingGroup.upperInner);
    expect(
      find.byKey(const Key('fitting-group-empty-upperInner')),
      findsNothing,
    );
    expect(find.byKey(const Key('fitting-group-list')), findsOneWidget);
    expect(item('c1'), findsOneWidget);
    expect(item('c3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T9 ═══════════════════════════

  testWidgets('右栏只列可穿且未穿真实件：清洗中/晾晒中/已归档/已删除/已穿/内置都不列', (tester) async {
    // c5 薄外套 → 清洗中；c10 薄裤子 → 晾晒中；c7 冲锋衣 → 归档；s6 雨靴 → 归档；
    // c8 小羽绒 → 软删除；s1 运动鞋 → 清洗中。
    await wardrobe.sendToLaundry(
      const LaundryRef(kind: LaundryKind.clothing, id: 5, name: '薄外套'),
    );
    await wardrobe.sendToLaundry(
      const LaundryRef(kind: LaundryKind.clothing, id: 10, name: '薄裤子'),
    );
    await wardrobe.markDrying(
      const LaundryRef(kind: LaundryKind.clothing, id: 10, name: '薄裤子'),
    );
    await wardrobe.sendToLaundry(
      const LaundryRef(kind: LaundryKind.shoe, id: 1, name: '运动鞋'),
    );
    await wardrobe.archiveClothing(7);
    await wardrobe.archiveShoe(6);
    await (db.update(db.clothings)..where((t) => t.id.equals(8))).write(
      ClothingsCompanion(deletedAt: Value(DateTime(2026, 12, 21, 9))),
    );

    final view = await fullView();
    await pumpRoom(tester, view: view);
    expect(tester.takeException(), isNull);

    // upperInner：c1/c3 可选；c2/c4 已穿、c5 清洗、c7 归档、c8 删除 → 不列。
    await openGroup(tester, FittingGroup.upperInner);
    for (final id in const ['c1', 'c3']) {
      await revealItem(tester, id);
      expect(item(id), findsOneWidget, reason: '$id 可穿未穿应列出');
    }
    for (final id in const ['c2', 'c4', 'c5', 'c7', 'c8', 'c9']) {
      expect(item(id, offstage: true), findsNothing, reason: '$id 不应列在右栏');
    }

    // upperOuter：只剩 c6 厚外套（c5 清洗、c7 归档、c8 删除、c9 已穿）。
    await openGroup(tester, FittingGroup.upperOuter);
    expect(item('c6'), findsOneWidget);
    for (final id in const ['c5', 'c7', 'c8', 'c9']) {
      expect(item(id, offstage: true), findsNothing);
    }

    // lower：c11/c12/c13 可选；c10 晾晒中、c14 已穿不列。
    await openGroup(tester, FittingGroup.lower);
    for (final id in const ['c11', 'c12', 'c13']) {
      await revealItem(tester, id);
      expect(item(id), findsOneWidget);
    }
    expect(item('c10', offstage: true), findsNothing, reason: '晾晒中的薄裤子不列');
    expect(item('c14', offstage: true), findsNothing, reason: '已穿的加绒冬裤不列');

    // shoe：s2/s3/s4 可选；s1 清洗、s5 已穿、s6 归档不列。
    await openGroup(tester, FittingGroup.shoe);
    for (final id in const ['s2', 's3', 's4']) {
      await revealItem(tester, id);
      expect(item(id), findsOneWidget);
    }
    for (final id in const ['s1', 's5', 's6']) {
      expect(item(id, offstage: true), findsNothing);
    }

    // 内置 acc-* 永不列右栏。
    for (final id in const ['acc-beanie', 'acc-cap', 'acc-scarf', 'acc-gloves']) {
      expect(find.byKey(Key('fitting-item-$id'), skipOffstage: false),
          findsNothing);
    }
    // 摘要仍按初始套（full）评估：正好。
    expectSummary(tester, await evalOf(view));
    expect(find.text('正好'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T10 ═══════════════════════════

  testWidgets('拖换（已穿件行）：厚裤子换下加绒冬裤 → 下身略薄/可能偏冷；成功清选中回 closed；DB/摘要；旧件回组', (tester) async {
    final view = await fullView();
    await pumpRoom(tester, view: view);
    final eval0 = await evalOf(view);
    expectSummary(tester, eval0);

    // 选中 c14（加绒冬裤）→ 自动展开下装组；拖 c12（厚裤子）到 c14 行。
    await tapWorn(tester, 'c14');
    expectSelected(tester, 'c14', on: true);
    expectGroupOpen(tester, FittingGroup.lower);
    await dragItemTo(tester, 'c12', worn('c14'));

    // 同槽替换成功：c12 上身、c14 回右栏；成功清选中/拎起并回 closed。
    expect(worn('c12'), findsOneWidget);
    expect(worn('c14'), findsNothing);
    expect(slotRow(OutfitPartSlot.lowerOuter), findsNothing);
    expectSelected(tester, 'c14', on: false);
    expectRightClosed();
    expect(find.byKey(const Key('fitting-lifted-c12')), findsNothing);
    expect(find.byKey(const Key('fitting-selected-c12')), findsNothing);

    // 摘要重算：0.26 / 0.28 可能偏冷（下身略薄，建议加一件）；无规则提示。
    final changed = viewOf([
      await part('薄长袖', OutfitPartSlot.upperInner),
      await part('卫衣', OutfitPartSlot.upperMid),
      await part('厚羽绒服', OutfitPartSlot.upperOuter),
      await part('厚裤子', OutfitPartSlot.lowerOuter),
      await shoePart('棉靴'),
    ]);
    final eval1 = await evalOf(changed);
    expect(eval1.conclusionLabel, '可能偏冷');
    expect(eval1.rNeed, closeTo(0.28, 1e-9));
    expect(eval1.rWear, closeTo(0.258, 1e-9));
    expect(eval1.warmthLine, '保暖 0.26 / 需要 0.28 clo');
    expect(eval1.suggestion, '下身略薄，建议加一件');
    expectSummary(tester, eval1);
    expect(find.text(kManualOutfitHint), findsNothing);

    // DB：手动方案 + 新件入库 + 旧件移除。
    final log = await todayLog();
    expect(log, isNotNull);
    expect(log!.isManual, isTrue);
    final names = await itemNames();
    expect(names, contains('厚裤子'));
    expect(names, isNot(contains('加绒冬裤')));
    expect(names, containsAll(<String>['薄长袖', '卫衣', '厚羽绒服']));
    expect(await shoeNames(), contains('棉靴'));

    // 被换下的 c14 回到下装组；c12 不在。
    await openGroup(tester, FittingGroup.lower);
    await revealItem(tester, 'c14');
    expect(item('c14'), findsOneWidget);
    expect(item('c12', offstage: true), findsNothing);
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T11 ═══════════════════════════

  testWidgets('拖加（空槽行）：秋裤拖到 fitting-slot-lowerInner → 穿上、槽行/占位消失、摘要重算（可能偏热）', (tester) async {
    final view = await fullView();
    await pumpRoom(tester, view: view);
    expectSummary(tester, await evalOf(view));
    expect(slotRow(OutfitPartSlot.lowerInner), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-lowerInner')), findsOneWidget);

    // 下装组 → 保暖秋裤（c13，bottomInner → 自动落 lowerInner）拖到空槽行。
    await openGroup(tester, FittingGroup.lower);
    expectGroupOpen(tester, FittingGroup.lower);
    await dragItemTo(tester, 'c13', slotRow(OutfitPartSlot.lowerInner));

    expect(worn('c13'), findsOneWidget);
    expect(slotRow(OutfitPartSlot.lowerInner), findsNothing);
    expect(find.byKey(const Key('fitting-empty-lowerInner')), findsNothing);
    expectRightClosed();

    // 摘要重算：+秋裤 → 0.47 / 0.28 可能偏热（下身偏厚，可以减一件）。
    final withLongJohns = viewOf([...await fullParts(), await part('保暖秋裤', OutfitPartSlot.lowerInner)]);
    final eval1 = await evalOf(withLongJohns);
    expect(eval1.conclusionLabel, '可能偏热');
    expect(eval1.rWear, closeTo(0.4722, 1e-9));
    expect(eval1.suggestion, '下身偏厚，可以减一件');
    expectSummary(tester, eval1);

    final log = await todayLog();
    expect(log!.isManual, isTrue);
    expect(await itemNames(), contains('保暖秋裤'));

    await openGroup(tester, FittingGroup.lower);
    expect(item('c13', offstage: true), findsNothing, reason: '已穿的秋裤不列右栏');
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T12 ═══════════════════════════

  testWidgets('空槽行不接收落别槽：edit.slot≠槽 / zone 不兼容 → fittingRejectionMessage，不写库', (tester) async {
    final view = await fullView();
    await pumpRoom(tester, view: view);
    final eval0 = await evalOf(view);
    expectSummary(tester, eval0);

    // c13 秋裤（自动落 lowerInner）拖到空槽行 upperShell：edit.slot ≠ 槽 →
    // 按该槽 zone（upper）拒绝「这条秋裤不能放到上身」。
    await openGroup(tester, FittingGroup.lower);
    await dragItemTo(tester, 'c13', slotRow(OutfitPartSlot.upperShell));
    expect(find.text('这条秋裤不能放到上身'), findsOneWidget);
    expect(worn('c13'), findsNothing);
    expect(item('c13'), findsOneWidget, reason: '拒绝后卡片仍在原组');
    expect(slotRow(OutfitPartSlot.upperShell), findsOneWidget);
    expect(slotRow(OutfitPartSlot.lowerInner), findsOneWidget);
    expectSummary(tester, eval0);
    await expectNoManualWrite();

    // c5 薄外套（自动落 upperOuter）拖到空槽行 lowerInner：
    // edit.slot ≠ 槽 → 按 lower zone 拒绝「这件外套不能放到下装」。
    await openGroup(tester, FittingGroup.upperOuter);
    await dragItemTo(tester, 'c5', slotRow(OutfitPartSlot.lowerInner));
    expect(find.text('这件外套不能放到下装'), findsOneWidget);
    expect(worn('c5'), findsNothing);
    expect(item('c5'), findsOneWidget);
    expect(slotRow(OutfitPartSlot.lowerInner), findsOneWidget);
    expectSummary(tester, eval0);
    await expectNoManualWrite();

    // 鞋（s3 防水短靴）拖到空槽行 head：zone 本就不兼容 → 「这双鞋不能放到头部」。
    await openGroup(tester, FittingGroup.shoe);
    await dragItemTo(tester, 's3', slotRow(OutfitPartSlot.head));
    expect(find.text('这双鞋不能放到头部'), findsOneWidget);
    expect(worn('s3'), findsNothing);
    expect(item('s3'), findsOneWidget);
    expect(slotRow(OutfitPartSlot.head), findsOneWidget);
    expectSummary(tester, eval0);
    await expectNoManualWrite();
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T13 ═══════════════════════════

  testWidgets('不兼容已穿件行：外套→鞋行、鞋→上身行 → 拒绝 SnackBar，不写库、模型/摘要不变', (tester) async {
    final view = await fullView();
    await pumpRoom(tester, view: view);
    final eval0 = await evalOf(view);
    expectSummary(tester, eval0);

    // c5 薄外套 → 已穿的棉靴行（脚）：位置不兼容。
    await openGroup(tester, FittingGroup.upperOuter);
    await dragItemTo(tester, 'c5', await wornTarget(tester, 's5'));
    expect(find.text('这件外套不能放到脚'), findsOneWidget);
    expect(worn('c5'), findsNothing);
    expect(item('c5'), findsOneWidget, reason: '拒绝后卡片仍在右栏');
    expect(worn('c9'), findsOneWidget);
    expectSummary(tester, eval0);
    await expectNoManualWrite();

    // s2 帆布鞋 → 已穿的厚羽绒服行（上身）：位置不兼容。
    await openGroup(tester, FittingGroup.shoe);
    await dragItemTo(tester, 's2', await wornTarget(tester, 'c9'));
    expect(find.text('这双鞋不能放到上身'), findsOneWidget);
    expect(worn('s2'), findsNothing);
    expect(item('s2'), findsOneWidget);
    expect(worn('c9'), findsOneWidget);
    expect(slotRow(OutfitPartSlot.shoe), findsNothing, reason: '棉靴仍穿着');
    expectSummary(tester, eval0);
    await expectNoManualWrite();
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T14 ═══════════════════════════

  testWidgets('不兼容模型区：外套→feet、鞋→upper → 拒绝 SnackBar，仅兼容区高亮，不写库', (tester) async {
    final view = await fullView();
    await pumpRoom(tester, view: view);
    final eval0 = await evalOf(view);
    expectSummary(tester, eval0);

    // c5 薄外套拖到 feet 区：只亮 upper；松手拒绝「这件外套不能放到脚」。
    await openGroup(tester, FittingGroup.upperOuter);
    await dragItemTo(
      tester,
      'c5',
      find.byKey(const Key('fitting-zone-feet')),
      whileDragging: () async {
        expect(find.byKey(const Key('fitting-highlight-upper')), findsOneWidget);
        expect(find.byKey(const Key('fitting-highlight-feet')), findsNothing);
        expect(find.byKey(const Key('fitting-highlight-accessory')), findsNothing);
      },
    );
    expect(find.text('这件外套不能放到脚'), findsOneWidget);
    expect(find.byKey(const Key('fitting-highlight-upper')), findsNothing);
    expect(find.byKey(const Key('fitting-highlight-feet')), findsNothing);
    expect(worn('c5'), findsNothing);
    expect(item('c5'), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-upperOuter')), findsNothing);
    expect(worn('c9'), findsOneWidget);
    expectSummary(tester, eval0);
    await expectNoManualWrite();

    // s2 帆布鞋拖到 upper 区：只亮 feet；松手拒绝「这双鞋不能放到上身」。
    await openGroup(tester, FittingGroup.shoe);
    await dragItemTo(
      tester,
      's2',
      find.byKey(const Key('fitting-zone-upper')),
      whileDragging: () async {
        expect(find.byKey(const Key('fitting-highlight-feet')), findsOneWidget);
        expect(find.byKey(const Key('fitting-highlight-upper')), findsNothing);
      },
    );
    expect(find.text('这双鞋不能放到上身'), findsOneWidget);
    expect(find.byKey(const Key('fitting-highlight-feet')), findsNothing);
    expect(worn('s2'), findsNothing);
    expect(item('s2'), findsOneWidget);
    expect(worn('s5'), findsOneWidget);
    expectSummary(tester, eval0);
    await expectNoManualWrite();
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T15 ═══════════════════════════

  testWidgets('拖到栏外（摘要条/AppBar/右栏自身）→ no-op：不写库、不弹拒绝、不变；拖回自身无高亮残留', (tester) async {
    final view = await fullView();
    await pumpRoom(tester, view: view);
    final eval0 = await evalOf(view);
    final before = summaryTexts(tester);
    expectSummary(tester, eval0);

    // 右栏件 c8 拖到摘要条松手：无高亮残留、不弹拒绝、不写库、不变。
    await openGroup(tester, FittingGroup.upperOuter);
    await dragItemTo(tester, 'c8', find.byKey(const Key('fitting-summary')));
    expect(find.textContaining('不能放到'), findsNothing);
    expect(find.byKey(const Key('fitting-highlight-upper')), findsNothing);
    expect(worn('c9'), findsOneWidget);
    expect(item('c8'), findsOneWidget, reason: 'no-op 后卡片仍在右栏');
    expect(item('c9', offstage: true), findsNothing);
    expect(groupOpenNow(tester, FittingGroup.upperOuter), isTrue);
    expect(summaryTexts(tester), before);
    await expectNoManualWrite();

    // 拖到 AppBar 松手：同样 no-op。
    await dragItemTo(tester, 'c8', find.byType(AppBar));
    expect(find.textContaining('不能放到'), findsNothing);
    expect(worn('c9'), findsOneWidget);
    expect(item('c8'), findsOneWidget);
    expect(groupOpenNow(tester, FittingGroup.upperOuter), isTrue);
    expect(summaryTexts(tester), before);
    await expectNoManualWrite();

    // 拖回右栏自身（group 标题处）：右栏只收 OutfitPartView；FittingItem 落下 no-op。
    await dragItemTo(tester, 'c8', find.byKey(const Key('fitting-group-title')));
    expect(find.textContaining('不能放到'), findsNothing);
    expect(worn('c9'), findsOneWidget);
    expect(item('c8'), findsOneWidget);
    expect(summaryTexts(tester), before);
    await expectNoManualWrite();

    // 已穿件 c9 拖到摘要条松手：拖拽中有衣柜高亮；松手不卸下、不弹拒绝、不写库。
    await longPressDrag(
      tester,
      tester.getCenter(worn('c9')),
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
    expect(worn('c9'), findsOneWidget);
    expect(slotRow(OutfitPartSlot.upperOuter), findsNothing);
    expect(find.byKey(const Key('fitting-empty-upperOuter')), findsNothing);
    expect(summaryTexts(tester), before);
    await expectNoManualWrite();
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T16 ═══════════════════════════

  testWidgets('拖回脱下：中列真实已穿件→fitting-wardrobe；drop 高亮出现/消失；空槽行/占位回来；再拖回空槽可穿回', (tester) async {
    final view = await fullView();
    await pumpRoom(tester, view: view);

    await dragWornToWardrobe(
      tester,
      'c9',
      whileDragging: () async {
        expect(
          find.byKey(const Key('fitting-wardrobe-drop-highlight')),
          findsOneWidget,
          reason: '拖已穿件时右栏应出现 drop 高亮',
        );
        expect(
          tester.getRect(
            find.byKey(const Key('fitting-wardrobe-drop-highlight')),
          ),
          tester.getRect(find.byKey(const Key('fitting-wardrobe'))),
          reason: '高亮覆盖整栏，几何与右栏一致',
        );
        expect(find.byKey(const Key('fitting-highlight-upper')), findsNothing);
      },
    );

    // 卸下：外层空 → 空槽行 + 模型空槽占位回来；c9 回右栏；摘要变冷。
    expect(
      find.byKey(const Key('fitting-wardrobe-drop-highlight')),
      findsNothing,
    );
    expect(worn('c9'), findsNothing);
    expect(slotRow(OutfitPartSlot.upperOuter), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-upperOuter')), findsOneWidget);
    expectRightClosed();

    final withoutOuter = viewOf([
      await part('薄长袖', OutfitPartSlot.upperInner),
      await part('卫衣', OutfitPartSlot.upperMid),
      await part('加绒冬裤', OutfitPartSlot.lowerOuter),
      await shoePart('棉靴'),
    ]);
    final eval1 = await evalOf(withoutOuter);
    expect(eval1.conclusionLabel, '可能偏冷');
    expect(eval1.missing, contains('缺外层'));
    expect(eval1.warmthLine, '保暖 0.33 / 需要 0.57 clo');
    expectSummary(tester, eval1);

    final log = await todayLog();
    expect(log, isNotNull);
    expect(log!.isManual, isTrue);
    final names = await itemNames();
    expect(names, isNot(contains('厚羽绒服')));
    expect(names, containsAll(<String>['薄长袖', '卫衣', '加绒冬裤']));
    expect(await shoeNames(), contains('棉靴'));

    // c9 回到上身外层组。
    await openGroup(tester, FittingGroup.upperOuter);
    await revealItem(tester, 'c9');
    expect(item('c9'), findsOneWidget);

    // 再拖回空槽行：外层重新穿上，摘要回到正好。
    await dragItemTo(tester, 'c9', slotRow(OutfitPartSlot.upperOuter));
    expect(worn('c9'), findsOneWidget);
    expect(slotRow(OutfitPartSlot.upperOuter), findsNothing);
    expect(find.byKey(const Key('fitting-empty-upperOuter')), findsNothing);
    expectRightClosed();
    final eval2 = await evalOf(view);
    expect(eval2.conclusionLabel, '正好');
    expectSummary(tester, eval2);
    expect(await itemNames(), contains('厚羽绒服'));
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T17 ═══════════════════════════

  testWidgets('内置 acc-*：中列有行/可点选/可拖（R28）；有真实同品类件时不列右栏；真实帽拖到内置行可替换', (tester) async {
    expect(await addAccessory('针织帽', category: 'hat', warmth: 8), 'c15');
    final view = viewOf([...await fullParts(), builtInBeanie()]);
    await pumpRoom(tester, view: view);
    final eval0 = await evalOf(view);
    expect(tester.takeException(), isNull);

    // 内置 acc-beanie：中列有行（名称/层标签/色块），模型有画，右栏不列。
    expect(worn('acc-beanie'), findsOneWidget);
    expect(
      find.descendant(of: worn('acc-beanie'), matching: find.text('棉帽')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: worn('acc-beanie'), matching: find.text('头饰')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('fitting-worn-swatch-acc-beanie')), findsOneWidget);
    expect(find.byKey(const Key('mannequin-shape-acc-beanie')), findsOneWidget);
    expect(find.byKey(const Key('fitting-item-acc-beanie'), skipOffstage: false),
        findsNothing);
    expect(eval0.accessoryLines, contains('头颈已保暖'));

    // 可拖的 OutfitPartView = 真实 DB 件 5 件 + 内置棉帽（R28 起内置配件可拖脱）。
    final draggableIds = tester
        .widgetList<LongPressDraggable<OutfitPartView>>(
          find.byType(LongPressDraggable<OutfitPartView>),
        )
        .map((w) => w.data!.id)
        .toSet();
    expect(draggableIds, {'c2', 'c4', 'c9', 'c14', 's5', 'acc-beanie'});
    expect(draggableIds, contains('acc-beanie'));

    // 点内置行：可选中/拎起；自动展开头部组（真实帽 c15 在列，内置不列）。
    await tapWorn(tester, 'acc-beanie');
    expectSelected(tester, 'acc-beanie', on: true);
    expectGroupOpen(tester, FittingGroup.head);
    expect(item('c15'), findsOneWidget);
    expect(find.byKey(const Key('fitting-item-acc-beanie'), skipOffstage: false),
        findsNothing);
    await tapWorn(tester, 'acc-beanie');
    expectSelected(tester, 'acc-beanie', on: false);
    expectRightClosed();

    // 长按内置行可起拖（R28）：右列出现 drop 高亮；拖到摘要条松手为 no-op，不改状态。
    // 注：完整「内置行 → 右列衣柜脱下」由新增 fitting_accessory_drag_test.dart 覆盖；
    // 这里不把棉帽真脱掉，以保留后续「真实帽替换内置行」的初始套。
    final beanieCenter = tester.getCenter(worn('acc-beanie'));
    final summaryCenter = tester.getCenter(find.byKey(const Key('fitting-summary')));
    final gesture = await tester.startGesture(beanieCenter);
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pump();
    expect(
      find.byKey(const Key('fitting-wardrobe-drop-highlight')),
      findsOneWidget,
      reason: '内置 acc-* 现已可拖，起拖后右列应出现 drop 高亮',
    );
    await gesture.moveTo(summaryCenter);
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(worn('acc-beanie'), findsOneWidget);
    expect(worn('c9'), findsOneWidget);
    expect(
      find.byKey(const Key('fitting-wardrobe-drop-highlight')),
      findsNothing,
    );
    expect(await todayLog(), isNull);
    expect(await itemNames(), isEmpty);

    // 真实针织帽（c15）拖到内置棉帽行：头部同槽按配件同品类（hat）替换。
    await openGroup(tester, FittingGroup.head);
    expectGroupOpen(tester, FittingGroup.head);
    await dragItemTo(tester, 'c15', worn('acc-beanie'));
    expect(worn('c15'), findsOneWidget);
    expect(worn('acc-beanie'), findsNothing);
    expect(find.byKey(const Key('mannequin-shape-acc-beanie')), findsNothing);
    expect(find.byKey(const Key('mannequin-shape-c15')), findsOneWidget);
    expectRightClosed();
    final env = viewOf([...await fullParts(), await part('针织帽', OutfitPartSlot.head, accessory: true)]);
    final eval1 = await evalOf(env);
    expect(eval1.accessoryLines, contains('头颈已保暖'));
    expect(eval1.accessoryLines, contains('手偏冷，建议戴手套'));
    expectSummary(tester, eval1);
    expect(await itemNames(), contains('针织帽'));
    expect((await todayLog())!.isManual, isTrue);

    // 被替换的棉帽是内置件；真实帽 c15 在柜里，内置帽不出现在右栏。
    await openGroup(tester, FittingGroup.head);
    expect(find.byKey(const Key('fitting-item-acc-beanie'), skipOffstage: false),
        findsNothing);
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T18 ═══════════════════════════

  testWidgets('配件：真实帽同品类替换；不同品类（围巾/手套）共存；被换下件回组', (tester) async {
    expect(await addAccessory('针织帽', category: 'hat', warmth: 8), 'c15');
    expect(await addAccessory('毛线帽', category: 'hat', warmth: 9), 'c16');
    expect(await addAccessory('羊绒围巾', category: 'scarf', warmth: 6), 'c17');
    expect(await addAccessory('羊毛手套', category: 'gloves', warmth: 8), 'c18');
    final view = viewOf([
      ...await fullParts(),
      await part('针织帽', OutfitPartSlot.head, accessory: true),
    ]);
    final evalHat = await evalOf(view);
    await pumpRoom(tester, view: view);
    expectSummary(tester, evalHat);
    expect(evalHat.accessoryLines, contains('头颈已保暖'));
    expect(evalHat.accessoryLines, contains('手偏冷，建议戴手套'));

    // 选中针织帽（c15）→ 自动展开头部组：只有 c16 毛线帽可选（c15 已穿）。
    await tapWorn(tester, 'c15');
    expectSelected(tester, 'c15', on: true);
    expectGroupOpen(tester, FittingGroup.head);
    expect(item('c16'), findsOneWidget);
    expect(item('c15', offstage: true), findsNothing);
    expect(item('c17', offstage: true), findsNothing,
        reason: '围巾属配件组，不在头部组');

    // 同品类（帽子）替换：c16 拖到 c15 行 → 毛线帽上身、针织帽回组。
    await dragItemTo(tester, 'c16', worn('c15'));
    expect(worn('c16'), findsOneWidget);
    expect(worn('c15'), findsNothing);
    expectRightClosed();
    expectSelected(tester, 'c15', on: false);
    final envHat9 = viewOf([
      ...await fullParts(),
      await part('毛线帽', OutfitPartSlot.head, accessory: true),
    ]);
    expectSummary(tester, await evalOf(envHat9));
    var names = await itemNames();
    expect(names, contains('毛线帽'));
    expect(names, isNot(contains('针织帽')));
    await openGroup(tester, FittingGroup.head);
    await revealItem(tester, 'c15');
    expect(item('c15'), findsOneWidget, reason: '被换下的针织帽回头部组');
    expect(item('c16', offstage: true), findsNothing);

    // 不同品类共存（1）：围巾拖到空槽行 accessory → 进配件槽。
    await openGroup(tester, FittingGroup.accessory);
    expectGroupOpen(tester, FittingGroup.accessory);
    expect(item('c17'), findsOneWidget);
    expect(item('c18'), findsOneWidget);
    await dragItemTo(tester, 'c17', slotRow(OutfitPartSlot.accessory));
    expect(worn('c17'), findsOneWidget);
    expect(slotRow(OutfitPartSlot.accessory), findsNothing);
    expectRightClosed();
    final envHatScarf = viewOf([
      ...await fullParts(),
      await part('毛线帽', OutfitPartSlot.head, accessory: true),
      await part('羊绒围巾', OutfitPartSlot.accessory, accessory: true),
    ]);
    final evalHatScarf = await evalOf(envHatScarf);
    expect(evalHatScarf.accessoryLines, contains('头颈已保暖'));
    expect(evalHatScarf.accessoryLines, contains('手偏冷，建议戴手套'));
    expectSummary(tester, evalHatScarf);

    // 不同品类共存（2）：手套拖到已穿的围巾行 → 不同品类不替换，共存。
    await openGroup(tester, FittingGroup.accessory);
    expect(item('c18'), findsOneWidget);
    expect(item('c17', offstage: true), findsNothing);
    await dragItemTo(tester, 'c18', worn('c17'));
    expect(worn('c16'), findsOneWidget);
    expect(worn('c17'), findsOneWidget, reason: '围巾与手套不同品类应共存');
    expect(worn('c18'), findsOneWidget);
    expectRightClosed();
    final envAll = viewOf([
      ...await fullParts(),
      await part('毛线帽', OutfitPartSlot.head, accessory: true),
      await part('羊绒围巾', OutfitPartSlot.accessory, accessory: true),
      await part('羊毛手套', OutfitPartSlot.accessory, accessory: true),
    ]);
    final evalAll = await evalOf(envAll);
    expect(evalAll.accessoryLines, contains('头颈已保暖'));
    expect(evalAll.accessoryLines, contains('手已保暖'));
    expectSummary(tester, evalAll);

    names = await itemNames();
    expect(names, containsAll(<String>['毛线帽', '羊绒围巾', '羊毛手套']));
    expect(names, isNot(contains('针织帽')));
    expect((await todayLog())!.isManual, isTrue);
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T19 ═══════════════════════════

  testWidgets('可选配件 rValue=0：卡片「不参与保暖」、穿上不计保暖、可拖回卸下', (tester) async {
    expect(
      await addAccessory('薄手套', category: 'gloves', warmth: 5, rOverride: 0),
      'c15',
    );
    final view = await fullView();
    await pumpRoom(tester, view: view);
    final eval0 = await evalOf(view);
    expectSummary(tester, eval0);
    expect(eval0.accessoryLines, contains('手偏冷，建议戴手套'));

    // 卡片：名称 + 「不参与保暖」+ 配件·配件；不显示「保暖 5」。
    await openGroup(tester, FittingGroup.accessory);
    expectGroupOpen(tester, FittingGroup.accessory);
    final card = item('c15');
    expect(card, findsOneWidget);
    expect(find.descendant(of: card, matching: find.text('薄手套')), findsOneWidget);
    expect(
      find.descendant(of: card, matching: find.text('不参与保暖')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('配件 · 配件')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.textContaining('保暖 5')),
      findsNothing,
    );

    // 拖上：可穿可保存，但 rValue=0 不计保暖 → 摘要与配件行不变（仍 手偏冷）。
    await dragItemTo(tester, 'c15', slotRow(OutfitPartSlot.accessory));
    expect(worn('c15'), findsOneWidget);
    expect(slotRow(OutfitPartSlot.accessory), findsNothing);
    expectRightClosed();
    expectSummary(tester, eval0);
    expect(find.text('手已保暖'), findsNothing);
    expect(find.text('手偏冷，建议戴手套'), findsOneWidget);
    final rows = await db.select(db.outfitItems).get();
    expect(rows.any((r) => r.nameSnapshot == '薄手套' && r.clothingId == 15), isTrue);
    expect((await todayLog())!.isManual, isTrue);

    // 拖回脱下：空槽行/占位回来；摘要/配件行仍不变。
    await dragWornToWardrobe(tester, 'c15');
    expect(worn('c15'), findsNothing);
    expect(slotRow(OutfitPartSlot.accessory), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-accessory')), findsOneWidget);
    expectSummary(tester, eval0);
    await openGroup(tester, FittingGroup.accessory);
    expect(item('c15'), findsOneWidget);
    expect(await itemNames(), isNot(contains('薄手套')));
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T20 ═══════════════════════════

  testWidgets('越规则放行：短袖内层 + 厚羽绒 → 成功 + fitting-rule-* + kManualOutfitHint + 摘要三档', (tester) async {
    final initial = viewOf([
      await part('薄短袖', OutfitPartSlot.upperInner),
      await part('加绒冬裤', OutfitPartSlot.lowerOuter),
      await shoePart('棉靴'),
    ]);
    final evalBefore = await evalOf(initial);
    expect(evalBefore.conclusionLabel, '可能偏冷');
    expect(evalBefore.missing, contains('缺外层'));
    expect(evalBefore.ruleViolations, contains('14℃ 以下短袖太冷'));
    await pumpRoom(tester, view: initial);
    expectSummary(tester, evalBefore);
    expect(find.text(kManualOutfitHint), findsNothing, reason: '加载只展示不弹提示');

    // 拖厚羽绒 c9 到上身区（空外层）→ 放行。
    await openGroup(tester, FittingGroup.upperOuter);
    await dragItemTo(tester, 'c9', find.byKey(const Key('fitting-zone-upper')));

    expect(worn('c9'), findsOneWidget);
    expect(slotRow(OutfitPartSlot.upperOuter), findsNothing);
    expect(find.byKey(const Key('fitting-empty-upperOuter')), findsNothing);
    expect(item('c9', offstage: true), findsNothing);
    expectRightClosed();

    // 摘要：0.42 / 0.57 可能偏冷 + 两条规则（短袖配羽绒 + 14℃ 短袖太冷）+ 提示 SnackBar。
    final after = viewOf([
      await part('薄短袖', OutfitPartSlot.upperInner),
      await part('厚羽绒服', OutfitPartSlot.upperOuter),
      await part('加绒冬裤', OutfitPartSlot.lowerOuter),
      await shoePart('棉靴'),
    ]);
    final evalAfter = await evalOf(after);
    expect(evalAfter.conclusionLabel, '可能偏冷');
    expect(evalAfter.rNeed, closeTo(0.56625, 1e-9), reason: '−0.06 新标准（旧 0.62625）');
    expect(evalAfter.warmthLine, '保暖 0.42 / 需要 0.57 clo');
    expect(evalAfter.ruleViolations,
        containsAll(<String>['短袖配羽绒，胳膊会冻着', '14℃ 以下短袖太冷']));
    expect(evalAfter.missing, isEmpty);
    expectSummary(tester, evalAfter);
    expect(find.byKey(const Key('fitting-rule-短袖配羽绒，胳膊会冻着')), findsOneWidget);
    expect(find.byKey(const Key('fitting-rule-14℃ 以下短袖太冷')), findsOneWidget);
    expect(find.text(kManualOutfitHint), findsOneWidget);

    // 越规则仍落库。
    final log = await todayLog();
    expect(log, isNotNull);
    expect(log!.isManual, isTrue);
    expect(await itemNames(), contains('厚羽绒服'));
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T21 ═══════════════════════════

  testWidgets('摘要三档：偏冷（短袖+薄裤）/正好（−10℃ 推荐套）/可能偏热（20℃ 推荐+厚羽绒）；推荐套入口与 evaluateFitting 一致', (tester) async {
    // (a) 偏冷：−10℃ 只穿 薄短袖 + 薄裤子 + 帆布鞋 → 0.09 / 0.57 可能偏冷。
    final cold = viewOf([
      await part('薄短袖', OutfitPartSlot.upperInner),
      await part('薄裤子', OutfitPartSlot.lowerOuter),
      await shoePart('帆布鞋'),
    ]);
    final evalCold = await evalOf(cold);
    expect(evalCold.conclusionLabel, '可能偏冷');
    expect(evalCold.rNeed, closeTo(0.56625, 1e-9),
        reason: '−0.06：−10℃ 躯干需求 0.56625（旧 0.62625）');
    expect(evalCold.rWear, closeTo(0.08586515625, 1e-9));
    expect(evalCold.warmthLine, '保暖 0.09 / 需要 0.57 clo');
    expect(evalCold.suggestion, '上身偏薄，建议加一件');
    expect(evalCold.missing, contains('缺外层'));
    expect(evalCold.ruleViolations, contains('14℃ 以下短袖太冷'));
    await pumpRoom(tester, view: cold);
    expectSummary(tester, evalCold);
    expect(find.text('可能偏冷'), findsOneWidget);
    expect(find.text('保暖 0.09 / 需要 0.57 clo'), findsOneWidget);
    expect(find.text('缺外层'), findsOneWidget);
    expect(find.text('头颈偏薄，建议戴帽子或围巾'), findsOneWidget);
    expect(find.text('手偏冷，建议戴手套'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // (b) 正好：−10℃ 与首页同口径的推荐套（薄长袖+卫衣+小羽绒+加绒冬裤+内置+棉靴）。
    final rec = await recommendedView();
    final evalRight = await evalOf(rec);
    expect(evalRight.conclusionLabel, '正好');
    expect(evalRight.rNeed, closeTo(0.28, 1e-9),
        reason: '−0.06：−10℃ 满套绑定腿需求 0.28（旧 0.63）');
    expect(evalRight.warmthLine, '保暖 0.36 / 需要 0.28 clo');
    expect(evalRight.suggestion, '刚刚好，按当前天气不用调整');
    expect(evalRight.missing, isEmpty);
    expect(evalRight.ruleViolations, isEmpty);
    expect(evalRight.accessoryLines, contains('头颈已保暖'));
    expect(evalRight.accessoryLines, contains('手已保暖'));
    await pumpRoom(tester, view: rec);
    expectSummary(tester, evalRight);
    expect(find.text('正好'), findsOneWidget);
    expect(find.text('可能偏冷'), findsNothing);
    expect(find.text('可能偏热'), findsNothing);
    expect(find.text('刚刚好，按当前天气不用调整'), findsOneWidget);
    expect(find.byKey(const Key('fitting-missing')), findsNothing);
    expectRightClosed();
    expect(find.byKey(const Key('fitting-selected-c8')), findsNothing);
    expect(tester.takeException(), isNull);

    // (c) 可能偏热：20℃ 推荐套（薄长袖+薄裤子+棒球帽+墨镜+帆布鞋）+ 厚羽绒 → 0.49 / 0.11。
    final rec20 = await recommendedView(feels: 20, temp: 22);
    final evalWarm0 = await evalOf(rec20, feels: 20, temp: 22);
    expect(evalWarm0.conclusionLabel, '正好');
    expect(evalWarm0.rNeed, closeTo(0.10625, 1e-9),
        reason: '−0.06：20℃ 躯干需求 0.10625（旧 0.16625）');
    expect(evalWarm0.warmthLine, '保暖 0.15 / 需要 0.11 clo');
    await pumpRoom(tester, view: rec20, feels: 20, temp: 22);
    expectSummary(tester, evalWarm0);
    expect(find.text('正好'), findsOneWidget);

    final c9Part = await part('厚羽绒服', OutfitPartSlot.upperOuter);
    await openGroup(tester, FittingGroup.upperOuter);
    await dragItemTo(tester, 'c9', find.byKey(const Key('fitting-zone-upper')));
    expect(worn('c9'), findsOneWidget);
    expectRightClosed();

    final expectedWarm = viewOf([
      ...rec20.parts.where((p) => p.slot != OutfitPartSlot.upperOuter),
      c9Part,
    ], feels: 20);
    final evalWarm1 = await evalOf(expectedWarm, feels: 20, temp: 22);
    expect(evalWarm1.conclusionLabel, '可能偏热');
    expect(evalWarm1.rNeed, closeTo(0.10625, 1e-9));
    expect(evalWarm1.suggestion, '上身偏厚，可以减一件');
    expect(evalWarm1.ruleViolations, contains('20℃ 以上不用穿羽绒'));
    expectSummary(tester, evalWarm1);
    expect(find.text('可能偏热'), findsOneWidget);
    expect(find.text('上身偏厚，可以减一件'), findsOneWidget);
    expect(find.textContaining('20℃ 以上不用穿羽绒'), findsOneWidget);
    expect(find.text(kManualOutfitHint), findsOneWidget);

    final log = await todayLog();
    expect(log, isNotNull);
    expect(log!.isManual, isTrue);
    expect(log.rNeed, closeTo(0.10625, 1e-9));
    expect(log.rWear, closeTo(evalWarm1.rWear, 1e-9));
    expect(await itemNames(), contains('厚羽绒服'));
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T22 ═══════════════════════════

  testWidgets('锁定只读：hint 精确、无 Draggable/DragTarget/高亮；点选拎起+浏览子衣柜只读；拖不动不写库', (tester) async {
    final view = await fullView();
    await OutfitRepository(db).saveLock(day: now, view: view);
    await pumpRoom(tester, view: view);
    expect(tester.takeException(), isNull);

    // 锁定徽标 + 精确提示文案。
    expect(find.byKey(const Key('fitting-lock-badge')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('fitting-lock-hint'))).data,
      '已锁定，暂不能拖拽换装',
    );
    expect(find.text('已锁定，暂不能拖拽换装'), findsOneWidget);
    expect(find.text('已锁定：解锁后才能拖拽换装'), findsOneWidget);

    // 禁拖：无任何 Draggable / DragTarget；无拖拽高亮。
    expect(find.byType(LongPressDraggable<FittingItem>), findsNothing);
    expect(find.byType(LongPressDraggable<OutfitPartView>), findsNothing);
    expect(find.byType(DragTarget<FittingItem>), findsNothing);
    expect(find.byType(DragTarget<OutfitPartView>), findsNothing);
    expect(find.byKey(const Key('fitting-highlight-upper')), findsNothing);
    expect(find.byKey(const Key('fitting-wardrobe-drop-highlight')), findsNothing);

    // 点已穿行仍可拎起；点门 → 类别只读浏览 → 子衣柜只读浏览（卡片仍在，无 Draggable）。
    await tapWorn(tester, 'c9');
    expectSelected(tester, 'c9', on: true);
    expectGroupOpen(tester, FittingGroup.upperOuter);
    expect(find.byType(DragTarget<FittingItem>), findsNothing);
    expect(find.byType(DragTarget<OutfitPartView>), findsNothing);
    await revealItem(tester, 'c5');
    expect(item('c5'), findsOneWidget, reason: '锁定时仍可浏览右栏卡片（只读）');
    expect(find.byType(LongPressDraggable<FittingItem>), findsNothing);
    expectSummary(tester, await evalOf(view));

    // back → categories → 其它类别 → close：选中/拎起保留。
    await tester.tap(find.byKey(const Key('fitting-wardrobe-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fitting-wardrobe-categories')), findsOneWidget);
    expectSelected(tester, 'c9', on: true);
    await tester.tap(find.byKey(const Key('fitting-group-shoe')));
    await tester.pumpAndSettle();
    expectGroupOpen(tester, FittingGroup.shoe);
    expectSelected(tester, 'c9', on: true);
    await tester.tap(find.byKey(const Key('fitting-wardrobe-close')));
    await tester.pumpAndSettle();
    expectRightClosed();
    expectSelected(tester, 'c9', on: true);
    expect(find.byType(DragTarget<FittingItem>), findsNothing);
    expect(find.byType(DragTarget<OutfitPartView>), findsNothing);

    // 长按卡片拖向模型：无高亮、无拒绝、不变、不写库。
    await openGroup(tester, FittingGroup.upperOuter);
    final from = tester.getCenter(item('c5'));
    final to = tester.getCenter(find.byKey(const Key('fitting-zone-upper')));
    final g1 = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pump();
    expect(find.byKey(const Key('fitting-highlight-upper')), findsNothing);
    await g1.moveTo(to);
    await tester.pump(const Duration(milliseconds: 120));
    await g1.up();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fitting-highlight-upper')), findsNothing);
    expect(find.textContaining('不能放到'), findsNothing);
    expect(worn('c9'), findsOneWidget);
    expect(worn('c5'), findsNothing);
    expect(item('c5', offstage: true), findsOneWidget);
    expectSummary(tester, await evalOf(view));
    expect(await todayLog(), isNull);
    expect(await itemNames(), isEmpty);

    // 长按已穿行拖向右栏：无 drop 高亮、不卸下、不写库。
    await tapWorn(tester, 'c9'); // 取消选中并收右栏
    expectSelected(tester, 'c9', on: false);
    expectRightClosed();
    final g2 = await tester.startGesture(tester.getCenter(worn('c9')));
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pump();
    expect(
      find.byKey(const Key('fitting-wardrobe-drop-highlight')),
      findsNothing,
    );
    await g2.moveTo(tester.getCenter(find.byKey(const Key('fitting-wardrobe'))));
    await tester.pump(const Duration(milliseconds: 120));
    await g2.up();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('fitting-wardrobe-drop-highlight')),
      findsNothing,
    );
    expect(worn('c9'), findsOneWidget);
    expect(slotRow(OutfitPartSlot.upperOuter), findsNothing);
    expect(await todayLog(), isNull);
    expect(await itemNames(), isEmpty);
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T23 ═══════════════════════════

  testWidgets('定位 focusPart 在套内：初始 selected/lifted/group/标签/高亮（含只传 focusPart）', (tester) async {
    final view = await fullView();
    final outer = view.parts.firstWhere((p) => p.id == 'c9');

    // 同时传 focusPart + focusSlot。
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
      reason: '焦点高亮覆盖 upper 落点区',
    );
    expectSelected(tester, 'c9', on: true);
    expectSelected(tester, 'c2', on: false);
    expectGroupOpen(tester, FittingGroup.upperOuter);
    for (final id in const ['c5', 'c6', 'c8']) {
      await revealItem(tester, id);
      expect(item(id), findsOneWidget);
    }
    expect(item('c9', offstage: true), findsNothing);
    expect(worn('c9'), findsOneWidget);

    // 只传 focusPart（首页长按模型进入的另一种调用）：槽位从部件推导，行为一致。
    await pumpRoom(tester, view: view, focusPart: outer);
    expect(tester.takeException(), isNull);
    expect(
      tester.widget<Text>(find.byKey(const Key('fitting-focus-label'))).data,
      '定位：上身外层',
    );
    expect(
      tester.getRect(find.byKey(const Key('fitting-focus-highlight'))),
      tester.getRect(find.byKey(const Key('fitting-zone-upper'))),
    );
    expectSelected(tester, 'c9', on: true);
    expectGroupOpen(tester, FittingGroup.upperOuter);
    expect(find.byKey(const Key('fitting-group-title')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T24 ═══════════════════════════

  testWidgets('定位 focusSlot / focusPart 不在套内：无 lift、按槽展开 group、标签/高亮（鞋/上外）', (tester) async {
    final view = await fullView();
    final notWorn = await part('小羽绒外套', OutfitPartSlot.upperOuter);

    // (a) focusPart 不在套内（c8 未穿）且无 focusSlot → 槽位从 focusPart 推导为
    // 上身外层；无选中/拎起、展开上身外层组、标签/高亮按该槽。
    await pumpRoom(tester, view: view, focusPart: notWorn);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('fitting-focus-label')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('fitting-focus-label'))).data,
      '定位：上身外层',
    );
    expect(
      tester.getRect(find.byKey(const Key('fitting-focus-highlight'))),
      tester.getRect(find.byKey(const Key('fitting-zone-upper'))),
    );
    expect(find.byKey(const Key('fitting-selected-c8')), findsNothing);
    expect(find.byKey(const Key('fitting-lifted-c8')), findsNothing);
    expect(find.byKey(const Key('fitting-selected-c9')), findsNothing);
    expect(find.byKey(const Key('fitting-lifted-c9')), findsNothing);
    expect(find.byKey(const Key('fitting-lifted-c2')), findsNothing);
    expectGroupOpen(tester, FittingGroup.upperOuter);
    expect(item('c8'), findsOneWidget, reason: '未穿的 c8 应在右栏');
    expect(item('c9', offstage: true), findsNothing);

    // (b) 只传 focusSlot=shoe → 无选中/拎起；展开鞋组；标签「定位：鞋」；feet 高亮。
    await pumpRoom(tester, view: view, focusSlot: OutfitPartSlot.shoe);
    expect(tester.takeException(), isNull);
    expect(
      tester.widget<Text>(find.byKey(const Key('fitting-focus-label'))).data,
      '定位：鞋',
    );
    expect(
      tester.getRect(find.byKey(const Key('fitting-focus-highlight'))),
      tester.getRect(find.byKey(const Key('fitting-zone-feet'))),
    );
    for (final id in const ['c2', 'c4', 'c9', 'c14', 's5']) {
      expect(find.byKey(Key('fitting-lifted-$id')), findsNothing);
      expect(find.byKey(Key('fitting-selected-$id')), findsNothing);
    }
    expectGroupOpen(tester, FittingGroup.shoe);
    for (final id in const ['s1', 's2', 's3', 's4', 's6']) {
      await revealItem(tester, id);
      expect(item(id), findsOneWidget);
    }
    expect(item('s5', offstage: true), findsNothing);

    // (c) focusPart 不在套内 + focusSlot=shoe：按 focusSlot 展开（鞋组），仍无拎起。
    await pumpRoom(
      tester,
      view: view,
      focusPart: notWorn,
      focusSlot: OutfitPartSlot.shoe,
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.widget<Text>(find.byKey(const Key('fitting-focus-label'))).data,
      '定位：鞋',
    );
    expect(
      tester.getRect(find.byKey(const Key('fitting-focus-highlight'))),
      tester.getRect(find.byKey(const Key('fitting-zone-feet'))),
    );
    expectGroupOpen(tester, FittingGroup.shoe);
    expect(find.byKey(const Key('fitting-selected-c8')), findsNothing);
    expect(find.byKey(const Key('fitting-lifted-c8')), findsNothing);
    expect(find.byKey(const Key('fitting-lifted-c9')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T25 ═══════════════════════════

  testWidgets('持久化：拖换后 is_manual=1 + 明细 + invalidate；新 ProviderScope 重启仍在', (tester) async {
    final view = await fullView();
    final container = await pumpRoom(tester, view: view);

    // 改之前：今天没有手动方案。
    expect(await container.read(manualOutfitProvider.future), isNull);

    // 拖换：厚裤子换下加绒冬裤。
    await tapWorn(tester, 'c14');
    await dragItemTo(tester, 'c12', worn('c14'));
    expect(worn('c12'), findsOneWidget);
    expect(worn('c14'), findsNothing);
    expectRightClosed();

    final changed = viewOf([
      await part('薄长袖', OutfitPartSlot.upperInner),
      await part('卫衣', OutfitPartSlot.upperMid),
      await part('厚羽绒服', OutfitPartSlot.upperOuter),
      await part('厚裤子', OutfitPartSlot.lowerOuter),
      await shoePart('棉靴'),
    ]);
    final eval1 = await evalOf(changed);

    // DB：手动行 + rNeed/rWear（−0.06 新标准）+ 明细 + 鞋。
    final row = await db.select(db.outfits).getSingle();
    expect(row.isManual, isTrue);
    expect(row.rNeed, closeTo(eval1.rNeed, 1e-9));
    expect(row.rNeed, closeTo(0.28, 1e-9));
    expect(row.rWear, closeTo(eval1.rWear, 1e-9));
    final names = await itemNames();
    expect(names, contains('厚裤子'));
    expect(names, isNot(contains('加绒冬裤')));
    expect(await shoeNames(), contains('棉靴'));

    // 保存成功后 invalidate manualOutfitProvider → 重读拿到新手动套。
    final manual = await container.read(manualOutfitProvider.future);
    expect(manual, isNotNull);
    expect(manual!.isManual, isTrue);
    expect(manual.parts.any((p) => p.id == 'c12'), isTrue);
    expect(manual.parts.any((p) => p.id == 'c14'), isFalse);

    // 重启（新 ProviderScope）：用持久化的手动套重新打开试衣间，内容/摘要一致。
    final restored = await OutfitRepository(db).manualView(now);
    expect(restored, isNotNull);
    await pumpRoom(tester, view: restored!);
    expect(tester.takeException(), isNull);
    expect(worn('c12'), findsOneWidget);
    expect(worn('c14'), findsNothing);
    expect(slotRow(OutfitPartSlot.lowerOuter), findsNothing);
    expectSummary(tester, await evalOf(restored));
    expect(find.text('可能偏冷'), findsOneWidget);

    // 右栏：c14 回列可再穿；c12 已穿不列。
    await openGroup(tester, FittingGroup.lower);
    await revealItem(tester, 'c14');
    expect(item('c14'), findsOneWidget);
    expect(item('c12', offstage: true), findsNothing);
    expect(await itemNames(), isNot(contains('加绒冬裤')));
    expect((await todayLog())!.isManual, isTrue);
  });

  // ═══════════════════════════ T26 ═══════════════════════════

  testWidgets('保存失败回滚（模型区拖放）：模型/摘要/右栏/DB 不变 + 失败提示', (tester) async {
    final view = await fullView();
    final repo = _FailingOutfitRepository(db);
    final container = await pumpRoom(tester, view: view, outfitRepository: repo);
    final eval0 = await evalOf(view);
    final before = summaryTexts(tester);
    expectSummary(tester, eval0);

    // 右栏件小羽绒 c8 → 上身区（替换厚羽绒 c9）：保存抛错 → 回滚。
    await openGroup(tester, FittingGroup.upperOuter);
    await dragItemTo(tester, 'c8', find.byKey(const Key('fitting-zone-upper')));

    // 回滚：仍是 c9 穿着、c8 回右栏、摘要恢复；失败提示出现；不弹 kManualOutfitHint。
    expect(worn('c9'), findsOneWidget);
    expect(worn('c8'), findsNothing);
    expect(find.byKey(const Key('fitting-empty-upperOuter')), findsNothing);
    expect(item('c8'), findsOneWidget);
    expect(item('c9', offstage: true), findsNothing);
    expect(summaryTexts(tester), before);
    expect(find.text('正好'), findsOneWidget);
    expect(find.text('可能偏冷'), findsNothing);
    expect(find.text('换装没成功，请再试一次'), findsOneWidget);
    expect(find.text(kManualOutfitHint), findsNothing);
    expect(groupOpenNow(tester, FittingGroup.upperOuter), isTrue,
        reason: '失败回滚后右栏回到拖放前（group 展开）');
    expect(find.byKey(const Key('fitting-selected-c9')), findsNothing);

    // DB 无变化：没有手动行 / 没有明细；manualOutfitProvider 仍为空。
    await expectNoManualWrite();
    expect(await container.read(manualOutfitProvider.future), isNull);
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T27 ═══════════════════════════

  testWidgets('保存失败回滚（已选中后拖换失败）：选中/拎起/右栏回到拖放前', (tester) async {
    final view = await fullView();
    final repo = _FailingOutfitRepository(db);
    await pumpRoom(tester, view: view, outfitRepository: repo);
    final eval0 = await evalOf(view);
    final before = summaryTexts(tester);

    // 先选中 c9（拎起 + 自动展开上身外层组），再拖 c5 到 c9 行 → 保存失败。
    await tapWorn(tester, 'c9');
    expectSelected(tester, 'c9', on: true);
    expectGroupOpen(tester, FittingGroup.upperOuter);
    await dragItemTo(tester, 'c5', worn('c9'));

    // 回滚：模型仍 c9；选中/拎起保留；右栏仍在上身外层组；摘要恢复；失败提示。
    expect(worn('c9'), findsOneWidget);
    expect(worn('c5'), findsNothing);
    expect(item('c5'), findsOneWidget, reason: '失败后 c5 仍在右栏');
    expect(find.text('换装没成功，请再试一次'), findsOneWidget);
    expect(find.text(kManualOutfitHint), findsNothing);
    expectSelected(tester, 'c9', on: true);
    expectGroupOpen(tester, FittingGroup.upperOuter);
    expect(summaryTexts(tester), before);
    expectSummary(tester, eval0);
    await expectNoManualWrite();
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T28 ═══════════════════════════

  testWidgets('无天气：提示、不评估、仍可拖放保存；天气抛错同样降级', (tester) async {
    final view = await fullView();
    final recording = _RecordingOutfitRepository(db);
    await pumpRoom(
      tester,
      view: view,
      noWeather: true,
      outfitRepository: recording,
    );
    expect(tester.takeException(), isNull);

    expect(
      tester.widget<Text>(find.byKey(const Key('fitting-no-weather'))).data,
      '暂无天气数据，无法评估冷热；仍可换装并保存',
    );
    expect(find.byKey(const Key('fitting-conclusion')), findsNothing);
    expect(find.byKey(const Key('fitting-warmth-line')), findsNothing);
    expect(find.text('正好'), findsNothing);
    expect(find.byKey(const Key('fitting-done-button')), findsOneWidget);

    // 仍可拖放保存：厚裤子换下加绒冬裤；保存的是手动方案且 fitLabel 留空。
    await tapWorn(tester, 'c14');
    await dragItemTo(tester, 'c12', worn('c14'));
    expect(worn('c12'), findsOneWidget);
    expect(worn('c14'), findsNothing);
    expect(find.byKey(const Key('fitting-no-weather')), findsOneWidget);
    expect(find.byKey(const Key('fitting-warmth-line')), findsNothing);
    expect(find.text(kManualOutfitHint), findsNothing,
        reason: '无天气不评估规则，不弹提示');

    final log = await todayLog();
    expect(log, isNotNull);
    expect(log!.isManual, isTrue);
    expect(await itemNames(), contains('厚裤子'));
    expect(recording.saved, hasLength(1));
    final saved = recording.saved.single;
    expect(saved.fitLabel, isEmpty, reason: '无天气时 fitLabel 留空');
    expect(saved.isManual, isTrue);
    expect(saved.manualHint, kManualOutfitHint);
    expect(saved.parts.any((p) => p.id == 'c12'), isTrue);
    expect(saved.parts.any((p) => p.id == 'c14'), isFalse);

    // 天气读取抛异常：同样降级为「无天气」，不崩、仍可打开/换装。
    await pumpRoom(tester, view: view, weatherThrows: true);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('fitting-no-weather')), findsOneWidget);
    expect(find.byKey(const Key('fitting-done-button')), findsOneWidget);
    expect(find.byKey(const Key('fitting-zone-upper')), findsOneWidget);
    expect(find.byKey(const Key('fitting-middle-list')), findsOneWidget);
  });

  // ═══════════════════════════ T29 ═══════════════════════════

  testWidgets('全空：9 空槽行 + 9 空占位；拖薄长袖进 upper → 上内层行出现、摘要重算', (tester) async {
    final view = viewOf(const []);
    final eval0 = await evalOf(view);
    expect(eval0.conclusionLabel, '可能偏冷');
    expect(eval0.missing, ['缺上衣', '缺下装', '缺鞋']);
    expect(eval0.suggestion, '缺上衣、缺下装，先穿上再判断冷热');
    expect(eval0.rNeed, closeTo(0.56625, 1e-9));
    expect(eval0.warmthLine, '保暖 0.00 / 需要 0.57 clo');
    await pumpRoom(tester, view: view);
    expect(tester.takeException(), isNull);

    for (final slot in OutfitPartSlot.values) {
      expect(find.byKey(Key('fitting-empty-${slot.name}')), findsOneWidget,
          reason: '全空时 ${slot.name} 应有空槽占位');
      expect(slotRow(slot), findsOneWidget, reason: '全空时 ${slot.name} 应有空槽行');
    }
    expect(
      tester.widget<Text>(find.byKey(const Key('fitting-worn-count'))).data,
      '0',
    );
    expect(find.byType(LongPressDraggable<OutfitPartView>), findsNothing);
    expectSummary(tester, eval0);
    expect(find.text('缺上衣、缺下装、缺鞋'), findsOneWidget);
    expect(find.text('缺上衣、缺下装，先穿上再判断冷热'), findsOneWidget);
    expect(find.text('可能偏冷'), findsOneWidget);

    // 上内层组：薄短袖 c1 / 薄长袖 c2 / 保暖秋衣 c3 / 卫衣 c4。
    await openGroup(tester, FittingGroup.upperInner);
    for (final id in const ['c1', 'c2', 'c3', 'c4']) {
      await revealItem(tester, id);
      expect(item(id), findsOneWidget);
    }

    // 拖薄长袖 c2 到上身区：落空的内层 → 穿上。
    await dragItemTo(tester, 'c2', find.byKey(const Key('fitting-zone-upper')));
    expect(worn('c2'), findsOneWidget);
    expect(slotRow(OutfitPartSlot.upperInner), findsNothing);
    expect(find.byKey(const Key('fitting-empty-upperInner')), findsNothing);
    for (final slot in const [
      OutfitPartSlot.upperMid,
      OutfitPartSlot.upperOuter,
      OutfitPartSlot.upperShell,
      OutfitPartSlot.lowerInner,
      OutfitPartSlot.lowerOuter,
      OutfitPartSlot.shoe,
      OutfitPartSlot.head,
      OutfitPartSlot.accessory,
    ]) {
      expect(slotRow(slot), findsOneWidget, reason: '${slot.name} 仍为空槽行');
      expect(find.byKey(Key('fitting-empty-${slot.name}')), findsOneWidget);
    }
    expectRightClosed();

    // 摘要即时重算：0.15 / 0.57，缺外层/缺下装/缺鞋；建议按缺核心件给。
    final after = viewOf([await part('薄长袖', OutfitPartSlot.upperInner)]);
    final eval1 = await evalOf(after);
    expect(eval1.conclusionLabel, '可能偏冷');
    expect(eval1.rWear, closeTo(0.154528125, 1e-9));
    expect(eval1.warmthLine, '保暖 0.15 / 需要 0.57 clo');
    expect(eval1.missing, ['缺外层', '缺下装', '缺鞋']);
    expect(eval1.suggestion, '缺下装，先穿上再判断冷热');
    expectSummary(tester, eval1);
    expect(find.text('缺外层、缺下装、缺鞋'), findsOneWidget);
    expect(find.text('缺下装，先穿上再判断冷热'), findsOneWidget);

    // 写库：手动方案 + 明细含薄长袖。
    final log = await todayLog();
    expect(log, isNotNull);
    expect(log!.isManual, isTrue);
    expect(await itemNames(), contains('薄长袖'));
    await openGroup(tester, FittingGroup.upperInner);
    expect(item('c2', offstage: true), findsNothing);
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T30 ═══════════════════════════

  testWidgets('上衣穿/叠：薄长袖→内层、卫衣→中层自动落位；摘要/DB/layer 同步', (tester) async {
    final initial = viewOf([
      await part('加绒冬裤', OutfitPartSlot.lowerOuter),
      await shoePart('棉靴'),
    ]);
    final eval0 = await evalOf(initial);
    expect(eval0.missing, ['缺上衣']);
    expect(eval0.suggestion, '缺上衣，先穿上再判断冷热');
    expect(eval0.warmthLine, '保暖 0.00 / 需要 0.57 clo');
    await pumpRoom(tester, view: initial);
    expect(slotRow(OutfitPartSlot.upperInner), findsOneWidget);
    expect(slotRow(OutfitPartSlot.upperMid), findsOneWidget);
    expect(slotRow(OutfitPartSlot.upperOuter), findsOneWidget);
    expectSummary(tester, eval0);

    // 第一件：薄长袖 c2 → 内层空 → 内层。
    await openGroup(tester, FittingGroup.upperInner);
    await dragItemTo(tester, 'c2', find.byKey(const Key('fitting-zone-upper')));
    expect(worn('c2'), findsOneWidget);
    expect(slotRow(OutfitPartSlot.upperInner), findsNothing);
    expect(slotRow(OutfitPartSlot.upperMid), findsOneWidget);
    expect(slotRow(OutfitPartSlot.upperOuter), findsOneWidget);
    expectRightClosed();
    final afterFirst = viewOf([
      await part('薄长袖', OutfitPartSlot.upperInner),
      await part('加绒冬裤', OutfitPartSlot.lowerOuter),
      await shoePart('棉靴'),
    ]);
    final eval1 = await evalOf(afterFirst);
    expect(eval1.warmthLine, '保暖 0.15 / 需要 0.57 clo');
    expect(eval1.missing, ['缺外层']);
    expect(eval1.suggestion, '上身偏薄，建议加一件');
    expectSummary(tester, eval1);
    expect(await itemNames(), contains('薄长袖'));

    // 第二件：卫衣 c4（长袖 base）→ 内层已占、中层空 → 中层（不替换内层）。
    await openGroup(tester, FittingGroup.upperInner);
    await dragItemTo(tester, 'c4', find.byKey(const Key('fitting-zone-upper')));
    expect(worn('c2'), findsOneWidget);
    expect(worn('c4'), findsOneWidget);
    expect(slotRow(OutfitPartSlot.upperMid), findsNothing);
    expect(slotRow(OutfitPartSlot.upperOuter), findsOneWidget);
    expect(item('c4', offstage: true), findsNothing);
    expectRightClosed();
    final afterSecond = viewOf([
      await part('薄长袖', OutfitPartSlot.upperInner),
      await part('卫衣', OutfitPartSlot.upperMid),
      await part('加绒冬裤', OutfitPartSlot.lowerOuter),
      await shoePart('棉靴'),
    ]);
    final eval2 = await evalOf(afterSecond);
    expect(eval2.warmthLine, '保暖 0.33 / 需要 0.57 clo');
    expect(eval2.missing, ['缺外层']);
    expectSummary(tester, eval2);
    expect(tester.getTopLeft(worn('c2')).dy,
        lessThan(tester.getTopLeft(worn('c4')).dy));

    // 分层顺序含内层+中层；DB 明细：薄长袖 upper/layer0，卫衣 upper/layer1。
    final layerOrder = tester
        .widget<Text>(find.byKey(const Key('fitting-layer-order')))
        .data!;
    expect(layerOrder, contains('内层'));
    expect(layerOrder, contains('中层'));
    final names = await itemNames();
    expect(names, containsAll(<String>['薄长袖', '卫衣']));
    final rows = await db.select(db.outfitItems).get();
    final c2Row = rows.firstWhere((r) => r.nameSnapshot == '薄长袖');
    final c4Row = rows.firstWhere((r) => r.nameSnapshot == '卫衣');
    expect(c2Row.slot, ClothingSlot.upper);
    expect(c2Row.layer, 0);
    expect(c4Row.slot, ClothingSlot.upper);
    expect(c4Row.layer, 1);
    expect((await todayLog())!.isManual, isTrue);
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T31 ═══════════════════════════

  testWidgets('下半身与头/配件落点：裤子→lower、鞋→feet、真实帽→head、围巾→accessory', (tester) async {
    expect(await addAccessory('针织帽', category: 'hat', warmth: 8), 'c15');
    expect(await addAccessory('羊绒围巾', category: 'scarf', warmth: 6), 'c16');
    final initial = viewOf([
      await part('薄长袖', OutfitPartSlot.upperInner),
      await part('卫衣', OutfitPartSlot.upperMid),
      await part('厚羽绒服', OutfitPartSlot.upperOuter),
    ]);
    final eval0 = await evalOf(initial);
    expect(eval0.missing, ['缺下装', '缺鞋']);
    expect(eval0.suggestion, '缺下装，先穿上再判断冷热');
    expect(eval0.rNeed, closeTo(0.28, 1e-9));
    expect(eval0.warmthLine, '保暖 0.00 / 需要 0.28 clo');
    await pumpRoom(tester, view: initial);
    expectSummary(tester, eval0);
    for (final slot in const [
      OutfitPartSlot.upperShell,
      OutfitPartSlot.lowerInner,
      OutfitPartSlot.lowerOuter,
      OutfitPartSlot.shoe,
      OutfitPartSlot.head,
      OutfitPartSlot.accessory,
    ]) {
      expect(slotRow(slot), findsOneWidget);
      expect(find.byKey(Key('fitting-empty-${slot.name}')), findsOneWidget);
    }

    // 下装：c14 加绒冬裤 → lower 区（空下装槽）。
    await openGroup(tester, FittingGroup.lower);
    await dragItemTo(tester, 'c14', find.byKey(const Key('fitting-zone-lower')));
    expect(worn('c14'), findsOneWidget);
    expect(slotRow(OutfitPartSlot.lowerOuter), findsNothing);
    expect(find.byKey(const Key('fitting-empty-lowerOuter')), findsNothing);
    expect(slotRow(OutfitPartSlot.lowerInner), findsOneWidget);

    // 鞋：s5 棉靴 → feet 区（空鞋槽）。
    await openGroup(tester, FittingGroup.shoe);
    await dragItemTo(tester, 's5', find.byKey(const Key('fitting-zone-feet')));
    expect(worn('s5'), findsOneWidget);
    expect(slotRow(OutfitPartSlot.shoe), findsNothing);
    expect(find.byKey(const Key('fitting-empty-shoe')), findsNothing);
    expect(await shoeNames(), contains('棉靴'));
    expectSummary(tester, await evalOf(await fullView()));

    // 真实帽：c15 针织帽 → head 区（空 head 槽）。
    await openGroup(tester, FittingGroup.head);
    await dragItemTo(tester, 'c15', find.byKey(const Key('fitting-zone-head')));
    expect(worn('c15'), findsOneWidget);
    expect(slotRow(OutfitPartSlot.head), findsNothing);
    expect(find.byKey(const Key('fitting-empty-head')), findsNothing);
    final withHat = viewOf([
      ...await fullParts(),
      await part('针织帽', OutfitPartSlot.head, accessory: true),
    ]);
    final evalHat = await evalOf(withHat);
    expect(evalHat.accessoryLines, contains('头颈已保暖'));
    expect(evalHat.accessoryLines, contains('手偏冷，建议戴手套'));
    expectSummary(tester, evalHat);

    // 真实围巾：c16 → accessory 区（整张画布兜底；落 accessory 槽，与帽共存）。
    await openGroup(tester, FittingGroup.accessory);
    await dragItemTo(
      tester,
      'c16',
      find.byKey(const Key('fitting-zone-accessory')),
    );
    expect(worn('c15'), findsOneWidget);
    expect(worn('c16'), findsOneWidget);
    expect(slotRow(OutfitPartSlot.accessory), findsNothing);
    expect(find.byKey(const Key('fitting-empty-accessory')), findsNothing);
    expectRightClosed();

    final withScarf = viewOf([
      ...await fullParts(),
      await part('针织帽', OutfitPartSlot.head, accessory: true),
      await part('羊绒围巾', OutfitPartSlot.accessory, accessory: true),
    ]);
    final evalAll = await evalOf(withScarf);
    expect(evalAll.conclusionLabel, '正好');
    expect(evalAll.missing, isEmpty);
    expect(evalAll.accessoryLines, contains('头颈已保暖'));
    expect(evalAll.accessoryLines, contains('手偏冷，建议戴手套'));
    expect(find.byKey(const Key('fitting-missing')), findsNothing);
    expectSummary(tester, evalAll);

    final names = await itemNames();
    expect(names, containsAll(<String>['加绒冬裤', '针织帽', '羊绒围巾']));
    expect((await todayLog())!.isManual, isTrue);
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T32 ═══════════════════════════

  testWidgets('高亮（衣柜件）：只亮兼容区、rect=zone、拖拽前后几何不变、松手消失；鞋换棉靴', (tester) async {
    final view = await fullView();
    await pumpRoom(tester, view: view);
    await openGroup(tester, FittingGroup.upperOuter);

    Map<FittingZone, Rect> zoneRects() => {
      for (final z in kFittingZoneOrder)
        z: tester.getRect(find.byKey(Key('fitting-zone-${z.name}'))),
    };
    final before = zoneRects();

    // 小羽绒 c8（外层，只能放上身）：起拖后只有 upper 高亮。
    final g = await startItemDrag(tester, 'c8');
    expect(find.byKey(const Key('fitting-highlight-upper')), findsOneWidget);
    for (final z in const [
      FittingZone.head,
      FittingZone.lower,
      FittingZone.feet,
      FittingZone.accessory,
    ]) {
      expect(find.byKey(Key('fitting-highlight-${z.name}')), findsNothing,
          reason: '不兼容落点 ${z.name} 不应高亮');
    }
    expect(
      tester.getRect(find.byKey(const Key('fitting-highlight-upper'))),
      before[FittingZone.upper],
      reason: '高亮只变色，几何与落点区完全一致',
    );
    expect(zoneRects(), before, reason: '拖拽中落点区几何不变');
    expect(find.byKey(const Key('fitting-wardrobe-drop-highlight')), findsNothing);

    // 移到 upper 区上方：几何仍不变，仍只有 upper 高亮。
    await g.moveTo(tester.getCenter(find.byKey(const Key('fitting-zone-upper'))));
    await tester.pump(const Duration(milliseconds: 100));
    expect(zoneRects(), before);
    expect(find.byKey(const Key('fitting-highlight-upper')), findsOneWidget);
    await g.up();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fitting-highlight-upper')), findsNothing);
    expect(worn('c8'), findsOneWidget);
    expect(worn('c9'), findsNothing);
    final afterUpper = viewOf([
      await part('薄长袖', OutfitPartSlot.upperInner),
      await part('卫衣', OutfitPartSlot.upperMid),
      await part('小羽绒外套', OutfitPartSlot.upperOuter),
      await part('加绒冬裤', OutfitPartSlot.lowerOuter),
      await shoePart('棉靴'),
    ]);
    expectSummary(tester, await evalOf(afterUpper));
    expectRightClosed();

    // 帆布鞋 s2（只能放脚）：起拖后只有 feet 高亮；落 feet 换下棉靴。
    await openGroup(tester, FittingGroup.shoe);
    final beforeShoe = zoneRects();
    final g2 = await startItemDrag(tester, 's2');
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
    expect(find.byKey(const Key('fitting-wardrobe-drop-highlight')), findsNothing);
    await g2.moveTo(tester.getCenter(find.byKey(const Key('fitting-zone-feet'))));
    await tester.pump(const Duration(milliseconds: 100));
    await g2.up();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fitting-highlight-feet')), findsNothing);
    expect(worn('s2'), findsOneWidget);
    expect(worn('s5'), findsNothing);
    expect(await shoeNames(), contains('帆布鞋'));
    expect(await shoeNames(), isNot(contains('棉靴')));
    final afterShoe = viewOf([
      await part('薄长袖', OutfitPartSlot.upperInner),
      await part('卫衣', OutfitPartSlot.upperMid),
      await part('小羽绒外套', OutfitPartSlot.upperOuter),
      await part('加绒冬裤', OutfitPartSlot.lowerOuter),
      await shoePart('帆布鞋'),
    ]);
    expectSummary(tester, await evalOf(afterShoe));
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T33 ═══════════════════════════

  testWidgets('长按起拖 vs 短滑滚动：右栏列表短滑只滚不起拖；长按后换装；中列短滑不脱', (tester) async {
    // 加 6 件外层候选，让上身外层组在 320×480 下必须滚动。
    for (var i = 1; i <= 6; i++) {
      await addClothing('备用外套$i', role: LayerRole.insulation, warmth: 8);
    }
    final view = await fullView();
    await pumpRoom(tester, view: view, size: const Size(320, 480));
    expect(tester.takeException(), isNull);
    final eval0 = await evalOf(view);

    await openGroup(tester, FittingGroup.upperOuter);
    expectGroupOpen(tester, FittingGroup.upperOuter);
    final listState = tester.state<ScrollableState>(groupScrollable());
    expect(listState.position.pixels, 0);

    // 短滑卡片：列表滚动，不起拖、不写库、无高亮。
    await revealItem(tester, 'c5');
    final beforeScroll = listState.position.pixels;
    await tester.drag(item('c5'), const Offset(0, -90));
    await tester.pumpAndSettle();
    expect(
      listState.position.pixels,
      greaterThan(beforeScroll + 20),
      reason: '短滑应滚动右栏列表',
    );
    expect(find.byKey(const Key('fitting-highlight-upper')), findsNothing);
    expect(find.byKey(const Key('fitting-wardrobe-drop-highlight')), findsNothing);
    expect(worn('c8'), findsNothing);
    expect(await todayLog(), isNull);
    expectSummary(tester, eval0);
    expect(find.text('正好'), findsOneWidget);

    // 长按 c8 起拖：高亮出现 → 移到 upper 松手 → 换装成功。
    final g = await startItemDrag(tester, 'c8');
    expect(find.byKey(const Key('fitting-highlight-upper')), findsOneWidget);
    await g.moveTo(tester.getCenter(find.byKey(const Key('fitting-zone-upper'))));
    await tester.pump(const Duration(milliseconds: 100));
    await g.up();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fitting-highlight-upper')), findsNothing);
    expect(worn('c8'), findsOneWidget);
    expect(worn('c9'), findsNothing);
    expect(item('c8', offstage: true), findsNothing);
    expectRightClosed();
    expect((await todayLog())!.isManual, isTrue);
    expect(await itemNames(), contains('小羽绒外套'));
    final afterUpper = viewOf([
      await part('薄长袖', OutfitPartSlot.upperInner),
      await part('卫衣', OutfitPartSlot.upperMid),
      await part('小羽绒外套', OutfitPartSlot.upperOuter),
      await part('加绒冬裤', OutfitPartSlot.lowerOuter),
      await shoePart('棉靴'),
    ]);
    final eval1 = await evalOf(afterUpper);
    expectSummary(tester, eval1);

    // 中列短滑：只滚中列，不脱下、不写库、无高亮。
    final namesBefore = await itemNames();
    final state = tester.state<ScrollableState>(middleScrollable());
    await revealWorn(tester, 'c2');
    final beforeMiddle = state.position.pixels;
    await tester.drag(worn('c2'), const Offset(0, -60));
    await tester.pumpAndSettle();
    expect(
      state.position.pixels,
      greaterThan(beforeMiddle + 10),
      reason: '短滑应滚动中列已穿清单',
    );
    expect(find.byKey(const Key('fitting-wardrobe-drop-highlight')), findsNothing);
    // 320×480 下滚出视口的行在 Sliver 里按 offstage 处理；仍应在树里（未被卸下）。
    expect(worn('c2', offstage: true), findsOneWidget);
    expect(worn('c8', offstage: true), findsOneWidget);
    expect(await itemNames(), namesBefore);
    expectSummary(tester, eval1);
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T34 ═══════════════════════════

  testWidgets('320×480：满套+展开/全空/长摘要 不溢出；完成按钮可见；中列/摘要可滚', (tester) async {
    const small = Size(320, 480);

    // (a) 满套 + 定位展开（最高占用之一）：不溢出、完成按钮可见、中列可滚。
    final full = await fullView();
    await pumpRoom(
      tester,
      view: full,
      size: small,
      focusSlot: OutfitPartSlot.upperOuter,
    );
    expect(tester.takeException(), isNull, reason: '320×480 满套+定位展开不应 overflow');
    expect(find.byKey(const Key('fitting-done-button')), findsOneWidget);
    expect(
      tester.getCenter(find.byKey(const Key('fitting-done-button'))).dy,
      lessThan(480),
    );
    expect(
      tester.getRect(find.byKey(const Key('fitting-summary'))).bottom,
      lessThanOrEqualTo(480),
    );
    expect(find.byKey(const Key('fitting-middle-list')), findsOneWidget);
    expect(find.byKey(const Key('fitting-wardrobe-panel')), findsOneWidget);
    expect(find.byKey(const Key('fitting-focus-label')), findsOneWidget);
    expect(find.byKey(const Key('fitting-zone-upper')), findsOneWidget);
    final middleState = tester.state<ScrollableState>(middleScrollable());
    expect(middleState.position.pixels, 0);
    await tester.drag(
      find.byKey(const Key('fitting-middle-list')),
      const Offset(0, -80),
    );
    await tester.pumpAndSettle();
    expect(
      middleState.position.pixels,
      greaterThan(0),
      reason: '320×480 中列已穿清单应可滚',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('fitting-worn-count'))).data,
      '5',
    );
    expect(tester.takeException(), isNull);

    // (b) 全空：9 空槽行 + 9 模型占位，不溢出、完成按钮可见、中列可滚。
    await pumpRoom(tester, view: viewOf(const []), size: small);
    expect(tester.takeException(), isNull, reason: '320×480 全空不应 overflow');
    for (final slot in OutfitPartSlot.values) {
      expect(find.byKey(Key('fitting-empty-${slot.name}')), findsOneWidget);
      // 9 行超出 320×480 中列视口：后两行（head/accessory）在 Sliver 里 offstage，
      // 用 skipOffstage:false 确认 9 个空槽行都在（滚动可见，见下方中列可滚）。
      expect(slotRow(slot, offstage: true), findsOneWidget);
    }
    expect(
      tester.getCenter(find.byKey(const Key('fitting-done-button'))).dy,
      lessThan(480),
    );
    final emptyState = tester.state<ScrollableState>(middleScrollable());
    await tester.drag(
      find.byKey(const Key('fitting-middle-list')),
      const Offset(0, -60),
    );
    await tester.pumpAndSettle();
    expect(emptyState.position.pixels, greaterThan(0));
    expect(tester.takeException(), isNull);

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
    expect(
      tester.getRect(find.byKey(const Key('fitting-summary'))).bottom,
      lessThanOrEqualTo(480),
    );
    final summaryState = tester.state<ScrollableState>(summaryScrollable());
    expect(summaryState.position.pixels, 0);
    await tester.drag(
      find.byKey(const Key('fitting-summary-scroll')),
      const Offset(0, -60),
    );
    await tester.pumpAndSettle();
    expect(
      summaryState.position.pixels,
      greaterThan(0),
      reason: '摘要文字过多时应能内部滚动',
    );
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T35 ═══════════════════════════

  testWidgets('360×800：满套+定位展开 group / categories 不溢出；完成按钮可见', (tester) async {
    const size = Size(360, 800);
    final view = await fullView();
    await pumpRoom(
      tester,
      view: view,
      size: size,
      focusSlot: OutfitPartSlot.upperOuter,
    );
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('fitting-done-button')), findsOneWidget);
    expect(
      tester.getCenter(find.byKey(const Key('fitting-done-button'))).dy,
      lessThan(800),
    );
    expect(
      tester.getRect(find.byKey(const Key('fitting-summary'))).bottom,
      lessThanOrEqualTo(800),
    );
    expect(find.byKey(const Key('fitting-middle-list')), findsOneWidget);
    expect(find.byKey(const Key('fitting-wardrobe-panel')), findsOneWidget);
    expect(find.byKey(const Key('fitting-focus-label')), findsOneWidget);
    expect(find.byKey(const Key('fitting-focus-highlight')), findsOneWidget);
    expect(find.byKey(const Key('fitting-zone-upper')), findsOneWidget);

    // 回类别态：6 个类别在 360×800 下可见、不溢出。
    await tester.tap(find.byKey(const Key('fitting-wardrobe-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fitting-wardrobe-categories')), findsOneWidget);
    for (final group in kFittingGroupOrder) {
      expect(find.byKey(Key('fitting-group-${group.name}')), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
    // 关闭右栏后仍不溢出、完成按钮可见。
    await tester.tap(find.byKey(const Key('fitting-wardrobe-close')));
    await tester.pumpAndSettle();
    expectRightClosed();
    expect(find.byKey(const Key('fitting-done-button')), findsOneWidget);
    expect(
      tester.getCenter(find.byKey(const Key('fitting-done-button'))).dy,
      lessThan(800),
    );
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T36 ═══════════════════════════

  testWidgets('完成按钮：Navigator.pop 回上一页（试衣间关闭）', (tester) async {
    tester.view.physicalSize = const Size(393, 835);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final view = await fullView();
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
    expect(find.byKey(const Key('fitting-middle-list')), findsOneWidget);
    expect(find.byKey(const Key('fitting-done-button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('fitting-done-button')));
    await tester.pumpAndSettle();
    expect(find.text('试衣间'), findsNothing);
    expect(find.byKey(const Key('fitting-summary')), findsNothing);
    expect(find.byKey(const Key('open-fitting')), findsOneWidget);
    expect(await todayLog(), isNull, reason: '只看不改不写手动');
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T37 ═══════════════════════════

  testWidgets('连续换装：薄外套换厚羽绒（规则）→ 换回 → 小羽绒替换 → 拖回卸下（缺外层）；每步摘要/模型/DB 同步', (tester) async {
    final view = await fullView();
    final eval0 = await evalOf(view);
    await pumpRoom(tester, view: view);
    expectSummary(tester, eval0);

    // ① 薄外套 c5 换下厚羽绒 c9：规则放行 + 可能偏冷 0.50/0.57 + kManualOutfitHint。
    await openGroup(tester, FittingGroup.upperOuter);
    await dragItemTo(tester, 'c5', worn('c9'));
    expect(worn('c5'), findsOneWidget);
    expect(worn('c9'), findsNothing);
    expectRightClosed();
    expect(find.text(kManualOutfitHint), findsOneWidget);
    final step1 = viewOf([
      await part('薄长袖', OutfitPartSlot.upperInner),
      await part('卫衣', OutfitPartSlot.upperMid),
      await part('薄外套', OutfitPartSlot.upperOuter),
      await part('加绒冬裤', OutfitPartSlot.lowerOuter),
      await shoePart('棉靴'),
    ]);
    final eval1 = await evalOf(step1);
    expect(eval1.conclusionLabel, '可能偏冷');
    expect(eval1.warmthLine, '保暖 0.50 / 需要 0.57 clo');
    expect(eval1.ruleViolations, contains('零下薄外套挡不住风'));
    expectSummary(tester, eval1);
    expect(find.byKey(const Key('fitting-rule-零下薄外套挡不住风')), findsOneWidget);
    expect(await itemNames(), contains('薄外套'));
    expect(await itemNames(), isNot(contains('厚羽绒服')));

    // ② 厚羽绒 c9 换回 c5：回到 0.36/0.28 正好；c5 回组。
    await openGroup(tester, FittingGroup.upperOuter);
    await dragItemTo(tester, 'c9', worn('c5'));
    expect(worn('c9'), findsOneWidget);
    expect(worn('c5'), findsNothing);
    expectRightClosed();
    expectSummary(tester, eval0);
    expect(await itemNames(), contains('厚羽绒服'));
    expect(await itemNames(), isNot(contains('薄外套')));

    // ③ 小羽绒 c8 换下厚羽绒 c9：0.36/0.28 正好（DB/明细换成小羽绒）。
    await openGroup(tester, FittingGroup.upperOuter);
    await dragItemTo(tester, 'c8', worn('c9'));
    expect(worn('c8'), findsOneWidget);
    expect(worn('c9'), findsNothing);
    expectRightClosed();
    final step3 = viewOf([
      await part('薄长袖', OutfitPartSlot.upperInner),
      await part('卫衣', OutfitPartSlot.upperMid),
      await part('小羽绒外套', OutfitPartSlot.upperOuter),
      await part('加绒冬裤', OutfitPartSlot.lowerOuter),
      await shoePart('棉靴'),
    ]);
    final eval3 = await evalOf(step3);
    expect(eval3.conclusionLabel, '正好');
    expectSummary(tester, eval3);
    expect(await itemNames(), contains('小羽绒外套'));
    expect(await itemNames(), isNot(contains('厚羽绒服')));
    expect(await itemNames(), isNot(contains('薄外套')));

    // ④ 拖小羽绒回右栏卸下：外层空 → 空槽行/占位回来、缺外层 0.33/0.57、c8 回组。
    await dragWornToWardrobe(tester, 'c8');
    expect(worn('c8'), findsNothing);
    expect(slotRow(OutfitPartSlot.upperOuter), findsOneWidget);
    expect(find.byKey(const Key('fitting-empty-upperOuter')), findsOneWidget);
    expectRightClosed();
    final step4 = viewOf([
      await part('薄长袖', OutfitPartSlot.upperInner),
      await part('卫衣', OutfitPartSlot.upperMid),
      await part('加绒冬裤', OutfitPartSlot.lowerOuter),
      await shoePart('棉靴'),
    ]);
    final eval4 = await evalOf(step4);
    expect(eval4.conclusionLabel, '可能偏冷');
    expect(eval4.missing, contains('缺外层'));
    expect(eval4.warmthLine, '保暖 0.33 / 需要 0.57 clo');
    expectSummary(tester, eval4);
    final names = await itemNames();
    expect(names, containsAll(<String>['薄长袖', '卫衣', '加绒冬裤']));
    expect(names, isNot(contains('厚羽绒服')));
    expect(names, isNot(contains('小羽绒外套')));
    expect(names, isNot(contains('薄外套')));
    expect((await todayLog())!.isManual, isTrue);

    await openGroup(tester, FittingGroup.upperOuter);
    await revealItem(tester, 'c9');
    expect(item('c9'), findsOneWidget);
    expect(item('c8'), findsOneWidget);
    expect(item('c5'), findsOneWidget);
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
