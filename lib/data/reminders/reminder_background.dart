import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';

import '../datasources/weather/weather_clients.dart';
import '../db/app_database.dart';
import '../repositories/weather_repository.dart';
import '../weather_service.dart';
import 'daily_reminder_service.dart';
import 'reminder_platform.dart';

/// WorkManager 后台入口。必须是顶层函数并带 `vm:entry-point`，
/// 否则 release 构建里回调会被裁掉。
///
/// 这个 isolate 里不能复用主 isolate 的 Riverpod 容器；Drift 库在后台
/// 重新打开（同一 SQLite 文件），通知插件与 secure storage 由 FlutterEngine
/// 的插件注册表提供。先做可行性验证，真机日志里能看到 Drift 是否成功打开。
@pragma('vm:entry-point')
void reminderCallbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    if (taskName != kPrefetchTaskName) {
      debugPrint('[R11] background unknown task=$taskName');
      return true;
    }
    return runDailyPrefetchTask();
  });
}

/// 实际执行一次清晨预取。独立成函数便于日志定位与后续测试/调试。
Future<bool> runDailyPrefetchTask() async {
  final started = DateTime.now();
  debugPrint('[R11] background prefetch start at=${started.toIso8601String()}');
  AppDatabase? db;
  try {
    final platform = PluginReminderPlatform();
    await platform.initializeNotifications();

    // 后台 isolate 重新打开同一个 Drift 库。
    db = AppDatabase();
    final service = DailyReminderService(
      db: db,
      weatherRepository: WeatherRepository(
        db: db,
        service: WeatherService(reference: OpenMeteoClient()),
      ),
      platform: platform,
    );
    final outcome = await service.prefetchAndReschedule();
    final elapsed = DateTime.now().difference(started).inMilliseconds;
    debugPrint(
      '[R11] background prefetch done elapsed=${elapsed}ms '
      'disabled=${outcome.disabled} stale=${outcome.stale} '
      'exact=${outcome.exact} weather=${outcome.weatherStatus?.name} '
      'title=${outcome.title}',
    );
    return true;
  } catch (e, st) {
    debugPrint('[R11] background prefetch failed: $e\n$st');
    return false;
  } finally {
    try {
      await db?.close();
    } catch (e) {
      debugPrint('[R11] background db close failed: $e');
    }
  }
}
