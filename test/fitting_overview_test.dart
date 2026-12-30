import 'dart:async';
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Feedback;

import 'package:student_overview/app/app_theme.dart';
import 'package:student_overview/app/design_tokens.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/app/widgets/app_widgets.dart';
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
import 'package:student_overview/features/fitting/fitting_overview_page.dart';
import 'package:student_overview/features/fitting/fitting_room_page.dart';
import 'package:student_overview/features/home/home_page.dart';
import 'package:student_overview/features/home/widgets/outfit_mannequin.dart';
import 'package:student_overview/features/laundry/laundry_page.dart';
import 'package:student_overview/features/wardrobe/wardrobe_page.dart';

/// R28 2B 试衣间概览（C 纯概览）页面级测试。
///
/// 覆盖：动态计数 / hero 评估 / 入口与返回刷新 / 保存手动搭配 /
/// 换个方案（任意态=换下一套推荐并落库当日手动）/ 锁定只读与解锁（保留当前套）/
/// 空态·无天气·错误·
/// 加载 / 320×480·360×800 不溢出 / 暗色 token / 三栏既有 key 回归。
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

  Future<List<ClothingItem>> allClothes() async =>
      (await wardrobe.rows()).map(clothingToDomain).toList();

  Future<List<ShoeItem>> allShoes() async =>
      (await wardrobe.shoeRows()).map(shoeToDomain).toList();

  Future<ClothingItem> clothing(String name) async {
    final list = await allClothes();
    return list.firstWhere((c) => c.name == name);
  }

  Future<ShoeItem> shoe(String name) async {
    final list = await allShoes();
    return list.firstWhere((s) => s.name == name);
  }

  Future<OutfitView> manualWithParts(
    List<OutfitPartView> parts, {
    double? rNeed,
    double? rWear,
  }) async {
    final view = OutfitView(
      parts: parts,
      fitLabel: '',
      windScale: 3,
      precipProb: 20,
      hasWeather: true,
      isPe: false,
      peVenue: null,
      feels: -10,
      showFeels: false,
      isManual: true,
      rNeed: rNeed,
      rWear: rWear,
    );
    await OutfitRepository(db)
        .saveManualOutfit(view: view, day: now, cityName: '大连市');
    return view;
  }

  /// 一套与推荐不同的手动套：薄长袖 + 加绒冬裤 + 棉靴（3 件 / 3 槽）。
  Future<OutfitView> seedSmallManual() async {
    final parts = <OutfitPartView>[
      outfitPartFromClothing(await clothing('薄长袖'), OutfitPartSlot.upperInner),
      outfitPartFromClothing(await clothing('加绒冬裤'), OutfitPartSlot.lowerOuter),
      outfitPartFromShoe(await shoe('棉靴')),
    ];
    return manualWithParts(parts, rNeed: 0.57, rWear: 0.40);
  }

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
        wardrobe: await allClothes(),
        shoes: await allShoes(),
      ),
      weather: input,
      rBias: 0,
    );
  }

  Future<ProviderContainer> pumpOverview(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double feels = -10,
    double temp = -8,
    bool noWeather = false,
    bool weatherThrows = false,
    ThemeData? theme,
    OutfitRepository? outfitRepository,
    List<OutfitRecommendation>? deckOverride,
    Future<List<Clothing>>? rowsFuture,
    bool settle = true,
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
          if (deckOverride != null)
            outfitDeckProvider.overrideWith((ref) async => deckOverride),
          if (rowsFuture != null)
            wardrobeRowsProvider.overrideWith((ref) => rowsFuture),
        ],
        child: MaterialApp(
          theme: theme ?? AppTheme.light(),
          home: const FittingOverviewPage(),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
    return ProviderScope.containerOf(
      tester.element(find.byType(FittingOverviewPage)),
    );
  }

  /// 与 `pumpOverview` 同源同库地挂「今天页」：验证概览/衣橱变更后今天推荐同步。
  Future<ProviderContainer> pumpToday(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          dbProvider.overrideWithValue(db),
          laundryClockProvider.overrideWithValue(() => now),
          todoClockProvider.overrideWithValue(() => now),
          weatherProvider.overrideWith((ref) async => fakeWeather()),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const HomePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(HomePage)));
  }

  Finder k(String key) => find.byKey(Key(key));

  String textOf(WidgetTester tester, String key) =>
      tester.widget<Text>(k(key)).data!;

  Future<void> waitSnackBarGone(WidgetTester tester) async {
    if (find.byType(SnackBar).evaluate().isNotEmpty) {
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    }
  }

  Future<void> backFromRoute(WidgetTester tester) async {
    await tester.tap(k('app-page-back'));
    await tester.pumpAndSettle();
  }

  /// 三栏里把一件右栏外套拖到上身落点（复用首页入口测试的拖拽姿势）。
  Future<void> dragOuterToUpper(
    WidgetTester tester, {
    required String itemId,
  }) async {
    final door = k('fitting-wardrobe-door');
    if (door.evaluate().isNotEmpty) {
      await tester.tap(door);
      await tester.pumpAndSettle();
    }
    await tester.tap(k('fitting-group-upperOuter'));
    await tester.pumpAndSettle();
    final itemFinder = k('fitting-item-$itemId');
    if (itemFinder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        itemFinder,
        60,
        scrollable: find
            .descendant(
              of: k('fitting-group-list'),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(itemFinder);
    await tester.pumpAndSettle();
    final from = tester.getCenter(itemFinder);
    final to = tester.getCenter(k('fitting-zone-upper'));
    final gesture = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 650));
    await gesture.moveTo(to);
    await tester.pump(const Duration(milliseconds: 120));
    await gesture.up();
    await tester.pumpAndSettle();
  }

  void expectRow(
    WidgetTester tester, {
    required String key,
    required String title,
    required String names,
    required String count,
  }) {
    final row = k(key);
    expect(row, findsOneWidget);
    expect(
      find.descendant(of: row, matching: find.text(title)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row, matching: find.text(names)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row, matching: find.text(count)),
      findsOneWidget,
    );
  }

  // ═══════════════════════════ T1 ═══════════════════════════

  testWidgets('概览：hero 评估 / 已穿 N / 9 槽 / 两行摘要全部由真实 view.parts 派生', (
    tester,
  ) async {
    final container = await pumpOverview(tester);
    expect(tester.takeException(), isNull);

    expect(k('fitting-overview-ready'), findsOneWidget);
    expect(k('fitting-overview-hero'), findsOneWidget);
    expect(find.byType(FittingOverviewPage), findsOneWidget);
    expect(find.text('试衣间'), findsOneWidget);
    expect(find.text('今日穿搭概览 · 点按条目进入三栏编辑'), findsOneWidget);
    expect(find.text('人物模型'), findsOneWidget);
    expect(find.text('已穿清单'), findsOneWidget);
    // 顶栏两个 pill + 根页 `?`（左上）。
    expect(k('fitting-overview-wardrobe-manage'), findsOneWidget);
    expect(k('fitting-overview-lock'), findsOneWidget);
    expect(k('app-help-button'), findsOneWidget);
    expect(k('fitting-overview-worn-count'), findsOneWidget);
    expect(k('fitting-overview-model'), findsOneWidget);
    expect(k('fitting-overview-clo'), findsOneWidget);
    expect(k('fitting-overview-state'), findsOneWidget);
    expect(k('fitting-overview-edit'), findsOneWidget);
    expect(k('fitting-overview-save'), findsOneWidget);
    expect(k('fitting-overview-shuffle'), findsOneWidget);
    expect(k('fitting-overview-autosave'), findsOneWidget);
    expect(textOf(tester, 'fitting-overview-autosave'), '草稿已自动保存 · 锁定后只读');
    expect(k('fitting-overview-lock-hint'), findsNothing);

    final deck = await container.read(outfitDeckProvider.future);
    expect(deck, isNotEmpty, reason: '假天气 + demo 衣柜应出推荐');
    final view = OutfitView.fromRecommendation(deck.first);
    final worn = wornSummaryOf(view);
    final eval = await evalOf(view);

    // 已穿 N / 9 槽：N = 实际占用的不同槽位数，9 = OutfitPartSlot.values.length。
    expect(
      textOf(tester, 'fitting-overview-worn-count'),
      '已穿 ${worn.slotCount} / ${OutfitPartSlot.values.length} 槽',
    );
    expect(worn.slotCount, view.parts.map((p) => p.slot).toSet().length);
    // 副文里的「· 上外…」来自真实上外层名称（有则显示）。
    final outer =
        view.firstInSlot(OutfitPartSlot.upperOuter) ??
        view.firstInSlot(OutfitPartSlot.upperShell);
    if (outer != null) {
      expect(find.textContaining('· 上外${outer.name}'), findsOneWidget);
    }

    // 评估区：clo = evaluation.rWear 两位小数；结论徽标 = evaluation.conclusionLabel。
    expect(
      textOf(tester, 'fitting-overview-clo'),
      eval.rWear.toStringAsFixed(2),
    );
    expect(
      find.descendant(
        of: k('fitting-overview-state'),
        matching: find.text(eval.conclusionLabel),
      ),
      findsOneWidget,
    );
    expect(find.text(eval.detailLabel), findsOneWidget);
    if (eval.suggestion != eval.detailLabel) {
      expect(k('fitting-overview-suggestion'), findsOneWidget);
      expect(find.text(eval.suggestion), findsOneWidget);
    }
    // 体感 / 目标行来自 WeatherInput + evaluation.rNeed。
    expect(find.textContaining('体感 -10°'), findsOneWidget);
    expect(
      find.textContaining('目标 ${eval.rNeed.toStringAsFixed(2)} clo'),
      findsOneWidget,
    );
    if (eval.missing.isNotEmpty) {
      expect(k('fitting-overview-missing'), findsOneWidget);
    }

    // 两行摘要：上装 / 下装·鞋·头部·配件，按 view.parts 真实件数与名称。
    expectRow(
      tester,
      key: 'fitting-overview-worn-upper',
      title: '上装',
      names: worn.upper.map((p) => p.name).join(' · '),
      count: '${worn.upper.length} 件',
    );
    expectRow(
      tester,
      key: 'fitting-overview-worn-other',
      title: '下装 / 鞋 / 头部 / 配件',
      names: worn.other.map((p) => p.name).join(' · '),
      count: '${worn.other.length} 件',
    );

    // 双卡：衣柜门 + 脏衣篓（脏衣篓副文动态：无衣物 → 暂无待洗衣物）。
    expect(k('fitting-overview-wardrobe-door'), findsOneWidget);
    expect(k('fitting-overview-laundry'), findsOneWidget);
    expect(find.text('衣柜门'), findsOneWidget);
    expect(find.text('脏衣篓'), findsOneWidget);
    expect(find.text('上装 · 下装 · 鞋 · 头部 · 配件'), findsOneWidget);
    expect(find.text('暂无待洗衣物'), findsOneWidget);

    // 模型只读展示：OutfitMannequin 在模型框内，不响应长按/拖拽。
    expect(
      find.descendant(
        of: k('fitting-overview-model'),
        matching: find.byType(OutfitMannequin),
      ),
      findsOneWidget,
    );
    expect(find.byType(IgnorePointer), findsWidgets);

    // 左上 `?` 打开试衣间帮助页（AppPageAppBar 的 helpPage: HelpPage.fitting）。
    await tester.tap(k('app-help-button'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('page-help-sheet')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('help-sheet-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('page-help-sheet')), findsNothing);
    expect(k('fitting-overview-ready'), findsOneWidget);
  });

  // ═══════════════════════════ T2 ═══════════════════════════

  testWidgets('动态计数：手动 3 件套 → 已穿 3 / 9 槽、上装 1 件、其它 2 件（不写死 7/9）', (
    tester,
  ) async {
    final manual = await seedSmallManual();
    final container = await pumpOverview(tester);
    expect(tester.takeException(), isNull);

    final manualView = await container.read(manualOutfitProvider.future);
    expect(manualView, isNotNull);
    final worn = wornSummaryOf(manualView!);
    expect(worn.upper.length, 1);
    expect(worn.other.length, 2);
    expect(worn.slotCount, 3);

    expect(textOf(tester, 'fitting-overview-worn-count'), '已穿 3 / 9 槽');
    expectRow(
      tester,
      key: 'fitting-overview-worn-upper',
      title: '上装',
      names: '薄长袖',
      count: '1 件',
    );
    expectRow(
      tester,
      key: 'fitting-overview-worn-other',
      title: '下装 / 鞋 / 头部 / 配件',
      names: '加绒冬裤 · 棉靴',
      count: '2 件',
    );
    expect(find.textContaining('· 上外'), findsNothing);
    // 3 件套评估动态算：clo / 结论来自真实评估，而不是写死 0.86。
    final eval = await evalOf(manualView);
    expect(
      textOf(tester, 'fitting-overview-clo'),
      eval.rWear.toStringAsFixed(2),
    );
    expect(
      find.descendant(
        of: k('fitting-overview-state'),
        matching: find.text(eval.conclusionLabel),
      ),
      findsOneWidget,
    );
    // 缺件提示来自 evaluation.missing（3 件套 −10℃ 缺外层），不臆造字段。
    expect(eval.missing, isNotEmpty);
    expect(
      textOf(tester, 'fitting-overview-missing'),
      '缺件：${eval.missing.join('、')}',
    );
    expect(manual.parts.map((p) => p.id).toSet(), {
      for (final p in manualView.parts) p.id,
    });
  });

  // ═══════════════════════════ T3 ═══════════════════════════

  testWidgets('换装 → 全屏三栏（既有 key 回归）→ 三栏改一套 → 返回概览刷新', (tester) async {
    final container = await pumpOverview(tester, size: const Size(360, 800));
    final deck = await container.read(outfitDeckProvider.future);
    final rec = OutfitView.fromRecommendation(deck.first);
    final used = rec.parts.map((p) => p.id).toSet();
    final clothes = await allClothes();
    final candidate = clothes.firstWhere(
      (c) => c.name == '薄外套' && !used.contains(c.id),
    );

    await tester.tap(k('fitting-overview-edit'));
    await tester.pumpAndSettle();
    expect(find.byType(FittingRoomPage), findsOneWidget);
    // 三栏既有 key 仍在（只换皮，不改结构/Key）。
    expect(k('fitting-middle-list'), findsOneWidget);
    expect(k('fitting-worn-count'), findsOneWidget);
    expect(k('fitting-wardrobe-door'), findsOneWidget);
    expect(k('fitting-done-button'), findsOneWidget);
    expect(k('fitting-summary'), findsOneWidget);
    expect(k('fitting-zone-upper'), findsOneWidget);
    expect(k('fitting-layer-order'), findsOneWidget);
    expect(k('app-page-back'), findsOneWidget);
    expect(k('app-help-button'), findsOneWidget);
    expect(find.text('完成'), findsOneWidget);

    // 三栏的 `?` 同样打开试衣间帮助页；关闭后再继续拖换。
    await tester.tap(k('app-help-button'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('page-help-sheet')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('help-sheet-close')));
    await tester.pumpAndSettle();

    await dragOuterToUpper(tester, itemId: candidate.id);
    await waitSnackBarGone(tester);
    expect(find.byKey(Key('fitting-worn-${candidate.id}')), findsOneWidget);

    await tester.tap(k('fitting-done-button'));
    await tester.pumpAndSettle();
    expect(find.byType(FittingRoomPage), findsNothing);
    expect(find.byType(FittingOverviewPage), findsOneWidget);
    expect(k('fitting-overview-ready'), findsOneWidget);

    // 返回后概览刷新：手动套已是「薄外套」版，摘要/计数/评估与手动 view 同步。
    final manual = await container.read(manualOutfitProvider.future);
    expect(manual, isNotNull);
    expect(manual!.parts.map((p) => p.name), contains('薄外套'));
    expect(manual.parts.map((p) => p.name), isNot(contains('小羽绒外套')));
    expect(await OutfitRepository(db).manualView(now), isNotNull);
    final worn = wornSummaryOf(manual);
    final eval = await evalOf(manual);
    expect(
      textOf(tester, 'fitting-overview-worn-count'),
      '已穿 ${worn.slotCount} / 9 槽',
    );
    expectRow(
      tester,
      key: 'fitting-overview-worn-upper',
      title: '上装',
      names: worn.upper.map((p) => p.name).join(' · '),
      count: '${worn.upper.length} 件',
    );
    expect(find.textContaining('· 上外薄外套'), findsOneWidget);
    expect(
      textOf(tester, 'fitting-overview-clo'),
      eval.rWear.toStringAsFixed(2),
    );
    expect(
      find.descendant(
        of: k('fitting-overview-state'),
        matching: find.text(eval.conclusionLabel),
      ),
      findsOneWidget,
    );
    // 越规则提示（−10℃ 穿薄外套）与评估同源展示。
    expect(eval.ruleViolations, isNotEmpty);
    expect(k('fitting-overview-rules'), findsOneWidget);
    expect(find.text(eval.ruleViolations.join('；')), findsOneWidget);
    expect(
      (await OutfitRepository(db).today(outfitDateKey(now)))!.isManual,
      isTrue,
    );
  });

  // ═══════════════════════════ T4 ═══════════════════════════

  testWidgets('入口：已穿清单两行 / 衣柜门 → 三栏；衣橱 → WardrobePage；脏衣篓 → LaundryPage', (
    tester,
  ) async {
    await pumpOverview(tester, size: const Size(360, 800));

    for (final entry in const [
      'fitting-overview-worn-upper',
      'fitting-overview-worn-other',
      'fitting-overview-wardrobe-door',
    ]) {
      await tester.tap(k(entry));
      await tester.pumpAndSettle();
      expect(
        find.byType(FittingRoomPage),
        findsOneWidget,
        reason: '$entry 应进三栏',
      );
      expect(k('fitting-middle-list'), findsOneWidget);
      await backFromRoute(tester);
      expect(find.byType(FittingRoomPage), findsNothing);
      expect(find.byType(FittingOverviewPage), findsOneWidget);
      expect(k('fitting-overview-ready'), findsOneWidget);
    }

    await tester.tap(k('fitting-overview-wardrobe-manage'));
    await tester.pumpAndSettle();
    expect(find.byType(WardrobePage), findsOneWidget);
    await backFromRoute(tester);
    expect(find.byType(WardrobePage), findsNothing);
    expect(k('fitting-overview-ready'), findsOneWidget);

    await tester.tap(k('fitting-overview-laundry'));
    await tester.pumpAndSettle();
    expect(find.byType(LaundryPage), findsOneWidget);
    await backFromRoute(tester);
    expect(find.byType(LaundryPage), findsNothing);
    expect(k('fitting-overview-ready'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T5 ═══════════════════════════

  testWidgets('保存手动搭配：写 is_manual=1、manualOutfitProvider 非空、成功提示', (
    tester,
  ) async {
    final container = await pumpOverview(tester);
    final deck = await container.read(outfitDeckProvider.future);
    final current = OutfitView.fromRecommendation(deck.first);
    expect(await container.read(manualOutfitProvider.future), isNull);

    await tester.tap(k('fitting-overview-save'));
    await tester.pumpAndSettle();
    expect(find.text('已保存手动搭配'), findsOneWidget);

    final repo = OutfitRepository(db);
    final log = await repo.today(outfitDateKey(now));
    expect(log, isNotNull);
    expect(log!.isManual, isTrue);
    final manual = await container.read(manualOutfitProvider.future);
    expect(manual, isNotNull);
    expect(manual!.isManual, isTrue);
    expect(
      manual.parts.map((p) => p.id).toSet(),
      current.parts.map((p) => p.id).toSet(),
    );
    // 保存后 MO 仍展示同一套，已穿计数/摘要不变；概览状态与手动 view 同步。
    final eval = await evalOf(manual);
    expect(
      textOf(tester, 'fitting-overview-worn-count'),
      '已穿 ${wornSummaryOf(manual).slotCount} / 9 槽',
    );
    expect(
      textOf(tester, 'fitting-overview-clo'),
      eval.rWear.toStringAsFixed(2),
    );
    expect(k('fitting-overview-no-weather'), findsNothing);
    expect(k('fitting-overview-lock-hint'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T6 ═══════════════════════════

  testWidgets('保存失败：提示「保存没成功，请再试一次」，当前展示不破坏、不写手动', (tester) async {
    final container = await pumpOverview(
      tester,
      outfitRepository: _FailingSaveRepository(db),
    );
    final before = OutfitView.fromRecommendation(
      (await container.read(outfitDeckProvider.future)).first,
    );
    final beforeCount = textOf(tester, 'fitting-overview-worn-count');

    await tester.tap(k('fitting-overview-save'));
    await tester.pumpAndSettle();
    expect(find.text('保存没成功，请再试一次'), findsOneWidget);
    expect(await container.read(manualOutfitProvider.future), isNull);
    expect(
      (await OutfitRepository(db).today(outfitDateKey(now)))!.isManual,
      isFalse,
    );
    expect(textOf(tester, 'fitting-overview-worn-count'), beforeCount);
    expect(k('fitting-overview-ready'), findsOneWidget);
    expect(k('fitting-overview-edit'), findsOneWidget);
    expect(
      find.descendant(
        of: k('fitting-overview-state'),
        matching: find.text((await evalOf(before)).conclusionLabel),
      ),
      findsOneWidget,
    );
    // 失败后按钮仍可再点（没有被永久禁用）。
    expect(
      tester.widget<MochiPrimaryButton>(k('fitting-overview-save')).onPressed,
      isNotNull,
    );
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T7 ═══════════════════════════

  testWidgets('换个方案（手动）：换到下一套推荐并落库为当日手动（isManual=true），不改推荐算法', (
    tester,
  ) async {
    final manual = await seedSmallManual();
    final container = await pumpOverview(tester);
    final deck = await container.read(outfitDeckProvider.future);
    expect(deck.length, greaterThan(1));
    expect(await container.read(manualOutfitProvider.future), isNotNull);

    // 期望：以当前展示套为基准，从它的下一套开始找第一套与当前衣裤不同的推荐
    // （包装/鞋/配件不算换了一套；手动改过、匹配不到队列时基准退回首套 0）。
    final manualIds = manual.parts
        .where(
          (p) =>
              p.slot != OutfitPartSlot.shoe &&
              p.slot != OutfitPartSlot.head &&
              p.slot != OutfitPartSlot.accessory,
        )
        .map((p) => p.id)
        .toSet();
    var baseIdx = 0;
    for (var i = 0; i < deck.length; i++) {
      final ids = deck[i].solution.garments.map((g) => g.id).toSet();
      if (ids.length == manualIds.length && ids.containsAll(manualIds)) {
        baseIdx = i;
        break;
      }
    }
    var expectedIdx = (baseIdx + 1) % deck.length;
    for (var step = 1; step <= deck.length; step++) {
      final idx = (baseIdx + step) % deck.length;
      final ids = deck[idx].solution.garments.map((g) => g.id).toSet();
      if (ids.length != manualIds.length || !ids.containsAll(manualIds)) {
        expectedIdx = idx;
        break;
      }
    }
    final expected = deck[expectedIdx];
    final expectedView = OutfitView.fromRecommendation(expected);

    await tester.tap(k('fitting-overview-shuffle'));
    await tester.pumpAndSettle();
    expect(find.text('已换成下一套推荐，今天保持这套'), findsOneWidget);

    final repo = OutfitRepository(db);
    final manualAfter = await container.read(manualOutfitProvider.future);
    expect(manualAfter, isNotNull, reason: '手动态换个方案仍存为当日手动');
    expect(manualAfter!.isManual, isTrue);
    expect(
      manualAfter.parts.map((p) => p.id).toSet(),
      expectedView.parts.map((p) => p.id).toSet(),
      reason: '换到的那套推荐写为当日手动明细',
    );
    expect(await repo.manualView(now), isNotNull);
    final log = await repo.today(outfitDateKey(now));
    expect(log, isNotNull);
    expect(log!.isManual, isTrue, reason: '换个方案后今日行仍是手动');
    expect(log.rNeed, closeTo(expected.solution.rNeed, 1e-9));
    expect(log.rWear, closeTo(expected.solution.rWear, 1e-9));

    // 视图落到刚保存的推荐那套：摘要/评估按该套重算，且仍为手动态。
    final worn = wornSummaryOf(expectedView);
    final eval = await evalOf(expectedView);
    expect(
      textOf(tester, 'fitting-overview-worn-count'),
      '已穿 ${worn.slotCount} / 9 槽',
    );
    expectRow(
      tester,
      key: 'fitting-overview-worn-upper',
      title: '上装',
      names: worn.upper.map((p) => p.name).join(' · '),
      count: '${worn.upper.length} 件',
    );
    expect(
      find.descendant(
        of: k('fitting-overview-state'),
        matching: find.text(eval.conclusionLabel),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T8 ═══════════════════════════

  testWidgets('换个方案（推荐态）：写入当日手动（isManual=true、明细=换到的那套）；视图切到该套', (
    tester,
  ) async {
    final container = await pumpOverview(tester);
    final deck = await container.read(outfitDeckProvider.future);
    expect(deck.length, greaterThan(1));
    final beforeLog = await OutfitRepository(db).today(outfitDateKey(now));
    expect(beforeLog, isNotNull);
    expect(beforeLog!.isManual, isFalse);
    final before = OutfitView.fromRecommendation(deck.first);
    final after = OutfitView.fromRecommendation(deck[1]);
    final beforeWorn = wornSummaryOf(before);
    final afterWorn = wornSummaryOf(after);
    expect(
      afterWorn.upper.map((p) => p.name).toList(),
      isNot(beforeWorn.upper.map((p) => p.name).toList()),
      reason: 'deck 第 2 套应换了衣服',
    );

    await tester.tap(k('fitting-overview-shuffle'));
    await tester.pumpAndSettle();
    expect(find.text('已换成下一套推荐，今天保持这套'), findsOneWidget);

    expect(
      textOf(tester, 'fitting-overview-worn-count'),
      '已穿 ${afterWorn.slotCount} / 9 槽',
    );
    expectRow(
      tester,
      key: 'fitting-overview-worn-upper',
      title: '上装',
      names: afterWorn.upper.map((p) => p.name).join(' · '),
      count: '${afterWorn.upper.length} 件',
    );
    expect(
      find.textContaining('· 上外${afterWorn.upper.last.name}'),
      findsOneWidget,
    );
    // 推荐态换个方案：写为当日手动（isManual=true、明细=换到的那套），仍不漂移推荐
    // 算法之外的字段。
    final repo = OutfitRepository(db);
    final manualAfter = await container.read(manualOutfitProvider.future);
    expect(manualAfter, isNotNull);
    expect(manualAfter!.isManual, isTrue);
    expect(
      manualAfter.parts.map((p) => p.id).toSet(),
      after.parts.map((p) => p.id).toSet(),
    );
    final afterLog = await OutfitRepository(db).today(outfitDateKey(now));
    expect(afterLog!.id, beforeLog.id, reason: '仍写同一行今日 outfit');
    expect(afterLog.isManual, isTrue);
    expect(afterLog.rNeed, closeTo(deck[1].solution.rNeed, 1e-9));
    expect(afterLog.rWear, closeTo(deck[1].solution.rWear, 1e-9));
    final itemNames = (await db.select(db.outfitItems).get())
        .map((e) => e.nameSnapshot)
        .toSet();
    expect(
      itemNames,
      containsAll(deck[1].solution.garments.map((g) => g.name)),
      reason: '今日明细 = 换到那套推荐的衣裤',
    );
    expect(await repo.today(outfitDateKey(now)), isNotNull);
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T8b（R30 P1） ═══════════════════════════

  testWidgets('R30 P1：换个方案落库后今天卡/概览同套；杀进程重开仍该套', (tester) async {
    final container = await pumpOverview(tester);
    final deck = await container.read(outfitDeckProvider.future);
    expect(deck.length, greaterThan(1));
    final target = OutfitView.fromRecommendation(deck[1]);
    final targetOuter = target.firstInSlot(OutfitPartSlot.upperOuter)!;
    final targetWorn = wornSummaryOf(target);

    await tester.tap(k('fitting-overview-shuffle'));
    await tester.pumpAndSettle();
    expect(find.text('已换成下一套推荐，今天保持这套'), findsOneWidget);
    final manual = await container.read(manualOutfitProvider.future);
    expect(manual, isNotNull);
    expect(manual!.isManual, isTrue);
    expect(
      manual.parts.map((p) => p.id).toSet(),
      target.parts.map((p) => p.id).toSet(),
    );

    // 今天卡：与概览同一套（手动徽标 + 同一外层件）。
    await pumpToday(tester);
    expect(k('outfit-manual-badge'), findsOneWidget);
    expect(k('outfit-manual-hint'), findsOneWidget);
    expect(find.textContaining(targetOuter.name), findsWidgets);

    // 杀进程重开（新 ProviderScope/新容器）：仍该套。
    final restarted = await pumpOverview(tester);
    final afterRestart = await restarted.read(manualOutfitProvider.future);
    expect(afterRestart, isNotNull);
    expect(afterRestart!.isManual, isTrue);
    expect(
      afterRestart.parts.map((p) => p.id).toSet(),
      target.parts.map((p) => p.id).toSet(),
    );
    expect(
      textOf(tester, 'fitting-overview-worn-count'),
      '已穿 ${targetWorn.slotCount} / 9 槽',
    );
    expect(find.textContaining('· 上外${targetOuter.name}'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T9 ═══════════════════════════

  testWidgets('锁定只读：写 outfit_locks、换装/两行/衣柜门/保存/换方案禁用；衣橱/脏衣篓仍可进；解锁仅解锁定、保留手动套', (
    tester,
  ) async {
    final container = await pumpOverview(tester, size: const Size(390, 844));
    // 先保存成手动套，验证解锁保留手动套、不清当前搭配。
    await tester.tap(k('fitting-overview-save'));
    await tester.pumpAndSettle();
    await waitSnackBarGone(tester);
    final repo = OutfitRepository(db);
    expect((await repo.today(outfitDateKey(now)))!.isManual, isTrue);
    expect(await container.read(manualOutfitProvider.future), isNotNull);

    await tester.tap(k('fitting-overview-lock'));
    await tester.pumpAndSettle();

    // 锁定落库 + 状态文案 + 只读提示。
    expect((await db.select(db.outfitLocks).get()).length, 1);
    expect(await repo.activeLock(now), isNotNull);
    expect(
      find.descendant(
        of: k('fitting-overview-lock'),
        matching: find.text('已锁定'),
      ),
      findsOneWidget,
    );
    expect(k('fitting-overview-lock-hint'), findsOneWidget);
    expect(find.text('已锁定，解锁后才能换装、保存或换方案'), findsOneWidget);
    expect(textOf(tester, 'fitting-overview-autosave'), '已锁定 · 只读');
    expect(k('fitting-overview-ready'), findsOneWidget);

    // 只读：换装 / 两行 / 衣柜门 / 保存 / 换方案全部禁用（onTap/onPressed 为空）。
    expect(tester.widget<InkWell>(k('fitting-overview-edit')).onTap, isNull);
    for (final rowKey in const [
      'fitting-overview-worn-upper',
      'fitting-overview-worn-other',
    ]) {
      final row = tester.widget<MochiListRow>(k(rowKey));
      expect(row.onTap, isNull, reason: '$rowKey 锁定后不可点');
      expect(row.enabled, isFalse);
    }
    expect(
      tester.widget<MochiGroupCard>(k('fitting-overview-wardrobe-door')).onTap,
      isNull,
    );
    expect(
      tester.widget<MochiPrimaryButton>(k('fitting-overview-save')).onPressed,
      isNull,
    );
    expect(
      tester
          .widget<MochiSecondaryButton>(k('fitting-overview-shuffle'))
          .onPressed,
      isNull,
    );

    // 等锁定成功提示（SnackBar）收起，确保下面点的是被禁用的控件本身。
    await waitSnackBarGone(tester);

    // 点禁用入口：不路由、不写库。
    final outfitsBefore = await db.select(db.outfits).get();
    await tester.tap(k('fitting-overview-edit'));
    await tester.pumpAndSettle();
    expect(find.byType(FittingRoomPage), findsNothing);
    // 禁用行没有 InkWell；点行内文字确认不会触发跳转。
    await tester.tap(
      find.descendant(
        of: k('fitting-overview-worn-upper'),
        matching: find.text('上装'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(FittingRoomPage), findsNothing);
    await tester.tap(k('fitting-overview-save'));
    await tester.pumpAndSettle();
    await tester.tap(k('fitting-overview-shuffle'));
    await tester.pumpAndSettle();
    expect(find.byType(FittingRoomPage), findsNothing);
    expect((await db.select(db.outfitLocks).get()).length, 1);
    expect((await db.select(db.outfits).get()).length, outfitsBefore.length);

    // 衣橱 / 脏衣篓仍可进（锁定只读不拦二级页）。
    await tester.tap(k('fitting-overview-wardrobe-manage'));
    await tester.pumpAndSettle();
    expect(find.byType(WardrobePage), findsOneWidget);
    await backFromRoute(tester);
    await tester.tap(k('fitting-overview-laundry'));
    await tester.pumpAndSettle();
    expect(find.byType(LaundryPage), findsOneWidget);
    await backFromRoute(tester);
    expect(k('fitting-overview-lock-hint'), findsOneWidget);

    // 解锁：只解锁定，保留手动套/当前套；入口恢复可点。
    await tester.tap(k('fitting-overview-lock'));
    await tester.pumpAndSettle();
    expect(find.text('已解锁'), findsOneWidget);
    expect(await db.select(db.outfitLocks).get(), isEmpty);
    expect(await repo.activeLock(now), isNull);
    final manualAfter = await container.read(manualOutfitProvider.future);
    expect(manualAfter, isNotNull, reason: '解锁不再清手动');
    expect(manualAfter!.isManual, isTrue);
    final log = await repo.today(outfitDateKey(now));
    expect(log!.isManual, isTrue, reason: '解锁保留今日手动行');
    expect(await repo.manualView(now), isNotNull);
    final deck = await container.read(outfitDeckProvider.future);
    expect(deck, isNotEmpty);
    expect(k('fitting-overview-lock-hint'), findsNothing);
    expect(textOf(tester, 'fitting-overview-autosave'), '草稿已自动保存 · 锁定后只读');
    expect(tester.widget<InkWell>(k('fitting-overview-edit')).onTap, isNotNull);
    expect(
      tester.widget<MochiPrimaryButton>(k('fitting-overview-save')).onPressed,
      isNotNull,
    );
    expect(
      find.descendant(
        of: k('fitting-overview-lock'),
        matching: find.text('锁定这套'),
      ),
      findsOneWidget,
    );
    expect(
      textOf(tester, 'fitting-overview-worn-count'),
      '已穿 ${wornSummaryOf(manualAfter).slotCount} / 9 槽',
    );
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T10 ═══════════════════════════

  testWidgets('320×480 / 360×800 概览不溢出；暗色用 token', (tester) async {
    for (final size in const [Size(320, 480), Size(360, 800)]) {
      await pumpOverview(tester, size: size);
      expect(tester.takeException(), isNull, reason: '$size 不应溢出');
      expect(k('fitting-overview-ready'), findsOneWidget);
      expect(k('fitting-overview-hero'), findsOneWidget);
      expect(k('fitting-overview-save'), findsOneWidget);
      expect(k('fitting-overview-shuffle'), findsOneWidget);
      expect(k('fitting-overview-worn-upper'), findsOneWidget);
      expect(k('fitting-overview-worn-other'), findsOneWidget);
      expect(k('fitting-overview-wardrobe-door'), findsOneWidget);
      expect(k('fitting-overview-laundry'), findsOneWidget);
      // 320 窄屏顶栏降级为图标胶囊（不溢出），360 显示文字标签。
      if (size.width < 360) {
        expect(find.text('锁定这套'), findsNothing);
        expect(find.byTooltip('锁定这套'), findsOneWidget);
      } else {
        expect(find.text('锁定这套'), findsOneWidget);
      }
    }

    // 暗色：卡片/文字走 Mochi 暗色 token，无溢出/异常。
    await pumpOverview(tester, theme: AppTheme.dark());
    expect(tester.takeException(), isNull);
    expect(k('fitting-overview-ready'), findsOneWidget);
    final heroMaterial = tester.widget<Material>(
      find
          .descendant(
            of: k('fitting-overview-hero'),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(heroMaterial.color, MochiColors.dark.card);
    final autosave = tester.widget<Text>(k('fitting-overview-autosave'));
    expect(autosave.style?.color, MochiColors.dark.ink2);
  });

  // ═══════════════════════════ T10b ═══════════════════════════

  testWidgets('暗色三栏：AppTheme.dark() 下不溢出、摘要卡与卡面用暗色 token', (tester) async {
    await pumpOverview(tester, theme: AppTheme.dark());
    await tester.tap(k('fitting-overview-edit'));
    await tester.pumpAndSettle();
    expect(find.byType(FittingRoomPage), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(k('fitting-middle-list'), findsOneWidget);
    expect(k('fitting-done-button'), findsOneWidget);
    final summary = tester.widget<Container>(k('fitting-summary'));
    expect((summary.decoration! as BoxDecoration).color, MochiColors.dark.card);
    final middleMaterial = tester.widget<Material>(
      find
          .ancestor(
            of: k('fitting-middle-list'),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(middleMaterial.color, MochiColors.dark.card);
  });

  // ═══════════════════════════ T11 ═══════════════════════════

  testWidgets('空衣柜 / 无推荐 → fitting-overview-empty → 去衣橱添加 → WardrobePage', (
    tester,
  ) async {
    await db.delete(db.clothings).go();
    await db.delete(db.shoes).go();
    final container = await pumpOverview(tester);
    expect(tester.takeException(), isNull);
    expect(k('fitting-overview-empty'), findsOneWidget);
    expect(k('fitting-overview-ready'), findsOneWidget);
    expect(find.text('衣橱还是空的'), findsOneWidget);
    expect(find.text('去衣橱添加'), findsOneWidget);
    expect(k('fitting-overview-hero'), findsNothing);
    expect(await container.read(outfitDeckProvider.future), isEmpty);
    expect(await container.read(manualOutfitProvider.future), isNull);

    await tester.tap(k('fitting-overview-empty-action'));
    await tester.pumpAndSettle();
    expect(find.byType(WardrobePage), findsOneWidget);
    await backFromRoute(tester);
    expect(find.byType(WardrobePage), findsNothing);
    expect(k('fitting-overview-empty'), findsOneWidget);
  });

  // ═══════════════════════════ T12 ═══════════════════════════

  testWidgets('无天气：clo — / 暂无天气，无法评估；仍展示已穿摘要，保存/换方案状态正确', (tester) async {
    await seedSmallManual();
    final container = await pumpOverview(tester, noWeather: true);
    expect(tester.takeException(), isNull);
    expect(k('fitting-overview-ready'), findsOneWidget);
    expect(k('fitting-overview-no-weather'), findsOneWidget);
    expect(find.text('暂无天气，无法评估'), findsOneWidget);
    expect(textOf(tester, 'fitting-overview-clo'), '—');
    expect(
      find.descendant(
        of: k('fitting-overview-state'),
        matching: find.text('暂无评估'),
      ),
      findsOneWidget,
    );
    // 已穿摘要仍在（3 件 / 3 槽）。
    expect(textOf(tester, 'fitting-overview-worn-count'), '已穿 3 / 9 槽');
    expectRow(
      tester,
      key: 'fitting-overview-worn-upper',
      title: '上装',
      names: '薄长袖',
      count: '1 件',
    );
    expectRow(
      tester,
      key: 'fitting-overview-worn-other',
      title: '下装 / 鞋 / 头部 / 配件',
      names: '加绒冬裤 · 棉靴',
      count: '2 件',
    );
    // 无天气时没有「体感」；目标沿用快照 rNeed。
    expect(find.textContaining('体感'), findsNothing);
    expect(find.text('目标 0.57 clo'), findsOneWidget);
    // 无天气/无 deck：换个方案禁用；保存仍可用（能保存这套手动）。
    expect(
      tester
          .widget<MochiSecondaryButton>(k('fitting-overview-shuffle'))
          .onPressed,
      isNull,
    );
    expect(
      tester.widget<MochiPrimaryButton>(k('fitting-overview-save')).onPressed,
      isNotNull,
    );
    // 不崩溃、无推荐但保留手动。
    expect(await container.read(outfitDeckProvider.future), isEmpty);
    expect(await container.read(manualOutfitProvider.future), isNotNull);
  });

  // ═══════════════════════════ T12b（R30 P1） ═══════════════════════════

  testWidgets('R30 P1：deck 仅 1 套时「换个方案」禁用、不写库（推荐态/手动态）', (
    tester,
  ) async {
    final seedContainer = await pumpOverview(tester);
    final deck = await seedContainer.read(outfitDeckProvider.future);
    expect(deck, isNotEmpty);
    final only = deck.first;
    final repo = OutfitRepository(db);
    final logBefore = await repo.today(outfitDateKey(now));
    expect(logBefore, isNotNull);
    final itemsBefore = (await db.select(db.outfitItems).get())
        .map((e) => e.nameSnapshot)
        .toList();

    // 推荐态：只有 1 套 → 按钮禁用；点击不写库。
    final container = await pumpOverview(tester, deckOverride: [only]);
    expect(
      tester
          .widget<MochiSecondaryButton>(k('fitting-overview-shuffle'))
          .onPressed,
      isNull,
    );
    await tester.tap(k('fitting-overview-shuffle'), warnIfMissed: false);
    await tester.pumpAndSettle();
    final logAfter = await repo.today(outfitDateKey(now));
    expect(logAfter!.isManual, isFalse);
    expect(logAfter.rNeed, closeTo(logBefore!.rNeed, 1e-9));
    expect(logAfter.rWear, closeTo(logBefore.rWear, 1e-9));
    expect(
      (await db.select(db.outfitItems).get()).map((e) => e.nameSnapshot),
      itemsBefore,
    );
    expect(await container.read(manualOutfitProvider.future), isNull);

    // 手动态：同样只有 1 套 → 按钮禁用；不覆盖手动、不写库。
    final manual = await seedSmallManual();
    container.invalidate(manualOutfitProvider);
    await tester.pumpAndSettle();
    final manualRowBefore = await repo.today(outfitDateKey(now));
    expect(manualRowBefore!.isManual, isTrue);
    expect(manualRowBefore.rNeed, closeTo(0.57, 1e-9));
    final manualItemsBefore = (await db.select(db.outfitItems).get())
        .map((e) => e.nameSnapshot)
        .toList();
    expect(
      tester
          .widget<MochiSecondaryButton>(k('fitting-overview-shuffle'))
          .onPressed,
      isNull,
    );
    await tester.tap(k('fitting-overview-shuffle'), warnIfMissed: false);
    await tester.pumpAndSettle();
    final manualRowAfter = await repo.today(outfitDateKey(now));
    expect(manualRowAfter!.isManual, isTrue);
    expect(manualRowAfter.rNeed, closeTo(0.57, 1e-9));
    expect(
      (await db.select(db.outfitItems).get()).map((e) => e.nameSnapshot),
      manualItemsBefore,
    );
    final manualAfter = await container.read(manualOutfitProvider.future);
    expect(manualAfter, isNotNull);
    expect(
      manualAfter!.parts.map((p) => p.id).toSet(),
      manual.parts.map((p) => p.id).toSet(),
    );
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T13 ═══════════════════════════

  testWidgets('加载中显示 loading；天气失败（无手动/锁定）→ 错误态 + 重试', (tester) async {
    final rowsCompleter = Completer<List<Clothing>>();
    await pumpOverview(tester, settle: false, rowsFuture: rowsCompleter.future);
    await tester.pump();
    expect(k('fitting-overview-loading'), findsOneWidget);
    expect(k('fitting-overview-ready'), findsNothing);
    rowsCompleter.complete(await wardrobe.rows());
    await tester.pumpAndSettle();
    expect(k('fitting-overview-ready'), findsOneWidget);
    expect(k('fitting-overview-loading'), findsNothing);

    await pumpOverview(tester, weatherThrows: true);
    expect(tester.takeException(), isNull);
    expect(k('fitting-overview-error'), findsOneWidget);
    expect(find.text('试衣间概览加载失败'), findsOneWidget);
    expect(k('error-retry'), findsOneWidget);
    expect(k('fitting-overview-ready'), findsNothing);
  });

  // ═══════════════════════════ T14 ═══════════════════════════

  testWidgets('脏衣篓副文动态：N 件待洗 · M月D日洗护；脏衣篓洗完后返回刷新', (tester) async {
    final rows = await wardrobe.rows();
    final coat = rows.firstWhere((r) => r.name == '薄外套');
    final pants = rows.firstWhere((r) => r.name == '薄裤子');
    await wardrobe.sendToLaundry(
      LaundryRef(kind: LaundryKind.clothing, id: coat.id, name: coat.name),
    );
    await wardrobe.sendToLaundry(
      LaundryRef(kind: LaundryKind.clothing, id: pants.id, name: pants.name),
    );

    await pumpOverview(tester, size: const Size(360, 800));
    // 2 件清洗中（无洗完时间）→ 只显示件数，不写死日期。
    expect(find.text('2 件待洗'), findsOneWidget);
    expect(find.textContaining('洗护'), findsNothing);

    await tester.tap(k('fitting-overview-laundry'));
    await tester.pumpAndSettle();
    expect(find.byType(LaundryPage), findsOneWidget);
    await tester.tap(k('laundry-wash-all'));
    await tester.pumpAndSettle();
    await backFromRoute(tester);
    await waitSnackBarGone(tester);

    expect(find.byType(LaundryPage), findsNothing);
    expect(k('fitting-overview-ready'), findsOneWidget);
    // 洗完时间 = 固定 now（12 月 21 日）；2 件仍在脏衣篓（晾晒中）→ 最新洗护日期。
    final items = await ProviderScope.containerOf(
      tester.element(find.byType(FittingOverviewPage)),
    ).read(laundryProvider.future);
    expect(items.length, 2);
    expect(items.every((e) => e.laundryDoneAt != null), isTrue);
    expect(laundryOverviewSubtitle(items), '2 件待洗 · 12月21日洗护');
    expect(find.text('2 件待洗 · 12月21日洗护'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T15（语义①） ═══════════════════════════

  testWidgets('锁定手动套：快照=当前手动（非推荐）；重启仍锁；解锁保留当前手动套', (tester) async {
    final manual = await seedSmallManual();
    final manualIds = manual.parts.map((p) => p.id).toSet();
    final container = await pumpOverview(tester, size: const Size(390, 844));
    final deck = await container.read(outfitDeckProvider.future);
    expect(deck, isNotEmpty);
    final recView = OutfitView.fromRecommendation(deck.first);
    final recIds = recView.parts.map((p) => p.id).toSet();
    expect(
      manualIds,
      isNot(recIds),
      reason: '夹具必须与推荐不同，才能区分锁的是手动套而不是推荐套',
    );
    expect(await container.read(manualOutfitProvider.future), isNotNull);
    expect(textOf(tester, 'fitting-overview-worn-count'), '已穿 3 / 9 槽');
    expect(
      find.descendant(
        of: k('fitting-overview-worn-upper'),
        matching: find.text('薄长袖'),
      ),
      findsOneWidget,
      reason: '锁定前展示的是手动 3 件套',
    );

    await tester.tap(k('fitting-overview-lock'));
    await tester.pumpAndSettle();

    // 锁快照 = 当前手动套（不是推荐首套），且锁定不覆盖手动行。
    final lockRow = await db.select(db.outfitLocks).getSingle();
    final snap = jsonDecode(lockRow.snapshotJson) as Map<String, dynamic>;
    final lockIds = (snap['parts'] as List)
        .map((e) => (e as Map)['id'] as String)
        .toSet();
    expect(lockIds, manualIds, reason: '锁快照 parts=当前手动套，不是推荐套');
    expect(snap['isManual'], isTrue);
    final repo = OutfitRepository(db);
    expect(
      (await repo.today(outfitDateKey(now)))!.isManual,
      isTrue,
      reason: '锁定不覆盖今日手动行',
    );
    expect(
      find.descendant(
        of: k('fitting-overview-lock'),
        matching: find.text('已锁定'),
      ),
      findsOneWidget,
    );
    expect(k('fitting-overview-lock-hint'), findsOneWidget);
    expect(textOf(tester, 'fitting-overview-worn-count'), '已穿 3 / 9 槽');
    expect(
      find.descendant(
        of: k('fitting-overview-worn-upper'),
        matching: find.text('薄长袖'),
      ),
      findsOneWidget,
    );
    await waitSnackBarGone(tester);

    // 重启（新 ProviderScope）：仍锁，且锁的仍是同一套手动。
    final restarted = await pumpOverview(tester, size: const Size(390, 844));
    expect(k('fitting-overview-lock-hint'), findsOneWidget);
    expect(
      find.descendant(
        of: k('fitting-overview-lock'),
        matching: find.text('已锁定'),
      ),
      findsOneWidget,
    );
    expect(textOf(tester, 'fitting-overview-worn-count'), '已穿 3 / 9 槽');
    expect(
      find.descendant(
        of: k('fitting-overview-worn-upper'),
        matching: find.text('薄长袖'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: k('fitting-overview-worn-other'),
        matching: find.text('加绒冬裤 · 棉靴'),
      ),
      findsOneWidget,
    );
    final lockView = await restarted.read(outfitLockProvider.future);
    expect(lockView, isNotNull);
    expect(
      lockView!.parts.map((p) => p.id).toSet(),
      manualIds,
      reason: '重启后锁快照仍是手动套',
    );
    expect(lockView.isManual, isTrue);
    expect(
      await restarted.read(manualOutfitProvider.future),
      isNull,
      reason: '锁定期间不读手动方案（展示锁定快照）',
    );

    // 解锁：只解锁定，保留当前手动套；今天/概览仍是这套、可继续编辑。
    await tester.tap(k('fitting-overview-lock'));
    await tester.pumpAndSettle();
    expect(find.text('已解锁'), findsOneWidget);
    expect(await db.select(db.outfitLocks).get(), isEmpty);
    expect(await repo.activeLock(now), isNull);
    final manualAfter = await restarted.read(manualOutfitProvider.future);
    expect(manualAfter, isNotNull, reason: '解锁不再清手动');
    expect(manualAfter!.isManual, isTrue);
    expect(manualAfter.parts.map((p) => p.id).toSet(), manualIds);
    final log = await repo.today(outfitDateKey(now));
    expect(log, isNotNull);
    expect(log!.isManual, isTrue, reason: '解锁保留今日手动行');
    expect(await restarted.read(outfitDeckProvider.future), isNotEmpty);
    expect(textOf(tester, 'fitting-overview-worn-count'), '已穿 3 / 9 槽');
    expect(
      find.descendant(
        of: k('fitting-overview-worn-upper'),
        matching: find.text('薄长袖'),
      ),
      findsOneWidget,
      reason: '解锁后仍展示手动套',
    );
    expect(k('fitting-overview-lock-hint'), findsNothing);
    expect(
      find.descendant(
        of: k('fitting-overview-lock'),
        matching: find.text('锁定这套'),
      ),
      findsOneWidget,
    );
    expect(tester.widget<InkWell>(k('fitting-overview-edit')).onTap, isNotNull);
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T16（语义② + §5-2） ═══════════════════════════

  testWidgets('手动套再进三栏：初始=当前手动套（非推荐）；右栏排除已穿、被换下件回列', (
    tester,
  ) async {
    final container = await pumpOverview(tester, size: const Size(390, 844));
    final deck = await container.read(outfitDeckProvider.future);
    final rec = OutfitView.fromRecommendation(deck.first);
    final recEval = await evalOf(rec);
    final replaced = rec.firstInSlot(OutfitPartSlot.upperOuter)!;
    final used = rec.parts.map((p) => p.id).toSet();
    final clothes = await allClothes();
    final candidate = clothes.firstWhere(
      (c) => c.name == '薄外套' && !used.contains(c.id),
    );

    // 第一次进入：概览「换装」→ 三栏拖薄外套替换小羽绒外套 → 完成回概览（成手动套）。
    await tester.tap(k('fitting-overview-edit'));
    await tester.pumpAndSettle();
    expect(find.byType(FittingRoomPage), findsOneWidget);
    await dragOuterToUpper(tester, itemId: candidate.id);
    await waitSnackBarGone(tester);
    await tester.tap(k('fitting-done-button'));
    await tester.pumpAndSettle();
    expect(find.byType(FittingOverviewPage), findsOneWidget);
    expect(k('fitting-overview-ready'), findsOneWidget);
    final manual = await container.read(manualOutfitProvider.future);
    expect(manual, isNotNull);
    expect(manual!.parts.map((p) => p.id), contains(candidate.id));
    expect(manual.parts.map((p) => p.id), isNot(contains(replaced.id)));
    final evalNow = await evalOf(manual);
    expect(
      evalNow.warmthLine,
      isNot(recEval.warmthLine),
      reason: '手动套与推荐套评估必须不同，才能区分三栏初始摘要',
    );

    // 第二次进入：从概览「已穿」清单进三栏（走概览真实交接，不显式传 initialView）。
    await tester.tap(k('fitting-overview-worn-upper'));
    await tester.pumpAndSettle();
    expect(find.byType(FittingRoomPage), findsOneWidget);
    expect(k('fitting-middle-list'), findsOneWidget);
    expect(
      find.descendant(
        of: k('fitting-summary'),
        matching: find.text(evalNow.warmthLine),
      ),
      findsOneWidget,
      reason: '三栏初始摘要=当前手动套评估',
    );
    expect(
      find.descendant(
        of: k('fitting-summary'),
        matching: find.text(evalNow.conclusionLabel),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: k('fitting-summary'),
        matching: find.text(recEval.warmthLine),
      ),
      findsNothing,
      reason: '初始不是推荐首套',
    );

    // 打开右栏「类别 → 子衣柜」，并钉住 §5-2 的 24dp 紧凑按钮热区：
    // M2 IconButton 的 VisualDensity.compact 会把 tightFor(24,24) 缩成 16×16，
    // W5 改为 standard；这里直接断真实渲染尺寸，防止回退。
    await tester.tap(k('fitting-wardrobe-door'));
    await tester.pumpAndSettle();
    expect(
      tester.getSize(k('fitting-wardrobe-close')),
      const Size(24, 24),
      reason: '§5-2：右栏关闭按钮为 24×24 热区（唯一紧凑例外）',
    );
    await tester.tap(k('fitting-group-upperOuter'));
    await tester.pumpAndSettle();
    expect(
      tester.getSize(k('fitting-wardrobe-back')),
      const Size(24, 24),
      reason: '§5-2：子衣柜返回按钮为 24×24 热区',
    );
    expect(
      tester.getSize(k('fitting-wardrobe-close')),
      const Size(24, 24),
      reason: '§5-2：子衣柜关闭按钮为 24×24 热区',
    );

    // 右栏：已穿薄外套不列；被换下的小羽绒外套回列可再穿。
    expect(
      k('fitting-item-${candidate.id}'),
      findsNothing,
      reason: '已穿的薄外套不列右栏',
    );
    expect(
      k('fitting-item-${replaced.id}'),
      findsOneWidget,
      reason: '被换下的小羽绒外套回列可再穿',
    );
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T17（语义④） ═══════════════════════════

  testWidgets('衣橱更多→放进脏衣篓：落库清洗中、概览「1 件待洗」，推荐/概览/今天同步移除该件', (
    tester,
  ) async {
    final container = await pumpOverview(tester, size: const Size(420, 1200));
    expect(k('fitting-overview-ready'), findsOneWidget);
    final deck = await container.read(outfitDeckProvider.future);
    expect(deck, isNotEmpty);
    final rec = OutfitView.fromRecommendation(deck.first);
    final victim = rec.firstInSlot(OutfitPartSlot.upperOuter)!;
    final rows = await wardrobe.rows();
    final victimRow = rows.firstWhere((r) => 'c${r.id}' == victim.id);
    expect(rec.parts.map((p) => p.id), contains(victim.id));
    expect(
      deck.first.solution.garments.any((g) => g.id == victim.id),
      isTrue,
      reason: '夹具：该件必须在推荐首套里，移除后才有区分性',
    );
    expect(
      (await OutfitRepository(db).today(outfitDateKey(now)))!.isManual,
      isFalse,
      reason: '初始为推荐态（无手动/锁定）',
    );

    // 概览「衣橱」→ 该件行尾「更多」→ 放进脏衣篓。
    await tester.tap(k('fitting-overview-wardrobe-manage'));
    await tester.pumpAndSettle();
    expect(find.byType(WardrobePage), findsOneWidget);
    final menu = k('wardrobe-menu-clothing-${victimRow.id}');
    await tester.ensureVisible(menu);
    await tester.pumpAndSettle();
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('放进脏衣篓'));
    await tester.pumpAndSettle();
    final moved = await (db.select(
      db.clothings,
    )..where((t) => t.id.equals(victimRow.id))).getSingle();
    expect(moved.status, WearStatus.laundry);
    expect(moved.laundryDoneAt, isNull, reason: '放进脏衣篓 = 清洗中');
    expect(
      find.byKey(Key('wardrobe-row-clothing-${victimRow.id}')),
      findsNothing,
      reason: '放进脏衣篓后衣橱行消失',
    );
    await waitSnackBarGone(tester);
    await backFromRoute(tester);
    expect(find.byType(WardrobePage), findsNothing);
    expect(k('fitting-overview-ready'), findsOneWidget);

    // 概览：脏衣篓副文「1 件待洗」；推荐同步排除该件；摘要不再出现它。
    expect(find.text('1 件待洗'), findsOneWidget);
    expect(find.text('暂无待洗衣物'), findsNothing);
    final deckAfter = await container.read(outfitDeckProvider.future);
    expect(deckAfter, isNotEmpty);
    for (final recAfter in deckAfter) {
      expect(
        recAfter.solution.garments.any((g) => g.id == victim.id),
        isFalse,
        reason: '清洗中的件不应再进任何推荐',
      );
    }
    final afterRec = OutfitView.fromRecommendation(deckAfter.first);
    expect(
      textOf(tester, 'fitting-overview-worn-count'),
      '已穿 ${wornSummaryOf(afterRec).slotCount} / 9 槽',
    );
    expect(
      find.descendant(
        of: k('fitting-overview-worn-upper'),
        matching: find.textContaining(victim.name),
      ),
      findsNothing,
    );
    expect(find.textContaining('· 上外${victim.name}'), findsNothing);
    expect(
      find.textContaining(victim.name),
      findsNothing,
      reason: '概览不再展示已进脏衣篓的件',
    );

    // 今天推荐：同源 deck 不含该件；今天卡标题同步换成新推荐。
    final todayContainer = await pumpToday(tester);
    final todayDeck = await todayContainer.read(outfitDeckProvider.future);
    expect(todayDeck, isNotEmpty);
    for (final recToday in todayDeck) {
      expect(
        recToday.solution.garments.any((g) => g.id == victim.id),
        isFalse,
        reason: '今天推荐同样不含已进脏衣篓的件',
      );
    }
    final todayView = OutfitView.fromRecommendation(todayDeck.first);
    final todayTitle = [
      ...todayView.partsInSlot(OutfitPartSlot.upperShell),
      ...todayView.partsInSlot(OutfitPartSlot.upperOuter),
      ...todayView.partsInSlot(OutfitPartSlot.upperMid),
      ...todayView.partsInSlot(OutfitPartSlot.upperInner),
    ].take(3).map((p) => p.name).join(' + ');
    expect(todayTitle, isNotEmpty);
    expect(find.text(todayTitle), findsOneWidget);
    expect(
      find.textContaining(victim.name),
      findsNothing,
      reason: '今天卡不再展示已进脏衣篓的件',
    );
    expect(find.byKey(const Key('outfit-manual-badge')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

/// 保存永远失败、其余读取照常的仓库：用于验证失败提示 + 不破坏当前视图。
class _FailingSaveRepository extends OutfitRepository {
  _FailingSaveRepository(super.db);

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
