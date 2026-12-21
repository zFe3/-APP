import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/wardrobe_repository.dart';
import 'package:student_overview/domain/laundry.dart';
import 'package:student_overview/domain/models.dart';
import 'package:student_overview/domain/outfit_service.dart';
import 'package:student_overview/domain/weather_digest.dart';

/// R16 W4：推荐/换一套只吃 available；清洗中、晾晒中都不出现，到期后可再出现。
void main() {
  late AppDatabase db;
  late DateTime now;
  late WardrobeRepository repo;
  late int outerId;
  late int shoeId;

  const service = OutfitService();
  const digest = WeatherDigest(feels: -10, windScale: 2, precipProb: 0);

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    now = DateTime(2026, 12, 21, 20);
    repo = WardrobeRepository(db, clock: () => now);

    await repo.addClothing(
      const ClothingItem(
        id: 'x',
        name: '保暖秋衣',
        role: LayerRole.base,
        warmth: 5,
        sleeve: Sleeve.long,
        category: 'top',
      ),
    );
    outerId = await repo.addClothing(
      const ClothingItem(
        id: 'x',
        name: '厚羽绒服',
        role: LayerRole.insulation,
        warmth: 10,
        windBlock: 0.3,
        category: 'coat',
      ),
    );
    await repo.addClothing(
      const ClothingItem(
        id: 'x',
        name: '厚裤子',
        role: LayerRole.bottom,
        warmth: 7,
        category: 'pants',
      ),
    );
    shoeId = await repo.addShoe(
      const ShoeItem(
        id: 'x',
        name: '运动鞋',
        category: ShoeCategory.running,
        warmth: 4,
        breathability: 4,
      ),
    );
  });

  tearDown(() => db.close());

  Future<List<ClothingItem>> availableClothing() async =>
      (await repo.rows()).map(clothingToDomain).toList();

  Future<List<ShoeItem>> availableShoes() async =>
      (await repo.shoeRows()).map(shoeToDomain).toList();

  test('外套进脏衣篓 → 可用列表/推荐/换一套都不出现；到期当天重新可出现', () async {
    final before = await availableClothing();
    final beforeRec = service.recommend(
      digest: digest,
      wardrobe: before,
      shoes: await availableShoes(),
    )!;
    expect(beforeRec.solution.garments.map((g) => g.id), contains('c$outerId'));

    await repo.sendToLaundry(
      LaundryRef(kind: LaundryKind.clothing, id: outerId, name: '厚羽绒服'),
    );
    final after = await availableClothing();
    expect(
      after.map((c) => c.id),
      isNot(contains('c$outerId')),
      reason: 'available 只含可穿，清洗中不进候选',
    );

    final noOuter = service.recommend(
      digest: digest,
      wardrobe: after,
      shoes: await availableShoes(),
    );
    expect(
      noOuter == null ||
          noOuter.solution.garments.every((g) => g.id != 'c$outerId'),
      isTrue,
      reason: '清洗中的外套不能出现在推荐里',
    );
    final deckNoOuter = service.recommendAll(
      digest: digest,
      wardrobe: after,
      shoes: await availableShoes(),
    );
    for (final rec in deckNoOuter) {
      expect(
        rec.solution.garments.every((g) => g.id != 'c$outerId'),
        isTrue,
        reason: '「换一套」同样只用可穿',
      );
    }

    // 洗完 → 晾晒中：12-22 23:59 仍不可穿，推荐里仍没有它。
    await repo.washAll();
    now = DateTime(2026, 12, 22, 23, 59);
    expect(
      (await availableClothing()).map((c) => c.id),
      isNot(contains('c$outerId')),
    );
    final stillDrying = service.recommend(
      digest: digest,
      wardrobe: await availableClothing(),
      shoes: await availableShoes(),
    );
    expect(
      stillDrying == null ||
          stillDrying.solution.garments.every((g) => g.id != 'c$outerId'),
      isTrue,
      reason: '晾晒中同样不进推荐',
    );

    // 12-23 00:00：洗完日 +2 天，到期自动回可穿，推荐重新可出现。
    now = DateTime(2026, 12, 23, 0, 0);
    final settled = await availableClothing();
    expect(settled.map((c) => c.id), contains('c$outerId'));
    final again = service.recommend(
      digest: digest,
      wardrobe: settled,
      shoes: await availableShoes(),
    )!;
    expect(
      again.solution.garments.map((g) => g.id),
      contains('c$outerId'),
      reason: '到期后外套重新进入推荐',
    );
    final deckAgain = service.recommendAll(
      digest: digest,
      wardrobe: settled,
      shoes: await availableShoes(),
    );
    expect(
      deckAgain.any((r) => r.solution.garments.any((g) => g.id == 'c$outerId')),
      isTrue,
    );
  });

  test('鞋进脏衣篓 → 鞋柜候选为空、推荐不选它；到期后可再被选中', () async {
    expect((await availableShoes()).map((s) => s.id), contains('s$shoeId'));
    final before = service.recommend(
      digest: digest,
      wardrobe: await availableClothing(),
      shoes: await availableShoes(),
    )!;
    expect(before.shoes.shoe?.id, 's$shoeId');

    await repo.sendToLaundry(
      LaundryRef(kind: LaundryKind.shoe, id: shoeId, name: '运动鞋'),
    );
    expect(await availableShoes(), isEmpty);
    final withoutShoe = service.recommend(
      digest: digest,
      wardrobe: await availableClothing(),
      shoes: await availableShoes(),
    )!;
    expect(withoutShoe.shoes.shoe, isNull, reason: '清洗中的鞋不能进推荐');

    await repo.washAll();
    now = DateTime(2026, 12, 23);
    expect((await availableShoes()).map((s) => s.id), contains('s$shoeId'));
    final after = service.recommend(
      digest: digest,
      wardrobe: await availableClothing(),
      shoes: await availableShoes(),
    )!;
    expect(after.shoes.shoe?.id, 's$shoeId', reason: '到期后鞋重新可选');
  });
}
