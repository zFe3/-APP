import 'package:material_ui/material_ui.dart';

import '../../app/design_tokens.dart';
import '../../app/widgets/app_widgets.dart';
import '../../domain/timetable/pdf_timetable_parser.dart';
import '../../domain/timetable/week_mask.dart';
import '../help/help_content.dart';

/// 课表导入校对页：确认有排课的课程与它们的周次，以及没排课的课程。
///
/// 教务 PDF 与其他学校的 Excel / CSV / ICS 共用这一页；[title] 区分来源，
/// PDF 路径保持「确认 PDF 课表」不变。
class PdfReviewPage extends StatelessWidget {
  const PdfReviewPage({
    super.key,
    required this.table,
    required this.semesterStart,
    this.title = '确认 PDF 课表',
  });

  final PdfTimetable table;
  final String semesterStart;
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheduled = table.courses.where((c) => c.scheduled).toList();
    final unscheduled = table.courses.where((c) => !c.scheduled).toList();
    return Scaffold(
      appBar: AppPageAppBar(
        title: Text(title),
        helpPage: HelpPage.timetable,
        actions: [
          TextButton(
            key: const ValueKey('pdf-review-save'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('保存'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          32,
        ),
        children: [
          // 摘要仍是一整段单个 Text（含换行）；这里只把它放进太阳底说明块。
          AppCard(
            tone: AppCardTone.inset,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Text(
              '开学日期：$semesterStart（所在自然周算第 1 周）\n'
              '共 ${scheduled.length} 门有排课，${unscheduled.length} 门未排课。',
              style: theme.textTheme.bodySmall,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final c in scheduled) _ScheduledCard(course: c),
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(title: '未排课'),
          if (unscheduled.isEmpty)
            Text('没有未排课的课程', style: theme.textTheme.bodyMedium)
          else
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: _UnscheduledTable(courses: unscheduled),
            ),
        ],
      ),
    );
  }
}

class _ScheduledCard extends StatelessWidget {
  const _ScheduledCard({required this.course});

  final PdfCourse course;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      key: ValueKey('pdf-course-${course.note}'),
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  course.name,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (course.credits.isNotEmpty)
                Text(
                  '学分/学时 ${course.credits}',
                  style: theme.textTheme.labelSmall,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final s in course.sessions) ...[
            Text(
              '周${'一二三四五六日'[s.day - 1]} 第 ${s.startPeriod}–${s.endPeriod} 节'
              '${s.room.isEmpty ? '' : ' · ${s.room}'}',
              style: theme.textTheme.bodySmall,
            ),
            Text(
              formatWeeks(s.weeks),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
        ],
      ),
    );
  }
}

class _UnscheduledTable extends StatelessWidget {
  const _UnscheduledTable({required this.courses});

  final List<PdfCourse> courses;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    TextStyle? headStyle = theme.textTheme.labelMedium?.copyWith(
      fontWeight: FontWeight.w600,
    );
    return Table(
      key: const ValueKey('pdf-unscheduled-table'),
      border: TableBorder.all(color: theme.colorScheme.outlineVariant),
      columnWidths: const {0: FlexColumnWidth(2.6), 1: FlexColumnWidth(1.2)},
      children: [
        TableRow(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Text('课程', style: headStyle),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Text('学分/学时', style: headStyle),
            ),
          ],
        ),
        for (final c in courses)
          TableRow(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Text(c.name, style: theme.textTheme.bodySmall),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Text(
                  c.credits.isEmpty ? '—' : c.credits,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
      ],
    );
  }
}
