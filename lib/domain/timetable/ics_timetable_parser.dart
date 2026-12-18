// ICS（iCalendar）课表解析：把教务日历导出的 VEVENT 展开成 PdfTimetable，
// 之后与 PDF 课表共用 planPdfImport 落库。
//
// 只读课名（SUMMARY）、地点（LOCATION）、起止时间与 RRULE；
// DESCRIPTION、ATTENDEE、ORGANIZER、VALARM 等（可能带姓名学号）一律不读、不打印。

import 'pdf_timetable_parser.dart';
import 'period_times.dart';
import 'week_mask.dart';

/// 一次具体的上课发生时间（RRULE 已展开，时间已换算到手机本地时间）。
class IcsOccurrence {
  const IcsOccurrence({
    required this.summary,
    required this.location,
    required this.startLocal,
    required this.endLocal,
  });

  /// 课名（SUMMARY，已反转义、trim）。
  final String summary;

  /// 地点（LOCATION，已反转义、trim；没有就是空串）。
  final String location;

  /// 本地开始时间（手机本地时区）。
  final DateTime startLocal;

  /// 本地结束时间（手机本地时区）。
  final DateTime endLocal;
}

/// [parseIcsCalendar] 的结果：展开后的上课发生列表 + 被跳过的事件数。
class IcsCalendar {
  const IcsCalendar({required this.occurrences, this.skipped = 0});

  /// 所有可识别事件展开后的发生时间，按开始时间升序。
  final List<IcsOccurrence> occurrences;

  /// 被跳过的事件数（全天事件、不支持的重复规则、缺课名/开始时间、展开为空等）。
  final int skipped;
}

/// 解析 ICS 文本，展开每个 VEVENT 的重复规则，得到本地时间的上课发生列表。
///
/// 兼容 CRLF/LF/CR 行尾与 RFC 5545 折行；只处理 VEVENT 里的字段，忽略
/// VTIMEZONE、VALARM 等嵌套块。单个事件有问题只跳过该事件并写 [log]，
/// 不会让整份日历失败；事件全部被跳过时返回 `occurrences` 为空、
/// `skipped > 0` 的结果，由 [buildIcsTimetable] 统一报错。只有整份文本里
/// 一个 VEVENT 都没有时才直接抛 [FormatException]。
IcsCalendar parseIcsCalendar(String raw, {void Function(String message)? log}) {
  final lines = _unfoldLines(raw);
  final occurrences = <IcsOccurrence>[];
  final warnedTzids = <String>{};
  var skipped = 0;
  var eventCount = 0;
  _RawEvent? current;
  var nested = 0;

  void finishEvent() {
    final event = current!;
    current = null;
    nested = 0;
    eventCount++;
    final got = _parseEvent(event, eventCount, log, warnedTzids);
    if (got == null || got.isEmpty) {
      skipped++;
    } else {
      occurrences.addAll(got);
    }
  }

  for (final line in lines) {
    final parsed = _parseContentLine(line);
    if (parsed == null) continue;
    if (parsed.name == 'BEGIN') {
      final component = parsed.value.trim().toUpperCase();
      if (component == 'VEVENT') {
        if (current == null) {
          current = _RawEvent();
          nested = 0;
        } else {
          nested++;
        }
      } else if (current != null) {
        // VALARM 等嵌套块：里面的字段不是事件字段，用计数跳过。
        nested++;
      }
      continue;
    }
    if (parsed.name == 'END') {
      if (current == null) continue;
      final component = parsed.value.trim().toUpperCase();
      if (component == 'VEVENT' && nested == 0) {
        finishEvent();
      } else if (nested > 0) {
        nested--;
      }
      continue;
    }
    final event = current;
    if (event == null || nested > 0) continue;
    // 只收课表需要的字段；DESCRIPTION、ATTENDEE、UID 等一律不读。
    final name = parsed.name;
    if (name == 'SUMMARY') {
      event.summary ??= parsed;
    } else if (name == 'LOCATION') {
      event.location ??= parsed;
    } else if (name == 'DTSTART') {
      event.dtstart ??= parsed;
    } else if (name == 'DTEND') {
      event.dtend ??= parsed;
    } else if (name == 'DURATION') {
      event.duration ??= parsed;
    } else if (name == 'RRULE') {
      event.rrule ??= parsed;
    } else if (name == 'EXDATE' || name == 'RDATE') {
      event.hasExdateOrRdate = true;
    }
  }

  if (current != null) {
    log?.call('文件末尾有一个没有 END:VEVENT 收尾的事件，已忽略。');
  }
  if (eventCount == 0) {
    throw const FormatException(
      '这份 ICS 文件里没有找到课程事件（VEVENT）。请确认是从教务日历导出的 .ics 文件。',
    );
  }
  occurrences.sort((a, b) {
    final byStart = a.startLocal.compareTo(b.startLocal);
    if (byStart != 0) return byStart;
    final byEnd = a.endLocal.compareTo(b.endLocal);
    if (byEnd != 0) return byEnd;
    final bySummary = a.summary.compareTo(b.summary);
    if (bySummary != 0) return bySummary;
    return a.location.compareTo(b.location);
  });
  return IcsCalendar(occurrences: occurrences, skipped: skipped);
}

/// 把 [parseIcsCalendar] 的结果映射成和 PDF 课表相同的 [PdfTimetable]。
///
/// 周次按「开学日所在自然周 = 第 1 周」算；同一门课（课名相同）合并成一个
/// [PdfCourse]，同一天、同一节次、同一地点的 occurrence 合并进同一个
/// [PdfSession.weeks]，不同地点或节次拆成多个 session。
PdfTimetable buildIcsTimetable(
  IcsCalendar calendar, {
  required String semesterStart,
  List<PeriodTime>? periods,
  void Function(String message)? log,
}) {
  final semesterStartDate = parseDateOnly(semesterStart);
  if (semesterStartDate == null) {
    throw FormatException('开学日「$semesterStart」格式不对，请按 2026-08-31 这样填写。');
  }
  if (calendar.occurrences.isEmpty) {
    if (calendar.skipped > 0) {
      throw FormatException(
        '日历里有 ${calendar.skipped} 个事件，但都没能识别成课表（可能是全天事件或不支持的重复规则）。',
      );
    }
    throw const FormatException(
      '这份 ICS 文件里没有找到课程事件（VEVENT）。请确认是从教务日历导出的 .ics 文件。',
    );
  }
  final times = (periods == null || periods.isEmpty)
      ? kDefaultPeriodTimes
      : periods;
  final courses = <String, _CourseBuilder>{};
  final noteOrder = <String>[];
  var outOfWeek = 0;
  var inSemester = 0;

  for (final occurrence in calendar.occurrences) {
    final startLocal = occurrence.startLocal;
    final week = weekNumberFor(startLocal, semesterStartDate);
    if (week < 1 || week > 53) {
      // 不在开学后第 1–53 周内（往年的课、或开学日填错了）：不参与课程。
      outOfWeek++;
      continue;
    }
    inSemester++;
    final summary = occurrence.summary.trim();
    if (summary.isEmpty) {
      log?.call('有一个上课事件缺少课名（SUMMARY），已跳过。');
      continue;
    }
    final startMin = startLocal.hour * 60 + startLocal.minute;
    if (startMin < 6 * 60 || startMin > 22 * 60 + 30) {
      log?.call(
        '事件「$summary」的上课时间 ${_hhmm(startLocal)} '
        '不在 06:00–22:30 的作息范围内，已跳过。',
      );
      continue;
    }
    final endLocal = occurrence.endLocal;
    final sameDay =
        endLocal.year == startLocal.year &&
        endLocal.month == startLocal.month &&
        endLocal.day == startLocal.day;
    var endMin = endLocal.hour * 60 + endLocal.minute;
    if (!sameDay && endLocal.isAfter(startLocal)) {
      // 跨到次日（如 21:00–00:30）按当天最后一刻算，别把结束节次绕回第 1 节。
      endMin = 23 * 60 + 59;
    }
    if (endMin <= startMin) endMin = startMin + 45;
    var from = periodOfStart(startMin, times);
    var to = periodOfEnd(endMin, times);
    if (to < from) to = from;
    final day = startLocal.weekday;
    final room = occurrence.location.trim();
    final builder = courses.putIfAbsent(summary, () {
      noteOrder.add(summary);
      return _CourseBuilder(noteOrder.length, summary);
    });
    final key = (day, from, to, room);
    final session = builder.sessions.putIfAbsent(
      key,
      () => PdfSession(day: day, startPeriod: from, endPeriod: to, room: room),
    );
    session.weeks.add(week);
  }

  if (outOfWeek > 0) {
    log?.call('有 $outOfWeek 个上课时间不在开学后第 1–53 周内，已丢弃。');
  }
  if (inSemester == 0) {
    throw FormatException(
      '按开学日 $semesterStart 算，日历里的课都不在第 1–53 周内，请检查开学日是否填对。',
    );
  }

  final ordered = <PdfCourse>[];
  final allWeeks = <int>{};
  for (final summary in noteOrder) {
    final builder = courses[summary]!;
    final sessions = builder.sessions.values.toList()
      ..sort((a, b) {
        var c = a.day.compareTo(b.day);
        if (c != 0) return c;
        c = a.startPeriod.compareTo(b.startPeriod);
        if (c != 0) return c;
        c = a.endPeriod.compareTo(b.endPeriod);
        if (c != 0) return c;
        return a.room.compareTo(b.room);
      });
    final course = PdfCourse(
      note: builder.note,
      name: builder.name,
      credits: '',
    );
    for (final session in sessions) {
      course.sessions.add(session);
      allWeeks.addAll(session.weeks);
    }
    ordered.add(course);
  }
  final weeks = allWeeks.toList()..sort();
  if (ordered.isEmpty) {
    log?.call('日历里的课都没有落到课表上（可能上课时间都不在 06:00–22:30 的作息范围内）。');
  } else {
    final sessionCount = ordered.fold<int>(0, (n, c) => n + c.sessions.length);
    log?.call('ICS 识别到 ${ordered.length} 门课程、$sessionCount 个上课时段。');
  }
  return PdfTimetable(
    weeks: weeks,
    courses: ordered,
    semesterStart: semesterStart,
  );
}

/// 一步到位：解析 ICS 文本并映射成课表。
///
/// 等价于先 [parseIcsCalendar] 再 [buildIcsTimetable]；识别不出任何课程时抛
/// [FormatException]，消息可直接展示给用户。
PdfTimetable parseIcsTimetable(
  String raw, {
  required String semesterStart,
  List<PeriodTime>? periods,
  void Function(String message)? log,
}) {
  final calendar = parseIcsCalendar(raw, log: log);
  return buildIcsTimetable(
    calendar,
    semesterStart: semesterStart,
    periods: periods,
    log: log,
  );
}

/// 某门课在构造中的草稿：负责把相同 (day, from, to, room) 的 occurrence 并进
/// 同一个 session。
class _CourseBuilder {
  _CourseBuilder(this.note, this.name);

  final int note;
  final String name;
  final Map<(int, int, int, String), PdfSession> sessions =
      <(int, int, int, String), PdfSession>{};
}

/// 一个 VEVENT 里我们关心的原始字段（只保留第一个出现的同名属性）。
class _RawEvent {
  _RawLine? summary;
  _RawLine? location;
  _RawLine? dtstart;
  _RawLine? dtend;
  _RawLine? duration;
  _RawLine? rrule;
  bool hasExdateOrRdate = false;
}

/// 拆成「属性名 / 参数表 / 值」的一行；参数值里的冒号、分号、引号不切开。
class _RawLine {
  const _RawLine(this.name, this.params, this.value);

  final String name;
  final Map<String, String> params;
  final String value;
}

/// 展开 RRULE 后的每周重复规则。
class _WeeklyRule {
  const _WeeklyRule({
    required this.interval,
    required this.byDays,
    required this.weekStart,
    required this.count,
    required this.until,
  });

  final int interval;

  /// 每周发生日（DateTime.monday..sunday）；null 表示只在 DTSTART 的星期发生。
  final Set<int>? byDays;

  /// 一周从周几开始（WKST，默认周一）。
  final int weekStart;

  /// 总发生次数上限；null 表示不限。
  final int? count;

  /// 最后一次发生的本地时间上限（含）；null 表示不限。
  final DateTime? until;
}

/// ICS 里解析出来的一段墙上时间（还没换算时区）。
class _WallTime {
  const _WallTime(
    this.year,
    this.month,
    this.day,
    this.hour,
    this.minute,
    this.second, {
    required this.isUtc,
  });

  final int year;
  final int month;
  final int day;
  final int hour;
  final int minute;
  final int second;

  /// 值以 `Z` 结尾：本身就是 UTC。
  final bool isUtc;
}

final RegExp _dateOnlyRe = RegExp(r'^\d{8}$');
final RegExp _dateTimeRe = RegExp(
  r'^(\d{4})(\d{2})(\d{2})T(\d{2})(\d{2})(\d{2})?(Z)?$',
);
final RegExp _durationRe = RegExp(
  r'^([+-])?P(?:(\d+)W)?(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?$',
);
final RegExp _ordinalByDayRe = RegExp(r'^[+-]?\d+');
final RegExp _etcGmtRe = RegExp(r'^ETC/GMT([+-])(\d{1,2})$');
final RegExp _fixedOffsetRe = RegExp(
  r'^(?:UTC|GMT)?([+-])(\d{1,2})(?::?(\d{2}))?$',
);

/// 按 RFC 5545 折行规则还原逻辑行。
///
/// 换行统一成 `\n`，行首的空格或 tab 表示这一行是上一行的续行；空行把折行
/// 序列断开，免得把下一条属性接到上一条后面。
List<String> _unfoldLines(String raw) {
  var text = raw;
  if (text.startsWith('\uFEFF')) text = text.substring(1);
  text = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final out = <String>[];
  var canFold = false;
  for (final line in text.split('\n')) {
    if (line.isEmpty) {
      canFold = false;
      continue;
    }
    if (canFold && (line.startsWith(' ') || line.startsWith('\t'))) {
      out[out.length - 1] = out.last + line.substring(1);
    } else {
      out.add(line);
      canFold = true;
    }
  }
  return out;
}

/// 解析一行 `NAME;PARAM=VAL;...:VALUE`；冒号、分号只在引号外才算分隔符。
_RawLine? _parseContentLine(String line) {
  var inQuotes = false;
  var colon = -1;
  for (var i = 0; i < line.length; i++) {
    final ch = line[i];
    if (ch == '"') {
      inQuotes = !inQuotes;
    } else if (ch == ':' && !inQuotes) {
      colon = i;
      break;
    }
  }
  if (colon <= 0) return null;
  final head = line.substring(0, colon);
  final value = line.substring(colon + 1);

  final parts = <String>[];
  final buf = StringBuffer();
  inQuotes = false;
  for (var i = 0; i < head.length; i++) {
    final ch = head[i];
    if (ch == '"') {
      inQuotes = !inQuotes;
      buf.write(ch);
    } else if (ch == ';' && !inQuotes) {
      parts.add(buf.toString());
      buf.clear();
    } else {
      buf.write(ch);
    }
  }
  parts.add(buf.toString());
  final name = parts.first.trim().toUpperCase();
  if (name.isEmpty) return null;
  final params = <String, String>{};
  for (var i = 1; i < parts.length; i++) {
    final part = parts[i].trim();
    if (part.isEmpty) continue;
    final eq = part.indexOf('=');
    if (eq <= 0) {
      params[part.toUpperCase()] = '';
      continue;
    }
    final key = part.substring(0, eq).trim().toUpperCase();
    var val = part.substring(eq + 1).trim();
    if (val.length >= 2 && val.startsWith('"') && val.endsWith('"')) {
      val = val.substring(1, val.length - 1);
    }
    if (key.isNotEmpty) params[key] = val;
  }
  return _RawLine(name, params, value);
}

/// 反转义 ICS 的 TEXT 值：`\,`→`,`、`\;`→`;`、`\n`/`\N`→空格、`\\`→`\`。
String _unescapeText(String raw) {
  final buf = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    final ch = raw[i];
    if (ch != '\\' || i + 1 >= raw.length) {
      buf.write(ch);
      continue;
    }
    final next = raw[i + 1];
    i++;
    if (next == 'n' || next == 'N') {
      buf.write(' ');
    } else {
      buf.write(next);
    }
  }
  return buf.toString();
}

bool _validDate(int year, int month, int day) {
  if (month < 1 || month > 12 || day < 1 || day > 31) return false;
  final d = DateTime.utc(year, month, day);
  return d.year == year && d.month == month && d.day == day;
}

/// 解析 `YYYYMMDDTHHMMSS[Z]`（秒可省）；认不出返回 null。
_WallTime? _parseDateTimeValue(String raw) {
  final m = _dateTimeRe.firstMatch(raw.trim().toUpperCase());
  if (m == null) return null;
  final year = int.parse(m.group(1)!);
  final month = int.parse(m.group(2)!);
  final day = int.parse(m.group(3)!);
  final hour = int.parse(m.group(4)!);
  final minute = int.parse(m.group(5)!);
  final second = m.group(6) == null ? 0 : int.parse(m.group(6)!);
  if (!_validDate(year, month, day) ||
      hour > 23 ||
      minute > 59 ||
      second > 60) {
    return null;
  }
  return _WallTime(
    year,
    month,
    day,
    hour,
    minute,
    second >= 60 ? 59 : second,
    isUtc: m.group(7) != null,
  );
}

/// 属性是不是「只有日期」的全天写法（`VALUE=DATE` 或裸 8 位日期）。
bool _isDateOnly(_RawLine line) {
  if ((line.params['VALUE'] ?? '').trim().toUpperCase() == 'DATE') return true;
  return _dateOnlyRe.hasMatch(line.value.trim());
}

/// 固定偏移时区表（分钟，东区为正）。
///
/// 课表会用到的时区都不实行夏令时；带夏令时的时区（如 America/New_York）
/// 故意不收，按未知时区兜底并写日志——宁可按本机时间处理，也不猜错一节课。
const Map<String, int> _kTzOffsets = <String, int>{
  // UTC+8：中国大陆、港澳台、新加坡、马来西亚、菲律宾、西澳等
  'ASIA/SHANGHAI': 480,
  'ASIA/CHONGQING': 480,
  'ASIA/HARBIN': 480,
  'ASIA/HONG_KONG': 480,
  'ASIA/MACAU': 480,
  'ASIA/TAIPEI': 480,
  'ASIA/SINGAPORE': 480,
  'ASIA/KUALA_LUMPUR': 480,
  'ASIA/MANILA': 480,
  'ASIA/PERTH': 480,
  'AUSTRALIA/PERTH': 480,
  'ASIA/IRKUTSK': 480,
  'ASIA/ULAANBAATAR': 480,
  'PRC': 480,
  'CHINA STANDARD TIME': 480,
  'SINGAPORE STANDARD TIME': 480,
  'TAIPEI STANDARD TIME': 480,
  'HONG KONG STANDARD TIME': 480,
  'ETC/GMT-8': 480,
  // UTC+9：日本、韩国等
  'ASIA/TOKYO': 540,
  'ASIA/SEOUL': 540,
  'ASIA/YAKUTSK': 540,
  'JAPAN STANDARD TIME': 540,
  'KOREA STANDARD TIME': 540,
  'ETC/GMT-9': 540,
  // UTC+0
  'UTC': 0,
  'GMT': 0,
  'ETC/UTC': 0,
  'ETC/GMT': 0,
  'ETC/GMT+0': 0,
  'ETC/GMT-0': 0,
  'UTC+0': 0,
  'GMT+0': 0,
  'ZULU': 0,
};

/// TZID → 相对 UTC 的分钟偏移；认不出返回 null。
int? _tzOffsetMinutes(String tzid) {
  var key = tzid.trim().toUpperCase();
  if (key.length >= 2 && key.startsWith('"') && key.endsWith('"')) {
    key = key.substring(1, key.length - 1).trim();
  }
  if (key.isEmpty) return null;
  final direct = _kTzOffsets[key];
  if (direct != null) return direct;
  // 有的导出把 TZID 写成 /freeassociation.sourceforge.net/Tzfile/Asia/Shanghai，
  // 取末两段再查一次。
  final segments = key.split('/').where((s) => s.isNotEmpty).toList();
  if (segments.length > 2) {
    final tail = _kTzOffsets[segments.sublist(segments.length - 2).join('/')];
    if (tail != null) return tail;
  }
  // Etc/GMT+N 是 POSIX 写法：正号表示西区（Etc/GMT+8 即 UTC-8）。
  final etc = _etcGmtRe.firstMatch(key);
  if (etc != null) {
    final hours = int.parse(etc.group(2)!);
    if (hours <= 14) return etc.group(1) == '+' ? -hours * 60 : hours * 60;
  }
  // UTC+8 / GMT+08:00 / +08:00 这类固定偏移写法。
  final fixed = _fixedOffsetRe.firstMatch(key);
  if (fixed != null) {
    final hours = int.parse(fixed.group(2)!);
    final mins = fixed.group(3) == null ? 0 : int.parse(fixed.group(3)!);
    if (hours <= 14 && mins < 60) {
      final total = hours * 60 + mins;
      return fixed.group(1) == '-' ? -total : total;
    }
  }
  return null;
}

/// 把一段墙上时间换算成本机时间。
///
/// - `...Z`：本身就是 UTC，直接 `toLocal()`；
/// - 带 TZID：先按目标时区偏移换成 UTC，再 `toLocal()`（不是写死 +8）；
/// - 无 TZID 无 Z（floating）：按本机墙上时间；
/// - 不认识的 TZID：按本机墙上时间兜底并写日志（同一时区只提示一次）。
DateTime _wallToLocal(
  _WallTime wall,
  String? tzid,
  String label,
  void Function(String)? log,
  Set<String> warnedTzids, {
  bool warnUnknown = true,
}) {
  if (wall.isUtc) {
    return DateTime.utc(
      wall.year,
      wall.month,
      wall.day,
      wall.hour,
      wall.minute,
      wall.second,
    ).toLocal();
  }
  final zone = tzid?.trim() ?? '';
  if (zone.isNotEmpty) {
    final offset = _tzOffsetMinutes(zone);
    if (offset != null) {
      final utc = DateTime.utc(
        wall.year,
        wall.month,
        wall.day,
        wall.hour,
        wall.minute,
        wall.second,
      ).subtract(Duration(minutes: offset));
      return utc.toLocal();
    }
    if (warnUnknown && warnedTzids.add(zone.toUpperCase())) {
      log?.call('$label的时区「$zone」暂不认识，已按手机本地时间处理。');
    }
  }
  return DateTime(
    wall.year,
    wall.month,
    wall.day,
    wall.hour,
    wall.minute,
    wall.second,
  );
}

/// 解析 `DURATION`（如 `PT1H30M`、`PT45M`、`P1D`）；认不出返回 null。
Duration? _parseDurationValue(String raw) {
  final m = _durationRe.firstMatch(raw.trim().toUpperCase());
  if (m == null) return null;
  final weeks = m.group(2);
  final days = m.group(3);
  final hours = m.group(4);
  final minutes = m.group(5);
  final seconds = m.group(6);
  if (weeks == null &&
      days == null &&
      hours == null &&
      minutes == null &&
      seconds == null) {
    return null;
  }
  int n(String? g) => g == null ? 0 : (int.tryParse(g) ?? 0);
  var duration = Duration(
    days: n(weeks) * 7 + n(days),
    hours: n(hours),
    minutes: n(minutes),
    seconds: n(seconds),
  );
  if (m.group(1) == '-') duration = -duration;
  return duration;
}

/// 解析 RRULE 里的 UNTIL：可 `...Z`（UTC）、floating 本地、或 `YYYYMMDD`
/// （按当天 23:59:59 本地算）；认不出返回 null。
DateTime? _parseUntilValue(String raw) {
  final text = raw.trim().toUpperCase();
  if (_dateOnlyRe.hasMatch(text)) {
    final year = int.parse(text.substring(0, 4));
    final month = int.parse(text.substring(4, 6));
    final day = int.parse(text.substring(6, 8));
    if (!_validDate(year, month, day)) return null;
    return DateTime(year, month, day, 23, 59, 59);
  }
  final wall = _parseDateTimeValue(text);
  if (wall == null) return null;
  if (wall.isUtc) {
    return DateTime.utc(
      wall.year,
      wall.month,
      wall.day,
      wall.hour,
      wall.minute,
      wall.second,
    ).toLocal();
  }
  return DateTime(
    wall.year,
    wall.month,
    wall.day,
    wall.hour,
    wall.minute,
    wall.second,
  );
}

const Map<String, int> _kWeekdays = <String, int>{
  'MO': DateTime.monday,
  'TU': DateTime.tuesday,
  'WE': DateTime.wednesday,
  'TH': DateTime.thursday,
  'FR': DateTime.friday,
  'SA': DateTime.saturday,
  'SU': DateTime.sunday,
};

/// 解析 RRULE；不支持或写错时写日志并返回 null（调用方按「跳过该事件」处理）。
_WeeklyRule? _parseWeeklyRule(
  String raw,
  void Function(String)? log,
  String label,
) {
  final parts = <String, String>{};
  for (final piece in raw.split(';')) {
    final p = piece.trim();
    if (p.isEmpty) continue;
    final eq = p.indexOf('=');
    if (eq <= 0) {
      log?.call('$label的重复规则「${raw.trim()}」里有无法识别的片段，已跳过。');
      return null;
    }
    final key = p.substring(0, eq).trim().toUpperCase();
    final value = p.substring(eq + 1).trim();
    if (key.startsWith('X-')) continue; // 厂商自定义项，与课表无关
    if (key != 'FREQ' &&
        key != 'INTERVAL' &&
        key != 'BYDAY' &&
        key != 'WKST' &&
        key != 'COUNT' &&
        key != 'UNTIL') {
      // BYMONTH、BYSETPOS 这类会改变发生日期的规则项暂不支持：宁可不排，
      // 也不要把课排到错误的日子上。
      log?.call('$label的重复规则含暂不支持的项「$key」，已跳过。');
      return null;
    }
    parts.putIfAbsent(key, () => value);
  }
  final freq = parts['FREQ']?.toUpperCase() ?? '';
  if (freq.isEmpty) {
    log?.call('$label的重复规则缺少 FREQ，已跳过。');
    return null;
  }
  if (freq != 'WEEKLY') {
    log?.call('$label的重复规则 FREQ=$freq 暂不支持（只支持每周重复），已跳过。');
    return null;
  }
  var interval = 1;
  final intervalRaw = parts['INTERVAL'];
  if (intervalRaw != null) {
    final parsed = int.tryParse(intervalRaw);
    if (parsed == null || parsed < 1) {
      log?.call('$label的重复规则 INTERVAL=$intervalRaw 不合法，已跳过。');
      return null;
    }
    interval = parsed;
  }
  var weekStart = DateTime.monday;
  final wkstRaw = parts['WKST'];
  if (wkstRaw != null) {
    final wd = _kWeekdays[wkstRaw.toUpperCase()];
    if (wd == null) {
      log?.call('$label的重复规则 WKST=$wkstRaw 不合法，已跳过。');
      return null;
    }
    weekStart = wd;
  }
  Set<int>? byDays;
  final byDayRaw = parts['BYDAY'];
  if (byDayRaw != null) {
    final days = <int>{};
    for (final piece in byDayRaw.split(',')) {
      final token = piece.trim().toUpperCase();
      if (token.isEmpty) {
        log?.call('$label的重复规则 BYDAY=$byDayRaw 写法不支持，已跳过。');
        return null;
      }
      // 带序数的写法（1MO、-1SU、+2TU）暂不支持：宁可漏排也不要排错。
      if (_ordinalByDayRe.hasMatch(token)) {
        log?.call('$label的重复规则 BYDAY=$byDayRaw 带序数（如 1MO）暂不支持，已跳过。');
        return null;
      }
      final wd = _kWeekdays[token];
      if (wd == null) {
        log?.call('$label的重复规则 BYDAY=$byDayRaw 写法不支持，已跳过。');
        return null;
      }
      days.add(wd);
    }
    byDays = days;
  }
  int? count;
  final countRaw = parts['COUNT'];
  if (countRaw != null) {
    final parsed = int.tryParse(countRaw);
    if (parsed == null || parsed < 1) {
      log?.call('$label的重复规则 COUNT=$countRaw 不合法，已跳过。');
      return null;
    }
    count = parsed;
  }
  DateTime? until;
  final untilRaw = parts['UNTIL'];
  if (untilRaw != null) {
    until = _parseUntilValue(untilRaw);
    if (until == null) {
      log?.call('$label的重复规则 UNTIL=$untilRaw 无法识别，已跳过。');
      return null;
    }
  }
  return _WeeklyRule(
    interval: interval,
    byDays: byDays,
    weekStart: weekStart,
    count: count,
    until: until,
  );
}

/// DTSTART 所在自然周的起始日（按 WKST 算，0 点）。
DateTime _weekStartOf(DateTime day, int weekStart) {
  final offset = (day.weekday - weekStart) % 7;
  return DateTime(day.year, day.month, day.day - offset);
}

/// 按每周规则展开发生时间。
///
/// 发生时刻取 DTSTART 的本地时分秒；跳过早于 DTSTART 的发生；同一周内按
/// WKST 顺序展开；COUNT/UNTIL 谁先到谁停；两者都没有时最多展开 60 周。
List<IcsOccurrence>? _expandRule({
  required String summary,
  required String location,
  required DateTime startLocal,
  required Duration duration,
  required _WeeklyRule rule,
  required void Function(String)? log,
  required String label,
}) {
  final days = (rule.byDays ?? <int>{startLocal.weekday}).toList()
    ..sort(
      (a, b) => ((a - rule.weekStart) % 7).compareTo((b - rule.weekStart) % 7),
    );
  final firstWeek = _weekStartOf(startLocal, rule.weekStart);
  final capped = rule.count == null && rule.until == null;
  final out = <IcsOccurrence>[];
  var produced = 0;
  var stop = false;
  for (var k = 0; !stop && k <= 1000; k++) {
    if (capped && k * rule.interval >= 60) break;
    final weekStart = DateTime(
      firstWeek.year,
      firstWeek.month,
      firstWeek.day + k * rule.interval * 7,
    );
    for (final weekday in days) {
      final offset = (weekday - rule.weekStart) % 7;
      final day = DateTime(
        weekStart.year,
        weekStart.month,
        weekStart.day + offset,
      );
      final start = DateTime(
        day.year,
        day.month,
        day.day,
        startLocal.hour,
        startLocal.minute,
        startLocal.second,
        startLocal.millisecond,
        startLocal.microsecond,
      );
      if (start.isBefore(startLocal)) continue;
      final until = rule.until;
      if (until != null && start.isAfter(until)) {
        stop = true;
        break;
      }
      out.add(
        IcsOccurrence(
          summary: summary,
          location: location,
          startLocal: start,
          endLocal: start.add(duration),
        ),
      );
      produced++;
      final count = rule.count;
      if (count != null && produced >= count) {
        stop = true;
        break;
      }
    }
  }
  if (capped) {
    log?.call('$label的重复规则没有 COUNT/UNTIL，已按最多 60 周展开。');
  }
  if (out.isEmpty) {
    log?.call('$label的重复规则没有展开出任何一次课，已跳过。');
    return null;
  }
  return out;
}

/// 解析单个 VEVENT；跳过时返回 null（日志里说明原因）。
List<IcsOccurrence>? _parseEvent(
  _RawEvent event,
  int ordinal,
  void Function(String)? log,
  Set<String> warnedTzids,
) {
  var label = '第 $ordinal 个事件';
  final summary = event.summary == null
      ? ''
      : _unescapeText(event.summary!.value).trim();
  if (summary.isEmpty) {
    log?.call('$label缺少课名（SUMMARY），已跳过。');
    return null;
  }
  label = '事件「$summary」';
  final location = event.location == null
      ? ''
      : _unescapeText(event.location!.value).trim();
  final ds = event.dtstart;
  if (ds == null) {
    log?.call('$label缺少开始时间（DTSTART），已跳过。');
    return null;
  }
  if (_isDateOnly(ds)) {
    log?.call('$label是全天事件（VALUE=DATE），不是课程，已跳过。');
    return null;
  }
  final startWall = _parseDateTimeValue(ds.value);
  if (startWall == null) {
    log?.call('$label的开始时间「${ds.value.trim()}」无法识别，已跳过。');
    return null;
  }
  final startTzid = ds.params['TZID']?.trim();
  final startLocal = _wallToLocal(
    startWall,
    startTzid,
    label,
    log,
    warnedTzids,
  );
  final duration = _resolveDuration(
    event,
    startLocal,
    startTzid,
    label,
    log,
    warnedTzids,
  );

  final rrule = event.rrule;
  if (rrule == null) {
    return [
      IcsOccurrence(
        summary: summary,
        location: location,
        startLocal: startLocal,
        endLocal: startLocal.add(duration),
      ),
    ];
  }
  final rule = _parseWeeklyRule(rrule.value, log, label);
  if (rule == null) return null;
  if (event.hasExdateOrRdate) {
    log?.call('$label带 EXDATE/RDATE（对单次课的调整），暂不支持，已按重复规则原样展开。');
  }
  return _expandRule(
    summary: summary,
    location: location,
    startLocal: startLocal,
    duration: duration,
    rule: rule,
    log: log,
    label: label,
  );
}

/// 定出一次课的时长：DTEND 优先，其次 DURATION，都没有（或都坏）按 45 分钟。
Duration _resolveDuration(
  _RawEvent event,
  DateTime startLocal,
  String? startTzid,
  String label,
  void Function(String)? log,
  Set<String> warnedTzids,
) {
  Duration? duration;
  String? problem;
  final dtend = event.dtend;
  if (dtend != null) {
    if (_isDateOnly(dtend)) {
      problem = '结束时间（DTEND）是日期格式';
    } else {
      final endWall = _parseDateTimeValue(dtend.value);
      if (endWall == null) {
        problem = '结束时间（DTEND）无法识别';
      } else {
        final endLocal = _endLocal(
          endWall,
          dtend,
          startTzid,
          label,
          log,
          warnedTzids,
        );
        final diff = endLocal.difference(startLocal);
        if (diff <= Duration.zero) {
          problem = '结束时间不晚于开始时间';
        } else {
          duration = diff;
        }
      }
    }
  }
  if (duration == null) {
    final durLine = event.duration;
    final parsed = durLine == null ? null : _parseDurationValue(durLine.value);
    if (parsed != null && parsed > Duration.zero) {
      if (problem != null) {
        log?.call('$label的$problem，已改用 DURATION 的时长。');
      }
      duration = parsed;
    } else {
      if (problem == null && durLine != null) {
        problem = '时长（DURATION）无法识别';
      }
      problem ??= '缺少结束时间（DTEND/DURATION）';
      log?.call('$label$problem，已按 45 分钟课时处理。');
      duration = const Duration(minutes: 45);
    }
  }
  return duration;
}

/// DTEND 换算成本机时间。
///
/// 不少导出只在 DTSTART 上写 TZID；DTEND 没写 TZID 也没写 Z 时沿用 DTSTART
/// 的时区，免得起止一个按东八区、一个按本机时区算出离谱的时长。
DateTime _endLocal(
  _WallTime wall,
  _RawLine line,
  String? startTzid,
  String label,
  void Function(String)? log,
  Set<String> warnedTzids,
) {
  if (wall.isUtc) {
    return DateTime.utc(
      wall.year,
      wall.month,
      wall.day,
      wall.hour,
      wall.minute,
      wall.second,
    ).toLocal();
  }
  final ownTzid = line.params['TZID']?.trim();
  if (ownTzid != null && ownTzid.isNotEmpty) {
    return _wallToLocal(wall, ownTzid, label, log, warnedTzids);
  }
  if (startTzid != null && startTzid.isNotEmpty) {
    return _wallToLocal(
      wall,
      startTzid,
      label,
      log,
      warnedTzids,
      warnUnknown: false,
    );
  }
  return DateTime(
    wall.year,
    wall.month,
    wall.day,
    wall.hour,
    wall.minute,
    wall.second,
  );
}

String _hhmm(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:'
    '${d.minute.toString().padLeft(2, '0')}';
