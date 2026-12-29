import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/app_theme.dart';
import 'package:student_overview/app/design_tokens.dart';
import 'package:student_overview/app/icons/unipage_icons.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/app/widgets/app_widgets.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/outfit_repository.dart';
import 'package:student_overview/data/repositories/wardrobe_repository.dart';
import 'package:student_overview/domain/laundry.dart';
import 'package:student_overview/domain/models.dart';
import 'package:student_overview/domain/outfit_view.dart';
import 'package:student_overview/features/laundry/laundry_basket_button.dart';
import 'package:student_overview/features/laundry/laundry_page.dart';
import 'package:student_overview/features/wardrobe/item_form.dart';
import 'package:student_overview/features/wardrobe/wardrobe_page.dart';

/// R28 2B（衣橱管理 + 脏衣篓 Mochi 化）闸门新测。
///
/// 覆盖：空态 / nextHint 新入口、二级页返回 + `?` 帮助弹层、衣橱行与 28dp 图标块、
/// 列表与分类渲染、添加 FAB → 表单写库、从常用清单添加、编辑 / 移除 / 放进脏衣篓、
/// 脏衣篓两段 / 一键洗 / 单件已洗完 / 改天数 / 已可穿、LaundryBasketButton 皮肤与
/// 拖入、320×480 与 360×800 滚动前后不 overflow、暗色、旧入口文案清零。
///
/// 不修改任何既有测试；业务/仓储/状态机断言保持与旧测同口径。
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

  void useSize(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Widget scoped(Widget home, {Brightness brightness = Brightness.light}) =>
      ProviderScope(
        overrides: [
          dbProvider.overrideWithValue(db),
          laundryClockProvider.overrideWithValue(() => now),
          todoClockProvider.overrideWithValue(() => now),
          focusClockProvider.overrideWithValue(() => now),
          outfitClockProvider.overrideWithValue(() => now),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: brightness == Brightness.dark
              ? ThemeMode.dark
              : ThemeMode.light,
          home: home,
        ),
      );

  Future<void> pumpPage(
    WidgetTester tester,
    Widget page, {
    Size size = const Size(360, 800),
    Brightness brightness = Brightness.light,
  }) async {
    useSize(tester, size);
    await tester.pumpWidget(scoped(page, brightness: brightness));
    await tester.pumpAndSettle();
  }

  /// 旧入口文案（今天页改版后衣橱/脏衣篓不再从首页进）。
  void expectNoOldEntryCopy() {
    for (final old in const [
      '首页右上角',
      '首页长按',
      '右下角',
      '回到首页',
      '回首页',
      '右上角衣柜',
    ]) {
      expect(find.textContaining(old), findsNothing, reason: '旧入口文案应清零：$old');
    }
  }

  Future<void> expectHelpSheetOpensAndCloses(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('app-help-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('page-help-sheet')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey('help-sheet-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('page-help-sheet')), findsNothing);
  }

  group('WardrobePage（衣橱管理 · Mochi）', () {
    testWidgets('空态：wardrobe-empty + nextHint 指向试衣间/衣橱；FAB「添加」保留；无旧入口文案', (
      tester,
    ) async {
      await pumpPage(tester, const WardrobePage());
      expect(tester.takeException(), isNull);

      expect(find.text('衣橱'), findsOneWidget);
      expect(find.byKey(const Key('wardrobe-empty')), findsOneWidget);
      final empty = tester.widget<EmptyState>(
        find.byKey(const Key('wardrobe-empty')),
      );
      expect(empty.title, '衣橱是空的');
      expect(empty.message, '至少需要一件上身、一件外层、一件下装，才能算出搭配。');
      expect(empty.nextHint, isNotNull);
      expect(empty.nextHint, contains('试衣间'));
      expect(empty.nextHint, contains('衣橱'));
      expect(empty.nextHint, isNot(contains('首页')));

      // 空态两个入口原样保留（主 Filled / 次 Outlined，Mochi 包装）。
      expect(find.byKey(const Key('wardrobe-empty-custom')), findsOneWidget);
      expect(find.byKey(const Key('wardrobe-empty-preset')), findsOneWidget);
      expect(find.text('录入我自己的衣服'), findsOneWidget);
      expect(find.text('从常用清单挑几件'), findsOneWidget);
      final customButton = find.ancestor(
        of: find.text('录入我自己的衣服'),
        matching: find.byWidgetPredicate((w) => w is FilledButton),
      );
      expect(customButton, findsOneWidget);
      expect(tester.widget<FilledButton>(customButton).onPressed, isNotNull);
      final presetButton = find.ancestor(
        of: find.text('从常用清单挑几件'),
        matching: find.byWidgetPredicate((w) => w is OutlinedButton),
      );
      expect(presetButton, findsOneWidget);
      expect(tester.widget<OutlinedButton>(presetButton).onPressed, isNotNull);

      // FAB「添加」保留。
      expect(find.byKey(const Key('wardrobe-add-fab')), findsOneWidget);
      expect(find.widgetWithText(FloatingActionButton, '添加'), findsOneWidget);

      expectNoOldEntryCopy();
    });

    testWidgets('二级页：返回 + ? 并排；? 打开帮助弹层并可关闭；返回回到上一页', (tester) async {
      await pumpPage(
        tester,
        const _Launcher(label: 'open-wardrobe', page: WardrobePage()),
      );
      await tester.tap(find.text('open-wardrobe'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('app-page-back')), findsOneWidget);
      expect(find.byKey(const ValueKey('app-help-button')), findsOneWidget);
      await expectHelpSheetOpensAndCloses(tester);

      await tester.tap(find.byKey(const ValueKey('app-page-back')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('wardrobe-empty')), findsNothing);
      expect(find.text('open-wardrobe'), findsOneWidget);
    });

    testWidgets('有衣物/鞋：分类卡 + 行 + 28dp 图标块（上装蓝/下装紫/鞋绿/头部橙/配件灰）；更多菜单只开菜单', (
      tester,
    ) async {
      final teeId = await repo.addClothing(
        const ClothingItem(
          id: 'x',
          name: '保暖秋衣',
          role: LayerRole.base,
          warmth: 5,
          category: 'top',
        ),
      );
      final shirtId = await repo.addClothing(
        const ClothingItem(
          id: 'x',
          name: '白衬衫',
          role: LayerRole.base,
          warmth: 3,
          category: 'shirt',
        ),
      );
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
      final pantsId = await repo.addClothing(
        const ClothingItem(
          id: 'x',
          name: '厚裤子',
          role: LayerRole.bottom,
          warmth: 7,
          category: 'pants',
        ),
      );
      final hatId = await repo.addClothing(
        const ClothingItem(
          id: 'x',
          name: '针织帽',
          role: LayerRole.accessory,
          warmth: 2,
          category: 'hat',
        ),
      );
      final scarfId = await repo.addClothing(
        const ClothingItem(
          id: 'x',
          name: '羊毛围巾',
          role: LayerRole.accessory,
          warmth: 2,
          category: 'scarf',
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

      await pumpPage(tester, const WardrobePage(), size: const Size(420, 1200));
      expect(tester.takeException(), isNull);

      // 分组标题/角色标签与鞋柜文案原样；`冲锋衣` 只作为衣物名出现一次。
      for (final title in const ['内搭 / 连体衣', '冲锋衣 / 风衣', '裤子', '配件', '鞋柜']) {
        expect(find.text(title), findsOneWidget, reason: '分组标题：$title');
      }
      expect(find.text('冲锋衣'), findsOneWidget);

      // 分类卡 + 行（不再是 AppCard）；属性行逐字保留。
      expect(find.byType(MochiListSection), findsNWidgets(5));
      expect(find.byType(MochiListRow), findsNWidgets(7));
      expect(find.byType(AppCard), findsNothing);
      expect(find.text('保暖 5'), findsOneWidget);
      expect(find.text('保暖 6 · 防风 · 防水'), findsOneWidget);
      expect(find.text('保暖 4 · 透气 4 · 防水'), findsOneWidget);

      // 每行 28dp 图标块，按真实类别取色/取图标。
      MochiIconBlock blockIn(Key rowKey) => tester.widget<MochiIconBlock>(
        find.descendant(
          of: find.byKey(rowKey),
          matching: find.byType(MochiIconBlock),
        ),
      );
      final rowKeys = <Key>[
        Key('wardrobe-row-clothing-$teeId'),
        Key('wardrobe-row-clothing-$shirtId'),
        Key('wardrobe-row-clothing-$coatId'),
        Key('wardrobe-row-clothing-$pantsId'),
        Key('wardrobe-row-clothing-$hatId'),
        Key('wardrobe-row-clothing-$scarfId'),
        Key('wardrobe-row-shoe-$shoeId'),
      ];
      for (final rowKey in rowKeys) {
        expect(find.byKey(rowKey), findsOneWidget);
        expect(
          tester.getSize(
            find.descendant(
              of: find.byKey(rowKey),
              matching: find.byType(MochiIconBlock),
            ),
          ),
          const Size(28, 28),
          reason: '$rowKey 图标块应为 28dp',
        );
      }
      expect(blockIn(Key('wardrobe-row-clothing-$teeId')).icon, UnipageIcons.tshirt);
      expect(blockIn(Key('wardrobe-row-clothing-$shirtId')).icon, UnipageIcons.shirt);
      expect(blockIn(Key('wardrobe-row-clothing-$teeId')).tone, MochiIconTone.blue);
      expect(blockIn(Key('wardrobe-row-clothing-$shirtId')).tone, MochiIconTone.blue);
      expect(blockIn(Key('wardrobe-row-clothing-$coatId')).tone, MochiIconTone.blue);
      expect(blockIn(Key('wardrobe-row-clothing-$pantsId')).tone, MochiIconTone.purple);
      expect(blockIn(Key('wardrobe-row-clothing-$hatId')).tone, MochiIconTone.orange);
      expect(blockIn(Key('wardrobe-row-clothing-$scarfId')).tone, MochiIconTone.slate);
      expect(blockIn(Key('wardrobe-row-shoe-$shoeId')).tone, MochiIconTone.green);

      // 更多菜单：Key 仍在 PopupMenuButton；点它只开菜单（不跳编辑页）；两项顺序原样。
      final coatMenu = find.byKey(Key('wardrobe-menu-clothing-$coatId'));
      expect(coatMenu, findsOneWidget);
      expect(
        tester.widget<PopupMenuButton<String>>(coatMenu),
        isA<PopupMenuButton<String>>(),
      );
      await tester.tap(coatMenu);
      await tester.pumpAndSettle();
      expect(find.byType(ClothingFormPage), findsNothing, reason: '点菜单只开菜单，不触发整卡编辑');
      expect(find.text('放进脏衣篓'), findsOneWidget);
      expect(find.text('移除'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('放进脏衣篓')).dy,
        lessThan(tester.getTopLeft(find.text('移除')).dy),
        reason: '菜单项顺序：放进脏衣篓 在上、移除 在下',
      );
      await tester.tapAt(const Offset(8, 8));
      await tester.pumpAndSettle();
      expect(find.text('放进脏衣篓'), findsNothing);
    });

    testWidgets('放进脏衣篓 → 落库 laundry 且脏衣篓出现；点行编辑改名；移除归档', (tester) async {
      final teeId = await repo.addClothing(
        const ClothingItem(
          id: 'x',
          name: '保暖秋衣',
          role: LayerRole.base,
          warmth: 5,
          category: 'top',
        ),
      );
      final coatId = await repo.addClothing(
        const ClothingItem(
          id: 'x',
          name: '冲锋衣',
          role: LayerRole.shell,
          warmth: 6,
          category: 'coat',
        ),
      );
      final pantsId = await repo.addClothing(
        const ClothingItem(
          id: 'x',
          name: '厚裤子',
          role: LayerRole.bottom,
          warmth: 7,
          category: 'pants',
        ),
      );

      await pumpPage(tester, const WardrobePage(), size: const Size(420, 1200));
      expect(tester.takeException(), isNull);

      // 1) 菜单 → 放进脏衣篓：只改该件；该行从衣橱消失。
      await tester.tap(find.byKey(Key('wardrobe-menu-clothing-$coatId')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('放进脏衣篓'));
      await tester.pumpAndSettle();
      final coatAfter = await clothingRow(coatId);
      expect(coatAfter.status, WearStatus.laundry);
      expect(coatAfter.laundryDoneAt, isNull, reason: '放进脏衣篓 = 清洗中');
      expect(find.byKey(Key('wardrobe-row-clothing-$coatId')), findsNothing);
      expect((await clothingRow(teeId)).status, WearStatus.available, reason: '其它件不受影响');

      // 同库的脏衣篓页里出现该件。
      await tester.pumpWidget(scoped(const LaundryPage()));
      await tester.pumpAndSettle();
      expect(find.byKey(Key('laundry-item-clothing-$coatId')), findsOneWidget);
      expect(find.text('清洗中（待洗）'), findsOneWidget);

      // 回到衣橱继续。
      await tester.pumpWidget(scoped(const WardrobePage()));
      await tester.pumpAndSettle();

      // 2) 点行进入编辑：名称预填；改名保存写库。
      await tester.tap(find.byKey(Key('wardrobe-row-clothing-$teeId')));
      await tester.pumpAndSettle();
      expect(find.byType(ClothingFormPage), findsOneWidget);
      final nameField = find.byKey(const Key('clothing-name-field'));
      expect(nameField, findsOneWidget);
      expect(tester.widget<TextField>(nameField).controller?.text, '保暖秋衣');
      await tester.enterText(nameField, '新秋衣');
      await tester.tap(find.byKey(const Key('clothing-save-button')));
      await tester.pumpAndSettle();
      expect((await clothingRow(teeId)).name, '新秋衣');
      expect(find.text('新秋衣'), findsOneWidget);
      expect(find.text('保暖秋衣'), findsNothing);

      // 2b) 再进编辑页 → 表单返回键（pageBack）可回衣橱。
      await tester.tap(find.byKey(Key('wardrobe-row-clothing-$teeId')));
      await tester.pumpAndSettle();
      expect(find.byType(ClothingFormPage), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(WardrobePage), findsOneWidget);
      expect(find.byType(ClothingFormPage), findsNothing);

      // 3) 菜单 → 移除：软删除（归档）并从衣橱消失。
      await tester.tap(find.byKey(Key('wardrobe-menu-clothing-$pantsId')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('移除'));
      await tester.pumpAndSettle();
      expect((await clothingRow(pantsId)).status, WearStatus.archived);
      expect(find.byKey(Key('wardrobe-row-clothing-$pantsId')), findsNothing);
      expect(find.byKey(Key('wardrobe-row-clothing-$teeId')), findsOneWidget);
    });

    testWidgets('添加 FAB → 三个入口 → 自己录入一件衣物 → 填名保存写库并回到衣橱', (tester) async {
      await pumpPage(tester, const WardrobePage(), size: const Size(360, 800));

      await tester.tap(find.byKey(const Key('wardrobe-add-fab')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('自己录入一件衣物'), findsOneWidget);
      expect(find.text('自己录入一双鞋'), findsOneWidget);
      expect(find.text('从常用清单添加'), findsOneWidget);

      await tester.tap(find.text('自己录入一件衣物'));
      await tester.pumpAndSettle();
      expect(find.byType(ClothingFormPage), findsOneWidget);
      final nameField = find.byKey(const Key('clothing-name-field'));
      expect(nameField, findsOneWidget);
      await tester.enterText(nameField, '灰色卫衣');
      await tester.tap(find.byKey(const Key('clothing-save-button')));
      await tester.pumpAndSettle();

      final rows = await db.select(db.clothings).get();
      expect(rows, hasLength(1));
      expect(rows.single.name, '灰色卫衣');
      expect(rows.single.layerRole, LayerRole.base, reason: '默认「上身 / 内搭」');
      expect(find.byType(WardrobePage), findsOneWidget);
      expect(find.text('灰色卫衣'), findsOneWidget);
    });

    testWidgets('从常用清单添加：勾选一件后写入衣橱并列出来', (tester) async {
      await pumpPage(tester, const WardrobePage(), size: const Size(360, 800));

      await tester.tap(find.byKey(const Key('wardrobe-add-fab')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('从常用清单添加'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // 清单来自 demoWardrobe；勾选第一件后按钮文案变「添加 1 件」。
      expect(find.byKey(const Key('preset-clothing-top-tee')), findsOneWidget);
      expect(find.text('添加 0 件'), findsOneWidget);
      await tester.tap(find.byKey(const Key('preset-clothing-top-tee')));
      await tester.pumpAndSettle();
      expect(find.text('添加 1 件'), findsOneWidget);

      await tester.tap(find.byKey(const Key('preset-add-button')));
      await tester.pumpAndSettle();

      final rows = await db.select(db.clothings).get();
      expect(rows, hasLength(1));
      expect(rows.single.name, '薄短袖');
      expect(find.text('薄短袖'), findsOneWidget);
    });

    testWidgets('320×480：添加弹层与常用清单弹层不 overflow', (tester) async {
      await pumpPage(tester, const WardrobePage(), size: const Size(320, 480));
      await tester.tap(find.byKey(const Key('wardrobe-add-fab')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '添加弹层 320×480 不应 overflow');
      expect(find.text('自己录入一件衣物'), findsOneWidget);
      expect(find.text('自己录入一双鞋'), findsOneWidget);
      expect(find.text('从常用清单添加'), findsOneWidget);

      await tester.tap(find.text('从常用清单添加'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '常用清单弹层 320×480 不应 overflow');
      expect(find.byKey(const Key('preset-clothing-top-tee')), findsOneWidget);
      expect(find.byKey(const Key('preset-add-button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('preset-add-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('wardrobe-empty')), findsOneWidget);
    });

    testWidgets('320×480 / 360×800：空态滚动前后无 overflow', (tester) async {
      for (final size in const [Size(320, 480), Size(360, 800)]) {
        await pumpPage(tester, const WardrobePage(), size: size);
        expect(tester.takeException(), isNull, reason: '空态 ${size.width}×${size.height} 不应 overflow');
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -160),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '空态滚动后 ${size.width}×${size.height} 不应 overflow');
      }
    });

    testWidgets('320×480 / 360×800：有衣物/鞋时列表滚动前后无 overflow', (tester) async {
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
      await repo.addClothing(
        const ClothingItem(
          id: 'x',
          name: '保暖秋衣',
          role: LayerRole.base,
          warmth: 5,
          category: 'top',
        ),
      );
      await repo.addShoe(
        const ShoeItem(
          id: 'x',
          name: '运动鞋',
          category: ShoeCategory.running,
          warmth: 4,
          breathability: 4,
          waterproof: true,
        ),
      );

      for (final size in const [Size(320, 480), Size(360, 800)]) {
        await pumpPage(tester, const WardrobePage(), size: size);
        expect(tester.takeException(), isNull, reason: '列表 ${size.width}×${size.height} 不应 overflow');
        expect(find.byKey(Key('wardrobe-row-clothing-$coatId')), findsOneWidget);
        await tester.drag(find.byType(ListView), const Offset(0, -300));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '列表滚动后 ${size.width}×${size.height} 不应 overflow');
      }
    });

    testWidgets('暗色空态：无异常，主题与 token 走暗色', (tester) async {
      await pumpPage(
        tester,
        const WardrobePage(),
        brightness: Brightness.dark,
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('wardrobe-empty')), findsOneWidget);
      final ctx = tester.element(find.byType(WardrobePage));
      expect(Theme.of(ctx).brightness, Brightness.dark);
      expect(Theme.of(ctx).scaffoldBackgroundColor, MochiColors.dark.canvas);
      expect(AppThemeTokens.of(ctx).mochi.ink, MochiColors.dark.ink);
    });

    testWidgets('暗色列表：行标题/图标块/菜单可读、无异常', (tester) async {
      await repo.addClothing(
        const ClothingItem(
          id: 'x',
          name: '冲锋衣',
          role: LayerRole.shell,
          warmth: 6,
          category: 'coat',
        ),
      );
      await pumpPage(
        tester,
        const WardrobePage(),
        size: const Size(360, 800),
        brightness: Brightness.dark,
      );
      expect(tester.takeException(), isNull);
      final ctx = tester.element(find.byType(WardrobePage));
      expect(Theme.of(ctx).brightness, Brightness.dark);
      expect(tester.widget<Text>(find.text('冲锋衣')).style?.color, MochiColors.dark.ink);
      expect(find.byType(MochiIconBlock), findsWidgets);
      // 菜单在暗色下也可开。
      await tester.tap(find.byKey(Key('wardrobe-menu-clothing-1')));
      await tester.pumpAndSettle();
      expect(find.text('放进脏衣篓'), findsOneWidget);
      await tester.tapAt(const Offset(8, 8));
      await tester.pumpAndSettle();
    });
  });

  group('LaundryPage（脏衣篓 · Mochi）', () {
    testWidgets('空态：laundry-empty + nextHint 新入口；洗衣服禁用；无旧入口文案', (tester) async {
      await pumpPage(tester, const LaundryPage());
      expect(tester.takeException(), isNull);

      expect(find.text('脏衣篓'), findsOneWidget);
      expect(find.byKey(const Key('laundry-empty')), findsOneWidget);
      final empty = tester.widget<EmptyState>(
        find.byKey(const Key('laundry-empty')),
      );
      expect(empty.title, '脏衣篓是空的');
      expect(empty.message, contains('试衣间'));
      expect(empty.message, contains('衣橱'));
      expect(empty.message, contains('放进脏衣篓'));
      expect(empty.message, contains('试衣间概览'));
      expect(empty.nextHint, contains('衣橱'));
      expect(empty.nextHint, contains('待洗'));
      expect(empty.nextHint, contains('锁定后也能放'));
      expect(empty.nextHint, isNot(contains('首页')));
      expect(find.textContaining('长按今天穿的衣服'), findsNothing);

      // 摘要卡保留，洗衣服禁用；空态不出现两段。
      expect(find.text('清洗中 0 件 · 晾晒中 0 件'), findsOneWidget);
      expect(find.byKey(const Key('laundry-wash-all')), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byKey(const Key('laundry-wash-all'))).onPressed,
        isNull,
      );
      expect(find.byKey(const Key('laundry-section-cleaning')), findsNothing);
      expect(find.byKey(const Key('laundry-section-drying')), findsNothing);

      expectNoOldEntryCopy();
    });

    testWidgets('二级页：返回 + ? 并排；? 打开帮助弹层并可关闭；返回回到上一页', (tester) async {
      await pumpPage(
        tester,
        const _Launcher(label: 'open-laundry', page: LaundryPage()),
      );
      await tester.tap(find.text('open-laundry'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('app-page-back')), findsOneWidget);
      expect(find.byKey(const ValueKey('app-help-button')), findsOneWidget);
      await expectHelpSheetOpensAndCloses(tester);

      await tester.tap(find.byKey(const ValueKey('app-page-back')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('laundry-empty')), findsNothing);
      expect(find.text('open-laundry'), findsOneWidget);
    });

    testWidgets('两段渲染 + 28dp 图标块；一键洗衣服；改晾干天数；直接标已可穿', (tester) async {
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

      await pumpPage(tester, const LaundryPage(), size: const Size(420, 1200));
      expect(tester.takeException(), isNull);

      // 两段标题仍为 SectionHeader（Key 挂在根上），文案原样。
      final cleaningHeader = find.byKey(const Key('laundry-section-cleaning'));
      final dryingHeader = find.byKey(const Key('laundry-section-drying'));
      expect(cleaningHeader, findsOneWidget);
      expect(dryingHeader, findsOneWidget);
      expect(tester.widget<SectionHeader>(cleaningHeader).title, '清洗中（待洗）');
      expect(tester.widget<SectionHeader>(dryingHeader).title, '晾晒中（还剩 2 天）');
      expect(find.text('清洗中 2 件 · 晾晒中 2 件'), findsOneWidget);

      // Mochi 卡片/图标块：摘要 + 两段 = 3 张分组卡；不再用 AppCard。
      expect(find.byType(MochiGroupCard), findsNWidgets(3));
      expect(find.byType(MochiListSection), findsNWidgets(2));
      expect(find.byType(AppCard), findsNothing);
      final blocks = find.byWidgetPredicate(
        (w) => w is MochiIconBlock && w.size == AppSizes.iconBlock,
      );
      expect(blocks, findsWidgets);
      expect(tester.getSize(blocks.first), const Size(28, 28));

      // 待洗/倒计时徽标与明细 Key 保留：倒计时 Key 仍在 Text 上（AppBadge.labelKey）。
      expect(find.text('待洗'), findsNWidgets(2));
      for (final id in ['clothing-$c', 'shoe-$s', 'clothing-$a', 'clothing-$b']) {
        expect(find.byKey(Key('laundry-item-$id')), findsOneWidget);
        expect(find.byKey(Key('laundry-detail-$id')), findsOneWidget);
      }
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
      expect(
        tester.widget<FilledButton>(find.byKey(const Key('laundry-wash-all'))).onPressed,
        isNotNull,
      );

      // 420×1200 高度预算：全部动作 Key 不经 ensureVisible 也可点（与旧测同一契约）。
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

      // 1) 一键「洗衣服」：清洗中全部 → 晾晒中（默认 2 天）；已在晾晒的不动。
      await tester.tap(find.byKey(const Key('laundry-wash-all')));
      await tester.pumpAndSettle();
      expect((await clothingRow(c)).laundryDoneAt, now);
      expect((await clothingRow(c)).dryDays, isNull);
      expect((await shoeRow(s)).laundryDoneAt, now);
      expect((await clothingRow(a)).laundryDoneAt, now);
      expect((await clothingRow(b)).dryDays, isNull);
      expect(find.text('清洗中 0 件 · 晾晒中 4 件'), findsOneWidget);
      expect(find.text('没有待洗的衣服'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byKey(const Key('laundry-wash-all'))).onPressed,
        isNull,
        reason: '没有清洗中的件时按钮禁用',
      );
      expect(
        tester.widget<Text>(find.byKey(Key('laundry-countdown-shoe-$s'))).data,
        '还剩 2 天',
      );

      // 2) 改晾干天数：A 改 3 天，只影响该件。
      await tester.tap(find.byKey(Key('laundry-days-clothing-$a')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('laundry-days-option-3')));
      await tester.pumpAndSettle();
      expect((await clothingRow(a)).dryDays, 3);
      expect((await clothingRow(b)).dryDays, isNull, reason: '只影响该件');
      expect(
        tester.widget<Text>(find.byKey(Key('laundry-countdown-clothing-$a'))).data,
        '还剩 3 天',
      );

      // 3) 直接标「已可穿」：放回鞋柜并从脏衣篓移除。
      await tester.tap(find.byKey(Key('laundry-mark-available-shoe-$s')));
      await tester.pumpAndSettle();
      final sAfter = await shoeRow(s);
      expect(sAfter.status, WearStatus.available);
      expect(sAfter.laundryDoneAt, isNull);
      expect(find.byKey(Key('laundry-item-shoe-$s')), findsNothing);
      expect(find.text('清洗中 0 件 · 晾晒中 3 件'), findsOneWidget);
    });

    testWidgets('单件：已洗完 → 晾晒中；改回清洗中；已可穿清空后回到空态', (tester) async {
      final a = await addCoat('外套A');
      final b = await addCoat('外套B');
      await repo.sendToLaundry(coatRef(a, '外套A'));
      await repo.sendToLaundry(coatRef(b, '外套B'));

      await pumpPage(tester, const LaundryPage(), size: const Size(420, 1200));
      expect(find.byKey(Key('laundry-wash-one-clothing-$a')), findsOneWidget);

      // 1) 单件「已洗完」：只影响该件，默认 2 天。
      await tester.tap(find.byKey(Key('laundry-wash-one-clothing-$a')));
      await tester.pumpAndSettle();
      expect((await clothingRow(a)).laundryDoneAt, now);
      expect((await clothingRow(a)).dryDays, isNull);
      expect((await clothingRow(b)).laundryDoneAt, isNull, reason: 'B 仍在清洗中');
      expect(
        tester.widget<Text>(find.byKey(Key('laundry-countdown-clothing-$a'))).data,
        '还剩 2 天',
      );
      expect(find.text('晾晒中（还剩 2 天）'), findsOneWidget);

      // 2) 改回清洗中：B 不受影响。
      now = DateTime(2026, 12, 22, 10);
      await tester.tap(find.byKey(Key('laundry-to-washing-clothing-$a')));
      await tester.pumpAndSettle();
      expect((await clothingRow(a)).laundryDoneAt, isNull);
      expect((await clothingRow(b)).laundryDoneAt, isNull);
      expect(find.byKey(Key('laundry-wash-one-clothing-$a')), findsOneWidget);
      expect(find.text('清洗中 2 件 · 晾晒中 0 件'), findsOneWidget);
      expect(find.text('没有正在晾的衣服'), findsOneWidget);

      // 3) 直接标「已可穿」：两件都放回衣橱后回到空态。
      await tester.tap(find.byKey(Key('laundry-mark-available-clothing-$a')));
      await tester.pumpAndSettle();
      expect((await clothingRow(a)).status, WearStatus.available);
      expect(find.byKey(Key('laundry-item-clothing-$a')), findsNothing);
      await tester.tap(find.byKey(Key('laundry-mark-available-clothing-$b')));
      await tester.pumpAndSettle();
      expect((await clothingRow(b)).status, WearStatus.available);
      expect(find.byKey(const Key('laundry-empty')), findsOneWidget);
    });

    testWidgets('320×480 / 360×800：空态滚动前后无 overflow', (tester) async {
      for (final size in const [Size(320, 480), Size(360, 800)]) {
        await pumpPage(tester, const LaundryPage(), size: size);
        expect(tester.takeException(), isNull, reason: '空态 ${size.width}×${size.height} 不应 overflow');
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -160),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '空态滚动后 ${size.width}×${size.height} 不应 overflow');
      }
    });

    testWidgets('320×480 / 360×800：两段有数据时滚动前后无 overflow', (tester) async {
      final a = await addCoat('外套A');
      final b = await addCoat('外套B');
      final c = await addCoat('外套C');
      final s = await addShoe('运动鞋');
      await repo.sendToLaundry(coatRef(a, '外套A'));
      await repo.sendToLaundry(coatRef(b, '外套B'));
      await repo.washAll();
      await repo.sendToLaundry(coatRef(c, '外套C'));
      await repo.sendToLaundry(shoeRef(s, '运动鞋'));

      for (final size in const [Size(320, 480), Size(360, 800)]) {
        await pumpPage(tester, const LaundryPage(), size: size);
        expect(tester.takeException(), isNull, reason: '列表 ${size.width}×${size.height} 不应 overflow');
        await tester.drag(find.byType(ListView), const Offset(0, -360));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '列表滚动后 ${size.width}×${size.height} 不应 overflow');
        await tester.drag(find.byType(ListView), const Offset(0, 360));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '列表滚回后 ${size.width}×${size.height} 不应 overflow');
      }
    });

    testWidgets('暗色空态：无异常，主题与 token 走暗色', (tester) async {
      await pumpPage(tester, const LaundryPage(), brightness: Brightness.dark);
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('laundry-empty')), findsOneWidget);
      final ctx = tester.element(find.byType(LaundryPage));
      expect(Theme.of(ctx).brightness, Brightness.dark);
      expect(Theme.of(ctx).scaffoldBackgroundColor, MochiColors.dark.canvas);
      expect(AppThemeTokens.of(ctx).mochi.ink, MochiColors.dark.ink);
    });

    testWidgets('暗色列表：行标题/倒计时可读、无异常', (tester) async {
      final a = await addCoat('外套A');
      await repo.sendToLaundry(coatRef(a, '外套A'));
      await repo.washAll();
      await pumpPage(
        tester,
        const LaundryPage(),
        size: const Size(360, 800),
        brightness: Brightness.dark,
      );
      expect(tester.takeException(), isNull);
      final ctx = tester.element(find.byType(LaundryPage));
      expect(Theme.of(ctx).brightness, Brightness.dark);
      expect(tester.widget<Text>(find.text('外套A')).style?.color, MochiColors.dark.ink);
      final countdown = find.byKey(Key('laundry-countdown-clothing-$a'));
      expect(tester.widget<Text>(countdown).data, '还剩 2 天');
      expect(find.byType(MochiIconBlock), findsWidgets);
    });

    testWidgets('LaundryBasketButton：Mochi 皮肤（28dp 图标块）+ 角标 + 拖入落库 + 点击进脏衣篓', (
      tester,
    ) async {
      final a = await addCoat('外套A');
      final ref = coatRef(a, '外套A');
      await pumpPage(tester, _BasketDragHost(item: ref), size: const Size(360, 800));
      expect(tester.takeException(), isNull);

      // 皮肤：token 胶囊 + 28dp 图标块 + 原 Key；无待洗件时无角标。
      expect(find.byKey(const Key('laundry-basket-button')), findsOneWidget);
      expect(find.byType(MochiIconBlock), findsOneWidget);
      expect(tester.getSize(find.byType(MochiIconBlock)), const Size(28, 28));
      expect(find.byKey(const Key('laundry-basket-count')), findsNothing);
      expect(find.text('脏衣篓'), findsOneWidget);

      // 拖入一件：落库为清洗中，角标出现。
      final from = tester.getCenter(find.text('drag-source'));
      final to = tester.getCenter(find.byKey(const Key('laundry-basket-button')));
      final gesture = await tester.startGesture(from);
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.moveTo(to);
      await tester.pump(const Duration(milliseconds: 200));
      await gesture.up();
      await tester.pumpAndSettle();

      final row = await clothingRow(a);
      expect(row.status, WearStatus.laundry);
      expect(row.laundryDoneAt, isNull, reason: '拖进篮子 = 清洗中');
      final badge = find.byKey(const Key('laundry-basket-count'));
      expect(badge, findsOneWidget);
      expect(
        find.descendant(of: badge, matching: find.text('1')),
        findsOneWidget,
      );

      // 点篮子进脏衣篓：该件出现在「清洗中（待洗）」。
      await tester.tap(find.byKey(const Key('laundry-basket-button')));
      await tester.pumpAndSettle();
      expect(find.byType(LaundryPage), findsOneWidget);
      expect(find.text('清洗中（待洗）'), findsOneWidget);
      expect(find.byKey(Key('laundry-item-clothing-$a')), findsOneWidget);
    });
  });

  // ---------------------------------------------------------------------------
  // 语义⑤：锁定时衣橱「放进脏衣篓」与洗护仍可用；锁快照不被改写
  // ---------------------------------------------------------------------------

  testWidgets('锁定时衣橱「放进脏衣篓」与洗护仍可用；锁定快照不被改写', (tester) async {
    final a = await addCoat('外套A');
    final b = await addCoat('外套B');
    // 造今日锁：快照带一件标记件，用于证明衣橱/洗护不会覆盖锁定。
    const snapPart = OutfitPartView(
      id: 'c999',
      name: '锁定外套',
      slot: OutfitPartSlot.upperOuter,
      category: 'coat',
      warmth: 8,
      rValue: 0.35,
      sleeve: 'long',
    );
    const snapView = OutfitView(
      parts: [snapPart],
      fitLabel: '刚刚好',
      windScale: 3,
      precipProb: 20,
      hasWeather: true,
      isPe: false,
      peVenue: null,
      feels: -10,
      showFeels: false,
      isManual: true,
    );
    await OutfitRepository(db).saveLock(day: now, view: snapView);
    final lockBefore = await db.select(db.outfitLocks).getSingle();
    expect(lockBefore.briefDate, outfitDateKey(now));
    expect(lockBefore.snapshotJson, contains('c999'));
    expect(lockBefore.snapshotJson, contains('锁定外套'));

    // 锁定中：衣橱「更多 → 放进脏衣篓」照常落库（清洗中）。
    await pumpPage(tester, const WardrobePage(), size: const Size(420, 1200));
    await tester.tap(find.byKey(Key('wardrobe-menu-clothing-$a')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('放进脏衣篓'));
    await tester.pumpAndSettle();
    final moved = await clothingRow(a);
    expect(moved.status, WearStatus.laundry);
    expect(moved.laundryDoneAt, isNull, reason: '放进脏衣篓 = 清洗中');
    expect(find.byKey(Key('wardrobe-row-clothing-$a')), findsNothing);
    expect((await clothingRow(b)).status, WearStatus.available, reason: '其它件不受影响');
    expect(await db.select(db.outfitLocks).get(), hasLength(1));
    expect(
      (await db.select(db.outfitLocks).getSingle()).snapshotJson,
      lockBefore.snapshotJson,
      reason: '衣橱放进脏衣篓不触碰锁快照',
    );

    // 洗护仍可用：脏衣篓一键洗衣服 → a 进入晾晒中；锁仍 1 条且快照逐字不变。
    await tester.pumpWidget(scoped(const LaundryPage()));
    await tester.pumpAndSettle();
    expect(find.byKey(Key('laundry-item-clothing-$a')), findsOneWidget);
    expect(find.text('清洗中（待洗）'), findsOneWidget);
    await tester.tap(find.byKey(const Key('laundry-wash-all')));
    await tester.pumpAndSettle();
    expect((await clothingRow(a)).laundryDoneAt, now);
    expect(find.text('清洗中 0 件 · 晾晒中 1 件'), findsOneWidget);
    expect(find.text('晾晒中（还剩 2 天）'), findsOneWidget);
    final lockAfter = await db.select(db.outfitLocks).getSingle();
    expect(lockAfter.briefDate, outfitDateKey(now));
    expect(lockAfter.snapshotJson, lockBefore.snapshotJson);
    expect((await clothingRow(b)).status, WearStatus.available);
    expect(tester.takeException(), isNull);
  });
}

/// 小壳子：把二级页 push 出来，验证「返回 + ?」并排与 pop 回原页。
class _Launcher extends StatelessWidget {
  const _Launcher({required this.label, required this.page});

  final String label;
  final Widget page;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: ElevatedButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => page),
        ),
        child: Text(label),
      ),
    ),
  );
}

/// 小壳子：`Draggable<LaundryRef>` + 脏衣篓按钮，验证拖入仍落库。
class _BasketDragHost extends StatelessWidget {
  const _BasketDragHost({required this.item});

  final LaundryRef item;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Draggable<LaundryRef>(
            data: item,
            feedback: const Material(
              child: SizedBox(
                width: 64,
                height: 40,
                child: Center(child: Text('drag')),
              ),
            ),
            child: const Text('drag-source'),
          ),
          const SizedBox(height: 24),
          const LaundryBasketButton(),
        ],
      ),
    ),
  );
}
