import 'dart:io';

/// 把 `integration_test/rail_probe_test.dart` 的输出整理成一份对照表。
///
/// 用法：dart run tool/probe_report.dart <probe 日志> [输出 md]
///
/// 为什么要有这个文件：R1 要在十八张真实截图上量基线，人工读几千行日志
/// 既慢又容易看错；把「门数 / 网格命中 / 列是不是推出来的 / 每门课」抓成
/// 一张表，才能逐张和人工基线对上。日志本身不进版本库，表进。
void main(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln('用法：dart run tool/probe_report.dart <probe 日志> [输出 md]');
    exit(64);
  }
  final logFile = File(args[0]);
  if (!logFile.existsSync()) {
    stderr.writeln('找不到日志：${args[0]}');
    exit(66);
  }
  final images = parse(logFile.readAsLinesSync());
  final md = render(images);
  if (args.length > 1) {
    File(args[1]).writeAsStringSync(md);
    // ignore: avoid_print
    print('写入 ${args[1]}（${images.length} 张）');
  } else {
    // ignore: avoid_print
    print(md);
  }
}

/// 人工基线（用户 2026-12-10 数出来的条数）与老八张的 0.2.19 历史基线。
const manualBaseline = <String, int>{
  'n01': 11,
  'n02': 10,
  'n03': 15,
  'n04': 11,
  'n05': 17,
  'n06': 17,
  'n07': 8,
  'n08': 6,
  'n09': 12,
  'n10': 14,
};

const historyBaseline = <String, int>{
  't1': 10,
  't2': 10,
  't3': 6,
  't4': 10,
  't5': 8,
  't6': 10,
  't7': 14,
  't8': 11,
};

class ProbeImage {
  ProbeImage({
    required this.name,
    required this.size,
    required this.fileExt,
    required this.ms,
    required this.grid,
    required this.inferred,
    required this.cells,
    required this.periods,
    required this.stages,
    required this.courses,
    required this.summary,
    required this.rows,
    required this.cols,
    required this.rawLines,
  });

  final String name;
  final String size; // 1260x2736
  final String fileExt;
  final int? ms;
  final bool? grid;
  final bool? inferred;
  final int? cells;
  final int? periods;
  final String stages;
  final List<String> courses;
  final String summary;
  final int? rows;
  final List<String> cols;
  final List<String> rawLines;

  int get courseCount => courses.length;
  int? get baseline => manualBaseline[name] ?? historyBaseline[name];
}

final _head = RegExp(
  r'^=== (\S+) size=(\d+)x(\d+) file=(\w+) ms=(\d+) grid=(\w+) '
  r'inferred=(\w+) cells=(\d+) periods=(\d+) courses=(\d+)',
);

List<ProbeImage> parse(List<String> lines) {
  final out = <ProbeImage>[];
  String? name;
  var size = '';
  var ext = '';
  int? ms;
  bool? grid;
  bool? inferred;
  int? cells;
  int? periods;
  var stages = '';
  final courses = <String>[];
  var summary = '';
  int? rows;
  final cols = <String>[];
  final raw = <String>[];

  void flush() {
    if (name != null) {
      out.add(ProbeImage(
        name: name!,
        size: size,
        fileExt: ext,
        ms: ms,
        grid: grid,
        inferred: inferred,
        cells: cells,
        periods: periods,
        stages: stages,
        courses: List.of(courses),
        summary: summary,
        rows: rows,
        cols: List.of(cols),
        rawLines: List.of(raw),
      ));
    }
    courses.clear();
    cols.clear();
    raw.clear();
  }

  for (final line in lines) {
    if (line.startsWith('=== ')) {
      flush();
      final m = _head.firstMatch(line);
      if (m == null) {
        final miss = RegExp(r'^=== (\S+) MISS').firstMatch(line);
        name = miss?.group(1);
        size = 'MISS';
        ext = '';
        ms = null;
        grid = null;
        inferred = null;
        cells = null;
        periods = null;
        stages = '';
        summary = '';
        rows = null;
      } else {
        name = m.group(1);
        size = '${m.group(2)}x${m.group(3)}';
        ext = m.group(4)!;
        ms = int.parse(m.group(5)!);
        grid = m.group(6) == 'true';
        inferred = m.group(7) == 'true';
        cells = int.parse(m.group(8)!);
        periods = int.parse(m.group(9)!);
        stages = '';
        summary = '';
        rows = null;
      }
      continue;
    }
    if (line.startsWith('  S ')) {
      stages = line.substring(4).trim();
      continue;
    }
    if (line.startsWith('  SUM ')) {
      summary = line.substring(6).trim();
      continue;
    }
    if (line.startsWith('  GRID ')) {
      final m = RegExp(r'rows=(\d+)').firstMatch(line);
      rows = m == null ? null : int.parse(m.group(1)!);
      if (line.contains('cols=')) {
        final seg = line.split('cols=').last.split(' rows=').first;
        cols.addAll(seg.split(','));
      }
      continue;
    }
    if (line.startsWith('  C ')) {
      courses.add(line.substring(4).trim());
      continue;
    }
    if (line.startsWith('  D ') ||
        line.startsWith('  P ') ||
        line.startsWith('  TOP') ||
        line.startsWith('  RAIL') ||
        line.startsWith('  ROW') ||
        line.startsWith('  COL')) {
      raw.add(line.trim());
    }
  }
  flush();
  return out;
}

String render(List<ProbeImage> images) {
  final b = StringBuffer();
  b.writeln('# 十八张课表截图识别基线');
  b.writeln();
  b.writeln('由 `dart run tool/probe_report.dart <探针日志>` 生成；'
      '「人工」是用户按「一个连续色块／一条课程记录算 1 条」数出来的，'
      '老八张的「历史」是 0.2.19（ML Kit）时代的结果。');
  b.writeln();
  b.writeln('| 图 | 尺寸 | 网格 | 列来源 | 块数 | 作息 | 识别 | 人工/历史 | 差 | 耗时 |');
  b.writeln('| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |');
  var oldEq = 0;
  var oldTotal = 0;
  for (final im in images) {
    final base = im.baseline;
    final diff = base == null ? '' : '${im.courseCount - base}';
    if (historyBaseline.containsKey(im.name)) {
      oldTotal++;
      if (base == im.courseCount) oldEq++;
    }
    b.writeln('| ${im.name} | ${im.size} | ${_gridText(im)} | ${_colText(im)} | '
        '${im.cells ?? '-'} | ${im.periods ?? '-'} | ${im.courseCount} | '
        '${base ?? '-'} | $diff | ${im.ms == null ? '-' : '${im.ms! ~/ 1000}s'} |');
  }
  b.writeln();
  b.writeln('老八张与历史基线一致：$oldEq / $oldTotal。');
  b.writeln();
  for (final im in images) {
    b.writeln('## ${im.name}（${im.courseCount} 条）');
    if (im.size == 'MISS') {
      b.writeln();
      b.writeln('图片没找到（MISS）。');
      b.writeln();
      continue;
    }
    b.writeln();
    b.writeln('- 尺寸 ${im.size}（${im.fileExt}），耗时 ${im.ms} ms，'
        '${im.summary.isEmpty ? '' : '${im.summary}；'}'
        '网格 ${im.grid == true ? '命中' : '未命中'}，'
        '列 ${_colText(im)}，块 ${im.cells}，作息 ${im.periods} 条');
    if (im.stages.isNotEmpty) b.writeln('- 阶段：${im.stages}');
    if (im.courses.isEmpty) {
      b.writeln('- **一条课都没认出来**');
    } else {
      for (final c in im.courses) {
        b.writeln('- $c');
      }
    }
    b.writeln();
  }
  return b.toString();
}

String _gridText(ProbeImage im) {
  if (im.grid == null) return 'MISS';
  return im.grid! ? (im.rows == null ? 'ok' : 'ok/${im.rows}行') : 'null';
}

String _colText(ProbeImage im) {
  if (im.inferred == null) return '-';
  if (!im.inferred!) return '表头';
  return '色块推(${im.cols.length}列)';
}
