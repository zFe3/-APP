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

  group('R29 周次作用域写', () {
    const gauss = ParsedCourse(
      weekday: 1,
      startMin: 8 * 60,
      endMin: 9 * 60 + 25,
      title: '高等代数A1',
      location: '综合教学楼1-208',
    );
    const editedGauss = ParsedCourse(
      weekday: 2,
      startMin: 10 * 60,
      endMin: 11 * 60 + 35,
      title: '高等代数A1（第3周调课）',
      location: '综合教学楼2-101',
    );

    Future<ScheduleSlot> onlyRow() async => (await repo.all()).single;

    test('replaceAll 不传 weeksMask：仍按每周都上，weekFrom/weekTo 沿用默认 1/18', () async {
      await repo.replaceAll([gauss, pe]);
      final rows = await repo.all();
      expect(rows.length, 2);
      for (final r in rows) {
        expect(r.weeksMask, 0, reason: r.title);
        expect(r.weekFrom, 1, reason: r.title);
        expect(r.weekTo, 18, reason: r.title);
      }
    });

    test('replaceAll 传单周 mask：每行都写该 mask 与 weekFrom/weekTo，作息照存', () async {
      const periods = [
        PeriodTime(1, 8 * 60, 8 * 60 + 45),
        PeriodTime(2, 8 * 60 + 50, 9 * 60 + 35),
      ];
      await repo.replaceAll(
        [gauss, pe],
        periods: periods,
        weeksMask: weekBit(3),
      );
      final rows = await repo.all();
      expect(rows.length, 2);
      for (final r in rows) {
        expect(r.weeksMask, weekBit(3), reason: r.title);
        expect(r.weekFrom, 3, reason: r.title);
        expect(r.weekTo, 3, reason: r.title);
      }
      final saved = await repo.periodTimes();
      expect(
        saved.map((p) => (p.index, p.startMin, p.endMin)).toList(),
        [(1, 8 * 60, 8 * 60 + 45), (2, 8 * 60 + 50, 9 * 60 + 35)],
      );
    });

    test('replaceAll 传多周 mask：weekFrom/weekTo 取位图的最小/最大周', () async {
      await repo.replaceAll([gauss, pe], weeksMask: weeksToMask([2, 4, 6]));
      final rows = await repo.all();
      expect(rows.length, 2);
      for (final r in rows) {
        expect(r.weeksMask, weeksToMask([2, 4, 6]), reason: r.title);
        expect(r.weekFrom, 2, reason: r.title);
        expect(r.weekTo, 6, reason: r.title);
      }
    });

    test('editSlotScoped 拆第 3 周：原行 id 与其它字段不变，新行只上第 3 周', () async {
      await repo.add(gauss, fromPeriod: 2, toPeriod: 3);
      final before = await onlyRow();
      await repo.editSlotScoped(before.id, editedGauss, week: 3, maxWeek: 5);
      final rows = await repo.all();
      expect(rows.length, 2);
      final kept = rows.firstWhere((r) => r.id == before.id);
      final added = rows.firstWhere((r) => r.id != before.id);
      // 原行：只动周次三列，其它字段一字不动。
      expect(kept.weekday, gauss.weekday);
      expect(kept.startMin, gauss.startMin);
      expect(kept.endMin, gauss.endMin);
      expect(kept.title, gauss.title);
      expect(kept.locationText, gauss.location);
      expect(kept.activity, Activity.lesson);
      expect(kept.fromPeriod, 2);
      expect(kept.toPeriod, 3);
      expect(kept.enabled, isTrue);
      expect(kept.weeksMask, weeksToMask([1, 2, 4, 5]));
      expect(kept.weekFrom, 1);
      expect(kept.weekTo, 5);
      // 新行：编辑后的字段，只上第 3 周；from/to 传 null 直接存 null。
      expect(added.weekday, editedGauss.weekday);
      expect(added.startMin, editedGauss.startMin);
      expect(added.endMin, editedGauss.endMin);
      expect(added.title, editedGauss.title);
      expect(added.locationText, editedGauss.location);
      expect(added.activity, Activity.lesson);
      expect(added.fromPeriod, isNull);
      expect(added.toPeriod, isNull);
      expect(added.enabled, isTrue);
      expect(added.weeksMask, weekBit(3));
      expect(added.weekFrom, 3);
      expect(added.weekTo, 3);
    });

    test('editSlotScoped 拆第 1 周：原行先让出 weekFrom=2，新行插第 1 周不撞键', () async {
      await repo.add(gauss);
      final before = await onlyRow();
      // 同 weekday/startMin/title：只有 weekFrom 能避让，验证「先改原行再插新行」。
      const sameSlotNewRoom = ParsedCourse(
        weekday: 1,
        startMin: 8 * 60,
        endMin: 9 * 60 + 25,
        title: '高等代数A1',
        location: '综合教学楼3-305',
      );
      await repo.editSlotScoped(
        before.id,
        sameSlotNewRoom,
        fromPeriod: 1,
        toPeriod: 2,
        week: 1,
        maxWeek: 5,
      );
      final rows = await repo.all();
      expect(rows.length, 2);
      final kept = rows.firstWhere((r) => r.id == before.id);
      final added = rows.firstWhere((r) => r.id != before.id);
      expect(kept.weeksMask, weeksToMask([2, 3, 4, 5]));
      expect(kept.weekFrom, 2);
      expect(kept.weekTo, 5);
      expect(kept.title, '高等代数A1');
      expect(kept.locationText, '综合教学楼1-208');
      expect(kept.fromPeriod, isNull);
      expect(kept.toPeriod, isNull);
      expect(added.title, '高等代数A1');
      expect(added.weekday, 1);
      expect(added.startMin, 8 * 60);
      expect(added.locationText, '综合教学楼3-305');
      expect(added.fromPeriod, 1);
      expect(added.toPeriod, 2);
      expect(added.weeksMask, weekBit(1));
      expect(added.weekFrom, 1);
      expect(added.weekTo, 1);
    });

    test('editSlotScoped maxWeek=1 退化：不拆行，原行改成只上第 1 周；null 的 from/to 保持原值', () async {
      await repo.add(gauss, fromPeriod: 2, toPeriod: 3);
      final before = await onlyRow();
      await repo.editSlotScoped(
        before.id,
        editedGauss,
        fromPeriod: 4,
        toPeriod: 5,
        week: 1,
        maxWeek: 1,
      );
      var rows = await repo.all();
      expect(rows.length, 1);
      var row = rows.single;
      expect(row.id, before.id);
      expect(row.weekday, editedGauss.weekday);
      expect(row.startMin, editedGauss.startMin);
      expect(row.endMin, editedGauss.endMin);
      expect(row.title, editedGauss.title);
      expect(row.locationText, editedGauss.location);
      expect(row.activity, Activity.lesson);
      expect(row.fromPeriod, 4);
      expect(row.toPeriod, 5);
      expect(row.weeksMask, weekBit(1));
      expect(row.weekFrom, 1);
      expect(row.weekTo, 1);
      // 再改一次、fromPeriod/toPeriod 传 null：语义同 update，保留原值不动。
      await repo.editSlotScoped(before.id, gauss, week: 1, maxWeek: 1);
      rows = await repo.all();
      expect(rows.length, 1);
      row = rows.single;
      expect(row.id, before.id);
      expect(row.weekday, gauss.weekday);
      expect(row.title, gauss.title);
      expect(row.locationText, gauss.location);
      expect(row.fromPeriod, 4);
      expect(row.toPeriod, 5);
      expect(row.weeksMask, weekBit(1));
      expect(row.weekFrom, 1);
      expect(row.weekTo, 1);
      // 原行不存在：抛 StateError 交给调用方兜底，不新建行。
      await expectLater(
        repo.editSlotScoped(999999, gauss, week: 1, maxWeek: 5),
        throwsA(isA<StateError>()),
      );
      expect((await repo.all()).length, 1);
    });

    test('editSlotScoped 撞唯一键：抛错并回滚，原行与既有行都不留脏数据', () async {
      const conflict = ParsedCourse(
        weekday: 1,
        startMin: 8 * 60,
        endMin: 9 * 60 + 25,
        title: '冲突课',
        location: '一教101',
      );
      await repo.replaceAllDetailed(
        slots: [
          TimetableSlotDraft(
            course: conflict,
            weeksMask: 0,
            weekFrom: 1,
            weekTo: 18,
          ),
          TimetableSlotDraft(
            course: conflict,
            weeksMask: weeksToMask([2, 3, 4, 5]),
            weekFrom: 2,
            weekTo: 5,
          ),
        ],
      );
      final seeded = await repo.all();
      expect(seeded.length, 2);
      final a = seeded.firstWhere((r) => r.weekFrom == 1);
      final b = seeded.firstWhere((r) => r.weekFrom == 2);
      // A 改第 1 周时原行 weekFrom 要从 1 挪到 2，正好撞上同名的 B。
      await expectLater(
        repo.editSlotScoped(
          a.id,
          const ParsedCourse(
            weekday: 1,
            startMin: 8 * 60,
            endMin: 9 * 60 + 25,
            title: '冲突课B',
            location: '一教101',
          ),
          week: 1,
          maxWeek: 5,
        ),
        throwsA(anything),
      );
      final after = await repo.all();
      expect(after.length, 2);
      final a2 = after.firstWhere((r) => r.id == a.id);
      final b2 = after.firstWhere((r) => r.id == b.id);
      expect(a2.weeksMask, 0);
      expect(a2.weekFrom, 1);
      expect(a2.weekTo, 18);
      expect(a2.title, '冲突课');
      expect(a2.locationText, '一教101');
      expect(b2.weeksMask, weeksToMask([2, 3, 4, 5]));
      expect(b2.weekFrom, 2);
      expect(b2.weekTo, 5);
      expect(b2.title, '冲突课');
    });

    test('removeSlotScoped 删第 3 周（maxWeek=5）：留一行，mask 去掉该周、weekFrom/weekTo 收紧', () async {
      await repo.add(gauss);
      final before = await onlyRow();
      await repo.removeSlotScoped(before.id, week: 3, maxWeek: 5);
      final rows = await repo.all();
      expect(rows.length, 1);
      final row = rows.single;
      expect(row.id, before.id);
      expect(row.weeksMask, weeksToMask([1, 2, 4, 5]));
      expect(row.weekFrom, 1);
      expect(row.weekTo, 5);
      // 其它字段不动。
      expect(row.weekday, gauss.weekday);
      expect(row.startMin, gauss.startMin);
      expect(row.endMin, gauss.endMin);
      expect(row.title, gauss.title);
      expect(row.locationText, gauss.location);
      expect(row.activity, Activity.lesson);
      expect(row.fromPeriod, isNull);
      expect(row.toPeriod, isNull);
      expect(row.enabled, isTrue);
    });

    test('removeSlotScoped 删第 1 周 / 删末周：weekFrom、weekTo 跟着剩余周收紧', () async {
      await repo.add(gauss);
      await repo.removeSlotScoped((await onlyRow()).id, week: 1, maxWeek: 5);
      var rows = await repo.all();
      expect(rows.length, 1);
      expect(rows.single.weeksMask, weeksToMask([2, 3, 4, 5]));
      expect(rows.single.weekFrom, 2);
      expect(rows.single.weekTo, 5);

      await repo.replaceAll([gauss]);
      await repo.removeSlotScoped((await onlyRow()).id, week: 5, maxWeek: 5);
      rows = await repo.all();
      expect(rows.length, 1);
      expect(rows.single.weeksMask, weeksToMask([1, 2, 3, 4]));
      expect(rows.single.weekFrom, 1);
      expect(rows.single.weekTo, 4);
    });

    test('removeSlotScoped maxWeek=1 删整行；maxWeek=2 删第 1 周后只剩第 2 周', () async {
      await repo.add(gauss);
      await repo.removeSlotScoped((await onlyRow()).id, week: 1, maxWeek: 1);
      expect(await repo.all(), isEmpty);

      await repo.replaceAll([gauss]);
      await repo.removeSlotScoped((await onlyRow()).id, week: 1, maxWeek: 2);
      final rows = await repo.all();
      expect(rows.length, 1);
      expect(rows.single.weeksMask, weekBit(2));
      expect(rows.single.weekFrom, 2);
      expect(rows.single.weekTo, 2);
    });

    test('非 0 mask 行的兜底：editSlotScoped 按原集合拆、removeSlotScoped 整条删', () async {
      await repo.replaceAllDetailed(
        slots: [
          TimetableSlotDraft(
            course: gauss,
            weeksMask: weeksToMask([2, 4]),
            weekFrom: 2,
            weekTo: 4,
          ),
        ],
      );
      final seeded = await onlyRow();
      // 防御：非 0 行被作用域编辑时按它自己的集合拆，不会扩成「1..maxWeek 除 W」。
      await repo.editSlotScoped(seeded.id, editedGauss, week: 2, maxWeek: 5);
      final afterEdit = await repo.all();
      expect(afterEdit.length, 2);
      final kept = afterEdit.firstWhere((r) => r.id == seeded.id);
      final added = afterEdit.firstWhere((r) => r.id != seeded.id);
      expect(kept.weeksMask, weeksToMask([4]));
      expect(kept.weekFrom, 4);
      expect(kept.weekTo, 4);
      expect(kept.title, gauss.title);
      expect(kept.locationText, gauss.location);
      expect(added.weeksMask, weekBit(2));
      expect(added.weekFrom, 2);
      expect(added.weekTo, 2);
      expect(added.title, editedGauss.title);
      // 带具体周次的行被作用域删除时整条删，不做「只删当周」。
      await repo.removeSlotScoped(added.id, week: 2, maxWeek: 5);
      final left = await repo.all();
      expect(left.length, 1);
      expect(left.single.id, seeded.id);
      expect(left.single.weeksMask, weeksToMask([4]));
      expect(left.single.weekFrom, 4);
      expect(left.single.weekTo, 4);
    });

    test('add：mask=0 仍用默认 1/18；传单周或多周 mask 时 weekFrom/weekTo 跟到位图首尾', () async {
      await repo.add(pe);
      final legacy = await onlyRow();
      expect(legacy.weeksMask, 0);
      expect(legacy.weekFrom, 1);
      expect(legacy.weekTo, 18);

      await repo.add(gauss, weeksMask: weekBit(3));
      final single = (await repo.all()).firstWhere((r) => r.title == gauss.title);
      expect(single.weeksMask, weekBit(3));
      expect(single.weekFrom, 3);
      expect(single.weekTo, 3);

      await repo.add(
        const ParsedCourse(
          weekday: 2,
          startMin: 10 * 60,
          endMin: 11 * 60,
          title: '多周课',
        ),
        weeksMask: weeksToMask([2, 4, 6]),
      );
      final multi = (await repo.all()).firstWhere((r) => r.title == '多周课');
      expect(multi.weeksMask, weeksToMask([2, 4, 6]));
      expect(multi.weekFrom, 2);
      expect(multi.weekTo, 6);
    });
  });
}
