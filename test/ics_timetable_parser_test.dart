import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/domain/timetable/ics_timetable_parser.dart';
import 'package:student_overview/domain/timetable/period_times.dart';

const _semesterStart = '2026-08-31';

String _fixture() => File('test/fixtures/other_school.ics').readAsStringSync();

/// 一个 VEVENT 块（行之间用 CRLF）。
String _event(List<String> lines) =>
    <String>['BEGIN:VEVENT', ...lines, 'END:VEVENT'].join('\r\n');

/// 用若干 VEVENT 拼一份最小可用的日历（CRLF 行尾）。
String _ics(List<String> events) => <String>[
  'BEGIN:VCALENDAR',
  'VERSION:2.0',
  'PRODID:-//test//ics timetable//CN',
  ...events,
  'END:VCALENDAR',
].join('\r\n');

void main() {
  test('fixture：另一所学校的 ICS 全量解析（课程顺序、sessions、周次、skipped、开学日）', () {
    final logs = <String>[];
    final raw = _fixture();
    final table = parseIcsTimetable(
      raw,
      semesterStart: _semesterStart,
      log: logs.add,
    );

    expect(table.semesterStart, _semesterStart);
    expect(table.weeks, [for (var w = 1; w <= 16; w++) w]);

    // 课程按「第一次出现」的先后编号（fixture 里事件本身也按首课时间排列）。
    expect(table.courses.map((c) => c.name).toList(), [
      '高等数学A(上) 理工类',
      '线性代数',
      '大学英语（听说）',
      '程序设计基础',
      '大学物理(下)',
    ]);
    expect(table.courses.map((c) => c.note).toList(), [1, 2, 3, 4, 5]);
    expect(table.courses.every((c) => c.credits == ''), isTrue);

    // 高等数学A(上) 理工类：TZID=Asia/Shanghai，周一 1–2 节，1–16 周（COUNT=16）。
    final math = table.courses[0];
    expect(math.sessions.length, 1);
    expect(math.sessions.single.day, 1);
    expect(math.sessions.single.startPeriod, 1);
    expect(math.sessions.single.endPeriod, 2);
    expect(math.sessions.single.room, '主楼A-201');
    expect(math.sessions.single.weeks, {for (var w = 1; w <= 16; w++) w});

    // 线性代数：单周（INTERVAL=2 从第 1 周起），周二 3–4 节，UNTIL 为本地时间。
    final algebra = table.courses[1];
    expect(algebra.sessions.length, 1);
    expect(algebra.sessions.single.day, 2);
    expect(algebra.sessions.single.startPeriod, 3);
    expect(algebra.sessions.single.endPeriod, 4);
    expect(algebra.sessions.single.room, '西区B-108');
    expect(algebra.sessions.single.weeks, {1, 3, 5, 7, 9, 11, 13});

    // 大学英语（听说）：一周两次（BYDAY=TU,TH），周二/周四 5–6 节，1–8 周，缺 LOCATION。
    final english = table.courses[2];
    expect(english.sessions.length, 2);
    expect(english.sessions.map((s) => s.day).toList(), [2, 4]);
    for (final s in english.sessions) {
      expect(s.startPeriod, 5);
      expect(s.endPeriod, 6);
      expect(s.room, '');
      expect(s.weeks, {1, 2, 3, 4, 5, 6, 7, 8});
    }

    // 程序设计基础：周五 7–8 节，DURATION 生效，UNTIL 为纯日期（2026-10-16 当天有效）。
    final programming = table.courses[3];
    expect(programming.sessions.length, 1);
    expect(programming.sessions.single.day, 5);
    expect(programming.sessions.single.startPeriod, 7);
    expect(programming.sessions.single.endPeriod, 8);
    expect(programming.sessions.single.room, '机房302');
    expect(programming.sessions.single.weeks, {1, 2, 3, 4, 5, 6, 7});

    // 大学物理(下)：双周（从第 2 周起），UTC 05:30Z 换算成本地 13:30 = 第 5–6 节。
    final physics = table.courses[4];
    expect(physics.sessions.length, 1);
    expect(physics.sessions.single.day, 3);
    expect(physics.sessions.single.startPeriod, 5);
    expect(physics.sessions.single.endPeriod, 6);
    expect(physics.sessions.single.room, '三教305');
    expect(physics.sessions.single.weeks, {2, 4, 6, 8, 10, 12, 14, 16});

    // 日历层的 occurrence：5 门课共 54 次，另有 1 个全天事件被跳过。
    final calendar = parseIcsCalendar(raw, log: logs.add);
    expect(calendar.skipped, 1);
    expect(calendar.occurrences.length, 54);
    expect(logs.any((m) => m.contains('全天事件') && m.contains('国庆节放假')), isTrue);
    final physicsFirst = calendar.occurrences.firstWhere(
      (o) => o.summary == '大学物理(下)',
    );
    expect(physicsFirst.startLocal, DateTime(2026, 9, 9, 13, 30));
    expect(physicsFirst.endLocal, DateTime(2026, 9, 9, 15, 10));

    // DESCRIPTION / ATTENDEE 里的教师姓名等不进日志、不进课表。
    expect(logs.any((m) => m.contains('李老师')), isFalse);
    expect(table.courses.any((c) => c.name.contains('李老师')), isFalse);
  });

  test('时区换算：TZID=Asia/Shanghai、Asia/Tokyo、UTC Z 都落到本地 13:30（第 5–6 节）；floating 与未知 TZID 按本地时间兜底并写日志', () {
    final logs = <String>[];
    final raw = _ics([
      _event([
        'SUMMARY:上海时区',
        'DTSTART;TZID=Asia/Shanghai:20260901T133000',
        'DTEND;TZID=Asia/Shanghai:20260901T150500',
      ]),
      _event([
        'SUMMARY:东京时区',
        'DTSTART;TZID="Asia/Tokyo":20260901T143000',
        'DTEND;TZID="Asia/Tokyo":20260901T160500',
      ]),
      _event([
        'SUMMARY:UTC 时间',
        'DTSTART:20260901T053000Z',
        'DTEND:20260901T070500Z',
      ]),
      _event([
        'SUMMARY:本地浮动时间',
        'DTSTART:20260901T133000',
        'DTEND:20260901T150500',
      ]),
      _event([
        'SUMMARY:未知时区',
        'DTSTART;TZID=Europe/Atlantis:20260901T090000',
        'DTEND;TZID=Europe/Atlantis:20260901T104000',
      ]),
    ]);
    final calendar = parseIcsCalendar(raw, log: logs.add);
    expect(calendar.occurrences.length, 5);
    final byName = {for (final o in calendar.occurrences) o.summary: o};

    // 上海 13:30、东京 14:30（UTC+9）、UTC 05:30Z、无时区的 floating 13:30
    // 都等于本地（+8）13:30。若把 UTC 墙上时间直接当本地 05:30，或把东京
    // 14:30 当本地 14:30，都会落到别的节次。
    for (final name in ['上海时区', '东京时区', 'UTC 时间', '本地浮动时间']) {
      final o = byName[name]!;
      expect(o.startLocal, DateTime(2026, 9, 1, 13, 30), reason: name);
      expect(o.endLocal, DateTime(2026, 9, 1, 15, 5), reason: name);
    }
    expect(byName['上海时区']!.startLocal.isUtc, isFalse);
    expect(byName['UTC 时间']!.startLocal.isUtc, isFalse);

    // 不认识的时区：不崩，按本机墙上时间 09:00–10:40 处理，并写一条日志。
    final unknown = byName['未知时区']!;
    expect(unknown.startLocal, DateTime(2026, 9, 1, 9, 0));
    expect(unknown.endLocal, DateTime(2026, 9, 1, 10, 40));
    expect(
      logs
          .where((m) => m.contains('Europe/Atlantis') && m.contains('时区'))
          .length,
      1,
      reason: '同一未知时区只提示一次',
    );

    final table = buildIcsTimetable(calendar, semesterStart: _semesterStart);
    for (final name in ['上海时区', '东京时区', 'UTC 时间', '本地浮动时间']) {
      final session = table.courses
          .firstWhere((c) => c.name == name)
          .sessions
          .single;
      expect(session.day, 2, reason: name);
      expect(session.startPeriod, 5, reason: name);
      expect(session.endPeriod, 6, reason: name);
      expect(session.weeks, {1}, reason: name);
    }
    final unknownSession = table.courses
        .firstWhere((c) => c.name == '未知时区')
        .sessions
        .single;
    expect(unknownSession.startPeriod, 2); // 09:00 在第 2 节里
    expect(unknownSession.endPeriod, 3); // 10:40 在第 3 节里

    // 其余常用时区别名：+8 的 13:30、+9（首尔）的 14:30、UTC 的 05:30Z
    // 都应换算成本地 13:30–15:05。
    const aliases = <(String, String, String)>[
      ('Asia/Chongqing', '20260901T133000', '20260901T150500'),
      ('Asia/Harbin', '20260901T133000', '20260901T150500'),
      ('Asia/Hong_Kong', '20260901T133000', '20260901T150500'),
      ('Asia/Macau', '20260901T133000', '20260901T150500'),
      ('Asia/Taipei', '20260901T133000', '20260901T150500'),
      ('Asia/Singapore', '20260901T133000', '20260901T150500'),
      ('PRC', '20260901T133000', '20260901T150500'),
      ('China Standard Time', '20260901T133000', '20260901T150500'),
      ('Etc/GMT-8', '20260901T133000', '20260901T150500'),
      ('Asia/Seoul', '20260901T143000', '20260901T160500'),
      ('UTC', '20260901T053000Z', '20260901T070500Z'),
      ('GMT', '20260901T053000Z', '20260901T070500Z'),
      ('Etc/UTC', '20260901T053000Z', '20260901T070500Z'),
    ];
    for (final (tz, startValue, endValue) in aliases) {
      final aliasCalendar = parseIcsCalendar(
        _ics([
          _event([
            'SUMMARY:时区别名',
            'DTSTART;TZID=$tz:$startValue',
            'DTEND;TZID=$tz:$endValue',
          ]),
        ]),
        log: logs.add,
      );
      final o = aliasCalendar.occurrences.single;
      expect(o.startLocal, DateTime(2026, 9, 1, 13, 30), reason: tz);
      expect(o.endLocal, DateTime(2026, 9, 1, 15, 5), reason: tz);
    }
    expect(logs.where((m) => m.contains('暂不认识')).length, 1);
  });

  test('RFC 5545 折行：CRLF+空格折开的 SUMMARY、CRLF+tab 折开的 LOCATION 都能完整还原', () {
    final raw = [
      'BEGIN:VCALENDAR',
      'VERSION:2.0',
      'BEGIN:VEVENT',
      'SUMMARY:高等数学A(上)',
      '  理工类',
      'DTSTART;TZID=Asia/Shanghai:20260901T080000',
      'DTEND;TZID=Asia/Shanghai:20260901T094000',
      'LOCATION:主楼A-201',
      '\t东侧',
      'END:VEVENT',
      'END:VCALENDAR',
    ].join('\r\n');
    final calendar = parseIcsCalendar(raw);
    expect(calendar.occurrences.length, 1);
    final o = calendar.occurrences.single;
    expect(o.summary, '高等数学A(上) 理工类');
    expect(o.location, '主楼A-201东侧');

    final table = buildIcsTimetable(calendar, semesterStart: _semesterStart);
    expect(table.courses.single.name, '高等数学A(上) 理工类');
    expect(table.courses.single.sessions.single.room, '主楼A-201东侧');
  });

  test('兼容 \\r / \\n 行尾与小写属性名，并按 ICS 规则反转义 \\, \\; \\n \\N \\\\', () {
    final raw = [
      'BEGIN:VCALENDAR',
      'VERSION:2.0',
      'BEGIN:VEVENT',
      r'SUMMARY: 体育\,篮球\;二班\\A\n选项 ',
      r'LOCATION:体育馆\N一楼\, 东侧',
      'DTSTART;TZID=Asia/Shanghai:20260902T080000',
      'DTEND;TZID=Asia/Shanghai:20260902T084500',
      'END:VEVENT',
      'END:VCALENDAR',
    ].join('\r');
    final calendar = parseIcsCalendar(raw);
    expect(calendar.occurrences.length, 1);
    final o = calendar.occurrences.single;
    expect(o.summary, r'体育,篮球;二班\A 选项');
    expect(o.location, '体育馆 一楼, 东侧');

    // 纯 LF 行尾；属性名、参数名、时区值与 RRULE 全用小写也要能认。
    final lfRaw = [
      'begin:vcalendar',
      'version:2.0',
      'begin:vevent',
      'summary:  夜间自习  ',
      'dtstart;tzid=asia/shanghai:20260902T190000',
      'dtend;tzid=asia/shanghai:20260902T204000',
      'location:图书馆 自习室',
      'rrule:freq=weekly;count=2',
      'end:vevent',
      'end:vcalendar',
    ].join('\n');
    final lf = parseIcsCalendar(lfRaw);
    expect(lf.occurrences.length, 2);
    expect(lf.occurrences.first.summary, '夜间自习');
    expect(lf.occurrences.first.location, '图书馆 自习室');
    expect(lf.occurrences.first.startLocal, DateTime(2026, 9, 2, 19, 0));
    expect(lf.occurrences.last.startLocal, DateTime(2026, 9, 9, 19, 0));
  });

  test('缺 LOCATION → 空教室；缺 DTEND → 默认 45 分钟；DURATION 生效；06:00–22:30 之外的课跳过并写日志；periods 参数生效', () {
    final logs = <String>[];
    final raw = _ics([
      _event(['SUMMARY:缺地点缺结束', 'DTSTART;TZID=Asia/Shanghai:20260901T080000']),
      _event([
        'SUMMARY:带时长',
        'DTSTART;TZID=Asia/Shanghai:20260903T080000',
        'DURATION:PT1H30M',
        'LOCATION:二教101',
      ]),
      _event([
        'SUMMARY:只有分钟时长',
        'DTSTART;TZID=Asia/Shanghai:20260904T100500',
        'DURATION:PT45M',
        'LOCATION:二教104',
      ]),
      _event([
        'SUMMARY:深夜课',
        'DTSTART;TZID=Asia/Shanghai:20260901T231000',
        'DTEND;TZID=Asia/Shanghai:20260901T235000',
        'LOCATION:二教102',
      ]),
      _event([
        'SUMMARY:清晨课',
        'DTSTART;TZID=Asia/Shanghai:20260902T053000',
        'DTEND;TZID=Asia/Shanghai:20260902T062000',
        'LOCATION:二教103',
      ]),
    ]);
    final table = parseIcsTimetable(
      raw,
      semesterStart: _semesterStart,
      log: logs.add,
    );
    expect(table.courses.map((c) => c.name).toList(), [
      '缺地点缺结束',
      '带时长',
      '只有分钟时长',
    ]);

    // 缺 LOCATION → room 空串；缺 DTEND → 08:00 + 45 分钟 = 08:45，正好第 1 节。
    final noEnd = table.courses[0].sessions.single;
    expect(noEnd.room, '');
    expect(noEnd.day, 2);
    expect(noEnd.startPeriod, 1);
    expect(noEnd.endPeriod, 1);
    expect(noEnd.weeks, {1});

    // DURATION:PT1H30M → 08:00–09:30，落在第 1–2 节。
    final withDuration = table.courses[1].sessions.single;
    expect(withDuration.room, '二教101');
    expect(withDuration.day, 4);
    expect(withDuration.startPeriod, 1);
    expect(withDuration.endPeriod, 2);
    expect(withDuration.weeks, {1});

    // DURATION:PT45M → 10:05–10:50，正好第 3 节。
    final minutesOnly = table.courses[2].sessions.single;
    expect(minutesOnly.room, '二教104');
    expect(minutesOnly.day, 5);
    expect(minutesOnly.startPeriod, 3);
    expect(minutesOnly.endPeriod, 3);
    expect(minutesOnly.weeks, {1});

    // 23:10 开始、05:30 开始都超出 06:00–22:30，跳过并写日志；不计入 skipped。
    expect(
      table.courses.any((c) => c.name == '深夜课' || c.name == '清晨课'),
      isFalse,
    );
    expect(table.weeks, [1]);
    expect(logs.any((m) => m.contains('45 分钟')), isTrue);
    expect(
      logs.any(
        (m) =>
            m.contains('深夜课') &&
            m.contains('23:10') &&
            m.contains('06:00–22:30'),
      ),
      isTrue,
    );
    expect(
      logs.any(
        (m) =>
            m.contains('清晨课') &&
            m.contains('05:30') &&
            m.contains('06:00–22:30'),
      ),
      isTrue,
    );
    expect(parseIcsCalendar(raw).skipped, 0);

    // 自定义作息：第 1 节改成 10:00–10:45，10:00 的课才落到第 1 节（默认作息是第 3 节）。
    final customRaw = _ics([
      _event([
        'SUMMARY:按自定义作息',
        'DTSTART;TZID=Asia/Shanghai:20260901T100000',
        'DTEND;TZID=Asia/Shanghai:20260901T104000',
      ]),
    ]);
    final custom = parseIcsTimetable(
      customRaw,
      semesterStart: _semesterStart,
      periods: const [PeriodTime(1, 10 * 60, 10 * 60 + 45)],
    ).courses.single.sessions.single;
    expect(custom.startPeriod, 1);
    expect(custom.endPeriod, 1);
    final byDefault = parseIcsTimetable(
      customRaw,
      semesterStart: _semesterStart,
    ).courses.single.sessions.single;
    expect(byDefault.startPeriod, 3);

    // 直接构造 IcsCalendar 调 buildIcsTimetable：
    // - 跨到次日（21:00–00:30）结束按 23:59 夹，不绕回第 1 节；
    // - endLocal 不晚于 startLocal（零时长）时按 startMin + 45 分钟。
    final late = buildIcsTimetable(
      IcsCalendar(
        occurrences: [
          IcsOccurrence(
            summary: '跨夜课',
            location: '阶梯教室',
            startLocal: DateTime(2026, 9, 1, 21, 0),
            endLocal: DateTime(2026, 9, 2, 0, 30),
          ),
          IcsOccurrence(
            summary: '零时长课',
            location: '',
            startLocal: DateTime(2026, 9, 1, 8, 0),
            endLocal: DateTime(2026, 9, 1, 8, 0),
          ),
        ],
      ),
      semesterStart: _semesterStart,
      periods: const [
        PeriodTime(1, 8 * 60, 8 * 60 + 45),
        PeriodTime(2, 20 * 60 + 45, 21 * 60 + 30),
        PeriodTime(3, 22 * 60, 23 * 60 + 30),
      ],
    );
    final lateSession = late.courses
        .firstWhere((c) => c.name == '跨夜课')
        .sessions
        .single;
    expect(lateSession.day, 2);
    expect(lateSession.startPeriod, 2); // 21:00 在第 2 节（20:45–21:30）
    expect(lateSession.endPeriod, 3); // 跨日按 23:59 算，落在第 3 节（22:00–23:30）
    final zero = late.courses
        .firstWhere((c) => c.name == '零时长课')
        .sessions
        .single;
    expect(zero.startPeriod, 1);
    expect(zero.endPeriod, 1);
    expect(zero.weeks, {1});
  });

  test(
    '不支持的重复规则（FREQ=DAILY、带序数 BYDAY、缺 FREQ、非法 INTERVAL）跳过 + 日志 + skipped，不崩',
    () {
      final logs = <String>[];
      final raw = _ics([
        _event([
          'SUMMARY:每天都有',
          'DTSTART;TZID=Asia/Shanghai:20260901T080000',
          'DTEND;TZID=Asia/Shanghai:20260901T084500',
          'RRULE:FREQ=DAILY;COUNT=5',
        ]),
        _event([
          'SUMMARY:序数星期',
          'DTSTART;TZID=Asia/Shanghai:20260901T080000',
          'DTEND;TZID=Asia/Shanghai:20260901T084500',
          'RRULE:FREQ=WEEKLY;BYDAY=1MO;COUNT=4',
        ]),
        _event([
          'SUMMARY:没写频率',
          'DTSTART;TZID=Asia/Shanghai:20260901T080000',
          'DTEND;TZID=Asia/Shanghai:20260901T084500',
          'RRULE:INTERVAL=1',
        ]),
        _event([
          'SUMMARY:间隔为零',
          'DTSTART;TZID=Asia/Shanghai:20260901T080000',
          'DTEND;TZID=Asia/Shanghai:20260901T084500',
          'RRULE:FREQ=WEEKLY;INTERVAL=0',
        ]),
        _event([
          'SUMMARY:正常每周',
          'DTSTART;TZID=Asia/Shanghai:20260901T100500',
          'DTEND;TZID=Asia/Shanghai:20260901T114000',
          'LOCATION:西区B-108',
          'RRULE:FREQ=WEEKLY;COUNT=3',
        ]),
      ]);
      final calendar = parseIcsCalendar(raw, log: logs.add);
      expect(calendar.skipped, 4);
      expect(calendar.occurrences.map((o) => o.summary).toSet(), {'正常每周'});
      expect(calendar.occurrences.length, 3);
      expect(
        logs.any((m) => m.contains('FREQ=DAILY') && m.contains('暂不支持')),
        isTrue,
      );
      expect(logs.any((m) => m.contains('带序数')), isTrue);
      expect(logs.any((m) => m.contains('缺少 FREQ')), isTrue);
      expect(
        logs.any((m) => m.contains('INTERVAL=0') && m.contains('不合法')),
        isTrue,
      );

      // EXDATE/RDATE 暂不支持：不崩、写日志，按原重复规则展开。
      final exLogs = <String>[];
      final exRaw = _ics([
        _event([
          'SUMMARY:带排除日',
          'DTSTART;TZID=Asia/Shanghai:20260901T100500',
          'DTEND;TZID=Asia/Shanghai:20260901T114000',
          'RRULE:FREQ=WEEKLY;COUNT=3',
          'EXDATE;TZID=Asia/Shanghai:20260908T100500',
        ]),
      ]);
      final ex = parseIcsCalendar(exRaw, log: exLogs.add);
      expect(ex.skipped, 0);
      expect(ex.occurrences.length, 3);
      expect(exLogs.any((m) => m.contains('EXDATE')), isTrue);

      final table = parseIcsTimetable(
        raw,
        semesterStart: _semesterStart,
        log: logs.add,
      );
      expect(table.courses.map((c) => c.name).toList(), ['正常每周']);
      expect(table.weeks, [1, 2, 3]);
    },
  );

  test('空文本、非 ICS、只有 VCALENDAR 没有 VEVENT → FormatException 中文提示', () {
    final noEvent = throwsA(
      isA<FormatException>().having(
        (e) => e.message,
        'message',
        contains('没有找到课程事件（VEVENT）'),
      ),
    );
    expect(() => parseIcsCalendar(''), noEvent);
    expect(() => parseIcsCalendar('   \r\n  '), noEvent);
    expect(() => parseIcsCalendar('随便写点什么，不是日历'), noEvent);
    expect(
      () => parseIcsCalendar(
        'BEGIN:VCALENDAR\r\nVERSION:2.0\r\nEND:VCALENDAR\r\n',
      ),
      noEvent,
    );
    expect(() => parseIcsTimetable('', semesterStart: _semesterStart), noEvent);
  });

  test('有 VEVENT 但全部被跳过（全天事件 / 不支持的规则）→ FormatException 说明有几个事件没识别', () {
    final logs = <String>[];
    final raw = _ics([
      _event([
        'SUMMARY:国庆节放假',
        'DTSTART;VALUE=DATE:20261001',
        'DTEND;VALUE=DATE:20261002',
      ]),
      _event([
        'SUMMARY:每月例会',
        'DTSTART;TZID=Asia/Shanghai:20260901T080000',
        'DTEND;TZID=Asia/Shanghai:20260901T084500',
        'RRULE:FREQ=MONTHLY;COUNT=3',
      ]),
    ]);
    final calendar = parseIcsCalendar(raw, log: logs.add);
    expect(calendar.occurrences, isEmpty);
    expect(calendar.skipped, 2);
    expect(logs.any((m) => m.contains('全天事件') && m.contains('国庆节放假')), isTrue);
    expect(logs.any((m) => m.contains('FREQ=MONTHLY')), isTrue);

    expect(
      () =>
          parseIcsTimetable(raw, semesterStart: _semesterStart, log: logs.add),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          allOf(contains('2 个事件'), contains('没能识别成课表')),
        ),
      ),
    );
  });

  test(
    '全部落在第 1–53 周之外 → FormatException 提示检查开学日；开学日写法不对也报 FormatException',
    () {
      final raw = _ics([
        _event([
          'SUMMARY:往年的课',
          'DTSTART;TZID=Asia/Shanghai:20250303T080000',
          'DTEND;TZID=Asia/Shanghai:20250303T084500',
          'RRULE:FREQ=WEEKLY;COUNT=4',
        ]),
        _event([
          'SUMMARY:太远的课',
          'DTSTART;TZID=Asia/Shanghai:20280306T080000',
          'DTEND;TZID=Asia/Shanghai:20280306T084500',
        ]),
      ]);
      expect(
        () => parseIcsTimetable(raw, semesterStart: '2026-08-31'),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            allOf(
              contains('2026-08-31'),
              contains('第 1–53 周'),
              contains('开学日'),
            ),
          ),
        ),
      );
      expect(
        () => parseIcsTimetable(raw, semesterStart: '2026/08/31'),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('开学日'),
          ),
        ),
      );
    },
  );

  test('开学日不在周一：开学日所在自然周（周一到周日）都算第 1 周', () {
    // 2026-09-02 是周三；同一自然周的 8-31（周一）和 9-06（周日）都算第 1 周，
    // 下一个周一 9-07 才是第 2 周。
    final raw = _ics([
      _event([
        'SUMMARY:周一课',
        'DTSTART;TZID=Asia/Shanghai:20260831T080000',
        'DTEND;TZID=Asia/Shanghai:20260831T084500',
        'RRULE:FREQ=WEEKLY;COUNT=2',
      ]),
      _event([
        'SUMMARY:周日课',
        'DTSTART;TZID=Asia/Shanghai:20260906T190000',
        'DTEND;TZID=Asia/Shanghai:20260906T194500',
      ]),
    ]);
    final table = parseIcsTimetable(raw, semesterStart: '2026-09-02');
    expect(table.courses.map((c) => c.name).toList(), ['周一课', '周日课']);
    expect(table.courses[0].sessions.single.day, 1);
    expect(table.courses[0].sessions.single.weeks, {1, 2});
    expect(table.courses[1].sessions.single.day, 7);
    expect(table.courses[1].sessions.single.weeks, {1});
    expect(table.weeks, [1, 2]);
  });

  test('COUNT 与 UNTIL 同时给出：谁先到谁停（两个条件都满足才继续发生）', () {
    final raw = _ics([
      _event([
        'SUMMARY:COUNT 先到',
        'DTSTART;TZID=Asia/Shanghai:20260831T080000',
        'DTEND;TZID=Asia/Shanghai:20260831T084500',
        'RRULE:FREQ=WEEKLY;COUNT=3;UNTIL=20261228T235959',
      ]),
      _event([
        'SUMMARY:UNTIL 先到',
        'DTSTART;TZID=Asia/Shanghai:20260831T100500',
        'DTEND;TZID=Asia/Shanghai:20260831T104500',
        'RRULE:FREQ=WEEKLY;COUNT=10;UNTIL=20260914T075959',
      ]),
    ]);
    final calendar = parseIcsCalendar(raw);
    final byName = <String, List<IcsOccurrence>>{};
    for (final o in calendar.occurrences) {
      byName.putIfAbsent(o.summary, () => []).add(o);
    }
    // COUNT=3 先到：8-31、9-07、9-14（第 1–3 周）。
    expect(byName['COUNT 先到']!.map((o) => o.startLocal).toList(), [
      DateTime(2026, 8, 31, 8),
      DateTime(2026, 9, 7, 8),
      DateTime(2026, 9, 14, 8),
    ]);
    // UNTIL=9-14 07:59:59 先到：9-14 08:00 已超过上限，只发生 8-31、9-07。
    expect(byName['UNTIL 先到']!.map((o) => o.startLocal).toList(), [
      DateTime(2026, 8, 31, 10, 5),
      DateTime(2026, 9, 7, 10, 5),
    ]);

    final table = buildIcsTimetable(calendar, semesterStart: _semesterStart);
    expect(
      table.courses
          .firstWhere((c) => c.name == 'COUNT 先到')
          .sessions
          .single
          .weeks,
      {1, 2, 3},
    );
    expect(
      table.courses
          .firstWhere((c) => c.name == 'UNTIL 先到')
          .sessions
          .single
          .weeks,
      {1, 2},
    );
  });

  test('BYDAY=TU,TH 一周两次：同周两次都算且周次不重复，COUNT 截断准确', () {
    final raw = _ics([
      _event([
        'SUMMARY:一周两次',
        'DTSTART;TZID=Asia/Shanghai:20260901T133000',
        'DTEND;TZID=Asia/Shanghai:20260901T150500',
        'LOCATION:语音室1',
        'RRULE:FREQ=WEEKLY;BYDAY=TU,TH;COUNT=6',
      ]),
    ]);
    final calendar = parseIcsCalendar(raw);
    expect(
      calendar.occurrences
          .map((o) => '${o.startLocal.month}-${o.startLocal.day}')
          .toList(),
      ['9-1', '9-3', '9-8', '9-10', '9-15', '9-17'],
    );
    final table = buildIcsTimetable(calendar, semesterStart: _semesterStart);
    final course = table.courses.single;
    expect(course.sessions.length, 2);
    expect(course.sessions.map((s) => s.day).toList(), [2, 4]);
    for (final s in course.sessions) {
      expect(s.startPeriod, 5);
      expect(s.endPeriod, 6);
      expect(s.room, '语音室1');
      expect(s.weeks, {1, 2, 3});
    }
    expect(table.weeks, [1, 2, 3]);
  });

  test('WKST=SU：跨周界与周内顺序都按「周日开始的一周」展开', () {
    // DTSTART 2026-09-07 是第 2 周周一；WKST=SU 时所在周从 9-06（周日）开始。
    // 第 1 个重复周：9-06（周日，早于 DTSTART，跳过）、9-07（周一）。
    // 第 2 个重复周（隔一周）：9-20（周日）、9-21（周一）。……
    final raw = _ics([
      _event([
        'SUMMARY:周日周一同上',
        'DTSTART;TZID=Asia/Shanghai:20260907T080000',
        'DTEND;TZID=Asia/Shanghai:20260907T084500',
        'RRULE:FREQ=WEEKLY;INTERVAL=2;BYDAY=SU,MO;WKST=SU;COUNT=5',
      ]),
    ]);
    final calendar = parseIcsCalendar(raw);
    expect(
      calendar.occurrences
          .map((o) => '${o.startLocal.month}-${o.startLocal.day}')
          .toList(),
      ['9-7', '9-20', '9-21', '10-4', '10-5'],
    );
    final table = buildIcsTimetable(calendar, semesterStart: _semesterStart);
    final course = table.courses.single;
    expect(course.sessions.length, 2);
    final monday = course.sessions.firstWhere((s) => s.day == 1);
    final sunday = course.sessions.firstWhere((s) => s.day == 7);
    expect(monday.weeks, {2, 4, 6});
    expect(sunday.weeks, {3, 5});
  });

  test('既没有 COUNT 也没有 UNTIL：最多展开 60 周；超出第 53 周的 occurrence 被丢弃并写日志', () {
    final logs = <String>[];
    final raw = _ics([
      _event([
        'SUMMARY:无期限每周课',
        'DTSTART;TZID=Asia/Shanghai:20260831T080000',
        'DTEND;TZID=Asia/Shanghai:20260831T084500',
        'LOCATION:主楼A-201',
        'RRULE:FREQ=WEEKLY',
      ]),
    ]);
    final calendar = parseIcsCalendar(raw, log: logs.add);
    expect(calendar.occurrences.length, 60);
    expect(calendar.occurrences.first.startLocal, DateTime(2026, 8, 31, 8));
    // 第 60 次 = 首课之后 59 周（2027-10-18 周一）。
    expect(calendar.occurrences.last.startLocal, DateTime(2027, 10, 18, 8));
    expect(logs.any((m) => m.contains('60 周')), isTrue);

    final table = buildIcsTimetable(
      calendar,
      semesterStart: _semesterStart,
      log: logs.add,
    );
    expect(table.weeks, [for (var w = 1; w <= 53; w++) w]);
    final session = table.courses.single.sessions.single;
    expect(session.weeks.length, 53);
    expect(session.weeks.contains(54), isFalse);
    expect(logs.any((m) => m.contains('第 1–53 周') && m.contains('丢弃')), isTrue);
  });

  test('同一门课按 (星期, 节次, 地点) 拆/并 session：同地点并周次，换地点或换时间分开', () {
    final raw = _ics([
      _event([
        'SUMMARY:有机化学',
        'DTSTART;TZID=Asia/Shanghai:20260831T080000',
        'DTEND;TZID=Asia/Shanghai:20260831T094000',
        'LOCATION:A101',
        'RRULE:FREQ=WEEKLY;COUNT=4',
      ]),
      _event([
        'SUMMARY:有机化学',
        'DTSTART;TZID=Asia/Shanghai:20260928T080000',
        'DTEND;TZID=Asia/Shanghai:20260928T094000',
        'LOCATION:B202',
        'RRULE:FREQ=WEEKLY;COUNT=2',
      ]),
      _event([
        'SUMMARY:有机化学',
        'DTSTART;TZID=Asia/Shanghai:20260903T100500',
        'DTEND;TZID=Asia/Shanghai:20260903T114000',
        'LOCATION:A101',
        'RRULE:FREQ=WEEKLY;COUNT=2',
      ]),
    ]);
    final table = parseIcsTimetable(raw, semesterStart: _semesterStart);
    expect(table.courses.length, 1);
    final course = table.courses.single;
    expect(course.name, '有机化学');
    expect(course.note, 1);
    expect(course.sessions.length, 3);

    // 周一 1–2 节：A101 1–4 周、B202 5–6 周；地点不同拆成两个 session。
    expect(course.sessions[0].day, 1);
    expect(course.sessions[0].startPeriod, 1);
    expect(course.sessions[0].endPeriod, 2);
    expect(course.sessions[0].room, 'A101');
    expect(course.sessions[0].weeks, {1, 2, 3, 4});

    expect(course.sessions[1].day, 1);
    expect(course.sessions[1].startPeriod, 1);
    expect(course.sessions[1].endPeriod, 2);
    expect(course.sessions[1].room, 'B202');
    expect(course.sessions[1].weeks, {5, 6});

    // 周四 3–4 节 A101，1–2 周。
    expect(course.sessions[2].day, 4);
    expect(course.sessions[2].startPeriod, 3);
    expect(course.sessions[2].endPeriod, 4);
    expect(course.sessions[2].room, 'A101');
    expect(course.sessions[2].weeks, {1, 2});

    expect(table.weeks, [1, 2, 3, 4, 5, 6]);
  });

  test('缺 SUMMARY、缺 DTSTART、DTSTART 坏值的事件被跳过并写日志；DTEND 坏值回退默认 45 分钟', () {
    final logs = <String>[];
    final raw = _ics([
      _event([
        'DTSTART;TZID=Asia/Shanghai:20260901T080000',
        'DTEND;TZID=Asia/Shanghai:20260901T084500',
      ]),
      _event([
        'SUMMARY:   ',
        'DTSTART;TZID=Asia/Shanghai:20260901T080000',
        'DTEND;TZID=Asia/Shanghai:20260901T084500',
      ]),
      _event(['SUMMARY:没开始时间', 'DTEND;TZID=Asia/Shanghai:20260901T084500']),
      _event([
        'SUMMARY:开始时间写坏了',
        'DTSTART:2026-09-01 08:00',
        'DTEND;TZID=Asia/Shanghai:20260901T084500',
      ]),
      _event([
        'SUMMARY:结束时间写坏了',
        'DTSTART;TZID=Asia/Shanghai:20260901T080000',
        'DTEND:not-a-time',
      ]),
    ]);
    final calendar = parseIcsCalendar(raw, log: logs.add);
    expect(calendar.skipped, 4);
    expect(calendar.occurrences.length, 1);
    final kept = calendar.occurrences.single;
    expect(kept.summary, '结束时间写坏了');
    expect(kept.startLocal, DateTime(2026, 9, 1, 8, 0));
    expect(kept.endLocal, DateTime(2026, 9, 1, 8, 45));

    expect(logs.any((m) => m.contains('缺少课名')), isTrue);
    expect(logs.any((m) => m.contains('缺少开始时间')), isTrue);
    expect(
      logs.any((m) => m.contains('无法识别') && m.contains('2026-09-01 08:00')),
      isTrue,
    );
    expect(
      logs.any((m) => m.contains('结束时间（DTEND）无法识别') && m.contains('45 分钟')),
      isTrue,
    );

    final table = buildIcsTimetable(
      calendar,
      semesterStart: _semesterStart,
      log: logs.add,
    );
    expect(table.courses.single.name, '结束时间写坏了');
    expect(table.courses.single.sessions.single.startPeriod, 1);
    expect(table.courses.single.sessions.single.endPeriod, 1);
  });
}
