// 教务 PDF 课表（周次 Excel 风格网格，注释列列课程）解析。
// 只解析课名、学分学时、星期/节次、周次与教室；注释里的教师、班级、姓名学号一律丢弃。

class PdfToken {
  const PdfToken({
    required this.text,
    required this.x,
    required this.x1,
    required this.y,
    required this.h,
    required this.fs,
  });

  final String text;
  final double x;
  final double x1;
  final double y;
  final double h;
  final double fs;

  double get cx => (x + x1) / 2;

  factory PdfToken.fromMap(Map<dynamic, dynamic> m) => PdfToken(
        text: (m['t'] as String?) ?? '',
        x: (m['x'] as num).toDouble(),
        x1: (m['x1'] as num).toDouble(),
        y: (m['y'] as num).toDouble(),
        h: (m['h'] as num).toDouble(),
        fs: (m['fs'] as num).toDouble(),
      );
}

class PdfSession {
  PdfSession({
    required this.day,
    required this.startPeriod,
    required this.endPeriod,
    this.room = '',
  });

  final int day;
  final int startPeriod;
  final int endPeriod;
  final String room;
  final Set<int> weeks = <int>{};
}

class PdfCourse {
  PdfCourse({required this.note, required this.name, required this.credits});

  final int note;
  final String name;
  final String credits;
  final List<PdfSession> sessions = <PdfSession>[];

  bool get scheduled => sessions.isNotEmpty;
}

class PdfTimetable {
  const PdfTimetable({
    required this.weeks,
    required this.courses,
    this.semesterStart,
  });

  final List<int> weeks;
  final List<PdfCourse> courses;

  /// PDF 上「自 2026-08-31 开始执行」里的开学日期（yyyy-MM-dd），认不出时为 null。
  final String? semesterStart;
}

/// 从 PDF 文字块里找「自 YYYY-MM-DD 开始执行」的开学日期。
///
/// 只返回日期字符串，不保留任何姓名、学号、班级信息。
String? extractSemesterStart(List<PdfToken> tokens) {
  final re = RegExp(r'(\d{4})\s*[-/年]\s*(\d{1,2})\s*[-/月]\s*(\d{1,2})');
  // 只认「自……开始执行」这句话里的日期：注释栏里的班级编号
  //（如「未来（卓越）2609/10/11/…」）长得也像日期，不能全表乱扫。
  for (final t in tokens) {
    if (!t.text.contains('开始执行') && !t.text.contains('自')) continue;
    final m = re.firstMatch(t.text);
    if (m == null) continue;
    final y = int.parse(m.group(1)!);
    final mo = int.parse(m.group(2)!);
    final d = int.parse(m.group(3)!);
    final dt = DateTime(y, mo, d);
    if (dt.year != y || dt.month != mo || dt.day != d) continue;
    return '${y.toString().padLeft(4, '0')}-'
        '${mo.toString().padLeft(2, '0')}-'
        '${d.toString().padLeft(2, '0')}';
  }
  return null;
}

class _RowBand {
  _RowBand({
    required this.day,
    required this.startPeriod,
    required this.endPeriod,
    required this.labelY,
  });

  final int day;
  final int startPeriod;
  final int endPeriod;
  final double labelY;
  final Map<int, String> cells = <int, String>{};
  final List<PdfToken> roomTokens = <PdfToken>[];
}

PdfTimetable parsePdfTimetable(
  List<PdfToken> tokens, {
  required double pageWidth,
  required double pageHeight,
  void Function(String message)? log,
}) {
  if (tokens.isEmpty) {
    throw const FormatException('PDF 里没有可用的文字');
  }

  // 1) 周次表头：顶部、纯两位数字、位于周次列区间。
  final weekHeaderTokens = tokens
      .where((t) =>
          RegExp(r'^\d{1,2}$').hasMatch(t.text) &&
          t.y < pageHeight * 0.16 &&
          t.cx > pageWidth * 0.07 &&
          t.cx < pageWidth * 0.72)
      .toList()
    ..sort((a, b) => a.cx.compareTo(b.cx));
  final weekNums = <int>[];
  final weekCenters = <double>[];
  for (final t in weekHeaderTokens) {
    final n = int.parse(t.text);
    if (weekNums.contains(n)) continue;
    weekNums.add(n);
    weekCenters.add(t.cx);
  }
  if (weekNums.length < 5) {
    throw FormatException('周次列太少：${weekNums.length}');
  }
  final diffs = <double>[];
  for (var i = 1; i < weekCenters.length; i++) {
    diffs.add(weekCenters[i] - weekCenters[i - 1]);
  }
  diffs.sort();
  final pitch = diffs[diffs.length ~/ 2];
  log?.call('周次列 ${weekNums.length} 列 pitch=${pitch.toStringAsFixed(2)}');

  // 2) 行标签：左栏「1~2」这类节次块标签。
  final rowRe = RegExp(r'^(\d{1,2})\s*[~～\-–—]\s*(\d{1,2})$');
  final rowTokens = tokens
      .where((t) =>
          rowRe.hasMatch(t.text) &&
          t.cx < weekCenters.first - pitch * 0.5 &&
          t.y > pageHeight * 0.12)
      .toList()
    ..sort((a, b) => a.y.compareTo(b.y));
  if (rowTokens.length != 35) {
    throw FormatException('节次行标签数量异常：${rowTokens.length}（期望 35）');
  }
  final rows = <_RowBand>[];
  for (var i = 0; i < rowTokens.length; i++) {
    final t = rowTokens[i];
    final m = rowRe.firstMatch(t.text)!;
    rows.add(_RowBand(
      day: i ~/ 5 + 1,
      startPeriod: int.parse(m.group(1)!),
      endPeriod: int.parse(m.group(2)!),
      labelY: t.y,
    ));
  }
  final rowPitch = rows[1].labelY - rows[0].labelY;
  final headerCut = rowTokens.first.y - 12;
  log?.call('节次行 ${rows.length} 行 rowPitch=${rowPitch.toStringAsFixed(2)}');

  // 3) 注释列起点：带「n--」前缀的词最左位置。
  final noteStartRe = RegExp(r'^\d{1,2}--');
  final noteMarkers = tokens
      .where((t) => noteStartRe.hasMatch(t.text) && t.y > headerCut)
      .toList();
  if (noteMarkers.isEmpty) {
    throw const FormatException('找不到注释列（n-- 前缀）');
  }
  final noteStart = noteMarkers.map((t) => t.x).reduce((a, b) => a < b ? a : b);
  final roomLeft = weekCenters.last + pitch * 0.45;
  log?.call('注释列起点 x=${noteStart.toStringAsFixed(1)} '
      '教室列 x>=${roomLeft.toStringAsFixed(1)}');

  // 4) 把表体词分配到行、周次格与教室。
  final weekIndexByCenter = List<int>.generate(weekCenters.length, (i) => i);
  final tolerance = rowPitch * 0.48;
  for (final t in tokens) {
    if (t.y <= headerCut) continue;
    if (t.x >= noteStart - 0.8) continue;
    if (t.cx < weekCenters.first - pitch * 0.55) continue;
    var best = -1;
    var bestDy = double.infinity;
    for (var i = 0; i < rows.length; i++) {
      final dy = (t.y - rows[i].labelY).abs();
      if (dy < bestDy) {
        bestDy = dy;
        best = i;
      }
    }
    if (best < 0 || bestDy > tolerance) continue;
    final row = rows[best];
    if (t.cx >= roomLeft) {
      row.roomTokens.add(t);
      continue;
    }
    var col = -1;
    var bestDx = double.infinity;
    for (final k in weekIndexByCenter) {
      final dx = (t.cx - weekCenters[k]).abs();
      if (dx < bestDx) {
        bestDx = dx;
        col = k;
      }
    }
    if (col >= 0) row.cells[col] = (row.cells[col] ?? '') + t.text;
  }

  // 5) 注释列：按 y 聚行，再按「n--」切条。
  final noteTokens = tokens
      .where((t) => t.y > headerCut && t.x >= noteStart - 0.8)
      .toList()
    ..sort((a, b) {
      final c = a.y.compareTo(b.y);
      return c != 0 ? c : a.x.compareTo(b.x);
    });
  final noteLines = <String>[];
  var lineY = double.infinity;
  final lineBuf = StringBuffer();
  void flushLine() {
    if (lineBuf.isNotEmpty) {
      noteLines.add(lineBuf.toString());
      lineBuf.clear();
    }
  }

  for (final t in noteTokens) {
    if ((t.y - lineY).abs() > 4.0) {
      flushLine();
      lineY = t.y;
    }
    lineBuf.write(t.text);
  }
  flushLine();

  final notes = <int, ({String name, String credits})>{};
  final entryRe = RegExp(r'^(\d{1,2})--(.*)$');
  final bodyRe = RegExp(r'^(\d+(?:\.\d+)?)(.*?)\(([0-9.]+(?:/[0-9.]+)?)\)');
  int? currentNote;
  final body = StringBuffer();
  void flushNote() {
    final n = currentNote;
    if (n == null) return;
    final text = body.toString().replaceAll(RegExp(r'\s+'), '');
    final m = bodyRe.firstMatch(text);
    if (m == null) {
      log?.call('注释 $n 解析失败');
      notes[n] = (name: '（未解析）', credits: '');
    } else {
      notes[n] = (name: m.group(2)!.trim(), credits: m.group(3)!);
    }
    body.clear();
  }

  for (final line in noteLines) {
    final compact = line.replaceAll(RegExp(r'\s+'), '');
    final m = entryRe.firstMatch(compact);
    if (m != null) {
      flushNote();
      currentNote = int.parse(m.group(1)!);
      body.write(m.group(2)!);
    } else if (currentNote != null) {
      body.write(compact);
    }
  }
  flushNote();

  // 6) 把周次格映射到课程：数字开头=标记并开始记录，√=沿用当前标记。
  final courses = <int, PdfCourse>{};
  for (final entry in notes.entries) {
    courses[entry.key] = PdfCourse(
      note: entry.key,
      name: entry.value.name,
      credits: entry.value.credits,
    );
  }
  final sessionsByKey = <String, PdfSession>{};
  for (final row in rows) {
    int? currentNote;
    final room = (row.roomTokens.toList()
          ..sort((a, b) => a.x.compareTo(b.x)))
        .map((t) => t.text)
        .join()
        .replaceAll(RegExp(r'\s+'), '');
    for (var k = 0; k < weekCenters.length; k++) {
      final text = (row.cells[k] ?? '').replaceAll(RegExp(r'\s+'), '');
      if (text.isEmpty) continue;
      final marker = RegExp(r'^(\d{1,2})').firstMatch(text);
      if (marker != null) {
        currentNote = int.tryParse(marker.group(1)!);
      }
      if (currentNote == null) continue;
      final course = courses[currentNote];
      if (course == null) continue;
      final key = '${row.day}|${row.startPeriod}|${row.endPeriod}|$currentNote';
      final session = sessionsByKey.putIfAbsent(
        key,
        () => PdfSession(
          day: row.day,
          startPeriod: row.startPeriod,
          endPeriod: row.endPeriod,
          room: room,
        ),
      );
      session.weeks.add(weekNums[k]);
    }
  }
  // 按课程聚合并挂到 PdfCourse 上；同一课程同天同节只保留一个 session。
  final noteSessions = <int, List<PdfSession>>{};
  for (final e in sessionsByKey.entries) {
    final parts = e.key.split('|');
    final n = int.parse(parts[3]);
    noteSessions.putIfAbsent(n, () => <PdfSession>[]).add(e.value);
  }
  for (final e in noteSessions.entries) {
    final course = courses[e.key];
    if (course == null) continue;
    e.value.sort((a, b) {
      final d = a.day.compareTo(b.day);
      if (d != 0) return d;
      return a.startPeriod.compareTo(b.startPeriod);
    });
    course.sessions.addAll(e.value);
  }

  final ordered = courses.values.toList()
    ..sort((a, b) => a.note.compareTo(b.note));
  final tt = PdfTimetable(
    weeks: weekNums,
    courses: ordered,
    semesterStart: extractSemesterStart(tokens),
  );
  log?.call('课程 ${ordered.length} 门，有排课格子 '
      '${ordered.where((c) => c.scheduled).length} 门');
  return tt;
}
