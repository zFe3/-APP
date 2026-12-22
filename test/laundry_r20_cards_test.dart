import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/app/widgets/app_widgets.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/wardrobe_repository.dart';
import 'package:student_overview/domain/laundry.dart';
import 'package:student_overview/domain/models.dart';
import 'package:student_overview/features/laundry/laundry_page.dart';

/// R20 W3：脏衣篓卡片分层（SectionHeader 两段 + AppCard 行卡 + AppBadge 状态徽标）。
///
/// 契约：不改既有 Key/类型/文案；420×1200 下不 `ensureVisible` 也能命中全部动作按钮。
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

  void usePhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(420, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Widget scoped() => ProviderScope(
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

  testWidgets('两段标题为 SectionHeader、每件为 AppCard：待洗/倒计时徽标与 420×1200 全动作可命中', (
    tester,
  ) async {
    final a = await addCoat('外套A');
    final b = await addCoat('外套B');
    final c = await addCoat('外套C');
    final s = await addShoe('运动鞋');
    // A/B 先洗好（晾晒中，默认 2 天），C/鞋 后放进（清洗中）。
    await repo.sendToLaundry(coatRef(a, '外套A'));
    await repo.sendToLaundry(coatRef(b, '外套B'));
    await repo.washAll();
    await repo.sendToLaundry(coatRef(c, '外套C'));
    await repo.sendToLaundry(shoeRef(s, '运动鞋'));

    await pumpPage(tester);
    expect(tester.takeException(), isNull, reason: '420×1200 下不应 overflow');

    // 顶部摘要与两段 SectionHeader（Key 挂在 SectionHeader 根上）。
    expect(find.text('清洗中 2 件 · 晾晒中 2 件'), findsOneWidget);
    final cleaningHeader = find.byKey(const Key('laundry-section-cleaning'));
    final dryingHeader = find.byKey(const Key('laundry-section-drying'));
    expect(cleaningHeader, findsOneWidget);
    expect(dryingHeader, findsOneWidget);
    expect(find.byType(SectionHeader), findsNWidgets(2));
    expect(tester.widget<SectionHeader>(cleaningHeader).title, '清洗中（待洗）');
    expect(tester.widget<SectionHeader>(dryingHeader).title, '晾晒中（还剩 2 天）');
    expect(find.text('清洗中（待洗）'), findsOneWidget);
    expect(find.text('晾晒中（还剩 2 天）'), findsOneWidget);
    expect(
      find.descendant(of: cleaningHeader, matching: find.text('2 件')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dryingHeader, matching: find.text('2 件')),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(cleaningHeader).dy,
      lessThan(tester.getTopLeft(dryingHeader).dy),
      reason: '清洗中在晾晒中上方',
    );

    // 每件一张 AppCard（Key 仍在卡根）。
    expect(find.byType(AppCard), findsNWidgets(4));
    final cardKeys = <String>[
      'clothing-$c',
      'shoe-$s',
      'clothing-$a',
      'clothing-$b',
    ];
    for (final id in cardKeys) {
      final card = find.byKey(Key('laundry-item-$id'));
      expect(card, findsOneWidget);
      expect(tester.widget<AppCard>(card), isA<AppCard>());
      expect(
        tester.getBottomLeft(card).dy,
        lessThanOrEqualTo(1200),
        reason: '$id 卡片应完整落在 420×1200 视口内',
      );
    }

    // 清洗中：静态「待洗」徽标（AppBadge）+ detail 原样。
    expect(find.text('待洗'), findsNWidgets(2), reason: '两张清洗中卡片各一枚徽标');
    expect(find.textContaining('待洗'), findsWidgets);
    final cleaningCard = find.byKey(Key('laundry-item-clothing-$c'));
    expect(
      find.descendant(of: cleaningCard, matching: find.text('待洗')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: cleaningCard, matching: find.byType(AppBadge)),
      findsOneWidget,
    );
    for (final id in ['clothing-$c', 'shoe-$s', 'clothing-$a', 'clothing-$b']) {
      expect(find.byKey(Key('laundry-detail-$id')), findsOneWidget);
    }

    // 晾晒中：倒计时 Key 必须在 Text 上（AppBadge.labelKey），data 精确。
    for (final id in ['clothing-$a', 'clothing-$b']) {
      final countdown = find.byKey(Key('laundry-countdown-$id'));
      expect(countdown, findsOneWidget);
      expect(tester.widget<Text>(countdown).data, '还剩 2 天');
      expect(
        find.ancestor(of: countdown, matching: find.byType(AppBadge)),
        findsOneWidget,
      );
    }
    expect(find.byKey(Key('laundry-countdown-shoe-$s')), findsNothing);
    expect(find.text('还剩 2 天'), findsNWidgets(2), reason: '只有晾晒中的两件显示倒计时徽标');

    // 顶部一键洗：仍是 FilledButton，有清洗中件时可点。
    final washAll = tester.widget<FilledButton>(
      find.byKey(const Key('laundry-wash-all')),
    );
    expect(washAll.onPressed, isNotNull);

    // 420×1200 高度预算：所有动作按钮（不经 ensureVisible）必须可命中。
    final actionKeys = <String>[
      'laundry-wash-all',
      'laundry-wash-one-clothing-$c',
      'laundry-mark-available-clothing-$c',
      'laundry-wash-one-shoe-$s',
      'laundry-mark-available-shoe-$s',
      'laundry-days-clothing-$a',
      'laundry-to-washing-clothing-$a',
      'laundry-mark-available-clothing-$a',
      'laundry-days-clothing-$b',
      'laundry-to-washing-clothing-$b',
      'laundry-mark-available-clothing-$b',
    ];
    for (final key in actionKeys) {
      expect(
        find.byKey(Key(key)).hitTestable(),
        findsOneWidget,
        reason: '$key 应在 420×1200 首屏内可点（不加 ensureVisible）',
      );
    }
  });

  testWidgets('清洗中为空（只有晾晒中）：行内空段提示、不出现整页空态；洗衣服仍为 FilledButton 且禁用', (
    tester,
  ) async {
    final a = await addCoat('外套A');
    await repo.sendToLaundry(coatRef(a, '外套A'));
    await repo.washAll(); // 12-21 20:00 洗完，默认 2 天

    await pumpPage(tester);
    expect(tester.takeException(), isNull);

    expect(find.text('清洗中 0 件 · 晾晒中 1 件'), findsOneWidget);
    expect(find.byKey(const Key('laundry-section-cleaning')), findsOneWidget);
    expect(find.byKey(const Key('laundry-section-drying')), findsOneWidget);
    expect(find.text('清洗中（待洗）'), findsOneWidget);
    expect(find.text('晾晒中（还剩 2 天）'), findsOneWidget);

    // 空段是行内小提示，不是 EmptyState（不撑高）。
    expect(find.text('没有待洗的衣服'), findsOneWidget);
    expect(find.text('没有正在晾的衣服'), findsNothing);
    expect(find.byType(EmptyState), findsNothing);
    expect(find.byType(AppCard), findsOneWidget);

    final washAll = tester.widget<FilledButton>(
      find.byKey(const Key('laundry-wash-all')),
    );
    expect(washAll.onPressed, isNull, reason: '没有清洗中的件时按钮禁用');
    expect(
      tester
          .widget<Text>(find.byKey(Key('laundry-countdown-clothing-$a')))
          .data,
      '还剩 2 天',
    );
    expect(
      find.descendant(
        of: find.byKey(Key('laundry-item-clothing-$a')),
        matching: find.byType(AppBadge),
      ),
      findsOneWidget,
    );
  });

  testWidgets('空脏衣篓：EmptyState 居中 + 「回首页搭配」；laundry-wash-all 仍存在且禁用', (
    tester,
  ) async {
    await pumpPage(tester);
    expect(tester.takeException(), isNull);

    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.byKey(const Key('laundry-empty')), findsOneWidget);
    expect(find.text('脏衣篓是空的'), findsOneWidget);
    expect(find.text('在首页长按今天穿的衣服拖进篮子，或在衣柜的「更多」里点「放进脏衣篓」。'), findsOneWidget);
    expect(find.text('回首页搭配'), findsOneWidget);
    expect(find.byType(AppCard), findsNothing);
    expect(find.byKey(const Key('laundry-section-cleaning')), findsNothing);
    expect(find.byKey(const Key('laundry-section-drying')), findsNothing);

    // 空态外层仍是 Center（EmptyState 居中）。
    expect(
      find.ancestor(
        of: find.byKey(const Key('laundry-empty')),
        matching: find.byType(Center),
      ),
      findsOneWidget,
    );

    // 「回首页搭配」保持 OutlinedButton 且可点（EmptyState 单动作内建 Outlined.action）。
    final goHome = find.ancestor(
      of: find.text('回首页搭配'),
      matching: find.byWidgetPredicate((w) => w is OutlinedButton),
    );
    expect(goHome, findsOneWidget);
    expect(tester.widget<OutlinedButton>(goHome).onPressed, isNotNull);

    // 空态顶部摘要行保留：洗衣服存在、可读 .onPressed 为 null（FilledButton）。
    expect(find.text('清洗中 0 件 · 晾晒中 0 件'), findsOneWidget);
    final washAll = tester.widget<FilledButton>(
      find.byKey(const Key('laundry-wash-all')),
    );
    expect(washAll.onPressed, isNull);
  });
}
