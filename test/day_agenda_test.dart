import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/domain/day_agenda.dart';
import 'package:student_overview/domain/timetable/period_times.dart';
import 'package:student_overview/domain/timetable/week_mask.dart';
import 'package:student_overview/domain/todo.dart';

/// R19 聚合数据纯函数：课程过滤/节次/混排/截断 + 今天/明天待办口径。
void main() {
  final now = DateTime(2026, 12, 21, 10); // 周一
  final today = DateTime(2026, 12, 21);
  final tomorrow = DateTime(2026, 12, 22);

  var slotId = 1;
  var todoId = 1;

  ScheduleSlot slot({
    int? id,
    required int weekday,
    required int startMin,
    required int endMin,
    required String title,
    String? location,
    int weeksMask = 0,
    int? fromPeriod,
    int? toPeriod,
    bool enabled = true,
  }) => ScheduleSlot(
    id: id ?? slotId++,
    weekday: weekday,
    startMin: startMin,
    endMin: endMin,
    title: title,
    activity: Activity.lesson,
    locationText: location,
    weekFrom: 1,
    weekTo: 18,
    weeksMask: weeksMask,
    fromPeriod: fromPeriod,
    toPeriod: toPeriod,
    enabled: enabled,
  );

  Todo todo({
    String title = '待办',
    int? startAt,
    int? dueAt,
    String? dueLabel,
    int priority = 1,
    bool done = false,
    int? createdAt,
  }) => Todo(
    id: todoId++,
    title: title,
    startAt: startAt,
    dueAt: dueAt,
    dueLabel: dueLabel,
    priority: priority,
    done: done,
    doneAt: done ? todoMs(now) : null,
    createdAt: createdAt ?? 1797700000000,
  );

  DayAgenda build({
    required DateTime day,
    List<ScheduleSlot> slots = const [],
    TodoBoard? board,
    DateTime? semesterStart,
    bool isToday = true,
    List<PeriodTime>? periods = kDefaultPeriodTimes,
  }) => buildDayAgenda(
    day: day,
    slots: slots,
    board: board ?? TodoBoard.empty,
    semesterStart: semesterStart,
    isToday: isToday,
    periods: periods,
  );

  List<String> entryKeys(DayAgenda agenda) => [
    for (final e in agenda.entries)
      e.isCourse ? 'course:${e.course!.title}' : 'todo:${e.todo!.title}',
  ];

  group('课程过滤与排序', () {
    test('只取当日 enabled 且本周要上的课；startMin→title→id 排序；教室/节次/时间正确', () {
      final slots = [
        slot(
          id: 11,
          weekday: 1,
          startMin: 8 * 60,
          endMin: 8 * 60 + 45,
          title: '高数',
          location: '教101',
          fromPeriod: 1,
          toPeriod: 2,
        ),
        slot(
          id: 12,
          weekday: 1,
          startMin: 8 * 60,
          endMin: 8 * 60 + 45,
          title: '高数',
        ),
        slot(
          id: 10,
          weekday: 1,
          startMin: 10 * 60 + 5,
          endMin: 10 * 60 + 50,
          title: '英语',
          location: '  ',
        ),
        slot(
          id: 13,
          weekday: 2,
          startMin: 8 * 60,
          endMin: 8 * 60 + 45,
          title: '周二课',
        ),
        slot(
          id: 14,
          weekday: 1,
          startMin: 14 * 60 + 20,
          endMin: 15 * 60 + 5,
          title: '被禁用',
          enabled: false,
        ),
        slot(
          id: 15,
          weekday: 1,
          startMin: 16 * 60 + 25,
          endMin: 17 * 60 + 10,
          title: '下周课',
          weeksMask: weeksToMask([2]),
        ),
      ];
      final agenda = build(
        day: today,
        slots: slots,
        semesterStart: DateTime(2026, 12, 21), // 第 1 周
      );

      expect(agenda.visibleCourses.map((c) => c.slotId), [
        11,
        12,
        10,
      ], reason: '8:00 按 title→id；10:05 最后；周二/禁用/下周课被过滤');
      expect(agenda.remainingCourses, 0);
      expect(agenda.totalCourses, 3);
      expect(agenda.visibleCourses[0].clockText, '08:00');
      expect(agenda.visibleCourses[0].periodText, '第 1–2 节');
      expect(agenda.visibleCourses[0].locationText, '教101');
      expect(agenda.visibleCourses[1].periodText, '第 1 节');
      expect(agenda.visibleCourses[1].locationText, isNull);
      expect(agenda.visibleCourses[2].clockText, '10:05');
      expect(agenda.visibleCourses[2].periodText, '第 3 节');
      expect(agenda.visibleCourses[2].locationText, isNull);
      expect(entryKeys(agenda), ['course:高数', 'course:高数', 'course:英语']);
    });

    test('明天跨周：周日→周一 week +1；本周的课不出现、下周的课出现', () {
      final sunday = DateTime(2026, 12, 27);
      final nextMonday = DateTime(2026, 12, 28);
      final start = DateTime(2026, 12, 21);
      expect(weekNumberFor(sunday, start), 1);
      expect(weekNumberFor(nextMonday, start), 2);

      final slots = [
        slot(
          weekday: 1,
          startMin: 8 * 60,
          endMin: 8 * 60 + 45,
          title: '本周一课',
          weeksMask: weeksToMask([1]),
        ),
        slot(
          weekday: 1,
          startMin: 10 * 60 + 5,
          endMin: 10 * 60 + 50,
          title: '下周一课',
          weeksMask: weeksToMask([2]),
        ),
        slot(
          weekday: 1,
          startMin: 14 * 60 + 20,
          endMin: 15 * 60 + 5,
          title: '每周一课',
          weeksMask: 0,
        ),
      ];

      final todayAgenda = build(
        day: sunday,
        slots: slots,
        semesterStart: start,
        isToday: true,
      );
      expect(todayAgenda.visibleCourses, isEmpty, reason: '周日没有周一的课');

      final tomorrowAgenda = build(
        day: nextMonday,
        slots: slots,
        semesterStart: start,
        isToday: false,
      );
      expect(tomorrowAgenda.visibleCourses.map((c) => c.title), [
        '下周一课',
        '每周一课',
      ], reason: '明天周一按第 2 周算：本周的课不出现，下周课与每周课出现');
    });

    test('weeksMask=0 每周都出现；mask 不含该周不出现；enabled=false 不出现', () {
      final agenda = build(
        day: today,
        slots: [
          slot(weekday: 1, startMin: 8 * 60, endMin: 8 * 60 + 45, title: '每周课'),
          slot(
            weekday: 1,
            startMin: 10 * 60 + 5,
            endMin: 10 * 60 + 50,
            title: '第2周课',
            weeksMask: weeksToMask([2]),
          ),
          slot(
            weekday: 1,
            startMin: 14 * 60 + 20,
            endMin: 15 * 60 + 5,
            title: '禁用课',
            enabled: false,
          ),
        ],
        semesterStart: DateTime(2026, 12, 21),
      );
      expect(agenda.visibleCourses.map((c) => c.title), ['每周课']);
    });

    test('无开学日：只认 weeksMask==0（不跟课表页全量显示）', () {
      final agenda = build(
        day: today,
        slots: [
          slot(weekday: 1, startMin: 8 * 60, endMin: 8 * 60 + 45, title: '每周课'),
          slot(
            weekday: 1,
            startMin: 10 * 60 + 5,
            endMin: 10 * 60 + 50,
            title: '有周次课',
            weeksMask: weeksToMask([1]),
          ),
        ],
      );
      expect(agenda.visibleCourses.map((c) => c.title), ['每周课']);
    });

    test('不用 maxWeek 截断：第 22 周仍按 weeksMask 显示', () {
      final start = DateTime(2026, 9, 7); // 周一
      final day = DateTime(2027, 2, 1); // 第 22 周周一
      expect(weekNumberFor(day, start), 22);
      final agenda = build(
        day: day,
        slots: [
          slot(
            weekday: 1,
            startMin: 8 * 60,
            endMin: 8 * 60 + 45,
            title: '第22周课',
            weeksMask: weeksToMask([22]),
          ),
        ],
        semesterStart: start,
      );
      expect(agenda.visibleCourses.map((c) => c.title), ['第22周课']);
    });

    test('节次：from/to 优先；否则分钟反推；periods 为空且无节次时只显示时间', () {
      final slots = [
        slot(
          id: 1,
          weekday: 1,
          startMin: 8 * 60,
          endMin: 8 * 60 + 45,
          title: 'from/to 优先',
          fromPeriod: 5,
          toPeriod: 6,
        ),
        slot(
          id: 2,
          weekday: 1,
          startMin: 8 * 60,
          endMin: 8 * 60 + 45,
          title: '单节 from==to',
          fromPeriod: 4,
          toPeriod: 4,
        ),
        slot(
          id: 3,
          weekday: 1,
          startMin: 13 * 60 + 30,
          endMin: 14 * 60 + 15,
          title: '分钟反推',
        ),
      ];

      final agenda = build(
        day: today,
        slots: slots,
        semesterStart: DateTime(2026, 12, 21),
      );
      expect(agenda.visibleCourses[0].periodText, '第 5–6 节');
      expect(agenda.visibleCourses[1].periodText, '第 4 节');
      expect(agenda.visibleCourses[2].periodText, '第 5 节');

      final timeOnly = build(
        day: today,
        slots: [
          slot(
            weekday: 1,
            startMin: 8 * 60,
            endMin: 8 * 60 + 45,
            title: '只有时间',
          ),
        ],
        periods: const [],
      );
      expect(timeOnly.visibleCourses.single.periodText, isNull);
      expect(timeOnly.visibleCourses.single.clockText, '08:00');
    });
  });

  group('今天待办与无课输出', () {
    test('今天待办 = 逾期 + 今天，保持 board 相对顺序；未来开始/已完成不出现', () {
      final todos = [
        todo(
          title: '逾期高',
          dueAt: todoMs(DateTime(2026, 12, 20, 9)),
          priority: 2,
        ),
        todo(
          title: '逾期低',
          dueAt: todoMs(DateTime(2026, 12, 19, 10)),
          priority: 0,
        ),
        todo(
          title: '今天高',
          dueAt: todoMs(DateTime(2026, 12, 21, 8)),
          priority: 2,
        ),
        todo(title: '今天中', dueAt: todoMs(DateTime(2026, 12, 21))),
        todo(title: '今天无截止'),
        todo(title: '未来开始', startAt: todoMs(DateTime(2026, 12, 22))),
        todo(title: '已完成', dueAt: todoMs(DateTime(2026, 12, 21)), done: true),
      ];
      final board = groupTodos(todos, now);
      final agenda = build(day: today, board: board);

      expect(agenda.visibleTodos.map((t) => t.title), ['逾期高', '逾期低', '今天高']);
      expect(agenda.remainingTodos, 2);
      expect(agenda.visibleTodos, board.todayAndOverdue.take(3).toList());
      expect(entryKeys(agenda), ['todo:逾期高', 'todo:逾期低', 'todo:今天高']);
      expect(agenda.entries.any((e) => e.todo?.title == '未来开始'), isFalse);
      expect(agenda.entries.any((e) => e.todo?.title == '已完成'), isFalse);
    });

    test('无课程时 entries 与 todayAndOverdue.take(3) 逐项相同（带时刻也不重排）', () {
      final todos = [
        todo(title: '逾期', dueAt: todoMs(DateTime(2026, 12, 20, 12))),
        todo(
          title: '今天高·18点',
          dueAt: todoMs(DateTime(2026, 12, 21, 18)),
          priority: 2,
        ),
        todo(
          title: '今天低·09点',
          dueAt: todoMs(DateTime(2026, 12, 21, 9)),
          priority: 0,
        ),
      ];
      final board = groupTodos(todos, now);
      final agenda = build(day: today, board: board);

      final expected = board.todayAndOverdue
          .take(3)
          .map((t) => t.title)
          .toList();
      expect(expected, ['逾期', '今天高·18点', '今天低·09点']);
      expect(agenda.entries.map((e) => e.todo!.title).toList(), expected);
      expect(agenda.visibleTodos, board.todayAndOverdue.take(3).toList());
      expect(agenda.remainingTodos, 0);
      expect(agenda.visibleCourses, isEmpty);
    });

    test('今天无课、无待办：entries 为空（空态由 UI 负责）', () {
      final agenda = build(day: today);
      expect(agenda.entries, isEmpty);
      expect(agenda.visibleTodos, isEmpty);
      expect(agenda.visibleCourses, isEmpty);
      expect(agenda.remainingTodos, 0);
      expect(agenda.remainingCourses, 0);
      expect(agenda.hasTodos, isFalse);
      expect(agenda.hasCourses, isFalse);
    });
  });

  group('混排与截断', () {
    test('逾期在前保原序；带时刻待办与课程按分钟混排，同分钟课在前；无时刻待办最后', () {
      final todos = [
        todo(title: '逾期', dueAt: todoMs(DateTime(2026, 12, 20, 12))),
        todo(
          title: '08点待办',
          dueAt: todoMs(DateTime(2026, 12, 21, 8)),
          priority: 2,
        ),
        todo(title: '无时刻待办'),
      ];
      final board = groupTodos(todos, now);
      final slots = [
        slot(weekday: 1, startMin: 8 * 60, endMin: 8 * 60 + 45, title: '08点课A'),
        slot(weekday: 1, startMin: 8 * 60, endMin: 8 * 60 + 45, title: '08点课B'),
        slot(
          weekday: 1,
          startMin: 10 * 60,
          endMin: 10 * 60 + 45,
          title: '10点课C',
        ),
      ];
      final agenda = build(
        day: today,
        slots: slots,
        board: board,
        semesterStart: DateTime(2026, 12, 21),
      );

      expect(entryKeys(agenda), [
        'todo:逾期',
        'course:08点课A',
        'course:08点课B',
        'todo:08点待办',
        'course:10点课C',
        'todo:无时刻待办',
      ], reason: '逾期最前；08:00 同分钟课在前；无时刻待办最后');
      expect(agenda.visibleTodos.map((t) => t.title), ['逾期', '08点待办', '无时刻待办']);
    });

    test('无时刻待办最后且保持 board 原序', () {
      final todos = [
        todo(
          title: '09点待办',
          dueAt: todoMs(DateTime(2026, 12, 21, 9)),
          priority: 2,
        ),
        todo(title: '无时刻A', createdAt: 100),
        todo(title: '无时刻B', createdAt: 200),
      ];
      final board = groupTodos(todos, now);
      final agenda = build(
        day: today,
        board: board,
        slots: [
          slot(
            weekday: 1,
            startMin: 8 * 60,
            endMin: 8 * 60 + 45,
            title: '08点课',
          ),
        ],
        semesterStart: DateTime(2026, 12, 21),
      );

      expect(entryKeys(agenda), [
        'course:08点课',
        'todo:09点待办',
        'todo:无时刻A',
        'todo:无时刻B',
      ]);
    });

    test('课程 >3：只出前 3 节，remainingCourses 记剩余', () {
      final slots = [
        for (var i = 0; i < 5; i++)
          slot(
            weekday: 1,
            startMin: (8 + i) * 60,
            endMin: (8 + i) * 60 + 45,
            title: '课$i',
          ),
      ];
      final agenda = build(
        day: today,
        slots: slots,
        semesterStart: DateTime(2026, 12, 21),
      );
      expect(agenda.visibleCourses.map((c) => c.title), ['课0', '课1', '课2']);
      expect(agenda.remainingCourses, 2);
      expect(agenda.totalCourses, 5);
      expect(agenda.entries, hasLength(3));
      expect(agenda.entries.every((e) => e.isCourse), isTrue);
    });

    test('待办 >3：visibleTodos 前 3 + remainingTodos 记剩余（无课程时顺序不变）', () {
      final todos = [
        for (var i = 0; i < 5; i++)
          todo(
            title: '待办$i',
            dueAt: todoMs(DateTime(2026, 12, 21, 8 + i)),
            priority: 2 - (i % 3),
            createdAt: 100 + i,
          ),
      ];
      final board = groupTodos(todos, now);
      final agenda = build(day: today, board: board);
      expect(agenda.visibleTodos, board.todayAndOverdue.take(3).toList());
      expect(agenda.remainingTodos, 2);
      expect(agenda.entries, hasLength(3));
      expect(
        agenda.entries.map((e) => e.todo!.title),
        board.todayAndOverdue.take(3).map((t) => t.title),
      );
    });

    test('两类各自截断后再混排：3 节 + 3 条 = 6 项，剩余分别计数', () {
      final todos = [
        todo(title: '逾期', dueAt: todoMs(DateTime(2026, 12, 20, 12))),
        for (var i = 0; i < 4; i++)
          todo(
            title: '带时刻$i',
            dueAt: todoMs(DateTime(2026, 12, 21, 8 + i)),
            priority: 2,
          ),
      ];
      final board = groupTodos(todos, now);
      final slots = [
        for (var i = 0; i < 5; i++)
          slot(
            weekday: 1,
            startMin: (8 + i) * 60,
            endMin: (8 + i) * 60 + 45,
            title: '课$i',
          ),
      ];
      final agenda = build(
        day: today,
        slots: slots,
        board: board,
        semesterStart: DateTime(2026, 12, 21),
      );
      expect(agenda.visibleCourses, hasLength(3));
      expect(agenda.remainingCourses, 2);
      expect(agenda.visibleTodos, hasLength(3));
      expect(agenda.remainingTodos, 2);
      expect(agenda.entries, hasLength(6));
    });
  });

  group('明天视图（口径 B2：未完成且已开始，含逾期/今天到期/明天及以后/无截止）', () {
    List<String> visibleTitles(DayAgenda a) =>
        a.visibleTodos.map((t) => t.title).toList();

    Todo todoOf(TodoBoard b, String title) => [
      ...b.overdue,
      ...b.today,
      ...b.tomorrow,
      ...b.later,
      ...b.done,
    ].firstWhere((t) => t.title == title);

    test('B2 集合：含已逾期/今天到期/明天/后天/无截止/开始=明天；不含未来开始/已完成；逾期在前', () {
      final todos = [
        todo(
          title: '逾期·高',
          dueAt: todoMs(DateTime(2026, 12, 20, 10)),
          priority: 2,
        ),
        todo(
          title: '逾期·低',
          dueAt: todoMs(DateTime(2026, 12, 20, 9)),
          priority: 0,
        ),
        todo(title: '今天到期', dueAt: todoMs(DateTime(2026, 12, 21, 10))),
        todo(
          title: '明天到期·今天已开始',
          startAt: todoMs(DateTime(2026, 12, 21)),
          dueAt: todoMs(DateTime(2026, 12, 22, 8)),
        ),
        todo(
          title: '后天到期',
          startAt: todoMs(DateTime(2026, 12, 21)),
          dueAt: todoMs(DateTime(2026, 12, 23, 8)),
        ),
        todo(title: '无截止', startAt: todoMs(DateTime(2026, 12, 21))),
        todo(title: '明天才开始·无截止', startAt: todoMs(DateTime(2026, 12, 22))),
        todo(title: '后天开始·无截止', startAt: todoMs(DateTime(2026, 12, 23))),
        todo(
          title: '后天开始·明天到期',
          startAt: todoMs(DateTime(2026, 12, 23)),
          dueAt: todoMs(DateTime(2026, 12, 22, 9)),
        ),
        todo(
          title: '已完成·明天到期',
          startAt: todoMs(DateTime(2026, 12, 21)),
          dueAt: todoMs(DateTime(2026, 12, 22, 8)),
          done: true,
        ),
      ];
      final board = groupTodos(todos, now);
      expect(board.tomorrow, isEmpty, reason: 'R15 后 board.tomorrow 恒空');

      final agenda = build(day: tomorrow, board: board, isToday: false);
      // 集合原序 = [...overdue, ...today, ...tomorrow, ...later] 过滤：
      // [逾期·高, 逾期·低, 今天到期, 明天到期·今天已开始, 后天到期, 无截止, 明天才开始·无截止] = 7。
      expect(visibleTitles(agenda), ['逾期·高', '逾期·低', '今天到期']);
      expect(agenda.totalTodos, 7, reason: '后天到期/无截止/开始=明天都进；未来开始×2/已完成不进');
      expect(agenda.remainingTodos, 4);
      expect(entryKeys(agenda), ['todo:逾期·高', 'todo:逾期·低', 'todo:今天到期']);

      final overdueHigh = todoOf(board, '逾期·高');
      final todayDue = todoOf(board, '今天到期');
      final dueTomorrow = todoOf(board, '明天到期·今天已开始');
      final dayAfter = todoOf(board, '后天到期');
      final noDue = todoOf(board, '无截止');
      final startTomorrow = todoOf(board, '明天才开始·无截止');
      final startAfter = todoOf(board, '后天开始·明天到期');

      // 已逾期判定：due < 明天（即 due ≤ 今天）。
      expect(todoOverdueAsOf(overdueHigh, tomorrow), isTrue);
      expect(todoOverdueAsOf(todayDue, tomorrow), isTrue);
      expect(todoOverdueAsOf(dueTomorrow, tomorrow), isFalse);
      expect(todoOverdueAsOf(dayAfter, tomorrow), isFalse);
      expect(todoOverdueAsOf(noDue, tomorrow), isFalse);
      expect(agenda.isOverdue(overdueHigh), isTrue);
      expect(agenda.isOverdue(todayDue), isTrue, reason: '今天到期在明天视图按逾期着色');
      expect(agenda.isOverdue(dueTomorrow), isFalse);
      expect(agenda.isOverdue(dayAfter), isFalse);

      // 标签：只有 due == 今天 才加；已逾期的 todoDueText 自带前缀。
      expect(todoOverdueTagAsOf(todayDue, tomorrow), isTrue);
      expect(todoOverdueTagAsOf(overdueHigh, tomorrow), isFalse);
      expect(todoOverdueTagAsOf(dueTomorrow, tomorrow), isFalse);
      expect(agenda.showsOverdueTag(todayDue), isTrue);
      expect(agenda.showsOverdueTag(overdueHigh), isFalse);
      expect(agenda.showsOverdueTag(dueTomorrow), isFalse);

      // 未来才开始（start > 明天）不进：即使 due=明天 或已逾期。
      expect(todoStarted(startTomorrow, tomorrow), isTrue);
      expect(todoStarted(startAfter, tomorrow), isFalse);
    });

    test('B2 混排：逾期区（已逾期+今天到期保原序）在前 → 明天带时刻与课程按分钟（同分钟课在前）', () {
      final todos = [
        todo(title: '已逾期', dueAt: todoMs(DateTime(2026, 12, 20, 15))),
        todo(
          title: '今天到期·23:30',
          startAt: todoMs(DateTime(2026, 12, 21)),
          dueAt: todoMs(DateTime(2026, 12, 21, 23, 30)),
        ),
        todo(
          title: '明天08:00到期',
          startAt: todoMs(DateTime(2026, 12, 21)),
          dueAt: todoMs(DateTime(2026, 12, 22, 8)),
        ),
      ];
      final board = groupTodos(todos, now);
      final slots = [
        slot(weekday: 2, startMin: 8 * 60, endMin: 8 * 60 + 45, title: '周二08点课'),
        slot(weekday: 2, startMin: 9 * 60, endMin: 9 * 60 + 45, title: '周二09点课'),
      ];
      final agenda = build(
        day: tomorrow,
        board: board,
        slots: slots,
        semesterStart: DateTime(2026, 12, 21),
        isToday: false,
      );

      // 集合原序：[已逾期, 今天到期·23:30, 明天08:00到期]（board.overdue → board.today）。
      expect(visibleTitles(agenda), ['已逾期', '今天到期·23:30', '明天08:00到期']);
      expect(entryKeys(agenda), [
        'todo:已逾期',
        'todo:今天到期·23:30',
        'course:周二08点课',
        'todo:明天08:00到期',
        'course:周二09点课',
      ], reason: '逾期区保原序（今天到期虽 23:30 也不参与分钟排序）；08:00 同分钟课在前；09:00 课在后');
      expect(agenda.entries[0].minute, isNull, reason: '已逾期不参与分钟排序');
      expect(agenda.entries[1].minute, isNull, reason: '今天到期 due 日期≠目标日');
      expect(agenda.entries[2].minute, 8 * 60);
      expect(agenda.entries[3].minute, 8 * 60);
      expect(agenda.entries[4].minute, 9 * 60);
    });

    test('B2 混排：其余（后天带时刻/无时刻）排最后且保原序，不按分钟重排', () {
      final todos = [
        todo(title: '今天到期·23:00', dueAt: todoMs(DateTime(2026, 12, 21, 23))),
        todo(title: '明天10:30到期', dueAt: todoMs(DateTime(2026, 12, 22, 10, 30))),
        todo(title: '后天08:30到期', dueAt: todoMs(DateTime(2026, 12, 23, 8, 30))),
      ];
      final board = groupTodos(todos, now);
      final slots = [
        slot(weekday: 2, startMin: 8 * 60, endMin: 8 * 60 + 45, title: '周二08点课'),
        slot(
          weekday: 2,
          startMin: 10 * 60 + 30,
          endMin: 10 * 60 + 30 + 45,
          title: '周二10:30课',
        ),
      ];
      final agenda = build(
        day: tomorrow,
        board: board,
        slots: slots,
        semesterStart: DateTime(2026, 12, 21),
        isToday: false,
      );

      // 集合原序（board.today 按 due 升序）：[今天到期·23:00, 明天10:30到期, 后天08:30到期]。
      expect(visibleTitles(agenda), ['今天到期·23:00', '明天10:30到期', '后天08:30到期']);
      expect(entryKeys(agenda), [
        'todo:今天到期·23:00',
        'course:周二08点课',
        'course:周二10:30课',
        'todo:明天10:30到期',
        'todo:后天08:30到期',
      ], reason: '逾期区→带时刻区（同分钟课在前）→其余（后天 08:30 虽更早也排最后）');
      expect(agenda.entries[0].minute, isNull);
      expect(agenda.entries[1].minute, 8 * 60);
      expect(agenda.entries[2].minute, 10 * 60 + 30);
      expect(agenda.entries[3].minute, 10 * 60 + 30);
      expect(agenda.entries[4].minute, isNull, reason: 'due 日期≠明天：即使带时刻也不给分钟');
    });

    test('B2 混排：无截止（已开始）与 start=明天 归「其余」排最后、保原序', () {
      final todos = [
        todo(title: '无截止·已开始', startAt: todoMs(DateTime(2026, 12, 21))),
        todo(title: '无截止·明天开始', startAt: todoMs(DateTime(2026, 12, 22))),
        todo(
          title: '明天09:00到期',
          startAt: todoMs(DateTime(2026, 12, 21)),
          dueAt: todoMs(DateTime(2026, 12, 22, 9)),
        ),
      ];
      final board = groupTodos(todos, now);
      final agenda = build(
        day: tomorrow,
        board: board,
        slots: [
          slot(weekday: 2, startMin: 9 * 60, endMin: 9 * 60 + 45, title: '周二09点课'),
        ],
        semesterStart: DateTime(2026, 12, 21),
        isToday: false,
      );

      // 集合原序：[明天09:00到期, 无截止·已开始, 无截止·明天开始]
      // （board.today 按 due 升序、null 最后；board.later 在后）。
      expect(visibleTitles(agenda), ['明天09:00到期', '无截止·已开始', '无截止·明天开始']);
      expect(entryKeys(agenda), [
        'course:周二09点课',
        'todo:明天09:00到期',
        'todo:无截止·已开始',
        'todo:无截止·明天开始',
      ]);
      expect(agenda.entries[0].minute, 9 * 60);
      expect(agenda.entries[1].minute, 9 * 60);
      expect(agenda.entries[2].minute, isNull);
      expect(agenda.entries[3].minute, isNull);
      expect(agenda.showsOverdueTag(agenda.visibleTodos[0]), isFalse);
      expect(agenda.isOverdue(agenda.visibleTodos[0]), isFalse);
    });

    test('无课程时按集合原序输出（不按分钟重排）；minute 仅 due==明天 且带时刻才给', () {
      final todos = [
        todo(title: '今天到期·12:00', dueAt: todoMs(DateTime(2026, 12, 21, 12))),
        todo(title: '明天10:00到期', dueAt: todoMs(DateTime(2026, 12, 22, 10))),
        todo(title: '后天08:00到期', dueAt: todoMs(DateTime(2026, 12, 23, 8))),
        todo(title: '明天才开始·无截止', startAt: todoMs(DateTime(2026, 12, 22))),
      ];
      final board = groupTodos(todos, now);
      final agenda = build(day: tomorrow, board: board, isToday: false);

      expect(visibleTitles(agenda), ['今天到期·12:00', '明天10:00到期', '后天08:00到期']);
      expect(agenda.remainingTodos, 1);
      expect(entryKeys(agenda), [
        'todo:今天到期·12:00',
        'todo:明天10:00到期',
        'todo:后天08:00到期',
      ], reason: '无课程不重排：即使后天 08:00 更早也保持集合原序');
      expect(agenda.entries[0].minute, isNull);
      expect(agenda.entries[1].minute, 10 * 60);
      expect(agenda.entries[2].minute, isNull);
    });

    test('B2 截断：逾期/今天到期占满前 3 → 只出前 3 条 + remainingTodos，其余被截', () {
      final todos = [
        todo(
          title: '逾期1',
          dueAt: todoMs(DateTime(2026, 12, 20, 9)),
          priority: 2,
        ),
        todo(
          title: '逾期2',
          dueAt: todoMs(DateTime(2026, 12, 20, 10)),
          priority: 2,
        ),
        todo(title: '今天到期', dueAt: todoMs(DateTime(2026, 12, 21, 9))),
        todo(title: '明天到期', dueAt: todoMs(DateTime(2026, 12, 22, 9))),
        todo(title: '后天到期', dueAt: todoMs(DateTime(2026, 12, 23, 9))),
        todo(title: '无截止'),
      ];
      final board = groupTodos(todos, now);
      final agenda = build(
        day: tomorrow,
        board: board,
        slots: [
          slot(weekday: 2, startMin: 8 * 60, endMin: 8 * 60 + 45, title: '周二08点课'),
        ],
        semesterStart: DateTime(2026, 12, 21),
        isToday: false,
      );

      expect(visibleTitles(agenda), ['逾期1', '逾期2', '今天到期']);
      expect(agenda.totalTodos, 6);
      expect(agenda.remainingTodos, 3);
      expect(agenda.visibleCourses, hasLength(1));
      expect(entryKeys(agenda), [
        'todo:逾期1',
        'todo:逾期2',
        'todo:今天到期',
        'course:周二08点课',
      ]);
      final dueTomorrow = todoOf(board, '明天到期');
      expect(agenda.isOverdue(dueTomorrow), isFalse);
      expect(agenda.showsOverdueTag(dueTomorrow), isFalse);
    });

    test('明天无课、无待办：entries 为空', () {
      final agenda = build(day: tomorrow, isToday: false);
      expect(agenda.entries, isEmpty);
      expect(agenda.visibleTodos, isEmpty);
      expect(agenda.visibleCourses, isEmpty);
      expect(agenda.hasTodos, isFalse);
      expect(agenda.hasCourses, isFalse);
      expect(agenda.overdueTodoIds, isEmpty);
      expect(agenda.overdueTagTodoIds, isEmpty);
    });

    test('明天视图课程 >3 / 待办 >3：各自截断并计剩余', () {
      final todos = [
        for (var i = 0; i < 5; i++)
          todo(
            title: '明晚待办$i',
            startAt: todoMs(DateTime(2026, 12, 21)),
            dueAt: todoMs(DateTime(2026, 12, 22, 18 + i)),
          ),
      ];
      final board = groupTodos(todos, now);
      final slots = [
        for (var i = 0; i < 5; i++)
          slot(
            weekday: 2,
            startMin: (8 + i) * 60,
            endMin: (8 + i) * 60 + 45,
            title: '周二课$i',
          ),
      ];
      final agenda = build(
        day: tomorrow,
        board: board,
        slots: slots,
        semesterStart: DateTime(2026, 12, 21),
        isToday: false,
      );
      expect(agenda.visibleCourses, hasLength(3));
      expect(agenda.remainingCourses, 2);
      expect(agenda.visibleTodos, hasLength(3));
      expect(agenda.remainingTodos, 2);
      expect(agenda.entries, hasLength(6));
    });
  });
}
