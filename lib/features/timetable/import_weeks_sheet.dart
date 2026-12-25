import 'package:material_ui/material_ui.dart';

import '../../app/design_tokens.dart';
import '../../app/icons/phosphor_icons.dart';
import '../../app/widgets/app_widgets.dart';
import '../../data/repositories/schedule_repository.dart';
import '../../domain/timetable/course_parser.dart';
import '../../domain/timetable/period_times.dart';
import '../../domain/timetable/week_mask.dart';

/// 截图导入周次选项的默认周：`_selectedWeek ?? weekNumberFor(now, semesterStart)`；
/// 没开学日（semesterStart==null）→ 1；夹到 1..(maxWeek ?? 53)。
///
/// 例：今天是第 3 周、最大 6 周 → 3；用户翻到第 5 周再点导入 → 5；
/// 没设开学日 → 1（弹层里会提示设好开学日后当前周才自动对上）。
int defaultImportWeek({
  int? selectedWeek,
  DateTime? semesterStart,
  int? maxWeek,
  DateTime? now,
}) {
  final upper = (maxWeek ?? 53).clamp(1, 53);
  final int week;
  if (semesterStart == null) {
    // 没开学日就算不出第几周：按第 1 周算，和弹层里的提示一致。
    week = 1;
  } else {
    week = selectedWeek ?? weekNumberFor(now ?? DateTime.now(), semesterStart);
  }
  return week.clamp(1, upper);
}

/// 弹「这份课表先按什么周次算？」底部弹层。
///
/// 返回 null = 取消/关闭（点取消、点遮罩、拖下、系统返回）；0 = 暂按每周都上
/// （全部周，`weeksMask = 0`）；否则为周次位图（只排到某一周，`weekBit(week)`）。
Future<int?> pickImportWeeksMask(
  BuildContext context, {
  required int defaultWeek,
  required int? maxWeek,
  required bool hasSemesterStart,
}) {
  return showAppBottomSheet<int>(
    context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ImportWeeksSheet(
      defaultWeek: defaultWeek,
      maxWeek: maxWeek,
      hasSemesterStart: hasSemesterStart,
    ),
  );
}

/// 截图校对页返回后调用：弹选项 → 只有确认才
/// `repository.replaceAll(courses, periods: periods, weeksMask: mask)`；
/// 取消/关闭返回 null 且不写库。返回值为落库的 weeksMask。
Future<int?> commitScreenshotImport({
  required BuildContext context,
  required ScheduleRepository repository,
  required List<ParsedCourse> courses,
  required List<PeriodTime> periods,
  required int defaultWeek,
  required int? maxWeek,
  required bool hasSemesterStart,
}) async {
  final mask = await pickImportWeeksMask(
    context,
    defaultWeek: defaultWeek,
    maxWeek: maxWeek,
    hasSemesterStart: hasSemesterStart,
  );
  if (mask == null) return null;
  await repository.replaceAll(courses, periods: periods, weeksMask: mask);
  return mask;
}

/// 导入成功后的 SnackBar 文案：选①（`weeksMask = 0`）保持旧的「已保存 N 门课」；
/// 选②（只排到某一周）补一句周数，免得用户在当前周看不到课以为没导进去。
String importSavedMessage(int count, int weeksMask) {
  if (weeksMask == 0) return '已保存 $count 门课';
  final weeks = maskToWeeks(weeksMask);
  if (weeks.isEmpty) return '已保存 $count 门课';
  return '已保存 $count 门课（只排到第 ${weeks.first} 周）';
}

/// 周次选项弹层本体：两个互斥选项 + 选「只排到某一周」时的周数输入。
class _ImportWeeksSheet extends StatefulWidget {
  const _ImportWeeksSheet({
    required this.defaultWeek,
    required this.maxWeek,
    required this.hasSemesterStart,
  });

  final int defaultWeek;
  final int? maxWeek;
  final bool hasSemesterStart;

  @override
  State<_ImportWeeksSheet> createState() => _ImportWeeksSheetState();
}

class _ImportWeeksSheetState extends State<_ImportWeeksSheet> {
  late final TextEditingController _weekCtrl;
  final FocusNode _weekFocus = FocusNode();

  /// false = ① 暂按每周都上（默认）；true = ② 只排到某一周。
  bool _single = false;
  String? _error;

  /// 周数上限：有 maxWeek 用 maxWeek，没有用 53；都夹到 1..53。
  int get _upper => (widget.maxWeek ?? 53).clamp(1, 53);

  String get _helperText =>
      '可填 1–$_upper；默认是当前显示的第 ${widget.defaultWeek} 周';

  @override
  void initState() {
    super.initState();
    _weekCtrl = TextEditingController(text: '${widget.defaultWeek}');
  }

  @override
  void dispose() {
    _weekCtrl.dispose();
    _weekFocus.dispose();
    super.dispose();
  }

  void _selectSingle(bool single) {
    setState(() {
      _single = single;
      _error = null;
    });
    if (single) {
      // 切到「只排到某一周」后直接把焦点给周数输入框（键盘弹出时输入框可见）。
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _single) _weekFocus.requestFocus();
      });
    } else {
      _weekFocus.unfocus();
    }
  }

  void _onWeekChanged(String _) {
    if (_error == null) return;
    setState(() => _error = null);
  }

  void _cancel() {
    Navigator.of(context).pop<int?>(null);
  }

  void _confirm() {
    if (!_single) {
      // 暂按每周都上（全部周）：mask = 0。
      Navigator.of(context).pop<int>(0);
      return;
    }
    final week = int.tryParse(_weekCtrl.text.trim());
    if (week == null || week < 1 || week > _upper) {
      // 非法不关弹层、不写库；错误展示在输入框下并保持焦点。
      setState(() => _error = '周数要填 1–$_upper 之间的整数');
      _weekFocus.requestFocus();
      return;
    }
    Navigator.of(context).pop<int>(weekBit(week));
  }

  @override
  Widget build(BuildContext context) {
    return AppBottomSheet(
      title: '这份课表先按什么周次算？',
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
            if (!widget.hasSemesterStart) ...[
              _noSemesterHint(context),
              const SizedBox(height: AppSpacing.md),
            ],
            _option(
              context,
              key: const ValueKey('import-weeks-all'),
              selected: !_single,
              title: '暂按每周都上（全部周）',
              subtitle: '每门课都排到每一周；之后在周视图里改或删，只影响当前那一周',
              onTap: () => _selectSingle(false),
            ),
            const SizedBox(height: AppSpacing.sm),
            _option(
              context,
              key: const ValueKey('import-weeks-single'),
              selected: _single,
              title: '只排到某一周',
              subtitle: '整张课表只排到你填的那一周，其它周不显示',
              onTap: () => _selectSingle(true),
            ),
            if (_single) ...[
              const SizedBox(height: AppSpacing.md),
              TextField(
                key: const ValueKey('import-weeks-input'),
                controller: _weekCtrl,
                focusNode: _weekFocus,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                onChanged: _onWeekChanged,
                onSubmitted: (_) => _confirm(),
                decoration: InputDecoration(
                  labelText: '排到第几周',
                  helperText: _helperText,
                  helperMaxLines: 2,
                  errorText: _error,
                  errorMaxLines: 2,
                  isDense: true,
                  counterText: '',
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  key: const ValueKey('import-weeks-cancel'),
                  onPressed: _cancel,
                  child: const Text('取消'),
                ),
                const SizedBox(width: AppSpacing.sm),
                FilledButton(
                  key: const ValueKey('import-weeks-confirm'),
                  onPressed: _confirm,
                  child: const Text('开始导入'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 没设开学日时的常驻提示：默认从第 1 周算，设好开学日后当前周才对得上。
  Widget _noSemesterHint(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = AppSemanticColors.of(context);
    return Container(
      key: const ValueKey('import-weeks-no-semester-hint'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: semantic.infoContainer,
        borderRadius: AppThemeTokens.of(context).radii.smAll,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            PhosphorRegular.info,
            size: AppSizes.iconSm,
            color: semantic.onInfoContainer,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              '还没设开学日，默认从第 1 周算；设好开学日后，当前周才会自动对上。',
              style: theme.textTheme.bodySmall?.copyWith(
                color: semantic.onInfoContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 一个单选卡片：选中时用主色容器底 + 尾部 PhosphorFill.check（主色）。
  Widget _option(
    BuildContext context, {
    required Key key,
    required bool selected,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final radii = AppThemeTokens.of(context).radii;
    final textColor = selected
        ? theme.colorScheme.onPrimaryContainer
        : theme.colorScheme.onSurface;
    final subColor = selected
        ? theme.colorScheme.onPrimaryContainer
        : theme.colorScheme.onSurfaceVariant;
    return Material(
      color: selected
          ? theme.colorScheme.primaryContainer
          : theme.colorScheme.surfaceContainer,
      borderRadius: radii.mdAll,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: key,
        onTap: onTap,
        borderRadius: radii.mdAll,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: subColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              if (selected)
                Icon(
                  PhosphorFill.check,
                  color: theme.colorScheme.primary,
                  size: AppSizes.iconMd,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
