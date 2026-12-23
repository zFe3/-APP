import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/wardrobe_repository.dart';
import 'package:student_overview/domain/models.dart';
import 'package:student_overview/domain/outfit_service.dart';
import 'package:student_overview/domain/weather_digest.dart';
import 'package:student_overview/features/home/home_page.dart';
import 'package:student_overview/features/laundry/laundry_page.dart';
import 'package:student_overview/features/wardrobe/wardrobe_page.dart';
import 'package:student_overview/app/icons/phosphor_icons.dart';

/// R16 W2：脏衣篓入口在穿搭推荐旁；今天穿的衣服可长按拖进篮子；
/// 拖到别处不误触；衣柜菜单保留兜底入口。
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

  void usePhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(420, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Widget scoped(Widget child, {Key? key}) => ProviderScope(
    key: key,
    overrides: [
      dbProvider.overrideWithValue(db),
      laundryClockProvider.overrideWithValue(() => now),
      todoClockProvider.overrideWithValue(() => now),
      focusClockProvider.overrideWithValue(() => now),
      // 直接用可穿衣柜算推荐：不渲染真实天气卡（测试字体下会溢出），
      // 但仍走真实推荐/落库链路。
      outfitDeckProvider.overrideWith((ref) async {
        final rows = await ref.watch(wardrobeRowsProvider.future);
        final shoes = await ref.watch(shoeRowsProvider.future);
        return const OutfitService().recommendAll(
          digest: const WeatherDigest(feels: -10, windScale: 2, precipProb: 0),
          wardrobe: rows.map(clothingToDomain).toList(),
          shoes: shoes.map(shoeToDomain).toList(),
        );
      }),
    ],
    child: MaterialApp(home: child),
  );

  Future<void> pumpHome(WidgetTester tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(scoped(const HomePage()));
    await tester.pumpAndSettle();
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

  testWidgets('长按今日穿搭里的外套拖进篮子 → 该件清洗中、推荐里消失、角标 +1', (tester) async {
    await pumpHome(tester);

    final dragSource = find.byKey(Key('outfit-drag-clothing-$outerId'));
    expect(dragSource, findsOneWidget, reason: '外套应出现在今日穿搭推荐里');
    expect(find.byKey(const Key('laundry-basket-count')), findsNothing);
    // 入口在穿搭推荐旁，不在 AppBar。
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byIcon(PhosphorRegular.basket),
      ),
      findsNothing,
    );
    expect(find.byKey(const Key('laundry-basket-button')), findsOneWidget);

    final basket = tester.getCenter(
      find.byKey(const Key('laundry-basket-button')),
    );
    await longPressDrag(tester, dragSource, basket);

    final row = await (db.select(
      db.clothings,
    )..where((t) => t.id.equals(outerId))).getSingle();
    expect(row.status, WearStatus.laundry);
    expect(row.laundryDoneAt, isNull, reason: '拖进篮子 = 清洗中');
    expect(row.dryDays, isNull);
    expect(find.byKey(const Key('laundry-basket-count')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('laundry-basket-count')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(Key('outfit-drag-clothing-$outerId')),
      findsNothing,
      reason: '放进脏衣篓后推荐不再出现它',
    );
    expect(find.text('厚羽绒服'), findsNothing);

    // 点篮子进脏衣篓：出现在「清洗中（待洗）」。
    await tester.tap(find.byKey(const Key('laundry-basket-button')));
    await tester.pumpAndSettle();
    expect(find.byType(LaundryPage), findsOneWidget);
    expect(find.text('清洗中（待洗）'), findsOneWidget);
    expect(find.byKey(Key('laundry-item-clothing-$outerId')), findsOneWidget);
    expect(find.textContaining('待洗'), findsWidgets);
  });

  testWidgets('长按拖到别处（非篮子）松手不误触：仍可穿、角标不变', (tester) async {
    await pumpHome(tester);
    final dragSource = find.byKey(Key('outfit-drag-clothing-$outerId'));
    expect(dragSource, findsOneWidget);

    final elsewhere = tester.getCenter(find.text('今天没体育课'));
    await longPressDrag(tester, dragSource, elsewhere);

    final row = await (db.select(
      db.clothings,
    )..where((t) => t.id.equals(outerId))).getSingle();
    expect(row.status, WearStatus.available, reason: '拖到别处不改变状态');
    expect(row.laundryDoneAt, isNull);
    expect(find.byKey(const Key('laundry-basket-count')), findsNothing);
    expect(find.byKey(Key('outfit-drag-clothing-$outerId')), findsOneWidget);
  });

  testWidgets('衣柜菜单「放进脏衣篓」兜底入口同效；首页角标与推荐同步', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(scoped(const HomePage()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('衣柜'));
    await tester.pumpAndSettle();
    expect(find.byType(WardrobePage), findsOneWidget);

    final menu = find.byKey(Key('wardrobe-menu-clothing-$outerId'));
    expect(menu, findsOneWidget);
    await tester.ensureVisible(menu);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('放进脏衣篓'));
    await tester.pumpAndSettle();

    final row = await (db.select(
      db.clothings,
    )..where((t) => t.id.equals(outerId))).getSingle();
    expect(row.status, WearStatus.laundry);
    expect(row.laundryDoneAt, isNull);
    expect(
      find.byKey(Key('wardrobe-menu-clothing-$outerId')),
      findsNothing,
      reason: '放进脏衣篓后不再留在衣柜可穿列表',
    );

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('laundry-basket-count')), findsOneWidget);
    expect(find.byKey(Key('outfit-drag-clothing-$outerId')), findsNothing);
  });
}
