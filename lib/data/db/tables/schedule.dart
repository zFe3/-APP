import 'package:drift/drift.dart';

import '../../../core/constants/enums.dart';
import 'config.dart';

/// 课表。最小够用版：只为回答"今天有没有体育课/正式场合"，
/// 完整课表模块属于后续阶段。
class ScheduleSlots extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// ISO：1 = 周一 … 7 = 周日
  IntColumn get weekday => integer()();
  IntColumn get startMin => integer()();
  IntColumn get endMin => integer()();
  TextColumn get title => text()();
  TextColumn get activity =>
      textEnum<Activity>().withDefault(const Constant('lesson'))();
  IntColumn get zoneId => integer()
      .nullable()
      .references(MicroclimateZones, #id, onDelete: KeyAction.setNull)();
  TextColumn get locationText => text().nullable()();

  /// 学期周次范围，用于"第 12–14 周"这类差异周
  IntColumn get weekFrom => integer().withDefault(const Constant(1))();
  IntColumn get weekTo => integer().withDefault(const Constant(18))();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();

  @override
  List<Set<Column>> get uniqueKeys => [
        {weekday, startMin, title, weekFrom},
      ];

  @override
  List<String> get customConstraints => [
        'CHECK (weekday BETWEEN 1 AND 7)',
        'CHECK (start_min BETWEEN 0 AND 1439)',
        'CHECK (end_min BETWEEN 0 AND 1439)',
        'CHECK (end_min > start_min)',
      ];
}
