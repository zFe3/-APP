import 'package:drift/drift.dart';

/// 待办。时间字段统一存 **epoch 毫秒**（本地时间语义，跨时区不参与计算）。
///
/// - `start_at == null`：立即生效（旧数据不回填）；有值时从该本地日期开始进入
///   「今天」——未来才开始的任务归「以后」，无截止的任务只要已开始就一直在「今天」。
/// - `due_at == null`：无截止。已开始（`start_at` 非空且开始日期 ≤ 今天）时留在
///   「今天」并一直在；旧数据 `start_at` 为空时仍按旧口径归「无日期」。
/// - 只选日期不选时间：`due_at` 存当天本地 0 点；选时间则加上时分。
/// - `due_label`：仅「下节课前」这种带来源说明的截止会写，
///   如 `下节课前 · 周二 08:00 综2-B401`；普通日期留空，显示时按 `due_at` 推导。
/// - `priority`：0 低 / 1 中 / 2 高，默认中。
class Todos extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1, max: 200)();
  TextColumn get note => text().nullable()();
  IntColumn get dueAt => integer().nullable()();
  TextColumn get dueLabel => text().nullable()();
  IntColumn get priority => integer().withDefault(const Constant(1))();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
  IntColumn get doneAt => integer().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get startAt => integer().nullable()();

  @override
  List<String> get customConstraints => [
    'CHECK (priority BETWEEN 0 AND 2)',
    'CHECK (length(trim(title)) > 0)',
  ];
}
