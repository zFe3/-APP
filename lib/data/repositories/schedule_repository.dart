import 'package:drift/drift.dart';

import '../../core/constants/enums.dart';
import '../../domain/timetable/course_parser.dart';
import '../db/app_database.dart';

/// 课表落库。
///
/// 课表不是「一学期编辑一次」的数据，而是**导入一次、平时只读**：所以这里
/// 只做整表替换 + 单条增删，不做版本管理。同名同节次的旧行会被整表清掉，
/// 免得同一门课出现两份。
class ScheduleRepository {
  ScheduleRepository(this._db);

  final AppDatabase _db;

  Future<List<ScheduleSlot>> all() {
    final q = _db.select(_db.scheduleSlots)
      ..orderBy([
        (t) => OrderingTerm(expression: t.weekday),
        (t) => OrderingTerm(expression: t.startMin),
      ]);
    return q.get();
  }

  /// 用识别结果整表替换。
  Future<void> replaceAll(List<ParsedCourse> courses) async {
    await _db.transaction(() async {
      await _db.delete(_db.scheduleSlots).go();
      for (final c in courses) {
        await _insert(c);
      }
    });
  }

  Future<void> add(ParsedCourse c) => _insert(c);

  Future<void> remove(int id) =>
      (_db.delete(_db.scheduleSlots)..where((t) => t.id.equals(id))).go();

  Future<void> clear() => _db.delete(_db.scheduleSlots).go();

  Future<int> _insert(ParsedCourse c) => _db.into(_db.scheduleSlots).insert(
        ScheduleSlotsCompanion.insert(
          weekday: c.weekday,
          startMin: c.startMin,
          endMin: c.endMin,
          title: c.title,
          activity: Value(c.isPe ? Activity.pe : Activity.lesson),
          locationText: Value(c.location.isEmpty ? null : c.location),
        ),
      );
}

/// 今天有体育课吗？在哪上？
///
/// 有课表就按课表判断：一门「体育」课，地点里带操场/田径场就是室外，
/// 带馆/风雨就是室内；地点看不出来时按「多数学校体育课在室外」猜室外，
/// 但首页仍然可以一键改。
PeVenue? peVenueFor(List<ScheduleSlot> slots, DateTime day) {
  final today = day.weekday;
  final pe = slots.where(
    (s) => s.weekday == today && s.enabled && s.activity == Activity.pe,
  );
  if (pe.isEmpty) return null;
  final text = pe.map((s) => s.locationText ?? '').join(' ');
  if (text.isEmpty) return PeVenue.outdoor;

  const outdoor = ['操场', '田径', '球场', '运动场', '室外', '游泳池', '体育中心'];
  if (outdoor.any(text.contains)) return PeVenue.outdoor;
  const indoor = ['体育馆', '馆', '风雨', '室内', '健身'];
  if (indoor.any(text.contains)) return PeVenue.indoor;
  return PeVenue.outdoor;
}
