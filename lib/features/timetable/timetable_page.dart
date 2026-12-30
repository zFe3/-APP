import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/design_tokens.dart';
import '../../app/icons/unipage_icons.dart';
import '../../app/providers.dart';
import '../../app/widgets/app_widgets.dart';
import '../../data/db/app_database.dart';
import '../../data/pdf_import_service.dart';
import '../../domain/timetable/course_parser.dart';
import '../../domain/timetable/excel_timetable_parser.dart';
import '../../domain/timetable/ics_timetable_parser.dart';
import '../../domain/timetable/pdf_import_plan.dart';
import '../../domain/timetable/pdf_timetable_parser.dart';
import '../../domain/timetable/period_times.dart';
import '../../domain/timetable/review_hints.dart';
import '../../domain/timetable/timetable_importer.dart';
import '../../domain/timetable/week_mask.dart';
import '../guide/guide_anchors.dart';
import '../guide/guide_content.dart';
import '../guide/guide_reveal.dart';
import '../help/help_content.dart';
import 'import_weeks_sheet.dart';
import 'pdf_review_page.dart';
import 'semester_settings_dialog.dart';
import 'semester_start_dialog.dart';

/// 把导入时的异常翻成用户看得懂的一句话 + 下一步动作。
///
/// 界面上不出现异常类名、路径或英文堆栈——那些只进日志。识别失败的原因
/// 无外乎几类：图打不开、空间不够、引擎没起来、图太大，分别给不同的建议。
String friendlyScanError(Object error) {
  final text = error.toString().toLowerCase();
  if (text.contains('no space') ||
      text.contains('enospc') ||
      text.contains('errno = 28')) {
    return '手机存储空间不够了，清出一点空间再试。';
  }
  if (text.contains('enoent') ||
      text.contains('no such file') ||
      text.contains('errno = 2')) {
    return '这张图好像已经不在相册里了，重新选一张。';
  }
  if (text.contains('out of memory') ||
      text.contains('oom') ||
      text.contains('allocation')) {
    return '这张图太大了，手机内存不够。先把截图裁到只剩课表再试。';
  }
  if (text.contains('decode') ||
      text.contains('codec') ||
      text.contains('image')) {
    return '这张图打不开。换一张截图，或者先把图片重新导出成 JPG 再试。';
  }
  if (text.contains('model') ||
      text.contains('onnx') ||
      text.contains('engine')) {
    return '识别引擎没启动起来。退出应用重开一次再试，还不行就重启手机。';
  }
  return '这张图没能识别出来。换一张更清楚的截图，或者退出应用重进后再试。';
}

/// PDF 导入失败时的中文提示：不把异常类名、英文堆栈或文件路径摊到界面上。
String friendlyPdfError(Object error) {
  final lower = error.toString().toLowerCase();
  if (error is FormatException) {
    final message = error.message.trim();
    if (message.isNotEmpty) {
      return '这份 PDF 没能导入：$message。'
          '请确认是大工教务导出的学生大课表 PDF，再试一次。';
    }
    return '这份 PDF 里没读出课表。换一份教务导出的学生大课表 PDF 再试。';
  }
  if (lower.contains('missingplugin') || lower.contains('no implementation')) {
    return '这台手机还不支持 PDF 导入，请更新到最新版本后再试。';
  }
  if (lower.contains('pick') || lower.contains('读取 pdf')) {
    return '没能打开文件选择器。重新点一次「导入课表」→「从文件导入」再试。';
  }
  return '这份 PDF 打不开或不是教务课表。换一份教务导出的 PDF 再试。';
}

/// 其他学校课表（Excel / CSV / ICS）导入失败时的中文提示。
///
/// 解析器抛的 [FormatException] 已经是写给用户看的中文原因（缺哪列、
/// 哪一行看不懂、文件太大等），这里只补一句前缀；异常类名与英文堆栈只进日志。
String friendlyOtherImportError(Object error) {
  final lower = error.toString().toLowerCase();
  if (error is FormatException) {
    final message = error.message.trim();
    if (message.isNotEmpty) {
      final ended =
          message.endsWith('。') ||
          message.endsWith('！') ||
          message.endsWith('？');
      return '这份课表没能导入：${ended ? message : '$message。'}';
    }
    return '这份课表里没读出课程。请检查文件内容后再试。';
  }
  if (lower.contains('missingplugin') || lower.contains('no implementation')) {
    return '这台手机还不支持这个导入方式，请更新到最新版本后再试。';
  }
  if (lower.contains('pick') || lower.contains('读取文件')) {
    return '没能打开文件选择器。重新点一次「导入课表」→「从文件导入」再试。';
  }
  return '这个文件打不开或不是课表文件。换一个文件再试。';
}

/// 文件导入失败的日志脱敏：只写安全摘要 + 堆栈，不把用户表格原文写进日志。
///
/// - [FormatException]：解析器给的面向用户的中文原因（已保证不含单元格/表头原文）；
/// - 其他异常：只记 runtimeType，不记 `toString()`（可能夹带文件内容、路径或原生错误原文）。
void _logFileImportFailure(Object error, StackTrace stack) {
  final String detail;
  if (error is FormatException) {
    final message = error.message.trim();
    detail = message.isEmpty ? 'FormatException' : 'FormatException：$message';
  } else {
    detail = error.runtimeType.toString();
  }
  debugPrint('文件导入失败：$detail\n$stack');
}

/// 取路径里的扩展名（小写、不含点）；没有扩展名返回空串。
String fileExtensionOf(String path) {
  final name = path.replaceAll('\\', '/').split('/').last;
  final dot = name.lastIndexOf('.');
  if (dot <= 0 || dot == name.length - 1) return '';
  return name.substring(dot + 1).toLowerCase();
}

/// 唯一的「导入课表」入口点开后的两项：截图（OCR）/ 文件（按扩展名分派）。
enum _ImportKind { screenshot, file }

/// 我的课表：一周一张格子，每门课是一个块。
///
/// 识别一定不会全对（截图来自各家教务 App，字号和配色都不一样），所以流程是
/// 「识别 → 逐条改 → 保存」，而不是「识别完直接信」；保存后还能点块直接改。
class TimetablePage extends ConsumerStatefulWidget {
  const TimetablePage({super.key});

  @override
  ConsumerState<TimetablePage> createState() => _TimetablePageState();
}

class _TimetablePageState extends ConsumerState<TimetablePage> {
  bool _busy = false;
  String? _error;

  /// 引导转发拖动 / 定位用的主滚动控制器（网格 / 未排课 / 引导期空态共用）。
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// 识别到哪一步了（给人看的中文），以及逐块识别的进度。
  String? _stage;
  int _stageDone = 0;
  int _stageTotal = 0;

  /// 当前选中的周（null = 跟随「本周」）；「未排课」是周次切换的最后一页。
  int? _selectedWeek;
  bool _showUnscheduled = false;

  /// 今天 | 周（默认「周」）；「今天」列出当前显示周里今天的课。
  bool _viewToday = false;

  /// 当前作息：导入过就按图上的，没导入过按本机默认。
  List<PeriodTime> get _periods =>
      ref.read(schedulePeriodsProvider).value ?? kDefaultPeriodTimes;

  /// 学期最大周数（没设过就按 18 周兜底，与周次切换一致）。
  int get _maxWeek =>
      ((ref.read(scheduleSemesterProvider).value?.maxWeek) ?? 18).clamp(1, 53);

  /// 当前周视图显示的是第几周：`_selectedWeek ?? weekNumberFor(now, 开学日)`。
  ///
  /// 用于 R29「周视图下的改 / 增 / 删只作用于当前周」：没有开学日、或当前显示周
  /// 不在 1..maxWeek 内时返回 null，此时保持旧语义（整门课改 / 整条删 / 新增每周）。
  int? _scopedWeek() {
    final start = parseDateOnly(ref.read(scheduleSemesterProvider).value?.start);
    if (start == null) return null;
    final week = _selectedWeek ?? weekNumberFor(DateTime.now(), start);
    if (week < 1 || week > _maxWeek) return null;
    return week;
  }

  @override
  Widget build(BuildContext context) {
    final slots = ref.watch(scheduleSlotsProvider);
    final semester = ref.watch(scheduleSemesterProvider);
    final unscheduled = ref.watch(unscheduledCoursesProvider);
    final periods =
        ref.watch(schedulePeriodsProvider).value ?? kDefaultPeriodTimes;
    final width = MediaQuery.sizeOf(context).width;
    final narrow = width < 360;
    // 390 宽能放下品牌名；360/320 窄屏省掉标题，避免顶栏拥挤。
    final showTitle = width >= 380;
    final subtitle = _bodySubtitle(slots, semester, unscheduled);

    return Scaffold(
      appBar: AppPageAppBar(
        title: showTitle ? const Text('Unipage') : const SizedBox.shrink(),
        helpPage: HelpPage.timetable,
        actions: [
          // 学期设置：保留旧 Key `semester-settings`，外层再包 `semester-settings-entry`。
          KeyedSubtree(
            key: const ValueKey('semester-settings-entry'),
            child: MochiPillButton(
              key: const ValueKey('semester-settings'),
              icon: UnipageIcons.graduationCap,
              label: '学期设置',
              compact: narrow,
              onPressed: _openSemesterSettings,
            ),
          ),
          // 导入课表：保留 `import-action` 与引导锚点。
          GuideAnchor(
            id: GuideAnchorIds.timetableImport,
            child: MochiPillButton(
              key: const ValueKey('import-action'),
              icon: UnipageIcons.upload,
              label: '导入课表',
              compact: narrow,
              onPressed: _busy ? null : _showImportMenu,
            ),
          ),
          // 更多：只放「清空课表」（红色 + 二次确认），不再单独放清空按钮。
          Builder(
            builder: (buttonContext) => MochiCircleIconButton(
              key: const ValueKey('timetable-more'),
              icon: UnipageIcons.more,
              tooltip: '更多',
              onPressed: _busy ? null : () => _showMoreMenu(buttonContext),
            ),
          ),
        ],
      ),
      // 引导：蒙层上的纵向拖动转发给 `_scroll`；卡片高度变化时重建 body，
      // 让空态按「卡片以上可见区」居中 / 网格底部留出卡片高度（非引导时等价原样）。
      body: GuideScrollArea(
        page: GuideStepPage.timetable,
        controller: _scroll,
        child: GuideAnchor(
          id: GuideAnchorIds.timetableBody,
          child: KeyedSubtree(
            // 稳定 Key：壳层/引导验收用（`timetable-body` 同时是引导锚点 id）。
            key: const ValueKey('timetable-body'),
            child: ValueListenableBuilder<double>(
              valueListenable: guideCardBottomInset,
              builder: (context, _, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MochiLargeTitle(
                    title: '课表',
                    subtitle: subtitle,
                    padding: const EdgeInsets.fromLTRB(20, 2, 16, 4),
                    titleKey: const ValueKey('timetable-title'),
                    subtitleKey: const ValueKey('timetable-subtitle'),
                  ),
                  Expanded(
                    child: _body(context, slots, semester, unscheduled, periods),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: _bottomBar(context),
    );
  }

  /// 大标题副标题：只读当前真实数据；加载 / 出错时不写死示例文案。
  String? _bodySubtitle(
    AsyncValue<List<ScheduleSlot>> slots,
    AsyncValue<({String? start, int? maxWeek})> semester,
    AsyncValue<List<UnscheduledCourse>> unscheduled,
  ) {
    if (slots.isLoading || semester.isLoading || unscheduled.isLoading) {
      return null;
    }
    if (slots.hasError || semester.hasError || unscheduled.hasError) {
      return null;
    }
    return _subtitle(
      rows: slots.value ?? const <ScheduleSlot>[],
      sem: semester.value ?? (start: null, maxWeek: null),
      uns: unscheduled.value ?? const <UnscheduledCourse>[],
    );
  }

  /// 副标题：`12月28日 - 1月3日 · 下一节 10:00 大学英语`。
  ///
  /// - 日期 = 当前显示周的周一–周日；
  /// - 当前显示周里还有没开始的课 → 「下一节 HH:MM 课名」（后面几天加「周X」）；
  /// - 没有下一节 → 「本周 X 节」/「共 X 节」/仅日期；
  /// - 未排课页 → 「未排课 N 门」；不在学期内 → 「不在学期内」。
  String _subtitle({
    required List<ScheduleSlot> rows,
    required ({String? start, int? maxWeek}) sem,
    required List<UnscheduledCourse> uns,
  }) {
    final now = DateTime.now();
    final start = parseDateOnly(sem.start);
    final maxWeek = (sem.maxWeek ?? 18).clamp(1, 53);
    final currentWeek = start == null ? null : weekNumberFor(now, start);
    final shownWeek = start == null ? null : (_selectedWeek ?? currentWeek!);
    final inRange = start == null || (shownWeek! >= 1 && shownWeek <= maxWeek);
    final dateWeek = (!_viewToday && _showUnscheduled)
        ? (currentWeek ?? 1)
        : (shownWeek ?? 1);
    final monday = _shownMonday(start, dateWeek);
    final sunday = monday.add(const Duration(days: 6));
    final base =
        '${monday.month}月${monday.day}日 - ${sunday.month}月${sunday.day}日';

    if (rows.isEmpty && uns.isEmpty) return base;
    if (!_viewToday && _showUnscheduled) {
      return uns.isEmpty ? base : '$base · 未排课 ${uns.length} 门';
    }
    if (start != null && !inRange) return '$base · 不在学期内';

    final int? week = start == null ? null : shownWeek;
    final displayRows = week == null
        ? rows
        : rows.where((r) => weeksMaskContains(r.weeksMask, week)).toList();
    final isCurrentWeek = start == null || shownWeek == currentWeek;
    if (isCurrentWeek) {
      final next = _nextSession(displayRows, now);
      if (next != null) {
        final dayPrefix =
            next.weekday == now.weekday ? '' : '${_weekdayLabel(next.weekday)} ';
        return '$base · 下一节 $dayPrefix${_hm(next.startMin)} ${next.title}';
      }
      if (displayRows.isEmpty) return base;
      return '$base · 本周 ${displayRows.length} 节';
    }
    if (displayRows.isEmpty) return base;
    return '$base · 共 ${displayRows.length} 节';
  }

  /// 当前显示周里「下一节」：今天还没开始的课，或本周后面几天的第一节。
  ScheduleSlot? _nextSession(List<ScheduleSlot> rows, DateTime now) {
    final nowMin = now.hour * 60 + now.minute;
    final today = now.weekday;
    ScheduleSlot? best;
    for (final r in rows) {
      final futureDay = r.weekday > today;
      final laterToday = r.weekday == today && r.startMin >= nowMin;
      if (!futureDay && !laterToday) continue;
      if (best == null ||
          r.weekday < best.weekday ||
          (r.weekday == best.weekday && r.startMin < best.startMin)) {
        best = r;
      }
    }
    return best;
  }

  /// 当前显示周的周一（无开学日时按今天所在自然周）。
  DateTime _shownMonday(DateTime? start, int? shownWeek) {
    if (start == null || shownWeek == null) return mondayOfWeek(DateTime.now());
    return firstMondayOf(start).add(Duration(days: (shownWeek - 1) * 7));
  }

  int get _todayWeekday => DateTime.now().weekday;

  List<ScheduleSlot> _sorted(Iterable<ScheduleSlot> rows) {
    final list = rows.toList()
      ..sort((a, b) {
        final c = a.startMin.compareTo(b.startMin);
        return c != 0 ? c : a.title.compareTo(b.title);
      });
    return list;
  }

  Widget _body(
    BuildContext context,
    AsyncValue<List<ScheduleSlot>> slots,
    AsyncValue<({String? start, int? maxWeek})> semester,
    AsyncValue<List<UnscheduledCourse>> unscheduled,
    List<PeriodTime> periods,
  ) {
    if (slots.isLoading || semester.isLoading || unscheduled.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (slots.hasError || semester.hasError || unscheduled.hasError) {
      return const Center(child: Text('读取课表失败，退出应用重进一次试试'));
    }
    final rows = slots.value ?? const <ScheduleSlot>[];
    final sem = semester.value ?? (start: null, maxWeek: null);
    final uns = unscheduled.value ?? const <UnscheduledCourse>[];
    final start = parseDateOnly(sem.start);
    if (rows.isEmpty && uns.isEmpty) {
      // 空课表也保留 今天 | 周 与周切换（大标题 + 顶栏统一），主体是原空态；
      // 切到「今天」→ 今天没课 + 加课入口 + 学期卡；切到未排课 → 未排课空表。
      final maxWeek = (sem.maxWeek ?? 18).clamp(1, 53);
      final currentWeek =
          start == null ? null : weekNumberFor(DateTime.now(), start);
      final shownWeek = start == null ? null : (_selectedWeek ?? currentWeek!);
      final inRange =
          start == null || (shownWeek! >= 1 && shownWeek <= maxWeek);
      final Widget content;
      if (_showUnscheduled && !_viewToday) {
        content = _unscheduledView(context, const <UnscheduledCourse>[]);
      } else if (_viewToday && inRange) {
        content = _todayView(
          context,
          todayRows: const [],
          allRows: const [],
          periods: periods,
          sem: sem,
          currentWeek: currentWeek,
        );
      } else {
        content = _empty(context);
      }
      return Column(
        children: [
          _viewBar(
            context,
            hasSemester: start != null,
            currentWeek: currentWeek,
            shownWeek: shownWeek,
            maxWeek: maxWeek,
            unscheduledCount: 0,
            inRange: inRange,
          ),
          Expanded(child: content),
        ],
      );
    }

    if (start == null) {
      // 截图导入的旧数据没有开学日：不做周次过滤，保持原样显示。
      if (rows.isEmpty) return _unscheduledView(context, uns);
      if (_viewToday) {
        return _todayView(
          context,
          todayRows: _sorted(rows.where((r) => r.weekday == _todayWeekday)),
          allRows: rows,
          periods: periods,
          sem: sem,
          currentWeek: null,
        );
      }
      final content = _weekView(
        context,
        rows: rows,
        allRows: rows,
        periods: periods,
        monday: mondayOfWeek(DateTime.now()),
        sem: sem,
        currentWeek: null,
      );
      return Column(
        children: [
          _viewBar(
            context,
            hasSemester: false,
            currentWeek: null,
            shownWeek: null,
            maxWeek: null,
            unscheduledCount: uns.length,
            inRange: true,
          ),
          Expanded(child: content),
        ],
      );
    }

    final maxWeek = (sem.maxWeek ?? 18).clamp(1, 53);
    final currentWeek = weekNumberFor(DateTime.now(), start);
    final shownWeek = _selectedWeek ?? currentWeek;
    final inRange = shownWeek >= 1 && shownWeek <= maxWeek;

    Widget content;
    if (_viewToday) {
      if (!inRange) {
        content = _outOfSemester(
          context,
          start,
          currentWeek,
          maxWeek,
          hasUnscheduled: uns.isNotEmpty,
        );
      } else {
        final weekRows = rows
            .where((r) => weeksMaskContains(r.weeksMask, shownWeek))
            .toList();
        content = _todayView(
          context,
          todayRows: _sorted(weekRows.where((r) => r.weekday == _todayWeekday)),
          allRows: rows,
          periods: periods,
          sem: sem,
          currentWeek: currentWeek,
        );
      }
    } else if (_showUnscheduled) {
      content = _unscheduledView(context, uns);
    } else if (!inRange) {
      content = _outOfSemester(
        context,
        start,
        currentWeek,
        maxWeek,
        hasUnscheduled: uns.isNotEmpty,
      );
    } else {
      final weekRows = rows
          .where((r) => weeksMaskContains(r.weeksMask, shownWeek))
          .toList();
      content = _weekView(
        context,
        rows: weekRows,
        allRows: rows,
        periods: periods,
        monday: _shownMonday(start, shownWeek),
        sem: sem,
        currentWeek: currentWeek,
      );
    }

    return Column(
      children: [
        _viewBar(
          context,
          hasSemester: true,
          currentWeek: currentWeek,
          shownWeek: shownWeek,
          maxWeek: maxWeek,
          unscheduledCount: uns.length,
          inRange: inRange,
        ),
        Expanded(child: content),
      ],
    );
  }

  /// 「今天 | 周」+ 周切换（上一周 / 周次选择 / 下一周）。
  ///
  /// 周次栏四个控件的 Key、热区与文案口径保持不变（`semester-settings` 迁到顶栏）；
  /// 无开学日时只显示分段，不显示周切换（没有周次可切）。
  Widget _viewBar(
    BuildContext context, {
    required bool hasSemester,
    required int? currentWeek,
    required int? shownWeek,
    required int? maxWeek,
    required int unscheduledCount,
    required bool inRange,
  }) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    final showingUnscheduled = !_viewToday && _showUnscheduled;
    final String label;
    if (!hasSemester) {
      label = '';
    } else if (showingUnscheduled) {
      label = '未排课${unscheduledCount > 0 ? '（$unscheduledCount）' : ''}';
    } else if (inRange) {
      label = '第 $shownWeek 周${shownWeek == currentWeek ? ' · 本周' : ''}';
    } else {
      label = '第 $shownWeek 周（不在学期内）';
    }

    VoidCallback? onPrev;
    if (hasSemester && showingUnscheduled) {
      onPrev = () => setState(() {
        _showUnscheduled = false;
        _selectedWeek = maxWeek;
      });
    } else if (hasSemester && inRange && shownWeek! > 1) {
      onPrev = () => setState(() => _selectedWeek = shownWeek - 1);
    }

    VoidCallback? onNext;
    if (hasSemester && !showingUnscheduled && inRange) {
      if (shownWeek! < maxWeek!) {
        onNext = () => setState(() => _selectedWeek = shownWeek + 1);
      } else {
        // 最大周的下一页就是「未排课」；「今天」视图的下一周同样落到周视图的未排课页。
        onNext = () => setState(() {
          _viewToday = false;
          _showUnscheduled = true;
        });
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          SizedBox(
            width: 112,
            child: MochiSegmented(
              labels: const ['今天', '周'],
              selectedIndex: _viewToday ? 0 : 1,
              itemKeys: const [
                ValueKey('timetable-view-today'),
                ValueKey('timetable-view-week'),
              ],
              onChanged: (i) => setState(() {
                final next = i == 0;
                _viewToday = next;
                // 「今天」按当前显示周算；未排课是周视图的一页，切到今天时退出。
                if (next) _showUnscheduled = false;
              }),
            ),
          ),
          if (hasSemester) ...[
            const SizedBox(width: 6),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    key: const ValueKey('week-prev'),
                    tooltip: '上一周',
                    onPressed: onPrev,
                    icon: const Icon(UnipageIcons.chevronLeft),
                  ),
                  Flexible(
                    child: TextButton(
                      key: const ValueKey('week-picker'),
                      onPressed: () => _pickWeek(
                        currentWeek: currentWeek!,
                        selectedWeek: shownWeek!,
                        maxWeek: maxWeek!,
                        unscheduledCount: unscheduledCount,
                        inRange: inRange,
                      ),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: mochi.ink,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('week-next'),
                    tooltip: '下一周',
                    onPressed: onNext,
                    icon: const Icon(UnipageIcons.chevronRight),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// 改开学日 / 最大周。保存后回到「本周」，周次范围按新设置重算。
  Future<void> _openSemesterSettings() async {
    final sem = ref.read(scheduleSemesterProvider).value;
    final result = await showSemesterSettingsDialog(
      context,
      initialStart: sem?.start,
      initialMaxWeek: sem?.maxWeek,
    );
    if (result == null || !mounted) return;
    await ref
        .read(scheduleRepositoryProvider)
        .saveSemester(start: result.start, maxWeek: result.maxWeek);
    if (!mounted) return;
    setState(() {
      _selectedWeek = null;
      _showUnscheduled = false;
    });
    _reload();
    AppSnackBar.show(context, '学期设置已保存', tone: AppSnackTone.success);
  }

  /// 周视图：7 列网格（Mochi 卡）+ 学期进度卡 + 操作提示，整块随 `_scroll` 纵向滚动。
  Widget _weekView(
    BuildContext context, {
    required List<ScheduleSlot> rows,
    required List<ScheduleSlot> allRows,
    required List<PeriodTime> periods,
    required DateTime monday,
    required ({String? start, int? maxWeek}) sem,
    required int? currentWeek,
  }) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    return SingleChildScrollView(
      controller: _scroll,
      padding: EdgeInsets.fromLTRB(
        16,
        2,
        16,
        AppSpacing.xxl + guideCardBottomInset.value,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _gridCard(context, rows: rows, periods: periods, monday: monday),
          const SizedBox(height: AppSpacing.md),
          _semesterCard(
            context,
            allRows: allRows,
            sem: sem,
            currentWeek: currentWeek,
          ),
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '点任意一格可以添加课程，点课程块可以改',
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11,
                color: mochi.ink2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 课表网格卡：26dp 白卡，无描边无阴影；320 宽时网格区横向滚动（最小 360）。
  Widget _gridCard(
    BuildContext context, {
    required List<ScheduleSlot> rows,
    required List<PeriodTime> periods,
    required DateTime monday,
  }) {
    return MochiGroupCard(
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 8),
      child: _grid(context, rows, periods, monday),
    );
  }

  Widget _grid(
    BuildContext context,
    List<ScheduleSlot> rows,
    List<PeriodTime> all,
    DateTime monday,
  ) {
    final byDay = <int, List<ScheduleSlot>>{};
    for (final r in rows) {
      byDay.putIfAbsent(r.weekday, () => []).add(r);
    }
    // 只画到用得着的最后一节，免得下面拖出一大片空白；至少留 8 节。
    var lastPeriod = 8;
    for (final r in rows) {
      final span = periodSpanForSlot(
        fromPeriod: r.fromPeriod,
        toPeriod: r.toPeriod,
        startMin: r.startMin,
        endMin: r.endMin,
        periods: all,
      );
      lastPeriod = _max(lastPeriod, span.to);
    }
    final periods = all.where((p) => p.index <= lastPeriod).toList();
    final table = Column(
      children: [
        _WeekHeader(monday: monday),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _PeriodRail(periods),
            for (var d = 1; d <= 7; d++)
              Expanded(
                child: _DayColumn(
                  day: d,
                  periods: periods,
                  slots: byDay[d] ?? const [],
                  onTapSlot: _edit,
                  onTapEmpty: (period) => _editAt(d, period),
                ),
              ),
          ],
        ),
      ],
    );
    // 320dp 降级：屏幕宽 < 360 时网格区横向滚动（最小宽 360），整页不 overflow；
    // 360 / 390 宽不横滚，网格随卡片宽度自适应。
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = MediaQuery.sizeOf(context).width < 360;
        if (!narrow) return table;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(width: 360, child: table),
        );
      },
    );
  }

  /// 今天视图：当前显示周里今天的课（按时间排序），外加学期进度卡。
  Widget _todayView(
    BuildContext context, {
    required List<ScheduleSlot> todayRows,
    required List<ScheduleSlot> allRows,
    required List<PeriodTime> periods,
    required ({String? start, int? maxWeek}) sem,
    required int? currentWeek,
  }) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    final now = DateTime.now();
    final today = now.weekday;
    final dateLabel = '${now.month}月${now.day}日 ${_weekdayLabel(today)}';
    final children = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '今天 · $dateLabel',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: mochi.ink,
                ),
              ),
            ),
            if (todayRows.isNotEmpty)
              Text(
                '${todayRows.length} 节',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: mochi.ink2,
                ),
              ),
          ],
        ),
      ),
    ];
    if (todayRows.isEmpty) {
      children.add(
        EmptyState(
          key: const ValueKey('timetable-today-empty'),
          icon: UnipageIcons.coffee,
          title: '今天没课',
          message: '可以切回「周」看整周安排，或者在下面手动加一门课。',
          compact: true,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        ),
      );
    } else {
      children.add(
        KeyedSubtree(
          key: const ValueKey('timetable-today-list'),
          child: MochiListSection(
            children: [
              for (final s in todayRows)
                MochiListRow(
                  key: ValueKey('timetable-today-slot-${s.id}'),
                  leading: MochiIconBlock(
                    icon: UnipageIcons.clock,
                    tone: _iconToneFor(s.title),
                  ),
                  title: s.title,
                  subtitle: _todaySubtitle(s, periods),
                  showChevron: true,
                  onTap: () => _edit(s),
                  minHeight: 56,
                  semanticLabel:
                      '${s.title}，${_hm(s.startMin)} 到 ${_hm(s.endMin)}',
                ),
            ],
          ),
        ),
      );
      children.add(const SizedBox(height: AppSpacing.sm));
    }
    children.addAll([
      MochiGroupCard(
        padding: EdgeInsets.zero,
        child: MochiListRow(
          key: const ValueKey('timetable-today-add'),
          leading: const MochiIconBlock(
            icon: UnipageIcons.plus,
            tone: MochiIconTone.blueSoft,
          ),
          title: '加一门课',
          subtitle: '手动加一节课（默认今天第 1 节，可在面板里改）',
          showChevron: true,
          onTap: () => _editAt(today, 1),
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      _semesterCard(
        context,
        allRows: allRows,
        sem: sem,
        currentWeek: currentWeek,
      ),
    ]);
    return SingleChildScrollView(
      controller: _scroll,
      padding: EdgeInsets.fromLTRB(
        16,
        2,
        16,
        AppSpacing.xxl + guideCardBottomInset.value,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  String _todaySubtitle(ScheduleSlot s, List<PeriodTime> periods) {
    final span = periodSpanForSlot(
      fromPeriod: s.fromPeriod,
      toPeriod: s.toPeriod,
      startMin: s.startMin,
      endMin: s.endMin,
      periods: periods,
    );
    final periodText =
        span.from == span.to ? '第 ${span.from} 节' : '第 ${span.from}–${span.to} 节';
    final location = (s.locationText ?? '').trim();
    return '${_hm(s.startMin)}–${_hm(s.endMin)} · $periodText'
        '${location.isEmpty ? '' : ' · $location'}';
  }

  /// 底部学期进度卡：`2026 秋季学期` + `第 N / M 周` + 进度条 + 本周节数 / 今日节数。
  ///
  /// 全部按真实数据算：N = `weekNumberFor(now, start)` 夹到 1..maxWeek；
  /// 「本周 X 节 · Y 门课程」按当前周（N）的行数 / 去重课名数；「周X N 节」
  /// 优先今天，今天没课时取当前周课最多的那天。无开学日 → 提示 + 去设置。
  Widget _semesterCard(
    BuildContext context, {
    required List<ScheduleSlot> allRows,
    required ({String? start, int? maxWeek}) sem,
    required int? currentWeek,
  }) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    final start = parseDateOnly(sem.start);
    if (start == null) {
      return MochiGroupCard(
        key: const ValueKey('timetable-semester-card'),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const MochiIconBlock(
                  icon: UnipageIcons.graduationCap,
                  tone: MochiIconTone.blueSoft,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '还没设置开学日',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: mochi.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '设好开学日后，周次、学期进度和下一节才对得上。',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                          color: mochi.ink2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerRight,
              child: MochiPillButton(
                key: const ValueKey('timetable-semester-setup'),
                icon: UnipageIcons.graduationCap,
                label: '去设置',
                tone: MochiPillTone.soft,
                onPressed: _openSemesterSettings,
              ),
            ),
          ],
        ),
      );
    }

    final maxWeek = (sem.maxWeek ?? 18).clamp(1, 53);
    final rawWeek = currentWeek ?? weekNumberFor(DateTime.now(), start);
    final week = rawWeek.clamp(1, maxWeek);
    final season = start.month >= 2 && start.month <= 7 ? '春季' : '秋季';
    final title = '${start.year} $season学期';
    final weekRows = allRows
        .where((r) => weeksMaskContains(r.weeksMask, week))
        .toList();
    final sessionCount = weekRows.length;
    final courseCount = weekRows
        .map((r) => r.title.trim())
        .where((t) => t.isNotEmpty)
        .toSet()
        .length;
    final today = DateTime.now().weekday;
    var day = today;
    var dayCount = weekRows.where((r) => r.weekday == today).length;
    if (dayCount == 0 && weekRows.isNotEmpty) {
      var best = 0;
      for (var d = 1; d <= 7; d++) {
        final c = weekRows.where((r) => r.weekday == d).length;
        if (c > best) {
          best = c;
          day = d;
        }
      }
      dayCount = best;
    }
    final progress = (week / maxWeek).clamp(0.0, 1.0).toDouble();

    return MochiGroupCard(
      key: const ValueKey('timetable-semester-card'),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  key: const ValueKey('timetable-semester-title'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: mochi.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '第 $week / $maxWeek 周',
                key: const ValueKey('timetable-semester-week'),
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: mochi.ink2,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              key: const ValueKey('timetable-semester-progress'),
              value: progress,
              minHeight: 6,
              backgroundColor: mochi.track,
              color: mochi.primary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Text(
                  '本周 $sessionCount 节 · $courseCount 门课程',
                  key: const ValueKey('timetable-semester-count'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: mochi.ink2,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${_weekdayLabel(day)} $dayCount 节',
                key: const ValueKey('timetable-semester-day'),
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: mochi.ink2,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _pickWeek({
    required int currentWeek,
    required int selectedWeek,
    required int maxWeek,
    required int unscheduledCount,
    required bool inRange,
  }) async {
    final picked = await showAppBottomSheet<int>(
      context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        // 选项列表保持 55% 屏高、唯一一个 ListView.builder；标题交给
        // AppBottomSheet 头部统一（不新增任何 Scrollable / 说明文本）。
        final theme = Theme.of(ctx);
        final height = MediaQuery.sizeOf(ctx).height * 0.55;
        return AppBottomSheet(
          title: '选择周次',
          child: SizedBox(
            height: height,
            child: ListView.builder(
              itemCount: maxWeek + 1,
              itemBuilder: (context, i) {
                if (i < maxWeek) {
                  final w = i + 1;
                  final selected =
                      !_showUnscheduled && inRange && selectedWeek == w;
                  return ListTile(
                    key: ValueKey('week-option-$w'),
                    dense: true,
                    selected: selected,
                    title: Text(w == currentWeek ? '第 $w 周 · 本周' : '第 $w 周'),
                    trailing: selected
                        ? Icon(
                            UnipageIcons.check,
                            color: theme.colorScheme.primary,
                          )
                        : null,
                    onTap: () => Navigator.of(ctx).pop(w),
                  );
                }
                final selected = _showUnscheduled;
                return ListTile(
                  key: const ValueKey('week-option-unscheduled'),
                  dense: true,
                  selected: selected,
                  title: const Text('未排课'),
                  subtitle: Text(
                    unscheduledCount == 0
                        ? '没有未排课的课程'
                        : '$unscheduledCount 门没有时间的课程',
                  ),
                  trailing: selected
                      ? Icon(
                          UnipageIcons.check,
                          color: theme.colorScheme.primary,
                        )
                      : null,
                  onTap: () => Navigator.of(ctx).pop(0),
                );
              },
            ),
          ),
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (picked == 0) {
        _viewToday = false;
        _showUnscheduled = true;
      } else {
        _showUnscheduled = false;
        _selectedWeek = picked;
      }
    });
  }

  Widget _outOfSemester(
    BuildContext context,
    DateTime start,
    int currentWeek,
    int maxWeek, {
    required bool hasUnscheduled,
  }) {
    return _guideAwareCenter(
      context,
      EmptyState(
        icon: UnipageIcons.calendarX,
        title: '现在不在学期内',
        message:
            '开学日是 ${dateToText(start)}，按今天算是第 $currentWeek 周，'
            '这学期一共 $maxWeek 周。',
        actions: [
          MochiPrimaryButton(
            key: const ValueKey('go-week-1'),
            label: '切到第 1 周',
            onPressed: () => setState(() {
              _viewToday = false;
              _showUnscheduled = false;
              _selectedWeek = 1;
            }),
          ),
          if (hasUnscheduled)
            MochiSecondaryButton(
              key: const ValueKey('go-unscheduled'),
              label: '查看未排课',
              onPressed: () => setState(() {
                _viewToday = false;
                _showUnscheduled = true;
              }),
            ),
        ],
      ),
    );
  }

  Widget _unscheduledView(
    BuildContext context,
    List<UnscheduledCourse> courses,
  ) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    return ListView(
      controller: _scroll,
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        // 引导期间卡片占住底部：底部多留卡片高度，内容能滚到卡片上方。
        32 + guideCardBottomInset.value,
      ),
      children: [
        const SectionHeader(title: '未排课'),
        Text(
          '这些课程在教务 PDF 里没有排上课表时间。',
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 11,
            color: mochi.ink2,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (courses.isEmpty)
          Text('没有未排课的课程', style: theme.textTheme.bodyMedium)
        else
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Table(
              key: const ValueKey('unscheduled-table'),
              border: TableBorder.all(color: mochi.divider),
              columnWidths: const {
                0: FlexColumnWidth(2.6),
                1: FlexColumnWidth(1.2),
              },
              children: [
                TableRow(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Text(
                        '课程',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: mochi.ink,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Text(
                        '学分/学时',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: mochi.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                for (final c in courses)
                  TableRow(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: Text(
                          c.title,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: mochi.ink,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: Text(
                          c.credits.isEmpty ? '—' : c.credits,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: mochi.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
      ],
    );
  }

  /// 底下这条：识别时显示阶段与进度，出错时显示一句人话（不带异常类名）。
  Widget? _bottomBar(BuildContext context) {
    if (_busy) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_stage ?? '识别中…'),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: _stageTotal > 0 ? _stageDone / _stageTotal : null,
              ),
            ],
          ),
        ),
      );
    }
    if (_error == null) return null;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Text(
          _error!,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      ),
    );
  }

  Widget _empty(BuildContext context) {
    return _guideAwareCenter(
      context,
      EmptyState(
        icon: UnipageIcons.calendarWeek,
        title: '还没有课表',
        message:
            '从教务 App 截一张课表，或导入教务 PDF / Excel / CSV / ICS，'
            '这里识别出上课时间和地点，'
            '之后就能自动判断今天有没有体育课。',
        nextHint: '点课表 Tab 右上角「导入课表」，或下面两个入口导入；'
            '导好后今天页就会自动判断今天有没有体育课。',
        actions: [
          MochiPrimaryButton(
            key: const ValueKey('import-screenshot-empty'),
            icon: UnipageIcons.image,
            label: '从截图导入（OCR）',
            onPressed: _busy ? null : _import,
          ),
          MochiSecondaryButton(
            key: const ValueKey('import-file-empty'),
            icon: UnipageIcons.upload,
            label: '从文件导入（PDF / Excel / ICS）',
            onPressed: _busy ? null : _importFile,
          ),
          TextButton.icon(
            onPressed: () => _editAt(1, 1),
            icon: const Icon(UnipageIcons.plus, size: 16),
            label: const Text('或者手动加一门课'),
          ),
        ],
      ),
    );
  }

  /// 整页空态：内容放得下时等价于原来的 `Center(child)`（视觉不变）；
  /// 矮屏内容超高时可上下滚动（不再 RenderFlex overflow）；
  /// 引导期间卡片占住底部：按「卡片以上可见区」居中并留出卡片高度，
  /// 内容能滚到卡片上方（滚到底不会被卡片盖住一截）。
  Widget _guideAwareCenter(BuildContext context, Widget child) {
    final inset = guideCardBottomInset.value;
    return LayoutBuilder(
      builder: (context, constraints) {
        final visibleHeight = constraints.maxHeight > inset
            ? constraints.maxHeight - inset
            : 0.0;
        return SingleChildScrollView(
          controller: _scroll,
          padding: EdgeInsets.only(bottom: inset),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: visibleHeight),
            child: Center(child: child),
          ),
        );
      },
    );
  }

  /// 改一门已有的课。
  Future<void> _edit(ScheduleSlot slot) async {
    final scopedWeek = _scopedWeek();
    final result = await showAppBottomSheet<Object?>(
      context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _SlotEditor(
        existing: slot,
        periods: _periods,
        maxWeek: _maxWeek,
        currentWeek: scopedWeek,
      ),
    );
    if (result == null || !mounted) return;

    final repo = ref.read(scheduleRepositoryProvider);
    try {
      if (result == _SlotEditor.deleted) {
        if (scopedWeek != null && slot.weeksMask == 0) {
          // R29：旧课（mask=0）在周视图 W 里删掉 = 只删第 W 周，其它周保留。
          await repo.removeSlotScoped(
            slot.id,
            week: scopedWeek,
            maxWeek: _maxWeek,
          );
        } else {
          await repo.remove(slot.id);
        }
      } else if (result is _SlotEdit) {
        if (result.scopedDefault &&
            scopedWeek != null &&
            slot.weeksMask == 0) {
          // R29：面板仍停在「仅第 W 周」→ 只改第 W 周（拆成「除 W 外」+ 第 W 周）。
          await repo.editSlotScoped(
            slot.id,
            result.course,
            fromPeriod: result.fromPeriod,
            toPeriod: result.toPeriod,
            week: scopedWeek,
            maxWeek: _maxWeek,
          );
        } else {
          // 显式改选其它周次，或 mask≠0 / 没有当前周：整门课修改。
          await repo.update(
            slot.id,
            result.course,
            fromPeriod: result.fromPeriod,
            toPeriod: result.toPeriod,
            weeksMask: result.weeksMask,
          );
        }
      }
    } catch (_) {
      if (mounted) {
        AppSnackBar.show(
          context,
          '这个时间已经有一门课了，先改掉那一门',
          tone: AppSnackTone.danger,
        );
      }
      return;
    }
    _reload();
  }

  /// 在空格子上新加一门课。
  Future<void> _editAt(int weekday, int period) async {
    final scopedWeek = _scopedWeek();
    final result = await showAppBottomSheet<Object?>(
      context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _SlotEditor(
        weekday: weekday,
        period: period,
        periods: _periods,
        maxWeek: _maxWeek,
        currentWeek: scopedWeek,
      ),
    );
    if (result is! _SlotEdit || !mounted) return;
    try {
      await ref
          .read(scheduleRepositoryProvider)
          .add(result.course, weeksMask: result.weeksMask);
    } catch (_) {
      if (mounted) {
        AppSnackBar.show(context, '这个时间已经有一门课了', tone: AppSnackTone.danger);
      }
      return;
    }
    _reload();
  }

  void _reload() {
    ref.invalidate(scheduleSlotsProvider);
    ref.invalidate(schedulePeriodsProvider);
    ref.invalidate(scheduleSemesterProvider);
    ref.invalidate(unscheduledCoursesProvider);
    ref.invalidate(outfitDeckProvider);
  }

  Future<void> _import() async {
    setState(() {
      _busy = true;
      _error = null;
      _stage = '正在打开相册';
      _stageDone = 0;
      _stageTotal = 0;
    });
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (picked == null) return;
      if (mounted) setState(() => _stage = '正在读取图片');
      final bytes = await picked.readAsBytes();

      // 进程内共享引擎：模型 load 一次（真机实测约 0.85 秒），连续导入复用它。
      final scan = await TimetableImporter.shared.scan(
        bytes,
        onProgress: (stage, done, total) {
          if (!mounted) return;
          setState(() {
            _stage = stage;
            _stageDone = done;
            _stageTotal = total;
          });
        },
      );
      if (!mounted) return;
      if (!scan.gridFound) {
        // 别把责任推给用户：n03 那种白底表格线框是**标准课表**，只是暂不支持。
        setState(
          () => _error =
              '没认出课表格子。要么这张图不是课表，要么是白底表格线框这类暂不支持的排版'
              '（目前支持彩色块、能看清星期表头的那几类）。可以换一张彩色块的截图，'
              '也可以点下面的「手动加一门课」一条条补。',
        );
        return;
      }
      if (scan.courses.isEmpty) {
        setState(
          () => _error =
              '认出了课表格子，但没读出课程名（白底表格线框这类排版暂不支持）。'
              '可以换一张彩色块的截图，或者点下面的「手动加一门课」一条条补。',
        );
        return;
      }

      final edited = await Navigator.of(context).push<List<ParsedCourse>>(
        MaterialPageRoute(
          builder: (_) => ReviewPage(
            initial: scan.courses,
            // 这张图没写作息时，课程时间是按本机默认作息（08:00）算出来的，
            // 校对页必须用同一套把分钟反推成节次；用旧图存的作息会把节次算错。
            periods: scan.periods.isEmpty ? kDefaultPeriodTimes : scan.periods,
            guessedWeekday: scan.inferredColumns,
          ),
        ),
      );
      if (edited == null || edited.isEmpty) return;
      if (!mounted) return;

      // R29：图片校对页返回后、落库前先问周次口径；取消/关闭弹层 = 取消本次导入、
      // 不写库（原课表不动）。默认周 = 当前显示周（无开学日回 1）。
      final sem = ref.read(scheduleSemesterProvider).value;
      final start = parseDateOnly(sem?.start);
      final defaultWeek = defaultImportWeek(
        selectedWeek: _selectedWeek,
        semesterStart: start,
        maxWeek: sem?.maxWeek,
      );
      final weeksMask = await commitScreenshotImport(
        context: context,
        repository: ref.read(scheduleRepositoryProvider),
        courses: edited,
        periods: scan.periods,
        defaultWeek: defaultWeek,
        maxWeek: sem?.maxWeek,
        hasSemesterStart: start != null,
      );
      if (weeksMask == null) return;
      _reload();
      if (!mounted) return;
      AppSnackBar.show(
        context,
        importSavedMessage(edited.length, weeksMask),
        tone: AppSnackTone.success,
      );
    } catch (e, stack) {
      // 原始异常只留给日志：界面上出现 `Exception: ...` 或英文堆栈，
      // 用户既看不懂也不知道下一步该做什么。
      debugPrint('导入课表失败：$e\n$stack');
      if (mounted) setState(() => _error = friendlyScanError(e));
    } finally {
      // 共享引擎不在单次导入结束时释放：下次导入还要用，重新加载模型约 0.85 秒。
      if (mounted) {
        setState(() {
          _busy = false;
          _stage = null;
          _stageDone = 0;
          _stageTotal = 0;
        });
      }
    }
  }

  /// 唯一的导入入口：点开底部菜单两项——从截图导入（OCR）/ 从文件导入。
  Future<void> _showImportMenu() async {
    final kind = await showAppBottomSheet<_ImportKind>(
      context,
      showDragHandle: true,
      builder: (sheetContext) => AppBottomSheet(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const ValueKey('import-screenshot-item'),
              leading: const Icon(UnipageIcons.image),
              title: const Text('从截图导入（OCR）'),
              subtitle: const Text('从相册选一张课表截图，识别后逐条校对'),
              onTap: () =>
                  Navigator.of(sheetContext).pop(_ImportKind.screenshot),
            ),
            ListTile(
              key: const ValueKey('import-file-item'),
              leading: const Icon(UnipageIcons.upload),
              title: const Text('从文件导入（PDF / Excel / ICS）'),
              subtitle: const Text('支持 .pdf / .xlsx / .csv / .ics，按扩展名自动识别'),
              onTap: () => Navigator.of(sheetContext).pop(_ImportKind.file),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
    if (!mounted || kind == null) return;
    if (kind == _ImportKind.screenshot) {
      await _import();
    } else {
      await _importFile();
    }
  }

  /// 从文件导入：统一一个 `*/*` 选文件器，回 Dart 按扩展名分派。
  ///
  /// - `.pdf` → 教务 PDF（仍先弹开学日、用 PDF 日期预填）；
  /// - `.xlsx` / `.csv` / `.ics` → 其他学校课表；
  /// - `.xls` → 提示另存为 `.xlsx`；
  /// - 其他扩展名 / 取不到扩展名（厂商文件管理器可能不给）→ 中文提示，不崩。
  Future<void> _importFile() async {
    setState(() {
      _busy = true;
      _error = null;
      _stage = '正在打开文件';
      _stageDone = 0;
      _stageTotal = 0;
    });
    var ext = '';
    try {
      final service = ref.read(pdfImportServiceProvider);
      final path = await service.pickFile();
      if (path == null || path.isEmpty) return;
      if (!mounted) return;
      ext = fileExtensionOf(path);
      if (ext == 'pdf') {
        await _importPdfFromPath(service, path);
      } else if (ext == 'xlsx' || ext == 'csv' || ext == 'ics') {
        await _importOtherFromPath(service, path, ext);
      } else if (ext == 'xls') {
        setState(() => _error = '不支持旧版 .xls 文件：请在 Excel 里另存为 .xlsx 后再导入。');
      } else if (ext.isEmpty || ext == 'bin') {
        // 取不到扩展名：原生侧按 MIME 兜底失败时会落成 .bin，这里给中文提示。
        setState(
          () => _error =
              '认不出这个文件的类型（取不到扩展名）：'
              '请选择 .pdf / .xlsx / .csv / .ics 文件（旧版 .xls 请先另存为 .xlsx）。',
        );
      } else {
        setState(
          () => _error =
              '不支持 .$ext 文件：'
              '请选择 .pdf / .xlsx / .csv / .ics 文件（旧版 .xls 请先另存为 .xlsx）。',
        );
      }
    } catch (e, stack) {
      _logFileImportFailure(e, stack);
      if (mounted) {
        setState(
          () => _error = ext == 'pdf'
              ? friendlyPdfError(e)
              : friendlyOtherImportError(e),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _stage = null;
          _stageDone = 0;
          _stageTotal = 0;
        });
      }
    }
  }

  /// 教务 PDF 的导入流程（文件统一入口的 `.pdf` 分支）。
  ///
  /// 与原来的 PDF 路径完全一致：先解析，再弹开学日（用 PDF 上的日期预填），
  /// 然后校对页、整表替换落库。
  Future<void> _importPdfFromPath(PdfImportService service, String path) async {
    if (mounted) setState(() => _stage = '正在解析 PDF');
    final table = await service.parsePdf(path);
    if (!mounted) return;

    final start = await showSemesterStartDialog(
      context,
      initial: table.semesterStart,
    );
    if (start == null || !mounted) return;

    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PdfReviewPage(table: table, semesterStart: start),
      ),
    );
    if (confirmed != true || !mounted) return;

    final plan = planPdfImport(
      table,
      periods: kDefaultPeriodTimes,
      semesterStart: start,
    );
    if (plan.slots.isEmpty && plan.unscheduled.isEmpty) {
      setState(() => _error = '这份 PDF 里没找到课程。换一份教务导出的学生大课表 PDF 再试。');
      return;
    }
    setState(() => _stage = '正在保存课表');
    await ref
        .read(scheduleRepositoryProvider)
        .replaceAllDetailed(
          slots: plan.slots,
          unscheduled: plan.unscheduled,
          semesterStart: plan.semesterStart,
          maxWeek: plan.maxWeek,
        );
    setState(() {
      _selectedWeek = null;
      _showUnscheduled = false;
    });
    _reload();
    if (!mounted) return;
    AppSnackBar.show(
      context,
      '已导入 ${plan.slots.length} 条排课，${plan.unscheduled.length} 门未排课',
      tone: AppSnackTone.success,
    );
  }

  /// 其他学校课表（.xlsx / .csv / .ics）的解析与落库流程。
  ///
  /// 开学日：库里已有就直接用，没有才弹窗；解析后走与 PDF 相同的校对页
  /// 与整表替换落库。
  Future<void> _importOtherFromPath(
    PdfImportService service,
    String path,
    String ext,
  ) async {
    if (mounted) setState(() => _stage = '正在解析课表');

    // ICS 的发生时刻先解析出来（坏文件在这一步就报错），周次要等开学日定了才算。
    IcsCalendar? calendar;
    PdfTimetable? table;
    if (ext == 'ics') {
      final text = await service.readImportText(path, label: 'ICS 文件');
      calendar = parseIcsCalendar(text);
    } else if (ext == 'csv') {
      final text = await service.readImportText(path, label: 'CSV 文件');
      table = parseCsvTimetable(text);
    } else {
      final bytes = await service.readImportBytes(path);
      table = parseXlsxTimetable(bytes);
    }
    if (!mounted) return;

    // 开学日：库里已有就直接用，没有就弹窗（与 PDF 流程同一个弹窗）。
    final repo = ref.read(scheduleRepositoryProvider);
    var start = (await repo.semesterInfo()).start;
    if (!mounted) return;
    if (start == null) {
      start = await showSemesterStartDialog(context, initial: null);
      if (start == null || !mounted) return;
    }
    final startText = start;
    if (calendar != null) {
      table = buildIcsTimetable(calendar, semesterStart: startText);
    }
    final parsed = table;
    if (parsed == null) return;

    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PdfReviewPage(
          table: parsed,
          semesterStart: startText,
          title: '确认导入的课表',
        ),
      ),
    );
    if (confirmed != true || !mounted) return;

    final plan = planPdfImport(
      parsed,
      periods: kDefaultPeriodTimes,
      semesterStart: startText,
    );
    if (plan.slots.isEmpty && plan.unscheduled.isEmpty) {
      setState(() => _error = '这份文件里没找到课程。检查一下文件内容再试。');
      return;
    }
    setState(() => _stage = '正在保存课表');
    await repo.replaceAllDetailed(
      slots: plan.slots,
      unscheduled: plan.unscheduled,
      semesterStart: plan.semesterStart,
      maxWeek: plan.maxWeek,
    );
    setState(() {
      _selectedWeek = null;
      _showUnscheduled = false;
    });
    _reload();
    if (!mounted) return;
    AppSnackBar.show(
      context,
      '已导入 ${plan.slots.length} 条排课，${plan.unscheduled.length} 门未排课',
      tone: AppSnackTone.success,
    );
  }

  /// 顶栏「⋯」菜单：只放一项「清空课表」（红字 + 垃圾桶图标）。
  Future<void> _showMoreMenu(BuildContext buttonContext) async {
    final mochi = AppThemeTokens.of(buttonContext).mochi;
    final semantic = AppSemanticColors.of(buttonContext);
    final button = buttonContext.findRenderObject();
    final overlay = Overlay.of(buttonContext).context.findRenderObject();
    var position = const RelativeRect.fromLTRB(0, 0, 0, 0);
    if (button is RenderBox &&
        overlay is RenderBox &&
        button.hasSize &&
        overlay.hasSize) {
      final rect =
          button.localToGlobal(Offset.zero, ancestor: overlay) & button.size;
      position = RelativeRect.fromRect(rect, Offset.zero & overlay.size);
    }
    final action = await showMenu<_MoreAction>(
      context: buttonContext,
      position: position,
      color: mochi.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      items: [
        PopupMenuItem<_MoreAction>(
          key: const ValueKey('timetable-clear-menu-item'),
          value: _MoreAction.clear,
          child: Row(
            children: [
              Icon(UnipageIcons.trash, size: 18, color: semantic.redInk),
              const SizedBox(width: 8),
              Text(
                '清空课表',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: semantic.redInk,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    if (action == _MoreAction.clear && mounted) {
      await _clear();
    }
  }

  Future<void> _clear() async {
    if (!mounted) return;
    final tokens = AppThemeTokens.of(context);
    final semantic = tokens.semantic;
    final mochi = tokens.mochi;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('清空课表？'),
        content: const Text('清空后就只能靠今天页手动选体育课了。'),
        actions: [
          TextButton(
            key: const ValueKey('timetable-clear-cancel'),
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            key: const ValueKey('timetable-clear-confirm'),
            style: FilledButton.styleFrom(
              backgroundColor: semantic.danger,
              foregroundColor: mochi.card,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('清空'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(scheduleRepositoryProvider).clear();
    _reload();
  }
}

/// 顶栏「⋯」菜单的动作（D4：只放「清空课表」）。
enum _MoreAction { clear }

const _rowH = 48.0;
const _railW = 44.0;

/// 课程块 / 今天列表共用的 4 色软色循环（蓝 / 紫 / 绿 / 橙）；同一门课永远同色。
enum _CourseTone { blue, purple, green, orange }

int _hashText(String s) {
  var h = 0;
  for (var i = 0; i < s.length; i++) {
    h = (h * 31 + s.codeUnitAt(i)) & 0x7fffffff;
  }
  return h;
}

_CourseTone _courseToneFor(String title) =>
    _CourseTone.values[_hashText(title) % _CourseTone.values.length];

MochiIconTone _iconToneFor(String title) => switch (_courseToneFor(title)) {
  _CourseTone.blue => MochiIconTone.blueSoft,
  _CourseTone.purple => MochiIconTone.purpleSoft,
  _CourseTone.green => MochiIconTone.greenSoft,
  _CourseTone.orange => MochiIconTone.orangeSoft,
};

/// 表头：左边空一格，右边周一…周日 + 日期（今天用主色容器高亮 + 橙点）。
class _WeekHeader extends StatelessWidget {
  const _WeekHeader({this.monday});

  /// 当前显示周的周一；null 时只显示周几，不显示日期。
  final DateTime? monday;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    final dark = theme.brightness == Brightness.dark;
    final today = DateTime.now().weekday;
    final todayFg = dark ? mochi.primaryText : mochi.primary2;
    return Row(
      children: [
        const SizedBox(width: _railW),
        for (var d = 1; d <= 7; d++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 1),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 2),
                decoration: d == today
                    ? BoxDecoration(
                        color: mochi.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      )
                    : null,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '周${'一二三四五六日'[d - 1]}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontSize: 10,
                        height: 1.2,
                        fontWeight:
                            d == today ? FontWeight.w700 : FontWeight.w500,
                        color: d == today ? todayFg : mochi.ink2,
                      ),
                    ),
                    if (monday != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Text(
                          '${monday!.add(Duration(days: d - 1)).day}',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontSize: 13,
                            height: 1.15,
                            fontWeight: FontWeight.w700,
                            color: d == today ? todayFg : mochi.ink,
                          ),
                        ),
                      ),
                    if (d == today)
                      Container(
                        margin: const EdgeInsets.only(top: 1),
                        width: 4,
                        height: 4,
                        decoration: BoxDecoration(
                          color: mochi.orangeDecor,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// 左边一列：节次与上课时间（10.5 / 9.5，Mochi 次文色）。
class _PeriodRail extends StatelessWidget {
  const _PeriodRail(this.periods);

  final List<PeriodTime> periods;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    return SizedBox(
      width: _railW,
      child: Column(
        children: [
          for (final p in periods)
            SizedBox(
              height: _rowH,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${p.index}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontSize: 10.5,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                      color: mochi.ink2,
                    ),
                  ),
                  Text(
                    _hm(p.startMin),
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 9.5,
                      height: 1.2,
                      color: mochi.ink3,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// 一天一列：先铺网格（空格子可点），再把课块盖上去。
class _DayColumn extends StatelessWidget {
  const _DayColumn({
    required this.day,
    required this.periods,
    required this.slots,
    required this.onTapSlot,
    required this.onTapEmpty,
  });

  final int day;
  final List<PeriodTime> periods;
  final List<ScheduleSlot> slots;
  final void Function(ScheduleSlot) onTapSlot;
  final void Function(int period) onTapEmpty;

  @override
  Widget build(BuildContext context) {
    final mochi = AppThemeTokens.of(context).mochi;
    final byPeriod = {for (final p in periods) p.index: p};
    final blocks = <Widget>[];

    for (final s in slots) {
      final span0 = periodSpanForSlot(
        fromPeriod: s.fromPeriod,
        toPeriod: s.toPeriod,
        startMin: s.startMin,
        endMin: s.endMin,
        periods: periods,
      );
      final from = span0.from;
      final to = span0.to;
      final first = byPeriod.containsKey(from) ? from : periods.first.index;
      final last = byPeriod.containsKey(to) ? to : first;
      final span = (last - first + 1).clamp(1, periods.length);
      final top = (first - periods.first.index) * _rowH;
      blocks.add(
        Positioned(
          top: top + 2,
          left: 1.5,
          right: 1.5,
          height: span * _rowH - 4,
          child: _CourseBlock(
            key: ValueKey('slot-${s.id}'),
            slot: s,
            onTap: () => onTapSlot(s),
          ),
        ),
      );
    }

    return Stack(
      children: [
        Column(
          children: [
            for (final p in periods)
              InkWell(
                key: ValueKey('cell-$day-${p.index}'),
                onTap: () => onTapEmpty(p.index),
                child: Container(
                  height: _rowH,
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: mochi.divider.withValues(alpha: 0.7),
                        width: 0.7,
                      ),
                      right: BorderSide(
                        color: mochi.divider.withValues(alpha: 0.55),
                        width: 0.7,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        ...blocks,
      ],
    );
  }
}

/// 一个课程块：时间 + 课名 + 地点；Mochi 软色块（蓝 / 紫 / 绿 / 橙），
/// 12dp 圆角、无描边无阴影；颜色由课名决定（同一门课永远同色）。
///
/// 390dp 下块内字号：时间 9.5、标题 10.5/600、地点 9.5，颜色全部来自
/// `MochiColors`（亮/暗自动切换，软底 + 可读 ink）。
class _CourseBlock extends StatelessWidget {
  const _CourseBlock({super.key, required this.slot, required this.onTap});

  final ScheduleSlot slot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    final dark = theme.brightness == Brightness.dark;
    final (fill, ink) = switch (_courseToneFor(slot.title)) {
      _CourseTone.blue => (
          mochi.blueSoft,
          dark ? mochi.primaryText : mochi.primary2,
        ),
      _CourseTone.purple => (mochi.purpleSoft, mochi.purpleInk),
      _CourseTone.green => (mochi.greenSoft, mochi.greenInk),
      _CourseTone.orange => (mochi.orangeSoft, mochi.orangeInk),
    };
    final tall = (slot.endMin - slot.startMin) >= 90;
    final location = (slot.locationText ?? '').trim();
    final isPe = slot.activity.name == 'pe';

    return Material(
      color: fill,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      _hm(slot.startMin),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9.5,
                        height: 1.15,
                        fontWeight: FontWeight.w500,
                        color: ink,
                      ),
                    ),
                  ),
                  if (isPe) ...[
                    const SizedBox(width: 2),
                    Icon(UnipageIcons.activity, size: 10, color: ink),
                  ],
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Text(
                  slot.title,
                  maxLines: tall ? 4 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.15,
                    fontWeight: FontWeight.w600,
                    color: ink,
                  ),
                ),
              ),
              if (location.isNotEmpty && tall)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    location,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 9.5,
                      height: 1.15,
                      color: ink,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 点块出来的编辑面板：改周几/节次/课名/地点/周次，或者删掉这门课。
class _SlotEditor extends StatefulWidget {
  const _SlotEditor({
    this.existing,
    this.weekday,
    this.period,
    required this.periods,
    required this.maxWeek,
    this.currentWeek,
  });

  final ScheduleSlot? existing;
  final int? weekday;
  final int? period;
  final List<PeriodTime> periods;

  /// 这学期的最大周数：单/双周按它算，自选周也提示到这个范围。
  final int maxWeek;

  /// 周视图当前显示的是第几周（`_selectedWeek ?? weekNumberFor(now, 开学日)`）。
  /// null = 没有开学日 / 当前周不可用：改、删、新增都保持旧语义（整门 / 每周）。
  final int? currentWeek;

  static const deleted = 'deleted';

  @override
  State<_SlotEditor> createState() => _SlotEditorState();
}

/// 周次选择的说法：全部（不按周次过滤）/ 单周 / 双周 / 自选周；
/// [onlyWeek] 只在「改 mask=0 的旧课、且当前周视图有 W」时出现，表示只改第 W 周。
enum _WeekMode { all, odd, even, custom, onlyWeek }

/// 编辑面板的结果：改好的课，以及需要同步回去的节次（只有原本就是
/// PDF 导入、带 from/to 的课才带这里；截图导入的老数据继续用分钟算）；
/// [weeksMask] 是面板里选好的周次位图（0 = 每周都上）。
class _SlotEdit {
  const _SlotEdit({
    required this.course,
    this.fromPeriod,
    this.toPeriod,
    this.weeksMask = 0,
    this.scopedDefault = false,
  });

  final ParsedCourse course;
  final int? fromPeriod;
  final int? toPeriod;
  final int weeksMask;

  /// 面板仍停在默认的「仅第 W 周」：调用方据此走只改当前周的拆分写；
  /// 显式改选其它周次时为 false（整门课修改）。
  final bool scopedDefault;
}

class _SlotEditorState extends State<_SlotEditor> {
  late final TextEditingController _title;
  late final TextEditingController _location;
  late final TextEditingController _weeks;
  late int _day;
  late int _from;
  late int _to;
  late _WeekMode _weekMode;
  String? _weekError;

  int get _maxWeek => widget.maxWeek.clamp(1, 53);

  /// 当前周视图的 W（不在 1..maxWeek 内视为没有当前周）。
  int? get _scopeWeek {
    final w = widget.currentWeek;
    if (w == null || w < 1 || w > _maxWeek) return null;
    return w;
  }

  /// 这次编辑是否是「改 mask=0 的旧课、且能按当前周 W 拆分」。
  bool get _isScopedOldWeekly =>
      widget.existing != null && widget.existing!.weeksMask == 0;

  bool get _canScope => _isScopedOldWeekly && _scopeWeek != null;

  List<int> get _oddWeeks => [for (var w = 1; w <= _maxWeek; w += 2) w];
  List<int> get _evenWeeks => [for (var w = 2; w <= _maxWeek; w += 2) w];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: e?.title ?? '');
    _location = TextEditingController(text: e?.locationText ?? '');
    _day = e?.weekday ?? widget.weekday ?? 1;
    final p = widget.period ?? 1;
    if (e == null) {
      _from = p;
      _to = p;
    } else {
      final span = periodSpanForSlot(
        fromPeriod: e.fromPeriod,
        toPeriod: e.toPeriod,
        startMin: e.startMin,
        endMin: e.endMin,
        periods: widget.periods,
      );
      _from = span.from;
      _to = span.to;
    }
    if (_to < _from) _to = _from;

    // 周次：0 = 每周；只有跟「1..最大周」的奇数/偶数集合完全一致才认成
    // 单周/双周，其余一律进自选周文本——改 PDF 课的节次/课名时，位图
    // 要原样进、原样出，不能被默认值覆盖。
    final mask = e?.weeksMask ?? 0;
    final oddMask = weeksToMask(_oddWeeks);
    final evenMask = weeksToMask(_evenWeeks);
    if (e == null) {
      // R29：手点新增默认只排当前显示周（自选周文本 = W）；没有当前周仍默认「每周」。
      final w = _scopeWeek;
      if (w != null) {
        _weekMode = _WeekMode.custom;
        _weeks = TextEditingController(text: '$w');
      } else {
        _weekMode = _WeekMode.all;
        _weeks = TextEditingController();
      }
    } else if (mask == 0) {
      // R29：旧课（mask=0）在周视图 W 下默认「仅第 W 周」；保存即拆分、不扩散到其它周。
      // 没有开学日（无当前周）保持旧语义：默认「全部」（整门课一起改）。
      _weekMode = _canScope ? _WeekMode.onlyWeek : _WeekMode.all;
      _weeks = TextEditingController();
    } else if (mask == oddMask) {
      _weekMode = _WeekMode.odd;
      _weeks = TextEditingController();
    } else if (mask == evenMask) {
      _weekMode = _WeekMode.even;
      _weeks = TextEditingController();
    } else {
      _weekMode = _WeekMode.custom;
      _weeks = TextEditingController(text: formatWeeks(maskToWeeks(mask)));
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _weeks.dispose();
    super.dispose();
  }

  void _selectWeekMode(_WeekMode mode) {
    setState(() {
      // 从单/双周（或「仅第 W 周」）切到自选周时带上当前那组周次，方便在它上面改。
      if (mode == _WeekMode.custom && _weeks.text.trim().isEmpty) {
        if (_weekMode == _WeekMode.odd) _weeks.text = formatWeeks(_oddWeeks);
        if (_weekMode == _WeekMode.even) _weeks.text = formatWeeks(_evenWeeks);
        if (_weekMode == _WeekMode.onlyWeek && _scopeWeek != null) {
          _weeks.text = '${_scopeWeek!}';
        }
      }
      _weekMode = mode;
      _weekError = null;
    });
  }

  String get _weekSummary {
    switch (_weekMode) {
      case _WeekMode.all:
        return '每周都上（不按周次过滤）';
      case _WeekMode.odd:
        return '已选：${formatWeeks(_oddWeeks)}';
      case _WeekMode.even:
        return '已选：${formatWeeks(_evenWeeks)}';
      case _WeekMode.custom:
        final weeks = parseWeeksText(_weeks.text);
        return weeks == null ? '' : '已选：${formatWeeks(weeks)}';
      case _WeekMode.onlyWeek:
        final w = _scopeWeek;
        return w == null ? '' : '已选：仅第 $w 周（只改这一周）';
    }
  }

  /// 周次下方的本次作用域提示（只在本轮周次策略真正影响结果时出现）。
  String? get _scopeHint {
    if (_isScopedOldWeekly) {
      final w = _scopeWeek;
      if (w == null) {
        return '还没设开学日，无法知道现在是第几周：这次改的是整门课（每周都上）';
      }
      if (_weekMode == _WeekMode.onlyWeek) {
        return '改这门课只改第 $w 周，其它周保持原样';
      }
      return '已改成整门课：这次修改会作用于所有周，不拆分';
    }
    if (widget.existing == null) {
      final w = _scopeWeek;
      if (w != null &&
          _weekMode == _WeekMode.custom &&
          _weeks.text.trim() == '$w') {
        return '默认只排第 $w 周（当前显示周）；要每周都上就选「全部」';
      }
    }
    return null;
  }

  /// 「删掉」的周次作用域说明：有当前周 W 时只删第 W 周，否则整条删。
  String? get _scopeDeleteHint {
    if (!_isScopedOldWeekly) return null;
    final w = _scopeWeek;
    return w == null
        ? '点「删掉」会把整门课（所有周）一起删掉'
        : '点「删掉」只会删掉第 $w 周这一条，其它周还在';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final editing = widget.existing != null;
    // 弹层骨架（拖拽条由 showAppBottomSheet 提供）：标题行 / 删掉 走统一头部，
    // 表单本体保持原顺序；R29 只在周次下方补作用域提示（「仅第 W 周」+ 一行说明）。
    return AppBottomSheet(
      title: editing ? '改这节课' : '加一节课',
      trailing: editing
          ? TextButton(
              onPressed: () => Navigator.pop(context, _SlotEditor.deleted),
              child: Text(
                '删掉',
                style: TextStyle(color: theme.colorScheme.error),
              ),
            )
          : null,
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        0,
        AppSpacing.xl,
        MediaQuery.viewInsetsOf(context).bottom + AppSpacing.xl,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _title,
              autofocus: !editing,
              maxLength: 40,
              decoration: const InputDecoration(
                labelText: '课程',
                isDense: true,
                counterText: '',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _location,
              maxLength: 40,
              decoration: const InputDecoration(
                labelText: '地点',
                helperText: '体育课写操场或体育馆，用来判断室内外',
                isDense: true,
                counterText: '',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(child: _dayPicker(theme)),
                const SizedBox(width: AppSpacing.sm),
                Text('第', style: theme.textTheme.bodySmall),
                _periodPicker(theme, start: true),
                Text('–', style: theme.textTheme.bodySmall),
                _periodPicker(theme, start: false),
                Text('节', style: theme.textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text('周次', style: theme.textTheme.labelLarge),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                if (_canScope)
                  _weekModeChip(
                    theme,
                    _WeekMode.onlyWeek,
                    '仅第 $_scopeWeek 周',
                    'week-mode-only-week',
                  ),
                _weekModeChip(theme, _WeekMode.all, '全部', 'week-mode-all'),
                _weekModeChip(theme, _WeekMode.odd, '单周', 'week-mode-odd'),
                _weekModeChip(theme, _WeekMode.even, '双周', 'week-mode-even'),
                _weekModeChip(
                  theme,
                  _WeekMode.custom,
                  '自选周',
                  'week-mode-custom',
                ),
              ],
            ),
            if (_weekMode == _WeekMode.custom) ...[
              const SizedBox(height: AppSpacing.sm),
              TextField(
                key: const ValueKey('week-custom-field'),
                controller: _weeks,
                onChanged: (_) => setState(() => _weekError = null),
                decoration: InputDecoration(
                  labelText: '自选周次',
                  helperText: '如 4-15、3,5,7-16，或 3-17 单周；最大第 $_maxWeek 周',
                  errorText: _weekError,
                  isDense: true,
                  counterText: '',
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xs),
            Text(
              _weekSummary,
              key: const ValueKey('week-summary'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (_scopeHint != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                _scopeHint!,
                key: const ValueKey('week-scope-hint'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (_scopeDeleteHint != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                _scopeDeleteHint!,
                key: const ValueKey('week-scope-delete-hint'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            FilledButton(onPressed: _save, child: const Text('保存')),
          ],
        ),
      ),
    );
  }

  Widget _dayPicker(ThemeData theme) => DropdownButton<int>(
    value: _day,
    isDense: true,
    isExpanded: true,
    items: [
      for (var d = 1; d <= 7; d++)
        DropdownMenuItem(value: d, child: Text('周${'一二三四五六日'[d - 1]}')),
    ],
    onChanged: (v) => setState(() => _day = v ?? _day),
  );

  Widget _periodPicker(ThemeData theme, {required bool start}) =>
      DropdownButton<int>(
        value: start ? _from : _to,
        isDense: true,
        items: [
          for (final p in widget.periods)
            if (start || p.index >= _from)
              DropdownMenuItem(value: p.index, child: Text('${p.index}')),
        ],
        onChanged: (v) => setState(() {
          if (start) {
            _from = v ?? _from;
            if (_to < _from) _to = _from;
          } else {
            _to = v ?? _to;
          }
        }),
      );

  Widget _weekModeChip(
    ThemeData theme,
    _WeekMode mode,
    String label,
    String keyName,
  ) => ChoiceChip(
    key: ValueKey(keyName),
    label: Text(label),
    selected: _weekMode == mode,
    visualDensity: VisualDensity.compact,
    onSelected: (_) => _selectWeekMode(mode),
  );

  /// 面板的周次选择换算成位图；自选周文本看不懂时返回 null 并标红提示。
  int? _maskForSave() {
    switch (_weekMode) {
      case _WeekMode.all:
        return 0;
      case _WeekMode.odd:
        if (_oddWeeks.isEmpty) return _weekRangeError();
        return weeksToMask(_oddWeeks);
      case _WeekMode.even:
        if (_evenWeeks.isEmpty) return _weekRangeError();
        return weeksToMask(_evenWeeks);
      case _WeekMode.custom:
        final weeks = parseWeeksText(_weeks.text);
        if (weeks == null) {
          setState(() {
            _weekError = '周次没看懂，写成 4-15 或 3,5,7-16 这样';
          });
          return null;
        }
        return weeksToMask(weeks);
      case _WeekMode.onlyWeek:
        final w = _scopeWeek;
        if (w == null) return _weekRangeError();
        return weekBit(w);
    }
  }

  int? _weekRangeError() {
    AppSnackBar.show(
      context,
      '这学期只有 $_maxWeek 周，选不了这个周次',
      tone: AppSnackTone.danger,
    );
    return null;
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      AppSnackBar.show(context, '课程名不能是空的', tone: AppSnackTone.danger);
      return;
    }
    final weeksMask = _maskForSave();
    if (weeksMask == null) return;
    final from = widget.periods.firstWhere((p) => p.index == _from);
    final to = widget.periods.firstWhere((p) => p.index == _to);
    final e = widget.existing;
    final pinned = e != null && (e.fromPeriod != null || e.toPeriod != null);
    final scopedDefault = _weekMode == _WeekMode.onlyWeek && _canScope;
    Navigator.pop(
      context,
      _SlotEdit(
        course: ParsedCourse(
          weekday: _day,
          startMin: from.startMin,
          endMin: to.endMin,
          title: title,
          location: _location.text.trim(),
        ),
        fromPeriod: pinned ? _from : null,
        toPeriod: pinned ? _to : null,
        weeksMask: weeksMask,
        scopedDefault: scopedDefault,
      ),
    );
  }
}

/// 识别结果确认页：逐条可改，改完一次性替换整张课表。
class ReviewPage extends StatefulWidget {
  const ReviewPage({
    super.key,
    required this.initial,
    required this.periods,
    this.guessedWeekday = false,
  });

  final List<ParsedCourse> initial;
  final List<PeriodTime> periods;

  /// 周几是从课程块的横坐标猜的（原图没有星期表头），要提示核对
  final bool guessedWeekday;

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _Row {
  factory _Row(ParsedCourse c, List<PeriodTime> periods) {
    final span = _periodsOf(c.startMin, c.endMin, periods);
    return _Row._(
      weekday: c.weekday,
      from: span.from,
      to: span.to,
      title: c.title,
      location: c.location,
    );
  }

  _Row._({
    required this.weekday,
    required this.from,
    required this.to,
    required String title,
    required String location,
  }) : title = TextEditingController(text: title),
       location = TextEditingController(text: location);

  int weekday;
  int from;
  int to;
  final TextEditingController title;
  final TextEditingController location;

  void dispose() {
    title.dispose();
    location.dispose();
  }
}

/// 一段时间的起止节次：起点按上课时间归，终点按下课时间归，保证 `from <= to`。
({int from, int to}) _periodsOf(
  int startMin,
  int endMin,
  List<PeriodTime> list,
) {
  return periodSpanOf(startMin, endMin, list);
}

int _max(int a, int b) => a > b ? a : b;

class _ReviewPageState extends State<ReviewPage> {
  late final List<_Row> _rows = widget.initial
      .map((c) => _Row(c, widget.periods))
      .toList();

  @override
  void dispose() {
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final warning = AppSemanticColors.of(context);
    return Scaffold(
      appBar: AppPageAppBar(
        title: const Text('确认课表'),
        helpPage: HelpPage.timetable,
        actions: [TextButton(onPressed: _save, child: const Text('保存'))],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          32,
        ),
        itemCount: _rows.length + (widget.guessedWeekday ? 2 : 1),
        itemBuilder: (context, i) {
          if (widget.guessedWeekday && i == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Text(
                '这张图没有星期表头，「周几」是按课程块的位置推的，'
                '请顺手核一下每周的第一列是不是周一。',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            );
          }
          final offset = widget.guessedWeekday ? 1 : 0;
          if (i - offset == _rows.length) {
            return Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: OutlinedButton.icon(
                onPressed: () => setState(() {
                  _rows.add(
                    _Row(
                      const ParsedCourse(
                        weekday: 1,
                        startMin: 8 * 60,
                        endMin: 8 * 60 + 45,
                        title: '',
                      ),
                      widget.periods,
                    ),
                  );
                }),
                icon: const Icon(UnipageIcons.plus),
                label: const Text('加一门课'),
              ),
            );
          }
          final r = _rows[i - offset];
          final hints = reviewHints(
            title: r.title.text,
            from: r.from,
            to: r.to,
          );
          return AppCard(
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.sm,
              AppSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: DropdownButton<int>(
                        value: r.weekday,
                        isDense: true,
                        items: [
                          for (var d = 1; d <= 7; d++)
                            DropdownMenuItem(
                              value: d,
                              child: Text(_weekdayLabel(d)),
                            ),
                        ],
                        onChanged: (v) =>
                            setState(() => r.weekday = v ?? r.weekday),
                      ),
                    ),
                    Text('第', style: theme.textTheme.bodySmall),
                    DropdownButton<int>(
                      value: r.from,
                      isDense: true,
                      items: [
                        for (final p in widget.periods)
                          DropdownMenuItem(
                            value: p.index,
                            child: Text('${p.index}'),
                          ),
                      ],
                      onChanged: (v) => setState(() {
                        r.from = v ?? r.from;
                        if (r.to < r.from) r.to = r.from;
                      }),
                    ),
                    Text('–', style: theme.textTheme.bodySmall),
                    DropdownButton<int>(
                      value: r.to,
                      isDense: true,
                      items: [
                        for (final p in widget.periods)
                          if (p.index >= r.from)
                            DropdownMenuItem(
                              value: p.index,
                              child: Text('${p.index}'),
                            ),
                      ],
                      onChanged: (v) => setState(() => r.to = v ?? r.to),
                    ),
                    Text('节', style: theme.textTheme.bodySmall),
                    const Spacer(),
                    IconButton(
                      tooltip: '删掉这条',
                      icon: const Icon(UnipageIcons.close, size: 18),
                      onPressed: () => setState(() => _rows.removeAt(i)),
                    ),
                  ],
                ),
                TextField(
                  controller: r.title,
                  decoration: const InputDecoration(
                    labelText: '课程',
                    isDense: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                TextField(
                  controller: r.location,
                  decoration: const InputDecoration(
                    labelText: '地点（体育课写操场或体育馆，用来判断室内外）',
                    isDense: true,
                  ),
                ),
                if (hints.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(
                      top: AppSpacing.sm,
                      right: AppSpacing.xs,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: warning.warningContainer,
                      borderRadius: AppThemeTokens.of(context).radii.smAll,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final h in hints)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 1),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  UnipageIcons.warning,
                                  size: AppSizes.iconSm,
                                  color: warning.onWarningContainer,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Expanded(
                                  child: Text(
                                    h,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: warning.onWarningContainer,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _save() {
    final out = <ParsedCourse>[];
    for (final r in _rows) {
      final title = r.title.text.trim();
      if (title.isEmpty) continue;
      final from = widget.periods.firstWhere((p) => p.index == r.from);
      final to = widget.periods.firstWhere((p) => p.index == r.to);
      out.add(
        ParsedCourse(
          weekday: r.weekday,
          startMin: from.startMin,
          endMin: to.endMin,
          title: title,
          location: r.location.text.trim(),
        ),
      );
    }
    Navigator.of(context).pop(out);
  }
}

String _weekdayLabel(int d) => switch (d) {
  1 => '周一',
  2 => '周二',
  3 => '周三',
  4 => '周四',
  5 => '周五',
  6 => '周六',
  7 => '周日',
  _ => '周$d',
};

String _hm(int m) =>
    '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
