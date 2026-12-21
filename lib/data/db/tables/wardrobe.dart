import 'package:drift/drift.dart';

import '../../../core/constants/enums.dart';

/// 衣柜：只放上身/下装/外层/配件。鞋在 [Shoes]。
///
/// `warmth` 是用户能理解的 1–10 输入；算法真值 `rValue` 可空，
/// 为空时由 warmth 按 params 里的映射表换算，避免把标定结果硬编码。
class Clothings extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 40)();
  TextColumn get layerRole => textEnum<LayerRole>()();
  TextColumn get sleeve =>
      textEnum<Sleeve>().withDefault(const Constant('long'))();
  TextColumn get category => text().withDefault(const Constant('other'))();
  IntColumn get warmth => integer()();

  /// 等效热阻（clo 量级）。可空 = 用 warmth 映射。
  RealColumn get rValue => real().nullable()();

  /// 防风削弱能力 0–1。冲锋衣高、薄外套中、羽绒低。
  RealColumn get windBlock => real().withDefault(const Constant(0))();
  BoolColumn get waterproof => boolean().withDefault(const Constant(false))();
  TextColumn get imagePath => text().nullable()();
  TextColumn get color => text().nullable()();
  IntColumn get formality =>
      integer().withDefault(const Constant(2))();
  TextColumn get activityTags =>
      text().withDefault(const Constant('[]'))();
  TextColumn get status =>
      textEnum<WearStatus>().withDefault(const Constant('available'))();

  /// 洗衣时刻：NULL = 还在脏衣篓「清洗中」；非空 = 已洗完、正在晾晒。
  ///
  /// 只与 `status=laundry` 搭配使用；到期结算后清回 NULL，回到可穿。
  DateTimeColumn get laundryDoneAt => dateTime().nullable()();

  /// 该件晾干天数；NULL = 默认 2 天。
  IntColumn get dryDays => integer().nullable()();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  DateTimeColumn get lastWornAt => dateTime().nullable()();
  IntColumn get wornCount => integer().withDefault(const Constant(0))();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  // 用表级 CHECK 而非列级 check()：列级写法会自引用 getter（recursive_getters），
  // 且会让 drift_dev 解析失败。
  @override
  List<String> get customConstraints => ['CHECK (warmth BETWEEN 1 AND 10)'];
}

/// 鞋柜：独立于衣柜。属性集与决策逻辑都不同（透气/防滑/活动标签，
/// 且是硬约束优先而非连续打分）。
class Shoes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 40)();
  TextColumn get category =>
      textEnum<ShoeCategory>().withDefault(const Constant('other'))();
  IntColumn get warmth => integer().withDefault(const Constant(4))();
  IntColumn get breathability => integer().withDefault(const Constant(3))();
  BoolColumn get waterproof => boolean().withDefault(const Constant(false))();
  IntColumn get soleGrip => integer().withDefault(const Constant(3))();
  IntColumn get formality => integer().withDefault(const Constant(2))();
  TextColumn get activityTags =>
      text().withDefault(const Constant('["daily"]'))();
  TextColumn get imagePath => text().nullable()();
  TextColumn get status =>
      textEnum<WearStatus>().withDefault(const Constant('available'))();
  DateTimeColumn get laundryDoneAt => dateTime().nullable()();
  IntColumn get dryDays => integer().nullable()();
  DateTimeColumn get lastWornAt => dateTime().nullable()();
  IntColumn get wornCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  List<String> get customConstraints => [
        'CHECK (warmth BETWEEN 1 AND 10)',
        'CHECK (breathability BETWEEN 1 AND 5)',
        'CHECK (sole_grip BETWEEN 1 AND 5)',
      ];
}
