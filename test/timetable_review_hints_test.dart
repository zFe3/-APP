import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/domain/timetable/course_parser.dart';
import 'package:student_overview/domain/timetable/period_times.dart';
import 'package:student_overview/domain/timetable/review_hints.dart';
import 'package:student_overview/features/timetable/timetable_page.dart';

/// 校对页的「静默错误」标记：并块（跨 ≥5 节）与被截（课名以 … 结尾 / ≤2 字且跨 ≥3 节）。
///
/// 红线：t1/t2 的 4 节大课不能被标；n09 那种 1–5 并块必须标出来。
void main() {
  testWidgets('校对页：n09 的并块条出标签，t1 的 4 节大课不出', (tester) async {
    // n09 实际识别结果里的并块：周一 8:00–14:15，跨 5 节。
    await tester.pumpWidget(
      MaterialApp(
        home: ReviewPage(
          key: const ValueKey('n09'),
          initial: const [
            ParsedCourse(
              weekday: 1,
              startMin: 8 * 60,
              endMin: 14 * 60 + 15,
              title: '无机化学C1',
              location: 'N104',
            ),
          ],
          periods: kDefaultPeriodTimes,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('可能把两门课并在一起了'),
      findsOneWidget,
      reason: 'n09 的 1–5 并块条必须被标出来',
    );

    // t1 的 4 节大课：8:00–11:40，跨 4 节，不能被标。
    await tester.pumpWidget(
      MaterialApp(
        home: ReviewPage(
          key: const ValueKey('t1'),
          initial: const [
            ParsedCourse(
              weekday: 2,
              startMin: 8 * 60,
              endMin: 11 * 60 + 40,
              title: '产品思维与视觉艺术',
              location: '第二教学馆2-305',
            ),
            ParsedCourse(
              weekday: 4,
              startMin: 13 * 60 + 30,
              endMin: 17 * 60 + 10,
              title: '产品思维与视觉艺术',
              location: '第二教学馆2-308',
            ),
          ],
          periods: kDefaultPeriodTimes,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('可能把两门课并在一起了'), findsNothing);
    expect(find.textContaining('可能被图里的宽度截断了'), findsNothing);
    expect(find.textContaining('可能没读全'), findsNothing);
  });

  test('纯函数：并块 / 被截两类判据与阈值', () {
    expect(reviewHints(title: '线性代数A', from: 1, to: 5), hasLength(1));
    expect(reviewHints(title: '线性代数A', from: 1, to: 4), isEmpty);
    expect(reviewHints(title: '产品思维与视觉艺术', from: 5, to: 8), isEmpty);
    expect(reviewHints(title: '体…', from: 5, to: 6), hasLength(1));
    expect(reviewHints(title: '体育', from: 5, to: 8), hasLength(1));
    expect(reviewHints(title: '体育', from: 5, to: 6), isEmpty);
  });
}
