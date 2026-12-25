import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/icons/phosphor_icons.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/schedule_repository.dart';
import 'package:student_overview/domain/timetable/course_parser.dart';
import 'package:student_overview/domain/timetable/period_times.dart';
import 'package:student_overview/domain/timetable/week_mask.dart';
import 'package:student_overview/features/timetable/import_weeks_sheet.dart';
import 'package:student_overview/features/timetable/timetable_page.dart';

/// R29 W3：截图导入周次选项弹层（`import_weeks_sheet.dart`）。
///
/// 钉住的契约：
/// - 默认选「暂按每周都上（全部周）」→ 确认落库 `weeksMask = 0`（每周都可见）；
/// - 选「只排到某一周」→ 确认落库 `weekBit(N)`（只在第 N 周可见）；
/// - 周数默认 = 当前显示周（`selectedWeek ?? weekNumberFor(now, 开学日)`）；
/// - 没开学日：默认第 1 周 + 弹层常驻提示；
/// - 取消 / 点遮罩 → 返回 null、不写库、旧课表原样保留；
/// - 非法周数 → 弹层不关、不写库、输入框报范围错误；输入变化清错误；
/// - 上限：有 maxWeek 用 maxWeek（夹 1..53），无 maxWeek 用 53。
void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  String dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// 开学日：让「今天」正好落在第 [week] 周（1 = 本周是第 1 周）。
  DateTime startDateForWeek(int week) =>
      mondayOfWeek(DateTime.now()).subtract(Duration(days: (week - 1) * 7));

  /// 一条今天能显示的截图导入课（周一 1 节）。
  ParsedCourse importCourse({String title = '导入课A'}) => ParsedCourse(
        weekday: 1,
        startMin: 8 * 60,
        endMin: 8 * 60 + 45,
        title: title,
        location: 'A101',
      );

  Future<void> pumpPage(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dbProvider.overrideWithValue(db)],
        child: const MaterialApp(home: TimetablePage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// 用周次选择弹层切到第 [week] 周。
  Future<void> pickWeek(WidgetTester tester, int week) async {
    await tester.tap(find.byKey(const ValueKey('week-picker')));
    await tester.pumpAndSettle();
    final option = find.byKey(ValueKey('week-option-$week'));
    await tester.ensureVisible(option);
    await tester.pumpAndSettle();
    await tester.tap(option);
    await tester.pumpAndSettle();
  }

  /// 最小 host 页：点「打开」调用 [open]，返回结果（含 null）依次记进 [results]。
  Future<void> pumpHost(
    WidgetTester tester,
    Future<int?> Function(BuildContext context) open,
    List<int?> results,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: FilledButton(
                key: const ValueKey('host-open'),
                onPressed: () async => results.add(await open(context)),
                child: const Text('打开'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('host-open')));
    await tester.pumpAndSettle();
  }

  /// 滚动到可视后点带 key 的控件并等动画结束（弹层在 800×600 内可滚）。
  Future<void> tapKey(WidgetTester tester, String key) async {
    final target = find.byKey(ValueKey(key));
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  String inputText(WidgetTester tester) => tester
      .widget<TextField>(find.byKey(const ValueKey('import-weeks-input')))
      .controller!
      .text;

  final inputFinder = find.byKey(const ValueKey('import-weeks-input'));

  test('defaultImportWeek：当前周 / 已选周 / 夹取 1..上限 / 无开学日按第 1 周', () {
    final now = DateTime(2026, 12, 25, 10);
    // 开学日是两周前的周一 → 今天（周五）落在第 3 周。
    final start = mondayOfWeek(now).subtract(const Duration(days: 14));
    expect(weekNumberFor(now, start), 3);

    expect(
      defaultImportWeek(semesterStart: start, maxWeek: 6, now: now),
      3,
      reason: '没翻周次时默认就是当前显示的第 3 周',
    );
    expect(
      defaultImportWeek(
        selectedWeek: 5,
        semesterStart: start,
        maxWeek: 6,
        now: now,
      ),
      5,
      reason: '用户翻到第 5 周再导入，默认周跟当前显示周走',
    );
    expect(
      defaultImportWeek(
        selectedWeek: 5,
        semesterStart: start,
        maxWeek: null,
        now: now,
      ),
      5,
      reason: '没设 maxWeek 时按 1..53 夹，5 原样保留',
    );
    expect(
      defaultImportWeek(
        selectedWeek: 9,
        semesterStart: start,
        maxWeek: 6,
        now: now,
      ),
      6,
      reason: '默认周要夹到 maxWeek',
    );
    expect(
      defaultImportWeek(
        selectedWeek: 0,
        semesterStart: start,
        maxWeek: 6,
        now: now,
      ),
      1,
      reason: '默认周下限是 1',
    );
    expect(
      defaultImportWeek(
        selectedWeek: 60,
        semesterStart: start,
        maxWeek: null,
        now: now,
      ),
      53,
      reason: '没设 maxWeek 时上限是 53',
    );
    expect(
      defaultImportWeek(semesterStart: start, maxWeek: 0, now: now),
      1,
      reason: 'maxWeek<=0 夹到 1',
    );
    expect(defaultImportWeek(now: now), 1, reason: '没开学日默认从第 1 周算');
    expect(
      defaultImportWeek(semesterStart: null, maxWeek: 6, now: now),
      1,
      reason: '没开学日即使有 maxWeek 也按第 1 周算（弹层提示同口径）',
    );
  });

  testWidgets('选①默认「每周都上」：落库 mask=0，第 3 周和第 4 周都可见', (tester) async {
    final start = startDateForWeek(3);
    final repo = ScheduleRepository(db);
    await repo.saveSemester(start: dateOnly(start), maxWeek: 6);
    final results = <int?>[];

    await pumpHost(
      tester,
      (context) => commitScreenshotImport(
        context: context,
        repository: repo,
        courses: [importCourse()],
        periods: const [],
        defaultWeek: defaultImportWeek(semesterStart: start, maxWeek: 6),
        maxWeek: 6,
        hasSemesterStart: true,
      ),
      results,
    );

    expect(find.text('这份课表先按什么周次算？'), findsOneWidget);
    expect(find.byKey(const ValueKey('import-weeks-all')), findsOneWidget);
    expect(find.byKey(const ValueKey('import-weeks-single')), findsOneWidget);
    expect(
      inputFinder,
      findsNothing,
      reason: '默认选中①「暂按每周都上」，不显示周数输入',
    );
    expect(
      find.byKey(const ValueKey('import-weeks-no-semester-hint')),
      findsNothing,
      reason: '有开学日时不显示无开学日提示',
    );

    // 默认选中①：主色对勾只在①卡片尾部；②没有。
    final allCheck = find.descendant(
      of: find.byKey(const ValueKey('import-weeks-all')),
      matching: find.byIcon(PhosphorFill.check),
    );
    expect(allCheck, findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('import-weeks-single')),
        matching: find.byIcon(PhosphorFill.check),
      ),
      findsNothing,
    );
    expect(
      tester.widget<Icon>(allCheck).color,
      Theme.of(tester.element(allCheck)).colorScheme.primary,
      reason: '选中对勾用主题主色',
    );

    // 两个选项的文案都在。
    expect(find.text('暂按每周都上（全部周）'), findsOneWidget);
    expect(
      find.text('每门课都排到每一周；之后在周视图里改或删，只影响当前那一周'),
      findsOneWidget,
    );
    expect(find.text('只排到某一周'), findsOneWidget);
    expect(find.text('整张课表只排到你填的那一周，其它周不显示'), findsOneWidget);
    expect(find.text('取消'), findsOneWidget);
    expect(find.text('开始导入'), findsOneWidget);

    await tapKey(tester, 'import-weeks-confirm');
    expect(results, [0], reason: '选①返回 0 = 每周都上（全部周）');
    expect(
      importSavedMessage(1, 0),
      '已保存 1 门课',
      reason: '选① 成功提示保持旧文案（不带周数）',
    );

    final rows = await repo.all();
    expect(rows, hasLength(1));
    expect(rows.single.title, '导入课A');
    expect(rows.single.weeksMask, 0, reason: '选① = weeksMask 0，不做周次过滤');

    // 课表页：第 3 周（本周）可见；切到第 4 周仍可见。
    await pumpPage(tester);
    expect(find.textContaining('第 3 周'), findsWidgets);
    expect(find.text('导入课A'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('week-next')));
    await tester.pumpAndSettle();
    expect(find.textContaining('第 4 周'), findsWidgets);
    expect(find.text('导入课A'), findsOneWidget);
  });

  testWidgets('选②只排到某一周：填 5 → mask=weekBit(5)、weekFrom=5、weekTo=5；只在第 5 周可见',
      (tester) async {
    final start = startDateForWeek(3);
    final repo = ScheduleRepository(db);
    await repo.saveSemester(start: dateOnly(start), maxWeek: 6);
    final results = <int?>[];

    await pumpHost(
      tester,
      (context) => commitScreenshotImport(
        context: context,
        repository: repo,
        courses: [importCourse()],
        periods: kDefaultPeriodTimes,
        defaultWeek: defaultImportWeek(semesterStart: start, maxWeek: 6),
        maxWeek: 6,
        hasSemesterStart: true,
      ),
      results,
    );

    await tapKey(tester, 'import-weeks-single');
    expect(inputFinder, findsOneWidget, reason: '选②才显示周数输入');
    expect(inputText(tester), '3', reason: '输入框初始 = 默认周（当前第 3 周）');
    await tester.enterText(inputFinder, '5');
    await tester.pumpAndSettle();
    await tapKey(tester, 'import-weeks-confirm');

    expect(results, [weekBit(5)], reason: '选②返回只排第 5 周的单周位图');
    expect(
      importSavedMessage(1, weekBit(5)),
      '已保存 1 门课（只排到第 5 周）',
      reason: '选② 成功提示带周数（当前周看不到时也知道排到哪周）',
    );
    final rows = await repo.all();
    expect(rows, hasLength(1));
    expect(rows.single.title, '导入课A');
    expect(rows.single.weeksMask, weekBit(5));
    expect(rows.single.weekFrom, 5, reason: 'weekFrom 取位图最小周（避唯一键）');
    expect(rows.single.weekTo, 5, reason: 'weekTo 取位图最大周');

    // 截图带的作息一并落库（commit 把 periods 透传给 replaceAll）。
    final savedPeriods = await repo.periodTimes();
    expect(savedPeriods, hasLength(kDefaultPeriodTimes.length));
    expect(savedPeriods.first.index, kDefaultPeriodTimes.first.index);
    expect(savedPeriods.first.startMin, kDefaultPeriodTimes.first.startMin);
    expect(savedPeriods.first.endMin, kDefaultPeriodTimes.first.endMin);

    // 第 4 周不可见；第 5 周可见；第 6 周不可见。
    await pumpPage(tester);
    await pickWeek(tester, 4);
    expect(find.textContaining('第 4 周'), findsWidgets);
    expect(find.text('导入课A'), findsNothing);
    await pickWeek(tester, 5);
    expect(find.textContaining('第 5 周'), findsWidgets);
    expect(find.text('导入课A'), findsOneWidget);
    await pickWeek(tester, 6);
    expect(find.textContaining('第 6 周'), findsWidgets);
    expect(find.text('导入课A'), findsNothing);
  });

  testWidgets('弹层周数默认 = 当前显示周：第 3 周初值 3，已选第 5 周初值 5；范围提示含 maxWeek',
      (tester) async {
    final start = startDateForWeek(3);
    final results = <int?>[];

    await pumpHost(
      tester,
      (context) => pickImportWeeksMask(
        context,
        defaultWeek: defaultImportWeek(semesterStart: start, maxWeek: 6),
        maxWeek: 6,
        hasSemesterStart: true,
      ),
      results,
    );

    expect(find.text('这份课表先按什么周次算？'), findsOneWidget);
    expect(inputFinder, findsNothing, reason: '默认选中①时没有输入框');
    await tapKey(tester, 'import-weeks-single');
    expect(inputText(tester), '3', reason: '输入框初值 = 当前显示的第 3 周');
    expect(
      find.textContaining('可填 1–6'),
      findsOneWidget,
      reason: 'helperText 带 1..maxWeek 范围',
    );
    expect(
      find.textContaining('默认是当前显示的第 3 周'),
      findsOneWidget,
      reason: 'helperText 提示默认周',
    );
    expect(find.text('排到第几周'), findsOneWidget);
    await tapKey(tester, 'import-weeks-cancel');
    expect(results, [null]);

    // 用户已翻到第 5 周再导入：默认周跟随成 5。
    await pumpHost(
      tester,
      (context) => pickImportWeeksMask(
        context,
        defaultWeek: defaultImportWeek(
          selectedWeek: 5,
          semesterStart: start,
          maxWeek: 6,
        ),
        maxWeek: 6,
        hasSemesterStart: true,
      ),
      results,
    );
    await tapKey(tester, 'import-weeks-single');
    expect(inputText(tester), '5', reason: '已选第 5 周时默认周是 5');
    expect(find.textContaining('默认是当前显示的第 5 周'), findsOneWidget);
    await tapKey(tester, 'import-weeks-cancel');
    expect(results, [null, null]);
  });

  testWidgets('无开学日：常驻提示、默认第 1 周、选②输入框初值 1', (tester) async {
    final results = <int?>[];
    expect(defaultImportWeek(), 1);

    await pumpHost(
      tester,
      (context) => pickImportWeeksMask(
        context,
        defaultWeek: defaultImportWeek(),
        maxWeek: 6,
        hasSemesterStart: false,
      ),
      results,
    );

    expect(find.text('这份课表先按什么周次算？'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('import-weeks-no-semester-hint')),
      findsOneWidget,
    );
    expect(
      find.text('还没设开学日，默认从第 1 周算；设好开学日后，当前周才会自动对上。'),
      findsOneWidget,
    );
    // 默认①；切到②后提示仍在，输入框初值 1。
    expect(inputFinder, findsNothing);
    await tapKey(tester, 'import-weeks-single');
    expect(
      find.byKey(const ValueKey('import-weeks-no-semester-hint')),
      findsOneWidget,
      reason: '无开学日提示在弹层内始终显示（切换选项不消失）',
    );
    expect(inputText(tester), '1', reason: '没开学日时默认周是 1');
    expect(find.textContaining('可填 1–6'), findsOneWidget);
    expect(find.textContaining('默认是当前显示的第 1 周'), findsOneWidget);

    await tapKey(tester, 'import-weeks-cancel');
    expect(results, [null]);
  });

  testWidgets('取消 / 点遮罩关闭：返回 null、不写库、旧课表原样保留', (tester) async {
    final start = startDateForWeek(3);
    final repo = ScheduleRepository(db);
    await repo.saveSemester(start: dateOnly(start), maxWeek: 6);
    await repo.replaceAll([
      ParsedCourse(
        weekday: 2,
        startMin: 10 * 60,
        endMin: 10 * 60 + 45,
        title: '旧课B',
        location: 'B202',
      ),
    ]);
    final results = <int?>[];

    Future<int?> open(BuildContext context) => commitScreenshotImport(
          context: context,
          repository: repo,
          courses: [importCourse()],
          periods: const [],
          defaultWeek: defaultImportWeek(semesterStart: start, maxWeek: 6),
          maxWeek: 6,
          hasSemesterStart: true,
        );

    await pumpHost(tester, open, results);
    expect(find.text('这份课表先按什么周次算？'), findsOneWidget);
    await tapKey(tester, 'import-weeks-cancel');
    expect(results, [null], reason: '点「取消」→ Future 返回 null');
    expect(find.text('这份课表先按什么周次算？'), findsNothing);
    var rows = await repo.all();
    expect(rows, hasLength(1));
    expect(rows.single.title, '旧课B', reason: '取消 = 取消本次导入，旧课表原样保留');
    expect(rows.single.weeksMask, 0);

    // 再打开一次，点遮罩关闭：同样返回 null、不写库。
    await tester.tap(find.byKey(const ValueKey('host-open')));
    await tester.pumpAndSettle();
    expect(find.text('这份课表先按什么周次算？'), findsOneWidget);
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(find.text('这份课表先按什么周次算？'), findsNothing);
    expect(results, [null, null], reason: '点遮罩关闭 → Future 返回 null');
    rows = await repo.all();
    expect(rows, hasLength(1));
    expect(rows.single.title, '旧课B', reason: '点遮罩关闭也不落库');
    expect(rows.single.weeksMask, 0);
  });

  testWidgets('非法周数：弹层不关、提示 1–6 范围、不落库；输入变化清错，改对后落库单周位',
      (tester) async {
    final start = startDateForWeek(3);
    final repo = ScheduleRepository(db);
    await repo.saveSemester(start: dateOnly(start), maxWeek: 6);
    final results = <int?>[];

    await pumpHost(
      tester,
      (context) => commitScreenshotImport(
        context: context,
        repository: repo,
        courses: [importCourse()],
        periods: const [],
        defaultWeek: defaultImportWeek(semesterStart: start, maxWeek: 6),
        maxWeek: 6,
        hasSemesterStart: true,
      ),
      results,
    );
    await tapKey(tester, 'import-weeks-single');
    final input = inputFinder;
    expect(input, findsOneWidget);

    Future<void> expectInvalid(String text) async {
      await tester.enterText(input, text);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('周数要填'),
        findsNothing,
        reason: '输入变化先清掉上一次的错误',
      );
      await tapKey(tester, 'import-weeks-confirm');
      expect(
        find.text('这份课表先按什么周次算？'),
        findsOneWidget,
        reason: '非法输入（$text）不能关掉弹层',
      );
      expect(
        find.text('周数要填 1–6 之间的整数'),
        findsOneWidget,
        reason: '输入框下报 1–6 范围错误',
      );
      expect(results, isEmpty, reason: '非法输入（$text）不返回结果、不写库');
      expect(await repo.all(), isEmpty, reason: '非法输入（$text）不落库');
    }

    await expectInvalid('0');
    await expectInvalid('7');
    await expectInvalid('abc');
    await expectInvalid('');
    await expectInvalid('-1');

    // 重选①：错误随输入框消失，不再校验周数文本。
    await tapKey(tester, 'import-weeks-all');
    expect(input, findsNothing);
    expect(find.textContaining('周数要填'), findsNothing);

    // 切回②，填合法值 4 → 确认：落库只有第 4 周。
    await tapKey(tester, 'import-weeks-single');
    await tester.enterText(input, '4');
    await tester.pumpAndSettle();
    await tapKey(tester, 'import-weeks-confirm');
    expect(find.text('这份课表先按什么周次算？'), findsNothing);
    expect(results, [weekBit(4)]);
    final rows = await repo.all();
    expect(rows, hasLength(1));
    expect(rows.single.weeksMask, weekBit(4));
    expect(rows.single.weekFrom, 4);
    expect(rows.single.weekTo, 4);
  });

  testWidgets('周数上限：无 maxWeek 时 1–53（54 报错、53 合法）；maxWeek=1 时只认第 1 周',
      (tester) async {
    final start = startDateForWeek(3);
    final repo = ScheduleRepository(db);
    await repo.saveSemester(start: dateOnly(start), maxWeek: null);
    final results = <int?>[];

    await pumpHost(
      tester,
      (context) => commitScreenshotImport(
        context: context,
        repository: repo,
        courses: [importCourse()],
        periods: const [],
        defaultWeek: defaultImportWeek(semesterStart: start, maxWeek: null),
        maxWeek: null,
        hasSemesterStart: true,
      ),
      results,
    );
    await tapKey(tester, 'import-weeks-single');
    expect(inputText(tester), '3');
    expect(
      find.textContaining('可填 1–53'),
      findsOneWidget,
      reason: '没设 maxWeek 时范围 1–53',
    );

    await tester.enterText(inputFinder, '54');
    await tester.pumpAndSettle();
    await tapKey(tester, 'import-weeks-confirm');
    expect(find.text('这份课表先按什么周次算？'), findsOneWidget);
    expect(find.text('周数要填 1–53 之间的整数'), findsOneWidget);
    expect(results, isEmpty);
    expect(await repo.all(), isEmpty);

    await tester.enterText(inputFinder, '53');
    await tester.pumpAndSettle();
    await tapKey(tester, 'import-weeks-confirm');
    expect(results, [weekBit(53)], reason: '没设 maxWeek 时第 53 周合法');
    var rows = await repo.all();
    expect(rows, hasLength(1));
    expect(rows.single.weeksMask, weekBit(53));
    expect(rows.single.weekFrom, 53);
    expect(rows.single.weekTo, 53);

    // 边界：maxWeek=1 时默认周夹到 1，只能填 1。
    await pumpHost(
      tester,
      (context) => commitScreenshotImport(
        context: context,
        repository: repo,
        courses: [importCourse(title: '导入课B')],
        periods: const [],
        defaultWeek: defaultImportWeek(semesterStart: start, maxWeek: 1),
        maxWeek: 1,
        hasSemesterStart: true,
      ),
      results,
    );
    await tapKey(tester, 'import-weeks-single');
    expect(inputText(tester), '1', reason: '默认周夹到 maxWeek=1');
    expect(find.textContaining('可填 1–1'), findsOneWidget);

    await tester.enterText(inputFinder, '2');
    await tester.pumpAndSettle();
    await tapKey(tester, 'import-weeks-confirm');
    expect(find.text('这份课表先按什么周次算？'), findsOneWidget);
    expect(find.text('周数要填 1–1 之间的整数'), findsOneWidget);
    expect(results, [weekBit(53)], reason: 'maxWeek=1 时第 2 周非法');

    await tester.enterText(inputFinder, '1');
    await tester.pumpAndSettle();
    await tapKey(tester, 'import-weeks-confirm');
    expect(results, [weekBit(53), weekBit(1)]);
    rows = await repo.all();
    expect(rows, hasLength(1));
    expect(rows.single.title, '导入课B');
    expect(rows.single.weeksMask, weekBit(1));
    expect(rows.single.weekFrom, 1);
    expect(rows.single.weekTo, 1);
  });
}
