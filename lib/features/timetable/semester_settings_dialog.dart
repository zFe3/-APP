import 'package:material_ui/material_ui.dart';

import '../../app/design_tokens.dart';
import '../../domain/timetable/week_mask.dart';

/// 学期设置：改开学日、改最大周，并说明「重新导入 PDF」会做什么。
///
/// 返回 `(start: yyyy-MM-dd, maxWeek: 1..53)`；取消返回 null（不落库）。
Future<({String start, int maxWeek})?> showSemesterSettingsDialog(
  BuildContext context, {
  String? initialStart,
  int? initialMaxWeek,
}) {
  return showDialog<({String start, int maxWeek})>(
    context: context,
    builder: (_) => _SemesterSettingsDialog(
      initialStart: initialStart,
      initialMaxWeek: initialMaxWeek ?? 18,
    ),
  );
}

class _SemesterSettingsDialog extends StatefulWidget {
  const _SemesterSettingsDialog({
    required this.initialStart,
    required this.initialMaxWeek,
  });

  final String? initialStart;
  final int initialMaxWeek;

  @override
  State<_SemesterSettingsDialog> createState() =>
      _SemesterSettingsDialogState();
}

class _SemesterSettingsDialogState extends State<_SemesterSettingsDialog> {
  late final TextEditingController _start = TextEditingController(
    text: widget.initialStart ?? '',
  );
  late final TextEditingController _maxWeek = TextEditingController(
    text: '${widget.initialMaxWeek}',
  );
  String? _startError;
  String? _maxWeekError;

  @override
  void dispose() {
    _start.dispose();
    _maxWeek.dispose();
    super.dispose();
  }

  void _submit() {
    final parsed = parseDateOnly(_start.text);
    final maxWeek = int.tryParse(_maxWeek.text.trim());
    final startError = parsed == null ? '日期格式不对，请写成 2026-08-31 这样。' : null;
    final maxWeekError = (maxWeek == null || maxWeek < 1 || maxWeek > 53)
        ? '最大周要填 1–53 之间的整数。'
        : null;
    if (startError != null || maxWeekError != null) {
      setState(() {
        _startError = startError;
        _maxWeekError = maxWeekError;
      });
      return;
    }
    Navigator.of(context).pop((start: dateToText(parsed!), maxWeek: maxWeek!));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('学期设置'),
      // 弹窗外壳统一：20 左右留白、标题与正文 8、底部按钮区 16。
      titlePadding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.xl,
        AppSpacing.xl,
        AppSpacing.sm,
      ),
      contentPadding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        0,
        AppSpacing.xl,
        AppSpacing.lg,
      ),
      actionsPadding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        0,
        AppSpacing.xl,
        AppSpacing.lg,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '开学日所在的自然周（周一到周日）算第 1 周，'
              '课表页的「本周」和周次范围都按它算。',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const ValueKey('semester-settings-start'),
              controller: _start,
              keyboardType: TextInputType.datetime,
              decoration: InputDecoration(
                labelText: '开学日期（YYYY-MM-DD）',
                hintText: '2026-08-31',
                errorText: _startError,
              ),
              onChanged: (_) => setState(() => _startError = null),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const ValueKey('semester-settings-max-week'),
              controller: _maxWeek,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: '最大周（1–53）',
                hintText: '19',
                errorText: _maxWeekError,
              ),
              onChanged: (_) => setState(() => _maxWeekError = null),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              '重新导入 PDF 会替换整份课表：旧的排课和未排课课程都会被清掉，'
              '并更新开学日与最大周；课程周次按新 PDF 重新写入。',
              key: const ValueKey('semester-settings-hint'),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const ValueKey('semester-settings-cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(
          key: const ValueKey('semester-settings-save'),
          onPressed: _submit,
          child: const Text('保存'),
        ),
      ],
    );
  }
}
