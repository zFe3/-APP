import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/constants/enums.dart';
import '../../domain/laundry.dart';
import '../../domain/models.dart';
import '../db/app_database.dart';

/// 衣柜/鞋柜的读写。负责 DB 行 ↔ 领域对象之间的翻译，
/// 让求解器完全不认识 drift。
class WardrobeRepository {
  WardrobeRepository(this.db, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final AppDatabase db;
  final DateTime Function() _clock;

  /// 可穿的衣服。每次读取前先结算到期晾晒（打开衣柜/首页推荐都会走到这里）。
  Future<List<Clothing>> rows() async {
    await settleLaundry();
    return (db.select(db.clothings)
          ..where((t) => t.status.equalsValue(WearStatus.available))
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
  }

  /// 可穿的鞋。同样先结算到期晾晒。
  Future<List<Shoe>> shoeRows() async {
    await settleLaundry();
    return (db.select(db.shoes)
          ..where((t) => t.status.equalsValue(WearStatus.available))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
  }

  /// 脏衣篓里的全部衣物与鞋（清洗中 + 晾晒中），已先结算到期项。
  Future<List<LaundryItem>> laundryItems() async {
    await settleLaundry();
    final clothings = await (db.select(db.clothings)
          ..where((t) => t.status.equalsValue(WearStatus.laundry))
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
    final shoes = await (db.select(db.shoes)
          ..where((t) => t.status.equalsValue(WearStatus.laundry))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
    return [
      for (final row in clothings)
        LaundryItem(
          kind: LaundryKind.clothing,
          id: row.id,
          name: row.name,
          laundryDoneAt: row.laundryDoneAt,
          dryDays: row.dryDays,
          layerRole: row.layerRole,
        ),
      for (final row in shoes)
        LaundryItem(
          kind: LaundryKind.shoe,
          id: row.id,
          name: row.name,
          laundryDoneAt: row.laundryDoneAt,
          dryDays: row.dryDays,
          shoeCategory: row.category,
        ),
    ];
  }

  /// 到期结算：`status=laundry` 且已洗完、`today >= 洗完日 + N 天` → 可穿。
  ///
  /// 按日期比较（精确到日），不按小时数；洗完后还没到可穿日的保持晾晒中，
  /// 还在清洗中（`laundryDoneAt == null`）的永远不会被结算。
  Future<int> settleLaundry([DateTime? now]) async {
    final today = now ?? _clock();
    final clothings = await (db.select(db.clothings)
          ..where((t) => t.status.equalsValue(WearStatus.laundry))
          ..where((t) => t.laundryDoneAt.isNotNull()))
        .get();
    final shoes = await (db.select(db.shoes)
          ..where((t) => t.status.equalsValue(WearStatus.laundry))
          ..where((t) => t.laundryDoneAt.isNotNull()))
        .get();

    final clothingIds = [
      for (final row in clothings)
        if (isDryDue(today, row.laundryDoneAt!, dryDays: row.dryDays)) row.id,
    ];
    final shoeIds = [
      for (final row in shoes)
        if (isDryDue(today, row.laundryDoneAt!, dryDays: row.dryDays)) row.id,
    ];
    if (clothingIds.isEmpty && shoeIds.isEmpty) return 0;

    await db.transaction(() async {
      if (clothingIds.isNotEmpty) {
        await (db.update(db.clothings)
              ..where((t) => t.id.isIn(clothingIds)))
            .write(ClothingsCompanion(
          status: const Value(WearStatus.available),
          laundryDoneAt: const Value<DateTime?>(null),
          dryDays: const Value<int?>(null),
          updatedAt: Value(today),
        ));
      }
      if (shoeIds.isNotEmpty) {
        await (db.update(db.shoes)..where((t) => t.id.isIn(shoeIds))).write(
          ShoesCompanion(
            status: const Value(WearStatus.available),
            laundryDoneAt: const Value<DateTime?>(null),
            dryDays: const Value<int?>(null),
            updatedAt: Value(today),
          ),
        );
      }
    });
    return clothingIds.length + shoeIds.length;
  }

  /// 把一件可穿衣物/鞋放进脏衣篓 → 清洗中（`laundry_done_at=NULL`）。
  Future<int> sendToLaundry(LaundryRef ref) async {
    final now = _clock();
    switch (ref.kind) {
      case LaundryKind.clothing:
        return (db.update(db.clothings)
              ..where((t) => t.id.equals(ref.id))
              ..where((t) => t.status.equalsValue(WearStatus.available))
              ..where((t) => t.deletedAt.isNull()))
            .write(ClothingsCompanion(
          status: const Value(WearStatus.laundry),
          laundryDoneAt: const Value<DateTime?>(null),
          dryDays: const Value<int?>(null),
          updatedAt: Value(now),
        ));
      case LaundryKind.shoe:
        return (db.update(db.shoes)
              ..where((t) => t.id.equals(ref.id))
              ..where((t) => t.status.equalsValue(WearStatus.available)))
            .write(ShoesCompanion(
          status: const Value(WearStatus.laundry),
          laundryDoneAt: const Value<DateTime?>(null),
          dryDays: const Value<int?>(null),
          updatedAt: Value(now),
        ));
    }
  }

  /// 一键「洗衣服」：所有清洗中的全部 → 晾晒中（`laundry_done_at=now`，
  /// 倒计时重置为默认 2 天）。已经在晾晒中的不动。
  Future<int> washAll() async {
    final now = _clock();
    return db.transaction(() async {
      final c = await (db.update(db.clothings)
            ..where((t) => t.status.equalsValue(WearStatus.laundry))
            ..where((t) => t.laundryDoneAt.isNull()))
          .write(ClothingsCompanion(
        laundryDoneAt: Value(now),
        dryDays: const Value<int?>(null),
        updatedAt: Value(now),
      ));
      final s = await (db.update(db.shoes)
            ..where((t) => t.status.equalsValue(WearStatus.laundry))
            ..where((t) => t.laundryDoneAt.isNull()))
          .write(ShoesCompanion(
        laundryDoneAt: Value(now),
        dryDays: const Value<int?>(null),
        updatedAt: Value(now),
      ));
      return c + s;
    });
  }

  /// 单件：清洗中 → 晾晒中（洗完时刻记为 now，默认 2 天）。
  ///
  /// 只接受已经在脏衣篓里的件；可穿的/归档的不会因此变成晾晒中。
  Future<int> markDrying(LaundryRef ref) async {
    final now = _clock();
    switch (ref.kind) {
      case LaundryKind.clothing:
        return (db.update(db.clothings)
              ..where((t) => t.id.equals(ref.id))
              ..where((t) => t.status.equalsValue(WearStatus.laundry)))
            .write(ClothingsCompanion(
          laundryDoneAt: Value(now),
          dryDays: const Value<int?>(null),
          updatedAt: Value(now),
        ));
      case LaundryKind.shoe:
        return (db.update(db.shoes)
              ..where((t) => t.id.equals(ref.id))
              ..where((t) => t.status.equalsValue(WearStatus.laundry)))
            .write(ShoesCompanion(
          laundryDoneAt: Value(now),
          dryDays: const Value<int?>(null),
          updatedAt: Value(now),
        ));
    }
  }

  /// 单件：晾晒中 → 清洗中（撤销「已洗完」；倒计时清空）。
  Future<int> markWashing(LaundryRef ref) async {
    final now = _clock();
    switch (ref.kind) {
      case LaundryKind.clothing:
        return (db.update(db.clothings)
              ..where((t) => t.id.equals(ref.id))
              ..where((t) => t.status.equalsValue(WearStatus.laundry)))
            .write(ClothingsCompanion(
          laundryDoneAt: const Value<DateTime?>(null),
          dryDays: const Value<int?>(null),
          updatedAt: Value(now),
        ));
      case LaundryKind.shoe:
        return (db.update(db.shoes)
              ..where((t) => t.id.equals(ref.id))
              ..where((t) => t.status.equalsValue(WearStatus.laundry)))
            .write(ShoesCompanion(
          laundryDoneAt: const Value<DateTime?>(null),
          dryDays: const Value<int?>(null),
          updatedAt: Value(now),
        ));
    }
  }

  /// 单件：直接标「已可穿」，放回衣柜/鞋柜（不再等倒计时）。
  Future<int> markAvailable(LaundryRef ref) async {
    final now = _clock();
    switch (ref.kind) {
      case LaundryKind.clothing:
        return (db.update(db.clothings)
              ..where((t) => t.id.equals(ref.id))
              ..where((t) => t.status.equalsValue(WearStatus.laundry)))
            .write(ClothingsCompanion(
          status: const Value(WearStatus.available),
          laundryDoneAt: const Value<DateTime?>(null),
          dryDays: const Value<int?>(null),
          updatedAt: Value(now),
        ));
      case LaundryKind.shoe:
        return (db.update(db.shoes)
              ..where((t) => t.id.equals(ref.id))
              ..where((t) => t.status.equalsValue(WearStatus.laundry)))
            .write(ShoesCompanion(
          status: const Value(WearStatus.available),
          laundryDoneAt: const Value<DateTime?>(null),
          dryDays: const Value<int?>(null),
          updatedAt: Value(now),
        ));
    }
  }

  /// 改单件晾干天数（1–7，超出自动夹紧）；只影响正在晾晒的件。
  Future<int> setDryDays(LaundryRef ref, int days) async {
    final normalized = effectiveDryDays(days);
    final now = _clock();
    switch (ref.kind) {
      case LaundryKind.clothing:
        return (db.update(db.clothings)
              ..where((t) => t.id.equals(ref.id))
              ..where((t) => t.status.equalsValue(WearStatus.laundry))
              ..where((t) => t.laundryDoneAt.isNotNull()))
            .write(ClothingsCompanion(
          dryDays: Value(normalized),
          updatedAt: Value(now),
        ));
      case LaundryKind.shoe:
        return (db.update(db.shoes)
              ..where((t) => t.id.equals(ref.id))
              ..where((t) => t.status.equalsValue(WearStatus.laundry))
              ..where((t) => t.laundryDoneAt.isNotNull()))
            .write(ShoesCompanion(
          dryDays: Value(normalized),
          updatedAt: Value(now),
        ));
    }
  }

  Future<int> addClothing(ClothingItem item) {
    final now = DateTime.now();
    return db.into(db.clothings).insert(ClothingsCompanion.insert(
          name: item.name,
          layerRole: item.role,
          sleeve: Value(item.sleeve),
          category: Value(item.category),
          color: Value(item.color),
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
        color: Value(item.color),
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
      color: row.color,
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
