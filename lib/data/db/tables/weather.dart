import 'package:drift/drift.dart';

import '../../../core/constants/enums.dart';

class Cities extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 40)();
  TextColumn get admArea => text().nullable()();
  RealColumn get latitude => real()();
  RealColumn get longitude => real()();
  TextColumn get timezone =>
      text().withDefault(const Constant('Asia/Shanghai'))();

  /// 和风 GeoAPI 的 Location ID，可空。
  TextColumn get remoteId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {remoteId},
      ];
}

/// 天气快照。同时是缓存与历史，支持夜间预取次日。
///
/// 双源策略落地处：`feelsRef` / `feelsQw` 都保留，`feelsUsed` 是真正参与
/// 计算的温度，`sourceDelta` 是两源分歧（也是"天气不确定性"信号）。
class WeatherSnapshots extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get cityId =>
      integer().references(Cities, #id, onDelete: KeyAction.cascade)();

  /// 预报目标日 00:00（本地时间）
  DateTimeColumn get observedFor => dateTime()();
  DateTimeColumn get fetchedAt => dateTime()();
  TextColumn get source => textEnum<WeatherSource>()();
  TextColumn get confidence =>
      textEnum<Confidence>().withDefault(const Constant('high'))();

  RealColumn get tempMin => real().nullable()();
  RealColumn get tempMax => real().nullable()();

  /// Open-Meteo 的 apparent_temperature
  RealColumn get feelsRef => real().nullable()();

  /// 和风天气的 feelsLike
  RealColumn get feelsQw => real().nullable()();

  /// 参与计算的体感：|Δ气温| ≤ gate 时取两源均值，否则回退主源
  RealColumn get feelsUsed => real().nullable()();

  /// |feelsRef − feelsQw|
  RealColumn get sourceDelta => real().nullable()();

  RealColumn get humidity => real().nullable()();
  RealColumn get windSpeed => real().nullable()();
  IntColumn get windScale => integer().nullable()();
  RealColumn get precipProb => real().nullable()();
  RealColumn get precipMm => real().nullable()();
  RealColumn get uvIndex => real().nullable()();
  TextColumn get condCode => text().nullable()();
  TextColumn get condText => text().nullable()();

  /// 逐小时数组（用于曲线绘制与白天均值聚合）
  TextColumn get hourlyJson => text().nullable()();
  TextColumn get rawJson => text().nullable()();
  BoolColumn get isStale => boolean().withDefault(const Constant(false))();

  @override
  List<Set<Column>> get uniqueKeys => [
        {cityId, observedFor, source},
      ];
}
