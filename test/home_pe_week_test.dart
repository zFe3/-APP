import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/schedule_repository.dart';
import 'package:student_overview/domain/timetable/course_parser.dart';
import 'package:student_overview/domain/timetable/period_times.dart';
import 'package:student_overview/domain/timetable/timetable_entry.dart';
import 'package:student_overview/domain/timetable/week_mask.dart';
import 'package:student_overview/features/home/home_page.dart';

/// R8 W1：首页「今天有没有体育课」要按本周周次判断。
///
/// 体育课在 4–15 周：第 3 周首页不能说「按课表：室外」，第 4 周才说；
/// 截图导入的体育课（weeksMask=0）任何周都算；手点 chip 仍然最优先。
/// 日期全部相对「今天」推算，不依赖跑测试那天是第几周。
void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  /// 让「今天」落在第 [week] 周（1 = 本周是第 1 周）。
  String startForWeek(int week) {
    final monday = mondayOfWeek(DateTime.now());
    final start = monday.subtract(Duration(days: (week - 1) * 7));
    return dateToText(start);
  }

  Future<void> seedPe({
    required int peWeekFrom,
    required int peWeekTo,
    required int currentWeek,
    bool masked = true,
  }) async {
    final p = kDefaultPeriodTimes;
    final today = DateTime.now().weekday;
    await ScheduleRepository(db).replaceAllDetailed(
      slots: [
        TimetableSlotDraft(
          course: ParsedCourse(
            weekday: today,
            startMin: p[0].startMin,
            endMin: p[1].endMin,
            title: '体育一基础1',
            location: '体育中心田径场',
          ),
          weeksMask: masked ? weeksToMask([for (var w = peWeekFrom; w <= peWeekTo; w++) w]) : 0,
          fromPeriod: 1,
          toPeriod: 2,
        ),
      ],
      semesterStart: startForWeek(currentWeek),
      maxWeek: 19,
    );
  }

  Future<void> pumpHome(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dbProvider.overrideWithValue(db)],
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('本周（第 3 周）不在体育课的 4–15 周里 → 首页不显示「按课表」',
      (tester) async {
    await seedPe(peWeekFrom: 4, peWeekTo: 15, currentWeek: 3);
    await pumpHome(tester);

    expect(find.text('今天没体育课'), findsOneWidget);
    expect(find.textContaining('按课表'), findsNothing,
        reason: '体育课只在 4–15 周，第 3 周不该说今天有体育课');
  });

  testWidgets('本周（第 4 周）在体育课的 4–15 周里 → 首页显示「按课表：室外」',
      (tester) async {
    await seedPe(peWeekFrom: 4, peWeekTo: 15, currentWeek: 4);
    await pumpHome(tester);

    expect(find.textContaining('按课表'), findsOneWidget);
    expect(find.text('按课表：室外'), findsOneWidget);
  });

  testWidgets('第 15 周（体育课最后一周）仍然显示', (tester) async {
    await seedPe(peWeekFrom: 4, peWeekTo: 15, currentWeek: 15);
    await pumpHome(tester);
    expect(find.textContaining('按课表'), findsOneWidget);
  });

  testWidgets('第 16 周（体育课已结束）不显示', (tester) async {
    await seedPe(peWeekFrom: 4, peWeekTo: 15, currentWeek: 16);
    await pumpHome(tester);
    expect(find.textContaining('按课表'), findsNothing);
  });

  testWidgets('截图导入的体育课（weeksMask=0）任何周都显示', (tester) async {
    await seedPe(peWeekFrom: 4, peWeekTo: 15, currentWeek: 3, masked: false);
    await pumpHome(tester);

    expect(find.text('按课表：室外'), findsOneWidget,
        reason: '没有周次限制的旧课，任何一周都算今天有体育课');
  });

  testWidgets('手点 chip 仍然优先于课表：点「体育课 · 室内」后不再显示「按课表」',
      (tester) async {
    await seedPe(peWeekFrom: 4, peWeekTo: 15, currentWeek: 4);
    await pumpHome(tester);
    expect(find.text('按课表：室外'), findsOneWidget);

    await tester.tap(find.text('体育课 · 室内'));
    await tester.pumpAndSettle();

    expect(find.textContaining('按课表'), findsNothing);
    final chip = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, '体育课 · 室内'),
    );
    expect(chip.selected, isTrue);
  });

  test('todayPeProvider：本周有体育课 → 室外；手点覆盖优先；清掉覆盖回到课表',
      () async {
    await seedPe(peWeekFrom: 4, peWeekTo: 15, currentWeek: 4);
    final container = ProviderContainer(
      overrides: [dbProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);
    await container.read(scheduleSlotsProvider.future);
    await container.read(scheduleSemesterProvider.future);

    expect(container.read(todayPeProvider), PeVenue.outdoor);

    container.read(peTodayProvider.notifier).choose(PeVenue.indoor);
    expect(container.read(todayPeProvider), PeVenue.indoor);

    container.read(peTodayProvider.notifier).choose(null);
    expect(container.read(todayPeProvider), isNull);

    container.read(peTodayProvider.notifier).useAuto();
    expect(container.read(todayPeProvider), PeVenue.outdoor);
  });
}
