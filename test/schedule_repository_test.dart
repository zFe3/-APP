import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/schedule_repository.dart';
import 'package:student_overview/domain/timetable/course_parser.dart';
import 'package:student_overview/domain/timetable/period_times.dart';
import 'package:student_overview/domain/timetable/timetable_entry.dart';
import 'package:student_overview/domain/timetable/week_mask.dart';

void main() {
  late AppDatabase db;
  late ScheduleRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = ScheduleRepository(db);
  });

  tearDown(() => db.close());

  const pe = ParsedCourse(
    weekday: 3,
    startMin: 13 * 60 + 30,
    endMin: 15 * 60 + 5,
    title: '体育一基础1',
    location: '体育中心田径场',
  );
  const math = ParsedCourse(
    weekday: 3,
    startMin: 8 * 60,
    endMin: 9 * 60 + 35,
    title: '高等代数A1',
    location: '综合教学楼1-208',
  );

  group('课表落库', () {
    test('整表替换后再读，顺序按周几和开始时间', () async {
      await repo.replaceAll([pe, math]);
      final rows = await repo.all();
      expect(rows.length, 2);
      expect(rows.first.title, '高等代数A1');
      expect(rows.first.startMin, 8 * 60);
      expect(rows.last.activity, Activity.pe);
      expect(rows.last.locationText, '体育中心田径场');
    });

    test('再导入一次不会留下同名旧行', () async {
      await repo.replaceAll([math, pe]);
      await repo.replaceAll([math]);
      final rows = await repo.all();
      expect(rows.length, 1);
      expect(rows.single.title, '高等代数A1');
    });

    test('单条删除只删那一条', () async {
      await repo.replaceAll([math, pe]);
      final rows = await repo.all();
      await repo.remove(rows.first.id);
      final left = await repo.all();
      expect(left.single.title, '体育一基础1');
    });

    test('清空', () async {
      await repo.replaceAll([math]);
      await repo.clear();
      expect(await repo.all(), isEmpty);
    });

    test('导入不带时间的图会清掉旧作息，显示回到默认作息', () async {
      await repo.savePeriodTimes(const [
        PeriodTime(1, 8 * 60 + 45, 9 * 60 + 30),
        PeriodTime(2, 9 * 60 + 40, 10 * 60 + 25),
      ]);
      expect((await repo.periodTimes()).length, 2);
      // 新图左侧没有时间 → 旧作息不能留着污染节次换算
      await repo.replaceAll([math]);
      expect(await repo.periodTimes(), isEmpty);
    });
  });

  group('从课表判断今天有没有体育课', () {
    Future<List<ScheduleSlot>> seed() async {
      await repo.replaceAll([math, pe]);
      return repo.all();
    }

    test('周三有体育课，地点是田径场 → 室外', () async {
      final slots = await seed();
      final venue = peVenueFor(slots, DateTime(2026, 12, 9)); // 周三
      expect(venue, PeVenue.outdoor);
    });

    test('地点写成体育馆 → 室内', () async {
      await repo.replaceAll([
        const ParsedCourse(
          weekday: 3,
          startMin: 13 * 60 + 30,
          endMin: 15 * 60 + 5,
          title: '体育一基础1',
          location: '刘长春体育馆',
        ),
      ]);
      final slots = await repo.all();
      final venue = peVenueFor(slots, DateTime(2026, 12, 9));
      expect(venue, PeVenue.indoor);
    });

    test('周四没有体育课 → null', () async {
      final slots = await seed();
      expect(peVenueFor(slots, DateTime(2026, 12, 10)), isNull); // 周四
    });

    test('地点没写出来时按室外处理（多数学校体育课在操场）', () async {
      await repo.replaceAll([
        const ParsedCourse(
          weekday: 1,
          startMin: 8 * 60,
          endMin: 9 * 60 + 35,
          title: '体育一基础1',
        ),
      ]);
      final slots = await repo.all();
      expect(peVenueFor(slots, DateTime(2026, 12, 7)), PeVenue.outdoor); // 周一
    });
  });

  group('体育课按周次判断（R8 W1）', () {
    // 周三的体育课只在 4–15 周上；2026-12-09 是周三。
    const pe4to15 = ParsedCourse(
      weekday: 3,
      startMin: 13 * 60 + 30,
      endMin: 15 * 60 + 5,
      title: '体育一基础1',
      location: '体育中心田径场',
    );
    final wednesday = DateTime(2026, 12, 9);

    Future<List<ScheduleSlot>> seedMasked() async {
      await repo.replaceAllDetailed(
        slots: [
          TimetableSlotDraft(
            course: pe4to15,
            weeksMask: weeksToMask([for (var w = 4; w <= 15; w++) w]),
            fromPeriod: 5,
            toPeriod: 6,
          ),
        ],
        semesterStart: '2026-08-31',
        maxWeek: 19,
      );
      return repo.all();
    }

    test('第 3 周不算有体育课，第 4 周算', () async {
      final slots = await seedMasked();
      expect(peVenueFor(slots, wednesday, week: 3), isNull);
      expect(peVenueFor(slots, wednesday, week: 4), PeVenue.outdoor);
    });

    test('第 15 周仍在范围内，第 16 周不算', () async {
      final slots = await seedMasked();
      expect(peVenueFor(slots, wednesday, week: 15), PeVenue.outdoor);
      expect(peVenueFor(slots, wednesday, week: 16), isNull);
    });

    test('截图导入的体育课（weeksMask=0）任何周都算', () async {
      await repo.replaceAll([pe4to15]);
      final slots = await repo.all();
      expect(peVenueFor(slots, wednesday, week: 1), PeVenue.outdoor);
      expect(peVenueFor(slots, wednesday, week: 3), PeVenue.outdoor);
      expect(peVenueFor(slots, wednesday, week: 19), PeVenue.outdoor);
      // 没有开学日时不猜周次，旧数据（mask=0）照样显示。
      expect(peVenueFor(slots, wednesday), PeVenue.outdoor);
    });

    test('没有开学日（week=null）时不把带周次限制的课算成今天有', () async {
      final slots = await seedMasked();
      expect(peVenueFor(slots, wednesday), isNull,
          reason: '不知道今天第几周，就不能用带 weeksMask 的课判断');
    });
  });
}
