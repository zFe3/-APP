import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/features/guide/guide_controller.dart';
import 'package:student_overview/features/help/help_center_page.dart';
import 'package:student_overview/features/settings/settings_page.dart';

import 'support/reminder_fakes.dart';

/// R21 W4：设置页帮助入口。
///
/// 覆盖：
/// - AppBar 有「?」帮助按钮（`app-help-button`），点击弹出设置页帮助弹层
///   （`page-help-sheet`，标题「设置怎么用」），可关闭；
/// - 「新手引导」tile 触发 `guideControllerProvider.startReplay()`
///   （stepIndex=0 / replay=true；本测试无引导宿主，只验状态）；
/// - 「使用帮助」tile push 出 `HelpCenterPage`。
void main() {
  late AppDatabase db;
  late FakeCredentialStore store;
  late FakeReminderPlatform platform;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    store = FakeCredentialStore();
    platform = FakeReminderPlatform();
  });

  tearDown(() => db.close());

  Future<void> pumpSettings(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dbProvider.overrideWithValue(db),
          credentialStoreProvider.overrideWithValue(store),
          reminderPlatformProvider.overrideWithValue(platform),
        ],
        child: const MaterialApp(home: SettingsPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapHelpTile(WidgetTester tester, String key) async {
    final finder = find.byKey(ValueKey(key));
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('设置 AppBar 有「?」帮助按钮：点击弹出「设置怎么用」弹层，可关闭', (tester) async {
    await pumpSettings(tester);

    final helpButton = find.byKey(const ValueKey('app-help-button'));
    expect(helpButton, findsOneWidget);
    expect(
      find.descendant(of: find.byType(AppBar), matching: helpButton),
      findsOneWidget,
      reason: '帮助按钮应在设置 AppBar 里',
    );
    expect(find.byKey(const ValueKey('page-help-sheet')), findsNothing);

    await tester.tap(helpButton);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('page-help-sheet')), findsOneWidget);
    expect(find.text('设置怎么用'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('help-sheet-close')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('page-help-sheet')), findsNothing);
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('「新手引导」tile：startReplay（stepIndex=0 / replay=true），无宿主时不跳转', (
    tester,
  ) async {
    await pumpSettings(tester);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(SettingsPage)),
      listen: false,
    );
    expect(container.read(guideControllerProvider), isNull);

    await tapHelpTile(tester, 'settings-guide-replay');

    final session = container.read(guideControllerProvider);
    expect(session, isNotNull, reason: '点「新手引导」应开启重放会话');
    expect(session!.stepIndex, 0);
    expect(session.replay, isTrue);
    expect(container.read(guideControllerProvider.notifier).isActive, isTrue);
    // 无引导宿主：设置页不自己 pop/跳路由，仍在设置页。
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('「使用帮助」tile：push 出 HelpCenterPage', (tester) async {
    await pumpSettings(tester);

    await tapHelpTile(tester, 'settings-help-center');

    expect(find.byType(HelpCenterPage), findsOneWidget);
    expect(find.byKey(const ValueKey('help-center-page')), findsOneWidget);
    expect(find.text('第一次用？'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
