import '../data/db/app_database.dart';
import 'todo.dart';
import 'timetable/period_times.dart';
import 'timetable/week_mask.dart';

/// 首页「今天 / 明天」聚合卡：每类各自最多显示 3 条。
const int kDayAgendaTodoLimit = 3;
const int kDayAgendaCourseLimit = 3;

/// 聚合卡里的一节课（由课表槽位按目标日过滤、排序后得到）。
class DayAgendaCourse {
  const DayAgendaCourse({
    required this.slotId,
    required this.weekday,
    required this.startMin,
    required this.endMin,
    required this.title,
    this.locationText,
    this.periodText,
  });

  final int slotId;
  final int weekday;
  final int startMin;
  final int endMin;
  final String title;

  /// 教室；空串/空白已归一成 null（UI 只在非空时显示）。
  final String? locationText;

  /// `第 A–B 节` / `第 A 节`；推不出节次时为 null（只显示时间）。
  final String? periodText;

  /// 课程行左侧的 `HH:mm`。
  String get clockText => formatTodoClock(startMin);
}

/// 混排列表里的一项：课程或待办。
class DayAgendaEntry {
  const DayAgendaEntry.course(DayAgendaCourse this.course) : todo = null;
  const DayAgendaEntry.todo(Todo this.todo) : course = null;

  final DayAgendaCourse? course;
  final Todo? todo;

  bool get isCourse => course != null;
  bool get isTodo => todo != null;
  String get title => course?.title ?? todo!.title;

  /// 混排用分钟数（课程开始时间 / 待办 due 的 HH:mm）；无时刻待办为 null。
  int? get minute {
    final c = course;
    if (c != null) return c.startMin;
    final t = todo!;
    if (!todoDueHasTime(t.dueAt)) return null;
    final due = todoFromMs(t.dueAt!);
    return due.hour * 60 + due.minute;
  }
}

/// 某一天（今天或明天）聚合卡的数据：已过滤/排序/混排/截断。
class DayAgenda {
  const DayAgenda({
    required this.day,
    required this.isToday,
    required this.entries,
    required this.visibleTodos,
    required this.remainingTodos,
    required this.visibleCourses,
    required this.remainingCourses,
  });

  /// 目标日（本地 0 点）。
  final DateTime day;
  final bool isToday;

  /// 实际展示的混排项（两类各自截断后合并）。
  final List<DayAgendaEntry> entries;

  /// 本类截断后实际展示的待办（保持 board 既有相对顺序）。
  final List<Todo> visibleTodos;
  final int remainingTodos;

  /// 本类截断后实际展示的课程（startMin → title → id）。
  final List<DayAgendaCourse> visibleCourses;
  final int remainingCourses;

  int get totalTodos => visibleTodos.length + remainingTodos;
  int get totalCourses => visibleCourses.length + remainingCourses;
  bool get hasTodos => totalTodos > 0;
  bool get hasCourses => totalCourses > 0;
}

/// 把某天的课表和待办合成一份聚合数据（纯函数；不读 DB、不碰 Flutter）。
///
/// 口径（R19 计划 + 2026-12-25 规划方确认的明天待办 A）：
/// - 课程：`enabled` 且 `weekday == day.weekday`；有开学日时按
///   `weekNumberFor(day, semesterStart)` + `weeksMaskContains` 过滤（mask==0
///   恒真；**不用 maxWeek 截断**）；无开学日只认 `weeksMask == 0`。
/// - 节次：`fromPeriod`/`toPeriod` 都非空优先；否则用 [periods]（缺省
///   [kDefaultPeriodTimes]）按分钟反推；`periods` 为空且没有节次时不显示。
/// - 今天待办 = `board.todayAndOverdue`（逾期 + 今天，保持既有顺序）；
///   明天待办 = 未完成且 `due` 日期 = 明天（R15 后 `board.tomorrow` 恒空；
///   规划方确认从 `board.today`/`board.tomorrow`/`board.later` 按既有分组
///   顺序取，不含逾期、不含今天到期、不含已完成）。
/// - 截断：待办、课程各自最多 3 条；两类各自截断后再混排。
/// - 混排：逾期在前（原序）→ 带时刻待办与课程按分钟升序（同分钟课在前）
///   → 无时刻/已开始长期待办最后（保持原序）。**没有课程时按原序输出**，
///   与旧卡 `todayAndOverdue.take(3)` 逐项一致。
DayAgenda buildDayAgenda({
  required DateTime day,
  required List<ScheduleSlot> slots,
  required TodoBoard board,
  DateTime? semesterStart,
  required bool isToday,
  List<PeriodTime>? periods,
}) {
  final targetDay = todoDateOnly(day);
  final periodList = periods ?? kDefaultPeriodTimes;
  final week = semesterStart == null
      ? null
      : weekNumberFor(targetDay, semesterStart);

  bool slotMatches(ScheduleSlot s) {
    if (!s.enabled || s.weekday != targetDay.weekday) return false;
    if (week == null) return s.weeksMask == 0;
    return weeksMaskContains(s.weeksMask, week);
  }

  final daySlots = slots.where(slotMatches).toList()
    ..sort((a, b) {
      final start = a.startMin.compareTo(b.startMin);
      if (start != 0) return start;
      final title = a.title.compareTo(b.title);
      if (title != 0) return title;
      return a.id.compareTo(b.id);
    });

  final allCourses = [for (final slot in daySlots) _courseOf(slot, periodList)];
  final visibleCourses = allCourses
      .take(kDayAgendaCourseLimit)
      .toList(growable: false);
  final remainingCourses = allCourses.length - visibleCourses.length;

  final allTodos = isToday
      ? board.todayAndOverdue
      : _tomorrowDueTodos(board, targetDay);
  final visibleTodos = allTodos
      .take(kDayAgendaTodoLimit)
      .toList(growable: false);
  final remainingTodos = allTodos.length - visibleTodos.length;

  final List<DayAgendaEntry> entries;
  if (visibleCourses.isEmpty) {
    // 没有课程时保持旧卡顺序（逾期 → 今天），不触发按分钟重排。
    entries = [for (final todo in visibleTodos) DayAgendaEntry.todo(todo)];
  } else {
    entries = _mixEntries(
      todos: visibleTodos,
      courses: visibleCourses,
      overdueIds: isToday ? {for (final t in board.overdue) t.id} : const {},
    );
  }

  return DayAgenda(
    day: targetDay,
    isToday: isToday,
    entries: entries,
    visibleTodos: visibleTodos,
    remainingTodos: remainingTodos,
    visibleCourses: visibleCourses,
    remainingCourses: remainingCourses,
  );
}

/// 明天视图的待办：未完成且 `due` 日期 = 明天。
///
/// R15 起 `groupTodos` 不再往 `board.tomorrow` 放任务（该组恒空）；
/// 规划方 2026-12-25 确认口径 A：从 `board.today` / `board.tomorrow` /
/// `board.later` 取（保持 groupTodos 的组内顺序，不含逾期/已完成）；
/// 今天到期与更晚到期的都不进明天视图。
List<Todo> _tomorrowDueTodos(TodoBoard board, DateTime tomorrow) => [
  for (final todo in [...board.today, ...board.tomorrow, ...board.later])
    if (!todo.done &&
        todo.dueAt != null &&
        todoDateOnly(todoFromMs(todo.dueAt!)) == tomorrow)
      todo,
];

DayAgendaCourse _courseOf(ScheduleSlot slot, List<PeriodTime> periods) {
  final rawLocation = slot.locationText?.trim();
  return DayAgendaCourse(
    slotId: slot.id,
    weekday: slot.weekday,
    startMin: slot.startMin,
    endMin: slot.endMin,
    title: slot.title,
    locationText: rawLocation == null || rawLocation.isEmpty
        ? null
        : rawLocation,
    periodText: _periodTextFor(slot, periods),
  );
}

String? _periodTextFor(ScheduleSlot slot, List<PeriodTime> periods) {
  final from = slot.fromPeriod;
  final to = slot.toPeriod;
  if (from != null && to != null) {
    final a = from <= to ? from : to;
    final b = from <= to ? to : from;
    return a == b ? '第 $a 节' : '第 $a–$b 节';
  }
  if (periods.isEmpty) return null;
  if (slot.startMin < 0 ||
      slot.startMin >= 1440 ||
      slot.endMin <= slot.startMin ||
      slot.endMin > 1440) {
    return null;
  }
  final a = periodOfStart(slot.startMin, periods);
  final b = periodOfEnd(slot.endMin, periods);
  final fromPeriod = a <= b ? a : b;
  final toPeriod = a <= b ? b : a;
  return fromPeriod == toPeriod
      ? '第 $fromPeriod 节'
      : '第 $fromPeriod–$toPeriod 节';
}

List<DayAgendaEntry> _mixEntries({
  required List<Todo> todos,
  required List<DayAgendaCourse> courses,
  required Set<int> overdueIds,
}) {
  final overdue = <DayAgendaEntry>[];
  final timed = <DayAgendaEntry>[];
  final noTime = <DayAgendaEntry>[];

  for (final todo in todos) {
    if (overdueIds.contains(todo.id)) {
      overdue.add(DayAgendaEntry.todo(todo));
    } else if (todoDueHasTime(todo.dueAt)) {
      timed.add(DayAgendaEntry.todo(todo));
    } else {
      noTime.add(DayAgendaEntry.todo(todo));
    }
  }
  timed.addAll(courses.map((c) => DayAgendaEntry.course(c)));

  // 按分钟升序；同分钟课在前；同类同分钟保持进入列表时的原序（稳定）。
  final indexed = timed.asMap().entries.toList()
    ..sort((a, b) {
      final byMinute = (a.value.minute ?? 0).compareTo(b.value.minute ?? 0);
      if (byMinute != 0) return byMinute;
      final byKind = (a.value.isCourse ? 0 : 1).compareTo(
        b.value.isCourse ? 0 : 1,
      );
      if (byKind != 0) return byKind;
      return a.key.compareTo(b.key);
    });

  return [...overdue, for (final entry in indexed) entry.value, ...noTime];
}
