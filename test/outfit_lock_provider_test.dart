import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/datasources/weather/hourly_point.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/outfit_repository.dart';
import 'package:student_overview/data/repositories/wardrobe_repository.dart';
import 'package:student_overview/data/repositories/weather_repository.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/laundry.dart';
import 'package:student_overview/domain/outfit_view.dart';
import 'package:student_overview/domain/weather_merger.dart';

/// R17 W1/W4：锁定与手动方案在 Provider 层的重算入口、重启、跨天、反馈边界。
void main() {
  late AppDatabase db;
  late OutfitRepository repo;
  late DateTime now;
  final containers = <ProviderContainer>[];

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    now = DateTime(2026, 12, 21, 20);
    repo = OutfitRepository(db);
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
    await db.close();
  });

  WeatherLoadResult fakeWeather({double feels = -10}) {
    final hours = [
      for (final h in [8, 12, 18])
        HourlyPoint(
          localTime: DateTime(2026, 12, 21, h),
          tempC: feels + 2,
          feelsC: feels,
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
        feelsUsed: feels,
        feelsRef: feels,
        feelsQw: feels,
        sourceDelta: 0,
        tempDelta: 0,
        confidence: Confidence.high,
        mode: WeatherSourceMode.singleOpenMeteo,
        notes: const [],
      ),
      age: Duration.zero,
    );
  }

  ProviderContainer makeContainer({
    DateTime Function()? clock,
    WeatherLoadResult? weather,
  }) {
    final container = ProviderContainer(
      overrides: [
        dbProvider.overrideWithValue(db),
        laundryClockProvider.overrideWithValue(clock ?? () => now),
        weatherProvider.overrideWith((ref) async => weather ?? fakeWeather()),
      ],
    );
    containers.add(container);
    return container;
  }

  Future<String> lockCurrent(ProviderContainer c, OutfitView view) async {
    await c.read(outfitRepositoryProvider).saveLock(day: now, view: view);
    c.invalidate(outfitLockProvider);
    c.invalidate(outfitDeckProvider);
    return outfitDateKey(now);
  }

  test('锁定中：洗衣/天气/体育课重算入口都不改锁卡，也不 saveToday 覆盖', () async {
    final c = makeContainer();
    final deck = await c.read(outfitDeckProvider.future);
    expect(deck, isNotEmpty);
    final rec = deck.first;
    final view = OutfitView.fromRecommendation(rec);
    await lockCurrent(c, view);
    expect(
      await c.read(outfitDeckProvider.future),
      isEmpty,
      reason: '锁定时不再算推荐也不是空衣柜，而是队列短路',
    );

    final rowBefore = await db.select(db.outfits).getSingle();
    final itemsBefore = await db.select(db.outfitItems).get();
    final shoesBefore = await db.select(db.outfitShoes).get();
    final outer = view.firstInSlot(OutfitPartSlot.upperOuter)!;

    // 1) 拖进脏衣篓 / 洗衣刷新：_refresh 会 invalidate 推荐。
    final changed = await c
        .read(laundryProvider.notifier)
        .sendToLaundry(
          LaundryRef(
            kind: LaundryKind.clothing,
            id: int.parse(outer.id.substring(1)),
            name: outer.name,
          ),
        );
    expect(changed, 1);
    expect(await c.read(outfitDeckProvider.future), isEmpty);

    // 2) 天气刷新。
    c.invalidate(weatherProvider);
    expect(await c.read(outfitDeckProvider.future), isEmpty);

    // 3) 体育课切换。
    c.read(peTodayProvider.notifier).choose(PeVenue.outdoor);
    expect(await c.read(outfitDeckProvider.future), isEmpty);

    // 4) 衣柜变更（归档一件外套）。
    final rows = await c.read(wardrobeRowsProvider.future);
    final another = rows.firstWhere(
      (r) => r.id != int.parse(outer.id.substring(1)),
    );
    await WardrobeRepository(db, clock: () => now).archiveClothing(another.id);
    c.invalidate(wardrobeRowsProvider);
    c.invalidate(outfitDeckProvider);
    expect(await c.read(outfitDeckProvider.future), isEmpty);

    final lock = await c.read(outfitLockProvider.future);
    expect(lock, isNotNull);
    expect(lock!.parts.map((p) => p.id), view.parts.map((p) => p.id));
    expect(lock.parts.any((p) => p.id == outer.id), isTrue);

    final rowAfter = await db.select(db.outfits).getSingle();
    expect(rowAfter.id, rowBefore.id);
    expect(rowAfter.rNeed, rowBefore.rNeed);
    expect(rowAfter.rWear, rowBefore.rWear);
    expect(rowAfter.feedback, rowBefore.feedback);
    expect(
      (await db.select(db.outfitItems).get()).map((e) => e.nameSnapshot),
      itemsBefore.map((e) => e.nameSnapshot),
    );
    expect(
      (await db.select(db.outfitShoes).get()).map((e) => e.nameSnapshot),
      shoesBefore.map((e) => e.nameSnapshot),
    );
  });

  test('重启（新容器）仍锁定同一套：队列继续短路、展示来自快照', () async {
    final c = makeContainer();
    final deck = await c.read(outfitDeckProvider.future);
    final view = OutfitView.fromRecommendation(deck.first);
    await lockCurrent(c, view);
    final rowBefore = (await db.select(db.outfits).getSingle());

    final restarted = makeContainer();
    final lock = await restarted.read(outfitLockProvider.future);
    expect(lock, isNotNull);
    expect(lock!.parts.map((p) => p.id), view.parts.map((p) => p.id));
    expect(lock.fitLabel, view.fitLabel);
    expect(
      lock.timeline.map((t) => t.label),
      view.timeline.map((t) => t.label),
    );
    expect(lock.warnings, view.warnings);
    expect(lock.feels, view.feels);
    expect(await restarted.read(outfitDeckProvider.future), isEmpty);
    final rowAfter = await db.select(db.outfits).getSingle();
    expect(rowAfter.id, rowBefore.id);
    expect(rowAfter.isManual, isFalse);
  });

  test('跨天自动失效：锁只认当天，新的一天重算并落新一天的推荐', () async {
    final c = makeContainer();
    final deck = await c.read(outfitDeckProvider.future);
    await lockCurrent(c, OutfitView.fromRecommendation(deck.first));

    final nextDay = DateTime(2026, 12, 22, 8);
    final next = makeContainer(clock: () => nextDay);
    expect(
      await next.read(outfitLockProvider.future),
      isNull,
      reason: '昨天的快照不应锁住今天',
    );
    expect(await next.read(outfitDeckProvider.future), isNotEmpty);
    final logs = await db.select(db.outfits).get();
    expect(
      logs.map((e) => e.briefDate),
      contains('2026-12-22'),
      reason: '新的一天走未锁定的正常落库',
    );
    expect(await next.read(outfitLockProvider.future), isNull);
  });

  test('解锁重算：走同一推荐入口，第 1 套不含待洗件、手动结果被覆盖', () async {
    final c = makeContainer();
    final deck = await c.read(outfitDeckProvider.future);
    final view = OutfitView.fromRecommendation(deck.first);
    final outer = view.firstInSlot(OutfitPartSlot.upperOuter)!;
    final manual = view.replaceTarget(
      targetPartId: outer.id,
      replacement: outfitPartFromClothing(
        (await c.read(wardrobeRowsProvider.future))
            .map(clothingToDomain)
            .firstWhere(
              (it) => it.id != outer.id && it.role == LayerRole.outerLight,
            ),
        OutfitPartSlot.upperOuter,
      ),
    );
    await c
        .read(outfitRepositoryProvider)
        .saveManualOutfit(view: manual, day: now);
    await lockCurrent(c, manual);

    // 锁定时把外套送洗；解锁后应回到推荐入口并排除它。
    final worn = manual.firstInSlot(OutfitPartSlot.upperOuter)!;
    await c
        .read(laundryProvider.notifier)
        .sendToLaundry(
          LaundryRef(
            kind: LaundryKind.clothing,
            id: int.parse(worn.id.substring(1)),
            name: worn.name,
          ),
        );
    await repo.clearLock(now);
    await repo.clearManual(now);
    c.invalidate(outfitLockProvider);
    c.invalidate(manualOutfitProvider);
    c.invalidate(outfitDeckProvider);
    final fresh = await c.read(outfitDeckProvider.future);
    expect(fresh, isNotEmpty);
    expect(
      fresh.first.solution.garments.any((g) => g.id == worn.id),
      isFalse,
      reason: '解锁后第 1 套不应包含清洗中的件',
    );
    final log = await repo.today(outfitDateKey(now));
    expect(log!.isManual, isFalse);
    final items = await db.select(db.outfitItems).get();
    expect(items.any((i) => i.nameSnapshot == worn.name), isFalse);
  });

  test('手动方案重启仍在：manualOutfitProvider 恢复，deck 不覆盖手动行', () async {
    final c = makeContainer();
    final deck = await c.read(outfitDeckProvider.future);
    final view = OutfitView.fromRecommendation(deck.first);
    final outer = view.firstInSlot(OutfitPartSlot.upperOuter)!;
    final rows = await c.read(wardrobeRowsProvider.future);
    final replacement = clothingToDomain(
      rows.firstWhere(
        (r) => 'c${r.id}' != outer.id && r.layerRole == LayerRole.outerLight,
      ),
    );
    final manual = view.replaceTarget(
      targetPartId: outer.id,
      replacement: outfitPartFromClothing(
        replacement,
        OutfitPartSlot.upperOuter,
      ),
    );
    await c
        .read(outfitRepositoryProvider)
        .saveManualOutfit(view: manual, day: now);
    final itemsBefore = await db.select(db.outfitItems).get();

    final restarted = makeContainer();
    final restored = await restarted.read(manualOutfitProvider.future);
    expect(restored, isNotNull);
    expect(restored!.isManual, isTrue);
    expect(
      restored.firstInSlot(OutfitPartSlot.upperOuter)!.name,
      replacement.name,
    );
    // R22：手动方案重启后按当前天气/这套重算冷热结论（-10℃ 薄外套替换羽绒
    // → 薄长袖 + 卫衣 + 薄外套 + 加绒冬裤 = 上身偏薄 → 可能偏冷），不再固定「手动搭配」。
    expect(restored.fitLabel, '可能偏冷');
    expect(restored.rNeed, closeTo(0.62625, 1e-9));
    expect(restored.rWear, closeTo(0.500240625, 1e-9));

    final deck2 = await restarted.read(outfitDeckProvider.future);
    expect(deck2, isNotEmpty, reason: '换一套仍可用');
    final log = await repo.today(outfitDateKey(now));
    expect(log!.isManual, isTrue);
    expect(
      (await db.select(db.outfitItems).get()).map((e) => e.nameSnapshot),
      itemsBefore.map((e) => e.nameSnapshot),
      reason: '重启后 deck 不能把手动明细覆盖掉',
    );
  });

  test('锁定时反馈被拒：不写 calibration、不改 outfits、不破坏快照', () async {
    final c = makeContainer();
    final deck = await c.read(outfitDeckProvider.future);
    final rec = deck.first;
    final view = OutfitView.fromRecommendation(rec);
    await lockCurrent(c, view);

    await c
        .read(outfitFeedbackProvider.notifier)
        .submit(rec: rec, feedback: Feedback.slightlyCold);

    expect(c.read(outfitFeedbackProvider), isNull);
    expect(await db.select(db.calibrationBins).get(), isEmpty);
    final log = await repo.today(outfitDateKey(now));
    expect(log!.feedback, isNull);
    expect(log.isManual, isFalse);
    expect(
      (await c.read(outfitLockProvider.future))!.parts.map((p) => p.id),
      view.parts.map((p) => p.id),
    );
  });

  test('手动方案上的反馈：写 calibration、保留手动明细与 is_manual', () async {
    final c = makeContainer();
    final deck = await c.read(outfitDeckProvider.future);
    final view = OutfitView.fromRecommendation(deck.first);
    final outer = view.firstInSlot(OutfitPartSlot.upperOuter)!;
    final rows = await c.read(wardrobeRowsProvider.future);
    final replacement = clothingToDomain(
      rows.firstWhere(
        (r) => 'c${r.id}' != outer.id && r.layerRole == LayerRole.outerLight,
      ),
    );
    final manual = view.replaceTarget(
      targetPartId: outer.id,
      replacement: outfitPartFromClothing(
        replacement,
        OutfitPartSlot.upperOuter,
      ),
    );
    await c
        .read(outfitRepositoryProvider)
        .saveManualOutfit(view: manual, day: now);

    await c
        .read(outfitFeedbackProvider.notifier)
        .submitManual(view: manual, feedback: Feedback.slightlyCold);

    final log = await repo.today(outfitDateKey(now));
    expect(log!.isManual, isTrue, reason: '反馈不能把手动标记冲掉');
    expect(log.feedback, Feedback.slightlyCold);
    expect(await repo.biasFor(manual.feels), greaterThan(0));
    expect(
      (await repo.manualView(now))!
          .firstInSlot(OutfitPartSlot.upperOuter)!
          .name,
      replacement.name,
      reason: '反馈不能覆盖手动明细',
    );
    final vote = c.read(outfitFeedbackProvider);
    expect(vote, isNotNull);
    expect(vote!.key, outfitViewVoteKey(manual));
  });
}
