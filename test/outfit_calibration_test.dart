import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Feedback;
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/datasources/weather/hourly_point.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/outfit_repository.dart';
import 'package:student_overview/data/repositories/wardrobe_repository.dart';
import 'package:student_overview/data/repositories/weather_repository.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/outfit_service.dart';
import 'package:student_overview/domain/outfit_view.dart';
import 'package:student_overview/domain/weather_condition.dart';
import 'package:student_overview/domain/weather_digest.dart';
import 'package:student_overview/domain/weather_merger.dart';
import 'package:student_overview/features/home/home_page.dart';

/// 记录 `saveToday` / `recordFeedback` / `resetCalibration` 调用的测试替身：
/// 用来证明「正好」不落库/不重算，以及重置确实走了仓储清库入口。
class _CountingOutfitRepository extends OutfitRepository {
  _CountingOutfitRepository(super.db);

  int saveTodayCalls = 0;
  int recordFeedbackCalls = 0;
  int resetCalls = 0;

  @override
  Future<int> saveToday({
    required OutfitRecommendation rec,
    required DateTime day,
    String cityName = '',
    int? cityId,
    bool isManual = false,
  }) {
    saveTodayCalls++;
    return super.saveToday(
      rec: rec,
      day: day,
      cityName: cityName,
      cityId: cityId,
      isManual: isManual,
    );
  }

  @override
  Future<FeedbackCalibration?> recordFeedback({
    required int outfitId,
    required Feedback feedback,
    required double feelsC,
  }) {
    recordFeedbackCalls++;
    return super.recordFeedback(
      outfitId: outfitId,
      feedback: feedback,
      feelsC: feelsC,
    );
  }

  @override
  Future<void> resetCalibration() {
    resetCalls++;
    return super.resetCalibration();
  }
}

/// R26 W1：反馈校准数值化 + 「正好」不重算 + 重置校准。
///
/// 覆盖三层：
/// 1. 仓储：`recordFeedback` 返回本次实际生效的 `before/after/delta`；「正好」
///    不碰 `calibration_bins`；上限按实际值；`resetCalibration` 清空全表。
/// 2. Provider：`FeedbackVote.calibration/manual`；justRight 清提示但不落库、
///    不重算；冷/热带校准并 invalidate；reset 清库 + 清 state + invalidate。
/// 3. 首页反馈条：数值提示文案（自动/手动/上限）、正好无提示、手动套不重算、
///    重置按钮 + 确认框 + SnackBar、锁定态可重置且锁定不被破坏。
void main() {
  late AppDatabase db;
  late _CountingOutfitRepository repo;
  late DateTime now;
  late int weatherCalls;
  final containers = <ProviderContainer>[];

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    now = DateTime(2026, 12, 21, 20);
    weatherCalls = 0;
    repo = _CountingOutfitRepository(db);
    final wardrobe = WardrobeRepository(db, clock: () => now);
    for (final item in demoWardrobe) {
      await wardrobe.addClothing(item);
    }
    for (final shoe in demoShoes) {
      await wardrobe.addShoe(shoe);
    }
  });

  tearDown(() async {
    for (final c in containers) {
      c.dispose();
    }
    containers.clear();
    await db.close();
  });

  WeatherLoadResult fakeWeather() {
    final hours = [
      for (final h in [8, 12, 18])
        HourlyPoint(
          localTime: DateTime(2026, 12, 21, h),
          tempC: -8,
          feelsC: -10,
          humidityPct: 45,
          windScale: 3,
          windSpeedMs: 5,
          precipProbPct: 20,
        ),
    ];
    return WeatherLoadResult(
      status: WeatherLoadStatus.fresh,
      weather: MergedWeather(
        hours: hours,
        feelsUsed: -10,
        feelsRef: -10,
        feelsQw: -10,
        sourceDelta: 0,
        tempDelta: 0,
        confidence: Confidence.high,
        mode: WeatherSourceMode.singleOpenMeteo,
        notes: const [],
      ),
      age: Duration.zero,
    );
  }

  /// 仓储用例用的推荐：负体感（-5℃ / -20℃）落在冷箱（<0），20℃ 落在暖箱（≥15）。
  OutfitRecommendation recAt(double feels, {double pop = 0}) {
    return const OutfitService().recommend(
      digest: WeatherDigest(feels: feels, windScale: 2, precipProb: pop),
      wardrobe: demoWardrobe,
      shoes: demoShoes,
    )!;
  }

  /// 直接预置一个校准箱（绕过反馈，用于上限/重置夹具）。
  Future<void> seedBin({
    required double lo,
    required double hi,
    required double rBias,
    required int samples,
  }) async {
    await db
        .into(db.calibrationBins)
        .insert(
          CalibrationBinsCompanion.insert(
            tempLo: lo,
            tempHi: hi,
            updatedAt: now,
            level: const Value(CalibrationLevel.coarse),
            rBias: Value(rBias),
            samples: Value(samples),
          ),
        );
  }

  Future<List<CalibrationBin>> calibrationBins() =>
      db.select(db.calibrationBins).get();

  Future<Outfit> outfitRow() => db.select(db.outfits).getSingle();

  group('仓储：反馈校准返回实际变化', () {
    test('「正好」：只记 outfit 行（feedback/severity=0/feedbackAt），返回 null，不建箱、bias 仍 0', () async {
      final id = await repo.saveToday(rec: recAt(-5), day: now);

      final cal = await repo.recordFeedback(
        outfitId: id,
        feedback: Feedback.justRight,
        feelsC: -5,
      );

      expect(cal, isNull, reason: '正好不挪偏置，没有校准变化可报');
      final row = await (db.select(
        db.outfits,
      )..where((t) => t.id.equals(id))).getSingle();
      expect(row.feedback, Feedback.justRight);
      expect(row.feedbackSeverity, 0);
      expect(row.feedbackAt, isNotNull);
      expect(await calibrationBins(), isEmpty, reason: '不插入任何 bin');
      expect(await repo.biasFor(-5), 0);
      expect(await repo.biasFor(20), 0);
    });

    test('「正好」不动已有校准箱：rBias/samples/updatedAt 都不变、bias 不变', () async {
      final id = await repo.saveToday(rec: recAt(-5), day: now);
      await repo.recordFeedback(
        outfitId: id,
        feedback: Feedback.slightlyCold,
        feelsC: -5,
      );
      final binBefore = (await calibrationBins()).single;

      final cal = await repo.recordFeedback(
        outfitId: id,
        feedback: Feedback.justRight,
        feelsC: -5,
      );

      expect(cal, isNull);
      final binAfter = (await calibrationBins()).single;
      expect(binAfter.rBias, binBefore.rBias);
      expect(binAfter.samples, binBefore.samples);
      expect(binAfter.updatedAt, binBefore.updatedAt, reason: '不更新 bin 行');
      expect(await repo.biasFor(-5), binBefore.rBias);
      final row = await (db.select(
        db.outfits,
      )..where((t) => t.id.equals(id))).getSingle();
      expect(row.feedback, Feedback.justRight);
      expect(row.feedbackSeverity, 0);
      expect(row.feedbackAt, isNotNull);
    });

    test('有点冷：第一次 before=0/after=0.03/delta=0.03；第二次 before=0.03/after=0.06/delta=0.03', () async {
      final id = await repo.saveToday(rec: recAt(-5), day: now);

      final first = await repo.recordFeedback(
        outfitId: id,
        feedback: Feedback.slightlyCold,
        feelsC: -5,
      );
      expect(first, isNotNull);
      expect(first!.before, 0);
      expect(first.after, closeTo(0.03, 1e-12));
      expect(first.delta, closeTo(0.03, 1e-12));

      final second = await repo.recordFeedback(
        outfitId: id,
        feedback: Feedback.slightlyCold,
        feelsC: -5,
      );
      expect(second, isNotNull);
      expect(second!.before, closeTo(0.03, 1e-12));
      expect(second.after, closeTo(0.06, 1e-12));
      expect(second.delta, closeTo(0.03, 1e-12));

      final bin = (await calibrationBins()).single;
      expect(bin.tempLo, -40, reason: '-5℃ 落在冷箱（<0）');
      expect(bin.tempHi, 0);
      expect(bin.samples, 2);
      expect(bin.rBias, closeTo(0.06, 1e-12));
    });

    test('有点热：从 +0.06 回落到 +0.03（before=0.06/after=0.03/delta=-0.03）', () async {
      final id = await repo.saveToday(rec: recAt(-5), day: now);
      await repo.recordFeedback(
        outfitId: id,
        feedback: Feedback.slightlyCold,
        feelsC: -5,
      );
      await repo.recordFeedback(
        outfitId: id,
        feedback: Feedback.slightlyCold,
        feelsC: -5,
      );

      final hot = await repo.recordFeedback(
        outfitId: id,
        feedback: Feedback.slightlyHot,
        feelsC: -5,
      );

      expect(hot, isNotNull);
      expect(hot!.before, closeTo(0.06, 1e-12));
      expect(hot.after, closeTo(0.03, 1e-12));
      expect(hot.delta, closeTo(-0.03, 1e-12));
      final bin = (await calibrationBins()).single;
      expect(bin.rBias, closeTo(0.03, 1e-12));
      expect(bin.samples, 3);
    });

    test('上限按实际生效：0.42 → +0.03 到 +0.45；再到 +0.45 后 +0.00，且不超过 maxBias', () async {
      final id = await repo.saveToday(rec: recAt(-20), day: now);
      await seedBin(lo: -40, hi: 0, rBias: 0.42, samples: 5);

      final first = await repo.recordFeedback(
        outfitId: id,
        feedback: Feedback.slightlyCold,
        feelsC: -20,
      );
      expect(first, isNotNull);
      expect(first!.before, closeTo(0.42, 1e-12));
      // 0.42 + 0.03 的双精度结果略小于 0.45（0.449999…96），未触发 clamp，
      // 但实际增量仍是 +0.03、已到上限（文案按 after>=maxBias-1e-9 标注）。
      expect(first.after, closeTo(OutfitRepository.maxBias, 1e-9));
      expect(first.delta, closeTo(0.03, 1e-9));
      expect(first.after, lessThanOrEqualTo(OutfitRepository.maxBias));

      final second = await repo.recordFeedback(
        outfitId: id,
        feedback: Feedback.slightlyCold,
        feelsC: -20,
      );
      expect(second, isNotNull);
      expect(second!.before, closeTo(OutfitRepository.maxBias, 1e-9));
      expect(second.after, closeTo(OutfitRepository.maxBias, 1e-9));
      expect(second.delta, closeTo(0, 1e-9), reason: '到顶后实际生效增量为 0');
      expect(await repo.biasFor(-20), lessThanOrEqualTo(OutfitRepository.maxBias));
      expect(await repo.biasFor(-20), closeTo(OutfitRepository.maxBias, 1e-9));
      final bin = (await calibrationBins()).single;
      expect(bin.rBias, lessThanOrEqualTo(OutfitRepository.maxBias));
      expect(bin.samples, 7);
    });

    test('已在上限：±0.45 再反馈，before=after、delta 精确为 0', () async {
      final id = await repo.saveToday(rec: recAt(-20), day: now);
      await seedBin(
        lo: -40,
        hi: 0,
        rBias: OutfitRepository.maxBias,
        samples: 9,
      );
      await seedBin(
        lo: 15,
        hi: 40,
        rBias: -OutfitRepository.maxBias,
        samples: 3,
      );

      final coldAtMax = await repo.recordFeedback(
        outfitId: id,
        feedback: Feedback.slightlyCold,
        feelsC: -20,
      );
      expect(coldAtMax, isNotNull);
      expect(coldAtMax!.before, OutfitRepository.maxBias);
      expect(coldAtMax.after, OutfitRepository.maxBias);
      expect(coldAtMax.delta, 0.0);

      final hotAtMin = await repo.recordFeedback(
        outfitId: id,
        feedback: Feedback.slightlyHot,
        feelsC: 20,
      );
      expect(hotAtMin, isNotNull);
      expect(hotAtMin!.before, -OutfitRepository.maxBias);
      expect(hotAtMin.after, -OutfitRepository.maxBias);
      expect(hotAtMin.delta, 0.0);
      expect(await repo.biasFor(20), -OutfitRepository.maxBias);
    });

    test('resetCalibration：清空全部温度段（含样本数），之后反馈从 0 重新累积', () async {
      final id = await repo.saveToday(rec: recAt(-20), day: now);
      await repo.recordFeedback(
        outfitId: id,
        feedback: Feedback.slightlyCold,
        feelsC: -20,
      );
      await repo.recordFeedback(
        outfitId: id,
        feedback: Feedback.slightlyHot,
        feelsC: 20,
      );
      final before = await calibrationBins();
      expect(before, hasLength(2), reason: '冷 / 暖两个温度段各一箱');
      expect(before.map((b) => b.samples), everyElement(1));
      expect(await repo.biasFor(-20), closeTo(0.03, 1e-12));
      expect(await repo.biasFor(20), closeTo(-0.03, 1e-12));

      await repo.resetCalibration();

      expect(await calibrationBins(), isEmpty);
      expect(await repo.biasFor(-20), 0);
      expect(await repo.biasFor(20), 0);

      final again = await repo.recordFeedback(
        outfitId: id,
        feedback: Feedback.slightlyCold,
        feelsC: -20,
      );
      expect(again, isNotNull);
      expect(again!.before, 0, reason: '重置后从 0 开始');
      expect(again.after, closeTo(0.03, 1e-12));
      expect(again.delta, closeTo(0.03, 1e-12));
      final bin = (await calibrationBins()).single;
      expect(bin.samples, 1, reason: '样本数也被清零重计');
      expect(bin.tempLo, -40);
      expect(bin.tempHi, 0);
    });
  });

  group('Provider：反馈校准状态与重置', () {
    ProviderContainer makeContainer() {
      final c = ProviderContainer(
        overrides: [
          dbProvider.overrideWithValue(db),
          outfitRepositoryProvider.overrideWithValue(repo),
          laundryClockProvider.overrideWithValue(() => now),
          weatherProvider.overrideWith((ref) async {
            weatherCalls++;
            return fakeWeather();
          }),
        ],
      );
      containers.add(c);
      return c;
    }

    /// 把当前推荐的外层换成薄外套，落成一套可穿的手动方案。
    Future<(OutfitView, String)> saveManual(ProviderContainer c) async {
      final deck = await c.read(outfitDeckProvider.future);
      final base = OutfitView.fromRecommendation(deck.first);
      final outer = base.firstInSlot(OutfitPartSlot.upperOuter)!;
      final rows = await c.read(wardrobeRowsProvider.future);
      final replacement = clothingToDomain(
        rows.firstWhere(
          (r) => 'c${r.id}' != outer.id && r.layerRole == LayerRole.outerLight,
        ),
      );
      final manual = base.replaceTarget(
        targetPartId: outer.id,
        replacement: outfitPartFromClothing(
          replacement,
          OutfitPartSlot.upperOuter,
        ),
      );
      await c
          .read(outfitRepositoryProvider)
          .saveManualOutfit(view: manual, day: now);
      return (manual, replacement.name);
    }

    test('submit(有点冷)：state 带 +0.03 校准且 manual=false；写 bin；deck/today 失效重算', () async {
      final c = makeContainer();
      final deck = await c.read(outfitDeckProvider.future);
      final rec = deck.first;
      final deckFutureBefore = c.read(outfitDeckProvider.future);
      final todayFutureBefore = c.read(todayOutfitProvider.future);
      await todayFutureBefore;
      final weatherBefore = weatherCalls;

      await c
          .read(outfitFeedbackProvider.notifier)
          .submit(rec: rec, feedback: Feedback.slightlyCold);

      final vote = c.read(outfitFeedbackProvider);
      expect(vote, isNotNull);
      expect(vote!.feedback, Feedback.slightlyCold);
      expect(vote.manual, isFalse);
      expect(vote.key, outfitVoteKey(rec));
      expect(vote.calibration, isNotNull);
      expect(vote.calibration!.before, 0);
      expect(vote.calibration!.after, closeTo(0.03, 1e-12));
      expect(vote.calibration!.delta, closeTo(0.03, 1e-12));

      final bins = await calibrationBins();
      expect(bins, hasLength(1));
      expect(bins.single.tempLo, -40);
      expect(bins.single.tempHi, 0);
      expect(bins.single.rBias, closeTo(0.03, 1e-12));
      expect(bins.single.samples, 1);
      expect(await c.read(outfitRepositoryProvider).biasFor(-10), closeTo(0.03, 1e-12));

      final row = await db.select(db.outfits).getSingle();
      expect(row.feedback, Feedback.slightlyCold);
      expect(row.feedbackSeverity, 1);
      expect(row.feedbackAt, isNotNull);

      expect(
        identical(deckFutureBefore, c.read(outfitDeckProvider.future)),
        isFalse,
        reason: 'deck 被 invalidate 后按新偏置重算',
      );
      expect(
        identical(todayFutureBefore, c.read(todayOutfitProvider.future)),
        isFalse,
        reason: 'today 被 invalidate 后重读',
      );
      final deckAfter = await c.read(outfitDeckProvider.future);
      expect(deckAfter, isNotEmpty);
      await c.read(todayOutfitProvider.future);
      expect(
        weatherCalls,
        weatherBefore,
        reason: 'deck 重算会再读 weatherProvider，但它非 autoDispose，缓存命中不重拉天气',
      );
    });

    test('submit(正好)：干净状态只留档 feedback，不写 bin、不重算 deck/today、不重建明细', () async {
      final c = makeContainer();
      final rec = (await c.read(outfitDeckProvider.future)).first;
      final rowBefore = await outfitRow();
      final itemsBefore = await db.select(db.outfitItems).get();
      final deckFuture = c.read(outfitDeckProvider.future);
      final todayFuture = c.read(todayOutfitProvider.future);
      await todayFuture;
      final weatherBefore = weatherCalls;
      final savesBefore = repo.saveTodayCalls;
      final feedbackCallsBefore = repo.recordFeedbackCalls;

      await c
          .read(outfitFeedbackProvider.notifier)
          .submit(rec: rec, feedback: Feedback.justRight);

      expect(c.read(outfitFeedbackProvider), isNull);
      expect(await calibrationBins(), isEmpty);
      expect(await c.read(outfitRepositoryProvider).biasFor(-10), 0);
      expect(
        repo.saveTodayCalls,
        savesBefore,
        reason: '「正好」不 saveToday（不落推荐、不重建明细）',
      );
      expect(
        repo.recordFeedbackCalls,
        feedbackCallsBefore + 1,
        reason: '「正好」仍把当天 outfit 行记为 justRight',
      );

      final row = await outfitRow();
      expect(row.id, rowBefore.id);
      expect(row.feedback, Feedback.justRight);
      expect(row.feedbackSeverity, 0);
      expect(row.feedbackAt, isNotNull);
      expect(row.rNeed, rowBefore.rNeed, reason: '不重算/不换套');
      expect(row.rWear, rowBefore.rWear);
      final itemsAfter = await db.select(db.outfitItems).get();
      expect(
        itemsAfter.map((e) => e.nameSnapshot),
        itemsBefore.map((e) => e.nameSnapshot),
        reason: '未走 saveToday：明细内容不变',
      );

      expect(
        identical(deckFuture, c.read(outfitDeckProvider.future)),
        isTrue,
        reason: '不 invalidate deck',
      );
      expect(
        identical(todayFuture, c.read(todayOutfitProvider.future)),
        isTrue,
        reason: '不 invalidate today',
      );
      expect(weatherCalls, weatherBefore);
    });

    test('submit(正好)：已有冷提示与 +0.03 偏置时清提示，但 bin/bias 不变、不重算', () async {
      final c = makeContainer();
      final rec = (await c.read(outfitDeckProvider.future)).first;
      await c
          .read(outfitFeedbackProvider.notifier)
          .submit(rec: rec, feedback: Feedback.slightlyCold);
      expect(c.read(outfitFeedbackProvider), isNotNull);
      final deckFuture = c.read(outfitDeckProvider.future);
      await deckFuture;
      final todayFuture = c.read(todayOutfitProvider.future);
      await todayFuture;
      final binsBefore = await calibrationBins();
      final rowBefore = await outfitRow();
      final weatherBefore = weatherCalls;
      final recNow = (await c.read(outfitDeckProvider.future)).first;
      final savesBefore = repo.saveTodayCalls;
      final feedbackCallsBefore = repo.recordFeedbackCalls;

      await c
          .read(outfitFeedbackProvider.notifier)
          .submit(rec: recNow, feedback: Feedback.justRight);

      expect(c.read(outfitFeedbackProvider), isNull, reason: '正好清掉旧提示');
      final binsAfter = await calibrationBins();
      expect(binsAfter, hasLength(1));
      expect(binsAfter.single.rBias, binsBefore.single.rBias);
      expect(binsAfter.single.samples, binsBefore.single.samples);
      expect(await c.read(outfitRepositoryProvider).biasFor(-10), closeTo(0.03, 1e-12));
      expect(repo.saveTodayCalls, savesBefore, reason: '「正好」不 saveToday');
      expect(repo.recordFeedbackCalls, feedbackCallsBefore + 1);

      final row = await outfitRow();
      expect(row.id, rowBefore.id);
      expect(row.feedback, Feedback.justRight);
      expect(row.feedbackSeverity, 0);
      expect(row.feedbackAt, isNotNull);
      expect(row.rNeed, rowBefore.rNeed);
      expect(row.rWear, rowBefore.rWear);

      expect(identical(deckFuture, c.read(outfitDeckProvider.future)), isTrue);
      expect(identical(todayFuture, c.read(todayOutfitProvider.future)), isTrue);
      expect(weatherCalls, weatherBefore);
    });

    test('submitManual(有点冷)：state 带 +0.03 且 manual=true；写 bin；保留手动明细与 is_manual', () async {
      final c = makeContainer();
      final (manual, replacementName) = await saveManual(c);
      final itemsBefore = await db.select(db.outfitItems).get();
      final manualFutureBefore = c.read(manualOutfitProvider.future);
      await manualFutureBefore;
      final savesBefore = repo.saveTodayCalls;

      await c
          .read(outfitFeedbackProvider.notifier)
          .submitManual(view: manual, feedback: Feedback.slightlyCold);

      final vote = c.read(outfitFeedbackProvider);
      expect(vote, isNotNull);
      expect(vote!.feedback, Feedback.slightlyCold);
      expect(vote.manual, isTrue);
      expect(vote.key, outfitViewVoteKey(manual));
      expect(vote.calibration, isNotNull);
      expect(vote.calibration!.before, 0);
      expect(vote.calibration!.after, closeTo(0.03, 1e-12));
      expect(vote.calibration!.delta, closeTo(0.03, 1e-12));

      final bins = await calibrationBins();
      expect(bins, hasLength(1));
      expect(bins.single.tempLo, -40);
      expect(bins.single.tempHi, 0);
      expect(bins.single.rBias, closeTo(0.03, 1e-12));
      expect(bins.single.samples, 1);

      expect(
        repo.saveTodayCalls,
        savesBefore,
        reason: '手动反馈不 saveToday（不重算/不覆盖手动方案）',
      );
      final row = await outfitRow();
      expect(row.isManual, isTrue, reason: '反馈不冲掉手动标记');
      expect(row.feedback, Feedback.slightlyCold);
      expect(row.feedbackSeverity, 1);
      final itemsAfter = await db.select(db.outfitItems).get();
      expect(
        itemsAfter.map((e) => e.nameSnapshot),
        itemsBefore.map((e) => e.nameSnapshot),
        reason: '手动明细不重建/不被推荐覆盖',
      );
      expect(itemsAfter.map((e) => e.nameSnapshot), contains(replacementName));

      final manualFutureAfter = c.read(manualOutfitProvider.future);
      expect(
        identical(manualFutureBefore, manualFutureAfter),
        isFalse,
        reason: '手动视图按新偏置重算',
      );
      final restored = await manualFutureAfter;
      expect(restored, isNotNull);
      expect(restored!.isManual, isTrue);
      expect(
        restored.firstInSlot(OutfitPartSlot.upperOuter)!.name,
        replacementName,
      );
      expect(
        await c.read(outfitRepositoryProvider).biasFor(restored.feels),
        closeTo(0.03, 1e-12),
      );
    });

    test('submitManual(正好)：清提示、不动 bin/bias/手动明细，不重算手动视图', () async {
      final c = makeContainer();
      final (manual, _) = await saveManual(c);
      await c
          .read(outfitFeedbackProvider.notifier)
          .submitManual(view: manual, feedback: Feedback.slightlyCold);
      final manualFuture = c.read(manualOutfitProvider.future);
      await manualFuture;
      final binsBefore = await calibrationBins();
      final itemsBefore = await db.select(db.outfitItems).get();
      final savesBefore = repo.saveTodayCalls;

      await c
          .read(outfitFeedbackProvider.notifier)
          .submitManual(view: manual, feedback: Feedback.justRight);

      expect(c.read(outfitFeedbackProvider), isNull);
      final binsAfter = await calibrationBins();
      expect(binsAfter, hasLength(1));
      expect(binsAfter.single.rBias, binsBefore.single.rBias);
      expect(binsAfter.single.samples, binsBefore.single.samples);
      expect(await c.read(outfitRepositoryProvider).biasFor(-10), closeTo(0.03, 1e-12));
      final itemsAfter = await db.select(db.outfitItems).get();
      expect(
        itemsAfter.map((e) => e.nameSnapshot),
        itemsBefore.map((e) => e.nameSnapshot),
      );
      expect(repo.saveTodayCalls, savesBefore, reason: '「正好」不 saveToday');
      final row = await outfitRow();
      expect(row.isManual, isTrue);
      expect(row.feedback, Feedback.justRight);
      expect(row.feedbackSeverity, 0);
      expect(row.feedbackAt, isNotNull);
      expect(
        identical(manualFuture, c.read(manualOutfitProvider.future)),
        isTrue,
        reason: '正好不 invalidate 手动视图',
      );
    });

    test('resetCalibration：清空全部 bin、state 清空、bias 归 0，deck/手动视图/today 失效重算', () async {
      final c = makeContainer();
      final (manual, replacementName) = await saveManual(c);
      await c.read(manualOutfitProvider.future);
      await c
          .read(outfitFeedbackProvider.notifier)
          .submitManual(view: manual, feedback: Feedback.slightlyCold);
      expect(c.read(outfitFeedbackProvider), isNotNull);
      await c.read(manualOutfitProvider.future);
      // 另一个温度段：直接给当天这行补一条热反馈，制造第二箱（不动 deck/手动明细）。
      final row = await db.select(db.outfits).getSingle();
      await c.read(outfitRepositoryProvider).recordFeedback(
        outfitId: row.id,
        feedback: Feedback.slightlyHot,
        feelsC: 20,
      );
      expect(await calibrationBins(), hasLength(2));

      final deckFuture = c.read(outfitDeckProvider.future);
      await deckFuture;
      final manualFuture = c.read(manualOutfitProvider.future);
      await manualFuture;
      final todayFuture = c.read(todayOutfitProvider.future);
      await todayFuture;
      final weatherBefore = weatherCalls;
      final savesBefore = repo.saveTodayCalls;
      final resetCallsBefore = repo.resetCalls;

      await c.read(outfitFeedbackProvider.notifier).resetCalibration();

      expect(c.read(outfitFeedbackProvider), isNull, reason: '重置清掉旧提示');
      expect(repo.resetCalls, resetCallsBefore + 1, reason: '走仓储清库入口');
      expect(await calibrationBins(), isEmpty);
      final r = c.read(outfitRepositoryProvider);
      expect(await r.biasFor(-10), 0);
      expect(await r.biasFor(20), 0);
      expect(
        repo.saveTodayCalls,
        savesBefore,
        reason: '有手动方案时 deck 重算不覆盖手动行（不 saveToday）',
      );

      final deckAfterFuture = c.read(outfitDeckProvider.future);
      expect(
        identical(deckFuture, deckAfterFuture),
        isFalse,
        reason: 'deck 失效后按 bias=0 重算',
      );
      final deckAfter = await deckAfterFuture;
      expect(deckAfter, isNotEmpty);

      final manualAfterFuture = c.read(manualOutfitProvider.future);
      expect(
        identical(manualFuture, manualAfterFuture),
        isFalse,
        reason: '手动视图 provider 失效',
      );
      final manualAfter = await manualAfterFuture;
      expect(manualAfter, isNotNull);
      expect(
        manualAfter!.firstInSlot(OutfitPartSlot.upperOuter)!.name,
        replacementName,
        reason: '重置只清校准，不覆盖手动方案',
      );

      expect(
        identical(todayFuture, c.read(todayOutfitProvider.future)),
        isFalse,
        reason: 'today 失效重读',
      );
      await c.read(todayOutfitProvider.future);
      expect(
        weatherCalls,
        weatherBefore,
        reason: '重算 deck 会再读 weatherProvider，但它非 autoDispose，缓存命中不重拉天气',
      );
    });
  });

  group('首页反馈条：数值文案 / 正好 / 手动 / 重置 / 锁定', () {
    ProviderContainer containerOf(WidgetTester tester) =>
        ProviderScope.containerOf(tester.element(find.byType(HomePage)));

    Future<void> pumpHome(WidgetTester tester) async {
      // 天气卡在 Ahem 测试字体下 420 宽会溢出（真实字体不会）；用宽一点测穿搭交互。
      tester.view.physicalSize = const Size(600, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            dbProvider.overrideWithValue(db),
            outfitRepositoryProvider.overrideWithValue(repo),
            laundryClockProvider.overrideWithValue(() => now),
            weatherProvider.overrideWith((ref) async {
              weatherCalls++;
              return fakeWeather();
            }),
          ],
          child: const MaterialApp(home: HomePage()),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<OutfitRecommendation> currentRec(WidgetTester tester) async {
      final deck = await containerOf(tester).read(outfitDeckProvider.future);
      expect(deck, isNotEmpty, reason: '未锁定/未手动时应能出推荐');
      return deck.first;
    }

    String resultText(WidgetTester tester) => tester
        .widget<Text>(find.byKey(const Key('outfit-feedback-result')))
        .data!;

    Future<void> dismissSnack(WidgetTester tester) async {
      if (find.byType(SnackBar).evaluate().isNotEmpty) {
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
      }
    }

    /// 从当前推荐造一套手动方案（外层换薄外套）并切到手动卡。
    Future<(OutfitView, String)> seedManual(WidgetTester tester) async {
      final c = containerOf(tester);
      final deck = await c.read(outfitDeckProvider.future);
      final base = OutfitView.fromRecommendation(deck.first);
      final outer = base.firstInSlot(OutfitPartSlot.upperOuter)!;
      final rows = await c.read(wardrobeRowsProvider.future);
      final replacement = clothingToDomain(
        rows.firstWhere(
          (r) => 'c${r.id}' != outer.id && r.layerRole == LayerRole.outerLight,
        ),
      );
      final manual = base.replaceTarget(
        targetPartId: outer.id,
        replacement: outfitPartFromClothing(
          replacement,
          OutfitPartSlot.upperOuter,
        ),
      );
      await c
          .read(outfitRepositoryProvider)
          .saveManualOutfit(view: manual, day: now);
      c.invalidate(manualOutfitProvider);
      await tester.pumpAndSettle();
      return (manual, replacement.name);
    }

    /// 用与 deck 相同的输入独立算一遍「给定 rBias」的推荐首套签名。
    Future<String> expectedSignatureForBias(
      WidgetTester tester,
      double bias,
    ) async {
      final c = containerOf(tester);
      final rows = await c.read(wardrobeRowsProvider.future);
      final shoes = await c.read(shoeRowsProvider.future);
      final result = await c.read(weatherProvider.future);
      final digest = WeatherDigest.from(result!.weather!);
      final deck = const OutfitService().recommendAll(
        digest: digest,
        wardrobe: rows.map(clothingToDomain).toList(),
        shoes: shoes.map(shoeToDomain).toList(),
        activity: Activity.lesson,
        rBias: bias,
        weatherNow: weatherNowOf(result.weather!.hours, now),
      );
      return deck.first.solution.garmentSignature;
    }

    testWidgets('有点冷：提示条带本次 +0.03 / 累计 +0.03；再点累计 +0.06，bin/bias 同步；换套后提示仍在', (
      tester,
    ) async {
      await pumpHome(tester);
      expect(find.byKey(const Key('outfit-feedback-result')), findsNothing);
      expect(await calibrationBins(), isEmpty);
      final rec0 = await currentRec(tester);

      await tester.tap(find.byKey(const Key('outfit-feedback-slightlyCold')));
      await tester.pumpAndSettle();

      expect(
        resultText(tester),
        '已记下：有点冷 · 需求偏置 +0.03 clo（本温度段累计 +0.03 clo），已按新偏置重算',
      );
      expect(find.textContaining('需求偏置 +0.03 clo'), findsOneWidget);
      expect(find.textContaining('本温度段累计 +0.03 clo'), findsOneWidget);
      var bin = (await calibrationBins()).single;
      expect(bin.tempLo, -40);
      expect(bin.tempHi, 0);
      expect(bin.rBias, closeTo(0.03, 1e-12));
      expect(bin.samples, 1);
      expect(await repo.biasFor(-10), closeTo(0.03, 1e-12));
      final vote1 = containerOf(tester).read(outfitFeedbackProvider);
      expect(vote1, isNotNull);
      expect(vote1!.calibration, isNotNull);
      expect(vote1.calibration!.delta, closeTo(0.03, 1e-12));

      // 重算后（-10℃ 夹具会换套 → 旧 key 失效）提示条仍在：靠校准结果继续显示。
      final rec1 = await currentRec(tester);
      expect(
        outfitVoteKey(rec1),
        isNot(outfitVoteKey(rec0)),
        reason: '点「有点冷」后按新偏置重算会换套，旧 key 失效',
      );
      expect(
        find.byKey(const Key('outfit-feedback-result')),
        findsOneWidget,
        reason: '换套后仍显示当前模式最新校准提示',
      );

      // 再点一次（作用于重算后当前这套）：累计 +0.06。
      await tester.tap(find.byKey(const Key('outfit-feedback-slightlyCold')));
      await tester.pumpAndSettle();
      expect(
        resultText(tester),
        '已记下：有点冷 · 需求偏置 +0.03 clo（本温度段累计 +0.06 clo），已按新偏置重算',
      );
      expect(find.textContaining('本温度段累计 +0.06 clo'), findsOneWidget);
      bin = (await calibrationBins()).single;
      expect(bin.rBias, closeTo(0.06, 1e-12));
      expect(bin.samples, 2);
      expect(await repo.biasFor(-10), closeTo(0.06, 1e-12));
      final vote2 = containerOf(tester).read(outfitFeedbackProvider);
      expect(vote2!.calibration!.after, closeTo(0.06, 1e-12));
      expect(find.byKey(const Key('outfit-feedback-result')), findsOneWidget);
      expect(await currentRec(tester), isNotNull);
    });

    testWidgets('正好（干净状态）：无「已记下」、bins 仍空、不换套不重算；chips 仍 ActionChip 可点且顺序不变', (
      tester,
    ) async {
      await pumpHome(tester);
      final recBefore = await currentRec(tester);
      final rowBefore = await outfitRow();
      final itemsBefore = await db.select(db.outfitItems).get();
      final deckFuture = containerOf(tester).read(outfitDeckProvider.future);
      final todayFuture = containerOf(tester).read(todayOutfitProvider.future);
      await todayFuture;
      final weatherBefore = weatherCalls;
      final savesBefore = repo.saveTodayCalls;

      // chip 契约：仍是 ActionChip、可点、文案/顺序不变。
      for (final (key, label) in const [
        ('outfit-feedback-slightlyCold', '有点冷'),
        ('outfit-feedback-justRight', '正好'),
        ('outfit-feedback-slightlyHot', '有点热'),
      ]) {
        final chip = tester.widget<ActionChip>(find.byKey(Key(key)));
        expect(chip.onPressed, isNotNull);
        expect(
          find.descendant(of: find.byKey(Key(key)), matching: find.text(label)),
          findsOneWidget,
        );
      }
      final coldX = tester
          .getCenter(find.byKey(const Key('outfit-feedback-slightlyCold')))
          .dx;
      final rightX = tester
          .getCenter(find.byKey(const Key('outfit-feedback-justRight')))
          .dx;
      final hotX = tester
          .getCenter(find.byKey(const Key('outfit-feedback-slightlyHot')))
          .dx;
      expect(coldX, lessThan(rightX));
      expect(rightX, lessThan(hotX));

      await tester.tap(find.byKey(const Key('outfit-feedback-justRight')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('outfit-feedback-result')), findsNothing);
      expect(find.textContaining('已记下'), findsNothing);
      expect(await calibrationBins(), isEmpty);
      expect(await repo.biasFor(-10), 0);
      expect(containerOf(tester).read(outfitFeedbackProvider), isNull);

      final recAfter = await currentRec(tester);
      expect(recAfter.solution.garmentSignature, recBefore.solution.garmentSignature);
      final itemsAfter = await db.select(db.outfitItems).get();
      expect(
        itemsAfter.map((e) => e.nameSnapshot),
        itemsBefore.map((e) => e.nameSnapshot),
        reason: '「正好」不 saveToday，明细内容不变',
      );
      expect(
        repo.saveTodayCalls,
        savesBefore,
        reason: '「正好」不 saveToday（不落推荐、不重建明细）',
      );
      final row = await outfitRow();
      expect(row.id, rowBefore.id);
      expect(row.feedback, Feedback.justRight);
      expect(row.feedbackSeverity, 0);
      expect(row.feedbackAt, isNotNull);
      expect(row.rNeed, rowBefore.rNeed);
      expect(row.rWear, rowBefore.rWear);
      expect(
        identical(deckFuture, containerOf(tester).read(outfitDeckProvider.future)),
        isTrue,
        reason: '不重算 deck（不换套）',
      );
      expect(
        identical(todayFuture, containerOf(tester).read(todayOutfitProvider.future)),
        isTrue,
        reason: '不重算 today',
      );
      expect(weatherCalls, weatherBefore);
    });

    testWidgets('先有点冷再点正好：冷提示条消失、穿搭/明细不变、bins/bias 不变、log=justRight', (
      tester,
    ) async {
      await pumpHome(tester);
      await tester.tap(find.byKey(const Key('outfit-feedback-slightlyCold')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('outfit-feedback-result')), findsOneWidget);

      final binsBefore = await calibrationBins();
      final itemsBefore = await db.select(db.outfitItems).get();
      final recBefore = await currentRec(tester);
      final rowBefore = await outfitRow();
      final deckFuture = containerOf(tester).read(outfitDeckProvider.future);
      final weatherBefore = weatherCalls;
      final savesBefore = repo.saveTodayCalls;

      await tester.tap(find.byKey(const Key('outfit-feedback-justRight')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('outfit-feedback-result')),
        findsNothing,
        reason: '旧冷提示条被清掉',
      );
      expect(find.textContaining('已记下'), findsNothing);
      expect(containerOf(tester).read(outfitFeedbackProvider), isNull);

      final binsAfter = await calibrationBins();
      expect(binsAfter, hasLength(1));
      expect(binsAfter.single.rBias, binsBefore.single.rBias);
      expect(binsAfter.single.samples, binsBefore.single.samples);
      expect(await repo.biasFor(-10), closeTo(0.03, 1e-12));

      final recAfter = await currentRec(tester);
      expect(recAfter.solution.garmentSignature, recBefore.solution.garmentSignature);
      final itemsAfter = await db.select(db.outfitItems).get();
      expect(
        itemsAfter.map((e) => e.nameSnapshot),
        itemsBefore.map((e) => e.nameSnapshot),
        reason: '不 saveToday：穿搭明细不变',
      );
      expect(
        repo.saveTodayCalls,
        savesBefore,
        reason: '「正好」不 saveToday、不重算',
      );
      final row = await outfitRow();
      expect(row.id, rowBefore.id);
      expect(row.feedback, Feedback.justRight);
      expect(row.feedbackSeverity, 0);
      expect(row.feedbackAt, isNotNull);
      expect(row.rNeed, rowBefore.rNeed);
      expect(row.rWear, rowBefore.rWear);
      expect(
        identical(deckFuture, containerOf(tester).read(outfitDeckProvider.future)),
        isTrue,
        reason: '不重算 deck',
      );
      expect(weatherCalls, weatherBefore);
    });

    testWidgets('手动套有点冷：文案含本次/累计、不改当前手动搭配、会用于之后推荐校准；手动件/is_manual 不变；正好无提示', (
      tester,
    ) async {
      await pumpHome(tester);
      final (_, replacementName) = await seedManual(tester);
      expect(find.byKey(const Key('outfit-manual-hint')), findsOneWidget);
      expect(find.text(replacementName), findsOneWidget);
      final rowBefore = await outfitRow();
      expect(rowBefore.isManual, isTrue);
      final itemsBefore = await db.select(db.outfitItems).get();
      expect(await calibrationBins(), isEmpty);
      final savesBefore = repo.saveTodayCalls;

      await tester.tap(find.byKey(const Key('outfit-feedback-slightlyCold')));
      await tester.pumpAndSettle();

      expect(
        resultText(tester),
        '已记下：有点冷 · 需求偏置 +0.03 clo（本温度段累计 +0.03 clo），不改当前手动搭配，会用于之后推荐校准',
      );
      expect(find.textContaining('不改当前手动搭配'), findsOneWidget);
      expect(find.textContaining('会用于之后推荐校准'), findsOneWidget);
      expect(find.textContaining('需求偏置 +0.03 clo'), findsOneWidget);
      expect(find.textContaining('本温度段累计 +0.03 clo'), findsOneWidget);
      var bin = (await calibrationBins()).single;
      expect(bin.tempLo, -40);
      expect(bin.tempHi, 0);
      expect(bin.rBias, closeTo(0.03, 1e-12));
      expect(bin.samples, 1);
      expect(await repo.biasFor(-10), closeTo(0.03, 1e-12));

      expect(
        repo.saveTodayCalls,
        savesBefore,
        reason: '手动反馈不 saveToday（不重算/不覆盖手动方案）',
      );
      final rowAfter = await outfitRow();
      expect(rowAfter.id, rowBefore.id);
      expect(rowAfter.isManual, isTrue);
      expect(rowAfter.feedback, Feedback.slightlyCold);
      expect(rowAfter.feedbackSeverity, 1);
      expect(rowAfter.feedbackAt, isNotNull);
      final itemsAfter = await db.select(db.outfitItems).get();
      expect(
        itemsAfter.map((e) => e.nameSnapshot),
        itemsBefore.map((e) => e.nameSnapshot),
        reason: '手动反馈不重算/不覆盖手动明细',
      );
      expect(itemsAfter.map((e) => e.nameSnapshot), itemsBefore.map((e) => e.nameSnapshot));
      expect(find.text(replacementName), findsOneWidget);
      expect(find.byKey(const Key('outfit-manual-hint')), findsOneWidget);
      final vote = containerOf(tester).read(outfitFeedbackProvider);
      expect(vote, isNotNull);
      expect(vote!.manual, isTrue);
      expect(vote.calibration, isNotNull);

      // 手动套点「正好」：无提示条、bins 不变、手动件不变。
      await tester.tap(find.byKey(const Key('outfit-feedback-justRight')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('outfit-feedback-result')), findsNothing);
      expect(find.textContaining('已记下'), findsNothing);
      expect(containerOf(tester).read(outfitFeedbackProvider), isNull);
      bin = (await calibrationBins()).single;
      expect(bin.rBias, closeTo(0.03, 1e-12));
      expect(bin.samples, 1);
      expect(await repo.biasFor(-10), closeTo(0.03, 1e-12));
      final itemsAfterJr = await db.select(db.outfitItems).get();
      expect(
        itemsAfterJr.map((e) => e.nameSnapshot),
        itemsAfter.map((e) => e.nameSnapshot),
      );
      expect(repo.saveTodayCalls, savesBefore, reason: '「正好」不 saveToday');
      expect(find.text(replacementName), findsOneWidget);
      final rowJr = await outfitRow();
      expect(rowJr.isManual, isTrue);
      expect(rowJr.feedback, Feedback.justRight);
      expect(rowJr.feedbackSeverity, 0);
      expect(rowJr.feedbackAt, isNotNull);
    });

    testWidgets('提示条不串模式：自动有点冷后切到手动套，旧自动提示不显示；手动套反馈为手动口径', (
      tester,
    ) async {
      await pumpHome(tester);
      await tester.tap(find.byKey(const Key('outfit-feedback-slightlyCold')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('outfit-feedback-result')), findsOneWidget);

      await seedManual(tester);
      expect(find.byKey(const Key('outfit-manual-hint')), findsOneWidget);
      expect(
        find.byKey(const Key('outfit-feedback-result')),
        findsNothing,
        reason: '自动套的校准提示不串到手动套（vote.manual != 当前模式且 key 不同）',
      );
      expect(find.textContaining('不改当前手动搭配'), findsNothing);

      // 手动套再点有点冷：沿用同一温度段（0.03 → 0.06），按手动口径提示。
      await tester.tap(find.byKey(const Key('outfit-feedback-slightlyCold')));
      await tester.pumpAndSettle();
      expect(
        resultText(tester),
        '已记下：有点冷 · 需求偏置 +0.03 clo（本温度段累计 +0.06 clo），不改当前手动搭配，会用于之后推荐校准',
      );
      expect(find.textContaining('已按新偏置重算'), findsNothing);
      final bin = (await calibrationBins()).single;
      expect(bin.rBias, closeTo(0.06, 1e-12));
      expect(bin.samples, 2);
      final row = await outfitRow();
      expect(row.isManual, isTrue);
      expect(row.feedback, Feedback.slightlyCold);
    });

    testWidgets('重置：预置 2 个温度段 → 取消无副作用 → 确认清空 bins/bias、清提示、SnackBar、推荐按 bias=0 重算', (
      tester,
    ) async {
      await seedBin(lo: -40, hi: 0, rBias: 0.30, samples: 4);
      await seedBin(lo: 15, hi: 40, rBias: -0.12, samples: 2);
      await pumpHome(tester);
      // 先点一次「有点冷」：冷箱 0.30 → 0.33，并留下提示条。
      await tester.tap(find.byKey(const Key('outfit-feedback-slightlyCold')));
      await tester.pumpAndSettle();
      expect(
        resultText(tester),
        '已记下：有点冷 · 需求偏置 +0.03 clo（本温度段累计 +0.33 clo），已按新偏置重算',
      );
      final recBeforeReset = await currentRec(tester);
      final binsBeforeReset = await calibrationBins();
      expect(binsBeforeReset, hasLength(2));
      final hintBefore = resultText(tester);
      final voteBefore = containerOf(tester).read(outfitFeedbackProvider);
      expect(voteBefore, isNotNull);
      final savesBeforeReset = repo.saveTodayCalls;
      final resetCallsBefore = repo.resetCalls;

      // 打开确认框 → 取消：零副作用。
      await tester.tap(find.byKey(const Key('outfit-feedback-reset')));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('重置校准？'), findsOneWidget);
      expect(
        find.text('把已累积的体感校准（全部温度段偏置与样本数）清零，之后推荐按默认算法'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('outfit-feedback-reset-cancel')), findsOneWidget);
      expect(find.byKey(const Key('outfit-feedback-reset-confirm')), findsOneWidget);
      await tester.tap(find.byKey(const Key('outfit-feedback-reset-cancel')));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('已重置校准'), findsNothing);
      final binsAfterCancel = await calibrationBins();
      expect(
        binsAfterCancel.map((b) => '${b.tempLo}/${b.tempHi}/${b.rBias}/${b.samples}'),
        binsBeforeReset.map((b) => '${b.tempLo}/${b.tempHi}/${b.rBias}/${b.samples}'),
        reason: '取消不清 bins',
      );
      expect(resultText(tester), hintBefore, reason: '取消不清提示');
      expect(containerOf(tester).read(outfitFeedbackProvider), isNotNull);

      // 再打开 → 确认：清库、清提示、SnackBar、重算。
      await tester.tap(find.byKey(const Key('outfit-feedback-reset')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('outfit-feedback-reset-confirm')));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(await calibrationBins(), isEmpty);
      expect(await repo.biasFor(-10), 0);
      expect(await repo.biasFor(20), 0);
      expect(repo.resetCalls, resetCallsBefore + 1, reason: '走仓储清库入口');
      expect(
        repo.saveTodayCalls,
        greaterThan(savesBeforeReset),
        reason: '推荐按 bias=0 重算并落库',
      );
      expect(containerOf(tester).read(outfitFeedbackProvider), isNull);
      expect(
        find.byKey(const Key('outfit-feedback-result')),
        findsNothing,
        reason: '重置清掉旧提示条',
      );
      expect(find.textContaining('已记下'), findsNothing);
      expect(find.text('已重置校准'), findsOneWidget);
      final recAfterReset = await currentRec(tester);
      expect(
        recAfterReset.solution.garmentSignature,
        await expectedSignatureForBias(tester, 0),
        reason: '推荐按 bias=0 重算',
      );
      expect(
        recAfterReset.solution.garmentSignature,
        isNot(recBeforeReset.solution.garmentSignature),
        reason: '预置偏置 0.33 时的推荐与归零后不同',
      );
      await dismissSnack(tester);
    });

    testWidgets('上限文案：预置 +0.45 再点有点冷 → 本次 +0.00、累计 +0.45、已达上限', (
      tester,
    ) async {
      await seedBin(
        lo: -40,
        hi: 0,
        rBias: OutfitRepository.maxBias,
        samples: 9,
      );
      await pumpHome(tester);
      await tester.tap(find.byKey(const Key('outfit-feedback-slightlyCold')));
      await tester.pumpAndSettle();
      expect(
        resultText(tester),
        '已记下：有点冷 · 需求偏置 +0.00 clo（本温度段累计 +0.45 clo，已达上限），已按新偏置重算',
      );
      expect(find.textContaining('已达上限'), findsOneWidget);
      expect(find.textContaining('+0.00'), findsOneWidget);
      expect(find.textContaining('+0.45'), findsOneWidget);
      final bin = (await calibrationBins()).single;
      expect(bin.rBias, OutfitRepository.maxBias);
      expect(bin.samples, 10);
      expect(await repo.biasFor(-10), OutfitRepository.maxBias);
    });

    testWidgets('接近上限：预置 0.42 点有点冷 → 实际 +0.03 到 +0.45 并标已达上限；再点 +0.00', (
      tester,
    ) async {
      await seedBin(lo: -40, hi: 0, rBias: 0.42, samples: 5);
      await pumpHome(tester);
      await tester.tap(find.byKey(const Key('outfit-feedback-slightlyCold')));
      await tester.pumpAndSettle();
      expect(
        resultText(tester),
        '已记下：有点冷 · 需求偏置 +0.03 clo（本温度段累计 +0.45 clo，已达上限），已按新偏置重算',
      );
      var bins = await calibrationBins();
      expect(bins.single.rBias, closeTo(OutfitRepository.maxBias, 1e-9));
      expect(bins.single.rBias, lessThanOrEqualTo(OutfitRepository.maxBias));
      expect(bins.single.samples, 6);

      await tester.tap(find.byKey(const Key('outfit-feedback-slightlyCold')));
      await tester.pumpAndSettle();
      expect(
        resultText(tester),
        '已记下：有点冷 · 需求偏置 +0.00 clo（本温度段累计 +0.45 clo，已达上限），已按新偏置重算',
      );
      bins = await calibrationBins();
      expect(bins.single.rBias, closeTo(OutfitRepository.maxBias, 1e-9));
      expect(bins.single.samples, 7);
    });

    testWidgets('锁定态：重置按钮仍可点/确认；chips 仍禁用、锁定提示/快照保留；确认后 bins 清空 + SnackBar', (
      tester,
    ) async {
      await seedBin(lo: -40, hi: 0, rBias: 0.30, samples: 4);
      await seedBin(lo: 15, hi: 40, rBias: -0.12, samples: 2);
      await pumpHome(tester);
      final recBeforeLock = await currentRec(tester);
      final outerName = recBeforeLock.solution.outer!.name;

      await tester.tap(find.byKey(const Key('outfit-lock-button')));
      await tester.pumpAndSettle();

      expect(
        tester.widget<Text>(find.byKey(const Key('outfit-lock-status'))).data,
        '已锁定',
      );
      expect(find.byKey(const Key('outfit-feedback-locked-hint')), findsOneWidget);
      expect(find.byKey(const Key('outfit-locked-hint')), findsOneWidget);
      expect(find.text(outerName), findsOneWidget);
      for (final key in const [
        'outfit-feedback-slightlyCold',
        'outfit-feedback-justRight',
        'outfit-feedback-slightlyHot',
      ]) {
        expect(
          tester.widget<ActionChip>(find.byKey(Key(key))).onPressed,
          isNull,
          reason: '锁定时 chip 仍禁用',
        );
      }
      final resetFinder = find.byKey(const Key('outfit-feedback-reset'));
      expect(resetFinder, findsOneWidget, reason: '锁定时重置按钮常显');
      expect(
        tester.widget<TextButton>(resetFinder).onPressed,
        isNotNull,
        reason: '锁定也可重置校准',
      );
      final lockRowBefore = await db.select(db.outfitLocks).getSingle();
      final savesBeforeReset = repo.saveTodayCalls;
      final resetCallsBefore = repo.resetCalls;

      await tester.tap(resetFinder);
      await tester.pumpAndSettle();
      expect(find.text('重置校准？'), findsOneWidget);
      await tester.tap(find.byKey(const Key('outfit-feedback-reset-confirm')));
      await tester.pumpAndSettle();

      expect(await calibrationBins(), isEmpty);
      expect(await repo.biasFor(-10), 0);
      expect(await repo.biasFor(20), 0);
      expect(repo.resetCalls, resetCallsBefore + 1);
      expect(
        repo.saveTodayCalls,
        savesBeforeReset,
        reason: '锁定视图的推荐队列短路：重置不落库/不覆盖',
      );
      expect(find.text('已重置校准'), findsOneWidget);
      // 锁定态与快照不被重置破坏。
      final lockRowAfter = await db.select(db.outfitLocks).getSingle();
      expect(lockRowAfter.snapshotJson, lockRowBefore.snapshotJson);
      expect(
        tester.widget<Text>(find.byKey(const Key('outfit-lock-status'))).data,
        '已锁定',
      );
      expect(find.byKey(const Key('outfit-feedback-locked-hint')), findsOneWidget);
      expect(find.byKey(const Key('outfit-locked-hint')), findsOneWidget);
      expect(find.text(outerName), findsOneWidget, reason: '锁定卡仍展示快照那套');
      for (final key in const [
        'outfit-feedback-slightlyCold',
        'outfit-feedback-justRight',
        'outfit-feedback-slightlyHot',
      ]) {
        expect(tester.widget<ActionChip>(find.byKey(Key(key))).onPressed, isNull);
      }
      expect(find.byKey(const Key('outfit-feedback-result')), findsNothing);
      await dismissSnack(tester);
    });
  });
}
