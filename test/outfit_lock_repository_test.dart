import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/outfit_repository.dart';
import 'package:student_overview/data/repositories/wardrobe_repository.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/laundry.dart';
import 'package:student_overview/domain/models.dart';
import 'package:student_overview/domain/outfit_service.dart';
import 'package:student_overview/domain/outfit_view.dart';
import 'package:student_overview/domain/weather_digest.dart';

/// R17 W1/W4：锁定快照与手动方案的落库/恢复/失效边界。
void main() {
  late AppDatabase db;
  late OutfitRepository repo;
  late WardrobeRepository wardrobe;
  late DateTime now;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    now = DateTime(2026, 12, 21, 20);
    repo = OutfitRepository(db);
    wardrobe = WardrobeRepository(db, clock: () => now);
    for (final item in demoWardrobe) {
      await wardrobe.addClothing(item);
    }
    for (final shoe in demoShoes) {
      await wardrobe.addShoe(shoe);
    }
  });

  tearDown(() => db.close());

  Future<List<ClothingItem>> domainClothes() async =>
      (await wardrobe.rows()).map(clothingToDomain).toList();

  Future<List<ShoeItem>> domainShoes() async =>
      (await wardrobe.shoeRows()).map(shoeToDomain).toList();

  Future<OutfitRecommendation> recAt(double feels) async =>
      const OutfitService().recommend(
        digest: WeatherDigest(feels: feels, windScale: 3, precipProb: 20),
        wardrobe: await domainClothes(),
        shoes: await domainShoes(),
      )!;

  Future<OutfitView> viewAt(double feels) async =>
      OutfitView.fromRecommendation(await recAt(feels));

  Future<ClothingItem> itemNamed(String name) async =>
      (await domainClothes()).firstWhere((c) => c.name == name);

  Future<int> seedTodayRec({double feels = -10}) async =>
      repo.saveToday(rec: await recAt(feels), day: now, cityName: '大连');

  group('锁定快照', () {
    test('saveLock 后当天读回同一套；跨天返回 null', () async {
      final view = await viewAt(-10);
      await repo.saveLock(day: now, view: view);

      final lock = await repo.activeLock(now);
      expect(lock, isNotNull);
      expect(lock!.fitLabel, view.fitLabel);
      expect(lock.zoneLine, view.zoneLine);
      expect(lock.parts.map((p) => p.id), view.parts.map((p) => p.id));
      expect(lock.parts.map((p) => p.name), view.parts.map((p) => p.name));
      expect(lock.shoe!.name, view.shoe!.name);
      expect(
        lock.timeline.map((t) => t.label),
        view.timeline.map((t) => t.label),
      );
      expect(lock.warnings, view.warnings);
      expect(lock.feels, view.feels);
      expect(lock.isManual, view.isManual);

      expect(
        await repo.activeLock(DateTime(2026, 12, 22, 0, 1)),
        isNull,
        reason: '次日自动失效',
      );
      expect(
        await repo.activeLock(DateTime(2026, 12, 20, 23, 59)),
        isNull,
        reason: '不锁历史',
      );
    });

    test('同一天重锁覆盖旧快照；只保留最新一条，不累积历史', () async {
      final first = await viewAt(-10);
      final second = await viewAt(18);
      await repo.saveLock(day: now, view: first);
      await repo.saveLock(day: now, view: second);

      final locks = await db.select(db.outfitLocks).get();
      expect(locks, hasLength(1));
      final lock = await repo.activeLock(now);
      expect(lock!.fitLabel, second.fitLabel);
      expect(lock.parts.map((p) => p.id), second.parts.map((p) => p.id));
    });

    test('换日重锁只保留新一天，旧日期不再锁住', () async {
      final first = await viewAt(-10);
      final second = await viewAt(18);
      await repo.saveLock(day: now, view: first);
      final nextDay = DateTime(2026, 12, 22, 8);
      await repo.saveLock(day: nextDay, view: second);

      expect(await repo.activeLock(now), isNull);
      expect((await repo.activeLock(nextDay))!.fitLabel, second.fitLabel);
      expect(await db.select(db.outfitLocks).get(), hasLength(1));
    });

    test('clearLock 后当天不再锁定；损坏快照降级为未锁定不抛异常', () async {
      final view = await viewAt(-10);
      await repo.saveLock(day: now, view: view);
      await repo.clearLock(now);
      expect(await repo.activeLock(now), isNull);

      await db
          .into(db.outfitLocks)
          .insert(
            OutfitLocksCompanion.insert(
              briefDate: outfitDateKey(now),
              snapshotJson: '{not-json',
              createdAt: now,
            ),
          );
      expect(await repo.activeLock(now), isNull);
    });

    test('锁定只写 outfit_locks，不碰当天 outfits / 明细（不 saveToday）', () async {
      await seedTodayRec(feels: -10);
      final beforeOutfits = await db.select(db.outfits).get();
      final beforeItems = await db.select(db.outfitItems).get();
      final beforeShoes = await db.select(db.outfitShoes).get();

      final view = await viewAt(18);
      await repo.saveLock(day: now, view: view);

      final afterOutfits = await db.select(db.outfits).get();
      final afterItems = await db.select(db.outfitItems).get();
      final afterShoes = await db.select(db.outfitShoes).get();
      expect(afterOutfits.length, beforeOutfits.length);
      expect(afterOutfits.single.id, beforeOutfits.single.id);
      expect(afterOutfits.single.rNeed, beforeOutfits.single.rNeed);
      expect(afterOutfits.single.rWear, beforeOutfits.single.rWear);
      expect(
        afterItems.map((e) => e.nameSnapshot),
        beforeItems.map((e) => e.nameSnapshot),
      );
      expect(
        afterShoes.map((e) => e.nameSnapshot),
        beforeShoes.map((e) => e.nameSnapshot),
      );
    });
  });

  group('手动方案落库与恢复', () {
    test(
      'saveManualOutfit 写 is_manual=true 与明细；manualView 能还原部件/鞋/天气',
      () async {
        await seedTodayRec(feels: -10);
        final base = await viewAt(-10);
        final target = base.firstInSlot(OutfitPartSlot.upperOuter)!;
        await wardrobe.addClothing(
          const ClothingItem(
            id: 'x',
            name: '手选薄外套',
            role: LayerRole.outerLight,
            warmth: 5,
            category: 'coat',
            color: '#336699',
          ),
        );
        final custom = await itemNamed('手选薄外套');
        final next = base.replaceTarget(
          targetPartId: target.id,
          replacement: outfitPartFromClothing(
            custom,
            OutfitPartSlot.upperOuter,
          ),
        );
        await repo.saveManualOutfit(view: next, day: now, cityName: '大连');

        final log = await repo.today(outfitDateKey(now));
        expect(log!.isManual, isTrue);
        final row = await db.select(db.outfits).getSingle();
        expect(row.isManual, isTrue);
        expect(row.cityName, '大连');

        final restored = await repo.manualView(
          now,
          digest: const WeatherDigest(feels: -10, windScale: 3, precipProb: 20),
        );
        expect(restored, isNotNull);
        expect(restored!.isManual, isTrue);
        // R22：手动方案卡片不再固定「手动搭配」，改为冷热结论；按 -10℃ 这套
        // （薄长袖 c2 + 卫衣 c4 + 手选薄外套 + 加绒冬裤 c14）评估 = 上身偏薄 → 可能偏冷。
        expect(restored.fitLabel, '可能偏冷');
        expect(restored.rNeed, closeTo(0.62625, 1e-9));
        // 手选薄外套 windBlock=0（demo 薄外套是 0.35），所以比 c5 版略低。
        expect(restored.rWear, closeTo(0.497405625, 1e-9));
        expect(restored.manualHint, kManualOutfitHint);
        expect(restored.hasWeather, isTrue);
        expect(restored.windScale, 3);
        expect(restored.firstInSlot(OutfitPartSlot.upperOuter)!.name, '手选薄外套');
        expect(
          restored.firstInSlot(OutfitPartSlot.upperOuter)!.color,
          '#336699',
        );
        expect(restored.shoe!.name, base.shoe!.name);
        expect(await repo.hasWearableManual(now), isTrue);
      },
    );

    test('手动替换不改其它层；配件与鞋都能还原（含内置配件）', () async {
      await seedTodayRec(feels: -10);
      final base = await viewAt(-10);
      final target = base.firstInSlot(OutfitPartSlot.upperInner)!;
      final next = base.replaceTarget(
        targetPartId: target.id,
        replacement: outfitPartFromClothing(
          await itemNamed('卫衣'),
          OutfitPartSlot.upperInner,
        ),
      );
      await repo.saveManualOutfit(view: next, day: now);
      final restored = await repo.manualView(now);
      expect(restored, isNotNull);
      expect(restored!.parts.length, base.parts.length);
      expect(restored.firstInSlot(OutfitPartSlot.upperInner)!.name, '卫衣');
      expect(restored.parts.where((p) => p.id == 'acc-beanie'), isNotEmpty);
      expect(restored.shoe!.id, base.shoe!.id);
      expect(restored.hasWeather, isFalse, reason: '没有 digest 时隐藏天气行');
    });

    test('再次手动替换覆盖明细、不叠加行；手动方案不改 is_manual', () async {
      await seedTodayRec(feels: -10);
      final base = await viewAt(-10);
      final outer = base.firstInSlot(OutfitPartSlot.upperOuter)!;
      final first = base.replaceTarget(
        targetPartId: outer.id,
        replacement: outfitPartFromClothing(
          await itemNamed('薄外套'),
          OutfitPartSlot.upperOuter,
        ),
      );
      await repo.saveManualOutfit(view: first, day: now);
      final countAfterFirst = (await db.select(db.outfitItems).get()).length;

      final second = first.replaceTarget(
        targetPartId: first.firstInSlot(OutfitPartSlot.upperOuter)!.id,
        replacement: outfitPartFromClothing(
          await itemNamed('冲锋衣'),
          OutfitPartSlot.upperOuter,
        ),
      );
      await repo.saveManualOutfit(view: second, day: now);
      expect(await db.select(db.outfits).get(), hasLength(1));
      expect((await db.select(db.outfitItems).get()).length, countAfterFirst);
      expect(
        (await repo.manualView(now))!
            .firstInSlot(OutfitPartSlot.upperOuter)!
            .name,
        '冲锋衣',
      );
    });

    test('手动方案里有一件进了脏衣篓 → 手动方案失效，等推荐重算补位', () async {
      await seedTodayRec(feels: -10);
      final base = await viewAt(-10);
      final outer = base.firstInSlot(OutfitPartSlot.upperOuter)!;
      await repo.saveManualOutfit(
        view: base.replaceTarget(
          targetPartId: outer.id,
          replacement: outfitPartFromClothing(
            await itemNamed('薄外套'),
            OutfitPartSlot.upperOuter,
          ),
        ),
        day: now,
      );
      expect(await repo.manualView(now), isNotNull);

      final manual = (await repo.manualView(now))!;
      final wornOuter = manual.firstInSlot(OutfitPartSlot.upperOuter)!;
      final clothingId = int.parse(wornOuter.id.substring(1));
      final changed = await wardrobe.sendToLaundry(
        LaundryRef(
          kind: LaundryKind.clothing,
          id: clothingId,
          name: wornOuter.name,
        ),
      );
      expect(changed, 1);
      expect(await repo.manualView(now), isNull);
      expect(await repo.hasWearableManual(now), isFalse);
      expect(
        (await repo.today(outfitDateKey(now)))!.isManual,
        isTrue,
        reason: '失效后仍由推荐入口覆盖，不在这里偷偷改写',
      );
    });

    test('手动方案里的衣服被归档 → 手动方案失效；clearManual 落 is_manual=false', () async {
      await seedTodayRec(feels: -10);
      final base = await viewAt(-10);
      await repo.saveManualOutfit(view: base, day: now);
      final baseId = int.parse(
        base.firstInSlot(OutfitPartSlot.upperInner)!.id.substring(1),
      );
      await wardrobe.archiveClothing(baseId);
      expect(await repo.manualView(now), isNull);

      await repo.clearManual(now);
      final log = await repo.today(outfitDateKey(now));
      expect(log!.isManual, isFalse);
      expect(await repo.manualView(now), isNull);
    });

    test('手动替换保留已有点评；手动方案上反馈不破坏手动、只写校准', () async {
      await seedTodayRec(feels: -10);
      final log = await repo.today(outfitDateKey(now));
      await repo.recordFeedback(
        outfitId: log!.id,
        feedback: Feedback.slightlyCold,
        feelsC: -10,
      );

      final base = await viewAt(-10);
      final outer = base.firstInSlot(OutfitPartSlot.upperOuter)!;
      final manual = base.replaceTarget(
        targetPartId: outer.id,
        replacement: outfitPartFromClothing(
          await itemNamed('薄外套'),
          OutfitPartSlot.upperOuter,
        ),
      );
      await repo.saveManualOutfit(view: manual, day: now);

      final afterReplace = await repo.today(outfitDateKey(now));
      expect(afterReplace!.isManual, isTrue);
      expect(
        afterReplace.feedback,
        Feedback.slightlyCold,
        reason: '手动换件不应把已有反馈抹掉',
      );

      await repo.recordFeedback(
        outfitId: afterReplace.id,
        feedback: Feedback.slightlyHot,
        feelsC: -10,
      );
      final afterFeedback = await repo.today(outfitDateKey(now));
      expect(afterFeedback!.isManual, isTrue, reason: '反馈不应把手动标记冲掉');
      expect(afterFeedback.feedback, Feedback.slightlyHot);
      expect(
        (await repo.manualView(now))!
            .firstInSlot(OutfitPartSlot.upperOuter)!
            .name,
        '薄外套',
        reason: '反馈不应覆盖手动明细',
      );
    });

    test('「换一套」用 saveToday 覆盖手动：is_manual 回 false、明细更新', () async {
      await seedTodayRec(feels: -10);
      final base = await viewAt(-10);
      await repo.saveManualOutfit(view: base, day: now);
      expect((await repo.today(outfitDateKey(now)))!.isManual, isTrue);

      final other = await recAt(18);
      await repo.saveToday(rec: other, day: now, cityName: '大连');
      final log = await repo.today(outfitDateKey(now));
      expect(log!.isManual, isFalse);
      expect(await repo.manualView(now), isNull);
      final items = await db.select(db.outfitItems).get();
      expect(
        items.map((e) => e.nameSnapshot),
        containsAll(other.solution.garments.map((g) => g.name)),
      );
    });
  });
}
