import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/wardrobe_repository.dart';
import 'package:student_overview/domain/laundry.dart';
import 'package:student_overview/domain/models.dart';

/// R16 W1/W3：脏衣篓状态机、按天结算与仓库 available 口径。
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

  Future<int> addCoat({String name = '冲锋衣'}) => repo.addClothing(
    ClothingItem(id: 'x', name: name, role: LayerRole.shell, warmth: 6),
  );

  Future<int> addShoe({String name = '运动鞋'}) =>
      repo.addShoe(ShoeItem(id: 'x', name: name));

  LaundryRef refOf(int id, {String name = '冲锋衣'}) =>
      LaundryRef(kind: LaundryKind.clothing, id: id, name: name);

  test(
    '放进脏衣篓 = 清洗中（doneAt/dryDays 置空）；available 不再含它，laundryItems 含衣与鞋',
    () async {
      final coat = await addCoat();
      final shoe = await addShoe();
      expect(await repo.rows(), hasLength(1));
      expect(await repo.shoeRows(), hasLength(1));

      expect(await repo.sendToLaundry(refOf(coat)), 1);
      expect(
        await repo.sendToLaundry(
          LaundryRef(kind: LaundryKind.shoe, id: shoe, name: '运动鞋'),
        ),
        1,
      );

      final coatRow = await (db.select(
        db.clothings,
      )..where((t) => t.id.equals(coat))).getSingle();
      final shoeRow = await (db.select(
        db.shoes,
      )..where((t) => t.id.equals(shoe))).getSingle();
      expect(coatRow.status, WearStatus.laundry);
      expect(coatRow.laundryDoneAt, isNull, reason: 'NULL = 清洗中');
      expect(coatRow.dryDays, isNull);
      expect(shoeRow.status, WearStatus.laundry);
      expect(shoeRow.laundryDoneAt, isNull);

      expect(await repo.rows(), isEmpty, reason: 'available 只含可穿');
      expect(await repo.shoeRows(), isEmpty);
      final items = await repo.laundryItems();
      expect(items, hasLength(2));
      expect(items.map((i) => i.name), containsAll(['冲锋衣', '运动鞋']));
      expect(items.every((i) => i.isCleaning), isTrue);
      expect(
        items.firstWhere((i) => i.kind == LaundryKind.clothing).layerRole,
        LayerRole.shell,
      );
      expect(
        items.firstWhere((i) => i.kind == LaundryKind.shoe).shoeCategory,
        ShoeCategory.sneaker,
      );
    },
  );

  test('「洗衣服」一次把清洗中全部 → 晾晒中（doneAt=now、默认 2 天）；已在晾晒的不动', () async {
    final a = await addCoat(name: 'A');
    final b = await addCoat(name: 'B');
    final s = await addShoe();
    await repo.sendToLaundry(refOf(a, name: 'A'));
    await repo.sendToLaundry(refOf(b, name: 'B'));
    await repo.sendToLaundry(
      LaundryRef(kind: LaundryKind.shoe, id: s, name: '运动鞋'),
    );

    expect(await repo.washAll(), 3);
    for (final row in await db.select(db.clothings).get()) {
      expect(row.status, WearStatus.laundry);
      expect(row.laundryDoneAt, now);
      expect(row.dryDays, isNull, reason: 'NULL 走默认 2 天');
    }
    final shoeRow = await db.select(db.shoes).getSingle();
    expect(shoeRow.laundryDoneAt, now);

    // 之后新放进一件，再点「洗衣服」只洗新件，之前晾晒中的保持原洗完时刻。
    now = DateTime(2026, 12, 22, 9);
    final c = await addCoat(name: 'C');
    await repo.sendToLaundry(refOf(c, name: 'C'));
    expect(await repo.washAll(), 1);
    final rows = await db.select(db.clothings).get();
    final first = rows.firstWhere((r) => r.id == a);
    final third = rows.firstWhere((r) => r.id == c);
    expect(first.laundryDoneAt, DateTime(2026, 12, 21, 20));
    expect(third.laundryDoneAt, DateTime(2026, 12, 22, 9));
    expect(await repo.washAll(), 0, reason: '没有清洗中的件时一键洗为空操作');
  });

  test('单独改状态：晾晒中 → 清洗中只影响该件；再单独洗完记新的洗完时刻', () async {
    final a = await addCoat(name: 'A');
    final b = await addCoat(name: 'B');
    final s = await addShoe();
    await repo.sendToLaundry(refOf(a, name: 'A'));
    await repo.sendToLaundry(refOf(b, name: 'B'));
    await repo.sendToLaundry(
      LaundryRef(kind: LaundryKind.shoe, id: s, name: '运动鞋'),
    );
    await repo.washAll();

    now = DateTime(2026, 12, 22, 10);
    expect(await repo.markWashing(refOf(a, name: 'A')), 1);
    final aRow = await (db.select(
      db.clothings,
    )..where((t) => t.id.equals(a))).getSingle();
    final bRow = await (db.select(
      db.clothings,
    )..where((t) => t.id.equals(b))).getSingle();
    expect(aRow.laundryDoneAt, isNull, reason: '改回清洗中');
    expect(aRow.dryDays, isNull);
    expect(bRow.laundryDoneAt, DateTime(2026, 12, 21, 20), reason: '另一件不受影响');
    expect(
      (await db.select(db.shoes).getSingle()).laundryDoneAt,
      DateTime(2026, 12, 21, 20),
    );

    now = DateTime(2026, 12, 22, 11);
    expect(await repo.markDrying(refOf(a, name: 'A')), 1);
    final redone = await (db.select(
      db.clothings,
    )..where((t) => t.id.equals(a))).getSingle();
    expect(redone.laundryDoneAt, now, reason: '单件洗完记录新的洗完时刻');
    expect(redone.dryDays, isNull);
  });

  test('改天数后到期日跟着变，只影响该件；到期日当天结算回可穿', () async {
    final a = await addCoat(name: 'A');
    final b = await addCoat(name: 'B');
    final s = await addShoe();
    await repo.sendToLaundry(refOf(a, name: 'A'));
    await repo.sendToLaundry(refOf(b, name: 'B'));
    await repo.sendToLaundry(
      LaundryRef(kind: LaundryKind.shoe, id: s, name: '运动鞋'),
    );
    await repo.washAll(); // 12-21 洗完

    expect(await repo.setDryDays(refOf(a, name: 'A'), 1), 1);
    expect(
      await repo.setDryDays(
        LaundryRef(kind: LaundryKind.shoe, id: s, name: '运动鞋'),
        3,
      ),
      1,
    );
    final aRow = await (db.select(
      db.clothings,
    )..where((t) => t.id.equals(a))).getSingle();
    final bRow = await (db.select(
      db.clothings,
    )..where((t) => t.id.equals(b))).getSingle();
    expect(aRow.dryDays, 1);
    expect(bRow.dryDays, isNull, reason: '另一件仍默认 2 天');

    // 12-22：A（+1 天）到期回可穿，B 仍剩 1 天，鞋（+3 天）还早。
    expect(await repo.settleLaundry(DateTime(2026, 12, 22)), 1);
    expect(await repo.rows(), hasLength(1));
    expect((await repo.rows()).single.id, a);
    expect(
      (await repo.laundryItems()).map((i) => i.name),
      containsAll(['B', '运动鞋']),
    );

    // 12-23：B（+2 天）到期。
    expect(await repo.settleLaundry(DateTime(2026, 12, 23)), 1);
    expect((await repo.rows()).map((c) => c.name), containsAll(['A', 'B']));

    // 12-24：鞋（+3 天 = 12-24 00:00）到期。
    expect(await repo.settleLaundry(DateTime(2026, 12, 24)), 1);
    expect(await repo.shoeRows(), hasLength(1));
    expect(await repo.laundryItems(), isEmpty);
  });

  test('按天结算：洗完日 +2 天当天 00:00 可穿；前一日 23:59 仍晾晒；清洗中永不结算', () async {
    final washed = await addCoat(name: '已洗');
    final cleaning = await addCoat(name: '待洗');
    await repo.sendToLaundry(refOf(washed, name: '已洗'));
    await repo.washAll(); // 12-21 20:00 洗完
    await repo.sendToLaundry(refOf(cleaning, name: '待洗')); // 之后才放进，仍是清洗中

    expect(await repo.settleLaundry(DateTime(2026, 12, 22, 23, 59)), 0);
    expect(await repo.rows(), isEmpty);

    expect(await repo.settleLaundry(DateTime(2026, 12, 23, 0, 0)), 1);
    final rows = await repo.rows();
    expect(rows.map((c) => c.name), ['已洗']);
    final stillLaundry = await repo.laundryItems();
    expect(stillLaundry.map((i) => i.name), ['待洗']);
    expect(
      stillLaundry.single.isCleaning,
      isTrue,
      reason: '清洗中（doneAt=NULL）不参与到期结算',
    );
  });

  test('直接标「已可穿」：放回衣柜/鞋柜，洗衣字段清空', () async {
    final a = await addCoat(name: 'A');
    final s = await addShoe();
    await repo.sendToLaundry(refOf(a, name: 'A'));
    await repo.sendToLaundry(
      LaundryRef(kind: LaundryKind.shoe, id: s, name: '运动鞋'),
    );
    await repo.washAll();
    await repo.setDryDays(refOf(a, name: 'A'), 5);

    expect(await repo.markAvailable(refOf(a, name: 'A')), 1);
    expect(
      await repo.markAvailable(
        LaundryRef(kind: LaundryKind.shoe, id: s, name: '运动鞋'),
      ),
      1,
    );
    expect(await repo.laundryItems(), isEmpty);
    expect((await repo.rows()).single.name, 'A');
    expect((await repo.shoeRows()).single.name, '运动鞋');
    final aRow = await (db.select(
      db.clothings,
    )..where((t) => t.id.equals(a))).getSingle();
    expect(aRow.status, WearStatus.available);
    expect(aRow.laundryDoneAt, isNull);
    expect(aRow.dryDays, isNull);
  });

  test('防误触：对可穿/归档件不生效；清洗中件不能直接改天数', () async {
    final a = await addCoat(name: 'A');
    final cleaning = await addCoat(name: '待洗');
    // 可穿件：markDrying / markWashing / markAvailable 都不应改变状态。
    expect(await repo.markDrying(refOf(a, name: 'A')), 0);
    expect(await repo.markWashing(refOf(a, name: 'A')), 0);
    expect(await repo.markAvailable(refOf(a, name: 'A')), 0);
    expect(await repo.setDryDays(refOf(a, name: 'A'), 1), 0);
    expect(await repo.rows(), hasLength(2));
    expect(await repo.laundryItems(), isEmpty);

    // 清洗中件：改天数无效果；重复放进不清空已有状态（已在脏衣篓则不改）。
    await repo.sendToLaundry(refOf(cleaning, name: '待洗'));
    expect(await repo.setDryDays(refOf(cleaning, name: '待洗'), 1), 0);
    expect(await repo.sendToLaundry(refOf(cleaning, name: '待洗')), 0);
    final row = await (db.select(
      db.clothings,
    )..where((t) => t.id.equals(cleaning))).getSingle();
    expect(row.status, WearStatus.laundry);
    expect(row.laundryDoneAt, isNull);
    expect(row.dryDays, isNull);

    // 归档后不再算可穿/脏衣篓。
    await repo.archiveClothing(a);
    expect(await repo.rows(), isEmpty);
    expect(await repo.sendToLaundry(refOf(a, name: 'A')), 0);
    expect(await repo.markAvailable(refOf(a, name: 'A')), 0);
  });
}
