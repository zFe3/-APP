import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import '../domain/timetable/pdf_timetable_parser.dart';

/// 课表文件导入：原生选文件 + 读文件，再交给 Dart 解析。
///
/// - 教务 PDF：原生 PDFBox 抽文字，[parsePdf] 解析；
/// - 其他学校的 Excel / CSV / ICS：原生只负责把选中的文件拷进缓存，
///   Dart 这边按扩展名分派（见课表页 `_importOther`）。
class PdfImportService {
  const PdfImportService();

  static const MethodChannel _channel =
      MethodChannel('cn.pcxx.student_overview/pdf');

  /// 导入文件大小上限：超过就不读进内存，避免解析卡死。
  static const int maxImportBytes = 5 * 1024 * 1024;

  /// 打开系统文件选择器选一个 PDF；用户取消返回 null。
  Future<String?> pickPdf() => _channel.invokeMethod<String>('pickPdf');

  /// 打开系统文件选择器选任意课表文件（`*/*`，回 Dart 按扩展名分派）；
  /// 用户取消返回 null。
  Future<String?> pickFile() => _channel.invokeMethod<String>('pickFile');

  /// 读选中的文件字节；超过 [maxImportBytes] 直接拒绝（中文提示）。
  ///
  /// 用同步 IO：导入本来就在 UI 线程上做解析，文件上限 5 MB，读盘是毫秒级；
  /// 同步读还能让 widget 测试在 FakeAsync 下直接跑通整条导入链路。
  Future<List<int>> readImportBytes(
    String path, {
    int maxBytes = maxImportBytes,
  }) async {
    final file = File(path);
    final length = file.lengthSync();
    if (length > maxBytes) {
      final mb = maxBytes ~/ (1024 * 1024);
      throw FormatException('文件太大了（超过 $mb MB），请只保留课表部分再导入。');
    }
    return file.readAsBytesSync();
  }

  /// 按 UTF-8 读课表文本（去掉 BOM）；不是 UTF-8 时给中文提示。
  Future<String> readImportText(
    String path, {
    String label = '课表文件',
    int maxBytes = maxImportBytes,
  }) async {
    final bytes = await readImportBytes(path, maxBytes: maxBytes);
    try {
      final text = utf8.decode(bytes);
      return text.startsWith('\uFEFF') ? text.substring(1) : text;
    } on FormatException {
      throw FormatException(
        '这份 $label不是 UTF-8 编码：请用 UTF-8 重新导出再导入'
        '（Excel 里的 CSV 可选「CSV UTF-8（逗号分隔）」，或直接选 .xlsx）。',
      );
    }
  }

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
