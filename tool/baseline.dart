// 从 rail_probe_test.dart 的日志里抽出可复现的基线（去掉耗时等易变字段）。
//
//   dart run tool/baseline.dart E:\dev\_samples\probe_r1_c.txt E:\dev\_samples\baseline_c.txt
//
// 同一批图连跑两次，输出应当逐字节相同；不同之处要么是识别真的变了，
// 要么是这台设备上 OCR 不稳定（那就不能拿它当基线）。
import 'dart:convert';
import 'dart:io';

final _header = RegExp(
  r'^=== (\S+) size=\d+x\d+ file=(\S+) ms=\d+ grid=(\w+) inferred=(\w+) '
  r'cells=(\d+) periods=(\d+) courses=(\d+)',
);
final _course = RegExp(r'^  C 周(\d) (\d+:\d\d)-(\d+:\d\d) «(.*)» @(.*)$');
final _gridRows = RegExp(r'^  GRID (cols=\S+) rows=(\d+) inferred=(\w+)');
final _started = RegExp(r'^>>> (\S+)$');

/// PowerShell 的 `Tee-Object` 落盘是 UTF-16LE（带 BOM），Dart 的 `dart run`
/// 直接跑出来的日志是 UTF-8，两种都得认。
String _decodeLog(List<int> bytes) {
  if (bytes.length >= 2 && bytes[0] == 0xFF && bytes[1] == 0xFE) {
    final units = <int>[];
    for (var i = 2; i + 1 < bytes.length; i += 2) {
      units.add(bytes[i] | (bytes[i + 1] << 8));
    }
    return String.fromCharCodes(units);
  }
  return utf8.decode(bytes, allowMalformed: true);
}

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln('用法: dart run tool/baseline.dart <probe-log> <out-file>');
    exitCode = 2;
    return;
  }
  final source = File(args[0]);
  if (!source.existsSync()) {
    stderr.writeln('找不到日志: ${args[0]}');
    exitCode = 2;
    return;
  }

  final out = <String>[];
  final attempted = <String>[];
  final finished = <String>{};

  // 探针日志是 flutter test 的输出管道直接落盘的，偶尔混进非 UTF-8 字节
  // （比如 PowerShell 的报错行），这里宽松解码，别让一行坏字节废掉整份基线。
  for (final raw in _decodeLog(source.readAsBytesSync()).split('\n')) {
    final line = raw.endsWith('\r') ? raw.substring(0, raw.length - 1) : raw;
    final started = _started.firstMatch(line);
    if (started != null) {
      attempted.add(started.group(1)!);
      continue;
    }
    final header = _header.firstMatch(line);
    if (header != null) {
      finished.add(header.group(1)!);
      out.add(
        '${header.group(1)}|file=${header.group(2)}|grid=${header.group(3)}'
        '|inferred=${header.group(4)}|cells=${header.group(5)}'
        '|periods=${header.group(6)}|courses=${header.group(7)}',
      );
      continue;
    }
    final course = _course.firstMatch(line);
    if (course != null) {
      out.add(
        '  C 周${course.group(1)} ${course.group(2)}-${course.group(3)} '
        '«${course.group(4)}» @${course.group(5)}',
      );
      continue;
    }
    if (line.startsWith('  GRID null')) {
      out.add('  GRID null');
      continue;
    }
    final grid = _gridRows.firstMatch(line);
    if (grid != null) {
      // 列边界也要进基线：改列识别（R2 的 W1）时，没被改到的图必须逐字节不变。
      out.add('  GRID ${grid.group(1)} rows=${grid.group(2)} inferred=${grid.group(3)}');
    }
  }

  // 崩掉的那张只有 `>>>` 没有 `===`，单独记一行，免得被当成「识别出 0 门」。
  for (final name in attempted) {
    if (!finished.contains(name)) out.add('$name|CRASHED（无结果，作废）');
  }

  File(args[1]).writeAsStringSync('${out.join('\n')}\n');
  stdout.writeln('wrote ${out.length} lines -> ${args[1]}');
}
