import 'course_parser.dart';
import 'pdf_timetable_parser.dart';
import 'period_times.dart';
import 'timetable_entry.dart';
import 'week_mask.dart';

/// PDF 课表导入的落库计划：有排课的格子按节次展开，没排课的单独放。
class PdfImportPlan {
  const PdfImportPlan({
    required this.slots,
    required this.unscheduled,
    required this.semesterStart,
    required this.maxWeek,
  });

  final List<TimetableSlotDraft> slots;
  final List<UnscheduledCourseDraft> unscheduled;
  final String? semesterStart;
  final int? maxWeek;
}

PdfImportPlan planPdfImport(
  PdfTimetable table, {
  List<PeriodTime>? periods,
  String? semesterStart,
}) {
  final times = periods ?? kDefaultPeriodTimes;
  final slots = <TimetableSlotDraft>[];
  final unscheduled = <UnscheduledCourseDraft>[];
  final maxWeek = table.weeks.isEmpty
      ? null
      : table.weeks.reduce((a, b) => a > b ? a : b);

  for (final course in table.courses) {
    if (!course.scheduled) {
      unscheduled.add(
        UnscheduledCourseDraft(
          title: course.name,
          credits: course.credits,
        ),
      );
      continue;
    }
    for (final session in course.sessions) {
      final span = spanFor(
        session.day,
        session.startPeriod,
        session.endPeriod,
        times,
      );
      if (span == null) {
        // 正常情况下默认作息覆盖 1..12 节；遇到更奇怪的节次就跳过，
        // 不让整份 PDF 因为一节异常而全导不进来。
        continue;
      }
      final weeks = session.weeks.toList()..sort();
      slots.add(
        TimetableSlotDraft(
          course: ParsedCourse(
            weekday: session.day,
            startMin: span.startMin,
            endMin: span.endMin,
            title: course.name,
            location: session.room,
          ),
          weeksMask: weeksToMask(weeks),
          fromPeriod: session.startPeriod,
          toPeriod: session.endPeriod,
          weekFrom: weeks.isEmpty ? 1 : weeks.first,
          weekTo: weeks.isEmpty ? (maxWeek ?? 18) : weeks.last,
        ),
      );
    }
  }

  return PdfImportPlan(
    slots: slots,
    unscheduled: unscheduled,
    semesterStart: semesterStart ?? table.semesterStart,
    maxWeek: maxWeek,
  );
}
