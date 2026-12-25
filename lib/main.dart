import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/startup_prewarm.dart';
import 'data/reminders/reminder_runtime.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 时区 + 通知渠道 + WorkManager 回调。5 秒兜底：初始化失败不能拦着 App 启动。
  try {
    await ReminderRuntime.initialize().timeout(const Duration(seconds: 5));
  } catch (e, st) {
    debugPrint('[R11] reminder runtime init failed: $e\n$st');
  }

  final container = ProviderContainer();
  // 当天已有 cachedFresh 天气缓存时先预热再 runApp，让首帧直接是数据；
  // 预热内部带超时与异常兜底（见 startup_prewarm.dart），不会卡在 splash。
  await prewarmCachedMorning(container);
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const StudentOverviewApp(),
    ),
  );
}
