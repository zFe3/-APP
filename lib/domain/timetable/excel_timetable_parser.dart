// Excel（.xlsx）与 CSV 课表解析：自动识别表头列名，逐行读成 PdfTimetable。
//
// .xlsx 先判「星期 × 节次」矩阵型（教务打印版，读合并单元格、一格多门课/多段周次），
// 不满足矩阵条件时再走原来的一行一门课/一节课路径。
// 一行一门课：只认表头别名（归一后精确匹配），认不出的列一律忽略，绝不按位置猜列。
// 课名、星期、节次、周次必填；教室可选；教师列识别后丢弃。
// 同名课合并成同一门 PdfCourse；(星期, 节次起, 节次止, 教室) 相同的行合并周次并集。
//
// 隐私：不读 A1 标题（姓名/学号）与打印人行；日志不输出姓名/学号；
// Excel 的「没认出表头」错误不回显工作表名、A1 标题或任何单元格原文。

import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:excel/excel.dart';

import 'pdf_timetable_parser.dart';
import 'week_mask.dart';

const String _kEmptyFileMessage = '这个文件是空的，请重新导出课表再试。';
const String _kBrokenXlsxMessage =
    '这个 .xlsx 文件打不开，可能已损坏或不是 Excel 文件（.xls 老格式请先另存为 .xlsx）。';
const String _kTooManyRowsMessage = '表格行数太多（超过 200 行），请只保留课表部分再导入。';
const String _kNoCourseRowsMessage = '表格里只有表头，没有课程行。';
const String _kAmbiguousWeekMessage =
    '表头里的「周」分不清是星期还是周次：请把列名写成「星期」和「周次」（如 星期 / 周几 和 周次 / 上课周次）。';

// Excel 表头识别失败时只给通用说明，不回声工作表名、A1 标题或单元格原文。
const String _kNoHeaderNote =
    '有工作表没认出表头（前 10 个非空行里要有 课程名称 / 课程 / 课名 / 名称、星期 / 周几、节次 / 节次范围、周次 / 上课周次 这类列名，缺「课名」列）。';
const String _kMissingNameNote =
    '有工作表缺「课名」列（表头要有一列叫 课程名称 / 课程 / 课名 / 名称）。';
const String _kEmptySheetNote = '有工作表是空的，没有表头也没有课程。';

/// 最多允许的数据行数（不含表头与空行）；超出就提示只保留课表部分。
const int _kMaxDataRows = 200;

/// 表头只在「前 10 个非空行」里找，避免把正文里的词误当表头。
const int _kHeaderScanLimit = 10;

/// 默认作息（[kDefaultPeriodTimes]）只到第 12 节。
const int _kMaxPeriod = 12;

final RegExp _kWhitespaceRe = RegExp(r'[\s\u3000]+');
final RegExp _kPeriodSeparatorRe = RegExp(r'[,，、;；]');
final RegExp _kPeriodRangeRe = RegExp(r'^(\d{1,2})(?:[-~至](\d{1,2}))?$');

/// 可识别的列（字段）。
enum _Field { name, day, week, period, startPeriod, endPeriod, room, teacher }

/// 表头别名表（先 [normalizeWidth] + 去空白 + [String.trim] 后精确匹配）。
///
/// 「周」是星期/周次的共同别名，不进这张表，单独处理。
const Map<String, _Field> _kColumnAliases = <String, _Field>{
  // 课名（必需）
  '课程名称': _Field.name,
  '课程': _Field.name,
  '课名': _Field.name,
  '名称': _Field.name,
  // 星期（必需）
  '星期': _Field.day,
  '周几': _Field.day,
  // 节次（必需；一列「节次」/「节次范围」，或拆成「开始节」+「结束节」）
  '节次': _Field.period,
  '节次范围': _Field.period,
  '开始节': _Field.startPeriod,
  '结束节': _Field.endPeriod,
  // 周次（必需）
  '周次': _Field.week,
  '上课周次': _Field.week,
  // 教室（可选）
  '教室': _Field.room,
  '地点': _Field.room,
  '上课地点': _Field.room,
  // 教师（可选，识别后忽略、不入库）
  '教师': _Field.teacher,
  '老师': _Field.teacher,
  '任课教师': _Field.teacher,
};

const String _kWeekAlias = '周';

/// 解析 .xlsx 课表：矩阵型优先，否则读第一个带「课名」列的工作表。
///
/// 矩阵型：A 列至少 3 个「第N节」且表头行有「星期X」→ 走矩阵解析；
/// 否则按 [Excel.tables] 顺序逐个 sheet 找候选表头（前 10 个非空行里认出至少 2 个字段）。
/// 空字节/空表 → 空文件提示；坏字节、非 xlsx、.xls → 打不开提示。
PdfTimetable parseXlsxTimetable(
  List<int> bytes, {
  void Function(String message)? log,
}) {
  if (bytes.isEmpty) throw const FormatException(_kEmptyFileMessage);

  Map<String, Sheet>? tables;
  try {
    tables = Excel.decodeBytes(bytes).tables;
  } catch (_) {
    // openpyxl 等工具会写出 excel 4.0.6 不认的两种常见小毛病：
    // 工作表关系用绝对路径 `/xl/...`、空单元格写成没有 <t> 的 inlineStr。
    // 只在首次解码失败时修一下再重试；其余坏文件统一成中文提示。
    final repaired = _repairXlsxForDecoder(bytes);
    if (repaired != null) {
      try {
        tables = Excel.decodeBytes(repaired).tables;
      } catch (_) {
        tables = null;
      }
    }
    if (tables == null) throw const FormatException(_kBrokenXlsxMessage);
  }
  final workbookTables = tables;

  // 先把每个 sheet 转成「行号 + 文本单元格」，后面与 CSV 共用同一套表头/行解析。
  final sheets = <_Sheet>[];
  var hasAnyCell = false;
  for (final entry in workbookTables.entries) {
    final rows = <_Row>[];
    final mergedRanges = <_CellRange>[];
    try {
      final sheetRows = entry.value.rows;
      for (var r = 0; r < sheetRows.length; r++) {
        final cells = <String>[];
        final cellLines = <List<String>>[];
        for (final data in sheetRows[r]) {
          final raw = _xlsxCellText(data?.value);
          final cleaned = _cleanCellText(raw);
          cells.add(cleaned);
          cellLines.add(
            cleaned.isEmpty ? const <String>[] : _cleanCellLines(raw),
          );
        }
        if (cells.any((cell) => cell.isNotEmpty)) hasAnyCell = true;
        // sheet 行号是 1-based：rows[0] 就是表格第 1 行。
        rows.add(_Row(r + 1, cells, cellLines: cellLines));
      }
      for (final ref in entry.value.spannedItems) {
        final range = _parseCellRange(ref);
        if (range != null) mergedRanges.add(range);
      }
    } catch (_) {
      throw const FormatException(_kBrokenXlsxMessage);
    }
    sheets.add(_Sheet(entry.key, rows, mergedRanges));
  }
  if (!hasAnyCell) throw const FormatException(_kEmptyFileMessage);

  // 矩阵型优先：先判版式再进原路径，避免把标题行当表头。
  for (var i = 0; i < sheets.length; i++) {
    final sheet = sheets[i];
    final layout = _detectMatrixLayout(sheet);
    if (layout != null) {
      log?.call(
        '使用${_sheetLogLabel(sheet, i)}：识别为矩阵型课表'
        '（${layout.periodByRow.length} 个节次行、'
        '${layout.dayByColumn.values.toSet().length} 天）',
      );
      return _buildMatrixTimetable(sheet: sheet, layout: layout, log: log);
    }
  }

  final notes = <String>{};
  _Sheet? chosenSheet;
  _HeaderMatch? chosenHeader;
  var chosenIndex = 0;
  for (var i = 0; i < sheets.length; i++) {
    final sheet = sheets[i];
    final header = _findHeader(sheet.rows);
    if (header == null) {
      final firstRow = _firstNonEmptyRow(sheet.rows);
      notes.add(firstRow == null ? _kEmptySheetNote : _kNoHeaderNote);
      continue;
    }
    if (!header.hasName) {
      notes.add(_kMissingNameNote);
      continue;
    }
    chosenSheet = sheet;
    chosenHeader = header;
    chosenIndex = i;
    break;
  }
  if (chosenSheet == null || chosenHeader == null) {
    final detail = notes.isEmpty ? '没有可用的表头。' : notes.join();
    throw FormatException('没有找到可用的课表工作表：$detail');
  }

  // 工作表名仅在是通用名（课表/说明/SheetN）时进日志；其余可能含姓名学号，改用序号。
  log?.call('使用${_sheetLogLabel(chosenSheet, chosenIndex)}的表头（第 ${chosenHeader.rowNumber} 行）');
  final columns = _resolveColumns(chosenHeader);
  return _buildTimetable(
    columns: columns,
    dataRows: _dataRowsAfter(chosenSheet.rows, chosenHeader.rowIndex),
    log: log,
  );
}

/// 解析 CSV 课表：去 BOM，支持 `\r\n`/`\n`/`\r`、双引号字段（引号内逗号/`""`/换行）。
///
/// 第一条非空行没有逗号却带 tab 时按 tab 分隔（教务系统导出的 TSV 另存为 .csv）。
PdfTimetable parseCsvTimetable(
  String text, {
  void Function(String message)? log,
}) {
  var source = text;
  while (source.startsWith('\uFEFF')) {
    source = source.substring(1);
  }
  if (source.trim().isEmpty) throw const FormatException(_kEmptyFileMessage);

  final delimiter = _detectCsvDelimiter(source);
  final rows = _parseCsvRows(source, delimiter);
  final header = _findHeader(rows);
  if (header == null) {
    final firstRow = _firstNonEmptyRow(rows);
    final headerText = firstRow == null ? '（空）' : _rowText(firstRow.cells);
    throw FormatException('没认出 CSV 的表头（前 10 个非空行里要有 课程名称 / 课程 / 课名 / 名称、'
        '星期 / 周几、节次 / 节次范围、周次 / 上课周次 这类列名，缺「课名」列）。'
        '当前表头：$headerText。');
  }

  log?.call('CSV 表头在第 ${header.rowNumber} 行：${header.headerText}');
  final columns = _resolveColumns(header);
  return _buildTimetable(
    columns: columns,
    dataRows: _dataRowsAfter(rows, header.rowIndex),
    log: log,
  );
}

// ---------------------------------------------------------------------------
// 表格行模型
// ---------------------------------------------------------------------------

/// 一行表格：[number] 是 1-based 行号（含表头；xlsx 是 sheet 行号，CSV 是记录行号），
/// [cells] 是已清洗（trim + 内部空白压成单个空格）的单元格文本。
///
/// xlsx 另外保留 [cellLines]（单元格内按换行拆开的文本），矩阵型课表靠它按行拆
/// 班级 / 课程 / 周次 / 考核方式；CSV 没有多行单元格，为 null。
class _Row {
  const _Row(this.number, this.cells, {this.cellLines});

  final int number;
  final List<String> cells;
  final List<List<String>>? cellLines;

  /// 取第 [index] 列的单元格文本行；没有多行信息时退化成单行。
  List<String> linesAt(int index) {
    if (index < 0) return const <String>[];
    final lines = cellLines;
    if (lines != null) {
      return index < lines.length ? lines[index] : const <String>[];
    }
    if (index >= cells.length) return const <String>[];
    final cell = cells[index];
    return cell.isEmpty ? const <String>[] : <String>[cell];
  }
}

class _Sheet {
  const _Sheet(this.name, this.rows, this.mergedRanges);

  final String name;
  final List<_Row> rows;

  /// 合并单元格区域（含只有格式、没有文字的合并区）；坐标是 0-based、闭区间。
  final List<_CellRange> mergedRanges;
}

/// 一个合并单元格矩形（0-based，行列都含首尾）。
class _CellRange {
  const _CellRange({
    required this.rowStart,
    required this.colStart,
    required this.rowEnd,
    required this.colEnd,
  });

  final int rowStart;
  final int colStart;
  final int rowEnd;
  final int colEnd;

  bool contains(int row, int col) =>
      row >= rowStart && row <= rowEnd && col >= colStart && col <= colEnd;
}

class _HeaderMatch {
  _HeaderMatch({
    required this.rowIndex,
    required this.rowNumber,
    required this.columns,
    required this.rawNames,
    required this.weekColumns,
  });

  /// 在行列表里的下标与 1-based 行号（只用于报错/日志）。
  final int rowIndex;
  final int rowNumber;

  /// 按别名认出的列（同名列取最左一列）。
  final Map<_Field, int> columns;

  /// 表头行里所有非空单元格原文，报错时告诉用户「当前表头」是什么。
  final List<String> rawNames;

  /// 表头里所有只写「周」的列下标（星期/周次歧义，稍后决定归属）。
  final List<int> weekColumns;

  bool get hasName => columns.containsKey(_Field.name);

  /// 认出的字段数：显式别名各算一个，至少有一个「周」也算一个。
  int get recognizedCount =>
      columns.length + (weekColumns.isNotEmpty ? 1 : 0);

  String get headerText => rawNames.isEmpty ? '（空表头）' : rawNames.join(' / ');
}

/// 解析出一行里最终要用的列下标。
class _Columns {
  const _Columns({
    required this.name,
    required this.day,
    required this.week,
    required this.period,
    required this.startPeriod,
    required this.endPeriod,
    this.room,
  });

  final int name;
  final int day;
  final int week;

  /// 单列「节次」/「节次范围」的下标；拆成两列时为 null。
  final int? period;

  /// 拆列时的「开始节」「结束节」下标；单列时为 null。
  final int? startPeriod;
  final int? endPeriod;

  /// 「教室」列下标；表头没有教室列时为 null（输出空串）。
  final int? room;

  bool get splitPeriod => period == null && startPeriod != null;
}

class _SessionBuilder {
  _SessionBuilder({
    required this.day,
    required this.from,
    required this.to,
    required this.room,
  });

  final int day;
  final int from;
  final int to;
  final String room;
  final Set<int> weeks = <int>{};
}

class _CourseBuilder {
  _CourseBuilder(this.name);

  final String name;

  /// key = (星期, 开始节, 结束节, 教室)：同 key 的行合并周次并集。
  final Map<(int, int, int, String), _SessionBuilder> sessions =
      <(int, int, int, String), _SessionBuilder>{};

  void add({
    required int day,
    required int from,
    required int to,
    required String room,
    required Set<int> weeks,
  }) {
    sessions
        .putIfAbsent(
          (day, from, to, room),
          () => _SessionBuilder(day: day, from: from, to: to, room: room),
        )
        .weeks
        .addAll(weeks);
  }
}

/// 矩阵型课表的版式：表头行、节次行（0-based 行下标 → 节次）、列 → 星期。
class _MatrixLayout {
  _MatrixLayout({
    required this.headerRowIndex,
    required this.periodByRow,
    required this.dayByColumn,
  });

  final int headerRowIndex;
  final Map<int, int> periodByRow;
  final Map<int, int> dayByColumn;

  int get firstPeriodRow =>
      periodByRow.keys.reduce((a, b) => a < b ? a : b);
  int get lastPeriodRow => periodByRow.keys.reduce((a, b) => a > b ? a : b);

  List<int> get dayColumns => dayByColumn.keys.toList()..sort();
}

/// 矩阵课程格里的一门课（一个格子可能含多门课）。
class _MatrixCourseBlock {
  _MatrixCourseBlock(this.name);

  final String name;
  final List<_MatrixSegment> segments = <_MatrixSegment>[];
}

/// 一门课的一段排课：自己的周次与教室（教师不入库）。
class _MatrixSegment {
  _MatrixSegment({required this.weeks, required this.room});

  final Set<int> weeks;
  final String room;
}

// ---------------------------------------------------------------------------
// 表头定位与列解析
// ---------------------------------------------------------------------------

String _cleanCellText(String text) =>
    text.trim().replaceAll(_kWhitespaceRe, ' ');

/// 单元格内按换行拆行，逐行做 trim + 空白压缩；空行丢掉。
List<String> _cleanCellLines(String text) {
  final out = <String>[];
  for (final line in text.split(RegExp(r'\r\n|\r|\n'))) {
    final cleaned = _cleanCellText(line);
    if (cleaned.isNotEmpty) out.add(cleaned);
  }
  return out;
}

/// 表头归一：全角数字/横线转半角、去首尾空白、去所有空白（含 `\u3000`）。
String _normalizeHeaderName(String text) =>
    normalizeWidth(_cleanCellText(text)).replaceAll(_kWhitespaceRe, '');

bool _isEmptyRow(List<String> cells) => cells.every((cell) => cell.isEmpty);

/// 第一行非空行（没有则返回 null）；没认出表头时拿它当「当前表头」提示给用户。
_Row? _firstNonEmptyRow(List<_Row> rows) {
  for (final row in rows) {
    if (!_isEmptyRow(row.cells)) return row;
  }
  return null;
}

/// 一行非空单元格拼成 `A / B / C`，用于报错里的「当前表头」。
String _rowText(List<String> cells) {
  final parts = [
    for (final cell in cells)
      if (cell.trim().isNotEmpty) cell.trim(),
  ];
  return parts.isEmpty ? '（空）' : parts.join(' / ');
}

/// 在前 10 个非空行里找第一个「认出至少 2 个字段」的行当候选表头。
_HeaderMatch? _findHeader(List<_Row> rows) {
  var nonEmptySeen = 0;
  for (var i = 0; i < rows.length && nonEmptySeen < _kHeaderScanLimit; i++) {
    final row = rows[i];
    if (_isEmptyRow(row.cells)) continue;
    nonEmptySeen++;
    final match = _matchHeaderRow(row.cells, i, row.number);
    if (match != null) return match;
  }
  return null;
}

/// 把一行当表头试认：只做精确别名匹配；认出的字段数不足 2 个返回 null。
_HeaderMatch? _matchHeaderRow(List<String> cells, int rowIndex, int rowNumber) {
  final columns = <_Field, int>{};
  final weekColumns = <int>[];
  final rawNames = <String>[];
  for (var i = 0; i < cells.length; i++) {
    final raw = cells[i].trim();
    if (raw.isEmpty) continue;
    rawNames.add(raw);
    final name = _normalizeHeaderName(raw);
    if (name == _kWeekAlias) {
      weekColumns.add(i);
      continue;
    }
    final field = _kColumnAliases[name];
    if (field != null && !columns.containsKey(field)) {
      columns[field] = i;
    }
  }
  if (columns.length + (weekColumns.isNotEmpty ? 1 : 0) < 2) return null;
  return _HeaderMatch(
    rowIndex: rowIndex,
    rowNumber: rowNumber,
    columns: columns,
    rawNames: rawNames,
    weekColumns: weekColumns,
  );
}

/// 解析表头里最终要用的列；「周」歧义、缺列都在这里报中文错误。
_Columns _resolveColumns(_HeaderMatch header) {
  final columns = Map<_Field, int>.from(header.columns);
  final weekColumns = header.weekColumns;

  // 「周」只补给尚未确定的那一列；星期和周次都没确定时绝不猜（只有一个「周」更不猜）。
  final dayKnown = columns.containsKey(_Field.day);
  final weekKnown = columns.containsKey(_Field.week);
  if (!dayKnown && !weekKnown) {
    if (weekColumns.isNotEmpty) {
      throw const FormatException(_kAmbiguousWeekMessage);
    }
  } else if (!dayKnown) {
    if (weekColumns.isNotEmpty) columns[_Field.day] = weekColumns.first;
  } else if (!weekKnown) {
    if (weekColumns.isNotEmpty) columns[_Field.week] = weekColumns.first;
  }
  // 两列都已确定时，多余的「周」直接忽略。

  final periodCol = columns[_Field.period];
  int? startCol;
  int? endCol;
  final missing = <({String label, String hint})>[];

  if (!columns.containsKey(_Field.name)) {
    missing.add((label: '课名', hint: '课程名称 / 课程 / 课名 / 名称'));
  }
  if (!columns.containsKey(_Field.day)) {
    missing.add((label: '星期', hint: '星期 / 周几 / 周'));
  }
  if (periodCol == null) {
    final hasStart = columns.containsKey(_Field.startPeriod);
    final hasEnd = columns.containsKey(_Field.endPeriod);
    if (hasStart && hasEnd) {
      startCol = columns[_Field.startPeriod];
      endCol = columns[_Field.endPeriod];
    } else if (hasStart) {
      missing.add((
        label: '结束节',
        hint: '结束节，和 开始节 一起用；或者直接用一列 节次 / 节次范围',
      ));
    } else if (hasEnd) {
      missing.add((
        label: '开始节',
        hint: '开始节，和 结束节 一起用；或者直接用一列 节次 / 节次范围',
      ));
    } else {
      missing.add((
        label: '节次',
        hint: '节次 / 节次范围，或者拆成 开始节 和 结束节 两列',
      ));
    }
  }
  if (!columns.containsKey(_Field.week)) {
    missing.add((label: '周次', hint: '周次 / 上课周次 / 周'));
  }
  if (missing.isNotEmpty) {
    throw FormatException(_missingColumnsMessage(missing));
  }

  return _Columns(
    name: columns[_Field.name]!,
    day: columns[_Field.day]!,
    week: columns[_Field.week]!,
    period: periodCol,
    startPeriod: startCol,
    endPeriod: endCol,
    room: columns[_Field.room],
  );
}

String _missingColumnsMessage(List<({String label, String hint})> missing) {
  if (missing.length == 1) {
    final m = missing.first;
    return '缺「${m.label}」列（表头要有一列叫 ${m.hint}）。';
  }
  final labels = missing.map((m) => '「${m.label}」').join();
  final hints = missing.map((m) => m.hint).join('；');
  return '缺$labels列（表头要有一列叫 $hints）。';
}

/// 表头之后、至少有一个非空单元格的行就是数据行；中间空行跳过但行号照算。
List<_Row> _dataRowsAfter(List<_Row> rows, int headerIndex) {
  final out = <_Row>[];
  for (var i = headerIndex + 1; i < rows.length; i++) {
    if (_isEmptyRow(rows[i].cells)) continue;
    // 底部打印人行（可能带姓名/学号）不作为课程行，也不进入任何报错/日志。
    if (_isPrintFooterRow(rows[i].cells)) continue;
    out.add(rows[i]);
  }
  return out;
}

// ---------------------------------------------------------------------------
// xlsx 单元格 → 文本
// ---------------------------------------------------------------------------

String _two(int n) => n.toString().padLeft(2, '0');

String _dateText(int year, int month, int day) =>
    '${year.toString().padLeft(4, '0')}-${_two(month)}-${_two(day)}';

/// 把 excel 包的单元格值转成可读文本（保留单元格内换行，供矩阵课表按行拆）：
/// - 文本取 plain text（含富文本子段拼接后的结果）；
/// - 整数/整数值的浮点去掉 `.0`（`3.0` → `"3"`），其余浮点原样；
/// - 日期 → `yyyy-MM-dd`，日期时间 → `yyyy-MM-dd HH:mm`，时间 → `HH:mm`；
/// - 公式：excel 4.0.6 的 [FormulaCellValue] 只带公式文本、拿不到缓存计算值
///   （`t="str"` 的公式才带结果字符串），所以退化成公式文本，至少不丢格子、不崩。
String _xlsxCellText(CellValue? value) {
  if (value == null) return '';
  String text;
  if (value is TextCellValue) {
    text = value.value.toString();
  } else if (value is IntCellValue) {
    text = value.value.toString();
  } else if (value is DoubleCellValue) {
    final v = value.value;
    text = v.isFinite && v == v.roundToDouble()
        ? v.toInt().toString()
        : v.toString();
  } else if (value is BoolCellValue) {
    text = value.value ? 'TRUE' : 'FALSE';
  } else if (value is DateCellValue) {
    text = _dateText(value.year, value.month, value.day);
  } else if (value is DateTimeCellValue) {
    text = _dateText(value.year, value.month, value.day);
    if (value.hour != 0 || value.minute != 0 || value.second != 0) {
      text = '$text ${_two(value.hour)}:${_two(value.minute)}';
    }
  } else if (value is TimeCellValue) {
    text = '${_two(value.hour)}:${_two(value.minute)}';
  } else if (value is FormulaCellValue) {
    text = value.formula;
  } else {
    text = value.toString();
  }
  return text;
}

// ---------------------------------------------------------------------------
// CSV 切分
// ---------------------------------------------------------------------------

String _detectCsvDelimiter(String source) {
  for (final line in source.split(RegExp(r'\r\n|\n|\r'))) {
    if (line.trim().isEmpty) continue;
    return !line.contains(',') && line.contains('\t') ? '\t' : ',';
  }
  return ',';
}

/// 手写 CSV 切分：支持引号字段（引号内逗号、`""` 转义、换行）、`\r\n`/`\n`/`\r`。
///
/// 返回所有记录（包括全空记录，行号按记录序号 1-based 计），字段做 trim + 空白压缩。
List<_Row> _parseCsvRows(String source, String delimiter) {
  final records = <List<String>>[];
  var cells = <String>[];
  var field = StringBuffer();
  var inQuotes = false;

  void endField() {
    cells.add(_cleanCellText(field.toString()));
    field = StringBuffer();
  }

  void endRecord() {
    endField();
    records.add(cells);
    cells = <String>[];
  }

  var i = 0;
  final n = source.length;
  while (i < n) {
    final ch = source[i];
    if (inQuotes) {
      if (ch == '"') {
        if (i + 1 < n && source[i + 1] == '"') {
          // "" 转义成一个引号。
          field.write('"');
          i += 2;
          continue;
        }
        inQuotes = false;
        i++;
        continue;
      }
      // 引号内的逗号、换行、tab 都是字段内容（换行稍后由清洗压成空格）。
      field.write(ch);
      i++;
      continue;
    }
    if (ch == '"' && field.toString().trim().isEmpty) {
      // 只有字段开头（前面最多是空白）的引号才开启引号字段。
      field = StringBuffer();
      inQuotes = true;
      i++;
      continue;
    }
    if (ch == delimiter) {
      endField();
      i++;
      continue;
    }
    if (ch == '\r') {
      endRecord();
      i += (i + 1 < n && source[i + 1] == '\n') ? 2 : 1;
      continue;
    }
    if (ch == '\n') {
      endRecord();
      i++;
      continue;
    }
    field.write(ch);
    i++;
  }
  // 末尾没有换行时，把最后一个字段/记录补上；结尾是换行则已经收过记录。
  if (field.length > 0 || cells.isNotEmpty) {
    endRecord();
  }
  return <_Row>[
    for (var r = 0; r < records.length; r++) _Row(r + 1, records[r]),
  ];
}

// ---------------------------------------------------------------------------
// 单元格文本解析
// ---------------------------------------------------------------------------

const Map<String, int> _kChineseWeekdays = <String, int>{
  '一': 1,
  '二': 2,
  '三': 3,
  '四': 4,
  '五': 5,
  '六': 6,
  '日': 7,
  '天': 7,
  '七': 7,
};

const Map<String, int> _kEnglishWeekdays = <String, int>{
  'mon': 1,
  'monday': 1,
  'tue': 2,
  'tues': 2,
  'tuesday': 2,
  'wed': 3,
  'wednesday': 3,
  'thu': 4,
  'thur': 4,
  'thurs': 4,
  'thursday': 4,
  'fri': 5,
  'friday': 5,
  'sat': 6,
  'saturday': 6,
  'sun': 7,
  'sunday': 7,
};

/// 星期：`周一`/`星期一`/`礼拜一`/`一`/`1` … `周日`/`周天`/`星期日`/`星期天`/`日`/`天`/`七`/`7`，
/// 以及英文 `Mon/Monday` … `Sun/Sunday`（大小写不敏感）。1=周一 … 7=周日。认不出返回 null。
int? _parseWeekday(String raw) {
  final s = normalizeWidth(raw).trim().replaceAll(_kWhitespaceRe, '');
  if (s.isEmpty) return null;

  // 英文缩写/全称：大小写不敏感，允许末尾带点（Mon.）。
  final lower = s.toLowerCase().replaceAll(RegExp(r'\.+$'), '');
  final english = _kEnglishWeekdays[lower];
  if (english != null) return english;

  // 可带「星期 / 礼拜 / 周」前缀。
  var token = s;
  for (final prefix in const <String>['星期', '礼拜', '周']) {
    if (token.startsWith(prefix)) {
      token = token.substring(prefix.length);
      break;
    }
  }
  if (token.isEmpty) return null;
  final chinese = _kChineseWeekdays[token];
  if (chinese != null) return chinese;
  final numeric = int.tryParse(token);
  if (numeric != null && numeric >= 1 && numeric <= 7) return numeric;
  return null;
}

/// 节次文本归一：全角数字/横线转半角、去空白、`～`→`~`、去「第」前缀与「节」后缀。
String _normalizePeriodText(String raw) {
  var s = normalizeWidth(raw);
  s = s.replaceAll(_kWhitespaceRe, '');
  s = s.replaceAll('～', '~').replaceAll('〜', '~');
  if (s.startsWith('第')) s = s.substring(1);
  if (s.endsWith('节')) s = s.substring(0, s.length - 1);
  return s;
}

FormatException _badPeriodError(int rowNumber, String raw) => FormatException(
    '第 $rowNumber 行「节次」看不懂：“$raw”（写成 1-2、5~6、第3,4节 这样）。');

FormatException _periodOutOfRangeError(int rowNumber, String raw) =>
    FormatException('第 $rowNumber 行「节次」超出范围：“$raw”（只支持 1–12 节）。');

/// 解析单列「节次」：`1-2`、`5~6`、`5～6`、`5至6`、`第3,4节`、`3,4`、`第3-4节`、`3`、`第3节`、`3-4`。
///
/// 逗号/顿号列表里的多个节次必须连成一段（`3,4` → 3–4，`3,5` 报看不懂），
/// 返回的 from/to 保证 from <= to；范围只支持 1..12 节。
({int from, int to}) _parsePeriodText(String raw, int rowNumber) {
  final s = _normalizePeriodText(raw);
  final values = <int>[];
  var ok = s.isNotEmpty;
  if (ok) {
    for (final piece in s.split(_kPeriodSeparatorRe)) {
      final m = _kPeriodRangeRe.firstMatch(piece);
      if (m == null) {
        ok = false;
        break;
      }
      var a = int.parse(m.group(1)!);
      var b = m.group(2) == null ? a : int.parse(m.group(2)!);
      if (a > b) {
        final t = a;
        a = b;
        b = t;
      }
      for (var v = a; v <= b; v++) {
        values.add(v);
      }
    }
  }
  if (!ok) throw _badPeriodError(rowNumber, raw);
  for (final v in values) {
    if (v < 1 || v > _kMaxPeriod) {
      throw _periodOutOfRangeError(rowNumber, raw);
    }
  }
  final sorted = values.toSet().toList()..sort();
  for (var i = 1; i < sorted.length; i++) {
    if (sorted[i] != sorted[i - 1] + 1) throw _badPeriodError(rowNumber, raw);
  }
  return (from: sorted.first, to: sorted.last);
}

/// 解析拆开的「开始节」/「结束节」：各自是 1..12 的整数（允许 `第3节` 写法）。
int _parsePeriodNumber(String raw, int rowNumber) {
  final s = _normalizePeriodText(raw);
  final value = RegExp(r'^\d{1,2}$').hasMatch(s) ? int.parse(s) : null;
  if (value == null) throw _badPeriodError(rowNumber, raw);
  if (value < 1 || value > _kMaxPeriod) {
    throw _periodOutOfRangeError(rowNumber, raw);
  }
  return value;
}

/// 拆列节次：各自解析成整数后按 from/to 输出；写反了（4 → 3）自动保证 from <= to。
({int from, int to}) _parseSplitPeriod(
  String fromRaw,
  String toRaw,
  int rowNumber,
) {
  final a = _parsePeriodNumber(fromRaw, rowNumber);
  final b = _parsePeriodNumber(toRaw, rowNumber);
  return a <= b ? (from: a, to: b) : (from: b, to: a);
}

/// 周次：trim 后如以「第」开头去掉「第」，再复用 [parseWeeksText]（认全角、单双周、列表）。
Set<int>? _parseWeeksCell(String raw) {
  var s = raw.trim();
  if (s.startsWith('第')) s = s.substring(1).trim();
  return parseWeeksText(s);
}

// ---------------------------------------------------------------------------
// 矩阵型课表（教务打印版：星期 × 节次）
// ---------------------------------------------------------------------------

const Map<String, int> _kChinesePeriodNumbers = <String, int>{
  '一': 1,
  '二': 2,
  '三': 3,
  '四': 4,
  '五': 5,
  '六': 6,
  '七': 7,
  '八': 8,
  '九': 9,
  '十': 10,
  '十一': 11,
  '十二': 12,
};

final RegExp _kMatrixDayHeaderRe =
    RegExp(r'^(?:星期|周|礼拜)[一二三四五六日天]$');
final RegExp _kMatrixWeekPrefixRe = RegExp(
  r'^\s*(?:(?:第\s*)?\d{1,2}\s*[-–—~〜至]\s*\d{1,2}\s*(?:单周|双周|周)?'
  r'|(?:第\s*)?\d{1,2}\s*(?:单周|双周|周))'
  r'(?:\s*[,，、;；]\s*(?:(?:第\s*)?\d{1,2}\s*[-–—~〜至]\s*\d{1,2}\s*'
  r'(?:单周|双周|周)?|(?:第\s*)?\d{1,2}\s*(?:单周|双周|周)))*',
);
final RegExp _kMatrixCourseCodeRe = RegExp(r'^(.*?)\s*([A-Za-z]\d{5,})\s*$');
final RegExp _kMatrixWeekStopRe = RegExp(r'[\[/／\s]');
final RegExp _kSafeLogSheetNameRe = RegExp(
  r'^(?:课表|课程表|课表\d+|说明|说明\d+|Sheet\d*|sheet\d*|Timetable|timetable)$',
);
final RegExp _kMatrixWeekMarkerRe = RegExp(r'(?:单周|双周|周)');

/// 修 openpyxl 等工具写出的小毛病，让 excel 4.0.6 能解码；返回 null 表示不需要或修不了。
///
/// - 关系目标 `/xl/...` → 相对 `xl/` 的路径（excel 4.0.6 会再拼一次 `xl/`）；
/// - 没有 `<t>` 的空 `inlineStr` 单元格 → 补一个空 `<is><t></t></is>`（否则空引用崩溃）。
List<int>? _repairXlsxForDecoder(List<int> bytes) {
  try {
    final archive = ZipDecoder().decodeBytes(bytes);
    var changed = false;
    final rels = archive.findFile('xl/_rels/workbook.xml.rels');
    if (rels != null) {
      final raw = utf8.decode(rels.content as List<int>, allowMalformed: true);
      if (raw.contains('Target="/xl/')) {
        final fixed = raw.replaceAll('Target="/xl/', 'Target="');
        archive.addFile(
          ArchiveFile.string('xl/_rels/workbook.xml.rels', fixed),
        );
        changed = true;
      }
    }
    for (final file in archive.files.toList()) {
      if (!file.name.startsWith('xl/worksheets/') ||
          !file.name.endsWith('.xml')) {
        continue;
      }
      final xml = utf8.decode(file.content as List<int>, allowMalformed: true);
      var fixed = xml.replaceAllMapped(
        RegExp(r'(<c\b[^>]*\bt="inlineStr"[^>]*>)\s*</c>'),
        (m) => '${m[1]}<is><t></t></is></c>',
      );
      fixed = fixed.replaceAllMapped(
        RegExp(r'(<c\b[^>]*\bt="inlineStr"[^>]*?)\s*/>'),
        (m) => '${m[1]}><is><t></t></is></c>',
      );
      if (fixed != xml) {
        archive.addFile(ArchiveFile.string(file.name, fixed));
        changed = true;
      }
    }
    if (!changed) return null;
    return ZipEncoder().encode(archive);
  } catch (_) {
    return null;
  }
}

/// 工作表名只有是通用名时才进日志；可能带姓名/学号的表名一律换成序号。
String _sheetLogLabel(_Sheet sheet, int index) {
  final name = sheet.name.trim();
  return _kSafeLogSheetNameRe.hasMatch(name)
      ? '工作表「$name」'
      : '第 ${index + 1} 个工作表';
}

_CellRange? _parseCellRange(String ref) {
  final parts = ref.split(':');
  if (parts.length != 2) return null;
  try {
    final a = CellIndex.indexByString(parts[0]);
    final b = CellIndex.indexByString(parts[1]);
    return _CellRange(
      rowStart: a.rowIndex < b.rowIndex ? a.rowIndex : b.rowIndex,
      rowEnd: a.rowIndex > b.rowIndex ? a.rowIndex : b.rowIndex,
      colStart:
          a.columnIndex < b.columnIndex ? a.columnIndex : b.columnIndex,
      colEnd: a.columnIndex > b.columnIndex ? a.columnIndex : b.columnIndex,
    );
  } catch (_) {
    return null;
  }
}

_CellRange? _mergedRangeStartingAt(
  List<_CellRange> ranges,
  int row,
  int col,
) {
  for (final range in ranges) {
    if (range.rowStart == row && range.colStart == col) return range;
  }
  return null;
}

_CellRange? _mergedRangeCovering(
  List<_CellRange> ranges,
  int row,
  int col,
) {
  for (final range in ranges) {
    if (range.contains(row, col)) return range;
  }
  return null;
}

int? _parseMatrixPeriodLabel(String raw) {
  final s = normalizeWidth(raw).replaceAll(_kWhitespaceRe, '');
  final m = RegExp(r'^第([一二三四五六七八九十]+|\d{1,2})节$').firstMatch(s);
  if (m == null) return null;
  final token = m.group(1)!;
  final value = int.tryParse(token) ?? _kChinesePeriodNumbers[token];
  if (value == null || value < 1 || value > _kMaxPeriod) return null;
  return value;
}

int? _parseMatrixDayHeader(String raw) {
  final s = normalizeWidth(raw).replaceAll(_kWhitespaceRe, '');
  if (!_kMatrixDayHeaderRe.hasMatch(s)) return null;
  return _parseWeekday(s);
}

/// 判定矩阵型版式：A 列至少 3 个「第N节」，且节次行上方存在「星期X」表头行。
_MatrixLayout? _detectMatrixLayout(_Sheet sheet) {
  final periodByRow = <int, int>{};
  for (var i = 0; i < sheet.rows.length; i++) {
    final cells = sheet.rows[i].cells;
    if (cells.isEmpty) continue;
    final period = _parseMatrixPeriodLabel(cells.first);
    if (period != null) periodByRow[i] = period;
  }
  if (periodByRow.length < 3) return null;

  final firstPeriodRow = periodByRow.keys.reduce((a, b) => a < b ? a : b);
  for (var i = 0; i < firstPeriodRow; i++) {
    final row = sheet.rows[i];
    final dayByColumn = <int, int>{};
    for (var c = 0; c < row.cells.length; c++) {
      final day = _parseMatrixDayHeader(row.cells[c]);
      if (day == null) continue;
      final merged = _mergedRangeStartingAt(sheet.mergedRanges, i, c);
      final startCol = merged?.colStart ?? c;
      final endCol = merged?.colEnd ?? c;
      for (var col = startCol; col <= endCol; col++) {
        dayByColumn[col] = day;
      }
    }
    if (dayByColumn.isEmpty) continue;
    return _MatrixLayout(
      headerRowIndex: i,
      periodByRow: periodByRow,
      dayByColumn: dayByColumn,
    );
  }
  return null;
}

String _cellTextAt(_Row row, int index) {
  if (index < 0 || index >= row.cells.length) return '';
  return row.cells[index];
}

int? _matrixPeriodAtOrBefore(_MatrixLayout layout, int row) {
  final exact = layout.periodByRow[row];
  if (exact != null) return exact;
  final earlier = layout.periodByRow.keys.where((r) => r <= row).toList()
    ..sort();
  if (earlier.isEmpty) return null;
  return layout.periodByRow[earlier.last];
}

bool _isMatrixAssessmentLine(String line) {
  final s = line.replaceAll(_kWhitespaceRe, '');
  return RegExp(r'^(?:考试|考查|考核)(?:方式)?[/／:：]').hasMatch(s) ||
      s.startsWith('考核方式');
}

String? _parseMatrixCourseLine(String line) {
  final m = _kMatrixCourseCodeRe.firstMatch(line);
  if (m == null) return null;
  final name = m.group(1)!.trim();
  return name.isEmpty ? null : name;
}

Set<int>? _parseMatrixWeeksText(String raw) {
  var s = raw.trim();
  if (s.startsWith('第')) s = s.substring(1).trim();
  return parseWeeksText(s);
}

/// 周次后面的「教师 校区 教室」：教师丢弃，校区 + 教室原样拼。
String _parseMatrixRoom(String tail) {
  final tokens = tail
      .split(_kWhitespaceRe)
      .map((t) => t.trim())
      .where((t) => t.isNotEmpty)
      .toList();
  if (tokens.isEmpty) return '';
  final campusIndex = tokens.indexWhere((t) => t.contains('校区'));
  if (campusIndex >= 0) {
    final campus = tokens[campusIndex];
    final rest = tokens.sublist(campusIndex + 1).join(' ');
    return rest.isEmpty ? campus : '$campus $rest';
  }
  // 没有「校区」字样时按固定四段理解：第一段是教师，其余原样拼成教室。
  if (tokens.length >= 2) return tokens.sublist(1).join(' ');
  return '';
}

_MatrixSegment? _parseMatrixScheduleLine(String line) {
  final match = _kMatrixWeekPrefixRe.firstMatch(line);
  if (match == null) return null;
  final weekText = match.group(0)!;
  // 至少有一个周次片段带「周」/单周/双周，避免把纯数字班级名当周次。
  if (!_kMatrixWeekMarkerRe.hasMatch(weekText)) return null;
  final weeks = _parseMatrixWeeksText(weekText);
  if (weeks == null) return null;
  final tail = line.substring(match.end).trim();
  return _MatrixSegment(weeks: weeks, room: _parseMatrixRoom(tail));
}

/// 把一格课程文本拆成若干门课，每门课带自己的多段周次/教室。
///
/// 样例格内结构：班级 / 课程名+代码 / 多行「周次 教师 校区 教室」/ 考核方式。
/// 一个格子里可能有连续多门课（如周五 5–6 节）；教师与考核方式不保存。
List<_MatrixCourseBlock> _parseMatrixBlocks(List<String> lines) {
  final blocks = <_MatrixCourseBlock>[];
  _MatrixCourseBlock? current;
  String? pendingName;
  void flush() {
    if (current != null) {
      blocks.add(current!);
      current = null;
    }
  }

  for (final raw in lines) {
    final line = raw.trim();
    if (line.isEmpty) continue;
    if (_isMatrixAssessmentLine(line)) {
      final active = current;
      if (active != null && active.segments.isNotEmpty) flush();
      pendingName = null;
      continue;
    }
    final segment = _parseMatrixScheduleLine(line);
    if (segment != null) {
      final active = current;
      if (active != null) {
        active.segments.add(segment);
      } else {
        // 兼容没有课程代码的矩阵课程格：周次行前最近一行就是课程名。
        final name = pendingName;
        if (name != null && name.isNotEmpty) {
          current = _MatrixCourseBlock(name)..segments.add(segment);
        }
      }
      continue;
    }
    final courseName = _parseMatrixCourseLine(line);
    if (courseName != null) {
      if (current != null) flush();
      current = _MatrixCourseBlock(courseName);
      pendingName = null;
      continue;
    }
    // 班级行（或无法识别的说明行）：当前课程已排完就收口，否则忽略。
    final active = current;
    if (active != null && active.segments.isNotEmpty) flush();
    pendingName = line;
  }
  flush();
  return blocks;
}

FormatException _matrixCellError(int rowNumber, int day, int from, int to) {
  final weekday = '一二三四五六日'[day - 1];
  return FormatException(
    '矩阵课表第 $rowNumber 行（周$weekday 第 $from–$to 节）的课程格没认出完整排课信息；'
    '请确认格内按「班级 / 课程名+代码 / 周次 教师 校区 教室 / 考核方式」分行。',
  );
}

/// 去掉教学班名称里的 `[...]` 与末尾 `-Axxxxxx`，得到课名。
String _stripUnscheduledSuffix(String raw) {
  var s = raw.replaceAll(RegExp(r'\[[^\]]*\]'), '').trim();
  s = s.replaceAll(RegExp(r'\s*-[A-Za-z]\d{5,}\s*$'), '').trim();
  return s;
}

Set<int>? _parseLeadingWeeks(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return null;
  final stop = _kMatrixWeekStopRe.firstMatch(s);
  final prefix = (stop == null ? s : s.substring(0, stop.start)).trim();
  if (prefix.isEmpty) return null;
  return _parseMatrixWeeksText(prefix);
}

/// 打印人行（可能带姓名/学号）：只认「打印人 / 打印时间」，避免误伤「3D打印技术」。
bool _isPrintFooterRow(List<String> cells) {
  final compact = cells.join().replaceAll(_kWhitespaceRe, '');
  return compact.contains('打印人') || compact.contains('打印时间');
}

/// 读底部「未排具体节次课程」：表头 教学班名称 / 上课校区 / 上课周次 / 上课对象 / 备注。
List<({String title, Set<int>? weeks})> _parseMatrixUnscheduled(
  _Sheet sheet,
  _MatrixLayout layout,
) {
  final rows = sheet.rows;
  var marker = -1;
  for (var i = layout.lastPeriodRow + 1; i < rows.length; i++) {
    final cells = rows[i].cells;
    if (cells.isEmpty) continue;
    final first = cells.first.trim();
    // 打印人/打印时间行可能带姓名学号：不解析、不进入任何输出。
    if (_isPrintFooterRow(cells)) continue;
    if (_normalizeHeaderName(first).contains('未排具体节次课程')) {
      marker = i;
      break;
    }
  }
  if (marker < 0) return const [];

  var header = -1;
  for (var i = marker + 1; i < rows.length && i <= marker + 10; i++) {
    final cells = rows[i].cells;
    if (cells.any((c) => _normalizeHeaderName(c) == '教学班名称')) {
      header = i;
      break;
    }
  }
  if (header < 0) return const [];

  var nameCol = -1;
  var weeksCol = -1;
  final headerCells = rows[header].cells;
  for (var c = 0; c < headerCells.length; c++) {
    final label = _normalizeHeaderName(headerCells[c]);
    if (label.isEmpty) continue;
    if (nameCol < 0 && label == '教学班名称') nameCol = c;
    if (weeksCol < 0 && (label == '上课周次' || label == '周次')) weeksCol = c;
  }
  if (nameCol < 0) return const [];

  final out = <({String title, Set<int>? weeks})>[];
  for (var i = header + 1; i < rows.length; i++) {
    final cells = rows[i].cells;
    if (_isPrintFooterRow(cells)) break;
    if (cells.every((c) => c.isEmpty)) continue;
    final rawName = nameCol < cells.length ? cells[nameCol].trim() : '';
    if (rawName.isEmpty) continue;
    final title = _stripUnscheduledSuffix(rawName);
    if (title.isEmpty) continue;
    final rawWeeks = weeksCol >= 0 && weeksCol < cells.length
        ? cells[weeksCol].trim()
        : '';
    out.add((title: title, weeks: _parseLeadingWeeks(rawWeeks)));
  }
  return out;
}

PdfTimetable _buildMatrixTimetable({
  required _Sheet sheet,
  required _MatrixLayout layout,
  required void Function(String message)? log,
}) {
  final builders = <String, _CourseBuilder>{};
  final allWeeks = <int>{};
  final periodRows = layout.periodByRow.keys.toList()..sort();
  final dayColumns = layout.dayColumns;
  var courseCellCount = 0;

  for (final rowIndex in periodRows) {
    final row = sheet.rows[rowIndex];
    for (final colIndex in dayColumns) {
      final text = _cellTextAt(row, colIndex);
      if (text.isEmpty) continue;
      final merged =
          _mergedRangeCovering(sheet.mergedRanges, rowIndex, colIndex);
      // 合并区域只有左上角有值；其余位置即使有残留也跳过，避免重复。
      if (merged != null &&
          (merged.rowStart != rowIndex || merged.colStart != colIndex)) {
        continue;
      }
      final range = merged ??
          _CellRange(
            rowStart: rowIndex,
            colStart: colIndex,
            rowEnd: rowIndex,
            colEnd: colIndex,
          );
      final day = layout.dayByColumn[colIndex];
      if (day == null) continue;
      final startPeriod =
          layout.periodByRow[range.rowStart] ?? layout.periodByRow[rowIndex];
      final endPeriod = _matrixPeriodAtOrBefore(layout, range.rowEnd);
      if (startPeriod == null || endPeriod == null) continue;
      final from = startPeriod <= endPeriod ? startPeriod : endPeriod;
      final to = startPeriod <= endPeriod ? endPeriod : startPeriod;

      courseCellCount++;
      final blocks = _parseMatrixBlocks(row.linesAt(colIndex));
      if (blocks.isEmpty) throw _matrixCellError(row.number, day, from, to);
      for (final block in blocks) {
        if (block.segments.isEmpty) {
          throw _matrixCellError(row.number, day, from, to);
        }
        for (final segment in block.segments) {
          allWeeks.addAll(segment.weeks);
          builders
              .putIfAbsent(block.name, () => _CourseBuilder(block.name))
              .add(
                day: day,
                from: from,
                to: to,
                room: segment.room,
                weeks: segment.weeks,
              );
        }
      }
    }
  }

  final unscheduled = _parseMatrixUnscheduled(sheet, layout);
  for (final item in unscheduled) {
    final weeks = item.weeks;
    if (weeks != null) allWeeks.addAll(weeks);
  }

  final courses = _buildCoursesFromBuilders(builders);
  for (final item in unscheduled) {
    courses.add(
      PdfCourse(note: courses.length + 1, name: item.title, credits: ''),
    );
  }
  if (courses.isEmpty) throw const FormatException(_kNoCourseRowsMessage);

  final weeksSorted = allWeeks.toList()..sort();
  log?.call(
    '解析到 ${courses.length} 门课（有排课 ${builders.length} 门、'
    '未排课 ${unscheduled.length} 门）、$courseCellCount 个课程格、'
    '${weeksSorted.length} 个教学周',
  );
  return PdfTimetable(weeks: weeksSorted, courses: courses, semesterStart: null);
}

// ---------------------------------------------------------------------------
// 行解析与合并
// ---------------------------------------------------------------------------

PdfTimetable _buildTimetable({
  required _Columns columns,
  required List<_Row> dataRows,
  required void Function(String message)? log,
}) {
  // 行数先查：超过 200 行时不管行内容写得怎样，都先提示只保留课表部分。
  if (dataRows.length > _kMaxDataRows) {
    throw const FormatException(_kTooManyRowsMessage);
  }
  if (dataRows.isEmpty) throw const FormatException(_kNoCourseRowsMessage);

  final allWeeks = <int>{};
  // key 用课名原文（课名完全相同才合并）；Map 保持首次出现顺序 → note = 1..N。
  final builders = <String, _CourseBuilder>{};

  for (final row in dataRows) {
    final rowNumber = row.number;
    String cell(int? index) {
      if (index == null || index < 0 || index >= row.cells.length) return '';
      return row.cells[index];
    }

    final name = cell(columns.name);
    if (name.isEmpty) {
      throw FormatException('第 $rowNumber 行缺「课名」。');
    }

    final dayText = cell(columns.day);
    final day = _parseWeekday(dayText);
    if (day == null) {
      throw FormatException(
          '第 $rowNumber 行「星期」看不懂：“$dayText”（写成 周一 / 星期一 / 1 这样）。');
    }

    final ({int from, int to}) span;
    if (columns.splitPeriod) {
      span = _parseSplitPeriod(
        cell(columns.startPeriod),
        cell(columns.endPeriod),
        rowNumber,
      );
    } else {
      span = _parsePeriodText(cell(columns.period), rowNumber);
    }

    final weekText = cell(columns.week);
    final weeks = _parseWeeksCell(weekText);
    if (weeks == null) {
      throw FormatException(
          '第 $rowNumber 行「周次」看不懂：“$weekText”（写成 1-16、1-16 单周、4-15 周 这样）。');
    }

    // 教室可选：列不存在或格子为空都记空串；教师列不读。
    final room = cell(columns.room);

    allWeeks.addAll(weeks);
    builders
        .putIfAbsent(name, () => _CourseBuilder(name))
        .add(day: day, from: span.from, to: span.to, room: room, weeks: weeks);
  }

  final weeksSorted = allWeeks.toList()..sort();
  final courses = _buildCoursesFromBuilders(builders);

  log?.call('解析到 ${courses.length} 门课、${dataRows.length} 行数据、'
      '${weeksSorted.length} 个教学周');
  return PdfTimetable(weeks: weeksSorted, courses: courses, semesterStart: null);
}

/// 把已收集的课程块按首次出现顺序变成 [PdfCourse]，同 key 的 session 已并好周次。
List<PdfCourse> _buildCoursesFromBuilders(
  Map<String, _CourseBuilder> builders,
) {
  final courses = <PdfCourse>[];
  for (final builder in builders.values) {
    // note 按课程首次出现顺序 1..N。
    final course = PdfCourse(
      note: courses.length + 1,
      name: builder.name,
      credits: '',
    );
    final sessions = builder.sessions.values.toList()
      ..sort((a, b) {
        var c = a.day.compareTo(b.day);
        if (c != 0) return c;
        c = a.from.compareTo(b.from);
        if (c != 0) return c;
        c = a.to.compareTo(b.to);
        if (c != 0) return c;
        // 同天同节次但教室不同时按教室排，保证输出顺序稳定。
        return a.room.compareTo(b.room);
      });
    for (final s in sessions) {
      course.sessions.add(
        PdfSession(
          day: s.day,
          startPeriod: s.from,
          endPeriod: s.to,
          room: s.room,
        )..weeks.addAll(s.weeks),
      );
    }
    courses.add(course);
  }
  return courses;
}
