import 'package:drift/drift.dart';

/// 一次专注（番茄）记录。时间字段统一存 **epoch 毫秒**（本地时间语义，跨时区不参与计算）。
///
/// 生命周期：
/// - 开始专注时插入一行：`completed=false`、`ended_at` 为空；
/// - 专注到点：写 `completed=true` + `ended_at`（实际到点时间，不是写库时间）；
/// - 中途重置 / 退出 / 暂停后放弃：写 `completed=false` + `ended_at`；
/// - 进程被杀来不及收口：留下一行 `completed=false, ended_at IS NULL`，下次
///   [startSession] 会把它按开始时间收口；今日统计只认 `completed=true`，不会被污染。
/// - **休息段不入表**；休息时长只作为专注记录的 `planned_minutes` 之外的状态。
class FocusSessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get startedAt => integer()();
  IntColumn get endedAt => integer().nullable()();
  IntColumn get plannedMinutes => integer()();
  BoolColumn get completed => boolean().withDefault(const Constant(false))();
  IntColumn get createdAt => integer()();

  @override
  List<String> get customConstraints => [
        'CHECK (planned_minutes BETWEEN 1 AND 120)',
      ];
}

/// 专注时长偏好（单行表）。默认 25 分钟专注 + 5 分钟休息，用户可自定义，
/// 重启后保留。只存两段时长，不存运行态——运行态在内存里，真相是结束时间戳。
///
/// 说明：R14 计划的数据层只列了 `focus_sessions`；这张单行表是为了让
/// 「专注 1–120 / 休息 1–60 可自定义」在重开 App 后仍然生效（不碰任何旧表）。
class FocusPrefs extends Table {
  IntColumn get id => integer()();
  IntColumn get focusMinutes => integer().withDefault(const Constant(25))();
  IntColumn get restMinutes => integer().withDefault(const Constant(5))();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
        'CHECK (id = 1)',
        'CHECK (focus_minutes BETWEEN 1 AND 120)',
        'CHECK (rest_minutes BETWEEN 1 AND 60)',
      ];
}
