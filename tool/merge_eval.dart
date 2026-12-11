// B（同课投票 / 碎片合并）的验收探针：拿真机出来过的 OCR 碎片当输入，
// 看合并结果对不对。跑法：dart run tool/merge_eval.dart
import 'package:student_overview/domain/timetable/course_merger.dart';
import 'package:student_overview/domain/timetable/course_parser.dart';

const _merger = CourseMerger();

int pass = 0;
int fail = 0;

void check(String name, List<ParsedCourse> input, bool Function(List<ParsedCourse>) ok,
    void Function(List<ParsedCourse>) show) {
  final out = _merger.unify(input);
  final good = ok(out);
  if (good) {
    pass++;
    print('✓ $name');
  } else {
    fail++;
    print('✗ $name');
    show(out);
  }
}

ParsedCourse c(int wd, int start, int end, String title, [String loc = '']) => ParsedCourse(
      weekday: wd,
      startMin: start,
      endMin: end,
      title: title,
      location: loc,
    );

bool _has(List<ParsedCourse> list, String title) => list.any((x) => x.title == title);

void main() {
  // 1. 同一块被切成上下两半：各自都不是课名，拼起来才像
  check(
    '上下两半拼回一门课',
    [
      c(2, 945, 985, '马克思主', 'C-5-447'),
      c(2, 990, 1030, '又基孕原里', 'C-5-447'),
    ],
    (out) => out.length == 1 && out.first.title == '马克思主义基本原理',
    (out) => out.forEach(print),
  );

  // 2. 完整块 + 另一天的碎片：名字统一，时间各自保留
  check(
    '完整课名补齐碎片',
    [
      c(1, 945, 1030, '马克思主义基本原理', 'C-5-447'),
      c(3, 945, 1030, '又基孕原里', 'C-5-447'),
    ],
    (out) => out.length == 2 && out.every((x) => x.title == '马克思主义基本原理'),
    (out) => out.forEach(print),
  );

  // 3. 同一门课、不同天：不能被并成一门
  check(
    '同一门课上两次仍算两节',
    [
      c(1, 615, 700, '高等数学A1', 'C-5-232'),
      c(3, 615, 700, '高等数学A1', 'C-5-232'),
    ],
    (out) => out.length == 2,
    (out) => out.forEach(print),
  );

  // 4. 课号不同是两门课
  check(
    '高等数学A1/A2 不合',
    [
      c(1, 615, 700, '高等数学A1', 'C-5-232'),
      c(2, 615, 700, '高等数学A2', 'C-5-232'),
    ],
    (out) => out.length == 2,
    (out) => out.forEach(print),
  );

  // 5. 课表 App 用省略号截断的名字，被同一门课补全
  check(
    '截断的名字被补全',
    [
      c(4, 510, 700, '习近平新时…', '综合教学1号楼'),
      c(2, 510, 640, '习近平新时代中国特色社会主义思想概论', '综合教学1号楼'),
    ],
    (out) => out.length == 2 && out.every((x) => x.title.startsWith('习近平新时代')),
    (out) => out.forEach(print),
  );

  // 6. 被按节次劈成两块的同一门课，时间要连起来
  check(
    '连堂两块合成一整段',
    [
      c(2, 870, 970, '数学分析A1', '综合教学1'),
      c(2, 975, 1030, '数学分析A1', '综合教学1'),
    ],
    (out) => out.length == 1 && out.first.startMin == 870 && out.first.endMin == 1030,
    (out) => out.forEach(print),
  );

  // 7. 两门完全不同的课不能动
  check(
    '不同课程不受影响',
    [
      c(1, 615, 700, '大学英语B1', 'C-5-445'),
      c(5, 870, 940, '大学物理实验B1', '创设-7楼'),
    ],
    (out) => out.length == 2 && _has(out, '大学英语B1') && _has(out, '大学物理实验B1'),
    (out) => out.forEach(print),
  );

  // 8. 词库外的新课不能因为「都没对上词库」被并在一起
  check(
    '词库外课程各自独立',
    [
      c(1, 615, 700, '数据可视化入门', 'A-101'),
      c(2, 615, 700, '数字媒体设计', 'A-102'),
    ],
    (out) => out.length == 2,
    (out) => out.forEach(print),
  );

  // 9. 十几门互不相干的课不能被乱并（含词库内课名相邻排布）
  check(
    '相邻的不同课不误并',
    [
      c(1, 480, 520, '高等数学A1'),
      c(1, 525, 565, '大学物理B1'),
      c(1, 570, 610, '大学英语B1'),
      c(1, 615, 655, '线性代数'),
      c(1, 660, 700, '概率论与数理统计'),
      c(1, 705, 745, '马克思主义基本原理'),
      c(1, 750, 790, '中国近现代史纲要'),
      c(1, 795, 835, '计算机程序设计基础'),
      c(1, 840, 880, '数据结构'),
      c(1, 885, 925, '体育一基础1'),
      c(1, 930, 970, '大学化学'),
      c(1, 975, 1015, '工程制图'),
    ],
    (out) => out.length == 12,
    (out) => out.forEach(print),
  );

  print('');
  print('通过 $pass / ${pass + fail}');
}
