import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/domain/todo.dart';

/// R15 W2：待办起止点与新「今天」口径。
///
/// 今天 = 未完成 &&（start_at 为空 或 开始日期 ≤ 今天）；
/// 逾期最前、未来才开始进「以后」、无截止（已开始）一直在今天；
/// R15 补丁 B：start_at 为空（NULL）视为立即生效；旧数据不回填但进今天。
void main() {
  final now = DateTime(2026, 12, 21, 10); // 周一
  var nextId = 1;

  int at(int month, int day, [int hour = 0, int minute = 0]) =>
      todoMs(DateTime(2026, month, day, hour, minute));

  Todo todo({
    String title = '待办',
    int? startAt,
    int? dueAt,
    String? dueLabel,
    int priority = 1,
    bool done = false,
    int? createdAt,
  }) => Todo(
    id: nextId++,
    title: title,
    startAt: startAt,
    dueAt: dueAt,
    dueLabel: dueLabel,
    priority: priority,
    done: done,
    doneAt: done ? todoMs(now) : null,
    createdAt: createdAt ?? 1797700000000,
  );

  group('R15 今天口径与起止点', () {
    test('昨天开始仍在今天；明天才开始进以后；无截止一直在；完成消失；逾期最前', () {
      final startedYesterday = todo(
        title: '昨天开始的作业',
        startAt: at(12, 20),
        dueAt: at(12, 23, 8),
      );
      final startedTodayFutureDue = todo(
        title: '今天开始截止在后天',
        startAt: at(12, 21),
        dueAt: at(12, 23, 8),
      );
      final startsTomorrow = todo(
        title: '明天才开始',
        startAt: at(12, 22),
        dueAt: at(12, 22, 8),
      );
      final noDueStarted = todo(
        title: '无截止一直在',
        startAt: at(12, 20),
      );
      final done = todo(
        title: '完成的消失',
        startAt: at(12, 20),
        dueAt: at(12, 23),
        done: true,
      );
      final overdue = todo(
        title: '逾期最前',
        startAt: at(12, 19),
        dueAt: at(12, 20, 8),
        priority: 0,
      );
      final highToday = todo(
        title: '今天高优先级',
        startAt: at(12, 21),
        dueAt: at(12, 21, 20),
        priority: 2,
      );

      final board = groupTodos(
        [
          startedYesterday,
          startedTodayFutureDue,
          startsTomorrow,
          noDueStarted,
          done,
          overdue,
          highToday,
        ],
        now,
      );
      expect(board.overdue.map((t) => t.title), ['逾期最前']);
      expect(board.today.map((t) => t.title), [
        '今天高优先级',
        '昨天开始的作业',
        '今天开始截止在后天',
        '无截止一直在',
      ]);
      expect(board.later.map((t) => t.title), ['明天才开始']);
      expect(board.done.map((t) => t.title), ['完成的消失']);
      expect(
        board.todayAndOverdue.map((t) => t.title),
        ['逾期最前', '今天高优先级', '昨天开始的作业', '今天开始截止在后天', '无截止一直在'],
        reason: '逾期永远排今天前面，低优先级也不能被挤到后面',
      );
      expect(board.todayAndOverdue.any((t) => t.title == '明天才开始'), isFalse);
      expect(board.todayAndOverdue.any((t) => t.title == '完成的消失'), isFalse);
    });

    test('起止日边界：今天 23:59 已开始，明天 00:00 尚未开始；无截止已开始过几天仍在今天', () {
      final todayLate = todo(
        title: '今天最后一分钟开始',
        startAt: at(12, 21, 23, 59),
      );
      final tomorrowStart = todo(
        title: '明天零点开始',
        startAt: at(12, 22),
      );
      final noDue = todo(title: '无截止', startAt: at(12, 20));

      expect(todoGroupOf(todayLate, now), TodoGroup.today);
      expect(todoGroupOf(tomorrowStart, now), TodoGroup.later);
      expect(todoGroupOf(noDue, now), TodoGroup.today);
      expect(
        todoGroupOf(noDue, DateTime(2026, 12, 28, 10)),
        TodoGroup.today,
        reason: '无截止且已开始的任务一直在今天，不会掉进无日期',
      );
    });

    test('旧数据 start_at 为空视为立即生效：逾期仍最前，其余未完成进今天；已完成不进', () {
      expect(todoGroupOf(todo(dueAt: at(12, 20, 8)), now), TodoGroup.overdue);
      expect(todoGroupOf(todo(dueAt: at(12, 21, 8)), now), TodoGroup.today);
      expect(todoGroupOf(todo(dueAt: at(12, 22, 8)), now), TodoGroup.today);
      expect(todoGroupOf(todo(dueAt: at(12, 25, 8)), now), TodoGroup.today);
      expect(todoGroupOf(todo(), now), TodoGroup.today);
      expect(
        todoGroupOf(todo(dueAt: at(12, 20), done: true), now),
        TodoGroup.done,
      );
      final board = groupTodos([
        todo(title: '旧逾期', dueAt: at(12, 20, 8)),
        todo(title: '旧明天', dueAt: at(12, 22, 8)),
        todo(title: '旧无截止'),
      ], now);
      expect(board.tomorrow, isEmpty);
      expect(board.noDate, isEmpty);
      expect(board.overdue.map((t) => t.title), ['旧逾期']);
      expect(board.today.map((t) => t.title), ['旧明天', '旧无截止']);
    });

    test('通知待办数 = 首页今天卡同口径：含已开始未来截止与 NULL 旧数据，不含未来开始/完成', () {
      final todos = [
        todo(title: '逾期', startAt: at(12, 19), dueAt: at(12, 20, 8)),
        todo(title: '开始今天截止后天', startAt: at(12, 21), dueAt: at(12, 23, 8)),
        todo(title: '无截止已开始', startAt: at(12, 20)),
        todo(title: '明天才开始', startAt: at(12, 22), dueAt: at(12, 22, 8)),
        todo(title: '旧无日期'),
        todo(title: '已完成', startAt: at(12, 20), dueAt: at(12, 20), done: true),
      ];
      final board = groupTodos(todos, now);
      final counts = todoBriefCounts(todos, now);
      expect(counts.total, board.todayAndOverdue.length);
      expect(counts.overdue, board.overdue.length);
      expect(counts.total, 4);
      expect(counts.overdue, 1);

      // 明天 07:00 的总览：今天开始/无截止/NULL 旧无日期的仍在今天，明天才开始的那条也算「今天」。
      final tomorrow = DateTime(2026, 12, 22, 7);
      final tomorrowCounts = todoBriefCounts(todos, tomorrow);
      final tomorrowBoard = groupTodos(todos, tomorrow);
      expect(tomorrowCounts.total, tomorrowBoard.todayAndOverdue.length);
      expect(tomorrowCounts.total, 5);
      expect(tomorrowCounts.overdue, 1);
    });
  });
}
