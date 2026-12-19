import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/todo_repository.dart';
import 'package:student_overview/domain/todo.dart';

void main() {
  late AppDatabase db;
  late DateTime clock;
  late TodoRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    clock = DateTime(2026, 12, 21, 9);
    repo = TodoRepository(db, clock: () => clock);
  });

  tearDown(() => db.close());

  test('新增：标题/备注去空白，空备注归 null，默认中优先级、未完成', () async {
    final id = await repo.add(
      title: '  交高数作业  ',
      note: '  第三章  ',
      dueAt: todoMs(DateTime(2026, 12, 21, 8)),
      dueLabel: ' 下节课前 · 周一 08:00 综2-B401 ',
    );
    final row = (await repo.byId(id))!;

    expect(row.title, '交高数作业');
    expect(row.note, '第三章');
    expect(row.dueAt, todoMs(DateTime(2026, 12, 21, 8)));
    expect(row.dueLabel, '下节课前 · 周一 08:00 综2-B401');
    expect(row.priority, TodoPriority.medium.value);
    expect(row.done, isFalse);
    expect(row.doneAt, isNull);
    expect(row.createdAt, todoMs(clock));

    final bare = await repo.add(title: '无日期', note: '   ');
    final bareRow = (await repo.byId(bare))!;
    expect(bareRow.note, isNull);
    expect(bareRow.dueAt, isNull);
    expect(bareRow.dueLabel, isNull);
  });

  test('改：标题/备注/优先级/截止都落库，不改创建时间与完成状态', () async {
    final id = await repo.add(
      title: '旧标题',
      dueAt: todoMs(DateTime(2026, 12, 21, 8)),
      priority: 2,
    );
    final created = (await repo.byId(id))!.createdAt;
    await repo.setDone(id, true);
    clock = clock.add(const Duration(hours: 1));

    await repo.update(
      id,
      title: '新标题',
      note: '新备注',
      dueAt: null,
      dueLabel: null,
      priority: 0,
    );
    final row = (await repo.byId(id))!;

    expect(row.title, '新标题');
    expect(row.note, '新备注');
    expect(row.dueAt, isNull);
    expect(row.dueLabel, isNull);
    expect(row.priority, 0);
    expect(row.createdAt, created);
    expect(row.done, isTrue, reason: '改内容不重置完成状态');
  });

  test('勾完成写 done_at；取消完成清空 done_at', () async {
    final id = await repo.add(title: '跑 800 米');
    final doneAt = DateTime(2026, 12, 21, 18, 30);
    await repo.setDone(id, true, at: doneAt);
    var row = (await repo.byId(id))!;
    expect(row.done, isTrue);
    expect(row.doneAt, todoMs(doneAt));

    await repo.setDone(id, false);
    row = (await repo.byId(id))!;
    expect(row.done, isFalse);
    expect(row.doneAt, isNull);
  });

  test('删除：按 id 删掉，其他待办不受影响', () async {
    final a = await repo.add(title: '保留');
    final b = await repo.add(title: '删掉');
    await repo.delete(b);
    expect(await repo.byId(b), isNull);
    expect(await repo.all(), hasLength(1));
    expect((await repo.byId(a))!.title, '保留');
  });

  test('标题必填、优先级越界拒绝（仓库层先拦，DB 也有 CHECK）', () async {
    await expectLater(() => repo.add(title: '   '), throwsArgumentError);
    await expectLater(
      () => repo.add(title: 'x', priority: 3),
      throwsArgumentError,
    );
    await expectLater(
      () => repo.add(title: 'x', priority: -1),
      throwsArgumentError,
    );

    final id = await repo.add(title: '合法');
    await expectLater(
      () => repo.update(id, title: ' ', priority: 1),
      throwsArgumentError,
    );
    await expectLater(
      () => repo.update(id, title: 'x', priority: 9),
      throwsArgumentError,
    );
    expect((await repo.byId(id))!.title, '合法');

    await expectLater(
      () => db.customStatement(
        "INSERT INTO todos (title, priority, created_at) VALUES ('越界', 5, 1)",
      ),
      throwsA(isA<Exception>()),
    );
  });

  test('按分组查：逾期/今天/明天/以后/无日期/已完成，组内高优先级在前', () async {
    final now = DateTime(2026, 12, 21, 10);
    await repo.add(
      title: '逾期高',
      dueAt: todoMs(DateTime(2026, 12, 20, 8)),
      priority: 2,
    );
    await repo.add(
      title: '逾期低',
      dueAt: todoMs(DateTime(2026, 12, 19, 8)),
      priority: 0,
    );
    await repo.add(
      title: '今天低',
      dueAt: todoMs(DateTime(2026, 12, 21)),
      priority: 0,
    );
    await repo.add(
      title: '今天高',
      dueAt: todoMs(DateTime(2026, 12, 21, 20)),
      priority: 2,
    );
    await repo.add(title: '明天', dueAt: todoMs(DateTime(2026, 12, 22, 8)));
    await repo.add(title: '以后', dueAt: todoMs(DateTime(2026, 12, 25, 8)));
    await repo.add(title: '无日期');
    final doneId = await repo.add(
      title: '已完成',
      dueAt: todoMs(DateTime(2026, 12, 20)),
    );
    await repo.setDone(doneId, true);

    final board = await repo.board(now);
    expect(board.overdue.map((t) => t.title), ['逾期高', '逾期低']);
    expect(board.today.map((t) => t.title), ['今天高', '今天低']);
    expect(board.tomorrow.map((t) => t.title), ['明天']);
    expect(board.later.map((t) => t.title), ['以后']);
    expect(board.noDate.map((t) => t.title), ['无日期']);
    expect(board.done.map((t) => t.title), ['已完成']);
    expect(board.todayAndOverdue.map((t) => t.title).first, '逾期高');
  });

  test('all：按创建时间、再按 id 稳定排序；时钟变化后新任务在后', () async {
    clock = DateTime(2026, 12, 21, 8);
    final a = await repo.add(title: 'A');
    clock = DateTime(2026, 12, 21, 9);
    final b = await repo.add(title: 'B');
    clock = DateTime(2026, 12, 21, 9);
    final c = await repo.add(title: 'C');
    final rows = await repo.all();
    expect(rows.map((t) => t.id), [a, b, c]);
  });

  test('空库：所有分组为空', () async {
    final board = await repo.board(DateTime(2026, 12, 21));
    expect(board.isEmpty, isTrue);
    expect(await repo.all(), isEmpty);
  });
}
