import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/constants/enums.dart';
import 'tables/api_usage.dart';
import 'tables/config.dart';
import 'tables/outfit.dart';
import 'tables/schedule.dart';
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
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// 测试用：传入 [NativeDatabase.memory()]，跑真实 SQL 而非 mock。
  AppDatabase.forTesting(super.e);

  /// v1 → v2：新增 api_usages（每日接口调用计数）。
  /// v2 → v3：新增 timetable_prefs（导入课表时记下对方的作息时间）。
  /// v3 → v4：课表加周次位图与节次号、作息表加学期开学日与最大周数、
  /// 新增未排课课程表；**v4 不可降级**，升级前会备份 v3 库。
  @override
  int get schemaVersion => 4;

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
          await _backupBeforeV4(dbFile, dir.path);
          return dbFile.path;
        },
      ),
    );

/// v4 迁移前把 v3 库复制成 `app.db.v3.bak`（只在 user_version == 3 时做一次）。
///
/// 直接读 SQLite 文件头 offset 60 的 user_version，避免打开数据库触发迁移。
Future<void> _backupBeforeV4(File dbFile, String dirPath) async {
  try {
    if (!await dbFile.exists()) return;
    final bak = File('$dirPath/app.db.v3.bak');
    if (await bak.exists()) return;
    final raf = await dbFile.open();
    try {
      final header = await raf.read(100);
      if (header.length < 64) return;
      final version = (header[60] << 24) |
          (header[61] << 16) |
          (header[62] << 8) |
          header[63];
      if (version != 3) return;
      await dbFile.copy(bak.path);
    } finally {
      await raf.close();
    }
  } catch (_) {
    // 备份失败不阻断打开；升级失败时用户仍可按「清数据重导」处理。
  }
}
