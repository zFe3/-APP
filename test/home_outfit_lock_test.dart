import 'dart:convert';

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
import 'package:student_overview/domain/laundry.dart';
import 'package:student_overview/domain/outfit_view.dart';
import 'package:student_overview/domain/weather_merger.dart';
import 'package:student_overview/features/fitting/fitting_overview_page.dart';
import 'package:student_overview/features/fitting/fitting_room_page.dart';
import 'package:student_overview/features/home/home_page.dart';
import 'package:student_overview/features/laundry/laundry_page.dart';
import 'package:student_overview/features/wardrobe/wardrobe_page.dart';

/// R17 W2/W4 + R22 → R28 2B D-13..D-19：锁定入口从今天页迁到试衣间概览（C 纯概览）
/// 后的场景保留。
///
/// 旧今天页锁定/换一套/换装/拖脏衣篓/模型长按均移除；本文件用新链路重写：
/// - T1 概览锁定只读 + 今天锁定态（反馈禁写/仍可进试衣间）+ 锁定中天气/体育课不改卡
///      + 重启仍锁 + 解锁仅解锁定（推荐首套保持）；
/// - T2 锁定中衣橱「更多→放进脏衣篓」与洗护（洗衣服→晾晒中→已可穿）仍可用，今日行/
///      锁定快照不动，脏衣篓副文同步；
/// - T3 手动换装后锁定 = 当前手动这套；重启仍锁；解锁保留手动套；
/// - T4 手动换装（右栏排除清洗中）→ 冷热结论/落库/重启仍在 → 手动反馈不破坏手动；
/// - T5 三栏拖到别处松手不变；完成不写手动；旧面板/旧入口不存在；
/// - T6 手动换装后概览「换个方案」：换到下一套推荐并仍存为当日手动；
/// - T7 未锁定：概览「换个方案」落库当日手动；今天手动反馈仍写 calibration。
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

  String textOf(WidgetTester tester, String key) =>
      tester.widget<Text>(k(key)).data!;

  Future<Clothing> clothingRow(String name) async {
    final rows = await wardrobe.rows();
    return rows.firstWhere((r) => r.name == name);
  }

  Future<void> waitSnackBarGone(WidgetTester tester) async {
    if (find.byType(SnackBar).evaluate().isNotEmpty) {
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    }
  }

  Future<void> enterOverview(WidgetTester tester) async {
    final enter = k('home-enter-fitting');
    await tester.ensureVisible(enter);
    await tester.pumpAndSettle();
    await tester.tap(enter);
    await tester.pumpAndSettle();
    expect(find.byType(FittingOverviewPage), findsOneWidget);
    expect(k('fitting-overview-ready'), findsOneWidget);
  }

  Future<void> enterRoom(WidgetTester tester) async {
    final edit = k('fitting-overview-edit');
    await tester.ensureVisible(edit);
    await tester.pumpAndSettle();
    await tester.tap(edit);
    await tester.pumpAndSettle();
    expect(find.byType(FittingRoomPage), findsOneWidget);
    expect(k('fitting-middle-list'), findsOneWidget);
  }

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
    expect(byKeyPrefix('mannequin-part-'), findsNothing);
    expect(byKeyPrefix('outfit-drag-clothing-'), findsNothing);
  }

  void expectOverviewLocked(WidgetTester tester) {
    expect(
      find.descendant(
        of: k('fitting-overview-lock'),
        matching: find.text('已锁定'),
      ),
      findsOneWidget,
    );
    expect(k('fitting-overview-lock-hint'), findsOneWidget);
    expect(textOf(tester, 'fitting-overview-autosave'), '已锁定 · 只读');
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
  }

  // ═══════════════════════════ T1（原 D-13） ═══════════════════════════

  testWidgets('概览锁定只读 + 今天锁定态（反馈禁写、仍可进试衣间）+ 锁定中天气/体育课不改卡；重启仍锁；解锁仅解锁定', (
    tester,
  ) async {
    await pumpHome(tester);
    expectOldTodayControlsGone();
    final outer = await clothingRow('小羽绒外套');
    final itemsBefore = await db.select(db.outfitItems).get();
    final shoesBefore = await db.select(db.outfitShoes).get();
    final outfitBefore = await db.select(db.outfits).getSingle();

    await enterOverview(tester);
    expect(
      find.descendant(
        of: k('fitting-overview-lock'),
        matching: find.text('锁定这套'),
      ),
      findsOneWidget,
    );
    await tester.tap(k('fitting-overview-lock'));
    await tester.pumpAndSettle();
    await waitSnackBarGone(tester);

    // 锁定落库 + 概览只读；衣橱/脏衣篓仍可进（锁定只读不拦二级页）。
    expect(await db.select(db.outfitLocks).get(), hasLength(1));
    final lockRow = await db.select(db.outfitLocks).getSingle();
    expectOverviewLocked(tester);
    expect(
      tester.widget<MochiGroupCard>(k('fitting-overview-laundry')).onTap,
      isNotNull,
    );
    expect(
      tester.widget<MochiPillButton>(k('fitting-overview-wardrobe-manage')).onPressed,
      isNotNull,
    );

    // 今天锁定态：已锁定 + 提示齐全；反馈禁用且不写入；进入试衣间仍可点。
    await backToToday(tester);
    expect(textOf(tester, 'outfit-lock-status'), '已锁定');
    expect(k('outfit-locked-hint'), findsOneWidget);
    expect(find.textContaining('去试衣间可解锁'), findsOneWidget);
    expect(k('outfit-feedback-locked-hint'), findsOneWidget);
    expect(
      tester.widget<InkWell>(k('outfit-feedback-slightlyCold')).onTap,
      isNull,
    );
    expect(k('outfit-lock-button'), findsNothing);
    expect(k('outfit-shuffle-button'), findsNothing);
    expect(k('outfit-fitting-button'), findsNothing);
    expect(k('outfit-manual-badge'), findsNothing);
    expect(find.textContaining(outer.name), findsOneWidget);
    expect(tester.widget<InkWell>(k('home-enter-fitting')).onTap, isNotNull);

    final binsBefore = await db.select(db.calibrationBins).get();
    await tester.tap(k('outfit-feedback-slightlyCold'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(await db.select(db.calibrationBins).get(), hasLength(binsBefore.length));
    expect(k('outfit-feedback-result'), findsNothing);
    expect(containerOf(tester).read(outfitFeedbackProvider), isNull);

    // 重算入口：切体育课 + 刷新天气，锁定卡/快照/今日行都不变、不 saveToday。
    await tester.ensureVisible(find.text('体育课 · 室内'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('体育课 · 室内'));
    await tester.pumpAndSettle();
    await tester.tap(k('home-refresh-weather'));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'outfit-lock-status'), '已锁定');
    expect(k('outfit-locked-hint'), findsOneWidget);
    expect(find.textContaining(outer.name), findsOneWidget);
    expect(
      (await db.select(db.outfitItems).get()).map((e) => e.nameSnapshot),
      itemsBefore.map((e) => e.nameSnapshot),
    );
    expect(
      (await db.select(db.outfitShoes).get()).map((e) => e.nameSnapshot),
      shoesBefore.map((e) => e.nameSnapshot),
    );
    expect((await db.select(db.outfits).getSingle()).rNeed, outfitBefore.rNeed);
    expect((await db.select(db.outfits).getSingle()).isManual, isFalse);
    expect(
      (await db.select(db.outfitLocks).getSingle()).snapshotJson,
      lockRow.snapshotJson,
    );

    // 重启（新 ProviderScope）仍锁定同一套。
    await pumpHome(tester);
    expect(textOf(tester, 'outfit-lock-status'), '已锁定');
    expect(k('outfit-locked-hint'), findsOneWidget);
    expect(k('outfit-feedback-locked-hint'), findsOneWidget);
    expect(find.textContaining(outer.name), findsOneWidget);
    expect(await db.select(db.outfitLocks).get(), hasLength(1));

    // 解锁 → 只解锁定（锁的是推荐首套 → 仍回推荐首套）；今天锁定态消失、反馈可用、入口恢复。
    await enterOverview(tester);
    expectOverviewLocked(tester);
    await tester.tap(k('fitting-overview-lock'));
    await tester.pumpAndSettle();
    expect(find.text('已解锁'), findsOneWidget);
    await waitSnackBarGone(tester);
    expect(await db.select(db.outfitLocks).get(), isEmpty);
    expect(k('fitting-overview-lock-hint'), findsNothing);
    expect(tester.widget<InkWell>(k('fitting-overview-edit')).onTap, isNotNull);
    expect(
      await containerOf(tester).read(manualOutfitProvider.future),
      isNull,
      reason: '推荐首套无手动，解锁不产生手动',
    );
    await backToToday(tester);
    expect(k('outfit-lock-status'), findsNothing);
    expect(k('outfit-locked-hint'), findsNothing);
    expect(k('outfit-feedback-locked-hint'), findsNothing);
    expect(k('outfit-manual-badge'), findsNothing);
    expect(k('outfit-manual-hint'), findsNothing);
    expect(
      tester.widget<InkWell>(k('outfit-feedback-slightlyCold')).onTap,
      isNotNull,
    );
    expect(
      (await OutfitRepository(db).today(outfitDateKey(now)))!.isManual,
      isFalse,
    );
    expect(await containerOf(tester).read(outfitDeckProvider.future), isNotEmpty);
    expect((await db.select(db.outfitItems).get()).isNotEmpty, isTrue,
        reason: '解锁后推荐首套及今日明细仍在');
    expect(await db.select(db.calibrationBins).get(), isEmpty);
  });

  // ═══════════════════════════ T2（原 D-14，语义⑤） ═══════════════════════════

  testWidgets('锁定中衣橱「更多→放进脏衣篓」与洗护仍可用；今日行/锁定快照不动、脏衣篓副文同步', (
    tester,
  ) async {
    await pumpHome(tester);
    final outer = await clothingRow('小羽绒外套');
    await enterOverview(tester);
    await tester.tap(k('fitting-overview-lock'));
    await tester.pumpAndSettle();
    await waitSnackBarGone(tester);
    expect(await db.select(db.outfitLocks).get(), hasLength(1));
    final lockBefore = await db.select(db.outfitLocks).getSingle();
    final itemsBefore = await db.select(db.outfitItems).get();
    final shoesBefore = await db.select(db.outfitShoes).get();
    final outfitBefore = await db.select(db.outfits).getSingle();

    // 锁定中仍可进衣橱 → 行尾「更多」→ 放进脏衣篓。
    await tester.tap(k('fitting-overview-wardrobe-manage'));
    await tester.pumpAndSettle();
    expect(find.byType(WardrobePage), findsOneWidget);
    final menu = k('wardrobe-menu-clothing-${outer.id}');
    await tester.ensureVisible(menu);
    await tester.pumpAndSettle();
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('放进脏衣篓'));
    await tester.pumpAndSettle();
    await waitSnackBarGone(tester);

    var row = await (db.select(
      db.clothings,
    )..where((t) => t.id.equals(outer.id))).getSingle();
    expect(row.status, WearStatus.laundry);
    expect(row.laundryDoneAt, isNull, reason: '放进脏衣篓 = 清洗中');
    expect(k('wardrobe-row-clothing-${outer.id}'), findsNothing);

    // 回概览：仍锁定只读；脏衣篓副文 1 件待洗；锁定快照/今日行/明细未被动。
    await tester.tap(k('app-page-back'));
    await tester.pumpAndSettle();
    expect(k('fitting-overview-ready'), findsOneWidget);
    expectOverviewLocked(tester);
    expect(find.text('1 件待洗'), findsOneWidget);
    expect(find.textContaining('· 上外${outer.name}'), findsOneWidget);
    expect(
      (await db.select(db.outfitLocks).getSingle()).snapshotJson,
      lockBefore.snapshotJson,
    );
    expect(
      (await db.select(db.outfitItems).get()).map((e) => e.nameSnapshot),
      itemsBefore.map((e) => e.nameSnapshot),
    );
    expect(
      (await db.select(db.outfitShoes).get()).map((e) => e.nameSnapshot),
      shoesBefore.map((e) => e.nameSnapshot),
    );
    expect((await db.select(db.outfits).getSingle()).id, outfitBefore.id);
    expect((await db.select(db.outfits).getSingle()).rNeed, outfitBefore.rNeed);

    // 锁定中仍可进脏衣篓并「洗衣服」→ 晾晒中。
    await tester.ensureVisible(k('fitting-overview-laundry'));
    await tester.pumpAndSettle();
    await tester.tap(k('fitting-overview-laundry'));
    await tester.pumpAndSettle();
    expect(find.byType(LaundryPage), findsOneWidget);
    expect(find.byKey(Key('laundry-item-clothing-${outer.id}')), findsOneWidget);
    expect(find.text('清洗中（待洗）'), findsOneWidget);
    await tester.tap(k('laundry-wash-all'));
    await tester.pumpAndSettle();
    expect(find.text('晾晒中（还剩 2 天）'), findsOneWidget);
    row = await (db.select(
      db.clothings,
    )..where((t) => t.id.equals(outer.id))).getSingle();
    expect(row.laundryDoneAt, isNotNull, reason: '洗衣服写入洗完时间');
    await waitSnackBarGone(tester);

    // 回概览：仍锁；副文带最近洗护日期。
    await tester.tap(k('app-page-back'));
    await tester.pumpAndSettle();
    expect(k('fitting-overview-ready'), findsOneWidget);
    expect(find.text('1 件待洗 · 12月21日洗护'), findsOneWidget);
    expectOverviewLocked(tester);

    // 再进脏衣篓「已可穿」→ 回可穿；副文回「暂无待洗衣物」。
    await tester.ensureVisible(k('fitting-overview-laundry'));
    await tester.pumpAndSettle();
    await tester.tap(k('fitting-overview-laundry'));
    await tester.pumpAndSettle();
    await tester.tap(
      k('laundry-mark-available-clothing-${outer.id}'),
    );
    await tester.pumpAndSettle();
    await waitSnackBarGone(tester);
    expect(k('laundry-empty'), findsOneWidget);
    row = await (db.select(
      db.clothings,
    )..where((t) => t.id.equals(outer.id))).getSingle();
    expect(row.status, WearStatus.available);
    await tester.tap(k('app-page-back'));
    await tester.pumpAndSettle();
    expect(k('fitting-overview-ready'), findsOneWidget);
    expect(find.text('暂无待洗衣物'), findsOneWidget);
    expectOverviewLocked(tester);

    // 全程锁定快照/今日行/明细不变。
    expect(
      (await db.select(db.outfitLocks).getSingle()).snapshotJson,
      lockBefore.snapshotJson,
    );
    expect(
      (await db.select(db.outfitItems).get()).map((e) => e.nameSnapshot),
      itemsBefore.map((e) => e.nameSnapshot),
    );
    expect(
      (await db.select(db.outfitShoes).get()).map((e) => e.nameSnapshot),
      shoesBefore.map((e) => e.nameSnapshot),
    );
    expect((await db.select(db.outfits).getSingle()).id, outfitBefore.id);
    expect((await db.select(db.outfits).getSingle()).rNeed, outfitBefore.rNeed);
    expect((await db.select(db.outfits).getSingle()).isManual, isFalse);

    // 回今天仍是锁定快照这套、已锁定；旧拖拽/篮子入口不存在。
    await backToToday(tester);
    expect(textOf(tester, 'outfit-lock-status'), '已锁定');
    expect(k('outfit-locked-hint'), findsOneWidget);
    expect(find.textContaining(outer.name), findsOneWidget);
    expect(k('laundry-basket-button'), findsNothing);
    expect(byKeyPrefix('outfit-drag-clothing-'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  // ═══════════════════════════ T3（原 D-17，语义①） ═══════════════════════════

  testWidgets('试衣间手动换装后点锁定：锁的是当前手动这套；重启仍锁；解锁保留手动套', (
    tester,
  ) async {
    await pumpHome(tester);
    final target = await clothingRow('小羽绒外套');
    final candidate = await clothingRow('薄外套');
    final targetId = 'c${target.id}';
    final candidateId = 'c${candidate.id}';

    await enterOverview(tester);
    await enterRoom(tester);
    await dragSetterTo(tester, candidateId, const Key('fitting-zone-upper'));
    await closeRoom(tester);
    final manual = await containerOf(tester).read(manualOutfitProvider.future);
    expect(manual, isNotNull);
    expect(manual!.isManual, isTrue);
    expect(manual.parts.map((p) => p.id), contains(candidateId));
    expect(manual.parts.map((p) => p.id), isNot(contains(targetId)));

    // 概览点锁定：快照 = 当前手动套（含薄外套、不含被换下的小羽绒外套）。
    await tester.tap(k('fitting-overview-lock'));
    await tester.pumpAndSettle();
    await waitSnackBarGone(tester);
    final lockRow = await db.select(db.outfitLocks).getSingle();
    final snapshot = jsonDecode(lockRow.snapshotJson) as Map<String, dynamic>;
    final parts = (snapshot['parts'] as List).cast<Map<String, dynamic>>();
    expect(
      parts.any((p) => p['id'] == candidateId && p['name'] == '薄外套'),
      isTrue,
      reason: '锁定快照包含试衣间换装后的当前这套',
    );
    expect(parts.any((p) => p['id'] == targetId), isFalse);
    expect(snapshot['isManual'], isTrue);
    expect(snapshot['fitLabel'], '可能偏冷');
    expect(
      (await db.select(db.outfits).getSingle()).isManual,
      isTrue,
      reason: '锁定不覆盖手动行',
    );

    // 回今天：锁定态仍显示手动这套（手动徽标/提示/冷热结论都在）。
    await backToToday(tester);
    expect(textOf(tester, 'outfit-lock-status'), '已锁定');
    expect(k('outfit-locked-hint'), findsOneWidget);
    expect(k('outfit-manual-badge'), findsOneWidget);
    expect(k('outfit-manual-hint'), findsOneWidget);
    expect(find.textContaining('薄外套'), findsOneWidget);
    expect(find.text('手动搭配'), findsNothing);

    // 重启仍锁同一套。
    await pumpHome(tester);
    expect(textOf(tester, 'outfit-lock-status'), '已锁定');
    expect(k('outfit-locked-hint'), findsOneWidget);
    expect(k('outfit-manual-badge'), findsOneWidget);
    expect(find.textContaining('薄外套'), findsOneWidget);
    expect(await db.select(db.outfitLocks).get(), hasLength(1));
    expect(
      (await OutfitRepository(db).today(outfitDateKey(now)))!.isManual,
      isTrue,
    );

    // 概览解锁：只解锁定，保留当前手动套（仍「手动」徽标；今天锁定态消失）。
    await enterOverview(tester);
    expectOverviewLocked(tester);
    await tester.tap(k('fitting-overview-lock'));
    await tester.pumpAndSettle();
    expect(find.text('已解锁'), findsOneWidget);
    await waitSnackBarGone(tester);
    expect(await db.select(db.outfitLocks).get(), isEmpty);
    expect(k('fitting-overview-lock-hint'), findsNothing);
    final manualAfter = await containerOf(tester).read(
      manualOutfitProvider.future,
    );
    expect(manualAfter, isNotNull, reason: '解锁不再清手动');
    expect(manualAfter!.isManual, isTrue);
    await backToToday(tester);
    expect(k('outfit-lock-status'), findsNothing);
    expect(k('outfit-locked-hint'), findsNothing);
    expect(k('outfit-manual-hint'), findsOneWidget);
    expect(k('outfit-manual-badge'), findsOneWidget);
    expect(find.textContaining(candidate.name), findsOneWidget);
    expect(find.textContaining(target.name), findsNothing);
    final repo = OutfitRepository(db);
    expect(await repo.manualView(now), isNotNull);
    expect((await repo.today(outfitDateKey(now)))!.isManual, isTrue);
    final deck = await containerOf(tester).read(outfitDeckProvider.future);
    expect(deck, isNotEmpty);
    expect(
      (await db.select(db.outfitItems).get()).any(
        (i) => i.nameSnapshot == candidate.name,
      ),
      isTrue,
      reason: '解锁保留手动明细（薄外套仍在）',
    );
  });

  // ═══════════════════════════ T4（原 D-15） ═══════════════════════════

  testWidgets('右栏排除清洗中 → 拖薄外套替换小羽绒 → 冷热结论 + 手动/落库/重启仍在 → 手动反馈不破坏手动', (
    tester,
  ) async {
    await pumpHome(tester);
    var rec = await containerOf(tester).read(outfitDeckProvider.future);
    var view = OutfitView.fromRecommendation(rec.first);
    final firstOuter = view.partsInSlot(OutfitPartSlot.upperOuter).first;
    expect(firstOuter.name, '小羽绒外套');

    // 先挑一件外层候选（厚外套（抓绒））送洗，验证三栏右栏实时排除「清洗中」。
    final toWash = await clothingRow('厚外套（抓绒）');
    await containerOf(tester).read(laundryProvider.notifier).sendToLaundry(
      LaundryRef(
        kind: LaundryKind.clothing,
        id: toWash.id,
        name: toWash.name,
      ),
    );
    await tester.pumpAndSettle();
    rec = await containerOf(tester).read(outfitDeckProvider.future);
    view = OutfitView.fromRecommendation(rec.first);
    expect(view.partsInSlot(OutfitPartSlot.upperOuter).first.name, '小羽绒外套');
    final candidate = await clothingRow('薄外套');

    await enterOverview(tester);
    await enterRoom(tester);
    await openGroup(tester, 'upperOuter');
    expect(
      k('fitting-item-c${toWash.id}'),
      findsNothing,
      reason: '清洗中的件不列进三栏右栏',
    );
    expect(
      k('fitting-item-c${firstOuter.id.substring(1)}'),
      findsNothing,
      reason: '已穿在身上的件不在右栏',
    );
    expect(k('fitting-item-c${candidate.id}'), findsOneWidget);

    await dragSetterTo(tester, 'c${candidate.id}', const Key('fitting-zone-upper'));
    // 替换生效：-10℃ 薄长袖 + 卫衣 + 薄外套 + 加绒冬裤 → 上身偏薄 → 可能偏冷。
    expect(
      k('fitting-item-c${candidate.id}'),
      findsNothing,
      reason: '换上的件从右栏消失（已穿在身上）',
    );
    expect(
      find.descendant(
        of: k('fitting-summary'),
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

    // 完成回概览 → 今天：手动卡结论 +「手动」徽标 + 保暖值 + 非阻塞提示。
    await closeRoom(tester);
    expect(textOf(tester, 'fitting-overview-clo'), '0.50');
    expect(
      find.descendant(
        of: k('fitting-overview-state'),
        matching: find.text('可能偏冷'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('· 上外薄外套'), findsOneWidget);
    await backToToday(tester);
    expect(k('outfit-manual-hint'), findsOneWidget);
    expect(find.text(kManualOutfitHint), findsOneWidget);
    expect(
      find.descendant(
        of: k('outfit-fit-badge'),
        matching: find.text('可能偏冷'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: k('outfit-manual-badge'),
        matching: find.text('手动'),
      ),
      findsOneWidget,
    );
    expect(find.text('手动搭配'), findsNothing);
    expect(find.textContaining('薄外套'), findsWidgets);
    expect(find.text('保暖 0.50 clo'), findsOneWidget);

    // 手动方案上反馈：写 calibration，但手动这套不能被重算掉。
    final cold = k('outfit-feedback-slightlyCold');
    await tester.ensureVisible(cold);
    await tester.pumpAndSettle();
    await tester.tap(cold);
    await tester.pumpAndSettle();
    expect(await db.select(db.calibrationBins).get(), isNotEmpty);
    final afterFeedback = await OutfitRepository(db).today(outfitDateKey(now));
    expect(afterFeedback!.isManual, isTrue);
    expect(afterFeedback.feedback, Feedback.slightlyCold);
    expect(find.textContaining('薄外套'), findsWidgets);
    expect(find.textContaining('会用于之后推荐校准'), findsOneWidget);

    // 重启仍在：仍显示手动这套、冷热结论与提示。
    await pumpHome(tester);
    expect(k('outfit-manual-hint'), findsOneWidget);
    expect(find.textContaining('薄外套'), findsWidgets);
    expect(
      find.descendant(
        of: k('outfit-fit-badge'),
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

  // ═══════════════════════════ T5（原 D-16） ═══════════════════════════

  testWidgets('三栏拖到别处松手不变；「完成」关闭不写手动、普通卡恢复；旧面板/旧入口不存在', (
    tester,
  ) async {
    await pumpHome(tester);
    expect(k('outfit-candidate-tray'), findsNothing);
    final rec = await containerOf(tester).read(outfitDeckProvider.future);
    final view = OutfitView.fromRecommendation(rec.first);
    final used = view.parts.map((p) => p.id).toSet();
    final candidate = (await wardrobe.rows()).firstWhere((r) {
      final id = 'c${r.id}';
      final isOuter =
          r.layerRole == LayerRole.outerLight ||
          r.layerRole == LayerRole.insulation;
      return isOuter && !used.contains(id);
    });
    final itemsBefore = await db.select(db.outfitItems).get();
    final logBefore = await OutfitRepository(db).today(outfitDateKey(now));
    expect(logBefore, isNotNull);
    final candidateId = 'c${candidate.id}';

    await enterOverview(tester);
    expect(k('fitting-overview-ready'), findsOneWidget);
    await enterRoom(tester);
    expect(k('fitting-focus-label'), findsNothing, reason: '换装进入不带定位');
    await openGroup(tester, 'upperOuter');
    final item = k('fitting-item-$candidateId');
    expect(item, findsOneWidget);
    await tester.ensureVisible(item);
    await tester.pumpAndSettle();
    final from = tester.getCenter(item);
    final to = tester.getCenter(k('fitting-summary'));
    final gesture = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 650));
    await gesture.moveTo(to);
    await tester.pump(const Duration(milliseconds: 120));
    await gesture.up();
    await tester.pumpAndSettle();

    // 拖到摘要条（栏外）→ no-op：仍在右栏、不写库、不弹提示。
    expect(find.byType(FittingRoomPage), findsOneWidget);
    expect(item, findsOneWidget);
    expect(find.text(kManualOutfitHint), findsNothing);
    expect(find.textContaining('不能放到'), findsNothing);
    expect(
      (await db.select(db.clothings).get()).map((c) => c.status),
      everyElement(WearStatus.available),
    );
    expect(
      (await db.select(db.outfitItems).get()).map((e) => e.nameSnapshot),
      itemsBefore.map((e) => e.nameSnapshot),
    );
    expect((await OutfitRepository(db).today(outfitDateKey(now)))!.isManual, isFalse);
    expect((await db.select(db.outfits).getSingle()).id, logBefore!.id);

    // 完成 → 概览普通卡；不写手动。
    await closeRoom(tester);
    expect(k('fitting-overview-ready'), findsOneWidget);
    expect(await containerOf(tester).read(manualOutfitProvider.future), isNull);
    expect(
      (await OutfitRepository(db).today(outfitDateKey(now)))!.isManual,
      isFalse,
    );

    await backToToday(tester);
    expect(k('outfit-manual-hint'), findsNothing);
    expect(k('outfit-manual-badge'), findsNothing);
    expect(k('outfit-candidate-tray'), findsNothing);
    expect(k('outfit-fitting-button'), findsNothing);
    expect(k('outfit-lock-button'), findsNothing);
    expect(k('outfit-shuffle-button'), findsNothing);
    expect(find.text('手动搭配'), findsNothing);
    expect(find.textContaining('小羽绒外套'), findsOneWidget);
    expect(
      (await OutfitRepository(db).today(outfitDateKey(now)))!.isManual,
      isFalse,
    );
  });

  // ═══════════════════════════ T6（原 D-18） ═══════════════════════════

  testWidgets('手动换装后概览「换个方案」：换到下一套推荐并仍存为当日手动；可继续换', (
    tester,
  ) async {
    await pumpHome(tester);
    final candidate = await clothingRow('薄外套');
    await enterOverview(tester);
    final container = containerOf(tester);
    final deck = await container.read(outfitDeckProvider.future);
    expect(deck.length, greaterThan(1));

    await enterRoom(tester);
    await dragSetterTo(
      tester,
      'c${candidate.id}',
      const Key('fitting-zone-upper'),
    );
    await closeRoom(tester);
    final manual = await container.read(manualOutfitProvider.future);
    expect(manual, isNotNull);
    expect(manual!.isManual, isTrue);

    // 期望：以当前展示手动套为基准，从下一套开始找第一套与当前衣裤不同的推荐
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
    final expectedWorn = wornSummaryOf(expectedView);

    await tester.tap(k('fitting-overview-shuffle'));
    await tester.pumpAndSettle();
    expect(find.text('已换成下一套推荐，今天保持这套'), findsOneWidget);
    final manualAfter = await container.read(manualOutfitProvider.future);
    expect(manualAfter, isNotNull, reason: '换个方案后仍为当日手动');
    expect(manualAfter!.isManual, isTrue);
    expect(
      manualAfter.parts.map((p) => p.id).toSet(),
      expectedView.parts.map((p) => p.id).toSet(),
    );
    expect(k('fitting-overview-lock-hint'), findsNothing);

    final log = await OutfitRepository(db).today(outfitDateKey(now));
    expect(log, isNotNull);
    expect(log!.isManual, isTrue, reason: '换个方案后仍落为当日手动');
    expect(log.rNeed, closeTo(expected.solution.rNeed, 1e-9));
    expect(log.rWear, closeTo(expected.solution.rWear, 1e-9));

    // 覆盖后明细 = 期望推荐那套（手动那套的独有件不再留在 DB）。
    final itemNames = (await db.select(db.outfitItems).get())
        .map((e) => e.nameSnapshot)
        .toSet();
    final expectedGarments = expected.solution.garments
        .map((g) => g.name)
        .toSet();
    expect(itemNames, containsAll(expectedGarments));
    final manualOnly = manual.parts
        .where(
          (p) =>
              p.slot != OutfitPartSlot.shoe &&
              p.slot != OutfitPartSlot.head &&
              p.slot != OutfitPartSlot.accessory,
        )
        .map((p) => p.name)
        .toSet()
        .difference(expectedGarments);
    for (final name in manualOnly) {
      expect(itemNames, isNot(contains(name)), reason: '手动件 $name 应已被覆盖');
    }

    // 概览视图切到换到的那套推荐（作为当日手动）：已穿计数/两行摘要/外层名与期望一致。
    expect(
      textOf(tester, 'fitting-overview-worn-count'),
      '已穿 ${expectedWorn.slotCount} / 9 槽',
    );
    expect(
      find.descendant(
        of: k('fitting-overview-worn-upper'),
        matching: find.text(expectedWorn.upper.map((p) => p.name).join(' · ')),
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        '· 上外${expectedView.partsInSlot(OutfitPartSlot.upperOuter).first.name}',
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<MochiSecondaryButton>(k('fitting-overview-shuffle')).onPressed,
      isNotNull,
      reason: '仍是手动态，可继续换',
    );

    // 回今天：仍显示换到的那套手动（手动徽标/提示在），不是旧手动套、也不是推荐首套。
    await waitSnackBarGone(tester);
    await backToToday(tester);
    expect(k('outfit-manual-hint'), findsOneWidget);
    expect(k('outfit-manual-badge'), findsOneWidget);
    expect(k('outfit-feedback-locked-hint'), findsNothing);
    expect(
      find.textContaining(
        expectedView.partsInSlot(OutfitPartSlot.upperOuter).first.name,
      ),
      findsWidgets,
    );
    expect(
      (await OutfitRepository(db).today(outfitDateKey(now)))!.isManual,
      isTrue,
    );
  });

  // ═══════════════════════════ T7（原 D-19） ═══════════════════════════

  testWidgets('未锁定：概览「换个方案」落库当日手动；今天卡仍手动；反馈 chip 仍写 calibration', (
    tester,
  ) async {
    await pumpHome(tester);
    await enterOverview(tester);
    final container = containerOf(tester);
    final deck = await container.read(outfitDeckProvider.future);
    expect(deck.length, greaterThan(1));
    final beforeView = OutfitView.fromRecommendation(deck.first);
    final afterView = OutfitView.fromRecommendation(deck[1]);
    final beforeWorn = wornSummaryOf(beforeView);
    final afterWorn = wornSummaryOf(afterView);
    final beforeUpper = beforeWorn.upper.map((p) => p.name).join(' · ');
    final afterUpper = afterWorn.upper.map((p) => p.name).join(' · ');
    expect(afterUpper, isNot(beforeUpper), reason: 'deck 第 2 套应换了衣服');

    final logBefore = await OutfitRepository(db).today(outfitDateKey(now));
    expect(logBefore, isNotNull);
    expect(logBefore!.isManual, isFalse);

    await tester.tap(k('fitting-overview-shuffle'));
    await tester.pumpAndSettle();
    expect(find.text('已换成下一套推荐，今天保持这套'), findsOneWidget);

    // 概览卡/模型切到下一套（作为当日手动）。
    expect(k('fitting-overview-model'), findsOneWidget);
    expect(
      textOf(tester, 'fitting-overview-worn-count'),
      '已穿 ${afterWorn.slotCount} / 9 槽',
    );
    expect(
      find.descendant(
        of: k('fitting-overview-worn-upper'),
        matching: find.text(afterUpper),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: k('fitting-overview-worn-upper'),
        matching: find.text(beforeUpper),
      ),
      findsNothing,
    );

    // 推荐态换个方案：写为当日手动（isManual=true、明细=换到的那套）。
    final manualAfter = await container.read(manualOutfitProvider.future);
    expect(manualAfter, isNotNull);
    expect(manualAfter!.isManual, isTrue);
    expect(
      manualAfter.parts.map((p) => p.id).toSet(),
      afterView.parts.map((p) => p.id).toSet(),
    );
    final logAfter = await OutfitRepository(db).today(outfitDateKey(now));
    expect(logAfter!.id, logBefore.id, reason: '仍写同一行今日 outfit');
    expect(logAfter.isManual, isTrue);
    expect(logAfter.rNeed, closeTo(deck[1].solution.rNeed, 1e-9));
    expect(logAfter.rWear, closeTo(deck[1].solution.rWear, 1e-9));
    expect(
      (await db.select(db.outfitItems).get())
          .map((e) => e.nameSnapshot)
          .toSet(),
      containsAll(deck[1].solution.garments.map((g) => g.name)),
    );

    // 回今天：卡片仍是换到的那套手动；反馈 chip 仍写 calibration（手动口径）。
    await waitSnackBarGone(tester);
    await backToToday(tester);
    expect(k('outfit-manual-hint'), findsOneWidget);
    expect(k('outfit-manual-badge'), findsOneWidget);
    expect(
      find.textContaining(
        afterView.partsInSlot(OutfitPartSlot.upperOuter).first.name,
      ),
      findsWidgets,
    );
    final cold = k('outfit-feedback-slightlyCold');
    await tester.ensureVisible(cold);
    await tester.pumpAndSettle();
    await tester.tap(cold);
    await tester.pumpAndSettle();
    expect(await db.select(db.calibrationBins).get(), isNotEmpty);
    final vote = containerOf(tester).read(outfitFeedbackProvider);
    expect(vote, isNotNull);
    expect(vote!.feedback, Feedback.slightlyCold);
    expect(vote.manual, isTrue, reason: '今天卡是手动套，反馈走手动口径');
    expect(k('outfit-feedback-result'), findsOneWidget);
    expect(find.textContaining('已记下：有点冷'), findsOneWidget);
    expect(find.textContaining('不改当前手动搭配'), findsOneWidget);
    expect(find.textContaining('会用于之后推荐校准'), findsOneWidget);
    expect(find.textContaining('已按新偏置重算'), findsNothing);
    expect(
      (await OutfitRepository(db).today(outfitDateKey(now)))!.isManual,
      isTrue,
      reason: '手动反馈不覆盖手动套',
    );
  });
}
