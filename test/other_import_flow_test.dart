import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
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

/// R9 W3：其他学校课表（Excel / CSV / ICS）的导入入口与完整链路。
///
/// 原生选文件与 PDFBox 用 mock 替代：`pickFile` 返回一个真实 fixture 路径，
/// 其余（读文件、解析、开学日、校对页、落库、周次切换）全走生产代码。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('cn.pcxx.student_overview/pdf');
  const icsFixture = 'test/fixtures/other_school.ics';
  const xlsxFixture = 'test/fixtures/other_school.xlsx';
  const csvFixture = 'test/fixtures/other_school.csv';
  const matrixFixture = 'test/fixtures/r13_matrix_sanitized.xlsx';

  late AppDatabase db;
  String? pickResult;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    pickResult = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'pickFile') return pickResult;
      if (call.method == 'pickPdf') return null;
      return null;
    });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    await db.close();
  });

  Future<void> pumpPage(WidgetTester tester) async {
    // 用高一点的测试视口：校对页 5–6 门课不用滚动就能全部断言到。
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dbProvider.overrideWithValue(db)],
        child: const MaterialApp(home: TimetablePage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  // 导入期间 `_busy` 为 true，进度条一直动，不能 pumpAndSettle；
  // 按帧推进直到目标出现（最多 4 秒）。
  Future<void> pumpUntil(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (finder.evaluate().isNotEmpty) return;
    }
  }

  /// 从「导入课表」入口走「从文件导入」（空课表页是直接的文件按钮）。
  Future<void> pickFile(WidgetTester tester) async {
    if (find.byKey(const ValueKey('import-file-empty')).evaluate().isNotEmpty) {
      await tester.tap(find.byKey(const ValueKey('import-file-empty')));
    } else {
      await tester.tap(find.byKey(const ValueKey('import-action')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('import-file-item')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('import-file-item')));
    }
    await tester.pump();
  }

  Future<void> seedOld({
    String? start,
    int? maxWeek,
  }) async {
    final p = kDefaultPeriodTimes;
    await ScheduleRepository(db).replaceAllDetailed(
      slots: [
        TimetableSlotDraft(
          course: ParsedCourse(
            weekday: 1,
            startMin: p[0].startMin,
            endMin: p[1].endMin,
            title: '旧的课',
            location: '旧教室',
          ),
          fromPeriod: 1,
          toPeriod: 2,
        ),
      ],
      unscheduled: const [
        UnscheduledCourseDraft(title: '旧的未排课', credits: '10.0'),
      ],
      semesterStart: start,
      maxWeek: maxWeek,
    );
  }

  /// 从周次选择器里选第 [week] 周（不依赖系统日期，周次内容可确定断言）。
  Future<void> showWeek(WidgetTester tester, int week) async {
    await tester.tap(find.byKey(const ValueKey('week-picker')));
    await tester.pumpAndSettle();
    expect(find.text('选择周次'), findsOneWidget);
    final option = find.byKey(ValueKey('week-option-$week'));
    await tester.scrollUntilVisible(option, 120,
        scrollable: find.byType(Scrollable).last);
    await tester.tap(option);
    await tester.pumpAndSettle();
  }

  testWidgets('ICS：无开学日先弹窗填 2026-08-31 → 校对页 → 落库；周次/节次/教室与 fixtures 一致',
      (tester) async {
    pickResult = icsFixture;
    await pumpPage(tester);
    expect(find.byKey(const ValueKey('import-file-empty')), findsOneWidget);
    expect(find.byKey(const ValueKey('import-screenshot-empty')), findsOneWidget);
    expect(find.text('从截图导入（OCR）'), findsOneWidget);
    expect(find.text('从文件导入（PDF / Excel / ICS）'), findsOneWidget);
    expect(find.text('或者手动加一门课'), findsOneWidget);

    await pickFile(tester);
    await pumpUntil(tester, find.text('开学日期'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('开学日期'), findsOneWidget);
    final field = tester.widget<TextField>(
      find.byKey(const ValueKey('semester-start-field')),
    );
    expect(field.controller!.text, isEmpty);

    await tester.enterText(
      find.byKey(const ValueKey('semester-start-field')),
      '2026-08-31',
    );
    await tester.tap(find.byKey(const ValueKey('semester-start-confirm')));
    await pumpUntil(tester, find.text('确认导入的课表'));
    await tester.pump(const Duration(milliseconds: 400));

    // 校对页：5 门有排课、0 门未排课；每门课的节次/教室/周次都对得上。
    expect(find.text('确认导入的课表'), findsOneWidget);
    expect(
      find.text('开学日期：2026-08-31（所在自然周算第 1 周）\n共 5 门有排课，0 门未排课。'),
      findsOneWidget,
    );
    for (final name in const [
      '高等数学A(上) 理工类',
      '线性代数',
      '大学英语（听说）',
      '程序设计基础',
      '大学物理(下)',
    ]) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
    expect(find.textContaining('周一 第 1–2 节 · 主楼A-201'), findsOneWidget);
    expect(find.textContaining('周二 第 3–4 节 · 西区B-108'), findsOneWidget);
    expect(find.textContaining('周二 第 5–6 节'), findsOneWidget);
    expect(find.textContaining('周三 第 5–6 节 · 三教305'), findsOneWidget);
    expect(find.textContaining('周四 第 5–6 节'), findsOneWidget);
    expect(find.textContaining('周五 第 7–8 节 · 机房302'), findsOneWidget);
    expect(find.text('1–16 周'), findsOneWidget);
    expect(find.text('1–13 单周'), findsOneWidget);
    expect(find.text('1–8 周'), findsNWidgets(2));
    expect(find.text('1–7 周'), findsOneWidget);
    expect(find.text('2–16 双周'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('pdf-review-save')));
    await tester.pumpAndSettle();

    final repo = ScheduleRepository(db);
    final slots = await repo.all();
    final sem = await repo.semesterInfo();
    // 按 weekday、startMin 排序：周一高数；周二线性代数、大英；周三大物；周四大英；周五程序。
    expect(slots.map((s) => s.title).toList(), [
      '高等数学A(上) 理工类',
      '线性代数',
      '大学英语（听说）',
      '大学物理(下)',
      '大学英语（听说）',
      '程序设计基础',
    ]);
    expect(slots.map((s) => s.weekday).toList(), [1, 2, 2, 3, 4, 5]);
    expect(slots.map((s) => '${s.fromPeriod}-${s.toPeriod}').toList(), [
      '1-2',
      '3-4',
      '5-6',
      '5-6',
      '5-6',
      '7-8',
    ]);
    expect(slots.map((s) => s.locationText).toList(), [
      '主楼A-201',
      '西区B-108',
      null,
      '三教305',
      null,
      '机房302',
    ]);
    expect(slots[0].weeksMask, weeksToMask([for (var w = 1; w <= 16; w++) w]));
    expect(slots[0].weekFrom, 1);
    expect(slots[0].weekTo, 16);
    expect(slots[0].startMin, 8 * 60);
    expect(slots[0].endMin, 9 * 60 + 35);
    expect(slots[1].weeksMask, weeksToMask([1, 3, 5, 7, 9, 11, 13]));
    expect(slots[1].weekFrom, 1);
    expect(slots[1].weekTo, 13);
    expect(slots[2].weeksMask, weeksToMask([for (var w = 1; w <= 8; w++) w]));
    expect(slots[3].weeksMask, weeksToMask([2, 4, 6, 8, 10, 12, 14, 16]));
    expect(slots[3].weekFrom, 2);
    expect(slots[3].weekTo, 16);
    expect(slots[4].weeksMask, weeksToMask([for (var w = 1; w <= 8; w++) w]));
    expect(slots[5].weeksMask, weeksToMask([for (var w = 1; w <= 7; w++) w]));
    expect(await repo.unscheduledCourses(), isEmpty);
    expect(sem.start, '2026-08-31');
    expect(sem.maxWeek, 16);
    expect(
      find.text('已导入 6 条排课，0 门未排课'),
      findsOneWidget,
    );

    // 保存后周次切换：第 1 周有高数/线性代数/大英×2/程序，没有大物；第 2 周大物出现、线性代数消失。
    expect(find.byKey(const ValueKey('week-picker')), findsOneWidget);
    await showWeek(tester, 1);
    expect(find.text('高等数学A(上) 理工类'), findsOneWidget);
    expect(find.text('线性代数'), findsOneWidget);
    expect(find.text('大学英语（听说）'), findsNWidgets(2));
    expect(find.text('程序设计基础'), findsOneWidget);
    expect(find.text('大学物理(下)'), findsNothing);

    await showWeek(tester, 2);
    expect(find.text('大学物理(下)'), findsOneWidget);
    expect(find.text('线性代数'), findsNothing);
    expect(find.text('大学英语（听说）'), findsNWidgets(2));
  });

  testWidgets('Excel：库里已有开学日直接沿用（不再弹窗）；旧课表/未排课被替换；7 门课逐条落库',
      (tester) async {
    await seedOld(start: '2026-08-31', maxWeek: 5);
    pickResult = xlsxFixture;
    await pumpPage(tester);
    // 旧学期最大周 5，今天不在学期内：AppBar 入口仍然可用。
    await pickFile(tester);
    await pumpUntil(tester, find.text('确认导入的课表'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('开学日期'), findsNothing); // 已有开学日 → 不弹窗
    expect(find.text('确认导入的课表'), findsOneWidget);
    expect(
      find.text('开学日期：2026-08-31（所在自然周算第 1 周）\n共 6 门有排课，0 门未排课。'),
      findsOneWidget,
    );
    for (final name in const [
      '高等数学A',
      '大学英语',
      '大学物理',
      '体育（足球，男生）',
      '程序设计基础',
      '形势与政策',
    ]) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
    expect(find.textContaining('周三 第 7–8 节 · 田径场'), findsOneWidget);
    expect(find.textContaining('周三 第 3–4 节'), findsOneWidget); // 教室为空
    expect(find.textContaining('周五 第 3–4 节 · 计算机楼401'), findsOneWidget);
    expect(find.text('1–15 单周'), findsOneWidget); // 体育 1-16 单周
    expect(find.text('4–15 周'), findsNWidgets(2)); // 大学物理两节
    expect(find.text('1–16 周'), findsNWidgets(5)); // 高数×2、大英、程序设计基础×2
    expect(find.text('1–15 周'), findsOneWidget); // 形势与政策：1-8 ∪ 4-15

    await tester.tap(find.byKey(const ValueKey('pdf-review-save')));
    await tester.pumpAndSettle();

    final repo = ScheduleRepository(db);
    final slots = await repo.all();
    final sem = await repo.semesterInfo();
    expect(slots.map((s) => s.title), isNot(contains('旧的课')));
    expect(await repo.unscheduledCourses(), isEmpty);
    expect(slots.length, 9);
    expect(sem.start, '2026-08-31');
    expect(sem.maxWeek, 16);

    List<ScheduleSlot> of(String title) =>
        slots.where((s) => s.title == title).toList();
    // 高等数学A：周一/周三 1–2 节，1–16 周，教101。
    expect(of('高等数学A').map((s) => '${s.weekday}|${s.fromPeriod}-${s.toPeriod}|${s.locationText}').toList(),
        ['1|1-2|教101', '3|1-2|教101']);
    expect(of('高等数学A').every((s) => s.weeksMask == weeksToMask([for (var w = 1; w <= 16; w++) w])), isTrue);
    // 大学英语：周二 3–4 节，1–16 周。
    expect(of('大学英语').single.weekday, 2);
    expect(of('大学英语').single.fromPeriod, 3);
    expect(of('大学英语').single.toPeriod, 4);
    expect(of('大学英语').single.locationText, '外语楼203');
    // 大学物理：周四/周五 5–6 节，4–15 周（5~6 写法）。
    expect(of('大学物理').map((s) => '${s.weekday}|${s.fromPeriod}-${s.toPeriod}').toList(),
        ['4|5-6', '5|5-6']);
    expect(of('大学物理').every((s) => s.weeksMask == weeksToMask([for (var w = 4; w <= 15; w++) w])), isTrue);
    // 体育：周三 7–8 节，1–16 单周。
    final pe = of('体育（足球，男生）').single;
    expect('${pe.weekday}|${pe.fromPeriod}-${pe.toPeriod}|${pe.locationText}', '3|7-8|田径场');
    expect(pe.weeksMask, weeksToMask([1, 3, 5, 7, 9, 11, 13, 15]));
    // 程序设计基础：周三 第3,4节（17 行教室空）、周五 3-4（计算机楼401）；两行同一门课合成一门。
    expect(
      of('程序设计基础').map((s) => '${s.weekday}|${s.fromPeriod}-${s.toPeriod}|${s.locationText}').toList(),
      ['3|3-4|null', '5|3-4|计算机楼401'],
    );
    // 形势与政策：周六 1–2 节，两行 4-15 与 1-8 合并成 1–15 周。
    final policy = of('形势与政策').single;
    expect('${policy.weekday}|${policy.fromPeriod}-${policy.toPeriod}', '6|1-2');
    expect(policy.weeksMask, weeksToMask([for (var w = 1; w <= 15; w++) w]));
    expect(policy.weekFrom, 1);
    expect(policy.weekTo, 15);

    // 周次切换（选第 4 周，不依赖系统日期）：体育（单周）不在，其余都在。
    expect(find.byKey(const ValueKey('week-picker')), findsOneWidget);
    await showWeek(tester, 4);
    expect(find.text('高等数学A'), findsNWidgets(2));
    expect(find.text('大学英语'), findsOneWidget);
    expect(find.text('大学物理'), findsNWidgets(2));
    expect(find.text('程序设计基础'), findsNWidgets(2));
    expect(find.text('形势与政策'), findsOneWidget);
    expect(find.text('体育（足球，男生）'), findsNothing);
  });

  testWidgets('矩阵 Excel：11 门有排课 + 3 门未排课；保存后未排课进 UnscheduledCourses',
      (tester) async {
    await seedOld(start: '2026-08-31', maxWeek: 5);
    pickResult = matrixFixture;
    await pumpPage(tester);
    await pickFile(tester);
    await pumpUntil(tester, find.text('确认导入的课表'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('确认导入的课表'), findsOneWidget);
    expect(
      find.text('开学日期：2026-08-31（所在自然周算第 1 周）\n共 11 门有排课，3 门未排课。'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('pdf-review-save')));
    await tester.pumpAndSettle();

    final repo = ScheduleRepository(db);
    final slots = await repo.all();
    final unscheduled = await repo.unscheduledCourses();
    final sem = await repo.semesterInfo();
    expect(slots.length, 23);
    expect(slots.map((s) => s.title), isNot(contains('旧的课')));
    expect(unscheduled.map((c) => c.title).toList(), [
      '当代大学生国家安全教育',
      '军训',
      '劳动通论与实践创新（一）',
    ]);
    expect(unscheduled.every((c) => c.credits.isEmpty), isTrue);
    expect(sem.start, '2026-08-31');
    expect(sem.maxWeek, 18);

    // 抽查有排课落库：高数周一 1–2、3–18 周，教室是「校区+教室」，教师未入库。
    final gaoshu = slots.where((s) => s.title == '高等数学①㈠').toList();
    expect(gaoshu.length, 3);
    final monday = gaoshu.singleWhere((s) => s.weekday == 1);
    expect(monday.fromPeriod, 1);
    expect(monday.toPeriod, 2);
    expect(monday.locationText, '浑南校区 1号A103');
    expect(monday.weeksMask, weeksToMask([for (var w = 3; w <= 18; w++) w]));
  });

  testWidgets('CSV：空课表页入口；开始节/结束节两列、BOM、引号含逗号；落库与周次切换正确',
      (tester) async {
    // 库里已有开学日（还没课表）：从空课表页的「从文件导入」进入，不弹窗。
    await ScheduleRepository(db)
        .saveSemester(start: '2026-08-31', maxWeek: 19);
    pickResult = csvFixture;
    await pumpPage(tester);
    expect(find.byKey(const ValueKey('import-file-empty')), findsOneWidget);

    await pickFile(tester);
    await pumpUntil(tester, find.text('确认导入的课表'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('开学日期'), findsNothing);
    expect(
      find.text('开学日期：2026-08-31（所在自然周算第 1 周）\n共 6 门有排课，0 门未排课。'),
      findsOneWidget,
    );
    for (final name in const [
      '线性代数',
      '体育（足球，男生）',
      '大学物理',
      '程序设计基础',
      '学术英语',
      '心理健康',
    ]) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
    expect(find.textContaining('周三 第 5–6 节 · 田径场'), findsOneWidget);
    expect(find.textContaining('周日 第 9–10 节 · 教201'), findsOneWidget);
    expect(find.text('1–15 单周'), findsOneWidget);
    expect(find.text('1–15 周'), findsOneWidget); // 学术英语：4-15 ∪ 1-8
    expect(find.text('4–15 周'), findsNWidgets(3)); // 大学物理两节 + 心理健康

    await tester.tap(find.byKey(const ValueKey('pdf-review-save')));
    await tester.pumpAndSettle();

    final repo = ScheduleRepository(db);
    final slots = await repo.all();
    final sem = await repo.semesterInfo();
    expect(slots.length, 8);
    expect(sem.start, '2026-08-31');
    expect(sem.maxWeek, 16);
    List<ScheduleSlot> of(String title) =>
        slots.where((s) => s.title == title).toList();
    expect(of('线性代数').map((s) => '${s.weekday}|${s.fromPeriod}-${s.toPeriod}|${s.locationText}').toList(),
        ['1|1-2|教101', '3|1-2|教101']);
    expect(of('体育（足球，男生）').single.weeksMask, weeksToMask([1, 3, 5, 7, 9, 11, 13, 15]));
    expect(of('大学物理').map((s) => '${s.weekday}|${s.fromPeriod}-${s.toPeriod}|${s.locationText}').toList(),
        ['4|7-8|实验楼305', '5|7-8|实验楼305']);
    expect(of('大学物理').every((s) => s.weeksMask == weeksToMask([for (var w = 4; w <= 15; w++) w])), isTrue);
    expect('${of('程序设计基础').single.weekday}|${of('程序设计基础').single.fromPeriod}-${of('程序设计基础').single.toPeriod}',
        '2|3-4');
    // 学术英语：周五 3–4 节，4-15 与 1-8 两行合并成 1–15 周。
    final english = of('学术英语').single;
    expect('${english.weekday}|${english.fromPeriod}-${english.toPeriod}|${english.locationText}',
        '5|3-4|外语楼203');
    expect(english.weeksMask, weeksToMask([for (var w = 1; w <= 15; w++) w]));
    // 心理健康：周日 9–10 节，4–15 周。
    final health = of('心理健康').single;
    expect('${health.weekday}|${health.fromPeriod}-${health.toPeriod}', '7|9-10');
    expect(health.weeksMask, weeksToMask([for (var w = 4; w <= 15; w++) w]));

    // 第 3 周（单周）：体育在；大学物理（4–15）不在。
    await showWeek(tester, 3);
    expect(find.text('体育（足球，男生）'), findsOneWidget);
    expect(find.text('线性代数'), findsNWidgets(2));
    expect(find.text('大学物理'), findsNothing);
    expect(find.text('学术英语'), findsOneWidget);
    expect(find.text('心理健康'), findsNothing); // 4–15 周，第 3 周还没开课
    expect(find.text('程序设计基础'), findsOneWidget);
  });

  testWidgets('开学日弹窗取消：不落库，旧课表与旧未排课原样保留', (tester) async {
    await seedOld(); // 无开学日、有旧课（截图导入那种旧数据形态）
    pickResult = icsFixture;
    await pumpPage(tester);
    expect(find.text('旧的课'), findsOneWidget);

    await pickFile(tester);
    await pumpUntil(tester, find.text('开学日期'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('开学日期'), findsOneWidget);

    await tester.tap(find.text('取消'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    final repo = ScheduleRepository(db);
    expect((await repo.all()).map((s) => s.title).toList(), ['旧的课']);
    expect((await repo.unscheduledCourses()).map((c) => c.title).toList(), ['旧的未排课']);
    expect((await repo.semesterInfo()).start, isNull);
    expect(find.text('旧的课'), findsOneWidget);
    expect(find.textContaining('这份课表没能导入'), findsNothing);
  });

  testWidgets('.xls / 不认识的扩展名 / 取不到扩展名：中文提示且不动库', (tester) async {
    await pumpPage(tester);

    pickResult = r'C:\Users\demo\Downloads\课表.xls';
    await pickFile(tester);
    await pumpUntil(tester, find.textContaining('不支持旧版 .xls'));
    expect(find.textContaining('不支持旧版 .xls'), findsOneWidget);
    expect(find.textContaining('Exception'), findsNothing);

    pickResult = r'C:\Users\demo\Downloads\课表.txt';
    await pickFile(tester);
    await pumpUntil(tester, find.textContaining('不支持 .txt 文件'));
    expect(find.textContaining('不支持 .txt 文件'), findsOneWidget);
    expect(find.textContaining('请选择 .pdf / .xlsx / .csv / .ics'), findsOneWidget);
    expect(find.textContaining('Exception'), findsNothing);

    // 华为文件管理器可能不给扩展名：原生按 MIME 兜底失败时缓存名落成 .bin。
    pickResult = r'C:\cache\timetable_import.bin';
    await pickFile(tester);
    await pumpUntil(tester, find.textContaining('取不到扩展名'));
    expect(find.textContaining('取不到扩展名'), findsOneWidget);
    expect(find.textContaining('Exception'), findsNothing);

    // 用户取消选文件：不报错、不改库、页面仍是空课表。
    pickResult = null;
    await pickFile(tester);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.textContaining('这份课表没能导入'), findsNothing);
    expect(find.text('还没有课表'), findsOneWidget);

    final repo = ScheduleRepository(db);
    expect(await repo.all(), isEmpty);
    expect((await repo.semesterInfo()).start, isNull);
  });

  testWidgets('坏文件与缺列：中文提示、不崩、不落库', (tester) async {
    final tmp = Directory.systemTemp.createTempSync('r9_import_test_');
    addTearDown(() {
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    final badXlsx = File('${tmp.path}/bad.xlsx')..writeAsBytesSync([1, 2, 3, 4, 5]);
    final gbkCsv = File('${tmp.path}/gbk.csv')
      ..writeAsBytesSync([0xBF, 0xCE, 0xB3, 0xCC, 0xD2, 0xBB, 0x2C, 0xD0, 0xC7, 0xC6, 0xDA]);
    final noNameCsv = File('${tmp.path}/noname.csv')
      ..writeAsStringSync('星期,节次,周次\n周一,1-2,1-16\n');

    await pumpPage(tester);

    pickResult = badXlsx.path;
    await pickFile(tester);
    await pumpUntil(tester, find.textContaining('打不开'));
    expect(find.textContaining('这个 .xlsx 文件打不开'), findsOneWidget);
    expect(find.textContaining('Exception'), findsNothing);

    pickResult = gbkCsv.path;
    await pickFile(tester);
    await pumpUntil(tester, find.textContaining('不是 UTF-8 编码'));
    expect(find.textContaining('不是 UTF-8 编码'), findsOneWidget);
    expect(find.textContaining('CSV UTF-8'), findsOneWidget);

    pickResult = noNameCsv.path;
    await pickFile(tester);
    await pumpUntil(tester, find.textContaining('缺「课名」列'));
    expect(find.textContaining('缺「课名」列'), findsOneWidget);
    expect(find.textContaining('课程名称 / 课程 / 课名 / 名称'), findsOneWidget);

    final repo = ScheduleRepository(db);
    expect(await repo.all(), isEmpty);
    expect(await repo.unscheduledCourses(), isEmpty);
    expect((await repo.semesterInfo()).start, isNull);
  });

  test('friendlyOtherImportError：FormatException 原样带出中文原因，不露异常类名', () {
    final fmt = friendlyOtherImportError(
      const FormatException('缺「课名」列（表头要有一列叫 课程名称 / 课程 / 课名 / 名称）。'),
    );
    expect(fmt, '这份课表没能导入：缺「课名」列（表头要有一列叫 课程名称 / 课程 / 课名 / 名称）。');
    expect(fmt, isNot(contains('Exception')));

    final noEnd = friendlyOtherImportError(const FormatException('表格里只有表头'));
    expect(noEnd, '这份课表没能导入：表格里只有表头。');

    final empty = friendlyOtherImportError(const FormatException(''));
    expect(empty, contains('这份课表里没读出课程'));

    final missing = friendlyOtherImportError(
      PlatformException(code: 'MissingPluginException'),
    );
    expect(missing, contains('不支持这个导入方式'));

    final pick = friendlyOtherImportError(
      PlatformException(code: 'pick_failed', message: '读取文件失败'),
    );
    expect(pick, contains('没能打开文件选择器'));

    final other = friendlyOtherImportError(Exception('java.io.IOException'));
    expect(other, contains('打不开或不是课表文件'));
    expect(other, isNot(contains('Exception')));
  });

  test('fileExtensionOf：按最后一个点取小写扩展名，没扩展名返回空串', () {
    expect(fileExtensionOf(r'C:\cache\timetable_import.xlsx'), 'xlsx');
    expect(fileExtensionOf('/cache/timetable_import.CSV'), 'csv');
    expect(fileExtensionOf('a/b/课表.v2.ics'), 'ics');
    expect(fileExtensionOf(r'C:\dir.with.dot\noext'), '');
    expect(fileExtensionOf('trailing.'), '');
    expect(fileExtensionOf(''), '');
  });
}
