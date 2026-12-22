import 'package:drift/drift.dart';

import '../../../core/constants/enums.dart';
import 'weather.dart';

/// 用户偏好。单行表，CHECK (id = 1)。
class UserProfiles extends Table {
  IntColumn get id => integer()();
  TextColumn get tempUnit => text().withDefault(const Constant('C'))();

  /// 个体冷热偏移（℃）。由反馈累积，clamp 在 ±4。
  RealColumn get tempBiasC => real().withDefault(const Constant(0))();
  IntColumn get defaultCityId =>
      integer().nullable().references(Cities, #id, onDelete: KeyAction.setNull)();
  BoolColumn get notifyEnabled => boolean().withDefault(const Constant(false))();
  IntColumn get notifyHour => integer().withDefault(const Constant(7))();
  IntColumn get notifyMinute => integer().withDefault(const Constant(0))();
  TextColumn get algoVersion => text().withDefault(const Constant('v1'))();

  /// 已看过的引导版本（R21）：0 = 新用户还没看过；等于当前版本 = 不再自动弹。
  /// 老库迁移时（v9→v10）视为已看当前版本；仅「新手引导」走完/跳过才写入。
  IntColumn get guideVersion => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK (id = 1)'];
}

/// 算法参数。所有魔法数字集中在这里，调参不改代码，且可导出做 A/B。
class AlgorithmConfigs extends Table {
  IntColumn get id => integer()();
  TextColumn get paramsJson => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK (id = 1)'];
}

/// 反馈校准箱。粗粒度 3 箱冷启动，样本够了细分为 7 箱。
///
/// `rBias` 修正的是**需求热阻**而不是体感温度：用户说"太冷"本质是
/// "这套衣服不够"，直接加 R 更物理，也不会把体感值踢到相邻箱去。
class CalibrationBins extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get level =>
      textEnum<CalibrationLevel>().withDefault(const Constant('coarse'))();
  RealColumn get tempLo => real()();
  RealColumn get tempHi => real()();
  RealColumn get rBias => real().withDefault(const Constant(0))();
  RealColumn get tempBiasC => real().withDefault(const Constant(0))();
  IntColumn get samples => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {level, tempLo, tempHi},
      ];

  @override
  List<String> get customConstraints => ['CHECK (r_bias BETWEEN -2.5 AND 2.5)'];
}

/// 地点微气候。把"综教2 在西山，体感 −2℃、风力 +1 级、强制防风外层"
/// 这类规则从提示词搬进数据，换校区不用改代码。
class MicroclimateZones extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 40)();

  /// JSON 数组，如 ["综教2","综合教学2号楼","西山"]
  TextColumn get matchKeywords => text().withDefault(const Constant('[]'))();
  RealColumn get feelsDelta => real().withDefault(const Constant(0))();
  IntColumn get windScaleDelta =>
      integer().withDefault(const Constant(0))();

  /// 命中时强制作为唯一外层的分类，如 'windbreaker'
  TextColumn get forceOuterCategory => text().nullable()();
  TextColumn get colorHex => text().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {name},
      ];
}
