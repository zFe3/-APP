import 'package:material_ui/material_ui.dart';

import '../../app/design_tokens.dart';
import '../../domain/timetable/week_mask.dart';

/// 问开学日期：用 PDF 上的「自 YYYY-MM-DD 开始执行」预填，用户可改。
Future<String?> showSemesterStartDialog(
  BuildContext context, {
  String? initial,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _SemesterStartDialog(initial: initial),
  );
}

class _SemesterStartDialog extends StatefulWidget {
  const _SemesterStartDialog({this.initial});

  final String? initial;

  @override
  State<_SemesterStartDialog> createState() => _SemesterStartDialogState();
}

class _SemesterStartDialogState extends State<_SemesterStartDialog> {
  late final TextEditingController _field = TextEditingController(
    text: widget.initial ?? '',
  );
  String? _error;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _submit() {
    final parsed = parseDateOnly(_field.text);
    if (parsed == null) {
      setState(() => _error = '日期格式不对，请写成 2026-08-31 这样。');
      return;
    }
    Navigator.of(context).pop(dateToText(parsed));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('开学日期'),
      // 与学期设置弹窗同一套外壳留白（标题/正文/按钮区）。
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
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '按校历填开学日期。开学日所在的自然周（周一到周日）算第 1 周。',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            key: const ValueKey('semester-start-field'),
            controller: _field,
            keyboardType: TextInputType.datetime,
            decoration: InputDecoration(
              labelText: '开学日期（YYYY-MM-DD）',
              hintText: '2026-08-31',
              errorText: _error,
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(
          key: const ValueKey('semester-start-confirm'),
          onPressed: _submit,
          child: const Text('确定'),
        ),
      ],
    );
  }
}
