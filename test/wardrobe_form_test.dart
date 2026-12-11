import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/features/wardrobe/item_form.dart';

/// 表单页是被 push 出来的，直接当 home 会让 pop 打断根路由，
/// 所以用一个小壳子把它推上去。
class _Host extends StatelessWidget {
  const _Host(this.page);

  final Widget page;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => page),
            ),
            child: const Text('open'),
          ),
        ),
      );
}

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<void> pumpForm(WidgetTester tester, Widget page) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dbProvider.overrideWithValue(db)],
        child: MaterialApp(home: _Host(page)),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  /// 表单比一屏长，ListView 是懒构建的：没滚到的控件根本没建出来，
  /// 所以先滚到它出现，再点。
  Future<void> tapChip(WidgetTester tester, String text) async {
    final f = find.text(text);
    if (f.evaluate().isEmpty) {
      await tester.scrollUntilVisible(f, 120,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  testWidgets('新增衣物：名称、类别、防风、防水都写进库', (tester) async {
    await pumpForm(tester, const ClothingFormPage());

    await tester.enterText(find.byType(TextField).first, '灰色抓绒');
    // 类别是两级的：先选「上身」，再选子类「外套」，最后选外套类型
    await tapChip(tester, '外套');
    await tapChip(tester, '一般（薄外套）');
    await tapChip(tester, '能挡雨');

    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final rows = await db.select(db.clothings).get();
    expect(rows, hasLength(1));
    final row = rows.single;
    expect(row.name, '灰色抓绒');
    expect(row.layerRole, LayerRole.outerLight);
    expect(row.category, 'coat');
    expect(row.windBlock, 0.35);
    expect(row.waterproof, isTrue);
    expect(find.text('open'), findsOneWidget, reason: '保存后应回到上一页');
  });

  testWidgets('没写名字时拒绝保存', (tester) async {
    await pumpForm(tester, const ClothingFormPage());

    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(await db.select(db.clothings).get(), isEmpty);
    expect(find.textContaining('起个名字'), findsOneWidget);
  });

  testWidgets('编辑已有衣物：预填并改名，不新增行', (tester) async {
    await db.into(db.clothings).insert(ClothingsCompanion.insert(
          name: '旧卫衣',
          layerRole: LayerRole.base,
          warmth: 6,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ));
    final row = await db.select(db.clothings).getSingle();

    await pumpForm(tester, ClothingFormPage(existing: row));
    expect(find.text('旧卫衣'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '新卫衣');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final rows = await db.select(db.clothings).get();
    expect(rows, hasLength(1));
    expect(rows.single.name, '新卫衣');
    expect(rows.single.layerRole, LayerRole.base);
    expect(rows.single.warmth, 6);
  });

  testWidgets('新增鞋：选雨靴后落库', (tester) async {
    await pumpForm(tester, const ShoeFormPage());

    await tester.enterText(find.byType(TextField).first, '黑雨靴');
    await tester.tap(find.text('雨靴'));
    await tester.tap(find.text('防水'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final rows = await db.select(db.shoes).get();
    expect(rows, hasLength(1));
    expect(rows.single.name, '黑雨靴');
    expect(rows.single.category, ShoeCategory.rainBoot);
    expect(rows.single.waterproof, isTrue);
  });

  testWidgets('配件可以不参与保暖：不问厚度，落库 rValue 为 0', (tester) async {
    await pumpForm(tester, const ClothingFormPage());

    await tester.enterText(find.byType(TextField).first, '羊毛帽');
    await tapChip(tester, '配件');
    // 名字里带「帽」，会自动归到头部；关掉保暖后不该再问厚度
    await tapChip(tester, '参与保暖计算');
    expect(find.textContaining('有多厚'), findsNothing);

    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final row = (await db.select(db.clothings).get()).single;
    expect(row.layerRole, LayerRole.accessory);
    expect(row.category, 'hat');
    expect(row.rValue, 0);
  });

  testWidgets('下身分裤子/裙子：裙子记成 skirt，可以当外裤', (tester) async {
    await pumpForm(tester, const ClothingFormPage());

    await tester.enterText(find.byType(TextField).first, '格子裙');
    await tapChip(tester, '下身');
    await tapChip(tester, '裙子');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final row = (await db.select(db.clothings).get()).single;
    expect(row.layerRole, LayerRole.bottom);
    expect(row.category, 'skirt');
  });

  testWidgets('特殊类：连衣裙记成 dress，按内层参与叠穿', (tester) async {
    await pumpForm(tester, const ClothingFormPage());

    await tester.enterText(find.byType(TextField).first, '碎花连衣裙');
    await tapChip(tester, '特殊');
    expect(find.text('连衣裙'), findsOneWidget);
    await tapChip(tester, '连衣裙');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final row = (await db.select(db.clothings).get()).single;
    expect(row.layerRole, LayerRole.base);
    expect(row.category, 'dress');
  });
}
