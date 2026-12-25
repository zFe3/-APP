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
  DayAgendaEntry.course(DayAgendaCourse value)
      : course = value,
        todo = null,
        minute = value.startMin;

  const DayAgendaEntry.todo(Todo value, {this.minute})
      : todo = value,
        course = null;

  final DayAgendaCourse? course;
  final Todo? todo;

  bool get isCourse => course != null;
  bool get isTodo => todo != null;
  String get title => course?.title ?? todo!.title;

  /// 混排用分钟数：课程开始时间；待办仅在本视图要按时刻混排时给出。
  ///
  /// 今天视图：待办带时刻即给（与 R19 原行为一致）；非今天视图（明天）：
  /// 仅当 `due` 日期 == 目标日且带时刻才给；其余（无时刻、已逾期/今天到期、
  /// 明天以后到期、无截止）为 null，不参与分钟排序。
  final int? minute;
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
    required this.overdueTodoIds,
    required this.overdueTagTodoIds,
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

  /// 逾期区待办 id：今天视图 = `board.overdue`；明天视图 = `due < 明天`
  /// （已逾期 + 今天到期；口径 B2）。
  final Set<int> overdueTodoIds;

  /// 明天视图里需要加「已逾期」标签的待办 id：`due` 日期 == 今天；今天视图为空。
  final Set<int> overdueTagTodoIds;

  int get totalTodos => visibleTodos.length + remainingTodos;
  int get totalCourses => visibleCourses.length + remainingCourses;
  bool get hasTodos => totalTodos > 0;
  bool get hasCourses => totalCourses > 0;

  /// 该待办在本视图是否按「已逾期」着 danger 色（UI 不自行比日期）。
  bool isOverdue(Todo todo) => overdueTodoIds.contains(todo.id);

  /// 该待办在本视图是否要加「已逾期」标签（仅明天视图且 `due == 今天`）。
  bool showsOverdueTag(Todo todo) => overdueTagTodoIds.contains(todo.id);
}

/// 待办相对目标日 [day] 是否已逾期：未完成且 `due_at` 的本地日期早于 [day]。
///
/// 明天视图的 `overdueInTomorrow` 即 `todoOverdueAsOf(todo, 明天)`（`due ≤ 今天`）；
/// 今天视图的逾期即 `todoOverdueAsOf(todo, 今天)`（`due < 今天`）。
/// 已逾期判定一律走这里，UI 与 `todoGroupOf` 都不参与。
bool todoOverdueAsOf(Todo todo, DateTime day) {
  final due = todo.dueAt;
  if (todo.done || due == null) return false;
  return todoDateOnly(todoFromMs(due)).isBefore(todoDateOnly(day));
}

/// 明天视图下该待办是否要加「已逾期」标签：`due` 日期正好是目标日的前一天
/// （即「今天」）；`due < 今天` 的由 `todoDueText` 自带「已逾期 ·」前缀，不重复加。
bool todoOverdueTagAsOf(Todo todo, DateTime day) {
  final due = todo.dueAt;
  if (todo.done || due == null) return false;
  final previousDay = DateTime(day.year, day.month, day.day - 1);
  return todoDateOnly(todoFromMs(due)) == todoDateOnly(previousDay);
}

/// 把某天的课表和待办合成一份聚合数据（纯函数；不读 DB、不碰 Flutter）。
///
/// 口径（R19 补丁 B2；2026-12-25 规划方批准，A/B1 作废）：
/// - 课程：`enabled` 且 `weekday == day.weekday`；有开学日时按
///   `weekNumberFor(day, semesterStart)` + `weeksMaskContains` 过滤（mask==0
///   恒真；**不用 maxWeek 截断**）；无开学日只认 `weeksMask == 0`。
/// - 节次：`fromPeriod`/`toPeriod` 都非空优先；否则用 [periods]（缺省
///   [kDefaultPeriodTimes]）按分钟反推；`periods` 为空且没有节次时不显示。
/// - 今天待办 = `board.todayAndOverdue`（逾期 + 今天，保持既有顺序）；
///   明天待办 = 未完成 && 已开始（`start_at` 空或开始日期 ≤ 明天），
///   原序 = `[...board.overdue, ...board.today, ...board.tomorrow, ...board.later]`
///   按此顺序过滤；含已逾期、今天到期、明天到期、以后到期、无截止；
///   不含已完成、未来才开始（`start > 明天`）。
/// - 截断：待办、课程各自最多 3 条；两类各自截断后再混排。
/// - 混排（有课程）：逾期区在前（原序；今天视图 = `board.overdue`，明天视图 =
///   `due < 明天`：已逾期 + 今天到期）→ 带时刻区（今天视图 = 带时刻待办；明天视图
///   = `due == 明天 && todoDueHasTime` 的待办 + 课程）按分钟升序（同分钟课在前）
///   → 其余（无时刻 / 明天以后到期 / 无截止，保持原序）。
///   **没有课程时按原序输出**，与旧卡 `todayAndOverdue.take(3)` 逐项一致。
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
      : _tomorrowTodos(board, targetDay);
  final visibleTodos = allTodos
      .take(kDayAgendaTodoLimit)
      .toList(growable: false);
  final remainingTodos = allTodos.length - visibleTodos.length;

  final overdueTodoIds = isToday
      ? {for (final t in board.overdue) t.id}
      : {
          for (final t in allTodos)
            if (todoOverdueAsOf(t, targetDay)) t.id,
        };
  final overdueTagTodoIds = isToday
      ? const <int>{}
      : {
          for (final t in allTodos)
            if (todoOverdueTagAsOf(t, targetDay)) t.id,
        };

  // 只有「要按时刻混排」的待办才给分钟：今天视图与 R19 一致（带时刻即给）；
  // 非今天视图仅 due 日期 == 目标日且带时刻才给。
  int? minuteOfTodo(Todo todo) {
    final dueAt = todo.dueAt;
    if (!todoDueHasTime(dueAt)) return null;
    final due = todoFromMs(dueAt!);
    if (!isToday && todoDateOnly(due) != targetDay) return null;
    return due.hour * 60 + due.minute;
  }

  final List<DayAgendaEntry> entries;
  if (visibleCourses.isEmpty) {
    // 没有课程时保持旧卡顺序（逾期 → 今天），不触发按分钟重排。
    entries = [
      for (final todo in visibleTodos)
        DayAgendaEntry.todo(todo, minute: minuteOfTodo(todo)),
    ];
  } else {
    entries = _mixEntries(
      todos: visibleTodos,
      courses: visibleCourses,
      overdueIds: overdueTodoIds,
      minuteOfTodo: minuteOfTodo,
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
    overdueTodoIds: overdueTodoIds,
    overdueTagTodoIds: overdueTagTodoIds,
  );
}

/// 明天视图的待办集合（口径 B2）：未完成 && 已开始（`start_at` 空或 ≤ 明天）。
///
/// 原序 = `[...board.overdue, ...board.today, ...board.tomorrow, ...board.later]`
/// 按此顺序过滤（`board.overdue` 最前；组内保持 `groupTodos` 既有顺序）。
/// 含：已逾期、今天到期、明天到期、明天以后到期、无截止；
/// 不含：已完成、未来才开始（`start > 明天`）；`board.noDate` 不参与（R15 后恒空）。
List<Todo> _tomorrowTodos(TodoBoard board, DateTime tomorrow) => [
  for (final todo in [
    ...board.overdue,
    ...board.today,
    ...board.tomorrow,
    ...board.later,
  ])
    if (!todo.done && todoStarted(todo, tomorrow)) todo,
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
  required int? Function(Todo) minuteOfTodo,
}) {
  final overdue = <DayAgendaEntry>[];
  final timed = <DayAgendaEntry>[];
  final noTime = <DayAgendaEntry>[];

  for (final todo in todos) {
    final minute = minuteOfTodo(todo);
    final entry = DayAgendaEntry.todo(todo, minute: minute);
    if (overdueIds.contains(todo.id)) {
      overdue.add(entry);
    } else if (minute != null) {
      timed.add(entry);
    } else {
      noTime.add(entry);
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
