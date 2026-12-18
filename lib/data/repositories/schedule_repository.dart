import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/constants/enums.dart';
import '../../domain/timetable/course_parser.dart';
import '../../domain/timetable/period_times.dart';
import '../../domain/timetable/timetable_entry.dart';
import '../../domain/timetable/week_mask.dart';
import '../db/app_database.dart';

/// 课表落库。
///
/// 课表不是「一学期编辑一次」的数据，而是**导入一次、平时只读**：所以这里
/// 只做整表替换 + 单条增删，不做版本管理。同名同节次的旧行会被整表清掉，
/// 免得同一门课出现两份。
class ScheduleRepository {
  ScheduleRepository(this._db);

  final AppDatabase _db;

  Future<List<ScheduleSlot>> all() {
    final q = _db.select(_db.scheduleSlots)
      ..orderBy([
        (t) => OrderingTerm(expression: t.weekday),
        (t) => OrderingTerm(expression: t.startMin),
      ]);
    return q.get();
  }

  /// 用识别结果整表替换。
  ///
  /// [periods] 是这张图左侧写着的作息时间；传了就连同课程一起存，
  /// 课表格子左边按它显示。
  ///
  /// 传空表示这张图没写时间：**把旧作息一起清掉**，回到本机默认作息（08:00）。
  /// 之前保留旧作息会让「先导带时间的图、再导不带时间的图」时课程按旧作息
  /// 反推节次，显示错位（08:00 起的 4 节大课被算成 1–3 节）。
  Future<void> replaceAll(
    List<ParsedCourse> courses, {
    List<PeriodTime> periods = const [],
  }) async {
    await _db.transaction(() async {
      await _db.delete(_db.scheduleSlots).go();
      await _db.delete(_db.unscheduledCourses).go();
      for (final c in courses) {
        await _insert(c);
      }
      await _writePeriods(periods);
    });
  }

  /// PDF 导入整表替换：带周次位图、节次号与未排课课程。
  ///
  /// PDF 里没有作息时间，[periods] 固定写空，显示走本机默认作息。
  Future<void> replaceAllDetailed({
    required List<TimetableSlotDraft> slots,
    List<UnscheduledCourseDraft> unscheduled = const [],
    String? semesterStart,
    int? maxWeek,
  }) async {
    await _db.transaction(() async {
      await _db.delete(_db.scheduleSlots).go();
      await _db.delete(_db.unscheduledCourses).go();
      for (final d in slots) {
        await _insertDraft(d);
      }
      for (final u in unscheduled) {
        await _db.into(_db.unscheduledCourses).insert(
              UnscheduledCoursesCompanion.insert(
                title: u.title,
                credits: Value(u.credits),
              ),
            );
      }
      await _writePrefs(
        periods: const [],
        semesterStart: semesterStart,
        maxWeek: maxWeek,
      );
    });
  }

  /// 学期信息：开学日（yyyy-MM-dd，可空）与最大周数（可空）。
  Future<({String? start, int? maxWeek})> semesterInfo() async {
    final row = await (_db.select(_db.timetablePrefs)
          ..where((t) => t.id.equals(1)))
        .getSingleOrNull();
    if (row == null) return (start: null, maxWeek: null);
    return (start: row.semesterStart, maxWeek: row.maxWeek);
  }

  /// 未排课的课程（PDF 里没有周次格子的课程）。
  Future<List<UnscheduledCourse>> unscheduledCourses() {
    final q = _db.select(_db.unscheduledCourses)
      ..orderBy([(t) => OrderingTerm(expression: t.id)]);
    return q.get();
  }

  Future<void> saveSemester({String? start, int? maxWeek}) =>
      _writePrefs(semesterStart: start, maxWeek: maxWeek);

  /// 本机存的作息（导入时从截图左侧读到的）。
  Future<List<PeriodTime>> periodTimes() async {
    final row = await (_db.select(_db.timetablePrefs)
          ..where((t) => t.id.equals(1)))
        .getSingleOrNull();
    if (row == null) return const [];
    try {
      final decoded = jsonDecode(row.periodsJson);
      if (decoded is! List) return const [];
      final out = <PeriodTime>[];
      for (final e in decoded) {
        if (e is! Map) continue;
        final i = e['i'];
        final s = e['s'];
        final en = e['e'];
        if (i is int && s is int && en is int) out.add(PeriodTime(i, s, en));
      }
      out.sort((a, b) => a.index.compareTo(b.index));
      return out;
    } catch (_) {
      return const [];
    }
  }

  Future<void> savePeriodTimes(List<PeriodTime> periods) => _writePeriods(periods);

  Future<void> _writePeriods(List<PeriodTime> periods) =>
      _writePrefs(periods: periods);

  /// 写偏好表的一项或多项，没传的字段保持原值。
  Future<void> _writePrefs({
    List<PeriodTime>? periods,
    String? semesterStart,
    int? maxWeek,
    bool clearSemester = false,
  }) async {
    final row = await (_db.select(_db.timetablePrefs)
          ..where((t) => t.id.equals(1)))
        .getSingleOrNull();
    final json = periods == null
        ? (row?.periodsJson ?? '[]')
        : jsonEncode([
            for (final p in periods)
              {'i': p.index, 's': p.startMin, 'e': p.endMin},
          ]);
    final start = clearSemester
        ? null
        : (semesterStart ?? row?.semesterStart);
    final maxW = clearSemester ? null : (maxWeek ?? row?.maxWeek);
    await _db.into(_db.timetablePrefs).insertOnConflictUpdate(
          TimetablePrefsCompanion.insert(
            id: const Value(1),
            periodsJson: Value(json),
            semesterStart: Value(start),
            maxWeek: Value(maxW),
            updatedAt: DateTime.now(),
          ),
        );
  }

  Future<void> add(
    ParsedCourse c, {
    int? fromPeriod,
    int? toPeriod,
    int? weeksMask,
  }) =>
      _insert(c, fromPeriod: fromPeriod, toPeriod: toPeriod, weeksMask: weeksMask);

  /// 改一门课的周几/节次/课名/地点，以及周次。
  ///
  /// 体育课的身份由课名重新判定，所以改名成「体育…」会自动变成体育课，
  /// 改掉也会退回普通课。[weeksMask] 传 null 表示**不动原来的周次**
  /// （改 PDF 课的节次/课名时不能被默认值 0 覆盖）。
  Future<void> update(
    int id,
    ParsedCourse c, {
    int? fromPeriod,
    int? toPeriod,
    int? weeksMask,
  }) =>
      (_db.update(_db.scheduleSlots)..where((t) => t.id.equals(id))).write(
        ScheduleSlotsCompanion(
          weekday: Value(c.weekday),
          startMin: Value(c.startMin),
          endMin: Value(c.endMin),
          title: Value(c.title),
          activity: Value(c.isPe ? Activity.pe : Activity.lesson),
          locationText: Value(c.location.isEmpty ? null : c.location),
          fromPeriod: fromPeriod == null
              ? const Value.absent()
              : Value(fromPeriod),
          toPeriod:
              toPeriod == null ? const Value.absent() : Value(toPeriod),
          weeksMask:
              weeksMask == null ? const Value.absent() : Value(weeksMask),
        ),
      );

  Future<void> remove(int id) =>
      (_db.delete(_db.scheduleSlots)..where((t) => t.id.equals(id))).go();

  Future<void> clear() async {
    await _db.transaction(() async {
      await _db.delete(_db.scheduleSlots).go();
      await _db.delete(_db.unscheduledCourses).go();
    });
  }

  Future<int> _insert(
    ParsedCourse c, {
    int? fromPeriod,
    int? toPeriod,
    int? weeksMask,
  }) =>
      _db.into(_db.scheduleSlots).insert(
            ScheduleSlotsCompanion.insert(
              weekday: c.weekday,
              startMin: c.startMin,
              endMin: c.endMin,
              title: c.title,
              activity: Value(c.isPe ? Activity.pe : Activity.lesson),
              locationText: Value(c.location.isEmpty ? null : c.location),
              weeksMask: Value(weeksMask ?? 0),
              fromPeriod: Value(fromPeriod),
              toPeriod: Value(toPeriod),
            ),
          );

  Future<int> _insertDraft(TimetableSlotDraft d) =>
      _db.into(_db.scheduleSlots).insert(
            ScheduleSlotsCompanion.insert(
              weekday: d.course.weekday,
              startMin: d.course.startMin,
              endMin: d.course.endMin,
              title: d.course.title,
              activity: Value(
                d.course.isPe ? Activity.pe : Activity.lesson,
              ),
              locationText: Value(
                d.course.location.isEmpty ? null : d.course.location,
              ),
              weeksMask: Value(d.weeksMask),
              fromPeriod: Value(d.fromPeriod),
              toPeriod: Value(d.toPeriod),
              weekFrom: Value(d.weekFrom),
              weekTo: Value(d.weekTo),
            ),
          );
}

/// 今天有体育课吗？在哪上？
///
/// 有课表就按课表判断：一门「体育」课，地点里带操场/田径场就是室外，
/// 带馆/风雨就是室内；地点看不出来时按「多数学校体育课在室外」猜室外，
/// 但首页仍然可以一键改。
///
/// [week] 是今天落在第几周（开学日所在自然周为第 1 周）。传入时按每门课的
/// `weeksMask` 过滤——体育课只有 4–15 周有，第 3 周就不该说「今天有体育课」。
/// 传 null（截图导入没有开学日）时不猜周次：只认 `weeksMask == 0` 的课，
/// 也就是不按周次限制的旧数据。
PeVenue? peVenueFor(List<ScheduleSlot> slots, DateTime day, {int? week}) {
  final today = day.weekday;
  final pe = slots.where(
    (s) =>
        s.weekday == today &&
        s.enabled &&
        s.activity == Activity.pe &&
        (week == null
            ? s.weeksMask == 0
            : weeksMaskContains(s.weeksMask, week)),
  );
  if (pe.isEmpty) return null;
  final text = pe.map((s) => s.locationText ?? '').join(' ');
  if (text.isEmpty) return PeVenue.outdoor;

  const outdoor = ['操场', '田径', '球场', '运动场', '室外', '游泳池', '体育中心'];
  if (outdoor.any(text.contains)) return PeVenue.outdoor;
  const indoor = ['体育馆', '馆', '风雨', '室内', '健身'];
  if (indoor.any(text.contains)) return PeVenue.indoor;
  return PeVenue.outdoor;
}
