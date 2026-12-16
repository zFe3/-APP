import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/schedule_repository.dart';
import 'package:student_overview/domain/timetable/course_parser.dart';
import 'package:student_overview/domain/timetable/period_times.dart';
import 'package:student_overview/features/timetable/timetable_page.dart';

/// R5 W1：先导带时间的图（n05，08:45 起 9 节），再导不带时间的图（t1），
/// 旧作息不能留下来把 t1 的节次换算错。
void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  // n05 作息：08:45 起，9 节。
  const n05Periods = [
    PeriodTime(1, 8 * 60 + 45, 9 * 60 + 30),
    PeriodTime(2, 9 * 60 + 40, 10 * 60 + 25),
    PeriodTime(3, 10 * 60 + 40, 11 * 60 + 25),
    PeriodTime(4, 11 * 60 + 30, 12 * 60 + 15),
    PeriodTime(5, 14 * 60, 14 * 60 + 45),
    PeriodTime(6, 14 * 60 + 50, 15 * 60 + 35),
    PeriodTime(7, 15 * 60 + 45, 16 * 60 + 30),
    PeriodTime(8, 16 * 60 + 35, 17 * 60 + 20),
    PeriodTime(9, 19 * 60, 19 * 60 + 45),
  ];

  testWidgets('先导 n05 再导 t1：t1 按默认作息显示 1–4，不出现 1–3', (tester) async {
    final repo = ScheduleRepository(db);
    // 第一步：导入带时间的 n05，作息落库
    await repo.replaceAll(const [
      ParsedCourse(
        weekday: 1,
        startMin: 8 * 60 + 45,
        endMin: 10 * 60 + 25,
        title: '工科数学分析(一)',
        location: 'A1201',
      ),
    ], periods: n05Periods);
    expect((await repo.periodTimes()).length, 9);

    // 第二步：导入不带时间的 t1（importer 用默认 08:00 作息算分钟），
    // 旧作息必须被清掉，否则 8:00–11:40 会被 n05 作息反推成 1–3 节。
    const t1Product = ParsedCourse(
      weekday: 2,
      startMin: 8 * 60,
      endMin: 11 * 60 + 40,
      title: '产品思维与视觉艺术',
      location: '第二教学馆2-305',
    );
    await repo.replaceAll(const [t1Product], periods: const []);
    expect(await repo.periodTimes(), isEmpty,
        reason: '不带时间的图导入后，旧作息必须清掉');

    // 第三步：校对页用默认作息把分钟反推成节次 → 1–4
    await tester.pumpWidget(MaterialApp(
      home: ReviewPage(
        initial: const [t1Product],
        periods: kDefaultPeriodTimes,
      ),
    ));
    await tester.pumpAndSettle();

    final dropdowns = tester
        .widgetList<DropdownButton<int>>(find.byType(DropdownButton<int>))
        .toList();
    expect(dropdowns[1].value, 1, reason: '起始节应为第 1 节');
    expect(dropdowns[2].value, 4, reason: '结束节应为第 4 节，不是 3');

    final textFields = tester.widgetList<TextField>(find.byType(TextField)).toList();
    expect(textFields.first.controller!.text, '产品思维与视觉艺术');
  });
}
