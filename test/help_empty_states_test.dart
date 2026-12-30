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
import 'package:student_overview/app/icons/unipage_icons.dart';

/// R21 W3：空态补齐「下一步提示」；R28 2B：空态/`nextHint` 按新入口改写。
///
/// 契约：
/// - 课表空态：原说明与三个入口逐字保留，`nextHint` 指「课表 Tab 右上角导入课表」；
/// - 衣橱空态：标题改「衣橱是空的」，`nextHint` 指「试衣间顶栏『衣橱』」；
/// - 待办空态：说明改「顶栏＋/底栏今天」，专注小条与本周进度仍在（§5-5），
///   旧 FAB 文案「添加待办」不再出现（顶栏 `+` 为纯图标 `MochiCircleIconButton`）；
/// - 脏衣篓空态：说明/`nextHint` 改衣橱「更多→放进脏衣篓」/试衣间概览看洗护，动作「回试衣间」；
/// - 不传 `nextHint` 的 `EmptyState` 布局不变（另见 `app_components_test.dart`）。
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

  testWidgets('课表空态：新提示（课表 Tab / 导入课表）在，原说明与三个入口逐字保留且可点', (tester) async {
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
    expect(
      find.text(
        '点课表 Tab 右上角「导入课表」，或下面两个入口导入；'
        '导好后今天页就会自动判断今天有没有体育课。',
      ),
      findsOneWidget,
      reason: 'nextHint 改新课表入口（课表 Tab / 导入课表）',
    );
    expect(find.byKey(const ValueKey('import-screenshot-empty')), findsOneWidget);
    expect(find.byKey(const ValueKey('import-file-empty')), findsOneWidget);
    expect(find.text('从截图导入（OCR）'), findsOneWidget);
    expect(find.text('从文件导入（PDF / Excel / ICS）'), findsOneWidget);
    expect(find.text('或者手动加一门课'), findsOneWidget);
    // nextHint 带小箭头；旧三个入口仍在 EmptyState 里。
    expect(
      find.descendant(
        of: find.byType(EmptyState),
        matching: find.byIcon(UnipageIcons.chevronRight),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('衣橱空态：新提示在，原说明与两个按钮逐字保留', (tester) async {
    await pumpPage(tester, const WardrobePage());

    expect(find.byKey(const Key('wardrobe-empty')), findsOneWidget);
    expect(find.text('衣橱是空的'), findsOneWidget);
    expect(find.text('至少需要一件上身、一件外层、一件下装，才能算出搭配。'), findsOneWidget);
    expect(
      find.text('添加几件常穿的衣服；以后从「试衣间」顶栏点「衣橱」就能回来管理。'),
      findsOneWidget,
      reason: 'nextHint 改新入口（试衣间顶栏「衣橱」）',
    );
    expect(find.text('录入我自己的衣服'), findsOneWidget);
    expect(find.text('从常用清单挑几件'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(EmptyState),
        matching: find.byIcon(UnipageIcons.chevronRight),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('待办空态：新提示在，原说明改成顶栏「＋」/今天页；专注小条与进度仍在，旧 FAB 文案不再出现', (
    tester,
  ) async {
    await pumpPage(tester, const TodoPage(), size: const Size(420, 950));

    expect(find.byKey(const Key('todo-empty')), findsOneWidget);
    expect(find.text('还没有待办'), findsOneWidget);
    expect(
      find.text('点右上角「＋」新建；也可以在底栏「今天」的待办卡里快速记一条。'),
      findsOneWidget,
      reason: '空态说明改新入口（顶栏 ＋ / 今天页待办卡）',
    );
    expect(
      find.text('点右上角「＋」添加第一条待办；点上面的专注小条，开始一段不被打扰的时间。'),
      findsOneWidget,
      reason: 'nextHint 改新入口（顶栏 ＋ / 专注小条）',
    );
    // 顶栏 `+` 是纯图标 MochiCircleIconButton（tooltip 不常驻树里）：旧 FAB 文案不再出现。
    expect(find.text('添加待办'), findsNothing, reason: '旧 FAB 文案「添加待办」已移除');
    expect(find.byKey(const Key('todo-add-fab')), findsOneWidget);
    // §5-5：空库待办仍渲染专注小条与本周进度（引导锚点），空态在下方。
    expect(find.byKey(const ValueKey('todo-focus-strip')), findsOneWidget);
    expect(find.byKey(const ValueKey('todo-week-progress')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(EmptyState),
        matching: find.byIcon(UnipageIcons.chevronRight),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('脏衣篓空态：新提示在，说明改衣橱「更多→放进脏衣篓」，动作「回试衣间」', (tester) async {
    await pumpPage(tester, const LaundryPage());

    expect(find.byKey(const Key('laundry-empty')), findsOneWidget);
    expect(find.text('脏衣篓是空的'), findsOneWidget);
    expect(
      find.text(
        '在衣橱里点衣服或鞋右侧的「更多」→「放进脏衣篓」；'
        '或在试衣间概览点「脏衣篓」查看洗护。',
      ),
      findsOneWidget,
      reason: '空态说明改新入口（衣橱「更多」→放进脏衣篓 / 试衣间概览看洗护）',
    );
    expect(
      find.text('在衣橱的「更多」里点「放进脏衣篓」，衣服标「待洗」；锁定后也能放，解锁后才会重新搭配。'),
      findsOneWidget,
      reason: 'nextHint 改新入口（衣橱「更多」→放进脏衣篓）',
    );
    expect(
      find.widgetWithText(OutlinedButton, '回试衣间'),
      findsOneWidget,
      reason: '动作由「回首页搭配」改为「回试衣间」',
    );
    expect(find.byKey(const Key('laundry-wash-all')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(EmptyState),
        matching: find.byIcon(UnipageIcons.chevronRight),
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
    expect(find.byIcon(UnipageIcons.chevronRight), findsOneWidget);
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
    expect(find.byIcon(UnipageIcons.chevronRight), findsNothing);
    expect(find.text('下一步这样做。'), findsNothing);
    expect(find.byType(OutlinedButton), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
