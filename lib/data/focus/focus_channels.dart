import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// 专注钟的固定通知渠道与通知 id。
///
/// 与 R11「每日总览」（`daily_overview` / 4101）完全分开：专注到点需要高优先级、
/// 系统提示音与震动；每日总览则刻意保持低打扰（Importance.low、静音、不震动）。
const String kFocusChannelId = 'focus_timer';
const String kFocusChannelName = '专注计时';
const String kFocusChannelDescription = '专注与休息到点提醒：带提示音与震动';

/// 专注结束（专注 → 休息）与休息结束的固定通知 id，二者互不覆盖。
const int kFocusEndNotificationId = 4201;
const int kRestEndNotificationId = 4202;

/// 「专注计时」渠道定义。
///
/// - [Importance.high]：才能弹出通知头（heads-up）并响铃，到点不会被折叠成静默条目；
/// - `playSound: true` 且不指定自定义 sound → 走系统默认通知音；
/// - `enableVibration: true` → 由系统按默认节奏震动；`showBadge: true` 允许角标。
///
/// 渠道一旦创建，声音/震动/importance 由用户掌控；后续重复创建不会把用户手动
/// 静音的渠道改回来，诊断里读实际渠道状态来提示用户。
const AndroidNotificationChannel kFocusNotificationChannel =
    AndroidNotificationChannel(
  kFocusChannelId,
  kFocusChannelName,
  description: kFocusChannelDescription,
  importance: Importance.high,
  playSound: true,
  enableVibration: true,
  showBadge: true,
);

/// 创建「专注计时」渠道（Android 8.0+ 才有渠道；本项目 minSdk 26）。
///
/// 失败只记日志不抛：渠道创建失败不该拖垮启动或 R11 每日总览提醒；此时
/// `FocusAlertDiagnostics.channelAvailable` 会是 false，页面会提示用户。
Future<void> createFocusNotificationChannel(
  AndroidFlutterLocalNotificationsPlugin android,
) async {
  try {
    await android.createNotificationChannel(kFocusNotificationChannel);
    debugPrint('[R14] focus notification channel ready: $kFocusChannelId');
  } catch (e) {
    debugPrint('[R14] create focus notification channel failed: $e');
  }
}

/// 专注结束的标题：到点立刻提示进入休息。
String focusEndTitle() => '专注完成';

/// 专注结束的正文；带上本轮休息时长，用户不用回页面也知道歇多久。
String focusEndBody(int restMinutes) => '休息 $restMinutes 分钟，起来活动一下。';

/// 休息结束的标题与正文（固定文案）。
const String kRestEndTitle = '休息结束';
const String kRestEndBody = '准备好了就开始下一轮专注。';
