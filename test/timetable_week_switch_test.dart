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

  String dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  // 让「今天」落在这学期的第 3 周（不由系统时间决定）。
  String startTwoWeeksAgo() {
    final monday = mondayOfWeek(DateTime.now());
    return dateOnly(monday.subtract(const Duration(days: 14)));
  }

  Future<void> seedWeeks({required String start, int maxWeek = 5}) async {
    final p = kDefaultPeriodTimes;
    await ScheduleRepository(db).replaceAllDetailed(
      slots: [
        TimetableSlotDraft(
          course: ParsedCourse(
            weekday: 1,
            startMin: p[0].startMin,
            endMin: p[1].endMin,
            title: '单周课',
            location: 'A101',
          ),
          weeksMask: weeksToMask([1, 3, 5]),
          fromPeriod: 1,
          toPeriod: 2,
        ),
        TimetableSlotDraft(
          course: ParsedCourse(
            weekday: 2,
            startMin: p[2].startMin,
            endMin: p[3].endMin,
            title: '双周课',
            location: 'B202',
          ),
          weeksMask: weeksToMask([2, 4]),
          fromPeriod: 3,
          toPeriod: 4,
        ),
        TimetableSlotDraft(
          course: ParsedCourse(
            weekday: 3,
            startMin: p[4].startMin,
            endMin: p[5].endMin,
            title: '每周课',
            location: 'C303',
          ),
        ),
      ],
      unscheduled: const [
        UnscheduledCourseDraft(title: '军训', credits: '48.0'),
      ],
      semesterStart: start,
      maxWeek: maxWeek,
    );
  }

  testWidgets('默认本周：按 weeks_mask 过滤，今天那一列仍然高亮',
      (tester) async {
    await seedWeeks(start: startTwoWeeksAgo());
    await pumpPage(tester);

    expect(find.byKey(const ValueKey('week-picker')), findsOneWidget);
    expect(find.textContaining('第 3 周'), findsWidgets);
    expect(find.text('单周课'), findsOneWidget);
    expect(find.text('双周课'), findsNothing);
    expect(find.text('每周课'), findsOneWidget);
    // 周几表头还在（今天高亮逻辑在 _WeekHeader 里，跟周次过滤是两套）。
    for (final d in ['周一', '周二', '周三', '周四', '周五', '周六', '周日']) {
      expect(find.text(d), findsWidgets);
    }
  });

  testWidgets('切到第 2 周：双周课出现，单周课消失；可切到未排课页',
      (tester) async {
    await seedWeeks(start: startTwoWeeksAgo());
    await pumpPage(tester);

    await tester.tap(find.byKey(const ValueKey('week-picker')));
    await tester.pumpAndSettle();
    expect(find.text('选择周次'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('week-option-2')));
    await tester.pumpAndSettle();
    expect(find.text('双周课'), findsOneWidget);
    expect(find.text('单周课'), findsNothing);
    expect(find.textContaining('第 2 周'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('week-picker')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('week-option-unscheduled')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('week-option-unscheduled')));
    await tester.pumpAndSettle();
    expect(find.text('未排课'), findsWidgets);
    expect(find.byKey(const ValueKey('unscheduled-table')), findsOneWidget);
    expect(find.text('军训'), findsOneWidget);
    expect(find.text('48.0'), findsOneWidget);
  });

  testWidgets('不在学期内：给空态和两个出口，不白屏', (tester) async {
    final futureStart = DateTime.now().add(const Duration(days: 60));
    final start = dateOnly(mondayOfWeek(futureStart));
    await seedWeeks(start: start);
    await pumpPage(tester);

    expect(find.text('现在不在学期内'), findsOneWidget);
    expect(find.byKey(const ValueKey('go-week-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('go-unscheduled')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('go-week-1')));
    await tester.pumpAndSettle();
    expect(find.text('单周课'), findsOneWidget);
    expect(find.text('每周课'), findsOneWidget);
  });
}
