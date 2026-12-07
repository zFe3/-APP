import 'package:drift/drift.dart';

/// 每日接口调用计数。**必须落库**：放内存变量的话，App 被系统杀掉就清零，
/// 用户切几次后台就能把免费额度刷光。
class ApiUsages extends Table {
  /// 'YYYY-MM-DD'（本地日期）
  TextColumn get day => text()();

  /// 'qweather' | 'openMeteo'
  TextColumn get source => text()();
  IntColumn get calls => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {day, source};
}
