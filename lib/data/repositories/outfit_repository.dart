import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/constants/enums.dart';
import '../../domain/fitting.dart';
import '../../domain/models.dart';
import '../../domain/outfit_service.dart';
import '../../domain/outfit_view.dart';
import '../../domain/weather_condition.dart';
import '../../domain/weather_digest.dart';
import '../db/app_database.dart';
import 'wardrobe_repository.dart';

/// 一条落库的推荐（只保留这一轮要用的字段）。
class OutfitLog {
  const OutfitLog({
    required this.id,
    required this.rNeed,
    required this.rWear,
    this.feedback,
    this.isManual = false,
  });

  final int id;
  final double rNeed;
  final double rWear;
  final Feedback? feedback;
  final bool isManual;
}

/// 一次反馈对某个温度段需求偏置的实际影响。
///
/// `before` / `after` 是该温度段提交前 / 提交后的 `rBias`，
/// `delta = after - before` 是本次**实际生效**的增量：到上限时可能小于名义步长
/// （如 +0.42 已经只能走到 +0.45，增量 +0.03；已在上限时增量 +0.00）。
/// 「正好」不挪偏置：产品路径已改为零写入、不调用 `recordFeedback`；仓储层的
/// `justRight` 防御分支返回 null。
typedef FeedbackCalibration = ({double before, double after, double delta});

/// 推荐落库 + 反馈校准。
///
/// 落库不是为了历史，是为了**让反馈有落点**：用户点「冷了」时，需要一个
/// 东西记住当时是几度、穿的是什么，否则无从谈校准。
class OutfitRepository {
  OutfitRepository(this.db);

  final AppDatabase db;

  static const String algoVersion = 'v2';

  /// 写入今天的推荐。一天一条（`briefDate` 唯一），重算会覆盖衣物明细。
  ///
  /// 旧的反馈只在"这套衣服没变"时保留——换了衣服还留着上一条反馈，
  /// 会让校准学到错误的东西。
  Future<int> saveToday({
    required OutfitRecommendation rec,
    required DateTime day,
    String cityName = '',
    int? cityId,
    bool isManual = false,
  }) async {
    final key = _dateKey(day);
    final existing = await today(key);
    final sameOutfit =
        existing != null &&
        (existing.rNeed - rec.solution.rNeed).abs() < 0.0005 &&
        (existing.rWear - rec.solution.rWear).abs() < 0.0005;

    final id = await db.transaction(() async {
      final outfitId = await _upsertOutfit(
        key: key,
        rec: rec,
        cityName: cityName,
        cityId: cityId,
        isManual: isManual,
        preserveFeedback: sameOutfit ? existing.id : null,
      );
      await (db.delete(
        db.outfitItems,
      )..where((t) => t.outfitId.equals(outfitId))).go();
      await (db.delete(
        db.outfitShoes,
      )..where((t) => t.outfitId.equals(outfitId))).go();
      await _insertItems(outfitId, rec.solution);
      await _insertShoe(outfitId, rec);
      return outfitId;
    });
    return id;
  }

  Future<OutfitLog?> today([String? dateKey]) {
    final key = dateKey ?? _dateKey(DateTime.now());
    return (db.select(
      db.outfits,
    )..where((t) => t.briefDate.equals(key))).getSingleOrNull().then(
      (row) => row == null
          ? null
          : OutfitLog(
              id: row.id,
              rNeed: row.rNeed,
              rWear: row.rWear,
              feedback: row.feedback,
              isManual: row.isManual,
            ),
    );
  }

  /// 存一套手动画出来的今日穿搭：`outfits.is_manual=1` + 明细覆盖今日那行。
  ///
  /// - **保留已有点评**：手动换了一件不代表用户之前说的「有点冷」作废；
  /// - 手动方案与反馈互不覆盖，删/洗衣服导致方案失效时由调用方重新走推荐。
  Future<int> saveManualOutfit({
    required OutfitView view,
    required DateTime day,
    String cityName = '',
    int? cityId,
  }) async {
    final key = _dateKey(day);
    final existing = await (db.select(
      db.outfits,
    )..where((t) => t.briefDate.equals(key))).getSingleOrNull();
    final now = DateTime.now();
    final rNeed = view.rNeed ?? existing?.rNeed ?? 0;
    final rWear = view.rWear ?? existing?.rWear ?? 0;
    final score = view.score ?? existing?.score ?? 0;

    final id = await db.transaction(() async {
      final int outfitId;
      if (existing == null) {
        outfitId = await db
            .into(db.outfits)
            .insert(
              OutfitsCompanion.insert(
                briefDate: key,
                cityId: Value(cityId),
                cityName: cityName,
                rNeed: rNeed,
                rWear: rWear,
                misfit: rWear - rNeed,
                score: score,
                reasonJson: Value(jsonEncode([kManualFitLabel])),
                algoVersion: const Value(algoVersion),
                isManual: const Value(true),
                createdAt: now,
              ),
            );
      } else {
        outfitId = existing.id;
        await (db.update(
          db.outfits,
        )..where((t) => t.id.equals(existing.id))).write(
          OutfitsCompanion(
            cityId: Value(cityId),
            cityName: Value(cityName),
            rNeed: Value(rNeed),
            rWear: Value(rWear),
            misfit: Value(rWear - rNeed),
            score: Value(score),
            reasonJson: Value(jsonEncode([kManualFitLabel])),
            algoVersion: const Value(algoVersion),
            isManual: const Value(true),
            // 明确不写 feedback/feedbackAt/feedbackSeverity：手动调整保留原反馈。
          ),
        );
      }
      await (db.delete(
        db.outfitItems,
      )..where((t) => t.outfitId.equals(outfitId))).go();
      await (db.delete(
        db.outfitShoes,
      )..where((t) => t.outfitId.equals(outfitId))).go();
      await _insertViewParts(outfitId, view);
      return outfitId;
    });
    return id;
  }

  /// 读今天的手动方案（`is_manual=1` 且引用的衣/鞋仍全部可穿）。
  ///
  /// 只要有一件进了脏衣篓/归档/被删，就返回 null，让调用方回到推荐入口重算；
  /// 这样未锁定时「拖走即剔除重算补位」的 0.3.5 行为在手动方案上也成立。
  Future<OutfitView?> manualView(
    DateTime day, {
    WeatherDigest? digest,
    WeatherNow? weatherNow,
    Activity activity = Activity.lesson,
    PeVenue? peVenue,
    double rBias = 0,
  }) async {
    final key = _dateKey(day);
    final row =
        await (db.select(db.outfits)
              ..where((t) => t.briefDate.equals(key))
              ..where((t) => t.isManual.equals(true)))
            .getSingleOrNull();
    if (row == null) return null;

    final items = await (db.select(
      db.outfitItems,
    )..where((t) => t.outfitId.equals(row.id))).get();
    final shoeRows = await (db.select(
      db.outfitShoes,
    )..where((t) => t.outfitId.equals(row.id))).get();
    final clothingRows = await db.select(db.clothings).get();
    final shoeDict = await db.select(db.shoes).get();
    final clothingById = {for (final c in clothingRows) c.id: c};
    final shoeById = {for (final s in shoeDict) s.id: s};

    // 可穿校验：任何一件不可穿（在洗/晾晒/归档/删除）都视为手动方案失效。
    for (final i in items) {
      if (i.clothingId != null) {
        final c = clothingById[i.clothingId];
        if (c == null ||
            c.status != WearStatus.available ||
            c.deletedAt != null) {
          return null;
        }
      }
    }
    for (final s in shoeRows) {
      if (s.shoeId != null) {
        final shoe = shoeById[s.shoeId];
        if (shoe == null || shoe.status != WearStatus.available) return null;
      }
    }

    final parts = <OutfitPartView>[];

    OutfitPartView? garmentPart(
      ClothingSlot slot,
      int layer,
      String name,
      int warmth,
      double? r,
      int? clothingId,
    ) {
      final c = clothingId == null ? null : clothingById[clothingId];
      switch (slot) {
        case ClothingSlot.upper:
          if (layer > 1) return null;
          final targetSlot = layer == 0
              ? OutfitPartSlot.upperInner
              : OutfitPartSlot.upperMid;
          return OutfitPartView(
            id: clothingId == null ? 'c-$name-$layer' : 'c$clothingId',
            name: name,
            slot: targetSlot,
            category: c?.category ?? 'other',
            color: c?.color,
            warmth: warmth,
            rValue: r,
            sleeve: c?.sleeve.name,
          );
        case ClothingSlot.outer:
          if (layer > 1) return null;
          return OutfitPartView(
            id: clothingId == null ? 'c-$name-$layer' : 'c$clothingId',
            name: name,
            slot: layer == 0
                ? OutfitPartSlot.upperOuter
                : OutfitPartSlot.upperShell,
            category: c?.category ?? 'coat',
            color: c?.color,
            warmth: warmth,
            rValue: r,
            sleeve: c?.sleeve.name,
          );
        case ClothingSlot.lower:
          if (layer > 1) return null;
          return OutfitPartView(
            id: clothingId == null ? 'c-$name-$layer' : 'c$clothingId',
            name: name,
            slot: layer == 0
                ? OutfitPartSlot.lowerOuter
                : OutfitPartSlot.lowerInner,
            category: c?.category ?? 'pants',
            color: c?.color,
            warmth: warmth,
            rValue: r,
            sleeve: c?.sleeve.name,
          );
        case ClothingSlot.accessory:
        case ClothingSlot.foot:
          return null;
      }
    }

    // 先按固定层序放衣裤，再放配件（保持原来的 layer 顺序），最后鞋。
    for (final slot in const [
      ClothingSlot.upper,
      ClothingSlot.outer,
      ClothingSlot.lower,
    ]) {
      final rows = items.where((i) => i.slot == slot).toList()
        ..sort((a, b) => a.layer.compareTo(b.layer));
      for (final i in rows) {
        final p = garmentPart(
          slot,
          i.layer,
          i.nameSnapshot,
          i.warmthSnapshot,
          i.rSnapshot,
          i.clothingId,
        );
        if (p != null) parts.add(p);
      }
    }

    final accessoryRows =
        items.where((i) => i.slot == ClothingSlot.accessory).toList()
          ..sort((a, b) => a.layer.compareTo(b.layer));
    for (final i in accessoryRows) {
      final c = i.clothingId == null ? null : clothingById[i.clothingId];
      final builtInId = c == null
          ? builtInAccessoryIdForName(i.nameSnapshot)
          : null;
      final id = i.clothingId != null
          ? 'c${i.clothingId}'
          : builtInId ?? 'acc-${i.nameSnapshot}-${i.layer}';
      final rawCategory =
          c?.category ?? _guessAccessoryCategory(i.nameSnapshot);
      final category = normalizedAccessoryCategory(id, rawCategory);
      final optional = c != null
          ? c.rValue == 0
          : (id == 'acc-cap' || id == 'acc-sunglasses');
      parts.add(
        OutfitPartView(
          id: id,
          name: i.nameSnapshot,
          slot: isHeadAccessory(id: id, category: category)
              ? OutfitPartSlot.head
              : OutfitPartSlot.accessory,
          category: category,
          color: c?.color,
          warmth: i.warmthSnapshot,
          rValue: i.rSnapshot,
          sleeve: c?.sleeve.name,
          isOptional: optional,
        ),
      );
    }

    for (final s in shoeRows) {
      final shoe = s.shoeId == null ? null : shoeById[s.shoeId];
      parts.add(
        OutfitPartView(
          id: s.shoeId == null ? 's-${s.nameSnapshot}' : 's${s.shoeId}',
          name: s.nameSnapshot,
          slot: OutfitPartSlot.shoe,
          category: s.categorySnapshot,
          warmth: shoe?.warmth ?? 0,
          sleeve: 'none',
        ),
      );
    }

    final baseView = OutfitView(
      parts: parts,
      // 无天气时给不出冷热结论：fitLabel 留空，卡片只显示「手动」徽标。
      fitLabel: '',
      zoneLine: null,
      windScale: digest?.windScale ?? 0,
      precipProb: digest?.precipProb ?? 0,
      hasWeather: digest != null,
      isPe: false,
      feels: digest?.commuteFeels ?? 0,
      showFeels: digest != null && digest.swing >= 2,
      morningFeels: digest?.morningFeels,
      middayFeels: digest?.middayFeels,
      eveningFeels: digest?.eveningFeels,
      isManual: true,
      manualHint: kManualOutfitHint,
      rNeed: row.rNeed,
      rWear: row.rWear,
      score: row.score,
      weatherLabel: weatherNow?.phenomenon,
      currentTempC: weatherNow?.tempC,
      currentFeelsC: weatherNow?.feelsC,
    );
    if (digest == null) return baseView;
    // R22：有天气时按现有保暖模型重算这套（只调用 outfit_engine/thermal_model；
    // 无公式改动）。rNeed/rWear 与冷热结论都与首页推荐同口径（含 rBias/体育课）。
    final context = FittingContext(
      wardrobe: clothingRows.map(clothingToDomain).toList(),
      shoes: shoeDict.map(shoeToDomain).toList(),
    );
    final evaluation = evaluateFitting(
      view: baseView,
      context: context,
      weather: fittingWeatherInput(
        commuteFeels: digest.commuteFeels,
        windScale: digest.windScale,
        precipProbPct: digest.precipProb,
        activity: activity,
        peVenue: peVenue,
      ),
      rBias: rBias,
    );
    return buildFittingManualView(
      source: baseView,
      parts: parts,
      evaluation: evaluation,
    );
  }

  /// 今天是否有仍然可穿的手动方案。
  Future<bool> hasWearableManual(DateTime day) async =>
      (await manualView(day)) != null;

  /// 取消手动标记（解锁重算 / 换一套覆盖前调用）。下一次 `saveToday` 会覆盖明细。
  Future<void> clearManual(DateTime day) async {
    final key = _dateKey(day);
    await (db.update(db.outfits)
          ..where((t) => t.briefDate.equals(key))
          ..where((t) => t.isManual.equals(true)))
        .write(const OutfitsCompanion(isManual: Value(false)));
  }

  /// 今日锁定快照；只认 `day` 当天，跨天自然失效。
  Future<OutfitView?> activeLock(DateTime day) async {
    final key = _dateKey(day);
    final row = await (db.select(
      db.outfitLocks,
    )..where((t) => t.briefDate.equals(key))).getSingleOrNull();
    if (row == null) return null;
    try {
      final decoded = jsonDecode(row.snapshotJson);
      if (decoded is! Map) return null;
      return OutfitView.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      // 快照损坏就当作未锁定，不拦首页展示。
      return null;
    }
  }

  /// 锁今天这一套：写快照、清掉其它日期的记录；不碰 `outfits` 明细。
  Future<void> saveLock({
    required DateTime day,
    required OutfitView view,
  }) async {
    final key = _dateKey(day);
    await db.transaction(() async {
      await db.delete(db.outfitLocks).go();
      await db
          .into(db.outfitLocks)
          .insert(
            OutfitLocksCompanion.insert(
              briefDate: key,
              snapshotJson: jsonEncode(view.toJson()),
              createdAt: DateTime.now(),
            ),
          );
    });
  }

  Future<void> clearLock(DateTime day) async {
    final key = _dateKey(day);
    await (db.delete(
      db.outfitLocks,
    )..where((t) => t.briefDate.equals(key))).go();
  }

  /// 记一条反馈，顺手把这个温度箱的需求偏置往正确方向挪一格。
  ///
  /// 返回值是该温度段本次的实际变化（`before` / `after` / `delta`）。
  /// 「正好」（[Feedback.justRight]）是**防御分支**：产品路径（`OutfitFeedback`
  /// 的 `submit` / `submitManual`）已改为零写入、不再调用本方法；仅仓储被
  /// 直接调用时兜底——只留档反馈，不动校准箱，返回 null。
  Future<FeedbackCalibration?> recordFeedback({
    required int outfitId,
    required Feedback feedback,
    required double feelsC,
  }) async {
    await (db.update(db.outfits)..where((t) => t.id.equals(outfitId))).write(
      OutfitsCompanion(
        feedback: Value(feedback),
        feedbackSeverity: Value(_severity(feedback)),
        feedbackAt: Value(DateTime.now()),
      ),
    );
    if (feedback == Feedback.justRight) return null;
    return _nudgeBin(feelsC, feedback);
  }

  /// 清空全部温度段的体感校准（偏置与样本数），之后推荐按默认算法。
  ///
  /// 只删 `calibration_bins` 行；表结构/迁移不变（schema 仍 v10）。
  Future<void> resetCalibration() async {
    await db.delete(db.calibrationBins).go();
  }

  /// 当前温度对应的需求偏置（clo）。没有样本就是 0。
  Future<double> biasFor(double feelsC) async {
    final bin = await _binOf(feelsC);
    return bin?.rBias ?? 0;
  }

  Future<CalibrationBin?> _binOf(double feelsC) {
    final (lo, hi) = _binRange(feelsC);
    return (db.select(db.calibrationBins)
          ..where((t) => t.level.equalsValue(CalibrationLevel.coarse))
          ..where((t) => t.tempLo.equals(lo))
          ..where((t) => t.tempHi.equals(hi)))
        .getSingleOrNull();
  }

  Future<FeedbackCalibration> _nudgeBin(
    double feelsC,
    Feedback feedback,
  ) async {
    final (lo, hi) = _binRange(feelsC);
    final bin = await _binOf(feelsC);
    final now = DateTime.now();
    final prev = bin?.rBias ?? 0;
    final samples = (bin?.samples ?? 0) + 1;

    // 单次改变很小：一次「有点冷」不该让明天的推荐多穿一件羽绒。
    final delta = switch (feedback) {
      Feedback.veryCold => 0.06,
      Feedback.slightlyCold => 0.03,
      // 防御分支（产品路径已不调用）：若仓储被直调，说正好就慢慢回到中性。
      Feedback.justRight => -prev * 0.2,
      Feedback.slightlyHot => -0.03,
      Feedback.veryHot => -0.06,
    };
    final next = (prev + delta).clamp(-maxBias, maxBias).toDouble();

    if (bin == null) {
      await db
          .into(db.calibrationBins)
          .insert(
            CalibrationBinsCompanion.insert(
              tempLo: lo,
              tempHi: hi,
              updatedAt: now,
              level: const Value(CalibrationLevel.coarse),
              rBias: Value(next),
              samples: Value(samples),
            ),
          );
      return (before: prev, after: next, delta: next - prev);
    }
    await (db.update(
      db.calibrationBins,
    )..where((t) => t.id.equals(bin.id))).write(
      CalibrationBinsCompanion(
        rBias: Value(next),
        samples: Value(samples),
        updatedAt: Value(now),
      ),
    );
    return (before: prev, after: next, delta: next - prev);
  }

  /// 偏置上限。0.45 clo 大约相当于「多穿一件卫衣」，再多就不是校准而是替用户做决定。
  static const double maxBias = 0.45;

  /// 粗粒度三箱：冷 / 凉 / 暖。样本再多也不细分——现在的样本量撑不住七箱。
  static (double, double) _binRange(double feelsC) {
    if (feelsC < 0) return (-40, 0);
    if (feelsC < 15) return (0, 15);
    return (15, 40);
  }

  Future<int> _upsertOutfit({
    required String key,
    required OutfitRecommendation rec,
    required String cityName,
    required int? cityId,
    required bool isManual,
    required int? preserveFeedback,
  }) async {
    final now = DateTime.now();
    final existing = await (db.select(
      db.outfits,
    )..where((t) => t.briefDate.equals(key))).getSingleOrNull();
    final s = rec.solution;

    if (existing == null) {
      return db
          .into(db.outfits)
          .insert(
            OutfitsCompanion.insert(
              briefDate: key,
              cityId: Value(cityId),
              cityName: cityName,
              rNeed: s.rNeed,
              rWear: s.rWear,
              misfit: s.misfit,
              score: s.score,
              reasonJson: Value(jsonEncode(s.reasons)),
              algoVersion: Value(algoVersion),
              isManual: Value(isManual),
              createdAt: now,
            ),
          );
    }

    final keepFeedback = preserveFeedback != null && existing.feedback != null;
    await (db.update(db.outfits)..where((t) => t.id.equals(existing.id))).write(
      OutfitsCompanion(
        cityId: Value(cityId),
        cityName: Value(cityName),
        rNeed: Value(s.rNeed),
        rWear: Value(s.rWear),
        misfit: Value(s.misfit),
        score: Value(s.score),
        reasonJson: Value(jsonEncode(s.reasons)),
        algoVersion: const Value(algoVersion),
        isManual: Value(isManual),
        feedback: keepFeedback ? const Value.absent() : const Value(null),
        feedbackAt: keepFeedback ? const Value.absent() : const Value(null),
        feedbackSeverity: keepFeedback ? const Value.absent() : const Value(0),
      ),
    );
    return existing.id;
  }

  Future<void> _insertItems(int outfitId, OutfitSolution s) async {
    final rows = <OutfitItemsCompanion>[];
    void add(ClothingItem? item, ClothingSlot slot, int layer) {
      if (item == null) return;
      rows.add(
        OutfitItemsCompanion.insert(
          outfitId: outfitId,
          slot: slot,
          layer: Value(layer),
          clothingId: Value(_dbIdOf(item.id)),
          nameSnapshot: item.name,
          warmthSnapshot: item.warmth,
          rSnapshot: Value(_rOf(item)),
        ),
      );
    }

    add(s.base, ClothingSlot.upper, 0);
    add(s.mid, ClothingSlot.upper, 1);
    add(s.outer, ClothingSlot.outer, 0);
    add(s.shell, ClothingSlot.outer, 1);
    add(s.bottom, ClothingSlot.lower, 0);
    add(s.bottomInner, ClothingSlot.lower, 1);
    var accLayer = 0;
    for (final a in s.accessories) {
      add(a, ClothingSlot.accessory, accLayer++);
    }
    for (final a in s.optionalAccessories) {
      add(a, ClothingSlot.accessory, accLayer++);
    }
    if (rows.isEmpty) return;
    await db.batch((b) => b.insertAll(db.outfitItems, rows));
  }

  Future<void> _insertShoe(int outfitId, OutfitRecommendation rec) async {
    final shoe = rec.shoes.shoe;
    if (shoe == null) return;
    await db
        .into(db.outfitShoes)
        .insert(
          OutfitShoesCompanion.insert(
            outfitId: Value(outfitId),
            shoeId: Value(_dbIdOf(shoe.id)),
            nameSnapshot: shoe.name,
            categorySnapshot: shoe.category.name,
          ),
        );
  }

  /// 手动方案写明细：与 `_insertItems` 同一套槽位/层号约定。
  Future<void> _insertViewParts(int outfitId, OutfitView view) async {
    final rows = <OutfitItemsCompanion>[];
    var accLayer = 0;
    OutfitPartView? shoe;
    for (final part in view.parts) {
      if (part.slot == OutfitPartSlot.shoe) {
        shoe = part;
        continue;
      }
      final (ClothingSlot slot, int layer) = switch (part.slot) {
        OutfitPartSlot.upperInner => (ClothingSlot.upper, 0),
        OutfitPartSlot.upperMid => (ClothingSlot.upper, 1),
        OutfitPartSlot.upperOuter => (ClothingSlot.outer, 0),
        OutfitPartSlot.upperShell => (ClothingSlot.outer, 1),
        OutfitPartSlot.lowerOuter => (ClothingSlot.lower, 0),
        OutfitPartSlot.lowerInner => (ClothingSlot.lower, 1),
        OutfitPartSlot.head ||
        OutfitPartSlot.accessory => (ClothingSlot.accessory, accLayer++),
        OutfitPartSlot.shoe => (ClothingSlot.foot, 0),
      };
      rows.add(
        OutfitItemsCompanion.insert(
          outfitId: outfitId,
          slot: slot,
          layer: Value(layer),
          clothingId: Value(_dbIdOf(part.id)),
          nameSnapshot: part.name,
          warmthSnapshot: part.warmth,
          rSnapshot: Value(part.rValue ?? _rOfWarmth(part.warmth)),
        ),
      );
    }
    if (rows.isNotEmpty) {
      await db.batch((b) => b.insertAll(db.outfitItems, rows));
    }
    if (shoe != null) {
      await db
          .into(db.outfitShoes)
          .insert(
            OutfitShoesCompanion.insert(
              outfitId: Value(outfitId),
              shoeId: Value(_dbIdOf(shoe.id)),
              nameSnapshot: shoe.name,
              categorySnapshot: shoe.category,
            ),
          );
    }
  }

  /// 领域 id 形如 `c12` / `s3`；内置配件是 `acc-gloves` 这类，没有数据库行。
  static int? _dbIdOf(String id) =>
      int.tryParse(id.replaceFirst(RegExp(r'^[cs]'), ''));

  static double _rOf(ClothingItem item) =>
      item.rOverride ?? 0.06 + 0.033 * (item.warmth - 1);

  static double _rOfWarmth(int warmth) => 0.06 + 0.033 * (warmth - 1);

  static int _severity(Feedback f) => switch (f) {
    Feedback.veryCold => 2,
    Feedback.slightlyCold => 1,
    Feedback.justRight => 0,
    Feedback.slightlyHot => 1,
    Feedback.veryHot => 2,
  };

  static String _dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

String _guessAccessoryCategory(String name) {
  if (name.contains('袖套')) return 'sleevelet';
  if (name.contains('手套')) return 'gloves';
  if (name.contains('围巾') || name.contains('脖')) return 'scarf';
  if (name.contains('帽')) return 'hat';
  if (name.contains('墨镜') || name.contains('太阳镜')) return 'sunglasses';
  return 'other';
}
