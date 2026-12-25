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
  ///
  /// [weeksMask] 是这次导入统一采用的周次位图（默认 0 = 每周都上，保持旧行为）。
  /// 非 0 且能拆出周次时，每行的 `weekFrom`/`weekTo` 跟到位图的最小/最大周，
  /// 让「只排到某一周」的课从第 1 周起就不显示；0 时不传，沿用表的默认 1/18。
  Future<void> replaceAll(
    List<ParsedCourse> courses, {
    List<PeriodTime> periods = const [],
    int weeksMask = 0,
  }) async {
    await _db.transaction(() async {
      await _db.delete(_db.scheduleSlots).go();
      await _db.delete(_db.unscheduledCourses).go();
      final weeks = maskToWeeks(weeksMask);
      final weekFrom = weeks.isEmpty ? null : weeks.first;
      final weekTo = weeks.isEmpty ? null : weeks.last;
      for (final c in courses) {
        await _insert(
          c,
          weeksMask: weeksMask,
          weekFrom: weekFrom,
          weekTo: weekTo,
        );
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

  /// 手动加一门课。
  ///
  /// [weeksMask] 非 0 时把 `weekFrom`/`weekTo` 写到该位图的最小/最大周（与
  /// [replaceAll] / [editSlotScoped] 一致）：否则新增「仅第 W 周」的课会带默认
  /// `weekFrom=1`，与「除第 W 周外」的原行（`weekFrom=1`）撞 `{weekday, startMin,
  /// title, weekFrom}` 唯一键——例如删掉第 3 周的旧课后，再在当周补回同名同时间的课。
  Future<void> add(
    ParsedCourse c, {
    int? fromPeriod,
    int? toPeriod,
    int? weeksMask,
  }) {
    final weeks = weeksMask == null ? const <int>[] : maskToWeeks(weeksMask);
    return _insert(
      c,
      fromPeriod: fromPeriod,
      toPeriod: toPeriod,
      weeksMask: weeksMask,
      weekFrom: weeks.isEmpty ? null : weeks.first,
      weekTo: weeks.isEmpty ? null : weeks.last,
    );
  }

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

  /// 只改第 [week] 周：把「每周都上」的课拆成「除第 [week] 周外」的原行 +
  /// 只上第 [week] 周的新行，同一事务内完成。
  ///
  /// 周视图里改一门没有指定周次的课（`weeksMask == 0`）时走这里：
  /// - 原行保留 `1..maxWeek` 里除 [week] 外的所有周，只把 `weeksMask` /
  ///   `weekFrom` / `weekTo` 收紧到「除 [week] 外」，课名/时间/地点/节次号等
  ///   一律不动（同一门课其它周还是原来的样子）；
  /// - 新行是改后的 [course]，只上第 [week] 周（`weeksMask = weekBit(week)`、
  ///   `weekFrom = weekTo = week`）；[fromPeriod]/[toPeriod] 为 null 时直接存
  ///   NULL（与 [add] 一致），原行的节次号不受影响。
  ///
  /// [maxWeek] <= 1（整学期只有这一周）或去掉 [week] 后没有别的周时没有可拆的
  /// 原行：直接把原行改成只上第 [week] 周，不新建行。
  ///
  /// 原行不存在抛 [StateError]（交给调用方兜底）。撞唯一键 `{weekday, startMin,
  /// title, weekFrom}` 时异常照常抛出、事务整体回滚，不留脏数据。必须先改原行
  /// 再插新行：第 [week] 周常与 `weekFrom` 的起点重合，先把原行的 `weekFrom`
  /// 挪走，新行才能插进第 [week] 周而不误撞自己。
  ///
  /// 「除 [week] 外」以原行自己的 `weeksMask` 为基准：`weeksMask == 0` 时就是
  /// `maskExceptWeek(0, week, maxWeek: maxWeek)`（即 `1..maxWeek` 去掉第 [week]
  /// 周）；带具体周次的非 0 行只从它自己的集合里拆（正常 UI 只对 `weeksMask == 0`
  /// 的课走这里，非 0 行是防御性兜底，避免误调时把单周课扩成整学期）。
  Future<void> editSlotScoped(
    int id,
    ParsedCourse course, {
    int? fromPeriod,
    int? toPeriod,
    required int week,
    required int maxWeek,
  }) async {
    await _db.transaction(() async {
      final row = await (_db.select(_db.scheduleSlots)
            ..where((t) => t.id.equals(id)))
          .getSingleOrNull();
      if (row == null) throw StateError('课表记录不存在：id=$id');

      // 去掉第 week 周后剩下的周；0 表示没有别的周可留。
      final rest = maskExceptWeek(row.weeksMask, week, maxWeek: maxWeek);
      if (maxWeek <= 1 || rest == 0) {
        // 没有「其它周」可拆：原行直接改成只上第 week 周的新内容。
        await (_db.update(_db.scheduleSlots)
              ..where((t) => t.id.equals(id)))
            .write(
          ScheduleSlotsCompanion(
            weekday: Value(course.weekday),
            startMin: Value(course.startMin),
            endMin: Value(course.endMin),
            title: Value(course.title),
            activity: Value(course.isPe ? Activity.pe : Activity.lesson),
            locationText:
                Value(course.location.isEmpty ? null : course.location),
            fromPeriod:
                fromPeriod == null ? const Value.absent() : Value(fromPeriod),
            toPeriod: toPeriod == null ? const Value.absent() : Value(toPeriod),
            weeksMask: Value(weekBit(week)),
            weekFrom: Value(week),
            weekTo: Value(week),
          ),
        );
        return;
      }

      // 拆两行：先改原行，只动周次相关的三列，其它字段保持原样。
      final restWeeks = maskToWeeks(rest);
      await (_db.update(_db.scheduleSlots)
            ..where((t) => t.id.equals(id)))
          .write(
        ScheduleSlotsCompanion(
          weeksMask: Value(rest),
          weekFrom: Value(restWeeks.first),
          weekTo: Value(restWeeks.last),
        ),
      );
      // 再插第 week 周的新行：此时原行已让出 weekFrom，不会误撞自己的唯一键。
      await _insert(
        course,
        fromPeriod: fromPeriod,
        toPeriod: toPeriod,
        weeksMask: weekBit(week),
        weekFrom: week,
        weekTo: week,
      );
    });
  }

  /// 只删第 [week] 周：把「每周都上」的课改成「除第 [week] 周外」，不整门删。
  ///
  /// 周视图里删一门 `weeksMask == 0` 的课时走这里（例如只在第 3 周停一次课）：
  /// - 原行不存在：直接返回（幂等）；
  /// - 原行带具体周次（`weeksMask != 0`）：不做裁剪，直接整条删（防御性兜底，
  ///   带周次的课按整门删，UI 正常不会对它们调这里）；
  /// - [maxWeek] <= 1，或去掉 [week] 后不剩别的周（`maskExceptWeek` 返回 0）：
  ///   整条删，不建 `weeksMask == 0`（那会被当成「每周都上」）的空壳行；
  /// - 否则只改原行的 `weeksMask` / `weekFrom` / `weekTo`（取剩余周的最小/最大
  ///   周），其它字段不动。
  Future<void> removeSlotScoped(
    int id, {
    required int week,
    required int maxWeek,
  }) async {
    await _db.transaction(() async {
      final row = await (_db.select(_db.scheduleSlots)
            ..where((t) => t.id.equals(id)))
          .getSingleOrNull();
      if (row == null) return;

      // 带具体周次的课不走「只删当周」：防御性整条删。
      if (row.weeksMask != 0) {
        await (_db.delete(_db.scheduleSlots)..where((t) => t.id.equals(id)))
            .go();
        return;
      }

      final rest = maskExceptWeek(0, week, maxWeek: maxWeek);
      if (maxWeek <= 1 || rest == 0) {
        await (_db.delete(_db.scheduleSlots)..where((t) => t.id.equals(id)))
            .go();
        return;
      }
      final restWeeks = maskToWeeks(rest);
      await (_db.update(_db.scheduleSlots)
            ..where((t) => t.id.equals(id)))
          .write(
        ScheduleSlotsCompanion(
          weeksMask: Value(rest),
          weekFrom: Value(restWeeks.first),
          weekTo: Value(restWeeks.last),
        ),
      );
    });
  }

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
    int? weekFrom,
    int? weekTo,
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
              weekFrom:
                  weekFrom == null ? const Value.absent() : Value(weekFrom),
              weekTo: weekTo == null ? const Value.absent() : Value(weekTo),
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
