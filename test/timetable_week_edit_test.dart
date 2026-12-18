import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/schedule_repository.dart';
import 'package:student_overview/domain/timetable/course_parser.dart';
import 'package:student_overview/domain/timetable/period_times.dart';
import 'package:student_overview/domain/timetable/timetable_entry.dart';
import 'package:student_overview/domain/timetable/week_mask.dart';
import 'package:student_overview/features/timetable/timetable_page.dart';

/// R8 W2：手动加课/改课可设周次，改 PDF 课（节次/课名）不能把原来的
/// `weeksMask` 冲掉；`weeksMask=0` 的旧课行为不变。
void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  String dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// 让「今天」落在第 [week] 周（1 = 本周是第 1 周）。
  String startForWeek(int week) {
    final monday = mondayOfWeek(DateTime.now());
    return dateOnly(monday.subtract(Duration(days: (week - 1) * 7)));
  }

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
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  /// 一节今天（周三之类）的体育课，周次为 [weeks]，按 PDF 导入的形态落库。
  Future<void> seedPdfSlot({
    required List<int> weeks,
    required int currentWeek,
    String title = '体育一基础1',
    String location = '体育中心田径场',
  }) async {
    final p = kDefaultPeriodTimes;
    await ScheduleRepository(db).replaceAllDetailed(
      slots: [
        TimetableSlotDraft(
          course: ParsedCourse(
            weekday: DateTime.now().weekday,
            startMin: p[0].startMin,
            endMin: p[1].endMin,
            title: title,
            location: location,
          ),
          weeksMask: weeksToMask(weeks),
          fromPeriod: 1,
          toPeriod: 2,
          weekFrom: weeks.isEmpty ? 1 : weeks.first,
          weekTo: weeks.isEmpty ? 18 : weeks.last,
        ),
      ],
      semesterStart: startForWeek(currentWeek),
      maxWeek: 19,
    );
  }

  testWidgets('改 PDF 课的节次：weeksMask 原样保留，起止节写回', (tester) async {
    final weeks = [for (var w = 4; w <= 15; w++) w];
    await seedPdfSlot(weeks: weeks, currentWeek: 4);
    await pumpPage(tester);

    await tester.tap(find.text('体育一基础1'));
    await tester.pumpAndSettle();
    expect(find.text('改这节课'), findsOneWidget);

    await pick(tester, 1, '3');
    await pick(tester, 2, '4');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final rows = await ScheduleRepository(db).all();
    expect(rows.single.fromPeriod, 3);
    expect(rows.single.toPeriod, 4);
    expect(
      rows.single.weeksMask,
      weeksToMask(weeks),
      reason: '改节次不能把 PDF 导入的周次冲成默认值',
    );
  });

  testWidgets('改 PDF 课的课名：weeksMask 原样保留（含「3–17 单周」这种非连续周次）',
      (tester) async {
    final oddWeeks = [for (var w = 3; w <= 17; w += 2) w];
    await seedPdfSlot(
      weeks: oddWeeks,
      currentWeek: 5,
      title: '高等代数A1',
      location: '综合教学楼1',
    );
    await pumpPage(tester);

    await tester.tap(find.text('高等代数A1'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '高等代数A2');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final rows = await ScheduleRepository(db).all();
    expect(rows.single.title, '高等代数A2');
    expect(
      rows.single.weeksMask,
      weeksToMask(oddWeeks),
      reason: '非连续周次改成文本再读回来也不能丢周',
    );
  });

  testWidgets('自选周输入全角（中文输入法）也能保存：４－１９', (tester) async {
    await seedPdfSlot(weeks: [for (var w = 4; w <= 15; w++) w], currentWeek: 4);
    await pumpPage(tester);

    await tester.tap(find.text('体育一基础1'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('week-custom-field')),
      '４－１９',
    );
    await tester.pumpAndSettle();
    expect(find.text('已选：4–19 周'), findsOneWidget);

    await tester.ensureVisible(find.text('保存'));
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final rows = await ScheduleRepository(db).all();
    expect(rows.single.weeksMask,
        weeksToMask([for (var w = 4; w <= 19; w++) w]));
  });

  testWidgets('手动加课选「自选周 4-15」：只在第 4–15 周显示，第 3/16 周不显示',
      (tester) async {
    final repo = ScheduleRepository(db);
    await repo.saveSemester(start: startForWeek(3), maxWeek: 19);
    await pumpPage(tester);
    expect(find.text('还没有课表'), findsOneWidget);

    await tester.tap(find.text('或者手动加一门课'));
    await tester.pumpAndSettle();
    expect(find.text('加一节课'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '体育选修');
    await tester.tap(find.byKey(const ValueKey('week-mode-custom')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('week-custom-field')),
      '4-15',
    );
    await tester.pumpAndSettle();
    expect(find.text('已选：4–15 周'), findsOneWidget);

    await tester.ensureVisible(find.text('保存'));
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final rows = await repo.all();
    expect(rows, hasLength(1));
    expect(rows.single.weeksMask,
        weeksToMask([for (var w = 4; w <= 15; w++) w]));

    // 本周是第 3 周：不在 4–15 周，不显示。
    expect(find.textContaining('第 3 周'), findsWidgets);
    expect(find.text('体育选修'), findsNothing);

    // 切到第 4 周：显示。
    await tester.tap(find.byKey(const ValueKey('week-next')));
    await tester.pumpAndSettle();
    expect(find.textContaining('第 4 周'), findsWidgets);
    expect(find.text('体育选修'), findsOneWidget);

    // 第 16 周：不显示。
    await tester.tap(find.byKey(const ValueKey('week-picker')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('week-option-16')),
      120,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.byKey(const ValueKey('week-option-16')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('week-option-16')));
    await tester.pumpAndSettle();
    expect(find.textContaining('第 16 周'), findsWidgets);
    expect(find.text('体育选修'), findsNothing);
  });

  testWidgets('旧课（weeksMask=0）改课名后仍每周显示', (tester) async {
    final p = kDefaultPeriodTimes;
    await ScheduleRepository(db).replaceAll([
      ParsedCourse(
        weekday: DateTime.now().weekday,
        startMin: p[0].startMin,
        endMin: p[1].endMin,
        title: '线性代数',
        location: 'A2409',
      ),
    ]);
    await ScheduleRepository(db).saveSemester(
      start: startForWeek(3),
      maxWeek: 19,
    );
    await pumpPage(tester);

    await tester.tap(find.text('线性代数'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '线性代数B');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final rows = await ScheduleRepository(db).all();
    expect(rows.single.title, '线性代数B');
    expect(rows.single.weeksMask, 0,
        reason: '旧课没设周次，改课名后不能被加上周次限制');
    expect(find.text('线性代数B'), findsOneWidget);
  });

  testWidgets('自选周写错：提示且不关面板、不落库', (tester) async {
    final repo = ScheduleRepository(db);
    await repo.saveSemester(start: startForWeek(3), maxWeek: 19);
    await pumpPage(tester);

    await tester.tap(find.text('或者手动加一门课'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '体育选修');
    await tester.tap(find.byKey(const ValueKey('week-mode-custom')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('week-custom-field')),
      'abc',
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('保存'));
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(find.text('加一节课'), findsOneWidget, reason: '面板不该关掉');
    expect(find.textContaining('周次没看懂'), findsOneWidget);
    expect(await repo.all(), isEmpty);
  });
}
