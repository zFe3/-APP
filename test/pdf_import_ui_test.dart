import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/domain/timetable/pdf_timetable_parser.dart';
import 'package:student_overview/features/timetable/pdf_review_page.dart';
import 'package:student_overview/features/timetable/semester_start_dialog.dart';
import 'package:student_overview/features/timetable/timetable_page.dart';

void main() {
  late PdfTimetable table;
  late Map<String, dynamic> fixture;

  setUpAll(() {
    fixture = jsonDecode(
      File('test/fixtures/pdf_tokens.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final tokens = (fixture['tokens'] as List<dynamic>)
        .map((e) => PdfToken.fromMap(e as Map<dynamic, dynamic>))
        .toList();
    table = parsePdfTimetable(tokens, pageWidth: 1191, pageHeight: 842);
  });

  testWidgets('开学日弹窗：预填 PDF 的开学日，改后返回改后的日期', (tester) async {
    String? result;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (ctx) => Scaffold(
          body: TextButton(
            key: const ValueKey('open-dialog'),
            onPressed: () async {
              result = await showSemesterStartDialog(ctx, initial: '2026-08-31');
            },
            child: const Text('打开'),
          ),
        ),
      ),
    ));

    await tester.tap(find.byKey(const ValueKey('open-dialog')));
    await tester.pumpAndSettle();
    expect(find.text('开学日期'), findsOneWidget);
    final field = tester.widget<TextField>(
      find.byKey(const ValueKey('semester-start-field')),
    );
    expect(field.controller!.text, '2026-08-31');

    await tester.enterText(
      find.byKey(const ValueKey('semester-start-field')),
      '8月31日',
    );
    await tester.tap(find.byKey(const ValueKey('semester-start-confirm')));
    await tester.pump();
    expect(find.text('日期格式不对，请写成 2026-08-31 这样。'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('semester-start-field')),
      '2026-09-01',
    );
    await tester.tap(find.byKey(const ValueKey('semester-start-confirm')));
    await tester.pumpAndSettle();
    expect(result, '2026-09-01');
  });

  testWidgets('PDF 校对页：列出 8 门有排课与 3 门未排课，保存返回 true',
      (tester) async {
    bool? result;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (ctx) => Scaffold(
          body: TextButton(
            key: const ValueKey('open-review'),
            onPressed: () async {
              result = await Navigator.of(ctx).push<bool>(
                MaterialPageRoute(
                  builder: (_) => PdfReviewPage(
                    table: table,
                    semesterStart: '2026-08-31',
                  ),
                ),
              );
            },
            child: const Text('打开'),
          ),
        ),
      ),
    ));

    await tester.tap(find.byKey(const ValueKey('open-review')));
    await tester.pumpAndSettle();
    expect(find.text('确认 PDF 课表'), findsOneWidget);
    expect(find.text('开学日期：2026-08-31（所在自然周算第 1 周）\n共 8 门有排课，3 门未排课。'),
        findsOneWidget);
    expect(find.text('高等代数A1'), findsOneWidget);
    expect(find.text('数学分析A1'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('pdf-unscheduled-table')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('AI大模型及其应用'), findsOneWidget);
    expect(find.text('军训'), findsOneWidget);
    expect(find.text('英语综合能力认证'), findsOneWidget);
    expect(find.byKey(const ValueKey('pdf-unscheduled-table')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('pdf-review-save')));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  test('PDF 异常文案：中文、带下一步，不露异常类名', () {
    final fmt = friendlyPdfError(
      const FormatException('没读出课程表格子'),
    );
    expect(fmt, contains('没读出课程表格子'));
    expect(fmt, contains('再试一次'));
    expect(fmt, isNot(contains('FormatException')));

    final missing = friendlyPdfError(
      PlatformException(code: 'MissingPluginException'),
    );
    expect(missing, contains('不支持 PDF 导入'));

    final other = friendlyPdfError(Exception('java.io.IOException'));
    expect(other, contains('教务课表'));
    expect(other, isNot(contains('Exception')));
  });
}
