// 宿主机校验：用 PyMuPDF 导出的 token JSON 跑一遍 PDF 课表解析器（不依赖真机）。
import 'dart:convert';
import 'dart:io';

import '../integration_test/pdf_spike_parser.dart';

void main(List<String> args) {
  final file = File(args.isEmpty
      ? r'E:\dev\_samples\pdf_tokens_host.json'
      : args.first);
  final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final tokens = (data['tokens'] as List<dynamic>)
      .map((e) => PdfToken.fromMap(e as Map<String, dynamic>))
      .toList();
  final table = parsePdfTimetable(
    tokens,
    pageWidth: (data['pageWidth'] as num).toDouble(),
    pageHeight: (data['pageHeight'] as num).toDouble(),
    log: (m) => print('LOG $m'),
  );
  print('weeks=${table.weeks}');
  for (final c in table.courses) {
    print('N${c.note} «${c.name}» credits=${c.credits} '
        'sessions=${c.sessions.length}');
    for (final s in c.sessions) {
      final w = s.weeks.toList()..sort();
      print('  day=${s.day} P${s.startPeriod}-${s.endPeriod} weeks=$w room=${s.room}');
    }
  }
}
