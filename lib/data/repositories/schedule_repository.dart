import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/constants/enums.dart';
import '../../domain/timetable/course_parser.dart';
import '../../domain/timetable/period_times.dart';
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
  ///
  /// [periods] 是这张图左侧写着的作息时间；传了就连同课程一起存，
  /// 课表格子左边按它显示。
  ///
  /// 传空表示这张图没写时间：**把旧作息一起清掉**，回到本机默认作息（08:00）。
  /// 之前保留旧作息会让「先导带时间的图、再导不带时间的图」时课程按旧作息
  /// 反推节次，显示错位（08:00 起的 4 节大课被算成 1–3 节）。
  Future<void> replaceAll(
    List<ParsedCourse> courses, {
    List<PeriodTime> periods = const [],
  }) async {
    await _db.transaction(() async {
      await _db.delete(_db.scheduleSlots).go();
      for (final c in courses) {
        await _insert(c);
      }
      await _writePeriods(periods);
    });
  }

  /// 本机存的作息（导入时从截图左侧读到的）。
  Future<List<PeriodTime>> periodTimes() async {
    final row = await (_db.select(_db.timetablePrefs)
          ..where((t) => t.id.equals(1)))
        .getSingleOrNull();
    if (row == null) return const [];
    try {
      final decoded = jsonDecode(row.periodsJson);
      if (decoded is! List) return const [];
      final out = <PeriodTime>[];
      for (final e in decoded) {
        if (e is! Map) continue;
        final i = e['i'];
        final s = e['s'];
        final en = e['e'];
        if (i is int && s is int && en is int) out.add(PeriodTime(i, s, en));
      }
      out.sort((a, b) => a.index.compareTo(b.index));
      return out;
    } catch (_) {
      return const [];
    }
  }

  Future<void> savePeriodTimes(List<PeriodTime> periods) => _writePeriods(periods);

  Future<void> _writePeriods(List<PeriodTime> periods) async {
    final json = jsonEncode([
      for (final p in periods) {'i': p.index, 's': p.startMin, 'e': p.endMin},
    ]);
    await _db.into(_db.timetablePrefs).insertOnConflictUpdate(
          TimetablePrefsCompanion.insert(
            id: const Value(1),
            periodsJson: Value(json),
            updatedAt: DateTime.now(),
          ),
        );
  }

  Future<void> add(ParsedCourse c) => _insert(c);

  /// 改一门课的周几/节次/课名/地点。体育课的身份由课名重新判定，
  /// 所以改名成「体育…」会自动变成体育课，改掉也会退回普通课。
  Future<void> update(int id, ParsedCourse c) =>
      (_db.update(_db.scheduleSlots)..where((t) => t.id.equals(id))).write(
        ScheduleSlotsCompanion(
          weekday: Value(c.weekday),
          startMin: Value(c.startMin),
          endMin: Value(c.endMin),
          title: Value(c.title),
          activity: Value(c.isPe ? Activity.pe : Activity.lesson),
          locationText: Value(c.location.isEmpty ? null : c.location),
        ),
      );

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
