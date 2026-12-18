import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/domain/timetable/pdf_import_plan.dart';
import 'package:student_overview/domain/timetable/pdf_timetable_parser.dart';
import 'package:student_overview/domain/timetable/period_times.dart';
import 'package:student_overview/domain/timetable/week_mask.dart';

void main() {
  late PdfTimetable table;

  setUpAll(() {
    final raw = jsonDecode(
      File('test/fixtures/pdf_tokens.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final tokens = (raw['tokens'] as List<dynamic>)
        .map((e) => PdfToken.fromMap(e as Map<dynamic, dynamic>))
        .toList();
    table = parsePdfTimetable(tokens, pageWidth: 1191, pageHeight: 842);
  });

  test('PDF 落库计划：8 门排课展开成节次，3 门未排课', () {
    final plan = planPdfImport(table);
    final scheduledSessions = table.courses
        .where((c) => c.scheduled)
        .fold<int>(0, (n, c) => n + c.sessions.length);

    expect(plan.slots, hasLength(scheduledSessions));
    expect(plan.unscheduled.map((c) => c.title).toList(), [
      'AI大模型及其应用',
      '军训',
      '英语综合能力认证',
    ]);
    expect(plan.unscheduled.every((c) => c.credits.isNotEmpty), isTrue);
    expect(plan.semesterStart, '2026-08-31');
    expect(plan.maxWeek, 19);
  });

  test('9~12 节的大课也能用默认作息落库（第 12 节补上了）', () {
    expect(kDefaultPeriodTimes, hasLength(12));
    expect(kDefaultPeriodTimes.last.index, 12);

    final plan = planPdfImport(table);
    final military = plan.slots.where((s) => s.course.title == '军事理论');
    expect(military, isNotEmpty);
    final session = military.firstWhere((s) => s.fromPeriod == 9);
    expect(session.toPeriod, 12);
    expect(session.course.weekday, 2);
    expect(
      session.course.startMin,
      kDefaultPeriodTimes[8].startMin,
    );
    expect(session.course.endMin, kDefaultPeriodTimes[11].endMin);
  });

  test('单双周转成 weeks_mask，0 表示每周', () {
    final plan = planPdfImport(table);
    final english = plan.slots
        .firstWhere((s) => s.course.title == '综合英语3（未来）');
    expect(english.weeksMask, weeksToMask([3, 5, 7, 9, 11, 13, 15, 17]));
    expect(weeksMaskContains(english.weeksMask, 3), isTrue);
    expect(weeksMaskContains(english.weeksMask, 4), isFalse);
    expect(english.weekFrom, 3);
    expect(english.weekTo, 17);

    final normal = plan.slots
        .firstWhere((s) => s.course.title == '高等代数A1');
    expect(weeksMaskContains(normal.weeksMask, 4), isTrue);
  });

  test('from/to 优先于分钟换算', () {
    final span = periodSpanForSlot(
      fromPeriod: 9,
      toPeriod: 12,
      // 分钟故意写成「第 1 节」的时间，from/to 在时必须仍显示 9–12。
      startMin: kDefaultPeriodTimes.first.startMin,
      endMin: kDefaultPeriodTimes.first.endMin,
      periods: kDefaultPeriodTimes,
    );
    expect(span.from, 9);
    expect(span.to, 12);

    final fallback = periodSpanForSlot(
      startMin: 8 * 60,
      endMin: 11 * 60 + 40,
      periods: kDefaultPeriodTimes,
    );
    expect(fallback.from, 1);
    expect(fallback.to, 4);
  });
}
