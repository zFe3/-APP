import 'package:drift/drift.dart';

/// 今日穿搭锁定快照（R17）。
///
/// 一天最多一条：只锁「今天当前展示这一套」。快照存的是卡片与人体模型所需
/// 的完整展示数据（部件 id/名称/品类/颜色、鞋、fitLabel、时间线、提示、体感、
/// 手动标记），锁定时不重算、不覆盖当天 `outfits` 明细；跨天后按 `brief_date`
/// 自然失效。旧表（outfits / outfit_items / outfit_shoes）结构不动。
class OutfitLocks extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// 'YYYY-MM-DD'；只认当天，不锁未来/历史
  TextColumn get briefDate => text()();
  TextColumn get snapshotJson => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {briefDate},
  ];
}
