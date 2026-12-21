import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/wardrobe_repository.dart';
import 'package:student_overview/domain/laundry.dart';
import 'package:student_overview/domain/models.dart';
import 'package:student_overview/features/laundry/laundry_page.dart';

/// R16 W3：脏衣篓两段、一键洗衣服、每件改天数/状态/已可穿、按天到期。
void main() {
  late AppDatabase db;
  late DateTime now;
  late WardrobeRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    now = DateTime(2026, 12, 21, 20);
    repo = WardrobeRepository(db, clock: () => now);
  });

  tearDown(() => db.close());

  Future<int> addCoat(String name) => repo.addClothing(
    ClothingItem(
      id: 'x',
      name: name,
      role: LayerRole.outerLight,
      warmth: 5,
      category: 'coat',
    ),
  );

  Future<int> addShoe(String name) => repo.addShoe(
    ShoeItem(id: 'x', name: name, category: ShoeCategory.running),
  );

  LaundryRef coatRef(int id, String name) =>
      LaundryRef(kind: LaundryKind.clothing, id: id, name: name);

  LaundryRef shoeRef(int id, String name) =>
      LaundryRef(kind: LaundryKind.shoe, id: id, name: name);

  Future<Clothing> clothingRow(int id) =>
      (db.select(db.clothings)..where((t) => t.id.equals(id))).getSingle();

  Future<Shoe> shoeRow(int id) =>
      (db.select(db.shoes)..where((t) => t.id.equals(id))).getSingle();

  void usePhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(420, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Widget scoped({Key? key}) => ProviderScope(
    key: key,
    overrides: [
      dbProvider.overrideWithValue(db),
      laundryClockProvider.overrideWithValue(() => now),
      todoClockProvider.overrideWithValue(() => now),
      focusClockProvider.overrideWithValue(() => now),
    ],
    child: const MaterialApp(home: LaundryPage()),
  );

  Future<void> pumpPage(WidgetTester tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(scoped());
    await tester.pumpAndSettle();
  }

  testWidgets('两段展示 + 一键「洗衣服」：清洗中全部→晾晒中（默认 2 天），已在晾晒的不动', (tester) async {
    final a = await addCoat('外套A');
    final b = await addCoat('外套B');
    final c = await addCoat('外套C');
    final s = await addShoe('运动鞋');
    // A/B 先洗好，B 单独改成晾 3 天；C/鞋 后放进，保持清洗中。
    await repo.sendToLaundry(coatRef(a, '外套A'));
    await repo.sendToLaundry(coatRef(b, '外套B'));
    await repo.washAll();
    await repo.setDryDays(coatRef(b, '外套B'), 3);
    await repo.sendToLaundry(coatRef(c, '外套C'));
    await repo.sendToLaundry(shoeRef(s, '运动鞋'));

    await pumpPage(tester);

    expect(find.text('清洗中（待洗）'), findsOneWidget);
    expect(find.text('晾晒中（按件倒计时）'), findsOneWidget);
    expect(find.byKey(Key('laundry-item-clothing-$c')), findsOneWidget);
    expect(find.byKey(Key('laundry-item-shoe-$s')), findsOneWidget);
    expect(find.byKey(Key('laundry-item-clothing-$a')), findsOneWidget);
    expect(find.byKey(Key('laundry-item-clothing-$b')), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(Key('laundry-countdown-clothing-$a')))
          .data,
      '还剩 2 天',
    );
    expect(
      tester
          .widget<Text>(find.byKey(Key('laundry-countdown-clothing-$b')))
          .data,
      '还剩 3 天',
    );
    expect(find.text('清洗中 2 件 · 晾晒中 2 件'), findsOneWidget);

    await tester.tap(find.byKey(const Key('laundry-wash-all')));
    await tester.pumpAndSettle();

    // C 与鞋变晾晒中、默认 2 天；A 原样；B 保留自定义 3 天且洗完时刻不变。
    final cAfter = await clothingRow(c);
    final sAfter = await shoeRow(s);
    final aAfter = await clothingRow(a);
    final bAfter = await clothingRow(b);
    expect(cAfter.laundryDoneAt, now);
    expect(cAfter.dryDays, isNull);
    expect(sAfter.laundryDoneAt, now);
    expect(sAfter.dryDays, isNull);
    expect(aAfter.laundryDoneAt, now);
    expect(aAfter.dryDays, isNull);
    expect(bAfter.laundryDoneAt, now);
    expect(bAfter.dryDays, 3, reason: '已在晾晒中的件不重置自定义天数');

    expect(find.text('清洗中 0 件 · 晾晒中 4 件'), findsOneWidget);
    expect(find.text('没有待洗的衣服'), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(Key('laundry-countdown-clothing-$b')))
          .data,
      '还剩 3 天',
    );
    expect(
      tester.widget<Text>(find.byKey(Key('laundry-countdown-shoe-$s'))).data,
      '还剩 2 天',
    );
    final washButton = tester.widget<FilledButton>(
      find.byKey(const Key('laundry-wash-all')),
    );
    expect(washButton.onPressed, isNull, reason: '没有清洗中的件时按钮禁用');
  });

  testWidgets('每件单独操作：改回清洗中只影响该件；单独洗完；改天数后倒计时跟着变', (tester) async {
    final a = await addCoat('外套A');
    final b = await addCoat('外套B');
    await repo.sendToLaundry(coatRef(a, '外套A'));
    await repo.sendToLaundry(coatRef(b, '外套B'));
    await repo.washAll(); // 两件都晾晒中，默认 2 天

    await pumpPage(tester);
    expect(
      tester
          .widget<Text>(find.byKey(Key('laundry-countdown-clothing-$a')))
          .data,
      '还剩 2 天',
    );
    expect(
      tester
          .widget<Text>(find.byKey(Key('laundry-countdown-clothing-$b')))
          .data,
      '还剩 2 天',
    );

    // A 改回清洗中：B 不受影响。
    now = DateTime(2026, 12, 22, 10);
    await tester.tap(find.byKey(Key('laundry-to-washing-clothing-$a')));
    await tester.pumpAndSettle();
    expect((await clothingRow(a)).laundryDoneAt, isNull);
    expect((await clothingRow(b)).laundryDoneAt, DateTime(2026, 12, 21, 20));
    expect(find.byKey(Key('laundry-wash-one-clothing-$a')), findsOneWidget);
    expect(find.byKey(Key('laundry-countdown-clothing-$b')), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(Key('laundry-countdown-clothing-$b')))
          .data,
      '还剩 1 天',
      reason: '现在已是 12-22，B 的倒计时按当前日期重算',
    );

    // A 单独洗完：记新的洗完时刻，默认 2 天；B 不变。
    await tester.tap(find.byKey(Key('laundry-wash-one-clothing-$a')));
    await tester.pumpAndSettle();
    final aAfter = await clothingRow(a);
    expect(aAfter.laundryDoneAt, DateTime(2026, 12, 22, 10));
    expect(aAfter.dryDays, isNull);
    expect((await clothingRow(b)).dryDays, isNull);
    expect(find.byKey(Key('laundry-to-washing-clothing-$a')), findsOneWidget);

    // 改 B 的晾干天数为 3：只影响 B；到期日从 12-22 推到 12-24，倒计时变 2 天。
    await tester.tap(find.byKey(Key('laundry-days-clothing-$b')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('laundry-days-option-3')));
    await tester.pumpAndSettle();
    expect((await clothingRow(b)).dryDays, 3);
    expect((await clothingRow(a)).dryDays, isNull);
    expect(
      tester
          .widget<Text>(find.byKey(Key('laundry-countdown-clothing-$b')))
          .data,
      '还剩 2 天',
    );

    // 再把 B 改成 1 天：12-21 洗完 +1 天 = 12-22，今天（12-22）即到期，
    // 按当前日期结算回可穿，从脏衣篓移除。
    await tester.tap(find.byKey(Key('laundry-days-clothing-$b')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('laundry-days-option-1')));
    await tester.pumpAndSettle();
    expect((await clothingRow(b)).status, WearStatus.available);
    expect((await clothingRow(b)).laundryDoneAt, isNull);
    expect((await clothingRow(b)).dryDays, isNull);
    expect(find.byKey(Key('laundry-item-clothing-$b')), findsNothing);
    expect(find.byKey(Key('laundry-item-clothing-$a')), findsOneWidget);
  });

  testWidgets('直接标「已可穿」：放回衣柜/鞋柜，洗衣字段清空并从脏衣篓移除', (tester) async {
    final a = await addCoat('外套A');
    final b = await addCoat('外套B');
    final s = await addShoe('运动鞋');
    await repo.sendToLaundry(coatRef(a, '外套A'));
    await repo.sendToLaundry(shoeRef(s, '运动鞋'));
    await repo.sendToLaundry(coatRef(b, '外套B'));
    await repo.washAll();

    await pumpPage(tester);
    expect(find.byKey(Key('laundry-item-clothing-$a')), findsOneWidget);

    // 清洗中的 A 直接标已可穿（先改回清洗中再标，覆盖两种阶段）。
    await tester.tap(find.byKey(Key('laundry-to-washing-clothing-$a')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('laundry-mark-available-clothing-$a')));
    await tester.pumpAndSettle();
    final aAfter = await clothingRow(a);
    expect(aAfter.status, WearStatus.available);
    expect(aAfter.laundryDoneAt, isNull);
    expect(aAfter.dryDays, isNull);
    expect(find.byKey(Key('laundry-item-clothing-$a')), findsNothing);

    // 晾晒中的鞋直接标已可穿。
    await tester.tap(find.byKey(Key('laundry-mark-available-shoe-$s')));
    await tester.pumpAndSettle();
    final sAfter = await shoeRow(s);
    expect(sAfter.status, WearStatus.available);
    expect(sAfter.laundryDoneAt, isNull);
    expect(find.byKey(Key('laundry-item-shoe-$s')), findsNothing);

    // B 仍在晾晒中；页面剩 1 件。
    expect(find.byKey(Key('laundry-item-clothing-$b')), findsOneWidget);
    expect(find.text('清洗中 0 件 · 晾晒中 1 件'), findsOneWidget);
  });

  testWidgets('到期自动回可穿：12-22 23:59 仍晾晒；12-23 00:00 打开脏衣篓已回衣柜', (tester) async {
    final a = await addCoat('外套A');
    await repo.sendToLaundry(coatRef(a, '外套A'));
    await repo.washAll(); // 12-21 20:00 洗完，+2 天 = 12-23

    now = DateTime(2026, 12, 22, 23, 59);
    await pumpPage(tester);
    expect(find.text('晾晒中（还剩 1 天）'), findsOneWidget);
    expect(find.byKey(Key('laundry-item-clothing-$a')), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(Key('laundry-countdown-clothing-$a')))
          .data,
      '还剩 1 天',
    );
    expect((await clothingRow(a)).status, WearStatus.laundry);

    // 跨到可穿日 00:00，重新打开脏衣篓（新容器 = 重新初始化/结算）。
    now = DateTime(2026, 12, 23, 0, 0);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(scoped(key: UniqueKey()));
    await tester.pumpAndSettle();

    final after = await clothingRow(a);
    expect(after.status, WearStatus.available, reason: '到期自动回可穿');
    expect(after.laundryDoneAt, isNull);
    expect(after.dryDays, isNull);
    expect(find.byKey(Key('laundry-empty')), findsOneWidget);
    expect(find.byKey(Key('laundry-item-clothing-$a')), findsNothing);
  });

  testWidgets('空脏衣篓显示空态；清洗中单件点「已洗完」变晾晒中', (tester) async {
    await pumpPage(tester);
    expect(find.byKey(const Key('laundry-empty')), findsOneWidget);
    expect(find.text('脏衣篓是空的'), findsOneWidget);

    final a = await addCoat('外套A');
    await repo.sendToLaundry(coatRef(a, '外套A'));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(scoped(key: UniqueKey()));
    await tester.pumpAndSettle();

    expect(find.byKey(Key('laundry-wash-one-clothing-$a')), findsOneWidget);
    await tester.tap(find.byKey(Key('laundry-wash-one-clothing-$a')));
    await tester.pumpAndSettle();
    final row = await clothingRow(a);
    expect(row.laundryDoneAt, now);
    expect(row.dryDays, isNull);
    expect(
      tester
          .widget<Text>(find.byKey(Key('laundry-countdown-clothing-$a')))
          .data,
      '还剩 2 天',
    );
    expect(find.text('晾晒中（还剩 2 天）'), findsOneWidget);
  });
}
