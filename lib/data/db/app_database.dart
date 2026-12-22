import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/constants/enums.dart';
import '../../core/constants/guide_versions.dart';
import 'tables/api_usage.dart';
import 'tables/config.dart';
import 'tables/focus_session.dart';
import 'tables/outfit.dart';
import 'tables/outfit_lock.dart';
import 'tables/schedule.dart';
import 'tables/todo.dart';
import 'tables/wardrobe.dart';
import 'tables/weather.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  // 衣柜 / 鞋柜
  Clothings,
  Shoes,
  // 天气 / 地点
  Cities,
  WeatherSnapshots,
  // 穿搭
  Outfits,
  OutfitItems,
  OutfitShoes,
  OutfitLocks,
  // 课表 / 微气候
  ScheduleSlots,
  TimetablePrefs,
  UnscheduledCourses,
  MicroclimateZones,
  // 配置与校准
  UserProfiles,
  AlgorithmConfigs,
  CalibrationBins,
  // 配额计数
  ApiUsages,
  // 待办
  Todos,
  // 专注钟
  FocusSessions,
  FocusPrefs,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// 测试用：传入 [NativeDatabase.memory()]，跑真实 SQL 而非 mock。
  AppDatabase.forTesting(super.e);

  /// v1 → v2：新增 api_usages（每日接口调用计数）。
  /// v2 → v3：新增 timetable_prefs（导入课表时记下对方的作息时间）。
  /// v3 → v4：课表加周次位图与节次号、作息表加学期开学日与最大周数、
  /// 新增未排课课程表；**v4 不可降级**，升级前会备份 v3 库。
  /// v4 → v5：新增 `todos` 待办表；**v5 不可降级**，升级前会备份 v4 库。
  /// v5 → v6：新增 `focus_sessions`（专注记录）与 `focus_prefs`（专注/休息时长
  /// 偏好单行表）；**v6 不可降级**，升级前会备份 v5 库（`app.db.v5.bak`）。
  /// v6 → v7：`todos` 加 `start_at`（可空，NULL = 立即生效；旧数据不回填）；
  /// **v7 不可降级**，升级前会备份 v6 库（`app.db.v6.bak`）。
  /// v7 → v8：`clothings` / `shoes` 各加 `laundry_done_at`（NULL = 清洗中，
  /// 非空 = 已洗完时刻）与 `dry_days`（NULL = 默认 2 天）；旧数据两列均为
  /// NULL，**v8 不可降级**，升级前会备份 v7 库（`app.db.v7.bak`）。
  /// v8 → v9：新增 `outfit_locks`（今日锁定快照，`brief_date` 唯一）；旧表
  /// 结构不动，**v9 不可降级**，升级前会备份 v8 库（`app.db.v8.bak`）。
  /// v9 → v10：`user_profiles` 加 `guide_version`（INTEGER NOT NULL DEFAULT 0，
  /// 已看过的引导版本）；迁移时旧用户视为「已看当前版本」，不自动弹全屏；
  /// 旧表旧数据不动（仅加列），**v10 不可降级**，升级前备份 v9 库（`app.db.v9.bak`）。
  @override
  int get schemaVersion => 10;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2 && to >= 2) {
            await m.createTable(apiUsages);
          }
          if (from < 3 && to >= 3) {
            await m.createTable(timetablePrefs);
          }
          if (from < 4 && to >= 4) {
            await m.addColumn(scheduleSlots, scheduleSlots.weeksMask);
            await m.addColumn(scheduleSlots, scheduleSlots.fromPeriod);
            await m.addColumn(scheduleSlots, scheduleSlots.toPeriod);
            if (from >= 3) {
              await m.addColumn(timetablePrefs, timetablePrefs.semesterStart);
              await m.addColumn(timetablePrefs, timetablePrefs.maxWeek);
            }
            await m.createTable(unscheduledCourses);
            await customStatement(
              'UPDATE schedule_slots SET weeks_mask = 0 '
              'WHERE weeks_mask IS NULL',
            );
          }
          if (from < 5 && to >= 5) {
            await m.createTable(todos);
          }
          if (from < 6 && to >= 6) {
            await m.createTable(focusSessions);
            await m.createTable(focusPrefs);
          }
          // 更老的库没有 todos 表，v5 这一步会按当前表结构建表（已含 start_at），
          // 不能再 addColumn；只有原本已有 todos 的 v5/v6 库才需要补这一列。
          if (from >= 5 && from < 7 && to >= 7) {
            await m.addColumn(todos, todos.startAt);
          }
          if (from < 8 && to >= 8) {
            await m.addColumn(clothings, clothings.laundryDoneAt);
            await m.addColumn(clothings, clothings.dryDays);
            await m.addColumn(shoes, shoes.laundryDoneAt);
            await m.addColumn(shoes, shoes.dryDays);
          }
          if (from < 9 && to >= 9) {
            await m.createTable(outfitLocks);
          }
          if (from < 10 && to >= 10) {
            await m.addColumn(userProfiles, userProfiles.guideVersion);
            // 老用户升级：视为已看过当前版本的引导，不自动弹全屏。
            await customStatement(
              'UPDATE user_profiles SET guide_version = $kCurrentGuideVersion',
            );
          }
        },
        beforeOpen: (details) async {
          // PRAGMA 是连接级的，必须每次打开都设，建表处的声明不管用
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}

QueryExecutor _openConnection() => driftDatabase(
      name: 'student_overview',
      native: DriftNativeOptions(
        databasePath: () async {
          final dir = await getApplicationDocumentsDirectory();
          final dbFile = File('${dir.path}/student_overview.sqlite');
          await backupDatabaseBeforeMigration(dbFile, dir.path);
          return dbFile.path;
        },
      ),
    );

/// 迁移前按旧库的 `user_version` 复制成 `app.db.v{N}.bak`（每个版本只备份一次）。
///
/// 直接读 SQLite 文件头 offset 60 的 user_version，避免打开数据库触发迁移。
/// 例如 v9 → v10 升级前生成 `app.db.v9.bak`；v4 → v5 仍是 `app.db.v4.bak`。
/// 备份失败不阻断打开；升级失败时用户仍可按「清数据重导」处理。
Future<void> backupDatabaseBeforeMigration(
  File dbFile,
  String dirPath, {
  int targetVersion = 10,
}) async {
  try {
    if (!await dbFile.exists()) return;
    final version = await _readUserVersion(dbFile);
    if (version == null || version < 1 || version >= targetVersion) return;
    final bak = File('$dirPath/app.db.v$version.bak');
    if (await bak.exists()) return;
    await dbFile.copy(bak.path);
  } catch (_) {
    // 备份失败不阻断打开。
  }
}

Future<int?> _readUserVersion(File dbFile) async {
  final raf = await dbFile.open();
  try {
    final header = await raf.read(100);
    if (header.length < 64) return null;
    return (header[60] << 24) |
        (header[61] << 16) |
        (header[62] << 8) |
        header[63];
  } finally {
    await raf.close();
  }
}
