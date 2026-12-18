import 'course_parser.dart';

/// 落库用的一节课草稿：在 [ParsedCourse] 上补周次位图与节次号。
class TimetableSlotDraft {
  const TimetableSlotDraft({
    required this.course,
    this.weeksMask = 0,
    this.fromPeriod,
    this.toPeriod,
    this.weekFrom = 1,
    this.weekTo = 18,
  });

  final ParsedCourse course;

  /// 周次位图，0 表示每周。
  final int weeksMask;
  final int? fromPeriod;
  final int? toPeriod;
  final int weekFrom;
  final int weekTo;
}

/// 没有排课时间的课程（PDF 注释列里有、周次格子里没有）。
class UnscheduledCourseDraft {
  const UnscheduledCourseDraft({required this.title, this.credits = ''});

  final String title;
  final String credits;
}
