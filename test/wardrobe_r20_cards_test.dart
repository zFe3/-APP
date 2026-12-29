import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/app/widgets/app_widgets.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/wardrobe_repository.dart';
import 'package:student_overview/domain/models.dart';
import 'package:student_overview/features/wardrobe/item_form.dart';
import 'package:student_overview/features/wardrobe/wardrobe_page.dart';

/// R20 W3 → R28 2B B-16/E-19：衣橱 Mochi 重排后的列表与空态。
///
/// 分组仍为 `SectionHeader`（+ 件数徽标）；行卡由 `AppCard` → `MochiListRow`
/// （挂 `wardrobe-row-*` Key，行组 `MochiListSection`）；菜单 Key 仍在
/// `PopupMenuButton`。页名/空态按新入口统一为「衣橱」；点菜单只开菜单、点行进
/// 编辑、三个添加入口与 FAB 保留。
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
    child: const MaterialApp(home: WardrobePage()),
  );

  Future<void> pumpPage(WidgetTester tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(scoped());
    await tester.pumpAndSettle();
  }

  /// 按文案找按钮祖先并断言其具体类型（`FilledButton.icon` 是子类，不能用 `find.byType`）。
  Finder buttonWithLabel<T extends Widget>(String label) => find.ancestor(
    of: find.text(label),
    matching: find.byWidgetPredicate((w) => w is T),
  );

  testWidgets(
    '衣物/鞋为 MochiListRow 行卡、分组为 SectionHeader；菜单 Key 仍在 PopupMenuButton 且只开菜单',
    (tester) async {
      final coatId = await repo.addClothing(
        const ClothingItem(
          id: 'x',
          name: '冲锋衣',
          role: LayerRole.shell,
          warmth: 6,
          windBlock: 0.8,
          waterproof: true,
          category: 'coat',
        ),
      );
      final teeId = await repo.addClothing(
        const ClothingItem(
          id: 'x',
          name: '保暖秋衣',
          role: LayerRole.base,
          warmth: 5,
          category: 'top',
        ),
      );
      final shoeId = await repo.addShoe(
        const ShoeItem(
          id: 'x',
          name: '运动鞋',
          category: ShoeCategory.running,
          warmth: 4,
          breathability: 4,
          waterproof: true,
        ),
      );

      await pumpPage(tester);
      expect(tester.takeException(), isNull, reason: '420×1200 下不应 overflow');

      // 分组标题：角色标签/鞋柜文案原样，且 `冲锋衣` 只作为衣物名出现一次。
      expect(find.byType(SectionHeader), findsNWidgets(3));
      expect(find.text('内搭 / 连体衣'), findsOneWidget);
      expect(find.text('冲锋衣 / 风衣'), findsOneWidget);
      expect(find.text('鞋柜'), findsOneWidget);
      expect(find.text('冲锋衣'), findsOneWidget);
      expect(find.text('保暖秋衣'), findsOneWidget);
      expect(find.text('运动鞋'), findsOneWidget);

      // 每件一行 MochiListRow（行组 MochiListSection），行内是名称 + 属性行；
      // 旧 AppCard 行卡退役。
      expect(find.byType(AppCard), findsNothing);
      expect(find.byType(MochiListSection), findsNWidgets(3));
      expect(find.byType(MochiListRow), findsNWidgets(3));
      final coatRow = find.byKey(Key('wardrobe-row-clothing-$coatId'));
      final teeRow = find.byKey(Key('wardrobe-row-clothing-$teeId'));
      final shoeRow = find.byKey(Key('wardrobe-row-shoe-$shoeId'));
      for (final row in [coatRow, teeRow, shoeRow]) {
        expect(row, findsOneWidget);
        expect(tester.widget<MochiListRow>(row), isA<MochiListRow>());
      }
      expect(
        find.descendant(of: coatRow, matching: find.text('冲锋衣')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: coatRow, matching: find.text('保暖 6 · 防风 · 防水')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: teeRow, matching: find.text('保暖秋衣')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: shoeRow, matching: find.text('运动鞋')),
        findsOneWidget,
      );
      expect(find.text('保暖 6 · 防风 · 防水'), findsOneWidget);
      expect(find.text('保暖 5'), findsOneWidget);
      expect(find.text('保暖 4 · 透气 4 · 防水'), findsOneWidget);
      // 页名统一为「衣橱」。
      expect(
        find.descendant(of: find.byType(AppBar), matching: find.text('衣橱')),
        findsOneWidget,
      );
      expect(find.text('衣柜'), findsNothing);

      // 菜单 Key 仍在 PopupMenuButton 上。
      final coatMenu = find.byKey(Key('wardrobe-menu-clothing-$coatId'));
      final teeMenu = find.byKey(Key('wardrobe-menu-clothing-$teeId'));
      final shoeMenu = find.byKey(Key('wardrobe-menu-shoe-$shoeId'));
      expect(coatMenu, findsOneWidget);
      expect(teeMenu, findsOneWidget);
      expect(shoeMenu, findsOneWidget);
      expect(
        tester.widget<PopupMenuButton<String>>(coatMenu),
        isA<PopupMenuButton<String>>(),
      );
      expect(
        tester.widget<PopupMenuButton<String>>(shoeMenu),
        isA<PopupMenuButton<String>>(),
      );
      for (final menu in [coatMenu, teeMenu, shoeMenu]) {
        expect(
          menu.hitTestable(),
          findsOneWidget,
          reason: '菜单按钮应在 420×1200 首屏内可点',
        );
      }

      // 点衣物菜单：只开菜单（不跳编辑页），两项文案与顺序原样。
      await tester.tap(coatMenu);
      await tester.pumpAndSettle();
      expect(
        find.byType(ClothingFormPage),
        findsNothing,
        reason: '点菜单只开菜单，不应触发整卡编辑',
      );
      expect(find.text('放进脏衣篓'), findsOneWidget);
      expect(find.text('移除'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('放进脏衣篓')).dy,
        lessThan(tester.getTopLeft(find.text('移除')).dy),
        reason: '菜单项顺序：放进脏衣篓 在上、移除 在下',
      );

      // 点空白处收起菜单；鞋柜菜单同样可开、两项齐全。
      await tester.tapAt(const Offset(8, 8));
      await tester.pumpAndSettle();
      expect(find.text('放进脏衣篓'), findsNothing);

      await tester.tap(shoeMenu);
      await tester.pumpAndSettle();
      expect(find.byType(ShoeFormPage), findsNothing, reason: '点菜单只开菜单');
      expect(find.text('放进脏衣篓'), findsOneWidget);
      expect(find.text('移除'), findsOneWidget);
      await tester.tapAt(const Offset(8, 8));
      await tester.pumpAndSettle();
      expect(find.text('放进脏衣篓'), findsNothing);

      // 点行（名称）→ 进编辑页；返回后仍是衣柜列表。
      await tester.tap(find.text('冲锋衣'));
      await tester.pumpAndSettle();
      expect(find.byType(ClothingFormPage), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(WardrobePage), findsOneWidget);
      expect(find.text('冲锋衣'), findsOneWidget);
    },
  );

  testWidgets('空态：EmptyState 文案/两按钮（主 Filled、次 Outlined）与 FAB/AppBar 保留；页名/空态为「衣橱」', (
    tester,
  ) async {
    await pumpPage(tester);
    expect(tester.takeException(), isNull);

    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.byKey(const Key('wardrobe-empty')), findsOneWidget);
    expect(find.text('衣橱是空的'), findsOneWidget);
    expect(find.text('衣柜是空的'), findsNothing);
    expect(find.text('至少需要一件上身、一件外层、一件下装，才能算出搭配。'), findsOneWidget);
    expect(
      find.text('添加几件常穿的衣服；以后从「试衣间」顶栏点「衣橱」就能回来管理。'),
      findsOneWidget,
    );
    expect(find.byType(AppCard), findsNothing);
    expect(find.byType(SectionHeader), findsNothing);
    expect(find.byType(MochiListSection), findsNothing);
    expect(find.byType(MochiListRow), findsNothing);

    // 外层 Center。
    expect(
      find.ancestor(
        of: find.byKey(const Key('wardrobe-empty')),
        matching: find.byType(Center),
      ),
      findsOneWidget,
    );

    // 主 Filled → 次 Outlined；文案与逻辑入口原样。
    final custom = buttonWithLabel<FilledButton>('录入我自己的衣服');
    expect(custom, findsOneWidget);
    expect(tester.widget<FilledButton>(custom).onPressed, isNotNull);
    final preset = buttonWithLabel<OutlinedButton>('从常用清单挑几件');
    expect(preset, findsOneWidget);
    expect(tester.widget<OutlinedButton>(preset).onPressed, isNotNull);

    // AppBar 标题统一为「衣橱」；FAB 入口保留。
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('衣橱')),
      findsOneWidget,
    );
    expect(find.text('衣橱'), findsOneWidget);
    expect(find.text('衣柜'), findsNothing);
    expect(find.byType(FloatingActionButton), findsOneWidget);
    expect(find.widgetWithText(FloatingActionButton, '添加'), findsOneWidget);

    // 空态下点 FAB 仍打开「添加」底部弹层（3 个入口原样）。
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('自己录入一件衣物'), findsOneWidget);
    expect(find.text('自己录入一双鞋'), findsOneWidget);
    expect(find.text('从常用清单添加'), findsOneWidget);
  });
}
