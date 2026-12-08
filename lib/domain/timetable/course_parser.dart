import 'dart:math' as math;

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
/// 课表里常见的写法是「课程名 / @教学楼 教室」或「课程名 / 教学楼 教室」，
/// 也可能整块糊成一行。这里只做最能落地的那一点点清洗：去掉省略号、
/// 去掉竖线和图标残渣、地点认不出来就留空。
class CourseTextParser {
  const CourseTextParser();

  static final _locationHint = RegExp(
    r'(楼|馆|教室|上课|实验|中心|场|区|栋|号|室|基地|A\d|B\d|C\d|\d+-\d+)',
  );
  static const _junk = {'|', '丨', 'v', 'V', '…', '...', '·', '•', '-'};

  ParsedCourse? parse({
    required int weekday,
    required int startMin,
    required int endMin,
    required List<String> lines,
  }) {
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
    if (cleaned.isEmpty) return null;

    String location = '';
    final titleParts = <String>[];
    void addLocation(String body) {
      if (body.isEmpty) return;
      location = location.isEmpty ? body : '$location $body';
    }

    for (var i = 0; i < cleaned.length; i++) {
      final t = cleaned[i];
      // OCR 常把「课名@地点」挤成一行，@ 在中间也要拆
      final atIdx = t.contains('@') ? t.indexOf('@') : t.indexOf('＠');
      if (atIdx > 0) {
        titleParts.add(t.substring(0, atIdx));
        addLocation(t.substring(atIdx + 1));
        continue;
      }
      final at = atIdx == 0;
      final body = at ? t.substring(1) : t;
      if (at) {
        addLocation(body);
        continue;
      }
      // 课表里地点几乎总在课程名后面（第一行一定是课名），
      // 所以只有「不是第一行、又像地点」才当地点。
      if (i > 0 && _looksLikeLocation(body)) {
        addLocation(body);
        continue;
      }
      titleParts.add(body);
    }

    // 整块糊成一行时：地点通常从「@」之后开始，没有 @ 就不硬拆
    var title = titleParts.join('').replaceAll(RegExp(r'[…\.]+$'), '');
    if (title.isEmpty) return null;
    if (title.length > 30) title = title.substring(0, 30);

    return ParsedCourse(
      weekday: weekday,
      startMin: startMin,
      endMin: endMin,
      title: title,
      location: location.replaceAll(RegExp(r'[…\.]+$'), ''),
    );
  }

  bool _looksLikeLocation(String s) => s.length <= 16 && _locationHint.hasMatch(s);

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
          final close = c.startMin - prev.endMin <= 10;
          final same = prev.title == c.title || prev.title.contains(c.title) || c.title.contains(prev.title);
          if (close && same) {
            merged[merged.length - 1] = ParsedCourse(
              weekday: day,
              startMin: prev.startMin,
              endMin: math.max(prev.endMin, c.endMin),
              title: prev.title.length >= c.title.length ? prev.title : c.title,
              location: prev.location.isNotEmpty ? prev.location : c.location,
            );
            continue;
          }
          // 同一个块被按节次切成两条（每节一个圆角条），课名会被从中间劈开：
          // 「习近平新时代中国特」+「色社会主」。特征是两块紧邻、且其中一条
          // 短得不像完整课名——这时候按顺序拼回去。
          final fragment = close && (prev.title.length <= 6 || c.title.length <= 6);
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
        }
        merged.add(c);
      }
      out.addAll(merged);
    }
    out.sort((a, b) => a.weekday != b.weekday
        ? a.weekday.compareTo(b.weekday)
        : a.startMin.compareTo(b.startMin));
    return out;
  }
}
