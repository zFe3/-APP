// 离线扫一遍 R4 W4 的「静默错误」标签规则：直接复用产品代码里的 reviewHints。
//
//   dart run tool/hint_scan.dart E:\dev\_samples\probe_w5_1.txt ... 
//
// 探针日志的每张课表分块以 `>>> name` 开头，里面 `P <n> <start>-<end>` 是识别到的
// 作息，`C 周X a-b «课名» @地点` 是最终课程。没识别到作息（periods=0）时退回
// kDefaultPeriodTimes，与产品行为一致。
import 'dart:io';

import 'package:student_overview/domain/timetable/period_times.dart';
import 'package:student_overview/domain/timetable/review_hints.dart';

int _toMin(String t) {
  final p = t.split(':');
  return int.parse(p[0]) * 60 + int.parse(p[1]);
}

void main(List<String> args) {
  var checked = 0;
  final flags = <String>[];
  for (final path in args) {
    final lines = File(path).readAsLinesSync();
    String? name;
    var periods = <PeriodTime>[];
    final courses = <List<String>>[];
    void flush() {
      final n = name;
      if (n == null) return;
      final times = periods.isEmpty ? kDefaultPeriodTimes : periods;
      for (final c in courses) {
        final s = _toMin(c[1]);
        final e = _toMin(c[2]);
        var from = -1;
        var to = -1;
        for (final t in times) {
          if (t.startMin == s) from = t.index;
          if (t.endMin == e) to = t.index;
        }
        if (from < 0 || to < 0) {
          print('UNMAPPED $n 周${c[0]} ${c[1]}-${c[2]} «${c[3]}»');
          continue;
        }
        checked++;
        final hints = reviewHints(title: c[3], from: from, to: to);
        if (hints.isNotEmpty) {
          flags.add('FLAG $n 周${c[0]} 第$from-$to节 «${c[3]}» → ${hints.join(' | ')}');
        }
      }
    }

    for (final l in lines) {
      final m = RegExp(r'^>>> (\S+)').firstMatch(l);
      if (m != null) {
        flush();
        name = m.group(1);
        periods = <PeriodTime>[];
        courses.clear();
        continue;
      }
      final p = RegExp(r'^\s+P (\d+) (.+)-(.+)$').firstMatch(l);
      if (p != null && name != null) {
        periods.add(PeriodTime(
            int.parse(p.group(1)!), _toMin(p.group(2)!), _toMin(p.group(3)!)));
        continue;
      }
      final c =
          RegExp(r'^\s+C 周(\d+) (.+)-(.+) «(.*)» @(.*)$').firstMatch(l);
      if (c != null && name != null) {
        courses.add([c.group(1)!, c.group(2)!, c.group(3)!, c.group(4)!]);
      }
    }
    flush();
  }
  flags.forEach(print);
  print('checked=$checked flagged=${flags.length}');
}
