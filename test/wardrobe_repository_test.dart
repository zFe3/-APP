import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/wardrobe_repository.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/models.dart';

void main() {
  late AppDatabase db;
  late WardrobeRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = WardrobeRepository(db);
  });

  tearDown(() => db.close());

  group('衣柜', () {
    test('从常用清单写入后能读回，并映射成领域对象', () async {
      for (final item in demoWardrobe) {
        await repo.addClothing(item);
      }
      final rows = await repo.rows();
      expect(rows, hasLength(demoWardrobe.length));

      final domain = rows.map(clothingToDomain).toList();
      final shell = domain.firstWhere((c) => c.name == '冲锋衣');
      expect(shell.role, LayerRole.shell);
      expect(shell.windBlock, 0.9);
      expect(shell.waterproof, isTrue);
      expect(shell.warmth, 6);

      final tee = domain.firstWhere((c) => c.name == '薄短袖');
      expect(tee.sleeve, Sleeve.short);
    });

    test('活动标签以 JSON 存再解出来', () async {
      await repo.addClothing(const ClothingItem(
        id: 'x',
        name: '运动T',
        role: LayerRole.base,
        warmth: 2,
        activityTags: ['sports', 'quick-dry'],
      ));
      final item = (await repo.rows()).map(clothingToDomain).single;
      expect(item.activityTags, containsAll(['sports', 'quick-dry']));
    });

    test('脏 JSON 不让衣柜打不开', () async {
      final now = DateTime.now();
      await db.into(db.clothings).insert(ClothingsCompanion.insert(
            name: '坏数据',
            layerRole: LayerRole.base,
            warmth: 5,
            activityTags: const Value('not-json'),
            createdAt: now,
            updatedAt: now,
          ));

      final item = (await repo.rows()).map(clothingToDomain).single;
      expect(item.activityTags, isEmpty);
    });

    test('归档后不再出现在候选里', () async {
      final id = await repo.addClothing(const ClothingItem(
        id: 'y',
        name: '旧卫衣',
        role: LayerRole.base,
        warmth: 6,
      ));
      expect(await repo.rows(), hasLength(1));

      await repo.archiveClothing(id);
      expect(await repo.rows(), isEmpty);
    });

    test('编辑后属性全部持久化，且不会多出一行', () async {
      final id = await repo.addClothing(const ClothingItem(
        id: 'z',
        name: '灰卫衣',
        role: LayerRole.base,
        warmth: 6,
      ));

      await repo.updateClothing(
        id,
        const ClothingItem(
          id: 'z',
          name: '深灰抓绒',
          role: LayerRole.outerLight,
          warmth: 8,
          windBlock: 0.35,
          waterproof: true,
          activityTags: ['daily', 'rain'],
          formality: 3,
        ),
      );

      final rows = await repo.rows();
      expect(rows, hasLength(1));
      final item = clothingToDomain(rows.single);
      expect(item.name, '深灰抓绒');
      expect(item.role, LayerRole.outerLight);
      expect(item.warmth, 8);
      expect(item.windBlock, 0.35);
      expect(item.waterproof, isTrue);
      expect(item.activityTags, containsAll(['daily', 'rain']));
      expect(item.formality, 3);
    });
  });

  group('鞋柜', () {
    test('写入与映射保留防水、透气与活动标签', () async {
      for (final s in demoShoes) {
        await repo.addShoe(s);
      }
      final domain = (await repo.shoeRows()).map(shoeToDomain).toList();
      expect(domain, hasLength(demoShoes.length));

      final boot = domain.firstWhere((s) => s.name == '防水短靴');
      expect(boot.waterproof, isTrue);
      expect(boot.soleGrip, 4);

      final run = domain.firstWhere((s) => s.name == '运动鞋');
      expect(run.activityTags, contains('sports'));
    });

    test('归档鞋后不再出现', () async {
      final id = await repo.addShoe(demoShoes.first);
      expect(await repo.shoeRows(), hasLength(1));
      await repo.archiveShoe(id);
      expect(await repo.shoeRows(), isEmpty);
    });

    test('鞋的编辑同样落库', () async {
      final id = await repo.addShoe(const ShoeItem(id: 'q', name: '旧鞋'));
      await repo.updateShoe(
        id,
        const ShoeItem(
          id: 'q',
          name: '黑雨靴',
          category: ShoeCategory.rainBoot,
          warmth: 6,
          breathability: 1,
          waterproof: true,
          soleGrip: 5,
          activityTags: ['daily', 'rain'],
        ),
      );
      final shoe = shoeToDomain((await repo.shoeRows()).single);
      expect(shoe.name, '黑雨靴');
      expect(shoe.category, ShoeCategory.rainBoot);
      expect(shoe.waterproof, isTrue);
      expect(shoe.soleGrip, 5);
      expect(shoe.activityTags, contains('rain'));
    });
  });
}
