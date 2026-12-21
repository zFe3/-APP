import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/domain/daily_brief.dart';
import 'package:student_overview/domain/todo.dart';
import 'package:student_overview/domain/timetable/week_mask.dart';

void main() {
  final now = DateTime(2026, 12, 21, 10, 0); // 周一
  var nextId = 1;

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

  group('分组与排序', () {
    test('NULL 视为立即生效：昨天逾期，今天/明天/以后/无截止都进今天；未来开始进以后；已完成不进', () {
      final yesterday = todoMs(DateTime(2026, 12, 20, 23, 59));
      final todayStart = todoMs(DateTime(2026, 12, 21));
      final tomorrow = todoMs(DateTime(2026, 12, 22));
      final later = todoMs(DateTime(2026, 12, 23));

      expect(todoGroupOf(todo(dueAt: yesterday), now), TodoGroup.overdue);
      expect(todoGroupOf(todo(dueAt: todayStart), now), TodoGroup.today);
      expect(todoGroupOf(todo(dueAt: tomorrow), now), TodoGroup.today);
      expect(todoGroupOf(todo(dueAt: later), now), TodoGroup.today);
      expect(todoGroupOf(todo(), now), TodoGroup.today);
      expect(todoGroupOf(todo(startAt: tomorrow), now), TodoGroup.later);
      expect(
        todoGroupOf(todo(dueAt: yesterday, done: true), now),
        TodoGroup.done,
        reason: '已完成不再算逾期',
      );
    });

    test('同组优先级高→低；同优先级按截止时间，NULL 无截止按创建时间', () {
      final overdueLow = todo(
        title: '逾期低',
        dueAt: todoMs(DateTime(2026, 12, 19, 8)),
        priority: 0,
      );
      final overdueHigh = todo(
        title: '逾期高',
        dueAt: todoMs(DateTime(2026, 12, 20, 8)),
        priority: 2,
      );
      final todayLateHigh = todo(
        title: '今天晚高',
        dueAt: todoMs(DateTime(2026, 12, 21, 20)),
        priority: 2,
      );
      final todayEarlyHigh = todo(
        title: '今天早高',
        dueAt: todoMs(DateTime(2026, 12, 21, 8)),
        priority: 2,
      );
      final todayMid = todo(
        title: '今天中',
        dueAt: todoMs(DateTime(2026, 12, 21, 9)),
        priority: 1,
      );
      final noDueLate = todo(title: '无截止晚建', priority: 1, createdAt: 200);
      final noDueEarly = todo(title: '无截止早建', priority: 1, createdAt: 100);

      final board = groupTodos([
        overdueLow,
        overdueHigh,
        todayMid,
        todayLateHigh,
        todayEarlyHigh,
        noDueLate,
        noDueEarly,
      ], now);

      expect(board.overdue.map((t) => t.title), ['逾期高', '逾期低']);
      expect(board.today.map((t) => t.title), [
        '今天早高',
        '今天晚高',
        '今天中',
        '无截止早建',
        '无截止晚建',
      ]);
      expect(board.noDate, isEmpty);
      expect(board.todayAndOverdue.map((t) => t.title), [
        '逾期高',
        '逾期低',
        '今天早高',
        '今天晚高',
        '今天中',
        '无截止早建',
        '无截止晚建',
      ], reason: '首页口径逾期永远排在今天前面');
    });

    test('空输入得到空分组', () {
      final board = groupTodos(const [], now);
      expect(board.isEmpty, isTrue);
      expect(board.todayAndOverdue, isEmpty);
    });
  });

  group('截止文案', () {
    test('日期/时间/逾期文案', () {
      expect(
        todoDueText(todo(dueAt: todoMs(DateTime(2026, 12, 21))), now),
        '今天',
      );
      expect(
        todoDueText(todo(dueAt: todoMs(DateTime(2026, 12, 21, 8, 5))), now),
        '今天 08:05',
      );
      expect(
        todoDueText(todo(dueAt: todoMs(DateTime(2026, 12, 22))), now),
        '明天',
      );
      expect(
        todoDueText(todo(dueAt: todoMs(DateTime(2026, 12, 23))), now),
        '12月23日',
      );
      expect(
        todoDueText(todo(dueAt: todoMs(DateTime(2026, 12, 20, 8))), now),
        '已逾期 · 12月20日 08:00',
      );
      expect(todoDueText(todo(), now), '');
    });

    test('下节课前优先用 due_label；已完成的不标逾期', () {
      final next = todo(
        dueAt: todoMs(DateTime(2026, 12, 20, 8)),
        dueLabel: '下节课前 · 周二 08:00 综2-B401',
      );
      expect(todoDueText(next, now), '已逾期 · 下节课前 · 周二 08:00 综2-B401');

      final done = todo(dueAt: todoMs(DateTime(2026, 12, 20, 8)), done: true);
      expect(todoDueText(done, now), '12月20日 08:00');
    });

    test('跨年日期带年份', () {
      expect(
        todoDueText(todo(dueAt: todoMs(DateTime(2027, 1, 3))), now),
        '2027年1月3日',
      );
    });
  });

  group('每日总览待办口径', () {
    test('逾期 + 已开始未完成（含 NULL 旧数据）都计入，已完成不计', () {
      final todos = [
        todo(title: '逾期1', dueAt: todoMs(DateTime(2026, 12, 20))),
        todo(title: '逾期2', dueAt: todoMs(DateTime(2026, 12, 19))),
        todo(title: '今天1', dueAt: todoMs(DateTime(2026, 12, 21, 8))),
        todo(title: '明天1', dueAt: todoMs(DateTime(2026, 12, 22))),
        todo(title: '无日期'),
        todo(title: '已完成今天', dueAt: todoMs(DateTime(2026, 12, 21)), done: true),
      ];
      final counts = todoBriefCounts(todos, now);
      expect(counts.total, 5);
      expect(counts.overdue, 2);
    });

    test('DailyTodoBrief 文案：无待办不出现、有逾期括号、无逾期简洁', () {
      expect(const DailyTodoBrief(count: 0, overdue: 0).line, isNull);
      expect(const DailyTodoBrief(count: 2, overdue: 0).line, '待办 2 件');
      expect(const DailyTodoBrief(count: 2, overdue: 1).line, '待办 2 件（1 件逾期）');
      expect(
        const DailyTodoBrief(count: 1, overdue: 2).line,
        '待办 1 件（1 件逾期）',
        reason: '异常入参也不能写出比总数还多的逾期数',
      );
    });
  });

  group('下节课前', () {
    const math = TodoClassSlot(
      weekday: 1,
      startMin: 8 * 60,
      title: '高等代数A1',
      location: '综2-B401',
    );
    const mathWed = TodoClassSlot(
      weekday: 3,
      startMin: 10 * 60,
      title: '高等代数A1',
      location: '综2-B401',
    );
    const english = TodoClassSlot(
      weekday: 2,
      startMin: 8 * 60,
      title: '大学英语',
      location: '外语楼203',
    );
    final semesterStart = DateTime(2026, 8, 31); // 周一

    test('今天还有课：取今天最近一节，标签含周几/时间/教室', () {
      final result = nextClassForCourse(
        slots: const [math, mathWed, english],
        courseTitle: '高等代数A1',
        now: DateTime(2026, 12, 21, 7),
        semesterStart: semesterStart,
        maxWeek: 19,
      );
      expect(result, isNotNull);
      expect(result!.when, DateTime(2026, 12, 21, 8));
      expect(result.dueLabel, '下节课前 · 周一 08:00 综2-B401');
    });

    test('今天那节已开始：跳过，取下一次（明天/下周）', () {
      final nextToday = nextClassForCourse(
        slots: const [math, mathWed, english],
        courseTitle: '高等代数A1',
        now: DateTime(2026, 12, 21, 7, 30),
        semesterStart: semesterStart,
        maxWeek: 19,
      );
      expect(nextToday!.when, DateTime(2026, 12, 21, 8));

      final afterClass = nextClassForCourse(
        slots: const [math, mathWed, english],
        courseTitle: '高等代数A1',
        now: DateTime(2026, 12, 21, 8),
        semesterStart: semesterStart,
        maxWeek: 19,
      );
      expect(afterClass!.when, DateTime(2026, 12, 23, 10), reason: '周三那节');

      final noMoreThisWeek = nextClassForCourse(
        slots: const [math, english],
        courseTitle: '高等代数A1',
        now: DateTime(2026, 12, 21, 8),
        semesterStart: semesterStart,
        maxWeek: 19,
      );
      expect(noMoreThisWeek!.when, DateTime(2026, 12, 28, 8), reason: '下周一');
    });

    test('今天没课取明天：按所选课程过滤', () {
      final result = nextClassForCourse(
        slots: const [math, english],
        courseTitle: '大学英语',
        now: DateTime(2026, 12, 21, 10),
        semesterStart: semesterStart,
        maxWeek: 19,
      );
      expect(result!.when, DateTime(2026, 12, 22, 8));
      expect(result.courseTitle, '大学英语');
      expect(result.dueLabel, '下节课前 · 周二 08:00 外语楼203');
    });

    test('按 weeksMask 跳过不上周：第 15 周找只上第 16 周的课 → 第 16 周', () {
      final slot = TodoClassSlot(
        weekday: 1,
        startMin: 8 * 60,
        title: '形势与政策',
        weeksMask: weeksToMask([16]),
      );
      final result = nextClassForCourse(
        slots: [slot],
        courseTitle: '形势与政策',
        now: DateTime(2026, 12, 7, 7), // 第 15 周周一
        semesterStart: semesterStart,
        maxWeek: 19,
      );
      expect(result!.when, DateTime(2026, 12, 14, 8));
      expect(result.dueLabel, '下节课前 · 周一 08:00');
    });

    test('没有开学日：只认 weeksMask=0；有开学日但无未来课时返回 null', () {
      const masked = TodoClassSlot(
        weekday: 2,
        startMin: 8 * 60,
        title: '大学英语',
        weeksMask: 4,
      );
      expect(
        nextClassForCourse(
          slots: const [english],
          courseTitle: '大学英语',
          now: DateTime(2026, 12, 21, 10),
        )!.when,
        DateTime(2026, 12, 22, 8),
      );
      expect(
        nextClassForCourse(
          slots: const [masked],
          courseTitle: '大学英语',
          now: DateTime(2026, 12, 21, 10),
        ),
        isNull,
        reason: '没有开学日算不出版周，带周次限制的课不能猜',
      );
      expect(
        nextClassForCourse(
          slots: const [math],
          courseTitle: '高等代数A1',
          now: DateTime(2026, 12, 21, 9),
          semesterStart: semesterStart,
          maxWeek: 17, // 12-21 是第 17 周，已过最大周
        ),
        isNull,
      );
    });

    test('无课表/课程不存在/停用/已过最后一节 → null；空教室不拼空格', () {
      expect(
        nextClassForCourse(
          slots: const [],
          courseTitle: '高等代数A1',
          now: now,
          semesterStart: semesterStart,
        ),
        isNull,
      );
      expect(
        nextClassForCourse(
          slots: const [math],
          courseTitle: '不存在的课',
          now: now,
          semesterStart: semesterStart,
        ),
        isNull,
      );
      const disabled = TodoClassSlot(
        weekday: 1,
        startMin: 8 * 60,
        title: '高等代数A1',
        enabled: false,
      );
      expect(
        nextClassForCourse(
          slots: const [disabled],
          courseTitle: '高等代数A1',
          now: now,
          semesterStart: semesterStart,
        ),
        isNull,
      );
      const noRoom = TodoClassSlot(
        weekday: 1,
        startMin: 8 * 60,
        title: '高等代数A1',
      );
      final label = nextClassForCourse(
        slots: const [noRoom],
        courseTitle: '高等代数A1',
        now: DateTime(2026, 12, 21, 7),
        semesterStart: semesterStart,
        maxWeek: 19,
      )!.dueLabel;
      expect(label, '下节课前 · 周一 08:00');
      expect(label.endsWith(' '), isFalse);
    });

    test('课程选项：每个课名一项；无未来课时的保留但 available=false', () {
      final options = todoCourseOptions(
        slots: const [
          math,
          TodoClassSlot(
            weekday: 2,
            startMin: 9 * 60,
            title: '已结课课程',
            weeksMask: 1, // 当前第 17 周，已过
          ),
        ],
        now: DateTime(2026, 12, 21, 7),
        semesterStart: semesterStart,
        maxWeek: 19,
      );
      expect(options.map((o) => o.title), ['已结课课程', '高等代数A1']);
      expect(options.first.available, isFalse);
      expect(options.last.available, isTrue);
      expect(options.last.next!.when, DateTime(2026, 12, 21, 8));
    });
  });
}
