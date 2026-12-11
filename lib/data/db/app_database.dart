import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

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
  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(apiUsages);
          }
          if (from < 3) {
            await m.createTable(timetablePrefs);
          }
        },
        beforeOpen: (details) async {
          // PRAGMA 是连接级的，必须每次打开都设，建表处的声明不管用
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}

QueryExecutor _openConnection() => driftDatabase(name: 'student_overview');
