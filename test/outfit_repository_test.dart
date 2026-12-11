import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/outfit_repository.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/outfit_service.dart';
import 'package:student_overview/domain/weather_digest.dart';

void main() {
  late AppDatabase db;
  late OutfitRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = OutfitRepository(db);
  });

  tearDown(() => db.close());

  OutfitRecommendation recAt(double feels, {double pop = 0}) {
    return const OutfitService().recommend(
      digest: WeatherDigest(feels: feels, windScale: 2, precipProb: pop),
      wardrobe: demoWardrobe,
      shoes: demoShoes,
    )!;
  }

  group('推荐落库', () {
    test('存进去能读回来，衣物明细和鞋都写了', () async {
      final rec = recAt(-5);
      final id = await repo.saveToday(rec: rec, day: DateTime(2026, 12, 9));

      final log = await repo.today('2026-12-09');
      expect(log, isNotNull);
      expect(log!.id, id);
      expect(log.rNeed, closeTo(rec.solution.rNeed, 0.0005));
      expect(log.rWear, closeTo(rec.solution.rWear, 0.0005));
      expect(log.feedback, isNull);

      final items = await db.select(db.outfitItems).get();
      expect(items, isNotEmpty);
      expect(
        items.map((e) => e.nameSnapshot),
        containsAll(rec.solution.garments.map((g) => g.name)),
      );

      final shoes = await db.select(db.outfitShoes).get();
      expect(shoes, hasLength(1));
      expect(shoes.first.nameSnapshot, rec.shoes.shoe!.name);
    });

    test('同一天重算只覆盖明细，不新增行', () async {
      final rec = recAt(-5);
      await repo.saveToday(rec: rec, day: DateTime(2026, 12, 9));
      final firstItems = await db.select(db.outfitItems).get();

      await repo.saveToday(rec: rec, day: DateTime(2026, 12, 9));
      final outfits = await db.select(db.outfits).get();
      expect(outfits, hasLength(1));

      final items = await db.select(db.outfitItems).get();
      expect(items.length, firstItems.length, reason: '重算不该叠加明细行');
    });

    test('换了一身衣服就丢掉旧反馈（否则校准会学错）', () async {
      final cold = recAt(-5);
      final id = await repo.saveToday(rec: cold, day: DateTime(2026, 12, 9));
      await repo.recordFeedback(
        outfitId: id,
        feedback: Feedback.slightlyCold,
        feelsC: -5,
      );
      expect((await repo.today('2026-12-09'))!.feedback, Feedback.slightlyCold);

      // 同一身衣服重算：反馈保留
      await repo.saveToday(rec: cold, day: DateTime(2026, 12, 9));
      expect((await repo.today('2026-12-09'))!.feedback, Feedback.slightlyCold);

      // 换了衣服：反馈清空
      await repo.saveToday(rec: recAt(8), day: DateTime(2026, 12, 9));
      expect((await repo.today('2026-12-09'))!.feedback, isNull);
    });
  });

  group('反馈校准', () {
    test('说冷把需求往上推，说热往下压，说正好回到中性', () async {
      expect(await repo.biasFor(5), 0);

      final id = await repo.saveToday(rec: recAt(5), day: DateTime(2026, 12, 9));
      await repo.recordFeedback(
        outfitId: id,
        feedback: Feedback.slightlyCold,
        feelsC: 5,
      );
      final colder = await repo.biasFor(5);
      expect(colder, greaterThan(0));

      await repo.recordFeedback(
        outfitId: id,
        feedback: Feedback.slightlyHot,
        feelsC: 5,
      );
      final hotter = await repo.biasFor(5);
      expect(hotter, lessThan(colder));

      // 连续两次有点热，再「正好」——偏置往回退，不越过 0 跑到负数另一头
      await repo.recordFeedback(
        outfitId: id,
        feedback: Feedback.slightlyHot,
        feelsC: 5,
      );
      await repo.recordFeedback(
        outfitId: id,
        feedback: Feedback.justRight,
        feelsC: 5,
      );
      final settled = await repo.biasFor(5);
      expect(settled, lessThan(0));
      expect(settled, greaterThan(-OutfitRepository.maxBias));
    });

    test('偏置封顶，别把一次抱怨变成一件羽绒', () async {
      final id = await repo.saveToday(rec: recAt(-20), day: DateTime(2026, 12, 9));
      for (var i = 0; i < 40; i++) {
        await repo.recordFeedback(
          outfitId: id,
          feedback: Feedback.veryCold,
          feelsC: -20,
        );
      }
      expect(await repo.biasFor(-20), OutfitRepository.maxBias);
    });

    test('温度分箱：冷/凉/暖互不干扰', () async {
      final id = await repo.saveToday(rec: recAt(-20), day: DateTime(2026, 12, 9));
      await repo.recordFeedback(
        outfitId: id,
        feedback: Feedback.slightlyCold,
        feelsC: -20,
      );

      expect(await repo.biasFor(-20), greaterThan(0));
      expect(await repo.biasFor(10), 0, reason: '0~15℃ 那一箱还没样本');
      expect(await repo.biasFor(20), 0, reason: '15℃ 以上那一箱还没样本');
    });

    test('没有落库记录时不写反馈（不抛异常）', () async {
      expect(await repo.today('2026-12-09'), isNull);
      expect(await repo.biasFor(5), 0);
    });
  });
}
