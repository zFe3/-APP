import '../../data/db/app_database.dart';
import '../../domain/todo.dart';

/// 待办页「本周进度」卡的计算结果。
class TodoWeekProgress {
  const TodoWeekProgress({required this.done, required this.total});

  static const TodoWeekProgress empty = TodoWeekProgress(done: 0, total: 0);

  /// 本周相关待办里已完成的数量。
  final int done;

  /// 本周相关待办总数。
  final int total;

  /// 进度条取值：没有本周待办时为 0，避免 0/0 产生 NaN。
  double get ratio => total == 0 ? 0 : done / total;

  /// 右上角文案：`1 / 3 已完成`；无数据时 `0 / 0 已完成`。
  String get label => '$done / $total 已完成';
}

/// 本周区间：`now` 所在周的**周一 00:00（含）至下周一 00:00（不含）**。
///
/// 待办的分组按本地日历日，本周进度也沿用本地日历周（周一为一周起点），
/// 不做时区/UTC 换算。
({DateTime start, DateTime end}) todoWeekRange(DateTime now) {
  final day = todoDateOnly(now);
  final monday = DateTime(day.year, day.month, day.day - (day.weekday - 1));
  return (
    start: monday,
    end: DateTime(monday.year, monday.month, monday.day + 7),
  );
}

/// 「本周相关待办」口径（纯函数，便于单测）：
///
/// 满足以下任一条件即计入本周：
/// 1. `dueAt` 落在本周 `[周一 00:00, 下周一 00:00)`——本周要交的（含已逾期未完成）；
/// 2. `createdAt` 落在本周——本周新记的（无截止/截止在更远的也算本周要处理）；
/// 3. 已完成且 `doneAt` 落在本周——本周划掉的（哪怕创建/截止在更早或更晚）。
///
/// 已完成计数 = 其中 `done == true` 的数量；总数 = 命中上述任一条件的待办数。
bool todoInWeek(Todo todo, DateTime now) {
  final range = todoWeekRange(now);
  bool inRange(int ms) {
    final at = todoFromMs(ms);
    return !at.isBefore(range.start) && at.isBefore(range.end);
  }

  final dueAt = todo.dueAt;
  if (dueAt != null && inRange(dueAt)) return true;
  if (inRange(todo.createdAt)) return true;
  final doneAt = todo.doneAt;
  if (todo.done && doneAt != null && inRange(doneAt)) return true;
  return false;
}

/// 本周进度：本周相关待办里已完成数 / 总数；无相关待办返回 `0 / 0`。
TodoWeekProgress todoWeekProgress(List<Todo> todos, DateTime now) {
  var total = 0;
  var done = 0;
  for (final todo in todos) {
    if (!todoInWeek(todo, now)) continue;
    total++;
    if (todo.done) done++;
  }
  if (total == 0) return TodoWeekProgress.empty;
  return TodoWeekProgress(done: done, total: total);
}
