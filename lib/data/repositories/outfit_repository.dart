import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/constants/enums.dart';
import '../../domain/models.dart';
import '../../domain/outfit_service.dart';
import '../db/app_database.dart';

/// 一条落库的推荐（只保留这一轮要用的字段）。
class OutfitLog {
  const OutfitLog({
    required this.id,
    required this.rNeed,
    required this.rWear,
    this.feedback,
  });

  final int id;
  final double rNeed;
  final double rWear;
  final Feedback? feedback;
}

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
  }) async {
    final key = _dateKey(day);
    final existing = await today(key);
    final sameOutfit = existing != null &&
        (existing.rNeed - rec.solution.rNeed).abs() < 0.0005 &&
        (existing.rWear - rec.solution.rWear).abs() < 0.0005;

    final id = await db.transaction(() async {
      final outfitId = await _upsertOutfit(
        key: key,
        rec: rec,
        cityName: cityName,
        cityId: cityId,
        preserveFeedback: sameOutfit ? existing.id : null,
      );
      await (db.delete(db.outfitItems)
            ..where((t) => t.outfitId.equals(outfitId)))
          .go();
      await (db.delete(db.outfitShoes)
            ..where((t) => t.outfitId.equals(outfitId)))
          .go();
      await _insertItems(outfitId, rec.solution);
      await _insertShoe(outfitId, rec);
      return outfitId;
    });
    return id;
  }

  Future<OutfitLog?> today([String? dateKey]) {
    final key = dateKey ?? _dateKey(DateTime.now());
    return (db.select(db.outfits)..where((t) => t.briefDate.equals(key)))
        .getSingleOrNull()
        .then((row) => row == null
            ? null
            : OutfitLog(
                id: row.id,
                rNeed: row.rNeed,
                rWear: row.rWear,
                feedback: row.feedback,
              ));
  }

  /// 记一条反馈，顺手把这个温度箱的需求偏置往正确方向挪一格。
  Future<void> recordFeedback({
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
    await _nudgeBin(feelsC, feedback);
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

  Future<void> _nudgeBin(double feelsC, Feedback feedback) async {
    final (lo, hi) = _binRange(feelsC);
    final bin = await _binOf(feelsC);
    final now = DateTime.now();
    final prev = bin?.rBias ?? 0;
    final samples = (bin?.samples ?? 0) + 1;

    // 单次改变很小：一次「有点冷」不该让明天的推荐多穿一件羽绒。
    final delta = switch (feedback) {
      Feedback.veryCold => 0.06,
      Feedback.slightlyCold => 0.03,
      Feedback.justRight => -prev * 0.2, // 说正好就慢慢回到中性
      Feedback.slightlyHot => -0.03,
      Feedback.veryHot => -0.06,
    };
    final next = (prev + delta).clamp(-maxBias, maxBias).toDouble();

    if (bin == null) {
      await db.into(db.calibrationBins).insert(
            CalibrationBinsCompanion.insert(
              tempLo: lo,
              tempHi: hi,
              updatedAt: now,
              level: const Value(CalibrationLevel.coarse),
              rBias: Value(next),
              samples: Value(samples),
            ),
          );
      return;
    }
    await (db.update(db.calibrationBins)..where((t) => t.id.equals(bin.id)))
        .write(CalibrationBinsCompanion(
      rBias: Value(next),
      samples: Value(samples),
      updatedAt: Value(now),
    ));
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
    required int? preserveFeedback,
  }) async {
    final now = DateTime.now();
    final existing = await (db.select(db.outfits)
          ..where((t) => t.briefDate.equals(key)))
        .getSingleOrNull();
    final s = rec.solution;

    if (existing == null) {
      return db.into(db.outfits).insert(OutfitsCompanion.insert(
            briefDate: key,
            cityId: Value(cityId),
            cityName: cityName,
            rNeed: s.rNeed,
            rWear: s.rWear,
            misfit: s.misfit,
            score: s.score,
            reasonJson: Value(jsonEncode(s.reasons)),
            algoVersion: Value(algoVersion),
            createdAt: now,
          ));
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
        feedback: keepFeedback ? const Value.absent() : const Value(null),
        feedbackAt: keepFeedback ? const Value.absent() : const Value(null),
        feedbackSeverity:
            keepFeedback ? const Value.absent() : const Value(0),
      ),
    );
    return existing.id;
  }

  Future<void> _insertItems(int outfitId, OutfitSolution s) async {
    final rows = <OutfitItemsCompanion>[];
    void add(ClothingItem? item, ClothingSlot slot, int layer) {
      if (item == null) return;
      rows.add(OutfitItemsCompanion.insert(
        outfitId: outfitId,
        slot: slot,
        layer: Value(layer),
        clothingId: Value(_dbIdOf(item.id)),
        nameSnapshot: item.name,
        warmthSnapshot: item.warmth,
        rSnapshot: Value(_rOf(item)),
      ));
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
    await db.into(db.outfitShoes).insert(OutfitShoesCompanion.insert(
          outfitId: Value(outfitId),
          shoeId: Value(_dbIdOf(shoe.id)),
          nameSnapshot: shoe.name,
          categorySnapshot: shoe.category.name,
        ));
  }

  /// 领域 id 形如 `c12` / `s3`；内置配件是 `acc-gloves` 这类，没有数据库行。
  static int? _dbIdOf(String id) => int.tryParse(id.replaceFirst(RegExp(r'^[cs]'), ''));

  static double _rOf(ClothingItem item) =>
      item.rOverride ?? 0.06 + 0.033 * (item.warmth - 1);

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
