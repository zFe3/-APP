import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/db/app_database.dart';

/// sqlite3 3.9 起通过 native assets 自动解析动态库，无需手动 override。
Future<AppDatabase> _freshDb() async {
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  await db.customStatement('PRAGMA foreign_keys = ON');
  return db;
}

void main() {
  group('schema', () {
    test('12 张表全部建成，且外键/WAL 之外的 pragma 生效', () async {
      final db = await _freshDb();
      addTearDown(db.close);

      final rows = await db
          .customSelect("SELECT name FROM sqlite_master WHERE type='table'")
          .get();
      final names = rows.map((r) => r.read<String>('name')).toSet();

      expect(
        names,
        containsAll(<String>[
          'clothings', 'shoes', 'cities', 'weather_snapshots',
          'outfits', 'outfit_items', 'outfit_shoes',
          'schedule_slots', 'microclimate_zones',
          'user_profiles', 'algorithm_configs', 'calibration_bins',
        ]),
      );

      final fk = await db.customSelect('PRAGMA foreign_keys').getSingle();
      expect(fk.data.values.first, 1, reason: '外键必须在 beforeOpen 打开');
    });
  });

  group('clothing', () {
    test('插入后读回，枚举与 JSON 字段保持原样', () async {
      final db = await _freshDb();
      addTearDown(db.close);
      final now = DateTime.now();

      final id = await db.into(db.clothings).insert(
            ClothingsCompanion.insert(
              name: '冲锋衣',
              layerRole: LayerRole.shell,
              sleeve: const Value(Sleeve.long),
              warmth: 7,
              windBlock: const Value(0.9),
              waterproof: const Value(true),
              activityTags: const Value('["体育课","耐脏"]'),
              createdAt: now,
              updatedAt: now,
            ),
          );

      final row = await (db.select(db.clothings)
            ..where((t) => t.id.equals(id)))
          .getSingle();

      expect(row.name, '冲锋衣');
      expect(row.layerRole, LayerRole.shell);
      expect(row.sleeve, Sleeve.long);
      expect(row.warmth, 7);
      expect(row.windBlock, 0.9);
      expect(row.waterproof, isTrue);
      expect(row.activityTags, '["体育课","耐脏"]');
      expect(row.status, WearStatus.available, reason: '默认值应落库');
    });

    test('CHECK 约束拦得住越界保暖值', () async {
      final db = await _freshDb();
      addTearDown(db.close);
      final now = DateTime.now();

      expect(
        () => db.into(db.clothings).insert(
              ClothingsCompanion.insert(
                name: '越界衣物',
                layerRole: LayerRole.base,
                warmth: 11,
                createdAt: now,
                updatedAt: now,
              ),
            ),
        throwsA(isA<SqliteException>()),
      );
    });
  });

  group('outfit 关系', () {
    Future<int> seedOutfit(AppDatabase db) async {
      final now = DateTime.now();
      final clothingId = await db.into(db.clothings).insert(
            ClothingsCompanion.insert(
              name: '卫衣',
              layerRole: LayerRole.base,
              warmth: 5,
              createdAt: now,
              updatedAt: now,
            ),
          );
      final outfitId = await db.into(db.outfits).insert(
            OutfitsCompanion.insert(
              briefDate: '2026-12-07',
              cityName: '大连',
              rNeed: 1.2,
              rWear: 1.1,
              misfit: -0.1,
              score: 88.5,
              createdAt: now,
            ),
          );
      await db.into(db.outfitItems).insert(
            OutfitItemsCompanion.insert(
              outfitId: outfitId,
              slot: ClothingSlot.upper,
              layer: const Value(1),
              clothingId: Value(clothingId),
              nameSnapshot: '卫衣',
              warmthSnapshot: 5,
            ),
          );
      return outfitId;
    }

    test('删 outfit 时明细级联删除', () async {
      final db = await _freshDb();
      addTearDown(db.close);
      final outfitId = await seedOutfit(db);

      expect(await db.select(db.outfitItems).get(), hasLength(1));
      await (db.delete(db.outfits)..where((t) => t.id.equals(outfitId))).go();
      expect(await db.select(db.outfitItems).get(), isEmpty);
    });

    test('删衣物后明细仍在，快照可读', () async {
      final db = await _freshDb();
      addTearDown(db.close);
      await seedOutfit(db);

      await db.delete(db.clothings).go();
      final item = await db.select(db.outfitItems).getSingle();

      expect(item.clothingId, isNull, reason: '外键应 SET NULL');
      expect(item.nameSnapshot, '卫衣', reason: '历史晨报不能因删衣变空白');
    });

    test('同一天不允许两条推荐', () async {
      final db = await _freshDb();
      addTearDown(db.close);
      await seedOutfit(db);
      final now = DateTime.now();

      expect(
        () => db.into(db.outfits).insert(
              OutfitsCompanion.insert(
                briefDate: '2026-12-07',
                cityName: '大连',
                rNeed: 1.2,
                rWear: 1.1,
                misfit: 0,
                score: 50,
                createdAt: now,
              ),
            ),
        throwsA(isA<SqliteException>()),
      );
    });
  });

  group('shoe 与 schedule', () {
    test('鞋与衣柜分开存，体育课活动可表达', () async {
      final db = await _freshDb();
      addTearDown(db.close);
      final now = DateTime.now();

      await db.into(db.shoes).insert(
            ShoesCompanion.insert(
              name: '跑鞋',
              category: const Value(ShoeCategory.running),
              breathability: const Value(4),
              activityTags: const Value('["daily","sports"]'),
              createdAt: now,
              updatedAt: now,
            ),
          );
      await db.into(db.scheduleSlots).insert(
            ScheduleSlotsCompanion.insert(
              weekday: 1,
              startMin: 810, // 13:30
              endMin: 905, // 15:05
              title: '体育一基础1',
              activity: const Value(Activity.pe),
              locationText: const Value('体育场'),
              weekFrom: const Value(12),
              weekTo: const Value(14),
            ),
          );

      final shoe = await db.select(db.shoes).getSingle();
      final slot = await db.select(db.scheduleSlots).getSingle();

      expect(shoe.activityTags, contains('sports'));
      expect(slot.activity, Activity.pe);
      expect(slot.endMin - slot.startMin, 95);
    });

    test('时间区间倒置被 CHECK 拦住', () async {
      final db = await _freshDb();
      addTearDown(db.close);

      expect(
        () => db.into(db.scheduleSlots).insert(
              ScheduleSlotsCompanion.insert(
                weekday: 2,
                startMin: 900,
                endMin: 600,
                title: '倒置课',
              ),
            ),
        throwsA(isA<SqliteException>()),
      );
    });
  });
}
