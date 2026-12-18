import 'course_lexicon.dart';
import 'course_parser.dart';

/// 把同一门课的多块合并、把被劈开的课名拼回去。
///
/// 一课表里同一门课常出现 3～4 次，但每次 OCR 认错的字不一样：有的块认成
/// 「马克思主又基孕原里」、有的认出「马克思主」+ 另一块只剩「又基孕原里」。
/// 单看一个字符串救不回来，但把它们放一起就能互相校：
///
/// 1. 先按「像不像同一门课」聚类（相等 / 一方包含另一方 / 距离 ≤1 / 模糊匹配到同一条词库）；
/// 2. 每一簇挑一个最可信的名字当代表（能对上词库的优先，其次最长、出现次数最多）；
/// 3. 同一天、时间相邻的两块直接合成一门（课文被切成上下两半的情况）。
///
/// 只做「有把握」的合并：任何拿不准的情况都保持原样，宁可让用户在校对页改。
class CourseMerger {
  const CourseMerger();

  /// 相邻两块的间隔在这个范围内才认为是一门课被切开。
  static const int joinGapMinutes = 30;

  /// 同名两段之间隔着一个课间（超过这个分钟数）时是两段独立排课，不算被劈开。
  /// OCR 白字行劈开的上下两半通常只隔 5–10 分钟。
  static const int sameTitleJoinMaxGapMinutes = 15;

  List<ParsedCourse> unify(List<ParsedCourse> courses, {List<String>? debug}) {
    if (courses.length < 2) return List.of(courses);

    // 1) 先按星期 + 名字聚类
    final clusters = <_Cluster>[];
    for (final c in courses) {
      _Cluster? hit;
      for (final cluster in clusters) {
        if (cluster.accepts(c)) {
          hit = cluster;
          break;
        }
      }
      if (hit != null) {
        hit.add(c);
      } else {
        clusters.add(_Cluster(c));
      }
    }

    final out = <ParsedCourse>[];
    for (final cluster in clusters) {
      final merged = cluster.flatten(debug);
      out.addAll(merged);
    }

    out.sort((a, b) {
      final d = a.weekday.compareTo(b.weekday);
      return d != 0 ? d : a.startMin.compareTo(b.startMin);
    });
    return out;
  }
}

class _Cluster {
  _Cluster(ParsedCourse first) {
    members.add(first);
  }

  final List<ParsedCourse> members = [];

  bool accepts(ParsedCourse c) {
    for (final m in members) {
      if (sameCourse(m.title, c.title)) return true;
      // 一块只剩课名的后半截，另一块是完整课名
      if (_isTailOf(c.title, m.title) || _isTailOf(m.title, c.title)) return true;
    }
    // 同一门课但名字被切成了两半：拼起来能对上词库，时间还得挨着
    for (final m in members) {
      if (m.weekday == c.weekday && _adjacent(m, c) && _halvesName(m.title, c.title) != null) {
        return true;
      }
    }
    // 缩写与全称：「大物实验」之于「大学物理实验B17」，同一时段挨着才算
    for (final m in members) {
      if (m.weekday == c.weekday && _adjacent(m, c) && _abbreviates(m.title, c.title)) {
        return true;
      }
    }
    // 一个块被自己的白字行劈成上下两半：上半截只剩课名（没有地点），
    // 下半截只剩地点和几个残字（「月\ @1号A407」）。残字不该单独成为一门课。
    for (final m in members) {
      if (m.weekday != c.weekday || !_adjacent(m, c)) continue;
      if (_isJunkTail(c, m) || _isJunkTail(m, c)) return true;
      // 「C-5-355」这种纯房号残片，并回隔壁那门课当地点，别让它变成一门课。
      if (_isRoomOnly(c) || _isRoomOnly(m)) return true;
    }
    return false;
  }

  /// 整条文本就是个房号（没有汉字），多半是块被切成两半后掉下来的那截。
  static bool _isRoomOnly(ParsedCourse c) {
    if (c.location.isNotEmpty) return false;
    final t = c.title.trim();
    if (t.isEmpty) return false;
    return RegExp(r'^[A-Za-z]?\s*[-－]?\s*\d{1,2}\s*[-－]\s*\d{1,3}[^\u4e00-\u9fff]{0,6}$')
        .hasMatch(t);
  }

  /// [tail] 是不是 [head] 被劈下来的地点残片。
  ///
  /// 条件收紧到「残片很短、不是词库课名、带地点，而另一半没地点」，
  /// 这样两门真实的课（哪怕其中一门名字很短）不会被并掉。
  static bool _isJunkTail(ParsedCourse tail, ParsedCourse head) {
    final t = _norm(tail.title);
    if (t.length > 3) return false;
    if (_knownCourse(t)) return false;
    return tail.location.isNotEmpty && head.location.isEmpty;
  }

  void add(ParsedCourse c) => members.add(c);

  /// 两段碎片拼起来对应词库里的哪门课（拼不上返回 null）。
  String? get joinedName {
    if (members.length < 2) return null;
    for (final m in members) {
      for (final n in members) {
        if (identical(m, n) || m.title == n.title) continue;
        final name = _halvesName(m.title, n.title);
        if (name != null) return name;
      }
    }
    return null;
  }

  /// 把一簇摊平成最终课程列表。
  List<ParsedCourse> flatten(List<String>? debug) {
    if (members.length == 1) return [members.single];

    final title = _representativeTitle();
    final sorted = List.of(members)
      ..sort((a, b) => a.startMin.compareTo(b.startMin));

    // 同一天、时间相邻的，合成一门（上下两半）
    final groups = <List<ParsedCourse>>[];
    for (final c in sorted) {
      final last = groups.isEmpty ? null : groups.last;
      if (last != null &&
          last.last.weekday == c.weekday &&
          _adjacent(last.last, c)) {
        last.add(c);
      } else {
        groups.add([c]);
      }
    }

    final out = <ParsedCourse>[];
    for (final g in groups) {
      final start = g.map((c) => c.startMin).reduce((a, b) => a < b ? a : b);
      final end = g.map((c) => c.endMin).reduce((a, b) => a > b ? a : b);
      // 地点取第一个非空的
      var location = g
          .map((c) => c.location)
          .firstWhere((l) => l.isNotEmpty, orElse: () => '');
      out.add(ParsedCourse(
        weekday: g.first.weekday,
        startMin: start,
        endMin: end,
        title: title,
        location: location,
      ));
      if (g.length > 1) {
        debug?.add('B 合并 ${g.map((c) => c.title).join(' + ')} → $title');
      }
    }
    return out;
  }

  /// 簇里最可信的名字：两段碎片能拼出词库课名就用它，
  /// 否则能对上词库的优先，其次出现次数多的，其次长的。
  String _representativeTitle() {
    final joined = joinedName;
    if (joined != null) return joined;
    var best = members.first.title;
    var bestScore = -1;
    for (final m in members) {
      final t = m.title;
      final known = CourseLexicon.matchPrefix(t);
      final covered = known?.consumed ?? 0;
      final count = members.where((x) => x.title == t).length;
      final score = covered * 1000 + count * 10 + t.length;
      if (score > bestScore) {
        bestScore = score;
        best = t;
      }
    }
    return best;
  }

  static bool _adjacent(ParsedCourse a, ParsedCourse b) {
    if (a.weekday != b.weekday) return false;
    final gap = b.startMin >= a.startMin ? b.startMin - a.endMin : a.startMin - b.endMin;
    if (gap > CourseMerger.joinGapMinutes) return false;
    if (gap > CourseMerger.sameTitleJoinMaxGapMinutes &&
        _norm(a.title) == _norm(b.title)) {
      return false;
    }
    return true;
  }

  /// 两段碎片拼起来是否正好对得上词库里的一门课（对得上就返回课名）。
  ///
  /// 「马克思主」+「又基孕原里」→ 马克思主义基本原理：
  /// 前半段是某个课名的前缀，后半段跟那个课名的剩余部分模糊相等。
  static String? _halvesName(String a, String b) {
    // 两段本身都是词库里的课名，那就是两门课，不是一门被劈开的
    if (_knownCourse(a) && _knownCourse(b)) return null;
    for (final pair in [(a, b), (b, a)]) {
      final head = _norm(pair.$1);
      final tail = _norm(pair.$2);
      if (head.length < 3 || tail.length < 2) continue;
      if (_knownCourse(head)) continue;
      for (final name in CourseLexicon.names) {
        if (name.length <= head.length) continue;
        if (!name.startsWith(head)) continue;
        final rest = name.substring(head.length);
        if (rest.length < 2) continue;
        if (_closeEnough(tail, rest)) return name;
      }
    }
    return null;
  }

  /// 后半段是完整课名的尾巴（「又基孕原里」之于「马克思主义基本原理」）。
  static bool _isTailOf(String fragment, String name) {
    final f = _norm(fragment);
    final n = _norm(name);
    if (f.length < 4 || n.length < f.length + 2) return false;
    // 自己就是一门课，别把它当成别人的尾巴
    if (_knownCourse(f)) return false;
    if (CourseLexicon.matchPrefix(n) == null) return false;
    return _closeEnough(f, n.substring(n.length - f.length));
  }

  /// 整串是否正好是词库里的课名（含课号后缀）。
  static bool _knownCourse(String t) {
    final s = _norm(t);
    if (s.isEmpty) return false;
    final m = CourseLexicon.matchPrefix(s);
    return m != null && m.consumed >= s.length - 1;
  }

  /// 短的是长的缩写：每个字都在长串里按顺序出现（「大物实验」⊂「大学物理实验B17」）。
  ///
  /// 只接受 3 个字以上、且明显更短（不到长串的 80%）的，避免「大学化学」被并进「大学物理」。
  static bool _abbreviates(String a, String b) {
    final x = _norm(a);
    final y = _norm(b);
    if (x.isEmpty || y.isEmpty) return false;
    final short = x.length <= y.length ? x : y;
    final long = identical(short, x) ? y : x;
    if (short.length < 3 || short.length >= long.length) return false;
    if (short.length > long.length * 0.8) return false;
    // 已经是完整课名的，不当缩写
    if (_knownCourse(short)) return false;
    var i = 0;
    for (var j = 0; j < long.length && i < short.length; j++) {
      if (long[j] == short[i]) i++;
    }
    return i == short.length;
  }

  /// 两段等长左右的碎片「够像」：允许长度差 1，距离按长度放宽。
  static bool _closeEnough(String a, String b) {
    if (a.isEmpty || b.isEmpty) return false;
    if ((a.length - b.length).abs() > 1) return false;
    final longer = a.length > b.length ? a.length : b.length;
    final allow = longer <= 2 ? 0 : (longer / 3).ceil() + 1;
    return _distance(a, b) <= allow;
  }
}

/// 两段课名是不是同一门课。
bool sameCourse(String a, String b) {
  final x = _norm(a);
  final y = _norm(b);
  if (x.isEmpty || y.isEmpty) return false;
  if (x == y) return true;

  // 课号不同就是两门课（高等数学A1 / A2）
  if (x.length == y.length && _variantOnly(x, y)) return false;

  // 一方包含另一方（截断、漏字）
  if (x.length >= 3 && y.length >= 3) {
    if (x.contains(y) || y.contains(x)) return true;
  }

  // 只差一个字的同一门课
  if (x.length >= 5 && y.length >= 5 && (x.length - y.length).abs() <= 1) {
    final d = _distance(x, y);
    if (d <= 1 && !_variantOnly(x, y)) return true;
  }

  // 都能模糊匹配到同一条课名
  final fx = CourseLexicon.fuzzy(a);
  final fy = CourseLexicon.fuzzy(b);
  if (fx != null && fy != null && fx == fy) return true;
  return false;
}

String _norm(String s) => s
    .replaceAll(RegExp(r'[\s@＠…\.。、,，]+'), '')
    .replaceAll(RegExp(r'[（(][^）)]{0,4}[）)]$'), '')
    .trim();

const _variantChars = '一二三四五六七八九十上下前后ABabⅠⅡⅢⅣ1234';

bool _variantOnly(String a, String b) {
  if (a.length != b.length) return false;
  var diffs = 0;
  for (var i = 0; i < a.length; i++) {
    if (a[i] == b[i]) continue;
    if (!_variantChars.contains(a[i]) || !_variantChars.contains(b[i])) return false;
    diffs++;
  }
  return diffs > 0;
}

int _distance(String a, String b) {
  var prev = List<int>.generate(b.length + 1, (i) => i);
  var cur = List<int>.filled(b.length + 1, 0);
  for (var i = 1; i <= a.length; i++) {
    cur[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      var v = prev[j - 1] + cost;
      if (prev[j] + 1 < v) v = prev[j] + 1;
      if (cur[j - 1] + 1 < v) v = cur[j - 1] + 1;
      cur[j] = v;
    }
    final tmp = prev;
    prev = cur;
    cur = tmp;
  }
  return prev[b.length];
}
