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

  testWidgets('旧课（weeksMask=0）改选「全部」后仍每周显示', (tester) async {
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
    // R29：周视图里 mask=0 旧课默认「仅第 W 周」；本用例改为显式选「全部」= 整门课改，不拆分。
    await tester.tap(find.byKey(const ValueKey('week-mode-all')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '线性代数B');
    await tester.ensureVisible(find.text('保存'));
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final rows = await ScheduleRepository(db).all();
    expect(rows, hasLength(1), reason: '显式选「全部」：整门课改，不拆成两行');
    expect(rows.single.title, '线性代数B');
    expect(rows.single.weeksMask, 0,
        reason: '显式选全部：旧课仍按每周都上，不被加上周次限制');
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

  // ---------------------------------------------------------------------------
  // R29：周视图下的改 / 增 / 删只作用于当前显示周（mask=0 的旧课按周拆分）。
  // ---------------------------------------------------------------------------

  /// 一门 mask=0 的「每周都上」旧课（截图导入形态），并设好开学日/最大周。
  Future<void> seedOldWeekly({
    required int currentWeek,
    int maxWeek = 5,
    String title = '线性代数',
    String location = 'A2409',
  }) async {
    final p = kDefaultPeriodTimes;
    await ScheduleRepository(db).replaceAll([
      ParsedCourse(
        weekday: DateTime.now().weekday,
        startMin: p[0].startMin,
        endMin: p[1].endMin,
        title: title,
        location: location,
      ),
    ]);
    await ScheduleRepository(db).saveSemester(
      start: startForWeek(currentWeek),
      maxWeek: maxWeek,
    );
  }

  Future<void> goToWeek(WidgetTester tester, int week) async {
    await tester.tap(find.byKey(const ValueKey('week-picker')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(ValueKey('week-option-$week')),
      120,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.byKey(ValueKey('week-option-$week')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey('week-option-$week')));
    await tester.pumpAndSettle();
  }

  testWidgets('R29：第 W 周改 mask=0 课只改第 W 周，其它周仍是旧课', (tester) async {
    await seedOldWeekly(currentWeek: 3, maxWeek: 5);
    await pumpPage(tester);
    expect(find.text('线性代数'), findsOneWidget);
    expect(find.textContaining('第 3 周'), findsWidgets);

    await tester.tap(find.text('线性代数'));
    await tester.pumpAndSettle();
    expect(find.text('改这节课'), findsOneWidget);
    expect(find.text('仅第 3 周'), findsOneWidget);
    expect(find.byKey(const ValueKey('week-mode-only-week')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('week-custom-field')),
      findsNothing,
      reason: '默认「仅第 W 周」不展开自选周输入框',
    );
    expect(find.text('改这门课只改第 3 周，其它周保持原样'), findsOneWidget);
    expect(
      find.textContaining('点「删掉」只会删掉第 3 周这一条'),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsNWidgets(2));

    await tester.enterText(find.byType(TextField).first, '线性代数B');
    await tester.ensureVisible(find.text('保存'));
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final rows = await ScheduleRepository(db).all();
    expect(rows, hasLength(2), reason: '旧课拆成「除第 3 周外」+「仅第 3 周」两行');
    final oldRow = rows.firstWhere((r) => r.title == '线性代数');
    final newRow = rows.firstWhere((r) => r.title == '线性代数B');
    expect(oldRow.weeksMask, maskExceptWeek(0, 3, maxWeek: 5));
    expect(oldRow.weekFrom, 1);
    expect(oldRow.weekTo, 5);
    expect(oldRow.weekday, DateTime.now().weekday);
    expect(oldRow.startMin, kDefaultPeriodTimes[0].startMin);
    expect(oldRow.locationText, 'A2409');
    expect(newRow.weeksMask, weekBit(3));
    expect(newRow.weekFrom, 3);
    expect(newRow.weekTo, 3);
    expect(newRow.weekday, DateTime.now().weekday);
    expect(newRow.startMin, kDefaultPeriodTimes[0].startMin);
    expect(newRow.endMin, kDefaultPeriodTimes[1].endMin);
    expect(newRow.locationText, 'A2409');

    // 当前第 3 周：只出现新名；旧课被「除 3 外」遮掉。
    expect(find.text('线性代数B'), findsOneWidget);
    expect(find.text('线性代数'), findsNothing);

    // 翻到第 2 周：还是旧课，没有新名。
    await goToWeek(tester, 2);
    expect(find.textContaining('第 2 周'), findsWidgets);
    expect(find.text('线性代数'), findsOneWidget);
    expect(find.text('线性代数B'), findsNothing);

    // 第 5 周：仍是旧课。
    await goToWeek(tester, 5);
    expect(find.text('线性代数'), findsOneWidget);
    expect(find.text('线性代数B'), findsNothing);
  });

  testWidgets('R29：第 W 周删 mask=0 课只删第 W 周，其它周仍在', (tester) async {
    await seedOldWeekly(currentWeek: 3, maxWeek: 5);
    await pumpPage(tester);

    await tester.tap(find.text('线性代数'));
    await tester.pumpAndSettle();
    expect(find.textContaining('点「删掉」只会删掉第 3 周这一条'), findsOneWidget);
    await tester.tap(find.text('删掉'));
    await tester.pumpAndSettle();

    final rows = await ScheduleRepository(db).all();
    expect(rows, hasLength(1), reason: '只删第 3 周：留下「除第 3 周外」那一行');
    expect(rows.single.title, '线性代数');
    expect(rows.single.weeksMask, maskExceptWeek(0, 3, maxWeek: 5));
    expect(rows.single.weekFrom, 1);
    expect(rows.single.weekTo, 5);
    expect(rows.single.locationText, 'A2409');
    expect(find.text('线性代数'), findsNothing, reason: '第 3 周不该再显示');

    await goToWeek(tester, 2);
    expect(find.text('线性代数'), findsOneWidget);
    await goToWeek(tester, 4);
    expect(find.text('线性代数'), findsOneWidget);
  });

  testWidgets('R29：翻到非当前周操作：以选中的第 5 周为界拆分', (tester) async {
    await seedOldWeekly(currentWeek: 3, maxWeek: 5);
    await pumpPage(tester);
    await goToWeek(tester, 5);
    expect(find.textContaining('第 5 周'), findsWidgets);

    await tester.tap(find.text('线性代数'));
    await tester.pumpAndSettle();
    expect(find.text('仅第 5 周'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '线性代数W5');
    await tester.ensureVisible(find.text('保存'));
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final rows = await ScheduleRepository(db).all();
    expect(rows, hasLength(2));
    final oldRow = rows.firstWhere((r) => r.title == '线性代数');
    final newRow = rows.firstWhere((r) => r.title == '线性代数W5');
    expect(oldRow.weeksMask, maskExceptWeek(0, 5, maxWeek: 5));
    expect(oldRow.weekFrom, 1);
    expect(oldRow.weekTo, 4);
    expect(newRow.weeksMask, weekBit(5));
    expect(newRow.weekFrom, 5);
    expect(newRow.weekTo, 5);
    expect(find.text('线性代数W5'), findsOneWidget);

    await goToWeek(tester, 3);
    expect(find.text('线性代数'), findsOneWidget);
    expect(find.text('线性代数W5'), findsNothing);
  });

  testWidgets('R29：第 W 周手点空格新增默认只排第 W 周，其它周不出现', (tester) async {
    await seedOldWeekly(currentWeek: 3, maxWeek: 5);
    await pumpPage(tester);

    // B-15：种子课落在「今天」的第 1–2 节；固定点周二第 3 节空格（cell-2-3），
    // 避免运行日恰为周二时旧课盖住 cell-2-2（日期相关夹具，不改业务网格逻辑）。
    await tester.tap(find.byKey(const ValueKey('cell-2-3')));
    await tester.pumpAndSettle();
    expect(find.text('加一节课'), findsOneWidget);
    final field = tester.widget<TextField>(
      find.byKey(const ValueKey('week-custom-field')),
    );
    expect(field.controller!.text, '3', reason: '新增默认周次 = 当前显示周单周');
    expect(find.text('已选：3 周'), findsOneWidget);
    expect(
      find.text('默认只排第 3 周（当前显示周）；要每周都上就选「全部」'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField).first, '新加的课');
    await tester.ensureVisible(find.text('保存'));
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final rows = await ScheduleRepository(db).all();
    expect(rows, hasLength(2));
    final added = rows.firstWhere((r) => r.title == '新加的课');
    expect(added.weeksMask, weekBit(3));
    expect(added.weekday, 2);
    expect(added.startMin, kDefaultPeriodTimes[2].startMin);
    expect(added.endMin, kDefaultPeriodTimes[2].endMin);
    expect(find.text('新加的课'), findsOneWidget);

    await goToWeek(tester, 4);
    expect(find.text('新加的课'), findsNothing);
    expect(find.text('线性代数'), findsOneWidget);
    await goToWeek(tester, 2);
    expect(find.text('新加的课'), findsNothing);
  });

  testWidgets('R29：显式改选「全部」→ 整门课修改，不拆分', (tester) async {
    await seedOldWeekly(currentWeek: 3, maxWeek: 5);
    await pumpPage(tester);

    await tester.tap(find.text('线性代数'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('week-mode-all')));
    await tester.pumpAndSettle();
    expect(find.text('已改成整门课：这次修改会作用于所有周，不拆分'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '线性代数B');
    await tester.ensureVisible(find.text('保存'));
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final rows = await ScheduleRepository(db).all();
    expect(rows, hasLength(1), reason: '显式整门改不拆分');
    expect(rows.single.title, '线性代数B');
    expect(rows.single.weeksMask, 0);
    expect(rows.single.weekFrom, 1);

    await goToWeek(tester, 4);
    expect(find.text('线性代数B'), findsOneWidget);
  });

  testWidgets('R29：显式改选「自选周」→ 整门课改写原行 mask，不拆分', (tester) async {
    await seedOldWeekly(currentWeek: 3, maxWeek: 5);
    await pumpPage(tester);

    await tester.tap(find.text('线性代数'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('week-mode-custom')));
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(
      find.byKey(const ValueKey('week-custom-field')),
    );
    expect(
      field.controller!.text,
      '3',
      reason: '从「仅第 W 周」切到自选周时预填 W',
    );
    await tester.enterText(
      find.byKey(const ValueKey('week-custom-field')),
      '2-4',
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('保存'));
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final rows = await ScheduleRepository(db).all();
    expect(rows, hasLength(1), reason: '显式自选周是整门修改，不拆分');
    expect(rows.single.weeksMask, weeksToMask([2, 3, 4]));
    expect(rows.single.weekFrom, 1, reason: '整门修改不动原行 weekFrom');

    await goToWeek(tester, 2);
    expect(find.text('线性代数'), findsOneWidget);
    await goToWeek(tester, 5);
    expect(find.text('线性代数'), findsNothing);
  });

  testWidgets('R29：mask≠0 的课整门编辑不变：单周课改课名不拆分、无「仅第 W 周」',
      (tester) async {
    final p = kDefaultPeriodTimes;
    await ScheduleRepository(db).replaceAllDetailed(
      slots: [
        TimetableSlotDraft(
          course: ParsedCourse(
            weekday: DateTime.now().weekday,
            startMin: p[0].startMin,
            endMin: p[1].endMin,
            title: '只排第 3 周的课',
            location: 'B101',
          ),
          weeksMask: weekBit(3),
          fromPeriod: 1,
          toPeriod: 2,
          weekFrom: 3,
          weekTo: 3,
        ),
      ],
      semesterStart: startForWeek(3),
      maxWeek: 5,
    );
    await pumpPage(tester);
    expect(find.text('只排第 3 周的课'), findsOneWidget);

    await tester.tap(find.text('只排第 3 周的课'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('week-mode-only-week')), findsNothing);
    expect(find.byKey(const ValueKey('week-scope-hint')), findsNothing);
    expect(
      find.byType(TextField),
      findsNWidgets(3),
      reason: '单周课默认自选周，展开自选周输入框',
    );
    await tester.enterText(find.byType(TextField).first, '只排第 3 周的课B');
    await tester.ensureVisible(find.text('保存'));
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final rows = await ScheduleRepository(db).all();
    expect(rows, hasLength(1), reason: 'mask≠0 保持整门编辑，不拆分');
    expect(rows.single.title, '只排第 3 周的课B');
    expect(rows.single.weeksMask, weekBit(3));
    expect(rows.single.weekFrom, 3);
    expect(rows.single.weekTo, 3);
  });

  testWidgets('R29：无开学日：改整门、删整条，面板提示无法知道第几周', (tester) async {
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
    await pumpPage(tester);

    await tester.tap(find.text('线性代数'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('week-mode-only-week')), findsNothing);
    expect(find.textContaining('还没设开学日，无法知道现在是第几周'), findsOneWidget);
    expect(find.textContaining('点「删掉」会把整门课'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '线性代数B');
    await tester.ensureVisible(find.text('保存'));
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    var rows = await ScheduleRepository(db).all();
    expect(rows, hasLength(1), reason: '无当前周：整门改，不拆分');
    expect(rows.single.title, '线性代数B');
    expect(rows.single.weeksMask, 0);

    await tester.tap(find.text('线性代数B'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('删掉'));
    await tester.pumpAndSettle();
    rows = await ScheduleRepository(db).all();
    expect(rows, isEmpty, reason: '无当前周：删整条');
    expect(find.text('还没有课表'), findsOneWidget);
  });

  testWidgets('R29：单周学期（maxWeek=1）改/删 mask=0 课：直接改/删原行，不建空 mask 行',
      (tester) async {
    await seedOldWeekly(currentWeek: 1, maxWeek: 1);
    await pumpPage(tester);
    expect(find.textContaining('第 1 周'), findsWidgets);

    await tester.tap(find.text('线性代数'));
    await tester.pumpAndSettle();
    expect(find.text('仅第 1 周'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '线性代数B');
    await tester.ensureVisible(find.text('保存'));
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    var rows = await ScheduleRepository(db).all();
    expect(rows, hasLength(1), reason: '单周学期不拆出空 mask 行');
    expect(rows.single.title, '线性代数B');
    expect(rows.single.weeksMask, weekBit(1));
    expect(rows.single.weekFrom, 1);
    expect(rows.single.weekTo, 1);

    // 重新种一门 mask=0 的课：删除应直接删整行。
    await seedOldWeekly(currentWeek: 1, maxWeek: 1);
    await tester.pumpWidget(const SizedBox.shrink());
    await pumpPage(tester);
    await tester.tap(find.text('线性代数'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('删掉'));
    await tester.pumpAndSettle();
    rows = await ScheduleRepository(db).all();
    expect(rows, isEmpty, reason: '单周学期删除直接删整行');
  });

  testWidgets('R29：拆分撞唯一键 → 回滚并提示，不留脏数据', (tester) async {
    final p = kDefaultPeriodTimes;
    final weekday = DateTime.now().weekday;
    final repo = ScheduleRepository(db);
    await repo.replaceAllDetailed(
      slots: [
        TimetableSlotDraft(
          course: ParsedCourse(
            weekday: weekday,
            startMin: p[0].startMin,
            endMin: p[1].endMin,
            title: '冲突课',
            location: 'A101',
          ),
          weeksMask: 0,
          fromPeriod: 1,
          toPeriod: 2,
          weekFrom: 1,
          weekTo: 5,
        ),
        TimetableSlotDraft(
          course: ParsedCourse(
            weekday: weekday,
            startMin: p[0].startMin,
            endMin: p[1].endMin,
            title: '冲突课',
            location: 'B202',
          ),
          weeksMask: weeksToMask([2, 3, 4, 5]),
          fromPeriod: 1,
          toPeriod: 2,
          weekFrom: 2,
          weekTo: 5,
        ),
      ],
      semesterStart: startForWeek(1),
      maxWeek: 5,
    );
    await pumpPage(tester);
    expect(
      find.text('冲突课'),
      findsOneWidget,
      reason: '第 1 周只显示 mask=0 的那条',
    );

    await tester.tap(find.text('冲突课'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '冲突课B');
    await tester.ensureVisible(find.text('保存'));
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(find.text('这个时间已经有一门课了，先改掉那一门'), findsOneWidget);
    final rows = await repo.all();
    expect(rows, hasLength(2), reason: '事务回滚，不产生脏数据');
    final a = rows.firstWhere((r) => r.locationText == 'A101');
    final b = rows.firstWhere((r) => r.locationText == 'B202');
    expect(a.title, '冲突课');
    expect(a.weeksMask, 0);
    expect(a.weekFrom, 1);
    expect(a.weekTo, 5);
    expect(b.title, '冲突课');
    expect(b.weeksMask, weeksToMask([2, 3, 4, 5]));
    expect(b.weekFrom, 2);
    expect(find.text('冲突课B'), findsNothing, reason: '回滚后第 1 周仍是旧课');
  });

  testWidgets('R29：第 W 周删掉旧课后可再补回同名同时间的课（单周新增写 weekFrom=W）',
      (tester) async {
    await seedOldWeekly(currentWeek: 3, maxWeek: 5);
    await pumpPage(tester);

    // 第 3 周只删当周：留下「除 3 外」原行（weekFrom=1）。
    await tester.tap(find.text('线性代数'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('删掉'));
    await tester.pumpAndSettle();
    expect(find.text('线性代数'), findsNothing);
    expect((await ScheduleRepository(db).all()).single.weekFrom, 1);

    // 在当周同一格补回同名同时间的课：默认周次=第 3 周；若 add 仍留 weekFrom=1
    // 会与「除 3 外」原行撞唯一键，被误报成「这个时间已经有一门课了」。
    final today = DateTime.now().weekday;
    final cell = find.byKey(ValueKey('cell-$today-1'));
    await tester.ensureVisible(cell);
    await tester.pumpAndSettle();
    await tester.tap(cell);
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(
      find.byKey(const ValueKey('week-custom-field')),
    );
    expect(field.controller!.text, '3');
    await tester.enterText(find.byType(TextField).first, '线性代数');
    await tester.ensureVisible(find.text('保存'));
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final rows = await ScheduleRepository(db).all();
    expect(rows, hasLength(2), reason: '补回当周：原行「除 3 外」+ 新行「仅第 3 周」');
    final oldRow = rows.firstWhere((r) => r.weeksMask != weekBit(3));
    final added = rows.firstWhere((r) => r.weeksMask == weekBit(3));
    expect(oldRow.weeksMask, maskExceptWeek(0, 3, maxWeek: 5));
    expect(oldRow.weekFrom, 1);
    expect(added.title, '线性代数');
    expect(added.weekday, today);
    expect(added.startMin, kDefaultPeriodTimes[0].startMin);
    expect(added.weekFrom, 3);
    expect(added.weekTo, 3);
    expect(find.text('线性代数'), findsOneWidget, reason: '第 3 周又显示回来了');

    await goToWeek(tester, 2);
    expect(find.text('线性代数'), findsOneWidget, reason: '其它周仍是原行');
  });
}
