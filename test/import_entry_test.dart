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

/// R10：合并导入入口——一个「导入课表」，点开两项：截图（OCR）/ 文件。
///
/// 只验证入口与扩展名分派；数据、解析、落库断言仍在
/// pdf_import_flow_test / other_import_flow_test 等既有测试里，未改。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const pdfChannel = MethodChannel('cn.pcxx.student_overview/pdf');
  const imageChannel = MethodChannel('plugins.flutter.io/image_picker');
  const screenshotLabel = '从截图导入（OCR）';
  const fileLabel = '从文件导入（PDF / Excel / ICS）';

  late AppDatabase db;
  late Map<String, dynamic> pdfFixture;
  String? pickResult;
  late List<String> pdfCalls;
  late List<String> imageCalls;
  late List<Object?> extractPaths;

  setUpAll(() {
    pdfFixture = jsonDecode(
      File('test/fixtures/pdf_tokens.json').readAsStringSync(),
    ) as Map<String, dynamic>;
  });

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    pickResult = null;
    pdfCalls = [];
    imageCalls = [];
    extractPaths = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pdfChannel, (call) async {
      pdfCalls.add(call.method);
      if (call.method == 'pickFile') return pickResult;
      if (call.method == 'pickPdf') return '/cache/old_pick_pdf.pdf';
      if (call.method == 'extractWords') {
        final args = call.arguments;
        extractPaths.add(args is Map ? args['path'] : null);
        return pdfFixture;
      }
      return null;
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(imageChannel, (call) async {
      imageCalls.add(call.method);
      if (call.method == 'pickImage') return null;
      return null;
    });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pdfChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(imageChannel, null);
    await db.close();
  });

  Future<void> pumpPage(WidgetTester tester) async {
    // 高视口：校对页 5–6 门课不用滚动就能断言到。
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

  Future<void> pumpUntil(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (finder.evaluate().isNotEmpty) return;
    }
  }

  Future<void> pumpUntilCall(WidgetTester tester, bool Function() done) async {
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (done()) return;
    }
  }

  Future<void> openAppBarMenu(WidgetTester tester) async {
    expect(find.byKey(const ValueKey('import-action')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('import-action')));
    await tester.pumpAndSettle();
  }

  Future<void> pickFileFromAppBar(WidgetTester tester) async {
    await openAppBarMenu(tester);
    expect(find.byKey(const ValueKey('import-file-item')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('import-file-item')));
    await tester.pump();
  }

  Future<void> seedOld() async {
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
      unscheduled: const [],
      semesterStart: '2026-08-31',
      maxWeek: 19,
    );
  }

  testWidgets('一个入口两项：AppBar 只有「导入课表」；两条路都能从这里进；空课表页同样两项 + 手动加课',
      (tester) async {
    await pumpPage(tester);

    // AppBar：只有这一个导入入口；旧的 PDF / Excel / 截图悬浮按钮都不在了。
    expect(find.byKey(const ValueKey('import-action')), findsOneWidget);
    expect(find.byTooltip('导入课表'), findsOneWidget);
    expect(find.byKey(const ValueKey('import-pdf-action')), findsNothing);
    expect(find.byKey(const ValueKey('import-other-action')), findsNothing);
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.text('导入课表截图'), findsNothing);
    expect(find.text('PDF 导入'), findsNothing);
    expect(find.text('导入 Excel / ICS'), findsNothing);

    // 空课表页：同样两项 + 手动加课保留。
    expect(find.byKey(const ValueKey('import-screenshot-empty')), findsOneWidget);
    expect(find.byKey(const ValueKey('import-file-empty')), findsOneWidget);
    expect(find.text(screenshotLabel), findsOneWidget);
    expect(find.text(fileLabel), findsOneWidget);
    expect(find.text('或者手动加一门课'), findsOneWidget);
    expect(find.byKey(const ValueKey('import-pdf-empty')), findsNothing);
    expect(find.byKey(const ValueKey('import-other-empty')), findsNothing);

    // 点开底部菜单：正好两项。
    await openAppBarMenu(tester);
    expect(find.byKey(const ValueKey('import-screenshot-item')), findsOneWidget);
    expect(find.byKey(const ValueKey('import-file-item')), findsOneWidget);
    expect(find.byType(ListTile), findsNWidgets(2));
    expect(find.text(screenshotLabel), findsNWidgets(2)); // 空课表页 + 菜单各一
    expect(find.text(fileLabel), findsNWidgets(2));

    // 路径一：入口 →「从截图导入（OCR）」→ 调起相册，不碰文件选择器。
    await tester.tap(find.byKey(const ValueKey('import-screenshot-item')));
    await pumpUntilCall(tester, () => imageCalls.contains('pickImage'));
    expect(imageCalls.where((m) => m == 'pickImage'), isNotEmpty);
    expect(pdfCalls, isNot(contains('pickFile')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    // 路径二：同一个入口 →「从文件导入」→ 调起文件选择器，不再调相册。
    final imageCount = imageCalls.length;
    await pickFileFromAppBar(tester);
    await pumpUntilCall(tester, () => pdfCalls.contains('pickFile'));
    expect(pdfCalls.where((m) => m == 'pickFile'), isNotEmpty);
    expect(pdfCalls, isNot(contains('pickPdf')));
    expect(imageCalls.length, imageCount);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    // 空课表页的两个按钮也分别走同两条路。
    await tester.tap(find.byKey(const ValueKey('import-screenshot-empty')));
    await pumpUntilCall(tester, () => imageCalls.length > imageCount);
    expect(imageCalls.length, greaterThan(imageCount));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    final fileCount = pdfCalls.where((m) => m == 'pickFile').length;
    await tester.tap(find.byKey(const ValueKey('import-file-empty')));
    await pumpUntilCall(
      tester,
      () => pdfCalls.where((m) => m == 'pickFile').length > fileCount,
    );
    expect(pdfCalls.where((m) => m == 'pickFile').length, fileCount + 1);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    // 取消选择不报错、不落库，页面仍是空课表。
    expect(find.textContaining('Exception'), findsNothing);
    expect(find.text('还没有课表'), findsOneWidget);
    final repo = ScheduleRepository(db);
    expect(await repo.all(), isEmpty);
    expect((await repo.semesterInfo()).start, isNull);
  });

  testWidgets('文件按扩展名分派（大小写不敏感）：.PDF 走 PDF 且先弹开学日预填；.XLSX / .CSV / .ICS 走各自解析',
      (tester) async {
    final tmp = Directory.systemTemp.createTempSync('r10_entry_dispatch_');
    addTearDown(() {
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    String copyFixture(String src, String name) {
      final dst = File('${tmp.path}/$name');
      File(src).copySync(dst.path);
      return dst.path;
    }

    final pdfPath = '${tmp.path}/课表.PDF';
    // PDF 内容由 mock 的 extractWords 提供；这里只保证路径扩展名是大写 .PDF。
    File(pdfPath).writeAsBytesSync(const [0x25, 0x50, 0x44, 0x46]);
    final xlsxPath = copyFixture('test/fixtures/other_school.xlsx', '课表.XLSX');
    final csvPath = copyFixture('test/fixtures/other_school.csv', '课表.CSV');
    final icsPath = copyFixture('test/fixtures/other_school.ics', '课表.ICS');

    // 库里已有开学日：Excel/CSV/ICS 不弹窗；PDF 仍要弹（且用 PDF 日期预填）。
    await ScheduleRepository(db).saveSemester(start: '2026-08-31', maxWeek: 19);
    await pumpPage(tester);

    // .PDF（大写）→ PDF 流程：先弹开学日，预填 PDF 内的 2026-08-31。
    pickResult = pdfPath;
    await pickFileFromAppBar(tester);
    await pumpUntil(tester, find.text('开学日期'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('开学日期'), findsOneWidget);
    final field = tester.widget<TextField>(
      find.byKey(const ValueKey('semester-start-field')),
    );
    expect(field.controller!.text, '2026-08-31');
    expect(extractPaths, [pdfPath]);
    expect(pdfCalls, isNot(contains('pickPdf')));
    await tester.tap(find.text('取消'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    // .XLSX（大写）→ Excel 解析；已有开学日不弹窗，直接到校对页。
    pickResult = xlsxPath;
    await pickFileFromAppBar(tester);
    await pumpUntil(tester, find.text('确认导入的课表'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('确认导入的课表'), findsOneWidget);
    expect(find.textContaining('共 6 门有排课，0 门未排课'), findsOneWidget);
    expect(find.text('开学日期'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // .CSV（大写）→ CSV 解析。
    pickResult = csvPath;
    await pickFileFromAppBar(tester);
    await pumpUntil(tester, find.text('确认导入的课表'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('确认导入的课表'), findsOneWidget);
    expect(find.textContaining('共 6 门有排课，0 门未排课'), findsOneWidget);
    expect(find.text('学术英语'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // .ICS（大写）→ ICS 解析；已有开学日不弹窗。
    pickResult = icsPath;
    await pickFileFromAppBar(tester);
    await pumpUntil(tester, find.text('确认导入的课表'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('确认导入的课表'), findsOneWidget);
    expect(find.textContaining('共 5 门有排课，0 门未排课'), findsOneWidget);
    expect(find.text('高等数学A(上) 理工类'), findsOneWidget);
    expect(find.text('开学日期'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // 全程只到校对页/取消，没有落库。
    final repo = ScheduleRepository(db);
    expect(await repo.all(), isEmpty);
    expect((await repo.semesterInfo()).start, '2026-08-31');
    expect(pdfCalls.where((m) => m == 'pickPdf'), isEmpty);
  });

  testWidgets('.xls / 未知扩展名 / 取不到扩展名：中文提示、不崩、不动库', (tester) async {
    await seedOld();
    await pumpPage(tester);
    expect(find.text('旧的课'), findsOneWidget);

    Future<void> tryBadFile(String path, String expected) async {
      pickResult = path;
      await pickFileFromAppBar(tester);
      await pumpUntil(tester, find.textContaining(expected));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining(expected), findsOneWidget);
      expect(find.textContaining('Exception'), findsNothing);
      await tester.pumpAndSettle();
    }

    await tryBadFile(r'C:\Users\demo\Downloads\课表.XLS', '不支持旧版 .xls');
    await tryBadFile(r'C:\Users\demo\Downloads\课表.TXT', '不支持 .txt 文件');
    expect(find.textContaining('请选择 .pdf / .xlsx / .csv / .ics'), findsOneWidget);
    // 华为文件管理器可能不给扩展名：没有点，或原生按 MIME 兜底失败落成 .bin。
    await tryBadFile(r'C:\Users\demo\Downloads\课表', '取不到扩展名');
    await tryBadFile(r'C:\cache\timetable_import.bin', '取不到扩展名');

    // 取消选文件：清掉上次提示、不报错、旧课表原样保留。
    pickResult = null;
    await pickFileFromAppBar(tester);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.textContaining('不支持'), findsNothing);
    expect(find.textContaining('取不到扩展名'), findsNothing);
    expect(find.text('旧的课'), findsOneWidget);

    final repo = ScheduleRepository(db);
    expect((await repo.all()).map((s) => s.title).toList(), ['旧的课']);
    expect(await repo.unscheduledCourses(), isEmpty);
    expect((await repo.semesterInfo()).start, '2026-08-31');
  });
}
