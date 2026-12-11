import 'dart:math' as math;

import 'course_lexicon.dart';

/// 识别出来的一门课（还没落库）。
class ParsedCourse {
  const ParsedCourse({
    required this.weekday,
    required this.startMin,
    required this.endMin,
    required this.title,
    this.location = '',
  });

  final int weekday;
  final int startMin;
  final int endMin;
  final String title;
  final String location;

  bool get isPe => title.contains('体育');

  /// 体育课在哪上：操场是室外，馆里是室内；其他课一律室内。
  bool get peOutdoor {
    if (!isPe) return false;
    const outdoor = ['操场', '田径', '球场', '运动场', '足球场', '篮球场', '网球场', '室外', '游泳池'];
    if (outdoor.any(location.contains)) return true;
    const indoor = ['体育馆', '馆', '风雨', '室内', '健身'];
    return !indoor.any(location.contains);
  }

  String get spanLabel {
    String hm(int m) => '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
    return '${hm(startMin)}–${hm(endMin)}';
  }

  @override
  String toString() => '周$weekday $spanLabel $title${location.isEmpty ? '' : ' @$location'}';
}

/// 把一个课程块里 OCR 出来的行拆成课程名与地点。
///
/// 课表 App 的写法是固定的：**课名（可能折成好几行）+ `@` + 地点（同样可能折行）**。
/// 所以切分的锚点是 `@`，不是「哪一行像地点」——旧版逐行判断，`数A1`
/// 撞上 `A\d` 规则就被当成地点，于是 `高等代` + `教学1…` 拼成了课名。
///
/// 没有 `@` 时（别的课表 App、或 `@` 被 OCR 吃掉）先用[课程名词库][CourseLexicon]
/// 找已知课名当切点，找不到再退回原来的启发式。
class CourseTextParser {
  const CourseTextParser();

  /// 地点特征：楼馆室场这类字，或者「2-305」「综351」这种房号。
  /// 不能把 `A1`、`B2` 算进来——课名里的课号（高等代数A1）会被误判成地点，
  /// 这正是旧版把「高等代」+「教学1」拼成课名的原因。
  static final _locationHint = RegExp(
    r'(楼|馆|教室|中心|场|区|栋|号|室|基地|\d+-\d+|\d{3,})',
  );

  /// 地点词：出现在开头附近才算「这行是地点」。
  static final _locationWord = RegExp(r'(楼|馆|室|场|中心|教室|校区|基地)');

  /// 教学班信息：`,26级电子2班)`、`（26级）` 这类，属于选课备注，不是课名。
  static final _classInfo = RegExp(
    r'[,，]?\d{2,4}级.*$|[（(][^）)]*班[）)]?$|[^\s,，]{0,4}\d+班[）)]?$',
  );

  /// 单独一行的房号：`C-5-107`、`2-305`。
  static final _roomOnly = RegExp(
    r'^[A-Za-z]?\s*[-－]?\s*\d{1,2}\s*[-－]\s*\d{1,3}[^\d]{0,4}$',
  );

  /// 挂在课名前面的房号：`C-5-355计算与人工智能基础A`。
  static final _roomPrefix = RegExp(
    r'^[A-Za-z]?\s*[-－]\s*\d{1,2}\s*[-－]\s*\d{1,3}\s*',
  );

  /// 课名开头的星期/节次标签：`周三2习近平新时代…`、`周一`、`第3节`、`星期2`。
  ///
  /// 这些信息已经由格子所在的列和行给出，混进课名只会让人在校对页多改一次。
  static final _dayPeriodPrefix = RegExp(
    r'^(?:周|星期)[一二三四五六日天]\s*\d{0,2}\s*[、.．:：]?\s*'
    r'|^第\s*\d{1,2}\s*[、.．节]?\s*',
  );
  static const _junk = {'|', '丨', 'v', 'V', '…', '...', '·', '•', '-'};

  /// 课名开头的日期：`12/3尚寺数学A1`、`1212大字体育1`。
  ///
  /// n06 那张课表的日期行画在课程块上方，无表头时行上沿又被按等分推算，
  /// 上沿就把日期一起吃进块里，课名于是以日期开头。这里只认两种写法：
  /// 「1-2 位数字 + 分隔符 + 1-2 位数字」，以及「4 位数字但前两位是月份、
  /// 后两位是日期」——`3D建模`、`21世纪…` 这类真课名开头的数字不会被吃掉。
  static final _datePrefix = RegExp(
    r'^\d{1,2}\s*[/／.\-月]\s*\d{1,2}\s*[日号]?\s*'
    r'|^(?:0?[1-9]|1[0-2])(?:0?[1-9]|[12]\d|3[01])(?=[\u4e00-\u9fa5])',
  );

  ParsedCourse? parse({
    required int weekday,
    required int startMin,
    required int endMin,
    required List<String> lines,
  }) {
    final cleaned = _clean(lines);
    if (cleaned.isEmpty) return null;

    final joined = cleaned.join();
    final at = _atIndex(joined);

    // 整块以 @ 开头：这是上一节那门课的地点续行（课表 App 把一门课
    // 画成每节一个圆角条，地点那半块就只剩「@综合教学1…」）。
    if (at == 0) {
      return ParsedCourse(
        weekday: weekday,
        startMin: startMin,
        endMin: endMin,
        title: '',
        location: _cleanLocation(joined.substring(1)),
      );
    }

    String titleRaw;
    String locationRaw;
    if (at > 0) {
      // 有 @ 就一定按 @ 切：@ 前面整段都是课名，后面整段都是地点。
      titleRaw = joined.substring(0, at);
      locationRaw = joined.substring(at + 1);
    } else {
      final split = _splitWithoutAt(joined, cleaned);
      titleRaw = split.title;
      locationRaw = split.location;
    }

    var title = _normalizeTitle(titleRaw);
    if (title.isEmpty) return null;
    if (title.length > 30) title = title.substring(0, 30);

    return ParsedCourse(
      weekday: weekday,
      startMin: startMin,
      endMin: endMin,
      title: title,
      location: _cleanLocation(locationRaw),
    );
  }

  List<String> _clean(List<String> lines) {
    final cleaned = <String>[];
    for (final raw in lines) {
      var t = raw.trim();
      if (t.isEmpty) continue;
      t = t.replaceAll(RegExp(r'\s+'), '');
      // 竖线在课表里常被 OCR 认成表格线，夹在字中间时直接去掉
      t = t.replaceAll(RegExp(r'[|丨]'), '');
      if (t.isEmpty || _junk.contains(t)) continue;
      // 只按「去掉标点后还剩不剩字」判断噪声。
      // 不能用 `^[\W_]+$`：Dart 的 \w 只认 ASCII，中文会被整段当成符号丢掉。
      final stripped = t.replaceAll(RegExp(r'[\s…\.\-–—_·•\\/@]+'), '');
      if (stripped.isEmpty) continue;
      cleaned.add(t);
    }
    return cleaned;
  }

  int _atIndex(String s) {
    final ascii = s.indexOf('@');
    final wide = s.indexOf('＠');
    if (ascii < 0) return wide;
    if (wide < 0) return ascii;
    return math.min(ascii, wide);
  }

  /// 没有 `@` 时怎么切。
  ({String title, String location}) _splitWithoutAt(String joined, List<String> lines) {
    // ① 整块开头命中词库：剩下那截像地点就切，不像就当噪声留给标题归一化。
    final m = CourseLexicon.matchPrefix(joined);
    if (m != null) {
      final rest = joined.substring(m.consumed);
      if (rest.isEmpty) return (title: joined, location: '');
      if (_startsLikeLocation(rest)) {
        return (title: joined.substring(0, m.consumed), location: rest);
      }
    }

    // ② 前几行合起来正好是一整条已知课名，后面几行是地点。
    for (var i = 0; i + 1 < lines.length; i++) {
      final prefix = lines.take(i + 1).join();
      if (CourseLexicon.exact(prefix) == null) continue;
      final rest = lines.skip(i + 1).join(' ');
      if (_startsLikeLocation(rest) || _looksLikeLocation(rest)) {
        return _absorbVariant(title: prefix, location: rest);
      }
    }

    // ③ 原算法：第一行是课名，后面像地点的行是地点。
    final titleParts = <String>[];
    final locationParts = <String>[];
    for (var i = 0; i < lines.length; i++) {
      final body = lines[i].startsWith('@') || lines[i].startsWith('＠')
          ? lines[i].substring(1)
          : lines[i];
      if (i > 0 && _looksLikeLocation(body)) {
        locationParts.add(body);
        continue;
      }
      titleParts.add(body);
    }
    return _absorbVariant(
      title: titleParts.join(),
      location: locationParts.join(' '),
    );
  }

  /// 课号/序号（`B1`、`A2`、`Ⅱ`、`（一）`）属于课名，别被当成地点。
  ///
  /// 别的学校的课表把课号单独排一行：「大学英语」/「B1」/「C-5-445」。
  /// 按原来的规则这三行会被切成「课名=大学英语、地点=B1 C-5-445」。
  static final _variantToken = RegExp(
    r'^(?:[A-Za-z]\d{0,2}|[ⅠⅡⅢⅣⅤⅥ]|\d{1,2}|[（(][一二三四五六七八九十\d]{1,3}[）)])$',
  );

  ({String title, String location}) _absorbVariant({
    required String title,
    required String location,
  }) {
    var t = title;
    var rest = location.trim();

    // 「A1,264% C-5-232」这种：课号后面紧跟逗号和噪声，不是一个干净的分词
    final lead = RegExp(r'^([A-Za-z]\d{1,2})(?=[\s,，%]|$)').firstMatch(rest);
    if (lead != null && !t.endsWith(lead.group(1)!)) {
      t = '$t${lead.group(1)!}';
      rest = rest.substring(lead.end).replaceFirst(RegExp(r'^[\s,，]+'), '').trim();
    }

    for (var guard = 0; guard < 3 && rest.isNotEmpty; guard++) {
      final space = rest.indexOf(' ');
      final head = space < 0 ? rest : rest.substring(0, space);
      if (!_variantToken.hasMatch(head)) break;
      t = '$t$head';
      rest = space < 0 ? '' : rest.substring(space + 1).trim();
    }
    return (title: t, location: rest);
  }

  /// 最后一道清洗：课名里不该出现的格子外标签。
  ///
  /// 切块时如果多切进来一列（左边那列写着「周三」）或者左边一列的节次号，
  /// 课名就会变成「周三2习近平新时代…」「3军事理论」。这些信息已经由
  /// 课程的 weekday / 节次给出，留着只会让校对页多改一次。
  static String sanitizeTitle(String raw) {
    var t = raw.trim();
    for (var i = 0; i < 3; i++) {
      final next = t.replaceFirst(_dayPeriodPrefix, '').replaceFirst(_datePrefix, '').trim();
      if (next == t) break;
      t = next;
    }
    // 行号被框进来：'2习近平新时代中国特色社会主'
    final lead = RegExp(r'^\d{1,2}\s*(?=[\u4e00-\u9fa5]{4,})');
    final m = lead.firstMatch(t);
    if (m != null) {
      final rest = t.substring(m.end).trim();
      if (CourseLexicon.matchPrefix(rest) != null || rest.length >= 6) {
        t = rest;
      }
    }
    return t;
  }

  /// 课名归一化：去省略号、剥掉开头的星期/节次标签、按词库补全被截断的名字、剥掉挂在课名后面的噪声。
  String _normalizeTitle(String raw) {
    var t = raw.replaceAll(RegExp(r'[…\.]+$'), '');
    // 格子把左边的「周三 / 第2节」也一起框进来时，课名会变成「周三2习近平新时代…」。
    // 星期几本来由所在列决定，节次由行决定，所以这里直接丢掉这个前缀。
    t = t.replaceFirst(_dayPeriodPrefix, '');
    // 块的上沿把表头日期行吃进来时，课名会以「12/3」开头（n06）。
    t = t.replaceFirst(_datePrefix, '');
    // 「C-5-355计算与人工智能基础A」——块的上半截是上一块的房号，串进来了。
    // 但整条就是个房号时不能剥，那说明这半块只有地点（交给 merge 去并）。
    final stripped = t.replaceFirst(_roomPrefix, '');
    if (stripped.isNotEmpty && stripped != t) t = stripped;
    // 「高等数学A1,26级电子2班)」——上课班级是教学班信息，不是课名的一部分
    t = t.replaceAll(_classInfo, '');
    if (t.isEmpty) return t;

    // 被课表 App 截断的课名，词库里唯一命中就补全
    final full = CourseLexicon.complete(t);
    if (full != null && full != t) return full;

    // 词库课名后面跟了几个既不是课号也不像地点的字（OCR 噪声），按词库截断
    final m = CourseLexicon.matchPrefix(t);
    if (m != null && m.consumed < t.length) {
      final rest = t.substring(m.consumed);
      if (!_looksLikeLocation(rest) && rest.length <= 3) {
        return t.substring(0, m.consumed);
      }
    }

    // 只差一个字的认错（数学分新 → 数学分析、窩等代数 → 高等代数）。
    // 已经是词库里的课名（带课号也算）就别再纠：否则「大学英语」会被
    // 纠成同样合法的另一门课「大学俄语」。
    if (m != null && m.consumed == t.length) return t;
    final fixed = CourseLexicon.correct(t);
    if (fixed != null) return fixed;
    // 错两处以上（`马克思主又基孕原里`）：用编辑距离在词库里找最接近的一条，
    // 只有唯一最佳才认，认不出来就保持原样交给人工改。
    final fuzzy = CourseLexicon.fuzzy(t);
    if (fuzzy != null) return fuzzy;
    return t;
  }

  String _cleanLocation(String raw) =>
      raw.replaceAll(RegExp(r'^[@＠]+'), '').replaceAll(RegExp(r'[…\.]+$'), '').trim();

  /// 这一行（或这一截）是不是从地点词开头——用来区分「综合教学楼1号楼」和
  /// 「学1综合教学楼」这种前面挂了噪声的情况。
  bool _startsLikeLocation(String s) {
    final t = s.startsWith('@') || s.startsWith('＠') ? s.substring(1) : s;
    if (t.isEmpty) return false;
    final m = _locationWord.firstMatch(t);
    return m != null && m.start <= 4;
  }

  bool _looksLikeLocation(String s) => s.length <= 16 && _locationHint.hasMatch(s);

  /// 两半拼起来比各自单独看更像一门课吗？
  ///
  /// 「马克思主」+「又基孕原里」= 马克思主又基孕原里，词库里能对上「马克思主义
  /// 基本原理」，比任一半都长；而「高等数学」+「大学物理」拼起来并不会更像
  /// 任何课名，所以不会被误并。
  static bool _joinsIntoCourse(String a, String b) {
    if (a.isEmpty || b.isEmpty) return false;
    final joined = '$a$b';
    final whole = CourseLexicon.matchPrefix(joined);
    if (whole == null) return false;
    final left = CourseLexicon.matchPrefix(a)?.consumed ?? 0;
    final right = CourseLexicon.matchPrefix(b)?.consumed ?? 0;
    // 拼起来必须比任一半单独看都更完整（多认出至少 2 个字）才像是同一门课
    // 被切开了；「高等数学」+「大学英语」也拼得出「高等数学」这个前缀，
    // 但只认出 4 个字，不能算。
    if (whole.consumed < math.max(left, right) + 2) return false;
    return whole.consumed >= joined.length - 2;
  }

  /// 整段都是已知课名（可以带课号后缀），用来判断「这一块是课名而不是地点」。
  static bool _isKnownCourse(String t) {
    if (t.length < 3) return false;
    final m = CourseLexicon.matchPrefix(t);
    return m != null && m.consumed == t.length;
  }

  /// 同一门课在相邻节次被切成两块时合并（中间没有别的课）。
  static List<ParsedCourse> merge(List<ParsedCourse> courses) {
    final byDay = <int, List<ParsedCourse>>{};
    for (final c in courses) {
      byDay.putIfAbsent(c.weekday, () => []).add(c);
    }
    final out = <ParsedCourse>[];
    for (final day in byDay.keys.toList()..sort()) {
      final list = byDay[day]!..sort((a, b) => a.startMin.compareTo(b.startMin));
      final merged = <ParsedCourse>[];
      for (final c in list) {
        if (merged.isNotEmpty) {
          final prev = merged.last;
          final gap = c.startMin - prev.endMin;
          final close = gap <= 10;
          // 只剩地点的那半块（title 为空）直接并到上一门课去。
          if (close && c.title.isEmpty) {
            merged[merged.length - 1] = ParsedCourse(
              weekday: day,
              startMin: prev.startMin,
              endMin: math.max(prev.endMin, c.endMin),
              title: prev.title,
              location: prev.location.isNotEmpty ? prev.location : c.location,
            );
            continue;
          }
          final same = prev.title == c.title || prev.title.contains(c.title) || c.title.contains(prev.title);
          // 课名对得上时把间隔放宽：同一个块被中间的留白切成两半时，
          // 两半之间可能隔着 20 分钟（「大学物理实验B1」14:00–17:10 就是
          // 这样被拆成 14:45 和 15:45 两条的）。
          if (same && gap <= 25) {
            merged[merged.length - 1] = ParsedCourse(
              weekday: day,
              startMin: prev.startMin,
              endMin: math.max(prev.endMin, c.endMin),
              title: prev.title.length >= c.title.length ? prev.title : c.title,
              location: prev.location.isNotEmpty ? prev.location : c.location,
            );
            continue;
          }
          // 同一个块被按节次切开时，后半可能只剩地点（「综合教学1」）：
          // 上一块已经是完整课名、这一块又不是任何已知课名——那它是续行。
          final locationTail = close &&
              prev.location.isEmpty &&
              _isKnownCourse(prev.title) &&
              !_isKnownCourse(c.title);
          if (locationTail) {
            merged[merged.length - 1] = ParsedCourse(
              weekday: day,
              startMin: prev.startMin,
              endMin: math.max(prev.endMin, c.endMin),
              title: prev.title,
              location: c.title,
            );
            continue;
          }
          // 同一个块被按节次切成两条（每节一个圆角条），课名会被从中间劈开：
          // 「习近平新时代中国特」+「色社会主」。特征是两块紧邻、且其中一条
          // 短得不像完整课名——但「高等数学」+「大学英语」两条都短，却是两门
          // 不同的课，所以还要求拼起来确实更像词库里的某一门。
          final fragment = close &&
              !(_isKnownCourse(prev.title) && _isKnownCourse(c.title)) &&
              _joinsIntoCourse(prev.title, c.title);
          if (fragment) {
            merged[merged.length - 1] = ParsedCourse(
              weekday: day,
              startMin: prev.startMin,
              endMin: math.max(prev.endMin, c.endMin),
              title: '${prev.title}${c.title}',
              location: prev.location.isNotEmpty ? prev.location : c.location,
            );
            continue;
          }
          // 只剩房号的那半块（「C-5-107」单独成条）：并回去当地点。
          if (gap <= 25 &&
              prev.location.isEmpty &&
              prev.title.isNotEmpty &&
              _roomOnly.hasMatch(c.title)) {
            merged[merged.length - 1] = ParsedCourse(
              weekday: day,
              startMin: prev.startMin,
              endMin: math.max(prev.endMin, c.endMin),
              title: prev.title,
              location: c.title,
            );
            continue;
          }
          // 同一个块被中间的留白切成两半（「马克思主」+「又基孕原里」）：
          // 两半的 OCR 文字互不相同，拼起来才像一门课。
          if (gap <= 25 &&
              (prev.location.isEmpty || c.location.isEmpty) &&
              _joinsIntoCourse(prev.title, c.title)) {
            merged[merged.length - 1] = ParsedCourse(
              weekday: day,
              startMin: prev.startMin,
              endMin: math.max(prev.endMin, c.endMin),
              title: '${prev.title}${c.title}',
              location: prev.location.isNotEmpty ? prev.location : c.location,
            );
            continue;
          }
        }
        merged.add(c);
      }
      out.addAll(merged);
    }
    out.removeWhere((c) => c.title.isEmpty);
    out.sort((a, b) => a.weekday != b.weekday
        ? a.weekday.compareTo(b.weekday)
        : a.startMin.compareTo(b.startMin));
    return out;
  }
}
