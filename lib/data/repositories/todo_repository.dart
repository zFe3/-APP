import 'package:drift/drift.dart';

import '../../domain/todo.dart';
import '../db/app_database.dart';

/// 待办仓库：增删改、勾选/取消完成、按分组查询。
///
/// 所有时间字段都以 epoch 毫秒落库；`createdAt` / `doneAt` 用注入的时钟，
/// 便于单测与界面测试固定「今天」。
class TodoRepository {
  TodoRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;

  /// 全量待办。真正的分组/排序在 [board] 里做，列表页与首页共用同一口径。
  Future<List<Todo>> all() {
    final q = _db.select(_db.todos)
      ..orderBy([
        (t) => OrderingTerm(expression: t.createdAt),
        (t) => OrderingTerm(expression: t.id),
      ]);
    return q.get();
  }

  /// 按「逾期 / 今天 / 明天 / 以后 / 无日期 / 已完成」分组查。
  Future<TodoBoard> board(DateTime now) async => groupTodos(await all(), now);

  Future<Todo?> byId(int id) =>
      (_db.select(_db.todos)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<int> add({
    required String title,
    String? note,
    int? startAt,
    int? dueAt,
    String? dueLabel,
    int priority = 1,
  }) {
    final cleanTitle = _requireTitle(title);
    final cleanPriority = _requirePriority(priority);
    return _db
        .into(_db.todos)
        .insert(
          TodosCompanion.insert(
            title: cleanTitle,
            note: Value(_cleanOptional(note)),
            startAt: Value(startAt),
            dueAt: Value(dueAt),
            dueLabel: Value(_cleanOptional(dueLabel)),
            priority: Value(cleanPriority),
            doneAt: const Value(null),
            createdAt: todoMs(_clock()),
          ),
        );
  }

  /// 改标题/备注/优先级/起止；不碰完成状态与创建时间。
  Future<void> update(
    int id, {
    required String title,
    String? note,
    int? startAt,
    int? dueAt,
    String? dueLabel,
    required int priority,
  }) async {
    final cleanTitle = _requireTitle(title);
    final cleanPriority = _requirePriority(priority);
    await (_db.update(_db.todos)..where((t) => t.id.equals(id))).write(
      TodosCompanion(
        title: Value(cleanTitle),
        note: Value(_cleanOptional(note)),
        startAt: Value(startAt),
        dueAt: Value(dueAt),
        dueLabel: Value(_cleanOptional(dueLabel)),
        priority: Value(cleanPriority),
      ),
    );
  }

  /// 勾完成/取消完成。完成时写 `done_at`，取消时清空。
  Future<void> setDone(int id, bool done, {DateTime? at}) async {
    final now = at ?? _clock();
    await (_db.update(_db.todos)..where((t) => t.id.equals(id))).write(
      TodosCompanion(
        done: Value(done),
        doneAt: Value(done ? todoMs(now) : null),
      ),
    );
  }

  Future<void> delete(int id) =>
      (_db.delete(_db.todos)..where((t) => t.id.equals(id))).go();

  static String _requireTitle(String title) {
    final clean = title.trim();
    if (clean.isEmpty) throw ArgumentError('待办标题不能为空');
    return clean;
  }

  static int _requirePriority(int priority) {
    if (priority < 0 || priority > 2) {
      throw ArgumentError.value(priority, 'priority', '优先级只能是 0/1/2');
    }
    return priority;
  }

  static String? _cleanOptional(String? value) {
    final clean = value?.trim();
    return clean == null || clean.isEmpty ? null : clean;
  }
}
