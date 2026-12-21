import '../data/db/app_database.dart';
import 'timetable/week_mask.dart';

/// 待办优先级。落库用 [value]：0 低 / 1 中 / 2 高；默认中。
enum TodoPriority {
  low(0, '低'),
  medium(1, '中'),
  high(2, '高');

  const TodoPriority(this.value, this.label);

  final int value;
  final String label;

  static TodoPriority fromValue(int value) => switch (value) {
    <= 0 => TodoPriority.low,
    1 => TodoPriority.medium,
    _ => TodoPriority.high,
  };
}

/// 待办列表的分组（空组不展示，由 UI 过滤）。
enum TodoGroup {
  overdue('逾期'),
  today('今天'),
  /// 兼容保留：NULL = 立即生效后，未完成任务不再按「明天」分组。
  tomorrow('明天'),
  later('以后'),
  /// 兼容保留：NULL = 立即生效后，无截止的未完成任务不再归「无日期」。
  noDate('无日期'),
  done('已完成');

  const TodoGroup(this.label);

  final String label;
}

/// 一次分组查询的结果；组内已按「优先级高→低，同优先级按截止/创建时间」排好。
class TodoBoard {
  const TodoBoard({
    required this.overdue,
    required this.today,
    required this.tomorrow,
    required this.later,
    required this.noDate,
    required this.done,
  });

  final List<Todo> overdue;
  final List<Todo> today;
  final List<Todo> tomorrow;
  final List<Todo> later;
  final List<Todo> noDate;
  final List<Todo> done;

  static const TodoBoard empty = TodoBoard(
    overdue: [],
    today: [],
    tomorrow: [],
    later: [],
    noDate: [],
    done: [],
  );

  /// 今天该做的未完成待办：逾期在前、今天在后。
  ///
  /// 「今天」= 未完成且已开始（`start_at` 为空或开始日期 ≤ 今天），
  /// 包含已开始但截止在未来的任务（下节课前/长期）；未来才开始的不在其中。
  /// 首页「今天」卡与每日总览通知都用这一份口径。
  List<Todo> get todayAndOverdue => [...overdue, ...today];

  List<Todo> get active => [
    ...overdue,
    ...today,
    ...tomorrow,
    ...later,
    ...noDate,
  ];

  bool get isEmpty =>
      overdue.isEmpty &&
      today.isEmpty &&
      tomorrow.isEmpty &&
      later.isEmpty &&
      noDate.isEmpty &&
      done.isEmpty;
}

/// 本地日期 0 点（待办只按本地日历日分组）。
DateTime todoDateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// 待办时间字段统一用 epoch 毫秒；[dueAt] 为空表示无截止（已开始则留在今天）。
int todoMs(DateTime d) => d.millisecondsSinceEpoch;

DateTime todoFromMs(int ms) => DateTime.fromMillisecondsSinceEpoch(ms);

/// 只选日期不选时间时，按当天 0 点存；0 点视为「没有具体时间」。
bool todoDueHasTime(int? dueAt) {
  if (dueAt == null) return false;
  final d = todoFromMs(dueAt);
  return d.hour != 0 || d.minute != 0 || d.second != 0 || d.millisecond != 0;
}

/// 待办是否已开始：`start_at` 为空（立即生效）或开始日期 ≤ [now] 的本地日期。
bool todoStarted(Todo todo, DateTime now) {
  final start = todo.startAt;
  if (start == null) return true;
  return !todoDateOnly(todoFromMs(start)).isAfter(todoDateOnly(now));
}

/// 一组待办相对 [now] 落在哪一组。
///
/// R15 补丁（用户选 B）口径：
/// - 逾期 = 未完成 && 截止非空且已过（无论起点，永远排最前）；
/// - 已开始 = `start_at` 为空（NULL = 立即生效，旧数据不回填）或开始日期 ≤ 今天，
///   都归「今天」，即使截止在未来或无截止；
/// - 未来才开始（`start_at` 非空且开始日期 > 今天）= 以后；
/// - 已完成 = 已完成。
///
/// 「明天」「无日期」两个分组为兼容旧 UI/枚举保留，新口径下不再产生任务。
TodoGroup todoGroupOf(Todo todo, DateTime now) {
  if (todo.done) return TodoGroup.done;
  final today = todoDateOnly(now);
  final due = todo.dueAt;
  if (due != null && todoDateOnly(todoFromMs(due)).isBefore(today)) {
    return TodoGroup.overdue;
  }

  final start = todo.startAt;
  if (start != null && todoDateOnly(todoFromMs(start)).isAfter(today)) {
    return TodoGroup.later;
  }
  return TodoGroup.today;
}

/// 同组排序：优先级高→低；同优先级按截止时间，其次创建时间，最后 id。
int compareTodosForGroup(Todo a, Todo b) {
  final priority = b.priority.compareTo(a.priority);
  if (priority != 0) return priority;
  final aDue = a.dueAt;
  final bDue = b.dueAt;
  if (aDue != null && bDue != null) {
    final due = aDue.compareTo(bDue);
    if (due != 0) return due;
  } else if (aDue != null) {
    return -1;
  } else if (bDue != null) {
    return 1;
  }
  final created = a.createdAt.compareTo(b.createdAt);
  if (created != 0) return created;
  return a.id.compareTo(b.id);
}

/// 把待办分到六组并排序。已完成单独一组，不再按日期归入逾期/今天。
TodoBoard groupTodos(List<Todo> todos, DateTime now) {
  final sections = <TodoGroup, List<Todo>>{
    for (final g in TodoGroup.values) g: <Todo>[],
  };
  for (final todo in todos) {
    sections[todoGroupOf(todo, now)]!.add(todo);
  }
  for (final list in sections.values) {
    list.sort(compareTodosForGroup);
  }
  return TodoBoard(
    overdue: sections[TodoGroup.overdue]!,
    today: sections[TodoGroup.today]!,
    tomorrow: sections[TodoGroup.tomorrow]!,
    later: sections[TodoGroup.later]!,
    noDate: sections[TodoGroup.noDate]!,
    done: sections[TodoGroup.done]!,
  );
}

/// 每日总览通知的待办口径：与首页「今天」卡同源——截至 [targetDay] 的
/// 逾期 + 当天（已开始且未完成），含已开始但截止在未来的任务。
({int total, int overdue}) todoBriefCounts(
  List<Todo> todos,
  DateTime targetDay,
) {
  final board = groupTodos(todos, targetDay);
  final overdue = board.overdue.length;
  final today = board.today.length;
  return (total: overdue + today, overdue: overdue);
}

String formatTodoClock(int minutes) {
  final h = (minutes ~/ 60).toString().padLeft(2, '0');
  final m = (minutes % 60).toString().padLeft(2, '0');
  return '$h:$m';
}

const _weekdayNames = ['一', '二', '三', '四', '五', '六', '日'];

/// `下节课前 · 周二 08:00 综2-B401`；没地点时不拼多余空格。
String todoNextClassLabel({required DateTime when, String? location}) {
  final clock =
      '${when.hour.toString().padLeft(2, '0')}:${when.minute.toString().padLeft(2, '0')}';
  final base = '下节课前 · 周${_weekdayNames[when.weekday - 1]} $clock';
  final room = location?.trim() ?? '';
  return room.isEmpty ? base : '$base $room';
}

/// 待办在列表/首页显示的一行截止文案。
///
/// 有 `dueLabel`（下节课前）时优先显示它；否则按 due_at 推导：
/// `今天` / `今天 08:00` / `明天` / `12月22日` / `12月22日 08:00`。
/// 未完成且已过本地 0 点的待办会加 `已逾期 · ` 前缀。
String todoDueText(Todo todo, DateTime now) {
  final due = todo.dueAt;
  if (due == null) return '';
  final when = todoFromMs(due);
  final label = todo.dueLabel?.trim() ?? '';
  final base = label.isNotEmpty
      ? label
      : _dueDateText(when, now, todoDueHasTime(due));
  final today = todoDateOnly(now);
  final overdue = !todo.done && todoDateOnly(when).isBefore(today);
  return overdue ? '已逾期 · $base' : base;
}

String _dueDateText(DateTime due, DateTime now, bool hasTime) {
  final today = todoDateOnly(now);
  final day = todoDateOnly(due);
  String dateText;
  if (day == today) {
    dateText = '今天';
  } else {
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    if (day == tomorrow) {
      dateText = '明天';
    } else if (day.year == today.year) {
      dateText = '${day.month}月${day.day}日';
    } else {
      dateText = '${day.year}年${day.month}月${day.day}日';
    }
  }
  if (!hasTime) return dateText;
  final clock =
      '${due.hour.toString().padLeft(2, '0')}:${due.minute.toString().padLeft(2, '0')}';
  return '$dateText $clock';
}

/// 算「下节课前」用的纯数据课表槽位（不依赖 Drift 行，方便单测）。
class TodoClassSlot {
  const TodoClassSlot({
    required this.weekday,
    required this.startMin,
    required this.title,
    this.location,
    this.weeksMask = 0,
    this.enabled = true,
  });

  final int weekday;
  final int startMin;
  final String title;
  final String? location;
  final int weeksMask;
  final bool enabled;
}

/// 把库里的课表行转成纯数据槽位；界面与测试都走这一处。
List<TodoClassSlot> todoClassSlotsFromRows(List<ScheduleSlot> rows) => [
  for (final row in rows)
    TodoClassSlot(
      weekday: row.weekday,
      startMin: row.startMin,
      title: row.title,
      location: row.locationText,
      weeksMask: row.weeksMask,
      enabled: row.enabled,
    ),
];

/// 某门课的下一次上课时间与写死的截止标签。
class TodoNextClass {
  const TodoNextClass({
    required this.courseTitle,
    required this.when,
    required this.dueLabel,
    required this.weekday,
    required this.startMin,
    this.location,
  });

  final String courseTitle;
  final DateTime when;
  final String dueLabel;
  final int weekday;
  final int startMin;
  final String? location;
}

class TodoCourseOption {
  const TodoCourseOption({required this.title, required this.next});

  final String title;
  final TodoNextClass? next;

  bool get available => next != null;
}

/// 按当前时间与课表，取 [courseTitle] 的下一次上课。
///
/// 口径：
/// - 只认 `enabled` 且课名完全相同的槽位；
/// - 有开学日：按自然周算周次（开学日所在周 = 第 1 周），用 `weeksMask` 跳过
///   不上周，并受 `maxWeek`（空则 18）限制；找本周/之后最早的一节；
/// - 没开学日：无法知道今天第几周，只认 `weeksMask == 0`（旧截图导入语义）
///   的槽位，从今天起往后找 53 周内最早的一节；
/// - 已经开始/恰好开始的课不算「下一节」；找不到返回 null。
TodoNextClass? nextClassForCourse({
  required List<TodoClassSlot> slots,
  required String courseTitle,
  required DateTime now,
  DateTime? semesterStart,
  int? maxWeek,
}) {
  final wanted = courseTitle.trim();
  final matches = slots
      .where((s) => s.enabled && s.title.trim() == wanted)
      .toList(growable: false);
  if (matches.isEmpty) return null;

  TodoClassSlot? bestSlot;
  DateTime? bestWhen;
  bool isBetter(DateTime when) {
    if (!when.isAfter(now)) return false;
    final best = bestWhen;
    if (best == null) return true;
    final cmp = when.compareTo(best);
    if (cmp != 0) return cmp < 0;
    return false;
  }

  if (semesterStart != null) {
    final firstMonday = firstMondayOf(semesterStart);
    final currentWeek = weekNumberFor(now, semesterStart);
    final cap = maxWeek ?? 18;
    final startWeek = currentWeek < 1 ? 1 : currentWeek;
    for (var week = startWeek; week <= cap; week++) {
      final monday = DateTime(
        firstMonday.year,
        firstMonday.month,
        firstMonday.day + (week - 1) * 7,
      );
      for (final slot in matches) {
        if (!weeksMaskContains(slot.weeksMask, week)) continue;
        final when = DateTime(
          monday.year,
          monday.month,
          monday.day + slot.weekday - 1,
          slot.startMin ~/ 60,
          slot.startMin % 60,
        );
        if (isBetter(when)) {
          bestSlot = slot;
          bestWhen = when;
        }
      }
      if (bestWhen != null) break;
    }
  } else {
    final today = todoDateOnly(now);
    const maxDays = 7 * 53;
    for (var offset = 0; offset < maxDays; offset++) {
      final day = DateTime(today.year, today.month, today.day + offset);
      for (final slot in matches) {
        if (slot.weeksMask != 0) continue;
        if (slot.weekday != day.weekday) continue;
        final when = DateTime(
          day.year,
          day.month,
          day.day,
          slot.startMin ~/ 60,
          slot.startMin % 60,
        );
        if (isBetter(when)) {
          bestSlot = slot;
          bestWhen = when;
        }
      }
      if (bestWhen != null) break;
    }
  }

  if (bestSlot == null || bestWhen == null) return null;
  return TodoNextClass(
    courseTitle: wanted,
    when: bestWhen,
    dueLabel: todoNextClassLabel(when: bestWhen, location: bestSlot.location),
    weekday: bestSlot.weekday,
    startMin: bestSlot.startMin,
    location: bestSlot.location,
  );
}

/// 课表里所有可选的课程及各自的下一次上课。无未来课时的课程也保留，
/// 由 UI 置灰并提示。
List<TodoCourseOption> todoCourseOptions({
  required List<TodoClassSlot> slots,
  required DateTime now,
  DateTime? semesterStart,
  int? maxWeek,
}) {
  final titles =
      slots
          .where((s) => s.enabled && s.title.trim().isNotEmpty)
          .map((s) => s.title.trim())
          .toSet()
          .toList()
        ..sort();
  return [
    for (final title in titles)
      TodoCourseOption(
        title: title,
        next: nextClassForCourse(
          slots: slots,
          courseTitle: title,
          now: now,
          semesterStart: semesterStart,
          maxWeek: maxWeek,
        ),
      ),
  ];
}
