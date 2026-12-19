import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../data/db/app_database.dart';
import '../../domain/todo.dart';
import '../../domain/timetable/week_mask.dart';

enum _DueMode { none, date, beforeClass }

/// 打开添加/编辑待办的底部弹层；[todo] 为空 = 添加。
Future<void> showTodoEditor(BuildContext context, {Todo? todo}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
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
  late _DueMode _dueMode;
  late DateTime _date;
  TimeOfDay? _time;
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
    _titleCtrl = TextEditingController(text: t?.title ?? '');
    _noteCtrl = TextEditingController(text: t?.note ?? '');
    _priority = TodoPriority.fromValue(t?.priority ?? 1);
    _date = todoDateOnly(now);
    if (t == null) {
      _dueMode = _DueMode.date;
      return;
    }
    final dueAt = t.dueAt;
    if (dueAt == null) {
      _dueMode = _DueMode.none;
      return;
    }
    final due = todoFromMs(dueAt);
    _date = todoDateOnly(due);
    final label = t.dueLabel ?? '';
    if (label.startsWith('下节课前')) {
      _dueMode = _DueMode.beforeClass;
      _resolvedDueAt = dueAt;
      _resolvedDueLabel = label;
    } else {
      _dueMode = _DueMode.date;
      _time = todoDueHasTime(dueAt)
          ? TimeOfDay(hour: due.hour, minute: due.minute)
          : null;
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
    if (!hasSchedule) return '还没有课表：导入课表后才能用「下节课前」';
    if (!hasAvailable) {
      if (needsSemesterStart) {
        return '还没设置学期开学日，暂时算不出下节课；请先在设置里补开学日。';
      }
      return '当前课表没有未来课时，暂时不能用「下节课前」';
    }
    return '';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: '选择截止日期',
      cancelText: '取消',
      confirmText: '确定',
    );
    if (picked == null || !mounted) return;
    setState(() => _date = todoDateOnly(picked));
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 8, minute: 0),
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
    setState(() => _time = picked);
  }

  Future<void> _save() async {
    if (_saving || _deleting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final now = ref.read(todoClockProvider)();
    final slots =
        ref.read(scheduleSlotsProvider).value ?? const <ScheduleSlot>[];
    final semester = ref.read(scheduleSemesterProvider).value;
    final options = _courseOptions(slots: slots, semester: semester, now: now);

    int? dueAt;
    String? dueLabel;
    switch (_dueMode) {
      case _DueMode.none:
        break;
      case _DueMode.date:
        dueAt = todoMs(
          DateTime(
            _date.year,
            _date.month,
            _date.day,
            _time?.hour ?? 0,
            _time?.minute ?? 0,
          ),
        );
        break;
      case _DueMode.beforeClass:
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
        } else if (_resolvedDueAt != null && _resolvedDueLabel != null) {
          dueAt = _resolvedDueAt;
          dueLabel = _resolvedDueLabel;
        } else {
          setState(() => _error = '请选择一门课');
          return;
        }
    }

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
          dueAt: dueAt,
          dueLabel: dueLabel,
          priority: _priority.value,
        );
      } else {
        await controller.updateTodo(
          widget.todo!.id,
          title: title,
          note: note.isEmpty ? null : note,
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

  String _clock(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: '关闭',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              TextFormField(
                key: const Key('todo-title-field'),
                controller: _titleCtrl,
                autofocus: !_editing,
                maxLength: 200,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: '标题（必填）',
                  hintText: '要做什么？',
                  border: OutlineInputBorder(),
                  counterText: '',
                ),
                validator: (value) {
                  final text = (value ?? '').trim();
                  if (text.isEmpty) return '请填写标题';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('todo-note-field'),
                controller: _noteCtrl,
                minLines: 1,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: '备注（可选）',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Text('优先级', style: theme.textTheme.titleSmall),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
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
              const SizedBox(height: 16),
              Text('截止', style: theme.textTheme.titleSmall),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    key: const Key('todo-due-none'),
                    label: const Text('无日期'),
                    selected: _dueMode == _DueMode.none,
                    onSelected: (_) => setState(() => _dueMode = _DueMode.none),
                  ),
                  ChoiceChip(
                    key: const Key('todo-due-date'),
                    label: const Text('指定日期'),
                    selected: _dueMode == _DueMode.date,
                    onSelected: (_) => setState(() => _dueMode = _DueMode.date),
                  ),
                  ChoiceChip(
                    key: const Key('todo-due-before-class'),
                    label: const Text('下节课前'),
                    selected: _dueMode == _DueMode.beforeClass,
                    onSelected: canBeforeClass
                        ? (_) => setState(() {
                            _dueMode = _DueMode.beforeClass;
                            _error = null;
                          })
                        : null,
                  ),
                ],
              ),
              if (!canBeforeClass && hint.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    hint,
                    key: const Key('todo-before-class-hint'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              if (_dueMode == _DueMode.none)
                Text(
                  '不设截止日期，归入「无日期」。',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              if (_dueMode == _DueMode.date) ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      key: const Key('todo-pick-date'),
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_today_outlined, size: 18),
                      label: Text('日期：${_dateLabel(_date, now)}'),
                    ),
                    OutlinedButton.icon(
                      key: const Key('todo-pick-time'),
                      onPressed: _pickTime,
                      icon: const Icon(Icons.schedule_outlined, size: 18),
                      label: Text(
                        _time == null ? '时间（可选）' : '时间：${_clock(_time!)}',
                      ),
                    ),
                    if (_time != null)
                      TextButton(
                        key: const Key('todo-clear-time'),
                        onPressed: () => setState(() => _time = null),
                        child: const Text('清除时间'),
                      ),
                  ],
                ),
              ],
              if (_dueMode == _DueMode.beforeClass) ...[
                if (options.isNotEmpty)
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText: '课程（必选）',
                      border: OutlineInputBorder(),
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
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '截止：$previewLabel',
                      key: const Key('todo-before-class-preview'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '请选择一门课；截止时间 = 这门课下一次上课时间。',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                if (hint.isNotEmpty && canBeforeClass)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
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
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    _error!,
                    key: const Key('todo-editor-error'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: 18),
              Row(
                children: [
                  if (_editing)
                    TextButton.icon(
                      key: const Key('todo-delete-button'),
                      onPressed: _saving || _deleting ? null : _delete,
                      style: TextButton.styleFrom(
                        foregroundColor: theme.colorScheme.error,
                      ),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('删除待办'),
                    ),
                  const Spacer(),
                  TextButton(
                    onPressed: _saving || _deleting
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    key: const Key('todo-save-button'),
                    onPressed: _saving || _deleting ? null : _save,
                    child: Text(_saving ? '保存中…' : '保存'),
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
