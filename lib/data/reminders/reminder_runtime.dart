import 'package:flutter/foundation.dart';

import 'reminder_background.dart';
import 'reminder_platform.dart';

/// 主 isolate 启动时的一次性初始化：时区 + 通知渠道 + WorkManager 回调。
///
/// 任何一步失败都不该拦住 App 启动；失败会记日志，后续排程再重试。
class ReminderRuntime {
  const ReminderRuntime._();

  static Future<void> initialize() async {
    final platform = PluginReminderPlatform();
    try {
      await platform.initializeNotifications();
    } catch (e, st) {
      debugPrint('[R11] notification init failed: $e\n$st');
    }
    try {
      await platform.initializeWorkManager(
        callbackDispatcher: reminderCallbackDispatcher,
      );
    } catch (e, st) {
      debugPrint('[R11] workmanager init failed: $e\n$st');
    }
  }
}
