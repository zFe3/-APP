import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/app/widgets/app_widgets.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/features/laundry/laundry_page.dart';
import 'package:student_overview/features/timetable/timetable_page.dart';
import 'package:student_overview/features/todo/todo_page.dart';
import 'package:student_overview/features/wardrobe/wardrobe_page.dart';
import 'package:student_overview/app/icons/phosphor_icons.dart';

/// R21 W3：空态补齐「下一步提示」。
///
/// 契约：旧标题/说明/按钮文案逐字保留，仅新增 nextHint；不传 nextHint 的
/// `EmptyState` 布局与原来完全一致（另见 `app_components_test.dart`）。
void main() {
  late AppDatabase db;
  late DateTime now;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    now = DateTime(2026, 12, 21, 20);
  });

  tearDown(() => db.close());

  Future<void> pumpPage(
    WidgetTester tester,
    Widget page, {
    Size size = const Size(420, 1200),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dbProvider.overrideWithValue(db),
          laundryClockProvider.overrideWithValue(() => now),
          todoClockProvider.overrideWithValue(() => now),
          focusClockProvider.overrideWithValue(() => now),
          outfitClockProvider.overrideWithValue(() => now),
        ],
        child: MaterialApp(home: page),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('课表空态：新提示在，原说明与三个入口逐字保留且可点', (tester) async {
    await pumpPage(tester, const TimetablePage(), size: const Size(420, 950));

    expect(find.text('还没有课表'), findsOneWidget);
    expect(
      find.text(
        '从教务 App 截一张课表，或导入教务 PDF / Excel / CSV / ICS，'
        '这里识别出上课时间和地点，之后就能自动判断今天有没有体育课。',
      ),
      findsOneWidget,
      reason: '原说明逐字保留',
    );
    expect(find.text('先导入课表，首页就会自动判断今天有没有体育课。'), findsOneWidget);
    expect(find.byKey(const ValueKey('import-screenshot-empty')), findsOneWidget);
    expect(find.byKey(const ValueKey('import-file-empty')), findsOneWidget);
    expect(find.text('从截图导入（OCR）'), findsOneWidget);
    expect(find.text('从文件导入（PDF / Excel / ICS）'), findsOneWidget);
    expect(find.text('或者手动加一门课'), findsOneWidget);
    // nextHint 带小箭头；旧三个入口仍在 EmptyState 里。
    expect(
      find.descendant(
        of: find.byType(EmptyState),
        matching: find.byIcon(PhosphorRegular.arrowRight),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('衣柜空态：新提示在，原说明与两个按钮逐字保留', (tester) async {
    await pumpPage(tester, const WardrobePage());

    expect(find.byKey(const Key('wardrobe-empty')), findsOneWidget);
    expect(find.text('衣柜是空的'), findsOneWidget);
    expect(find.text('至少需要一件上身、一件外层、一件下装，才能算出搭配。'), findsOneWidget);
    expect(find.text('添加几件常穿的衣服，回到首页就能看到「今天穿什么」。'), findsOneWidget);
    expect(find.text('录入我自己的衣服'), findsOneWidget);
    expect(find.text('从常用清单挑几件'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(EmptyState),
        matching: find.byIcon(PhosphorRegular.arrowRight),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('待办空态：新提示在，原说明逐字保留，find.text(\'添加待办\') 仍只有 FAB 一个', (
    tester,
  ) async {
    await pumpPage(tester, const TodoPage(), size: const Size(420, 950));

    expect(find.byKey(const Key('todo-empty')), findsOneWidget);
    expect(find.text('还没有待办'), findsOneWidget);
    expect(find.text('点右下角「添加待办」，或在首页快速记一条。'), findsOneWidget);
    expect(find.text('点右下角「添加待办」，或回首页在待办卡里直接输入。'), findsOneWidget);
    // 提示是整句长文本，不与 FAB 文案冲突：精确匹配仍只命中 FAB。
    expect(find.text('添加待办'), findsOneWidget);
    expect(find.byKey(const Key('todo-add-fab')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(EmptyState),
        matching: find.byIcon(PhosphorRegular.arrowRight),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('脏衣篓空态：新提示在，原说明与「回首页搭配」逐字保留', (tester) async {
    await pumpPage(tester, const LaundryPage());

    expect(find.byKey(const Key('laundry-empty')), findsOneWidget);
    expect(find.text('脏衣篓是空的'), findsOneWidget);
    expect(
      find.text('在首页长按今天穿的衣服拖进篮子，或在衣柜的「更多」里点「放进脏衣篓」。'),
      findsOneWidget,
    );
    expect(find.text('在首页长按今天穿的衣服，拖进脏衣篓；锁定后拖进去只标「待洗」。'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, '回首页搭配'), findsOneWidget);
    expect(find.byKey(const Key('laundry-wash-all')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(EmptyState),
        matching: find.byIcon(PhosphorRegular.arrowRight),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('EmptyState.nextHint：提示位于说明与动作之间；不传时无箭头、文案不变', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EmptyState(
            key: const Key('empty-next-hint'),
            icon: Icons.inbox_outlined,
            title: '还没有内容',
            message: '先做第一步。',
            nextHint: '下一步这样做。',
            actions: [
              FilledButton(onPressed: () {}, child: const Text('去添加')),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('还没有内容'), findsOneWidget);
    expect(find.text('先做第一步。'), findsOneWidget);
    expect(find.text('下一步这样做。'), findsOneWidget);
    expect(find.byIcon(PhosphorRegular.arrowRight), findsOneWidget);
    final messageTop = tester.getTopLeft(find.text('先做第一步。')).dy;
    final hintTop = tester.getTopLeft(find.text('下一步这样做。')).dy;
    final actionTop = tester.getTopLeft(find.text('去添加')).dy;
    expect(hintTop, greaterThan(messageTop));
    expect(hintTop, lessThan(actionTop));

    // 不传 nextHint：不渲染箭头与提示，布局与旧版一致。
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EmptyState(
            key: const Key('empty-plain'),
            icon: Icons.inbox_outlined,
            title: '还没有内容',
            message: '先做第一步。',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(PhosphorRegular.arrowRight), findsNothing);
    expect(find.text('下一步这样做。'), findsNothing);
    expect(find.byType(OutlinedButton), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
