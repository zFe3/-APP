import 'package:flutter/services.dart';

import '../domain/timetable/pdf_timetable_parser.dart';

/// 教务 PDF 课表：原生选文件 + PDFBox 抽文字，再交给 Dart 解析。
class PdfImportService {
  const PdfImportService();

  static const MethodChannel _channel =
      MethodChannel('cn.pcxx.student_overview/pdf');

  /// 打开系统文件选择器选一个 PDF；用户取消返回 null。
  Future<String?> pickPdf() => _channel.invokeMethod<String>('pickPdf');

  /// 解析选中的 PDF，返回课表（姓名学号不进入返回结构）。
  Future<PdfTimetable> parsePdf(String path) async {
    final raw = await _channel.invokeMethod<Map<Object?, Object?>>(
      'extractWords',
      {'path': path},
    );
    if (raw == null) {
      throw const FormatException('这份 PDF 里没读出文字');
    }
    final width = (raw['pageWidth'] as num?)?.toDouble();
    final height = (raw['pageHeight'] as num?)?.toDouble();
    final list = raw['tokens'];
    if (width == null || height == null || list is! List) {
      throw const FormatException('这份 PDF 的内容不完整');
    }
    final tokens = <PdfToken>[];
    for (final item in list) {
      if (item is! Map) continue;
      final text = (item['t'] as String?) ?? '';
      if (text.trim().isEmpty) continue;
      tokens.add(PdfToken.fromMap(item));
    }
    return parsePdfTimetable(
      tokens,
      pageWidth: width,
      pageHeight: height,
    );
  }
}
