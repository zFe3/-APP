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

  /// 周次位图：bit0 = 第 1 周；0 = 每周都上（截图导入 = 0，PDF 导入按实际周次）
  IntColumn get weeksMask => integer().withDefault(const Constant(0))();

  /// PDF/手动选择的第几节到第几节；NULL 时回退按 startMin/endMin 反推
  IntColumn get fromPeriod => integer().nullable()();
  IntColumn get toPeriod => integer().nullable()();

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

/// 课表作息：第 N 节几点到几点。
///
/// 每所学校作息不一样（有的 8:00 上课，有的 8:30，一节课 40 还是 45 分钟），
/// 所以导入截图时把图左侧写的时间连同节次一起存下来，
/// 课表左边那一列就按这个显示，不再套本机默认作息。
class TimetablePrefs extends Table {
  IntColumn get id => integer()();

  /// JSON 数组：[{"i":1,"s":510,"e":550}, …]
  TextColumn get periodsJson => text().withDefault(const Constant('[]'))();

  /// 学期开学日（yyyy-MM-dd），用于把「今天」换算成第几周；截图导入可为空。
  TextColumn get semesterStart => text().nullable()();

  /// 这学期的最大周数（PDF 周次列数）；空则界面按 18 周兜底。
  IntColumn get maxWeek => integer().nullable()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK (id = 1)'];
}

/// 没有排课时间的课程（PDF 注释列里有、周次格子里没有），
/// 放在周次切换的「未排课」页，不进课表格子。
class UnscheduledCourses extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();

  /// 学分/学时原文，如 `32.0/2.0`；没有就空串。
  TextColumn get credits => text().withDefault(const Constant(''))();
}
