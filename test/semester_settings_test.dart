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

/// R8 W3 / R28 2B：学期设置入口——改开学日/最大周、重新导入 PDF 的说明、
/// 取消不落库。入口在课表顶栏 pill（`semester-settings`），与弹窗标题同名，
/// 因此 `find.text('学期设置')` 命中 2 处（顶栏 pill + 弹窗标题）。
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

  Future<void> seed({required String start, int maxWeek = 19}) async {
    final p = kDefaultPeriodTimes;
    await ScheduleRepository(db).replaceAllDetailed(
      slots: [
        TimetableSlotDraft(
          course: ParsedCourse(
            weekday: DateTime.now().weekday,
            startMin: p[0].startMin,
            endMin: p[1].endMin,
            title: '高等代数A1',
            location: '综合教学楼1',
          ),
          fromPeriod: 1,
          toPeriod: 2,
        ),
      ],
      semesterStart: start,
      maxWeek: maxWeek,
    );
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

  Future<void> openSettings(WidgetTester tester) async {
    expect(
      find.byKey(const ValueKey('semester-settings-entry')),
      findsOneWidget,
      reason: '学期设置入口在课表顶栏',
    );
    await tester.tap(find.byKey(const ValueKey('semester-settings')));
    await tester.pumpAndSettle();
    expect(
      find.text('学期设置'),
      findsNWidgets(2),
      reason: '「学期设置」命中 2 处：顶栏 pill + 弹窗标题',
    );
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('学期设置'),
      ),
      findsOneWidget,
      reason: '弹窗标题「学期设置」',
    );
  }

  testWidgets('改开学日：第 16 周变第 15 周，库里的 semesterStart 跟着变',
      (tester) async {
    final start16 = startForWeek(16);
    final start15 = startForWeek(15);
    await seed(start: start16);
    await pumpPage(tester);
    expect(find.text('第 16 周 · 本周'), findsOneWidget);

    await openSettings(tester);
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('semester-settings-start')))
          .controller!
          .text,
      start16,
    );
    expect(
      tester
          .widget<TextField>(
              find.byKey(const ValueKey('semester-settings-max-week')))
          .controller!
          .text,
      '19',
    );

    await tester.enterText(
      find.byKey(const ValueKey('semester-settings-start')),
      start15,
    );
    await tester.tap(find.byKey(const ValueKey('semester-settings-save')));
    await tester.pumpAndSettle();

    final sem = await ScheduleRepository(db).semesterInfo();
    expect(sem.start, start15);
    expect(sem.maxWeek, 19);
    expect(find.text('第 15 周 · 本周'), findsOneWidget);
    expect(find.text('第 16 周 · 本周'), findsNothing);
  });

  testWidgets('改最大周：周次选择器只列到新的最大周，选完照常显示', (tester) async {
    await seed(start: startForWeek(16), maxWeek: 19);
    await pumpPage(tester);

    await openSettings(tester);
    await tester.enterText(
      find.byKey(const ValueKey('semester-settings-max-week')),
      '8',
    );
    await tester.tap(find.byKey(const ValueKey('semester-settings-save')));
    await tester.pumpAndSettle();

    final sem = await ScheduleRepository(db).semesterInfo();
    expect(sem.maxWeek, 8);
    expect(sem.start, startForWeek(16));
    // 当前第 16 周 > 最大周 8 → 不在学期内空态。
    expect(find.text('现在不在学期内'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('week-picker')));
    await tester.pumpAndSettle();
    final listView = tester.widget<ListView>(find.byType(ListView).last);
    expect(listView.childrenDelegate.estimatedChildCount, 9,
        reason: '最大周 8 → 第 1–8 周 + 未排课共 9 项');
    expect(find.byKey(const ValueKey('week-option-9')), findsNothing);

    // 列表只有 9 项，滚到底后第 8 周（倒数第二项）完整可见。
    await tester.drag(find.byType(ListView).last, const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('week-option-8')));
    await tester.pumpAndSettle();
    expect(find.text('第 8 周'), findsOneWidget);
    expect(find.text('高等代数A1'), findsOneWidget);
  });

  testWidgets('学期设置取消：不改库，页面还是原来的周', (tester) async {
    final start16 = startForWeek(16);
    await seed(start: start16);
    await pumpPage(tester);

    await openSettings(tester);
    await tester.enterText(
      find.byKey(const ValueKey('semester-settings-start')),
      startForWeek(15),
    );
    await tester.enterText(
      find.byKey(const ValueKey('semester-settings-max-week')),
      '8',
    );
    await tester.tap(find.byKey(const ValueKey('semester-settings-cancel')));
    await tester.pumpAndSettle();

    final sem = await ScheduleRepository(db).semesterInfo();
    expect(sem.start, start16);
    expect(sem.maxWeek, 19);
    expect(find.text('第 16 周 · 本周'), findsOneWidget);
  });

  testWidgets('中文输入法打出的全角日期也能保存（2026－09－07）', (tester) async {
    String toFullWidth(String s) => String.fromCharCodes(s.runes.map((r) {
          if (r >= 0x30 && r <= 0x39) return r - 0x30 + 0xFF10;
          if (r == 0x2D) return 0xFF0D;
          return r;
        }));

    final start16 = startForWeek(16);
    final start15 = startForWeek(15);
    await seed(start: start16);
    await pumpPage(tester);

    await openSettings(tester);
    await tester.enterText(
      find.byKey(const ValueKey('semester-settings-start')),
      toFullWidth(start15),
    );
    await tester.tap(find.byKey(const ValueKey('semester-settings-save')));
    await tester.pumpAndSettle();

    final sem = await ScheduleRepository(db).semesterInfo();
    expect(sem.start, start15, reason: '存进库的应是归一后的半角日期');
    expect(find.text('第 15 周 · 本周'), findsOneWidget);
  });

  testWidgets('学期设置写错：中文提示、不关弹窗、不落库；弹窗里有重新导入说明',
      (tester) async {
    final start16 = startForWeek(16);
    await seed(start: start16);
    await pumpPage(tester);

    await openSettings(tester);
    expect(
      find.textContaining('重新导入 PDF 会替换整份课表'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const ValueKey('semester-settings-start')),
      '2026-13-40',
    );
    await tester.enterText(
      find.byKey(const ValueKey('semester-settings-max-week')),
      '0',
    );
    await tester.tap(find.byKey(const ValueKey('semester-settings-save')));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('学期设置'),
      ),
      findsOneWidget,
      reason: '弹窗不该关掉',
    );
    expect(
      find.text('学期设置'),
      findsNWidgets(2),
      reason: '弹窗未关闭：顶栏 pill + 弹窗标题仍在',
    );
    expect(find.text('日期格式不对，请写成 2026-08-31 这样。'), findsOneWidget);
    expect(find.text('最大周要填 1–53 之间的整数。'), findsOneWidget);
    final sem = await ScheduleRepository(db).semesterInfo();
    expect(sem.start, start16);
    expect(sem.maxWeek, 19);
  });
}
