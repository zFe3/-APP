import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/schedule_repository.dart';
import 'package:student_overview/domain/timetable/course_parser.dart';
import 'package:student_overview/domain/timetable/period_times.dart';
import 'package:student_overview/features/timetable/timetable_page.dart';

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

  Future<void> seed() async {
    await ScheduleRepository(db).replaceAll(const [
      ParsedCourse(
        weekday: 1,
        startMin: 10 * 60 + 5,
        endMin: 11 * 60 + 40,
        title: '高等代数A1',
        location: '综合教学楼1',
      ),
      ParsedCourse(
        weekday: 3,
        startMin: 13 * 60 + 30,
        endMin: 15 * 60 + 5,
        title: '体育一基础1',
        location: '体育中心田径场',
      ),
    ]);
  }

  testWidgets('课表画成格子：周一…周日都在，课名显示在块里', (tester) async {
    await seed();
    await pumpPage(tester);

    for (final d in ['周一', '周二', '周三', '周四', '周五', '周六', '周日']) {
      expect(find.text(d), findsOneWidget);
    }
    expect(find.text('高等代数A1'), findsOneWidget);
    expect(find.text('体育一基础1'), findsOneWidget);
    // 左边一列节次 + 课程块内各显示一次上课时间（2A：块内新增时间文本）。
    expect(find.text('10:05'), findsNWidgets(2));
  });

  testWidgets('改课选「第 10 节」不能变成第 9 节', (tester) async {
    // 两节之间只隔 5 分钟：第 9 节 17:10 下课、第 10 节 17:15 上课。
    await ScheduleRepository(db).replaceAll(
      const [
        ParsedCourse(
          weekday: 2,
          startMin: 17 * 60 + 15,
          endMin: 17 * 60 + 55,
          title: '体育俱乐部1',
          location: '北区运动场',
        ),
      ],
      periods: const [
        PeriodTime(8, 15 * 60 + 45, 16 * 60 + 25),
        PeriodTime(9, 16 * 60 + 30, 17 * 60 + 10),
        PeriodTime(10, 17 * 60 + 15, 17 * 60 + 55),
        PeriodTime(11, 18 * 60, 18 * 60 + 40),
      ],
    );
    await pumpPage(tester);

    await tester.tap(find.text('体育俱乐部1'));
    await tester.pumpAndSettle();

    // 打开时起止两个下拉都应当显示第 10 节，而不是被第 9 节抢走。
    // 左边的节次栏也写着 8/9/10/11，所以「10」应当出现 3 次（栏 1 次 + 两个下拉）。
    expect(find.text('改这节课'), findsOneWidget);
    expect(find.text('10'), findsNWidgets(3));
    expect(find.text('9'), findsOneWidget);

    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final rows = await ScheduleRepository(db).all();
    expect(rows.single.startMin, 17 * 60 + 15);
    expect(rows.single.endMin, 17 * 60 + 55);

    // 再打开一次，仍然是第 10 节（存进去再读回来不能掉一节）
    await tester.tap(find.text('体育俱乐部1'));
    await tester.pumpAndSettle();
    expect(find.text('10'), findsNWidgets(3));
    expect(find.text('9'), findsOneWidget);
  });

  testWidgets('左边的时间跟着导入的作息走，不是本机默认作息', (tester) async {
    // 别的学校：第 3 节 10:15 开始（本机默认是 10:05）
    await ScheduleRepository(db).replaceAll(
      const [
        ParsedCourse(
          weekday: 1,
          startMin: 10 * 60 + 15,
          endMin: 11 * 60 + 40,
          title: '高等数学A1',
          location: 'C-5-232',
        ),
      ],
      periods: const [
        PeriodTime(1, 8 * 60 + 30, 9 * 60 + 10),
        PeriodTime(2, 9 * 60 + 15, 9 * 60 + 55),
        PeriodTime(3, 10 * 60 + 15, 10 * 60 + 55),
        PeriodTime(4, 11 * 60, 11 * 60 + 40),
      ],
    );
    await pumpPage(tester);

    expect(find.text('08:30'), findsOneWidget);
    // 节次栏按导入作息显示第 3 节 10:15；课程块内也显示上课时间 10:15（两处）。
    expect(find.text('10:15'), findsNWidgets(2));
    expect(find.text('10:05'), findsNothing);
  });

  testWidgets('点课块可以改这节课', (tester) async {
    await seed();
    await pumpPage(tester);

    await tester.tap(find.text('高等代数A1'));
    await tester.pumpAndSettle();

    expect(find.text('改这节课'), findsOneWidget);
    expect(find.text('删掉'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '高等代数A2');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final rows = await ScheduleRepository(db).all();
    expect(rows.map((r) => r.title), contains('高等代数A2'));
    expect(find.text('高等代数A2'), findsOneWidget);
  });

  testWidgets('点空格子可以加一节课', (tester) async {
    await seed();
    await pumpPage(tester);

    // 周二第 2 节那一格是空的
    await tester.tap(find.byKey(const ValueKey('cell-2-2')));
    await tester.pumpAndSettle();

    expect(find.text('加一节课'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '线性代数');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final rows = await ScheduleRepository(db).all();
    expect(rows.map((r) => r.title), contains('线性代数'));
  });

  testWidgets('面板里删掉这门课', (tester) async {
    await seed();
    await pumpPage(tester);

    await tester.tap(find.text('体育一基础1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('删掉'));
    await tester.pumpAndSettle();

    final rows = await ScheduleRepository(db).all();
    expect(rows.map((r) => r.title), isNot(contains('体育一基础1')));
  });
}
