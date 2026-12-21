import '../core/constants/enums.dart';

/// 默认晾干天数：洗完当天 + 2 天，到第 3 天（日期上 +2）的 00:00 起可穿。
const int kDefaultDryDays = 2;
const int kMinDryDays = 1;
const int kMaxDryDays = 7;

/// 把落库的晾干天数规整到 1–7；NULL 用默认 2 天。
int effectiveDryDays(int? dryDays) {
  if (dryDays == null) return kDefaultDryDays;
  return dryDays.clamp(kMinDryDays, kMaxDryDays);
}

/// 只取日期部分，避免小时/分钟参与「按天」结算。
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// 可穿日 = 洗完日 + N 天（按日历日，不用小时数）。
///
/// 例：12-21 20:00 洗完、N=2 → 12-23 00:00 起可穿；
/// 12-22 23:59 仍是「还剩 1 天」，12-23 00:00 到期。
DateTime dryDueDate(DateTime doneAt, {int? dryDays}) {
  final day = dateOnly(doneAt);
  return DateTime(day.year, day.month, day.day + effectiveDryDays(dryDays));
}

/// 距离可穿日还有几个日历日；到期当天及之后返回 0。
int dryDaysRemaining(DateTime now, DateTime doneAt, {int? dryDays}) {
  final due = dryDueDate(doneAt, dryDays: dryDays);
  // 用 UTC 的「日期零点」相减，避开夏令时/本地时区造成的 23/25 小时差。
  final diff = DateTime.utc(
    due.year,
    due.month,
    due.day,
  ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
  return diff < 0 ? 0 : diff;
}

/// 按日期比较：today >= 洗完日 + N 天 → 到期。
bool isDryDue(DateTime now, DateTime doneAt, {int? dryDays}) =>
    dryDaysRemaining(now, doneAt, dryDays: dryDays) == 0;

/// 晾晒中的倒计时文案：还剩 N 天 / 今天可穿。
String dryCountdownLabel(DateTime now, DateTime doneAt, {int? dryDays}) {
  final remaining = dryDaysRemaining(now, doneAt, dryDays: dryDays);
  return remaining == 0 ? '今天可穿' : '还剩 $remaining 天';
}

enum LaundryKind { clothing, shoe }

/// 一件在脏衣篓里的东西（衣或鞋）。拖拽和页面操作都用它定位。
class LaundryRef {
  const LaundryRef({required this.kind, required this.id, required this.name});

  final LaundryKind kind;
  final int id;
  final String name;

  @override
  bool operator ==(Object other) =>
      other is LaundryRef && other.kind == kind && other.id == id;

  @override
  int get hashCode => Object.hash(kind, id);

  @override
  String toString() => '${kind.name}#$id($name)';
}

/// 从领域对象 id（`c12` / `s3`）构造脏衣篓引用；内置配件（`acc-*`）没有
/// 数据库行，返回 null，不能拖进脏衣篓。
LaundryRef? laundryRefFromWornId(String domainId, String name) {
  if (domainId.length < 2) return null;
  final kind = switch (domainId[0]) {
    'c' => LaundryKind.clothing,
    's' => LaundryKind.shoe,
    _ => null,
  };
  if (kind == null) return null;
  final id = int.tryParse(domainId.substring(1));
  if (id == null) return null;
  return LaundryRef(kind: kind, id: id, name: name);
}

/// 脏衣篓里的一件（来自数据库行，供页面展示与操作）。
class LaundryItem {
  const LaundryItem({
    required this.kind,
    required this.id,
    required this.name,
    required this.laundryDoneAt,
    required this.dryDays,
    this.layerRole,
    this.shoeCategory,
  });

  final LaundryKind kind;
  final int id;
  final String name;

  /// NULL = 清洗中；非空 = 已洗完、晾晒中。
  final DateTime? laundryDoneAt;

  /// NULL = 默认 2 天。
  final int? dryDays;

  final LayerRole? layerRole;
  final ShoeCategory? shoeCategory;

  bool get isCleaning => laundryDoneAt == null;
  bool get isDrying => laundryDoneAt != null;

  LaundryRef get ref => LaundryRef(kind: kind, id: id, name: name);

  DateTime? get dueDate => laundryDoneAt == null
      ? null
      : dryDueDate(laundryDoneAt!, dryDays: dryDays);

  int remainingDays(DateTime now) => laundryDoneAt == null
      ? 0
      : dryDaysRemaining(now, laundryDoneAt!, dryDays: dryDays);

  String countdownLabel(DateTime now) => laundryDoneAt == null
      ? '清洗中'
      : dryCountdownLabel(now, laundryDoneAt!, dryDays: dryDays);
}
