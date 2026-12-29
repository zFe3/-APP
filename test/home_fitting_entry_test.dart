import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Feedback;
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/app/widgets/app_widgets.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/datasources/weather/hourly_point.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/outfit_repository.dart';
import 'package:student_overview/data/repositories/wardrobe_repository.dart';
import 'package:student_overview/data/repositories/weather_repository.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/outfit_view.dart';
import 'package:student_overview/domain/weather_merger.dart';
import 'package:student_overview/features/fitting/fitting_overview_page.dart';
import 'package:student_overview/features/fitting/fitting_room_page.dart';
import 'package:student_overview/features/home/home_page.dart';
import 'package:student_overview/features/home/widgets/outfit_mannequin.dart';
import 'package:student_overview/features/laundry/laundry_page.dart';
import 'package:student_overview/features/wardrobe/wardrobe_page.dart';

/// R22 W1/W3 → R28 2B D-07..D-12：首页试衣间入口（旧穿搭卡「换装」/模型长按）
/// 迁到「今天 → 试衣间概览（C 纯概览）→ 全屏三栏」后的场景保留。
///
/// 旧控件（`outfit-fitting-button` / `outfit-lock-button` / `outfit-shuffle-button` /
/// `mannequin-part-*` / `outfit-candidate-tray`）已从今天页移除；本文件只保留
/// 仍成立的入口/锁定/越规则拖穿/手动套再进三栏语义，用新入口重写：
/// - T1 今天 `home-enter-fitting` → 概览 → 概览「换装」→ 三栏（不带定位）→ 完成；
/// - T2 概览已穿清单两行 → 三栏（初始即当前套、不带定位、与今天卡一致）；
/// - T3 概览衣柜门 → 三栏；衣橱 → WardrobePage；脏衣篓 → LaundryPage；
/// - T4 锁定在概览；今天锁定态仍可进试衣间；解锁恢复可进三栏；
/// - T5 20℃ 越规则拖厚羽绒服放行 + 提示 + 今天手动卡结论/徽标/保暖值 + 重启仍在；
/// - T6 手动套再进三栏：初始即当前手动套、右栏排除已穿/被换下件回列、摘要一致。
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
    Size size = const Size(390, 844),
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
          todoClockProvider.overrideWithValue(() => now),
          focusClockProvider.overrideWithValue(() => now),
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
      ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

  Finder k(String key) => find.byKey(Key(key));

  Finder byKeyPrefix(String prefix) => find.byWidgetPredicate((w) {
    final key = w.key;
    return key is ValueKey<String> && key.value.startsWith(prefix);
  });

  Finder badgeText(String badgeKey, String text) =>
      find.descendant(of: k(badgeKey), matching: find.text(text));

  String textOf(WidgetTester tester, String key) =>
      tester.widget<Text>(k(key)).data!;

  Future<void> waitSnackBarGone(WidgetTester tester) async {
    if (find.byType(SnackBar).evaluate().isNotEmpty) {
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    }
  }

  /// 今天页「进入试衣间」→ 试衣间概览（独立 HomePage 场景回退 push 概览页）。
  Future<void> enterOverview(WidgetTester tester) async {
    final enter = k('home-enter-fitting');
    await tester.ensureVisible(enter);
    await tester.pumpAndSettle();
    await tester.tap(enter);
    await tester.pumpAndSettle();
    expect(find.byType(FittingOverviewPage), findsOneWidget);
    expect(k('fitting-overview-ready'), findsOneWidget);
  }

  /// 概览「换装」→ 全屏三栏。
  Future<void> enterRoom(WidgetTester tester) async {
    final edit = k('fitting-overview-edit');
    await tester.ensureVisible(edit);
    await tester.pumpAndSettle();
    await tester.tap(edit);
    await tester.pumpAndSettle();
    expect(find.byType(FittingRoomPage), findsOneWidget);
    expect(k('fitting-middle-list'), findsOneWidget);
  }

  /// 三栏「完成」→ 回概览（先等 SnackBar 收起，避免盖住完成按钮）。
  Future<void> closeRoom(WidgetTester tester) async {
    await waitSnackBarGone(tester);
    await tester.tap(k('fitting-done-button'));
    await tester.pumpAndSettle();
    expect(find.byType(FittingRoomPage), findsNothing);
    expect(find.byType(FittingOverviewPage), findsOneWidget);
    expect(k('fitting-overview-ready'), findsOneWidget);
  }

  Future<void> backToToday(WidgetTester tester) async {
    await tester.tap(k('app-page-back'));
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(FittingOverviewPage), findsNothing);
  }

  Future<void> openGroup(WidgetTester tester, String group) async {
    final door = k('fitting-wardrobe-door');
    if (door.evaluate().isNotEmpty) {
      await tester.tap(door);
      await tester.pumpAndSettle();
    }
    if (k('fitting-wardrobe-categories').evaluate().isNotEmpty) {
      final cat = k('fitting-group-$group');
      await tester.ensureVisible(cat);
      await tester.pumpAndSettle();
      await tester.tap(cat);
      await tester.pumpAndSettle();
    }
  }

  /// 从右栏把某件拖到目标落点（默认上身落点区）。
  Future<void> dragSetterTo(
    WidgetTester tester,
    String itemId,
    Key targetKey, {
    String group = 'upperOuter',
  }) async {
    if (k('fitting-item-$itemId').evaluate().isEmpty) {
      await openGroup(tester, group);
    }
    final item = k('fitting-item-$itemId');
    await tester.ensureVisible(item);
    await tester.pumpAndSettle();
    final from = tester.getCenter(item);
    final to = tester.getCenter(find.byKey(targetKey));
    final gesture = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 650));
    await gesture.moveTo(to);
    await tester.pump(const Duration(milliseconds: 120));
    await gesture.up();
    await tester.pumpAndSettle();
  }

  void expectOldTodayControlsGone() {
    for (final key in const [
      'outfit-fitting-button',
      'outfit-lock-button',
      'outfit-shuffle-button',
      'laundry-basket-button',
      'outfit-candidate-tray',
    ]) {
      expect(k(key), findsNothing, reason: '旧控件 $key 已迁出今天页');
    }
    expect(byKeyPrefix('mannequin-part-'), findsNothing, reason: '今天页已无人体模型');
    expect(find.byType(OutfitMannequin), findsNothing);
  }

  // ═══════════════════════════ T1（原 D-07） ═══════════════════════════

  testWidgets('今天「进入试衣间」→ 概览 →「换装」进全屏三栏（不带定位）→ 完成回概览；旧模型/旧控件/旧候选面板不存在', (
    tester,
  ) async {
    await pumpHome(tester);
    expectOldTodayControlsGone();
    expect(k('home-enter-fitting'), findsOneWidget);

    await enterOverview(tester);
    expect(find.byType(OutfitMannequin), findsOneWidget, reason: '模型只在概览 hero');
    expect(k('outfit-candidate-tray'), findsNothing);
    expect(k('fitting-focus-label'), findsNothing);

    await enterRoom(tester);
    expect(k('outfit-candidate-tray'), findsNothing);
    expect(k('fitting-focus-label'), findsNothing, reason: '「换装」进入不聚焦具体层');
    expect(find.text('完成'), findsOneWidget);

    await closeRoom(tester);
    expect(k('fitting-overview-ready'), findsOneWidget);
    await backToToday(tester);
    expect(k('outfit-manual-hint'), findsNothing);
    expect(
      (await OutfitRepository(db).today(outfitDateKey(now)))!.isManual,
      isFalse,
      reason: '未做任何变化不写手动',
    );
  });

  // ═══════════════════════════ T2（原 D-08/D-09） ═══════════════════════════

  testWidgets('概览已穿清单两行 → 三栏：初始即当前推荐套、不带定位；上装/其它件与今天卡一致', (
    tester,
  ) async {
    await pumpHome(tester);
    await enterOverview(tester);
    final deck = await containerOf(tester).read(outfitDeckProvider.future);
    expect(deck, isNotEmpty);
    final view = OutfitView.fromRecommendation(deck.first);
    final worn = wornSummaryOf(view);
    expect(worn.upper, isNotEmpty);
    expect(worn.other, isNotEmpty);

    // 概览两行摘要：件数/名称由真实 view.parts 派生。
    expect(textOf(tester, 'fitting-overview-worn-count'), '已穿 ${worn.slotCount} / 9 槽');
    final upperNames = worn.upper.map((p) => p.name).join(' · ');
    final otherNames = worn.other.map((p) => p.name).join(' · ');
    expect(
      find.descendant(
        of: k('fitting-overview-worn-upper'),
        matching: find.text(upperNames),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: k('fitting-overview-worn-upper'),
        matching: find.text('${worn.upper.length} 件'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: k('fitting-overview-worn-other'),
        matching: find.text(otherNames),
      ),
      findsOneWidget,
    );

    // 上装行 → 三栏：初始即当前套；不带定位；已穿件在列、被换下的件不在。
    await tester.ensureVisible(k('fitting-overview-worn-upper'));
    await tester.pumpAndSettle();
    await tester.tap(k('fitting-overview-worn-upper'));
    await tester.pumpAndSettle();
    expect(find.byType(FittingRoomPage), findsOneWidget);
    expect(k('fitting-focus-label'), findsNothing);
    expect(textOf(tester, 'fitting-worn-count'), '${view.parts.length}');
    expect(k('fitting-worn-${worn.upper.first.id}'), findsOneWidget);
    for (final part in worn.upper) {
      expect(k('fitting-worn-${part.id}'), findsOneWidget);
    }
    await tester.tap(k('app-page-back'));
    await tester.pumpAndSettle();
    expect(find.byType(FittingOverviewPage), findsOneWidget);

    // 下装/鞋/头部/配件行 → 三栏：同样初始即当前套、不带定位。
    await tester.ensureVisible(k('fitting-overview-worn-other'));
    await tester.pumpAndSettle();
    await tester.tap(k('fitting-overview-worn-other'));
    await tester.pumpAndSettle();
    expect(find.byType(FittingRoomPage), findsOneWidget);
    expect(k('fitting-focus-label'), findsNothing);
    for (final part in worn.other) {
      expect(k('fitting-worn-${part.id}'), findsOneWidget);
    }
    await tester.tap(k('app-page-back'));
    await tester.pumpAndSettle();
    expect(find.byType(FittingOverviewPage), findsOneWidget);

    await backToToday(tester);
    // 今天卡与概览/三栏同一套：主标题含最外层上装名。
    expect(find.textContaining(worn.upper.first.name), findsWidgets);
    expect(
      (await OutfitRepository(db).today(outfitDateKey(now)))!.isManual,
      isFalse,
      reason: '只看不改不写手动',
    );
  });

  // ═══════════════════════════ T3（原 D-07 入口集合） ═══════════════════════════

  testWidgets('概览「衣柜门」→ 三栏；顶栏「衣橱」→ 衣橱管理；「脏衣篓」卡 → 脏衣篓；返回仍就绪', (
    tester,
  ) async {
    await pumpHome(tester);
    await enterOverview(tester);
    expect(find.text('暂无待洗衣物'), findsOneWidget);

    await tester.ensureVisible(k('fitting-overview-wardrobe-door'));
    await tester.pumpAndSettle();
    await tester.tap(k('fitting-overview-wardrobe-door'));
    await tester.pumpAndSettle();
    expect(find.byType(FittingRoomPage), findsOneWidget);
    expect(k('fitting-middle-list'), findsOneWidget);
    await tester.tap(k('app-page-back'));
    await tester.pumpAndSettle();
    expect(k('fitting-overview-ready'), findsOneWidget);

    await tester.tap(k('fitting-overview-wardrobe-manage'));
    await tester.pumpAndSettle();
    expect(find.byType(WardrobePage), findsOneWidget);
    expect(find.text('衣橱'), findsOneWidget);
    await tester.tap(k('app-page-back'));
    await tester.pumpAndSettle();
    expect(k('fitting-overview-ready'), findsOneWidget);

    await tester.ensureVisible(k('fitting-overview-laundry'));
    await tester.pumpAndSettle();
    await tester.tap(k('fitting-overview-laundry'));
    await tester.pumpAndSettle();
    expect(find.byType(LaundryPage), findsOneWidget);
    expect(find.byKey(const Key('laundry-empty')), findsOneWidget);
    await tester.tap(k('app-page-back'));
    await tester.pumpAndSettle();
    expect(k('fitting-overview-ready'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T4（原 D-10） ═══════════════════════════

  testWidgets('锁定入口在概览：锁后今天无锁定/换装键但「进入试衣间」仍可点；概览换装/两行/衣柜门/保存/换方案禁用；解锁恢复可进三栏', (
    tester,
  ) async {
    await pumpHome(tester);
    expect(k('outfit-lock-button'), findsNothing);
    expect(k('outfit-shuffle-button'), findsNothing);

    await enterOverview(tester);
    await tester.tap(k('fitting-overview-lock'));
    await tester.pumpAndSettle();
    await waitSnackBarGone(tester);
    expect(await db.select(db.outfitLocks).get(), hasLength(1));
    expect(
      find.descendant(
        of: k('fitting-overview-lock'),
        matching: find.text('已锁定'),
      ),
      findsOneWidget,
    );
    expect(k('fitting-overview-lock-hint'), findsOneWidget);
    expect(tester.widget<InkWell>(k('fitting-overview-edit')).onTap, isNull);
    for (final rowKey in const [
      'fitting-overview-worn-upper',
      'fitting-overview-worn-other',
    ]) {
      final row = tester.widget<MochiListRow>(k(rowKey));
      expect(row.onTap, isNull, reason: '$rowKey 锁后只读');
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
      tester.widget<MochiSecondaryButton>(k('fitting-overview-shuffle')).onPressed,
      isNull,
    );

    // 回今天：锁定态可见；旧换装/锁定按钮不存在；进入试衣间仍可点。
    await backToToday(tester);
    expect(textOf(tester, 'outfit-lock-status'), '已锁定');
    expect(k('outfit-locked-hint'), findsOneWidget);
    expect(k('outfit-feedback-locked-hint'), findsOneWidget);
    expect(
      tester.widget<InkWell>(k('outfit-feedback-slightlyCold')).onTap,
      isNull,
    );
    expect(k('outfit-lock-button'), findsNothing);
    expect(k('outfit-fitting-button'), findsNothing);
    expect(k('outfit-shuffle-button'), findsNothing);
    expect(tester.widget<InkWell>(k('home-enter-fitting')).onTap, isNotNull);

    // 仍可进概览；概览仍只读。
    await enterOverview(tester);
    expect(k('fitting-overview-lock-hint'), findsOneWidget);
    expect(tester.widget<InkWell>(k('fitting-overview-edit')).onTap, isNull);

    // 解锁 → 换装恢复可进三栏。
    await tester.tap(k('fitting-overview-lock'));
    await tester.pumpAndSettle();
    await waitSnackBarGone(tester);
    expect(await db.select(db.outfitLocks).get(), isEmpty);
    expect(k('fitting-overview-lock-hint'), findsNothing);
    expect(tester.widget<InkWell>(k('fitting-overview-edit')).onTap, isNotNull);
    await enterRoom(tester);
    expect(k('fitting-middle-list'), findsOneWidget);
    await closeRoom(tester);
    await backToToday(tester);
    expect(k('outfit-lock-status'), findsNothing);
    expect(k('outfit-locked-hint'), findsNothing);
    expect(k('outfit-manual-badge'), findsNothing);
    expect(k('outfit-manual-hint'), findsNothing);
  });

  // ═══════════════════════════ T5（原 D-11） ═══════════════════════════

  testWidgets('暖天（20℃）试衣间拖厚羽绒服到上身：放行 + 越规则提示；今天手动卡 =「可能偏热」+「手动」徽标 + 保暖值；重启仍在', (
    tester,
  ) async {
    await pumpHome(tester, feels: 20, temp: 22);
    final deck = await containerOf(tester).read(outfitDeckProvider.future);
    final baseView = OutfitView.fromRecommendation(deck.first);
    expect(
      baseView.parts.map((p) => p.name),
      containsAll(<String>['薄长袖', '薄裤子']),
      reason: '20℃ 推荐套不含外套（探针夹具）',
    );
    final used = baseView.parts.map((p) => p.id).toSet();
    final down = (await wardrobe.rows()).firstWhere(
      (r) => r.name == '厚羽绒服' && !used.contains('c${r.id}'),
    );

    await enterOverview(tester);
    expect(textOf(tester, 'fitting-overview-clo'), '0.15');
    await enterRoom(tester);
    await dragSetterTo(
      tester,
      'c${down.id}',
      const Key('fitting-zone-upper'),
    );

    // 位置兼容 → 放行；按现有评估：rWear 0.48890... / rNeed 0.10625 → 上身偏厚 → 可能偏热。
    expect(
      find.descendant(
        of: k('fitting-summary'),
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

    await closeRoom(tester);
    // 概览：同一手动套，结论/保暖值/规则提示与三栏同源。
    expect(textOf(tester, 'fitting-overview-clo'), '0.49');
    expect(
      find.descendant(
        of: k('fitting-overview-state'),
        matching: find.text('可能偏热'),
      ),
      findsOneWidget,
    );
    expect(k('fitting-overview-rules'), findsOneWidget);
    expect(find.textContaining('20℃ 以上不用穿羽绒'), findsOneWidget);
    expect(find.textContaining('· 上外厚羽绒服'), findsOneWidget);

    await backToToday(tester);
    // 今天手动卡：冷热结论 +「手动」徽标 + 保暖值 + 非阻塞提示；不再显示固定「手动搭配」。
    expect(k('outfit-manual-hint'), findsOneWidget);
    expect(find.text(kManualOutfitHint), findsOneWidget);
    expect(badgeText('outfit-fit-badge', '可能偏热'), findsOneWidget);
    expect(badgeText('outfit-manual-badge', '手动'), findsOneWidget);
    expect(find.textContaining('厚羽绒服'), findsWidgets);
    expect(find.text('保暖 0.49 clo'), findsOneWidget);
    expect(find.text('手动搭配'), findsNothing);
    final manual = await containerOf(tester).read(manualOutfitProvider.future);
    expect(manual, isNotNull);
    expect(manual!.fitLabel, '可能偏热');
    expect(manual.rNeed, closeTo(0.10625, 1e-9));
    expect(manual.rWear, closeTo(0.488908828125, 1e-9));

    // 重启（新 ProviderScope）：手动套仍在；概览同值。
    await pumpHome(tester, feels: 20, temp: 22);
    expect(k('outfit-manual-hint'), findsOneWidget);
    expect(badgeText('outfit-fit-badge', '可能偏热'), findsOneWidget);
    expect(badgeText('outfit-manual-badge', '手动'), findsOneWidget);
    expect(find.textContaining('厚羽绒服'), findsWidgets);
    expect(find.text('保暖 0.49 clo'), findsOneWidget);
    expect(find.text('手动搭配'), findsNothing);
    await enterOverview(tester);
    expect(textOf(tester, 'fitting-overview-clo'), '0.49');
    expect(
      find.descendant(
        of: k('fitting-overview-state'),
        matching: find.text('可能偏热'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('· 上外厚羽绒服'), findsOneWidget);
    await backToToday(tester);
    expect(
      (await OutfitRepository(db).today(outfitDateKey(now)))!.isManual,
      isTrue,
    );
  });

  // ═══════════════════════════ T6（原 D-12） ═══════════════════════════

  testWidgets('手动套再次进试衣间：初始即当前手动套；右栏排除已穿、被换下件回列；摘要与首页一致', (
    tester,
  ) async {
    await pumpHome(tester);
    final deck = await containerOf(tester).read(outfitDeckProvider.future);
    final firstView = OutfitView.fromRecommendation(deck.first);
    final wornDown = firstView.partsInSlot(OutfitPartSlot.upperOuter).first;
    expect(wornDown.name, '小羽绒外套');
    final used = firstView.parts.map((p) => p.id).toSet();
    final replacement = (await wardrobe.rows()).firstWhere(
      (r) => r.name == '薄外套' && !used.contains('c${r.id}'),
    );
    final replacementId = 'c${replacement.id}';

    // 第一次：今天 → 概览 → 换装 → 三栏，拖薄外套替换小羽绒外套 → 可能偏冷；回今天成手动套。
    await enterOverview(tester);
    await enterRoom(tester);
    await dragSetterTo(tester, replacementId, const Key('fitting-zone-upper'));
    await closeRoom(tester);
    expect(find.textContaining('· 上外薄外套'), findsOneWidget);
    expect(textOf(tester, 'fitting-overview-clo'), '0.50');
    expect(
      find.descendant(
        of: k('fitting-overview-state'),
        matching: find.text('可能偏冷'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: k('fitting-overview-worn-upper'),
        matching: find.textContaining('薄外套'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: k('fitting-overview-worn-upper'),
        matching: find.textContaining('小羽绒外套'),
      ),
      findsNothing,
    );
    await backToToday(tester);
    expect(k('outfit-manual-hint'), findsOneWidget);
    expect(badgeText('outfit-manual-badge', '手动'), findsOneWidget);
    expect(badgeText('outfit-fit-badge', '可能偏冷'), findsOneWidget);
    expect(find.textContaining('薄外套'), findsWidgets);
    expect(find.text('保暖 0.50 clo'), findsOneWidget);
    expect(find.textContaining('小羽绒外套'), findsNothing);

    // 第二次：从手动套进概览 → 三栏。
    await enterOverview(tester);
    await enterRoom(tester);
    // 初始摘要 = 当前手动套的评估（-10℃ 薄外套版 = 上身偏薄 → 可能偏冷 / 0.50 vs 0.57）。
    expect(
      find.descendant(
        of: k('fitting-summary'),
        matching: find.text('可能偏冷'),
      ),
      findsOneWidget,
    );
    expect(find.text('保暖 0.50 / 需要 0.57 clo'), findsOneWidget);
    // 右栏：已穿的薄外套不在列；被换下的小羽绒外套回列可再穿。
    await openGroup(tester, 'upperOuter');
    expect(k('fitting-item-$replacementId'), findsNothing);
    expect(k('fitting-item-${wornDown.id}'), findsOneWidget);

    await closeRoom(tester);
    await backToToday(tester);
    expect(
      (await OutfitRepository(db).today(outfitDateKey(now)))!.isManual,
      isTrue,
      reason: '再看/再开三栏没有改动时仍是原来的手动行',
    );
  });
}
