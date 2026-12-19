import 'dart:convert';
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
import 'package:student_overview/features/timetable/timetable_page.dart';

/// PDF 导入的界面链路：从「导入课表」的文件入口选 PDF → 抽字 →
/// 开学日弹窗（PDF 预填）→ 校对页 → 落库。
/// 原生选文件和 PDFBox 用 mock 替代，验证 Dart 侧与界面不倒挂。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late Map<String, dynamic> fixture;
  const channel = MethodChannel('cn.pcxx.student_overview/pdf');

  setUpAll(() {
    fixture = jsonDecode(
      File('test/fixtures/pdf_tokens.json').readAsStringSync(),
    ) as Map<String, dynamic>;
  });

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'pickFile') return '/cache/timetable_import.pdf';
      if (call.method == 'pickPdf') return null;
      if (call.method == 'extractWords') return fixture;
      return null;
    });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    await db.close();
  });

  Future<void> pumpPage(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dbProvider.overrideWithValue(db)],
        child: const MaterialApp(home: TimetablePage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  // 导入过程中 `_busy` 为 true，进度条会一直动，不能 pumpAndSettle；
  // 这里按帧推进直到目标出现（最多 3 秒）。
  Future<void> pumpUntil(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (finder.evaluate().isNotEmpty) return;
    }
  }

  testWidgets('从 PDF 导入：开学日预填可改，保存后 11 门全入库',
      (tester) async {
    await pumpPage(tester);
    expect(find.byKey(const ValueKey('import-file-empty')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('import-file-empty')));
    await pumpUntil(tester, find.text('开学日期'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('开学日期'), findsOneWidget);
    final field = tester.widget<TextField>(
      find.byKey(const ValueKey('semester-start-field')),
    );
    expect(field.controller!.text, '2026-08-31');

    await tester.enterText(
      find.byKey(const ValueKey('semester-start-field')),
      '2026-09-01',
    );
    await tester.tap(find.byKey(const ValueKey('semester-start-confirm')));
    await pumpUntil(tester, find.text('确认 PDF 课表'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('确认 PDF 课表'), findsOneWidget);
    expect(find.textContaining('共 8 门有排课，3 门未排课'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('pdf-review-save')));
    await tester.pumpAndSettle();

    final repo = ScheduleRepository(db);
    final slots = await repo.all();
    final sem = await repo.semesterInfo();
    final uns = await repo.unscheduledCourses();
    expect(slots, isNotEmpty);
    expect(uns.map((c) => c.title).toList(),
        containsAll(['AI大模型及其应用', '军训', '英语综合能力认证']));
    expect(slots.any((s) => s.title == '高等代数A1'), isTrue);
    expect(sem.start, '2026-09-01');
    expect(sem.maxWeek, 19);
    expect(find.byKey(const ValueKey('week-picker')), findsOneWidget);
  });

  testWidgets('开学日弹窗取消：不落库，旧状态不变', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.byKey(const ValueKey('import-file-empty')));
    await pumpUntil(tester, find.text('开学日期'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('开学日期'), findsOneWidget);

    await tester.tap(find.text('取消'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    final repo = ScheduleRepository(db);
    expect(await repo.all(), isEmpty);
    expect((await repo.semesterInfo()).start, isNull);
    expect(await repo.unscheduledCourses(), isEmpty);
    expect(find.text('还没有课表'), findsOneWidget);
  });

  testWidgets('重新导入 PDF：旧课表被替换、未排课更新、学期字段更新', (tester) async {
    final repo = ScheduleRepository(db);
    final p = kDefaultPeriodTimes;
    await repo.replaceAllDetailed(
      slots: [
        TimetableSlotDraft(
          course: ParsedCourse(
            weekday: 1,
            startMin: p[0].startMin,
            endMin: p[1].endMin,
            title: '旧的课',
            location: '旧教室',
          ),
          weeksMask: 0,
          fromPeriod: 1,
          toPeriod: 2,
        ),
      ],
      unscheduled: const [
        UnscheduledCourseDraft(title: '旧的未排课', credits: '10.0'),
      ],
      semesterStart: '2026-01-01',
      maxWeek: 5,
    );
    await pumpPage(tester);

    // 旧学期只剩 5 周，今天早已不在学期内；AppBar 的「导入课表」入口仍然可用。
    await tester.tap(find.byKey(const ValueKey('import-action')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('import-file-item')));
    await pumpUntil(tester, find.text('开学日期'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const ValueKey('semester-start-confirm')));
    await pumpUntil(tester, find.text('确认 PDF 课表'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const ValueKey('pdf-review-save')));
    await tester.pumpAndSettle();

    final slots = await repo.all();
    final sem = await repo.semesterInfo();
    final uns = await repo.unscheduledCourses();
    expect(slots.map((s) => s.title), isNot(contains('旧的课')));
    expect(slots.any((s) => s.title == '高等代数A1'), isTrue);
    expect(uns.map((c) => c.title), isNot(contains('旧的未排课')));
    expect(
      uns.map((c) => c.title).toList(),
      containsAll(['AI大模型及其应用', '军训', '英语综合能力认证']),
    );
    expect(sem.start, '2026-08-31');
    expect(sem.maxWeek, 19);
  });
}
