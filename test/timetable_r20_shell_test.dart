import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/design_tokens.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/app/widgets/app_widgets.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/schedule_repository.dart';
import 'package:student_overview/domain/timetable/course_parser.dart';
import 'package:student_overview/domain/timetable/pdf_timetable_parser.dart';
import 'package:student_overview/domain/timetable/period_times.dart';
import 'package:student_overview/domain/timetable/timetable_entry.dart';
import 'package:student_overview/domain/timetable/week_mask.dart';
import 'package:student_overview/features/timetable/pdf_review_page.dart';
import 'package:student_overview/features/timetable/timetable_page.dart';

/// R20 W3：课表壳层统一（`timetable_page.dart` / `pdf_review_page.dart`）。
///
/// 只钉 W3 的壳层契约：空态入口、导入菜单 2 项、周次栏 4 个 Key 与文案、
/// 未排课视图（SectionHeader + AppCard 里的 Table）、校对页提示条 warning 语义、
/// PDF 校对页摘要（仍为单个 Text）与 Key。业务断言仍由既有测试负责。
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

  testWidgets('空课表：三个入口在 800×600 内可点、无 FAB；导入菜单恰好两个 ListTile', (tester) async {
    await pumpPage(tester);

    // 空态：EmptyState 标题 + 三个入口（Key 与文案原样），没有 FAB / ListTile。
    expect(find.text('还没有课表'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('import-screenshot-empty')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('import-file-empty')), findsOneWidget);
    expect(find.text('从截图导入（OCR）'), findsOneWidget);
    expect(find.text('从文件导入（PDF / Excel / ICS）'), findsOneWidget);
    expect(find.text('或者手动加一门课'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.byType(ListTile), findsNothing);
    // 800×600 首屏可点（不靠滚动）。
    expect(
      find.byKey(const ValueKey('import-screenshot-empty')).hitTestable(),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('import-file-empty')).hitTestable(),
      findsOneWidget,
    );
    expect(find.text('或者手动加一门课').hitTestable(), findsOneWidget);

    // D4 顶栏：2 pill（学期设置 / 导入课表）+ ⋯；不再有 IconButton / 顶栏清空。
    final appBar = find.byType(AppBar);
    expect(
      find.descendant(of: appBar, matching: find.byType(IconButton)),
      findsNothing,
    );
    for (final key in const [
      'semester-settings',
      'import-action',
      'timetable-more',
    ]) {
      expect(
        find.descendant(of: appBar, matching: find.byKey(ValueKey(key))),
        findsOneWidget,
        reason: key,
      );
    }
    expect(find.byTooltip('清空课表'), findsNothing, reason: '清空已收进 ⋯');

    // ⋯ 只放「清空课表」：点开菜单项 → 二次确认；取消不清库、空态仍在。
    await tester.tap(find.byKey(const ValueKey('timetable-more')));
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate((w) => w is PopupMenuItem),
      findsOneWidget,
      reason: '⋯ 菜单只放一项',
    );
    expect(
      find.byKey(const ValueKey('timetable-clear-menu-item')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('timetable-clear-menu-item')));
    await tester.pumpAndSettle();
    expect(find.text('清空课表？'), findsOneWidget, reason: '二次确认弹窗');
    await tester.tap(find.byKey(const ValueKey('timetable-clear-cancel')));
    await tester.pumpAndSettle();
    expect(find.text('还没有课表'), findsOneWidget);

    // 导入菜单：统一 AppBottomSheet 壳，恰好两个 ListTile（无标题/第三项）。
    await tester.tap(find.byKey(const ValueKey('import-action')));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNWidgets(2));
    expect(
      find.byKey(const ValueKey('import-screenshot-item')).hitTestable(),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('import-file-item')).hitTestable(),
      findsOneWidget,
    );
    expect(find.text('从截图导入（OCR）'), findsNWidgets(2));
    expect(find.text('从文件导入（PDF / Excel / ICS）'), findsNWidgets(2));

    // 点遮罩关闭菜单，不触发导入，空态还在。
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNothing);
    expect(find.text('还没有课表'), findsOneWidget);
  });

  testWidgets(
    '有课表：周次栏 4 个 Key 与「第 3 周 · 本周」保留；未排课视图是 SectionHeader + AppCard 里的 Table',
    (tester) async {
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
        unscheduled: const [
          UnscheduledCourseDraft(title: '军训', credits: '48.0'),
        ],
        semesterStart: startForWeek(3),
        maxWeek: 3,
      );
      await pumpPage(tester);

      // 周次栏四个控件、文案、网格都还在。
      for (final key in const [
        'week-prev',
        'week-picker',
        'week-next',
        'semester-settings',
      ]) {
        expect(find.byKey(ValueKey(key)), findsOneWidget, reason: key);
      }
      expect(find.text('第 3 周 · 本周'), findsOneWidget);
      expect(find.byKey(const ValueKey('cell-1-1')), findsOneWidget);
      expect(find.text('高等代数A1'), findsOneWidget);

      // 本周就是最大周：下一周进入「未排课」视图。
      await tester.tap(find.byKey(const ValueKey('week-next')));
      await tester.pumpAndSettle();

      expect(find.text('未排课（1）'), findsOneWidget);
      expect(find.widgetWithText(SectionHeader, '未排课'), findsOneWidget);
      expect(find.text('这些课程在教务 PDF 里没有排上课表时间。'), findsOneWidget);

      final table = find.byKey(const ValueKey('unscheduled-table'));
      expect(table, findsOneWidget);
      expect(tester.widget<Table>(table), isA<Table>());
      expect(
        find.ancestor(of: table, matching: find.byType(AppCard)),
        findsOneWidget,
        reason: '未排课表格统一放进 AppCard（Key 仍在 Table 上）',
      );
      expect(find.text('军训'), findsOneWidget);
      expect(find.text('48.0'), findsOneWidget);
    },
  );

  testWidgets('ReviewPage：下拉/输入框数量与顺序不变，提示条改用 warning 语义色', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ReviewPage(
          initial: const [
            ParsedCourse(
              weekday: 1,
              startMin: 8 * 60,
              endMin: 14 * 60 + 15,
              title: '无机化学C1',
              location: 'N104',
            ),
          ],
          periods: kDefaultPeriodTimes,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 顺序契约：3 个 DropdownButton<int>（周几/起始节/结束节）、2 个 TextField（课程/地点）。
    expect(find.byType(DropdownButton<int>), findsNWidgets(3));
    expect(find.byType(TextField), findsNWidgets(2));
    final fields = tester
        .widgetList<TextField>(find.byType(TextField))
        .toList();
    expect(fields[0].controller!.text, '无机化学C1');
    expect(fields[1].controller!.text, 'N104');

    // 并块提示仍由 reviewHints 生成在单个 Text 里；容器换成 warning 语义底 + R8。
    final hint = find.textContaining('可能把两门课并在一起了');
    expect(hint, findsOneWidget);
    final hintBox = tester.widget<Container>(
      find.ancestor(of: hint, matching: find.byType(Container)).first,
    );
    final decoration = hintBox.decoration as BoxDecoration?;
    expect(decoration?.color, AppSemanticColors.light.warningContainer);
    expect(decoration?.borderRadius, AppRadius.smAll);
  });

  testWidgets('PdfReviewPage：摘要仍是单个 Text，课程卡/未排课表 Key 与 SectionHeader 保留', (
    tester,
  ) async {
    PdfCourse scheduled(int note, String name, String credits) {
      return PdfCourse(note: note, name: name, credits: credits)
        ..sessions.add(
          PdfSession(day: 1, startPeriod: 1, endPeriod: 2, room: 'A101')
            ..weeks.addAll([1, 2, 3]),
        );
    }

    final table = PdfTimetable(
      weeks: const [1, 2, 3],
      courses: [
        scheduled(1, '高等代数A1', '4.0'),
        PdfCourse(note: 2, name: '军训', credits: '48.0'),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: PdfReviewPage(table: table, semesterStart: '2026-08-31'),
      ),
    );
    await tester.pumpAndSettle();

    const summary = '开学日期：2026-08-31（所在自然周算第 1 周）\n共 1 门有排课，1 门未排课。';
    final summaryFinder = find.text(summary);
    expect(summaryFinder, findsOneWidget, reason: '摘要必须仍是一个 Text（含换行）');
    expect(tester.widget<Text>(summaryFinder).data, summary);

    expect(find.byKey(const ValueKey('pdf-review-save')), findsOneWidget);
    final courseCard = find.byKey(const ValueKey('pdf-course-1'));
    expect(courseCard, findsOneWidget);
    expect(tester.widget<AppCard>(courseCard), isA<AppCard>());
    expect(find.text('高等代数A1'), findsOneWidget);

    // 未排课区：SectionHeader + AppCard 里的 Table，Key 仍在 Table 上。
    expect(find.widgetWithText(SectionHeader, '未排课'), findsOneWidget);
    expect(find.text('未排课'), findsOneWidget);
    final tableFinder = find.byKey(const ValueKey('pdf-unscheduled-table'));
    expect(tableFinder, findsOneWidget);
    expect(tester.widget<Table>(tableFinder), isA<Table>());
    expect(
      find.ancestor(of: tableFinder, matching: find.byType(AppCard)),
      findsOneWidget,
    );
    expect(find.text('课程'), findsOneWidget);
    expect(find.text('学分/学时'), findsOneWidget);
    expect(find.text('军训'), findsOneWidget);
    expect(find.text('48.0'), findsOneWidget);
    expect(find.text('没有未排课的课程'), findsNothing);

    // 没有未排课时保留原句。
    await tester.pumpWidget(
      MaterialApp(
        home: PdfReviewPage(
          table: PdfTimetable(
            weeks: const [1, 2, 3],
            courses: [scheduled(1, '高等代数A1', '4.0')],
          ),
          semesterStart: '2026-09-01',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('开学日期：2026-09-01（所在自然周算第 1 周）\n共 1 门有排课，0 门未排课。'),
      findsOneWidget,
    );
    expect(find.text('没有未排课的课程'), findsOneWidget);
    expect(find.byKey(const ValueKey('pdf-unscheduled-table')), findsNothing);
  });

  testWidgets('编辑面板与周次弹层走统一 AppBottomSheet 头部，保存仍在 800×600 首屏可点', (
    tester,
  ) async {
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
      semesterStart: startForWeek(3),
      maxWeek: 5,
    );
    await pumpPage(tester);

    // 改课面板：标题/删掉 走 AppBottomSheet 统一头部；字段数量与保存位置不变。
    await tester.tap(find.text('高等代数A1'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<AppBottomSheet>(find.byType(AppBottomSheet)).title,
      '改这节课',
    );
    expect(find.text('改这节课'), findsOneWidget);
    expect(find.text('删掉'), findsOneWidget);
    expect(find.byType(DropdownButton<int>), findsNWidgets(3));
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text('保存').hitTestable(), findsOneWidget);

    // 点遮罩关掉面板（不删课），再开周次弹层：唯一一个 ListView 在 AppBottomSheet 里。
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(find.byType(AppBottomSheet), findsNothing);
    expect(find.text('高等代数A1'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('week-picker')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<AppBottomSheet>(find.byType(AppBottomSheet)).title,
      '选择周次',
    );
    expect(find.text('选择周次'), findsOneWidget);
    expect(find.byType(ListView), findsOneWidget);
    expect(
      find.widgetWithText(ListTile, '第 3 周 · 本周'),
      findsOneWidget,
      reason: '周次列表仍是带 dense ListTile 的唯一 ListView',
    );
  });
}
