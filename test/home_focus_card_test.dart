import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/focus_repository.dart';
import 'package:student_overview/features/focus/focus_controller.dart';
import 'package:student_overview/features/focus/focus_page.dart';
import 'package:student_overview/features/home/home_page.dart';
import 'package:student_overview/features/home/widgets/focus_card.dart';

import 'support/focus_fakes.dart';

void main() {
  late AppDatabase db;
  late DateTime now;
  late FakeFocusAlertPlatform alert;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    now = DateTime(2026, 12, 20, 10);
    alert = FakeFocusAlertPlatform();
  });

  tearDown(() async {
    await db.close();
  });

  void usePhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(420, 950);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  /// 固定 DB / 时钟 / 通知 fake 的 ProviderScope；`key` 传 UniqueKey 可强制新容器。
  Widget scoped({Key? key, required Widget child}) {
    return ProviderScope(
      key: key,
      overrides: [
        dbProvider.overrideWithValue(db),
        focusClockProvider.overrideWithValue(() => now),
        focusAlertPlatformProvider.overrideWithValue(alert),
        todoClockProvider.overrideWithValue(() => now),
      ],
      child: child,
    );
  }

  const cardApp = MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: HomeFocusCard(),
      ),
    ),
  );

  Future<void> pumpCard(WidgetTester tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(scoped(child: cardApp));
    await tester.pumpAndSettle();
  }

  testWidgets('空态显示引导文案与「开始专注」入口；已有今日完成记录时显示今日统计', (tester) async {
    await pumpCard(tester);

    expect(find.byKey(const Key('home-focus-card')), findsOneWidget);
    expect(find.text('专注'), findsOneWidget);
    expect(find.text('开始一段专注，到点提醒你休息'), findsOneWidget);
    expect(find.byKey(const Key('home-focus-stats')), findsNothing);
    expect(find.byKey(const Key('home-focus-open')), findsOneWidget);
    expect(find.text('开始专注'), findsOneWidget);

    // 直接往 DB 写两段已完成的专注（25 + 45），首页卡应显示今日统计。
    final repo = FocusRepository(db, clock: () => now);
    final first = await repo.startSession(startedAt: now, plannedMinutes: 25);
    await repo.completeSession(
      first,
      endedAt: now.add(const Duration(minutes: 25)),
    );
    final second = await repo.startSession(
      startedAt: now.add(const Duration(minutes: 30)),
      plannedMinutes: 45,
    );
    await repo.completeSession(
      second,
      endedAt: now.add(const Duration(minutes: 75)),
    );

    // 新容器（重新读 DB）验证统计口径：今天 2 次 · 共 70 分钟。
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(scoped(key: UniqueKey(), child: cardApp));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-focus-stats')), findsOneWidget);
    expect(find.text('今天 2 次 · 共 70 分钟'), findsOneWidget);
    expect(find.text('开始一段专注，到点提醒你休息'), findsNothing);
  });

  testWidgets('点整张卡也能进入专注页；返回后回到首页卡', (tester) async {
    await pumpCard(tester);

    await tester.tap(find.byKey(const Key('home-focus-card')));
    await tester.pumpAndSettle();
    expect(find.byType(FocusPage), findsOneWidget);
    expect(find.byKey(const Key('focus-start-button')), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(FocusPage), findsNothing);
    expect(find.byKey(const Key('home-focus-card')), findsOneWidget);
  });

  testWidgets('首页入口：AppBar 仍 4 图标；点「开始专注」进专注页，完成一次返回后卡片统计刷新', (
    tester,
  ) async {
    usePhoneSize(tester);
    await tester.pumpWidget(scoped(child: const MaterialApp(home: HomePage())));
    await tester.pumpAndSettle();

    // 专注入口只在首页卡里：AppBar 仍是原来的 4 个图标（待办入口还在）。
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(IconButton),
      ),
      findsNWidgets(4),
    );
    expect(find.byTooltip('待办'), findsOneWidget);

    // 首页卡在首屏下方：先滚到可见，确认空态文案与入口按钮。
    await tester.scrollUntilVisible(
      find.byKey(const Key('home-focus-card')),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-focus-card')), findsOneWidget);
    expect(find.text('开始一段专注，到点提醒你休息'), findsOneWidget);
    expect(find.byKey(const Key('home-focus-stats')), findsNothing);

    // 点「开始专注」→ 进入专注页。
    await tester.ensureVisible(find.byKey(const Key('home-focus-open')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-focus-open')));
    await tester.pumpAndSettle();
    expect(find.byType(FocusPage), findsOneWidget);
    expect(find.byKey(const Key('focus-start-button')), findsOneWidget);

    // 开始专注（running 期间不 pumpAndSettle），走 25 分钟到点自动进休息。
    await tester.tap(find.byKey(const Key('focus-start-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('专注中'), findsOneWidget);

    now = now.add(const Duration(minutes: 25));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('休息中'), findsOneWidget);
    expect(find.text('今天：1 次 · 共 25 分钟'), findsOneWidget);

    // 跳过休息停在「完成」（ticker 停止），再返回首页。
    await tester.ensureVisible(find.byKey(const Key('focus-skip-rest-button')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('focus-skip-rest-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('完成'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(FocusPage), findsNothing);

    // 返回首页后卡片统计已刷新：今天 1 次 · 共 25 分钟。
    expect(find.byKey(const Key('home-focus-card')), findsOneWidget);
    expect(find.byKey(const Key('home-focus-stats')), findsOneWidget);
    expect(find.text('今天 1 次 · 共 25 分钟'), findsOneWidget);
    expect(find.text('开始一段专注，到点提醒你休息'), findsNothing);
  });
}
