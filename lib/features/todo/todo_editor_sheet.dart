import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/design_tokens.dart';
import '../../app/icons/unipage_icons.dart';
import '../../app/providers.dart';
import '../../app/widgets/app_widgets.dart';
import '../../data/db/app_database.dart';
import '../../domain/todo.dart';
import '../../domain/timetable/week_mask.dart';

/// 待办的起止模式（四选一）：
/// - 今日：开始=今天、截止=今天；
/// - 下节课前：开始=今天、截止=所选课程的下一次上课；
/// - 自定义起止：开始必选（默认今天）、截止可空（从某天起的长期）；
/// - 无截止：开始=今天、不设截止。
///
/// 未写 `start_at`（NULL = 立即生效）不回填：编辑时保持空起点，
/// 只有用户主动选开始日期时才写入；NULL 与「开始 ≤ 今天」同样进「今天」。
enum _TimeMode { today, beforeClass, custom, none }

/// 打开添加/编辑待办的底部弹层；[todo] 为空 = 添加。
Future<void> showTodoEditor(BuildContext context, {Todo? todo}) {
  return showAppBottomSheet<void>(
    context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    builder: (_) => TodoEditorSheet(todo: todo),
  );
}

class TodoEditorSheet extends ConsumerStatefulWidget {
  const TodoEditorSheet({super.key, this.todo});

  final Todo? todo;

  @override
  ConsumerState<TodoEditorSheet> createState() => _TodoEditorSheetState();
}

class _TodoEditorSheetState extends ConsumerState<TodoEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _noteCtrl;
  late TodoPriority _priority;
  late _TimeMode _mode;

  /// 原待办未写开始日期（start_at 为空）：按新口径 NULL = 立即生效。
  /// 只影响回显与是否回填，不影响新待办。
  late bool _immediateStart;

  /// 开始日期（新待办必选；未写开始日期时为 null＝立即生效）。
  DateTime? _startDate;

  /// 自定义起止的截止日期/时间；可为空。
  DateTime? _dueDate;
  TimeOfDay? _dueTime;

  String? _selectedCourse;
  int? _resolvedDueAt;
  String? _resolvedDueLabel;
  String? _error;
  bool _saving = false;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    final t = widget.todo;
    final now = ref.read(todoClockProvider)();
    final today = todoDateOnly(now);
    _titleCtrl = TextEditingController(text: t?.title ?? '');
    _noteCtrl = TextEditingController(text: t?.note ?? '');
    _priority = TodoPriority.fromValue(t?.priority ?? 1);
    _immediateStart = t != null && t.startAt == null;

    if (t == null) {
      _mode = _TimeMode.today;
      _startDate = today;
      return;
    }

    final startAt = t.startAt;
    if (startAt != null) _startDate = todoDateOnly(todoFromMs(startAt));

    final dueAt = t.dueAt;
    if (dueAt == null) {
      final start = _startDate;
      if (start == null || start == today) {
        _mode = _TimeMode.none;
      } else {
        _mode = _TimeMode.custom;
      }
      return;
    }

    final due = todoFromMs(dueAt);
    final dueDay = todoDateOnly(due);
    final label = t.dueLabel ?? '';
    if (label.startsWith('下节课前')) {
      _mode = _TimeMode.beforeClass;
      _resolvedDueAt = dueAt;
      _resolvedDueLabel = label;
      return;
    }

    _dueDate = dueDay;
    if (todoDueHasTime(dueAt)) {
      _dueTime = TimeOfDay(hour: due.hour, minute: due.minute);
    }
    // 只有「今天到期、无具体时间、起点就是今天/立即生效」回显为「今日」；
    // 带时间、起点更早或截止在别天的，回显为「自定义起止」以免改掉原值。
    if (dueDay == today &&
        _dueTime == null &&
        (_startDate == null || _startDate == today)) {
      _mode = _TimeMode.today;
    } else {
      _mode = _TimeMode.custom;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  bool get _editing => widget.todo != null;

  bool get _existingNextClass {
    final t = widget.todo;
    return t != null &&
        t.dueAt != null &&
        (t.dueLabel ?? '').startsWith('下节课前');
  }

  List<TodoCourseOption> _courseOptions({
    required List<ScheduleSlot> slots,
    required ({String? start, int? maxWeek})? semester,
    required DateTime now,
  }) {
    return todoCourseOptions(
      slots: todoClassSlotsFromRows(slots),
      now: now,
      semesterStart: parseDateOnly(semester?.start),
      maxWeek: semester?.maxWeek,
    );
  }

  String _beforeClassHint({
    required bool loading,
    required bool failed,
    required bool hasSchedule,
    required bool hasAvailable,
    required bool needsSemesterStart,
  }) {
    if (loading) return '正在读取课表…';
    if (failed) return '课表读取失败，暂时不能用「下节课前」';
    if (!hasSchedule) {
      return '还没有课表：到课表 Tab 点「导入课表」，导入后才能用「下节课前」';
    }
    if (!hasAvailable) {
      if (needsSemesterStart) {
        return '还没设置学期开学日，暂时算不出下节课；请到课表顶栏「学期设置」里补开学日。';
      }
      return '当前课表没有未来课时，暂时不能用「下节课前」';
    }
    return '';
  }

  /// 切换起止选项。新待办的开始默认今天；未写开始日期的任务保持空起点（立即生效），
  /// 直到用户主动选出开始日期。
  void _selectMode(_TimeMode mode) {
    if (_mode == mode) return;
    final now = ref.read(todoClockProvider)();
    final today = todoDateOnly(now);
    setState(() {
      _mode = mode;
      _error = null;
      if (mode == _TimeMode.today) {
        if (!_immediateStart) _startDate = today;
        _dueDate = null;
        _dueTime = null;
      } else if (mode == _TimeMode.beforeClass) {
        if (!_immediateStart) _startDate = today;
      } else if (mode == _TimeMode.custom) {
        if (!_immediateStart) _startDate ??= today;
        _dueDate = null;
        _dueTime = null;
      } else {
        if (!_immediateStart) _startDate = today;
        _dueDate = null;
        _dueTime = null;
      }
    });
  }

  Future<void> _pickStartDate() async {
    final now = ref.read(todoClockProvider)();
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? todoDateOnly(now),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: '选择开始日期',
      cancelText: '取消',
      confirmText: '确定',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _startDate = todoDateOnly(picked);
      _immediateStart = false;
      _error = null;
    });
  }

  Future<void> _pickDueDate() async {
    final now = ref.read(todoClockProvider)();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? _startDate ?? todoDateOnly(now),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: '选择截止日期',
      cancelText: '取消',
      confirmText: '确定',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dueDate = todoDateOnly(picked);
      _error = null;
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _dueTime ?? const TimeOfDay(hour: 8, minute: 0),
      initialEntryMode: TimePickerEntryMode.input,
      helpText: '选择截止时间（可选）',
      cancelText: '取消',
      confirmText: '确定',
      hourLabelText: '时',
      minuteLabelText: '分',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dueTime = picked;
      _error = null;
    });
  }

  Future<void> _save() async {
    if (_saving || _deleting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final now = ref.read(todoClockProvider)();
    final today = todoDateOnly(now);
    final slots =
        ref.read(scheduleSlotsProvider).value ?? const <ScheduleSlot>[];
    final semester = ref.read(scheduleSemesterProvider).value;
    final options = _courseOptions(slots: slots, semester: semester, now: now);

    DateTime? startDay;
    DateTime? dueDay;
    int? dueAt;
    String? dueLabel;

    if (_mode == _TimeMode.beforeClass) {
      TodoNextClass? next;
      for (final option in options) {
        if (option.title == _selectedCourse) {
          next = option.next;
          break;
        }
      }
      if (next != null) {
        dueAt = todoMs(next.when);
        dueLabel = next.dueLabel;
        dueDay = todoDateOnly(next.when);
      } else if (_resolvedDueAt != null && _resolvedDueLabel != null) {
        dueAt = _resolvedDueAt;
        dueLabel = _resolvedDueLabel;
        dueDay = todoDateOnly(todoFromMs(_resolvedDueAt!));
      } else {
        setState(() => _error = '请选择一门课');
        return;
      }
      startDay = _immediateStart ? null : (_startDate ?? today);
    } else if (_mode == _TimeMode.today) {
      startDay = _immediateStart ? null : today;
      dueDay = today;
      dueAt = todoMs(today);
    } else if (_mode == _TimeMode.none) {
      startDay = _immediateStart ? null : today;
      dueDay = null;
    } else {
      startDay = _startDate;
      dueDay = _dueDate;
      if (dueDay != null) {
        dueAt = todoMs(
          DateTime(
            dueDay.year,
            dueDay.month,
            dueDay.day,
            _dueTime?.hour ?? 0,
            _dueTime?.minute ?? 0,
          ),
        );
      }
    }

    if (startDay != null && dueDay != null && dueDay.isBefore(startDay)) {
      setState(() => _error = '开始日期不能晚于截止日期');
      return;
    }
    final startAt = startDay == null ? null : todoMs(startDay);

    final title = _titleCtrl.text.trim();
    final note = _noteCtrl.text.trim();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final controller = ref.read(todosProvider.notifier);
      if (widget.todo == null) {
        await controller.add(
          title: title,
          note: note.isEmpty ? null : note,
          startAt: startAt,
          dueAt: dueAt,
          dueLabel: dueLabel,
          priority: _priority.value,
        );
      } else {
        await controller.updateTodo(
          widget.todo!.id,
          title: title,
          note: note.isEmpty ? null : note,
          startAt: startAt,
          dueAt: dueAt,
          dueLabel: dueLabel,
          priority: _priority.value,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = '保存失败：$e';
      });
    }
  }

  Future<void> _delete() async {
    final todo = widget.todo;
    if (todo == null || _saving || _deleting) return;
    setState(() {
      _deleting = true;
      _error = null;
    });
    try {
      await ref.read(todosProvider.notifier).delete(todo.id);
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _deleting = false;
        _error = '删除失败：$e';
      });
    }
  }

  String _dateLabel(DateTime date, DateTime now) {
    final today = todoDateOnly(now);
    final day = todoDateOnly(date);
    final md = '${date.month}月${date.day}日';
    if (day == today) return '今天（$md）';
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    if (day == tomorrow) return '明天（$md）';
    if (date.year == today.year) return md;
    return '${date.year}年$md';
  }

  String _startLabel(DateTime now) {
    final start = _startDate;
    if (start == null) return '立即生效';
    return _dateLabel(start, now);
  }

  String _clock(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  /// 开始/截止摘要的统一轻量信息块（太阳底 + 图标 + 文案）；Key 仍挂在 Text 上。
  Widget _summaryBlock({
    required Key key,
    required IconData icon,
    required String text,
  }) {
    final theme = Theme.of(context);
    return AppCard(
      tone: AppCardTone.inset,
      radius: AppThemeTokens.of(context).radii.md,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: AppSizes.iconSm,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              key: key,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 弹层内校验/保存错误：danger 容器 + 图标，Key 仍在错误文案 Text 上。
  Widget _errorBlock(String error) {
    final theme = Theme.of(context);
    final sem = AppSemanticColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: sem.dangerContainer,
        borderRadius: AppThemeTokens.of(context).radii.mdAll,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            UnipageIcons.warning,
            size: AppSizes.iconSm,
            color: sem.danger,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              error,
              key: const Key('todo-editor-error'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: sem.onDangerContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    final now = ref.watch(todoClockProvider)();
    final slotsAsync = ref.watch(scheduleSlotsProvider);
    final semesterAsync = ref.watch(scheduleSemesterProvider);
    final scheduleLoading = slotsAsync.isLoading || semesterAsync.isLoading;
    final scheduleFailed = slotsAsync.hasError || semesterAsync.hasError;
    final slots = slotsAsync.value ?? const <ScheduleSlot>[];
    final semester = semesterAsync.value;
    final options = scheduleLoading || scheduleFailed
        ? const <TodoCourseOption>[]
        : _courseOptions(slots: slots, semester: semester, now: now);
    final hasAvailable = options.any((o) => o.available);
    final canBeforeClass = _existingNextClass || hasAvailable;
    final needsSemesterStart =
        semester?.start == null &&
        slots.any((s) => s.enabled && s.weeksMask != 0);
    final hint = _beforeClassHint(
      loading: scheduleLoading,
      failed: scheduleFailed,
      hasSchedule: slots.isNotEmpty,
      hasAvailable: hasAvailable,
      needsSemesterStart: needsSemesterStart,
    );
    final dropdownValue = options.any((o) => o.title == _selectedCourse)
        ? _selectedCourse
        : null;
    TodoNextClass? selectedNext;
    for (final option in options) {
      if (option.title == _selectedCourse) {
        selectedNext = option.next;
        break;
      }
    }
    final previewLabel = selectedNext?.dueLabel ?? _resolvedDueLabel;
    final startLabel = _startLabel(now);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.md,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _editing ? '编辑待办' : '添加待办',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: mochi.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: '关闭',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(UnipageIcons.close, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                key: const Key('todo-title-field'),
                controller: _titleCtrl,
                autofocus: !_editing,
                maxLength: 200,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: '标题（必填）',
                  hintText: '要做什么？',
                  counterText: '',
                ),
                validator: (value) {
                  final text = (value ?? '').trim();
                  if (text.isEmpty) return '请填写标题';
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                key: const Key('todo-note-field'),
                controller: _noteCtrl,
                minLines: 1,
                maxLines: 2,
                decoration: const InputDecoration(labelText: '备注（可选）'),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                '优先级',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final p in const [
                    TodoPriority.high,
                    TodoPriority.medium,
                    TodoPriority.low,
                  ])
                    ChoiceChip(
                      key: Key('todo-priority-${p.name}'),
                      label: Text(p.label),
                      selected: _priority == p,
                      onSelected: (_) => setState(() => _priority = p),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                '起止',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  ChoiceChip(
                    key: const Key('todo-due-today'),
                    label: const Text('今日'),
                    selected: _mode == _TimeMode.today,
                    onSelected: (_) => _selectMode(_TimeMode.today),
                  ),
                  ChoiceChip(
                    key: const Key('todo-due-before-class'),
                    label: const Text('下节课前'),
                    selected: _mode == _TimeMode.beforeClass,
                    onSelected: canBeforeClass
                        ? (_) => _selectMode(_TimeMode.beforeClass)
                        : null,
                  ),
                  ChoiceChip(
                    key: const Key('todo-due-custom'),
                    label: const Text('自定义起止'),
                    selected: _mode == _TimeMode.custom,
                    onSelected: (_) => _selectMode(_TimeMode.custom),
                  ),
                  ChoiceChip(
                    key: const Key('todo-due-none'),
                    label: const Text('无截止'),
                    selected: _mode == _TimeMode.none,
                    onSelected: (_) => _selectMode(_TimeMode.none),
                  ),
                ],
              ),
              if (!canBeforeClass && hint.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Text(
                    hint,
                    key: const Key('todo-before-class-hint'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              if (_mode == _TimeMode.today)
                _summaryBlock(
                  key: const Key('todo-range-summary'),
                  icon: UnipageIcons.calendar,
                  text: '开始：$startLabel；截止：今天。',
                ),
              if (_mode == _TimeMode.none)
                _summaryBlock(
                  key: const Key('todo-range-summary'),
                  icon: UnipageIcons.calendarX,
                  text: _startDate == null
                      ? '不设截止日期，立即生效，一直在「今天」。'
                      : '不设截止日期，从$startLabel起一直在「今天」。',
                ),
              if (_mode == _TimeMode.custom) ...[
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      key: const Key('todo-pick-start'),
                      onPressed: _pickStartDate,
                      icon: const Icon(UnipageIcons.play, size: 18),
                      label: Text('开始：$startLabel'),
                    ),
                    if (_dueDate == null)
                      OutlinedButton.icon(
                        key: const Key('todo-pick-date'),
                        onPressed: _pickDueDate,
                        icon: const Icon(UnipageIcons.calendarX, size: 18),
                        label: const Text('截止：可选（不设）'),
                      )
                    else ...[
                      OutlinedButton.icon(
                        key: const Key('todo-pick-date'),
                        onPressed: _pickDueDate,
                        icon: const Icon(UnipageIcons.calendar, size: 18),
                        label: Text('截止：${_dateLabel(_dueDate!, now)}'),
                      ),
                      OutlinedButton.icon(
                        key: const Key('todo-pick-time'),
                        onPressed: _pickTime,
                        icon: const Icon(UnipageIcons.clock, size: 18),
                        label: Text(
                          _dueTime == null
                              ? '时间（可选）'
                              : '时间：${_clock(_dueTime!)}',
                        ),
                      ),
                      if (_dueTime != null)
                        TextButton(
                          key: const Key('todo-clear-time'),
                          onPressed: () => setState(() => _dueTime = null),
                          child: const Text('清除时间'),
                        ),
                      TextButton(
                        key: const Key('todo-clear-due'),
                        onPressed: () => setState(() {
                          _dueDate = null;
                          _dueTime = null;
                          _error = null;
                        }),
                        child: const Text('清除截止'),
                      ),
                    ],
                  ],
                ),
                if (_startDate == null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Text(
                      '未写开始日期：按「立即生效」处理；要指定起点请点「开始」。',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
              if (_mode == _TimeMode.beforeClass) ...[
                _summaryBlock(
                  key: const Key('todo-start-summary'),
                  icon: UnipageIcons.play,
                  text: '开始：$startLabel',
                ),
                const SizedBox(height: AppSpacing.sm),
                if (options.isNotEmpty)
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText: '课程（必选）',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        key: const Key('todo-course-dropdown'),
                        value: dropdownValue,
                        isExpanded: true,
                        hint: const Text('选择课程'),
                        items: [
                          for (final option in options)
                            DropdownMenuItem<String>(
                              value: option.title,
                              enabled: option.available,
                              child: Text(
                                option.available
                                    ? option.title
                                    : '${option.title}（无未来课时）',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          TodoNextClass? next;
                          for (final option in options) {
                            if (option.title == value) {
                              next = option.next;
                              break;
                            }
                          }
                          setState(() {
                            _selectedCourse = value;
                            _error = null;
                            if (next != null) {
                              _resolvedDueAt = todoMs(next.when);
                              _resolvedDueLabel = next.dueLabel;
                            }
                          });
                        },
                      ),
                    ),
                  ),
                if (previewLabel != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Text(
                      '截止：$previewLabel',
                      key: const Key('todo-before-class-preview'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Text(
                      '请选择一门课；截止时间 = 这门课下一次上课时间。',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                if (hint.isNotEmpty && canBeforeClass)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Text(
                      hint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: _errorBlock(_error!),
                ),
              const SizedBox(height: AppSpacing.lg),
              const Divider(height: 1),
              const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    if (_editing)
                      TextButton.icon(
                        key: const Key('todo-delete-button'),
                        onPressed: _saving || _deleting ? null : _delete,
                        style: TextButton.styleFrom(
                          foregroundColor: AppSemanticColors.of(
                            context,
                          ).danger,
                        ),
                        icon: const Icon(UnipageIcons.trash, size: 18),
                        label: const Text('删除待办'),
                      ),
                  const Spacer(),
                  TextButton(
                    onPressed: _saving || _deleting
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  PressScale(
                    child: FilledButton(
                      key: const Key('todo-save-button'),
                      onPressed: _saving || _deleting ? null : _save,
                      child: Text(_saving ? '保存中…' : '保存'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
