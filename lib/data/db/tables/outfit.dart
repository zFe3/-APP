import 'package:drift/drift.dart';

import '../../../core/constants/enums.dart';
import 'wardrobe.dart';
import 'weather.dart';

/// 一次推荐 = 一份穿搭方案。每天一条（单城市产品模型）。
class Outfits extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// 'YYYY-MM-DD'，用文本便于去重与按日查询
  TextColumn get briefDate => text()();
  IntColumn get cityId =>
      integer().nullable().references(Cities, #id, onDelete: KeyAction.setNull)();
  TextColumn get cityName => text()();
  IntColumn get weatherId =>
      integer().nullable().references(WeatherSnapshots, #id, onDelete: KeyAction.setNull)();

  /// 需求热阻与供给热阻，是算法唯一可断言的数值链
  RealColumn get rNeed => real()();
  RealColumn get rWear => real()();
  RealColumn get misfit => real()();
  RealColumn get score => real()();

  /// 命中/否决了哪些约束、各项得分、被哪个分箱偏移修正过
  TextColumn get reasonJson => text().nullable()();

  TextColumn get feedback => textEnum<Feedback>().nullable()();
  IntColumn get feedbackSeverity =>
      integer().withDefault(const Constant(0))();
  DateTimeColumn get feedbackAt => dateTime().nullable()();
  BoolColumn get isManual => boolean().withDefault(const Constant(false))();
  BoolColumn get confirmed => boolean().withDefault(const Constant(false))();
  TextColumn get algoVersion => text().withDefault(const Constant('v1'))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {briefDate},
      ];
}

/// 套装明细。冗余快照字段，保证衣物被删/改名后历史晨报仍可读。
class OutfitItems extends Table {
  IntColumn get outfitId =>
      integer().references(Outfits, #id, onDelete: KeyAction.cascade)();
  TextColumn get slot => textEnum<ClothingSlot>()();
  IntColumn get layer => integer().withDefault(const Constant(0))();
  IntColumn get clothingId =>
      integer().nullable().references(Clothings, #id, onDelete: KeyAction.setNull)();
  TextColumn get nameSnapshot => text()();
  IntColumn get warmthSnapshot => integer()();
  RealColumn get rSnapshot => real().nullable()();
  TextColumn get imageSnapshot => text().nullable()();
  TextColumn get reasonJson => text().nullable()();

  @override
  Set<Column> get primaryKey => {outfitId, slot, layer};
}

/// 一套穿搭只有一双鞋。一对一关系用独立表，避免 outfit_item 变成多态外键。
class OutfitShoes extends Table {
  IntColumn get outfitId =>
      integer().references(Outfits, #id, onDelete: KeyAction.cascade)();
  IntColumn get shoeId =>
      integer().nullable().references(Shoes, #id, onDelete: KeyAction.setNull)();
  TextColumn get nameSnapshot => text()();
  TextColumn get categorySnapshot => text()();
  TextColumn get imageSnapshot => text().nullable()();

  /// 命中的硬约束（体育课 / 防水 / 透气排除）
  TextColumn get reasonJson => text().nullable()();

  @override
  Set<Column> get primaryKey => {outfitId};
}
