// Excel（.xlsx）与 CSV 课表解析：自动识别表头列名，逐行读成 PdfTimetable。
//
// 只认表头别名（归一后精确匹配），认不出的列一律忽略，绝不按位置猜列。
// 一行一门课/一节课：课名、星期、节次、周次必填；教室可选；教师列识别后丢弃。
// 同名课合并成同一门 PdfCourse；(星期, 节次起, 节次止, 教室) 相同的行合并周次并集。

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

/// 解析 .xlsx 课表：读第一个带「课名」列的工作表。
///
/// 按 [Excel.tables] 顺序逐个 sheet 找候选表头（前 10 个非空行里认出至少 2 个字段）：
/// 有「课名」列的 sheet 就用；没有的记下当前表头继续看下一个；都不行才报错。
/// 空字节/空表 → 空文件提示；坏字节、非 xlsx、.xls → 打不开提示。
PdfTimetable parseXlsxTimetable(
  List<int> bytes, {
  void Function(String message)? log,
}) {
  if (bytes.isEmpty) throw const FormatException(_kEmptyFileMessage);

  final Map<String, Sheet> tables;
  try {
    tables = Excel.decodeBytes(bytes).tables;
  } catch (_) {
    // 坏 zip、缺 workbook.xml、.xls 老格式等都在这里统一成中文提示，
    // 异常类名/英文堆栈不进 message。
    throw const FormatException(_kBrokenXlsxMessage);
  }

  // 先把每个 sheet 转成「行号 + 文本单元格」，后面与 CSV 共用同一套表头/行解析。
  final sheets = <_Sheet>[];
  var hasAnyCell = false;
  for (final entry in tables.entries) {
    final rows = <_Row>[];
    try {
      final sheetRows = entry.value.rows;
      for (var r = 0; r < sheetRows.length; r++) {
        final cells = <String>[
          for (final data in sheetRows[r]) _xlsxCellText(data?.value),
        ];
        if (cells.any((cell) => cell.isNotEmpty)) hasAnyCell = true;
        // sheet 行号是 1-based：rows[0] 就是表格第 1 行。
        rows.add(_Row(r + 1, cells));
      }
    } catch (_) {
      throw const FormatException(_kBrokenXlsxMessage);
    }
    sheets.add(_Sheet(entry.key, rows));
  }
  if (!hasAnyCell) throw const FormatException(_kEmptyFileMessage);

  final notes = <String>[];
  _Sheet? chosenSheet;
  _HeaderMatch? chosenHeader;
  for (final sheet in sheets) {
    final header = _findHeader(sheet.rows);
    if (header == null) {
      final firstRow = _firstNonEmptyRow(sheet.rows);
      if (firstRow == null) {
        notes.add('工作表「${sheet.name}」是空的，没有表头也没有课程。');
      } else {
        notes.add('工作表「${sheet.name}」没认出表头（前 10 个非空行里要有 课程名称 / 课程 / 课名 / 名称、'
            '星期 / 周几、节次 / 节次范围、周次 / 上课周次 这类列名，缺「课名」列）。'
            '当前表头：${_rowText(firstRow.cells)}。');
      }
      continue;
    }
    if (!header.hasName) {
      // 缺「课名」那句写成独立整句，后面再给当前表头，方便直接看出这张表认出了什么。
      notes.add('工作表「${sheet.name}」缺「课名」列（表头要有一列叫 课程名称 / 课程 / 课名 / 名称）。'
          '当前表头：${header.headerText}。');
      continue;
    }
    chosenSheet = sheet;
    chosenHeader = header;
    break;
  }
  if (chosenSheet == null || chosenHeader == null) {
    throw FormatException('没有找到可用的课表工作表：${notes.join()}');
  }

  log?.call('使用工作表「${chosenSheet.name}」的表头（第 ${chosenHeader.rowNumber} 行）');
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
class _Row {
  const _Row(this.number, this.cells);

  final int number;
  final List<String> cells;
}

class _Sheet {
  const _Sheet(this.name, this.rows);

  final String name;
  final List<_Row> rows;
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

// ---------------------------------------------------------------------------
// 表头定位与列解析
// ---------------------------------------------------------------------------

String _cleanCellText(String text) =>
    text.trim().replaceAll(_kWhitespaceRe, ' ');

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

/// 把 excel 包的单元格值转成可读文本：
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
  return _cleanCellText(text);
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

  log?.call('解析到 ${courses.length} 门课、${dataRows.length} 行数据、'
      '${weeksSorted.length} 个教学周');
  return PdfTimetable(weeks: weeksSorted, courses: courses, semesterStart: null);
}
