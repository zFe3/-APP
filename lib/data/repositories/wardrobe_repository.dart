import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/constants/enums.dart';
import '../../domain/models.dart';
import '../db/app_database.dart';

/// 衣柜/鞋柜的读写。负责 DB 行 ↔ 领域对象之间的翻译，
/// 让求解器完全不认识 drift。
class WardrobeRepository {
  WardrobeRepository(this.db);

  final AppDatabase db;

  Future<List<Clothing>> rows() => (db.select(db.clothings)
        ..where((t) => t.status.equalsValue(WearStatus.available))
        ..where((t) => t.deletedAt.isNull())
        ..orderBy([(t) => OrderingTerm.asc(t.id)]))
      .get();

  Future<List<Shoe>> shoeRows() => (db.select(db.shoes)
        ..where((t) => t.status.equalsValue(WearStatus.available))
        ..orderBy([(t) => OrderingTerm.asc(t.id)]))
      .get();

  Future<int> addClothing(ClothingItem item) {
    final now = DateTime.now();
    return db.into(db.clothings).insert(ClothingsCompanion.insert(
          name: item.name,
          layerRole: item.role,
          sleeve: Value(item.sleeve),
          category: Value(item.category),
          warmth: item.warmth,
          rValue: Value(item.rOverride),
          windBlock: Value(item.windBlock),
          waterproof: Value(item.waterproof),
          formality: Value(item.formality),
          activityTags: Value(jsonEncode(item.activityTags)),
          createdAt: now,
          updatedAt: now,
        ));
  }

  Future<int> addShoe(ShoeItem item) {
    final now = DateTime.now();
    return db.into(db.shoes).insert(ShoesCompanion.insert(
          name: item.name,
          category: Value(item.category),
          warmth: Value(item.warmth),
          breathability: Value(item.breathability),
          waterproof: Value(item.waterproof),
          soleGrip: Value(item.soleGrip),
          formality: Value(item.formality),
          activityTags: Value(jsonEncode(item.activityTags)),
          createdAt: now,
          updatedAt: now,
        ));
  }

  /// 用户自己录入/编辑的那一件。id 由数据库持有，领域对象里的 id 不参与写入。
  Future<void> updateClothing(int id, ClothingItem item) {
    return (db.update(db.clothings)..where((t) => t.id.equals(id))).write(
      ClothingsCompanion(
        name: Value(item.name),
        layerRole: Value(item.role),
        sleeve: Value(item.sleeve),
        category: Value(item.category),
        warmth: Value(item.warmth),
        rValue: Value(item.rOverride),
        windBlock: Value(item.windBlock),
        waterproof: Value(item.waterproof),
        formality: Value(item.formality),
        activityTags: Value(jsonEncode(item.activityTags)),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> updateShoe(int id, ShoeItem item) {
    return (db.update(db.shoes)..where((t) => t.id.equals(id))).write(
      ShoesCompanion(
        name: Value(item.name),
        category: Value(item.category),
        warmth: Value(item.warmth),
        breathability: Value(item.breathability),
        waterproof: Value(item.waterproof),
        soleGrip: Value(item.soleGrip),
        formality: Value(item.formality),
        activityTags: Value(jsonEncode(item.activityTags)),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// 软删除：历史推荐里引用了这件衣服，硬删会把快照变成孤儿
  Future<void> archiveClothing(int id) =>
      (db.update(db.clothings)..where((t) => t.id.equals(id))).write(
        ClothingsCompanion(
          status: const Value(WearStatus.archived),
          updatedAt: Value(DateTime.now()),
        ),
      );

  Future<void> archiveShoe(int id) =>
      (db.update(db.shoes)..where((t) => t.id.equals(id))).write(
        ShoesCompanion(
          status: const Value(WearStatus.archived),
          updatedAt: Value(DateTime.now()),
        ),
      );
}

List<String> _tagsOf(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  try {
    final decoded = jsonDecode(raw);
    if (decoded is List) return decoded.map((e) => '$e').toList();
  } on FormatException {
    // 脏数据不该让整个衣柜打不开
  }
  return const [];
}

ClothingItem clothingToDomain(Clothing row) => ClothingItem(
      id: 'c${row.id}',
      name: row.name,
      role: row.layerRole,
      warmth: row.warmth,
      sleeve: row.sleeve,
      category: row.category,
      windBlock: row.windBlock,
      waterproof: row.waterproof,
      activityTags: _tagsOf(row.activityTags),
      formality: row.formality,
      rOverride: row.rValue,
    );

ShoeItem shoeToDomain(Shoe row) => ShoeItem(
      id: 's${row.id}',
      name: row.name,
      category: row.category,
      warmth: row.warmth,
      breathability: row.breathability,
      waterproof: row.waterproof,
      soleGrip: row.soleGrip,
      formality: row.formality,
      activityTags: _tagsOf(row.activityTags),
    );
