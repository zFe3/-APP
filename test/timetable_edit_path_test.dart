import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/schedule_repository.dart';
import 'package:student_overview/domain/timetable/course_parser.dart';
import 'package:student_overview/features/timetable/timetable_page.dart';

/// 「识别不准 → 逐条改 → 保存」这条兜底路径，在 R3 里是唯一的出口
/// （识别层不再为不支持的排版改判据）。
///
/// 这里复现两种残局：
/// 1. n03 那种白底表格：一条也认不出来（0 门课），只能从空格子手动加；
/// 2. n09 那种相邻课并块：两门课被并成一条 5–8 节，只能改周几/起止节或删掉重加。
void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<void> pumpPage(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dbProvider.overrideWithValue(db)],
        child: const MaterialApp(home: TimetablePage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// 点开第 [index] 个下拉框（0 周几 / 1 起始节 / 2 结束节），选 [label]。
  Future<void> pick(WidgetTester tester, int index, String label) async {
    await tester.tap(find.byType(DropdownButton<int>).at(index));
    await tester.pumpAndSettle();
    // 菜单是最后压进 Overlay 的，取 last 才不会点到背后的格子/节次栏。
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  testWidgets('残局一（n03，0 门课）：空状态手动加一门，周几和节次都对', (tester) async {
    await pumpPage(tester);
    expect(await ScheduleRepository(db).all(), isEmpty);
    // 0 门课时页面是空状态（没有格子可点），入口是「或者手动加一门课」。
    expect(find.text('还没有课表'), findsOneWidget);

    await tester.tap(find.text('或者手动加一门课'));
    await tester.pumpAndSettle();
    expect(find.text('加一节课'), findsOneWidget);

    await pick(tester, 0, '周二');
    await pick(tester, 1, '2');
    await pick(tester, 2, '2');
    await tester.enterText(find.byType(TextField).first, '高等代数A1');
    await tester.enterText(find.byType(TextField).at(1), '综合教学楼1');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final rows = await ScheduleRepository(db).all();
    expect(rows, hasLength(1));
    expect(rows.single.title, '高等代数A1');
    expect(rows.single.weekday, 2, reason: '手动选的是周二');
    expect(rows.single.startMin, 8 * 60 + 50, reason: '默认作息第 2 节 08:50 开始');
    expect(rows.single.endMin, 9 * 60 + 35, reason: '默认作息第 2 节 09:35 下课');
    // 有了第一门课，格子就出现了，后面可以继续点空格子加。
    expect(find.byKey(const ValueKey('cell-2-3')), findsOneWidget);
  });

  testWidgets('残局二（n09，两门课并成 5–8 节）：改周几 + 改起止节后落库', (tester) async {
    // 复现并块：周一第 5–8 节一条 13:30–17:10 的「假课」。
    await ScheduleRepository(db).replaceAll(const [
      ParsedCourse(
        weekday: 1,
        startMin: 13 * 60 + 30,
        endMin: 17 * 60 + 10,
        title: '线性代数',
        location: 'A2409',
      ),
    ]);
    await pumpPage(tester);

    await tester.tap(find.text('线性代数'));
    await tester.pumpAndSettle();
    expect(find.text('改这节课'), findsOneWidget);

    await pick(tester, 0, '周三'); // 周几
    await pick(tester, 1, '5'); // 起始节
    await pick(tester, 2, '6'); // 结束节
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final rows = await ScheduleRepository(db).all();
    expect(rows, hasLength(1));
    expect(rows.single.weekday, 3, reason: '改成周三');
    expect(rows.single.startMin, 13 * 60 + 30, reason: '默认作息第 5 节 13:30');
    expect(rows.single.endMin, 15 * 60 + 5, reason: '默认作息第 6 节 15:05 下课');
  });

  testWidgets('残局二收尾：改不动的那条直接删掉，再补两条正确的', (tester) async {
    await ScheduleRepository(db).replaceAll(const [
      ParsedCourse(
        weekday: 1,
        startMin: 8 * 60,
        endMin: 14 * 60 + 15,
        title: '8:00-14:15',
        location: '',
      ),
    ]);
    await pumpPage(tester);

    // 删掉并块 → 回到空状态
    await tester.tap(find.text('8:00-14:15'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('删掉'));
    await tester.pumpAndSettle();
    expect(await ScheduleRepository(db).all(), isEmpty);
    expect(find.text('还没有课表'), findsOneWidget);

    // 补第一条：空状态入口（默认周一第 1 节，改成第 5–6 节）
    await tester.tap(find.text('或者手动加一门课'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '线性代数');
    await pick(tester, 1, '5');
    await pick(tester, 2, '6');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    // 补第二条：这会儿已经有格子了，点周一第 7 节
    await tester.tap(find.byKey(const ValueKey('cell-1-7')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '离散数学');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final rows = await ScheduleRepository(db).all();
    expect(rows.map((r) => r.title), containsAll(['线性代数', '离散数学']));
    expect(rows.where((r) => r.weekday == 1), hasLength(2));
  });
}
