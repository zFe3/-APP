import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Feedback;
import 'package:student_overview/app/icons/unipage_icons.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/datasources/weather/hourly_point.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/outfit_repository.dart';
import 'package:student_overview/data/repositories/wardrobe_repository.dart';
import 'package:student_overview/data/repositories/weather_repository.dart';
import 'package:student_overview/domain/models.dart';
import 'package:student_overview/domain/outfit_view.dart';
import 'package:student_overview/domain/weather_merger.dart';
import 'package:student_overview/features/fitting/fitting_overview_page.dart';
import 'package:student_overview/features/fitting/fitting_room_page.dart';
import 'package:student_overview/features/home/home_page.dart';
import 'package:student_overview/features/laundry/laundry_page.dart';
import 'package:student_overview/features/wardrobe/wardrobe_page.dart';

/// R16 W2 脏衣篓入口 + 拖衣进篮 → R28 2B D-56..D-58：今天页的「拖衣进篮 / 篮子
/// 角标 / 衣柜顶栏」入口已迁出（今天页无 `outfit-drag-clothing-*` /
/// `laundry-basket-button` / 旧 4 图标顶栏）。脏衣篓入口改为：
/// 概览「脏衣篓」卡、衣橱顶栏「衣橱」+ 行尾「更多 → 放进脏衣篓」。
///
/// 本文件用新入口保留仍成立的三段语义：
/// - T1 衣橱「更多→放进脏衣篓」：落库清洗中、衣橱行消失、脏衣篓出现、概览/今天
///      推荐同步移除它；
/// - T2 三栏拖到别处（摘要条）松手不误触：仍可穿、脏衣篓仍空、不写手动；
/// - T3 洗护全流程与副文/推荐同步：清洗中→洗衣服→晾晒中（带洗护日期）→已可穿→
///      脏衣篓空、推荐恢复含该件。
void main() {
  late AppDatabase db;
  late DateTime now;
  late WardrobeRepository repo;
  late int outerId;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    now = DateTime(2026, 12, 21, 20);
    repo = WardrobeRepository(db, clock: () => now);
    await repo.addClothing(
      const ClothingItem(
        id: 'x',
        name: '保暖秋衣',
        role: LayerRole.base,
        warmth: 5,
        category: 'top',
      ),
    );
    outerId = await repo.addClothing(
      const ClothingItem(
        id: 'x',
        name: '厚羽绒服',
        role: LayerRole.insulation,
        warmth: 10,
        windBlock: 0.3,
        category: 'coat',
      ),
    );
    await repo.addClothing(
      const ClothingItem(
        id: 'x',
        name: '厚裤子',
        role: LayerRole.bottom,
        warmth: 7,
        category: 'pants',
      ),
    );
    await repo.addShoe(
      const ShoeItem(
        id: 'x',
        name: '运动鞋',
        category: ShoeCategory.running,
        warmth: 4,
        breathability: 4,
      ),
    );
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
    tester.view.physicalSize = const Size(420, 1200);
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
          weatherProvider.overrideWith((ref) async => fakeWeather()),
        ],
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder k(String key) => find.byKey(Key(key));

  Future<Clothing> clothingRow(int id) async =>
      (await (db.select(db.clothings)..where((t) => t.id.equals(id))).getSingle());

  Future<List<String>> itemNames() async =>
      (await db.select(db.outfitItems).get()).map((e) => e.nameSnapshot).toList();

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

  /// 概览 → 衣橱，在衣橱行尾「更多」里把某件放进脏衣篓，然后回到概览。
  Future<void> sendToLaundryViaWardrobe(WidgetTester tester) async {
    await tester.tap(k('fitting-overview-wardrobe-manage'));
    await tester.pumpAndSettle();
    expect(find.byType(WardrobePage), findsOneWidget);
    final menu = k('wardrobe-menu-clothing-$outerId');
    await tester.ensureVisible(menu);
    await tester.pumpAndSettle();
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('放进脏衣篓'));
    await tester.pumpAndSettle();
    await waitSnackBarGone(tester);
    await tester.tap(k('app-page-back'));
    await tester.pumpAndSettle();
    expect(find.byType(FittingOverviewPage), findsOneWidget);
    expect(k('fitting-overview-ready'), findsOneWidget);
  }

  Future<void> openLaundryFromOverview(WidgetTester tester) async {
    await tester.ensureVisible(k('fitting-overview-laundry'));
    await tester.pumpAndSettle();
    await tester.tap(k('fitting-overview-laundry'));
    await tester.pumpAndSettle();
    expect(find.byType(LaundryPage), findsOneWidget);
  }

  Future<void> longPressDrag(WidgetTester tester, Finder from, Finder to) async {
    final gesture = await tester.startGesture(tester.getCenter(from));
    await tester.pump(const Duration(milliseconds: 650));
    await gesture.moveTo(tester.getCenter(to));
    await tester.pump(const Duration(milliseconds: 120));
    await gesture.up();
    await tester.pumpAndSettle();
  }

  // ═══════════════════════════ T1（原 D-56/D-58 前半，语义④） ═══════════════════════════

  testWidgets('衣橱「更多→放进脏衣篓」：该件清洗中、衣橱行消失、脏衣篓出现；概览/今天推荐同步移除它', (
    tester,
  ) async {
    await pumpHome(tester);
    expect(find.textContaining('厚羽绒服'), findsOneWidget);
    // 今天页旧拖拽源 / 旧篮子角标 / 旧顶栏入口全部退役。
    expect(k('outfit-drag-clothing-$outerId'), findsNothing);
    expect(k('laundry-basket-button'), findsNothing);
    expect(k('laundry-basket-count'), findsNothing);
    expect(find.byIcon(UnipageIcons.laundryBasket), findsNothing);
    expect(k('outfit-fitting-button'), findsNothing);

    await enterOverview(tester);
    // 旧篮子图标合并为 UnipageIcons.laundryBasket；入口改在概览「脏衣篓」卡。
    expect(
      find.descendant(
        of: k('fitting-overview-laundry'),
        matching: find.byIcon(UnipageIcons.laundryBasket),
      ),
      findsOneWidget,
    );
    await sendToLaundryViaWardrobe(tester);

    // 落库：清洗中（无洗完时间）；衣橱行消失；其它件不受影响。
    var row = await clothingRow(outerId);
    expect(row.status, WearStatus.laundry);
    expect(row.laundryDoneAt, isNull, reason: '放进脏衣篓 = 清洗中');
    expect((await clothingRow(1)).status, WearStatus.available);

    // 概览：脏衣篓卡副文「1 件待洗」；当前推荐不再含厚羽绒服（推荐同步）。
    expect(find.text('1 件待洗'), findsOneWidget);
    expect(find.textContaining('厚羽绒服'), findsNothing);
    expect(find.textContaining('· 上外厚羽绒服'), findsNothing);

    // 脏衣篓页出现该件（清洗中/待洗）。
    await openLaundryFromOverview(tester);
    expect(find.byKey(Key('laundry-item-clothing-$outerId')), findsOneWidget);
    expect(find.text('清洗中（待洗）'), findsOneWidget);
    expect(find.textContaining('待洗'), findsWidgets);
    await tester.tap(k('app-page-back'));
    await tester.pumpAndSettle();
    expect(find.byType(FittingOverviewPage), findsOneWidget);

    // 回今天：卡片同步换成不含该件的推荐；今日行落库也不含它。
    await backToToday(tester);
    expect(find.textContaining('厚羽绒服'), findsNothing);
    expect(await itemNames(), isNot(contains('厚羽绒服')));
    expect(
      (await OutfitRepository(db).today(outfitDateKey(now)))!.isManual,
      isFalse,
      reason: '衣橱菜单入口直接走 sendToLaundry，不写手动',
    );
    row = await clothingRow(outerId);
    expect(row.status, WearStatus.laundry);
  });

  // ═══════════════════════════ T2（原 D-57） ═══════════════════════════

  testWidgets('三栏拖到别处（摘要条）松手不误触：仍可穿、脏衣篓仍空、不写手动；旧首页拖拽入口不存在', (
    tester,
  ) async {
    await pumpHome(tester);
    expect(k('outfit-drag-clothing-$outerId'), findsNothing);
    expect(k('laundry-basket-button'), findsNothing);
    final itemsBefore = await itemNames();
    final logBefore = await OutfitRepository(db).today(outfitDateKey(now));

    await enterOverview(tester);
    expect(find.text('暂无待洗衣物'), findsOneWidget);
    await enterRoom(tester);

    // 中列真实已穿件（厚羽绒服）拖到摘要条松手：不是任何落点 → no-op。
    final worn = k('fitting-worn-c$outerId');
    expect(worn, findsOneWidget);
    await longPressDrag(tester, worn, k('fitting-summary'));

    expect(find.byType(FittingRoomPage), findsOneWidget);
    expect(worn, findsOneWidget, reason: '松手仍在身上，未被脱下');
    expect(find.text(kManualOutfitHint), findsNothing);
    expect(find.textContaining('不能放到'), findsNothing);
    expect(k('fitting-wardrobe-drop-highlight'), findsNothing);
    final row = await clothingRow(outerId);
    expect(row.status, WearStatus.available, reason: '拖到别处不改变状态');
    expect(row.laundryDoneAt, isNull);
    expect(await db.select(db.outfits).get(), hasLength(1));
    expect((await db.select(db.outfits).getSingle()).id, logBefore!.id);
    expect(await itemNames(), itemsBefore);
    expect(
      (await OutfitRepository(db).today(outfitDateKey(now)))!.isManual,
      isFalse,
    );

    // 关三栏 → 概览仍空脏衣篓 → 今天仍正常穿厚羽绒服。
    await closeRoom(tester);
    expect(find.text('暂无待洗衣物'), findsOneWidget);
    expect(k('laundry-basket-count'), findsNothing);
    await backToToday(tester);
    expect(find.textContaining('厚羽绒服'), findsWidgets);
    expect(
      (await OutfitRepository(db).today(outfitDateKey(now)))!.isManual,
      isFalse,
    );
    expect((await clothingRow(outerId)).status, WearStatus.available);
  });

  // ═══════════════════════════ T3（原 D-58 后半，语义④） ═══════════════════════════

  testWidgets('洗护全流程与副文/推荐同步：清洗中→晾晒中（带洗护日期）→已可穿；脏衣篓空、推荐恢复含该件', (
    tester,
  ) async {
    await pumpHome(tester);
    await enterOverview(tester);
    await sendToLaundryViaWardrobe(tester);
    expect(find.text('1 件待洗'), findsOneWidget);
    expect(find.textContaining('厚羽绒服'), findsNothing);

    // 脏衣篓：洗衣服 → 晾晒中。
    await openLaundryFromOverview(tester);
    expect(find.byKey(Key('laundry-item-clothing-$outerId')), findsOneWidget);
    await tester.tap(k('laundry-wash-all'));
    await tester.pumpAndSettle();
    expect(find.text('晾晒中（还剩 2 天）'), findsOneWidget);
    final washed = await clothingRow(outerId);
    expect(washed.status, WearStatus.laundry);
    expect(washed.laundryDoneAt, isNotNull, reason: '洗衣服写入洗完时间');
    await waitSnackBarGone(tester);

    // 回概览：副文带最近洗护日期；推荐仍排除它。
    await tester.tap(k('app-page-back'));
    await tester.pumpAndSettle();
    expect(find.byType(FittingOverviewPage), findsOneWidget);
    expect(find.text('1 件待洗 · 12月21日洗护'), findsOneWidget);
    expect(find.textContaining('厚羽绒服'), findsNothing);

    // 再进脏衣篓 → 已可穿 → 空态；副文回「暂无待洗衣物」，推荐恢复含该件。
    await openLaundryFromOverview(tester);
    await tester.tap(k('laundry-mark-available-clothing-$outerId'));
    await tester.pumpAndSettle();
    await waitSnackBarGone(tester);
    expect(k('laundry-empty'), findsOneWidget);
    expect((await clothingRow(outerId)).status, WearStatus.available);
    await tester.tap(k('app-page-back'));
    await tester.pumpAndSettle();
    expect(find.byType(FittingOverviewPage), findsOneWidget);
    expect(find.text('暂无待洗衣物'), findsOneWidget);
    expect(find.textContaining('· 上外厚羽绒服'), findsOneWidget);

    // 回今天：推荐恢复含厚羽绒服；不写手动、不吃角标。
    await backToToday(tester);
    expect(find.textContaining('厚羽绒服'), findsWidgets);
    expect(await itemNames(), contains('厚羽绒服'));
    expect(k('laundry-basket-count'), findsNothing);
    expect(
      (await OutfitRepository(db).today(outfitDateKey(now)))!.isManual,
      isFalse,
    );
    expect((await clothingRow(outerId)).status, WearStatus.available);
  });
}
