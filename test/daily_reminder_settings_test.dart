import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/reminders/reminder_platform.dart';
import 'package:student_overview/data/reminders/reminder_settings_repository.dart';
import 'package:student_overview/domain/reminder_settings.dart';
import 'package:student_overview/features/settings/settings_page.dart';

import 'support/reminder_fakes.dart';

void main() {
  late AppDatabase db;
  late FakeReminderPlatform platform;
  late FakeCredentialStore credentials;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await db.customStatement('PRAGMA foreign_keys = ON');
    platform = FakeReminderPlatform();
    credentials = FakeCredentialStore();
    await seedProfileAndCity(db, notifyEnabled: false);
    await seedDemoWardrobe(db);
  });

  tearDown(() => db.close());

  Future<void> pumpSettings(WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dbProvider.overrideWithValue(db),
          credentialStoreProvider.overrideWithValue(credentials),
          reminderPlatformProvider.overrideWithValue(platform),
        ],
        child: const MaterialApp(home: SettingsPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('默认关闭、默认 07:00 / 06:40；打开后申请权限并排程，关闭后取消',
      (tester) async {
    await pumpSettings(tester);

    final card = find.byKey(const ValueKey('daily-reminder-card'));
    expect(card, findsOneWidget);
    expect(
      tester
          .widget<Switch>(find.byKey(const ValueKey('daily-reminder-switch')))
          .value,
      isFalse,
    );
    expect(find.text('07:00'), findsOneWidget);
    // 权限明细收进「提醒权限」弹层：先点组头入口打开弹层再断言。
    expect(
      find.byKey(const ValueKey('settings-reminder-permissions')),
      findsNothing,
      reason: '权限明细默认收在弹层内',
    );
    expect(find.textContaining('06:40'), findsNothing, reason: '预取时间说明在弹层内');
    await tapVisible(
      tester,
      find.byKey(const ValueKey('reminder-permissions-open')),
    );
    expect(
      find.byKey(const ValueKey('settings-reminder-permissions')),
      findsOneWidget,
    );
    expect(find.textContaining('06:40'), findsWidgets);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('reminder-permission-notification')),
        matching: find.text('已授权'),
      ),
      findsOneWidget,
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey('settings-reminder-permissions-close')),
    );
    expect(
      find.byKey(const ValueKey('settings-reminder-permissions')),
      findsNothing,
    );

    await tapVisible(
        tester, find.byKey(const ValueKey('daily-reminder-switch')));
    expect(
      (await ReminderSettingsRepository(db).read()).enabled,
      isTrue,
    );
    expect(
      tester
          .widget<Switch>(find.byKey(const ValueKey('daily-reminder-switch')))
          .value,
      isTrue,
    );
    expect(platform.calls, contains('requestNotificationsPermission'));
    expect(platform.calls, contains('requestExactAlarmsPermission'));
    expect(platform.calls, contains('scheduleDaily'));
    expect(platform.calls, contains('replacePrefetchWork'));
    expect(platform.pending, isTrue);
    expect(platform.workFirstRun!.hour, 6);
    expect(platform.workFirstRun!.minute, 40);
    expect(platform.last.when.hour, 7);
    expect(platform.last.when.minute, 0);
    expect(find.textContaining('每日提醒已开启'), findsOneWidget);

    // 等第一条 SnackBar 自动消失，避免第二条被 ScaffoldMessenger 排队。
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tapVisible(
        tester, find.byKey(const ValueKey('daily-reminder-switch')));
    expect(
      (await ReminderSettingsRepository(db).read()).enabled,
      isFalse,
    );
    expect(platform.pending, isFalse);
    expect(platform.workScheduled, isFalse);
    expect(platform.cancelDailyCalls, 1);
    expect(platform.cancelWorkCalls, 1);
    expect(find.textContaining('每日提醒已关闭'), findsOneWidget);
  });

  testWidgets('改时间：中文时间选择器 → 持久化 → 重排通知与预取', (tester) async {
    await ReminderSettingsRepository(db).write(
      const ReminderSettings(enabled: true, hour: 7, minute: 0),
    );
    await pumpSettings(tester);

    await tapVisible(
        tester, find.byKey(const ValueKey('daily-reminder-time')));
    expect(find.text('选择通知时间'), findsOneWidget);
    final fields = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(TextField),
    );
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.at(0), '08');
    await tester.enterText(fields.at(1), '30');
    await tester.pumpAndSettle();

    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();

    final saved = await ReminderSettingsRepository(db).read();
    expect(saved.hour, 8);
    expect(saved.minute, 30);
    expect(platform.last.when.hour, 8);
    expect(platform.last.when.minute, 30);
    expect(platform.workFirstRun!.hour, 8);
    expect(platform.workFirstRun!.minute, 10);
    expect(platform.replaceWorkCalls, 1);
    expect(find.textContaining('提醒时间已改为 08:30'), findsOneWidget);
  });

  testWidgets('Android 10：精确闹钟显示无需授权，华为电池优化/自启动可跳转',
      (tester) async {
    platform.permissions = const ReminderPermissionState(
      notificationsEnabled: true,
      exactAlarmsAllowed: true,
      requiresExactAlarmPermission: false,
      androidSdkInt: 29,
    );
    await pumpSettings(tester);

    // 权限明细在「提醒权限」弹层：先点组头入口；旧 key 不在页面上。
    expect(find.text('无需额外授权（Android 10 及以下）'), findsNothing);
    expect(
      find.byKey(const ValueKey('reminder-battery-optimization')),
      findsNothing,
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey('reminder-permissions-open')),
    );
    expect(find.text('无需额外授权（Android 10 及以下）'), findsOneWidget);
    expect(find.byKey(const ValueKey('reminder-exact-alarm-settings')),
        findsNothing);

    await tapVisible(
        tester, find.byKey(const ValueKey('reminder-battery-optimization')));
    expect(platform.calls, contains('openBatteryOptimizationSettings'));

    await tapVisible(tester, find.byKey(const ValueKey('reminder-autostart')));
    expect(platform.calls, contains('openAutoStartSettings'));
  });

  testWidgets('Android 13+ 未授权：显示「未授权，去开启」与精确闹钟降级警告，可去授权',
      (tester) async {
    await ReminderSettingsRepository(db).write(
      const ReminderSettings(enabled: true, hour: 7, minute: 0),
    );
    platform.permissions = const ReminderPermissionState(
      notificationsEnabled: false,
      exactAlarmsAllowed: false,
      requiresExactAlarmPermission: true,
      androidSdkInt: 33,
    );
    await pumpSettings(tester);

    // 页面只显示真实状态的组头/行副文提示；权限行在弹层内。
    expect(find.text('未授权，去开启'), findsNothing, reason: '权限行在弹层内');
    expect(
      find.text('通知权限未授权，点「提醒权限」去开启 · 精确闹钟未授权，可能晚几分钟'),
      findsOneWidget,
      reason: '组头提示应来自真实权限状态',
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey('reminder-permissions-open')),
    );
    expect(
      find.byKey(const ValueKey('settings-reminder-permissions')),
      findsOneWidget,
    );
    expect(find.text('未授权，去开启'), findsOneWidget);
    expect(find.text('未授权精确闹钟，可能晚几分钟'), findsOneWidget);
    expect(find.textContaining('提醒已开启，但通知权限未授权'), findsOneWidget);
    expect(find.textContaining('将降级为不精确'), findsOneWidget);

    await tapVisible(tester,
        find.byKey(const ValueKey('reminder-notification-settings')));
    expect(platform.calls, contains('openNotificationSettings'));

    await tapVisible(
        tester, find.byKey(const ValueKey('reminder-exact-alarm-settings')));
    expect(platform.calls, contains('requestExactAlarmsPermission'));
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('reminder-permission-exact')),
        matching: find.text('已授权'),
      ),
      findsOneWidget,
    );
    expect(platform.scheduled, isNotEmpty, reason: '授权后按精确模式重排');
    expect(find.text('精确闹钟已授权'), findsOneWidget);
  });

  testWidgets('拒绝通知权限：不崩、开关保持开启、设置页显示未授权并提示去开启',
      (tester) async {
    platform.permissions = const ReminderPermissionState(
      notificationsEnabled: false,
      exactAlarmsAllowed: true,
      requiresExactAlarmPermission: true,
      androidSdkInt: 33,
    );
    platform.requestNotificationsResult = false;
    await pumpSettings(tester);

    await tapVisible(
        tester, find.byKey(const ValueKey('daily-reminder-switch')));
    expect(
      tester
          .widget<Switch>(find.byKey(const ValueKey('daily-reminder-switch')))
          .value,
      isTrue,
    );
    expect((await ReminderSettingsRepository(db).read()).enabled, isTrue);
    // SnackBar 提示与排程先断言；权限明细在弹层内，再开弹层确认未授权状态。
    expect(find.text('已开启，但通知权限未授权：请点「去开启」'), findsOneWidget);
    expect(platform.calls, contains('scheduleDaily'));
    await tapVisible(
      tester,
      find.byKey(const ValueKey('reminder-permissions-open')),
    );
    expect(
      find.byKey(const ValueKey('settings-reminder-permissions')),
      findsOneWidget,
    );
    expect(find.text('未授权，去开启'), findsOneWidget);
    expect(find.textContaining('提醒已开启，但通知权限未授权'), findsOneWidget);
  });
}
