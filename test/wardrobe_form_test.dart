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

  testWidgets('新增衣物：名称、类别、防风、防水都写进库', (tester) async {
    await pumpForm(tester, const ClothingFormPage());

    await tester.enterText(find.byType(TextField).first, '灰色抓绒');
    await tester.tap(find.text('薄外套/抓绒'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('一般（薄外套）'));
    await tester.tap(find.text('能挡雨'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final rows = await db.select(db.clothings).get();
    expect(rows, hasLength(1));
    final row = rows.single;
    expect(row.name, '灰色抓绒');
    expect(row.layerRole, LayerRole.outerLight);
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
}
