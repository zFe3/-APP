// 拿上一次真机识别出来的原始串，重放 B（同课投票 / 碎片合并）。
// 数据来自 integration_test 里 t4（第 15 周）与 t5（第 5 周）两所外校课表的 debug 输出。
// 跑法：dart run tool/merge_replay.dart
import 'package:student_overview/domain/timetable/course_merger.dart';
import 'package:student_overview/domain/timetable/course_parser.dart';

ParsedCourse c(int wd, int from, int to, String title, [String loc = '']) =>
    ParsedCourse(weekday: wd, startMin: from, endMin: to, title: title, location: loc);

void main() {
  final t4 = [
    c(1, 615, 700, '高等数学A1', 'C-5-232'),
    c(1, 945, 985, '马克思主', ''),
    c(1, 990, 1030, '又基孕原里', 'C-5-447'),
    c(2, 510, 595, '大学英语B1', 'C-5-445'),
    c(2, 1035, 1125, '体育惧乐部1', '北区运动 场高尔夫 球场'),
    c(2, 1230, 1270, '形势与政策1', ''),
    c(3, 615, 700, '高等数学A1', 'C-5-232'),
    c(3, 1140, 1180, '大学生心理健康教育', ''),
    c(4, 555, 700, '计算与人工智能基础A机房', 'C-5-361'),
    c(4, 945, 1030, '大学物理B1,26級电子2班,26級机器人班', 'C-5-237'),
    c(5, 885, 925, '大学物理实验B17', ''),
    c(5, 930, 1030, '大物实验', '室'),
  ];

  final t5 = [
    c(1, 615, 700, '高等数学A1', 'C-5-232'),
    c(1, 945, 985, '马克思主', ''),
    c(1, 990, 1030, '义基孕凉理', 'C-5-447'),
    c(2, 510, 595, '大学英语B1', 'C-5-445'),
    c(2, 1035, 1125, '体育俱乐部1', '北区运动 场高尔夫 球场'),
    c(3, 615, 700, '高等', 'A1,264% C-5-232'),
    c(3, 1140, 1180, '大学生心理健康教育', ''),
    c(4, 465, 505, '计算与人工智能基础A', ''),
    c(4, 555, 700, '计算与人工智能基霍A机房', 'C-5-361'),
    c(4, 945, 1030, '大学物理B1', 'C-5-237'),
  ];

  for (final entry in {'t4': t4, 't5': t5}.entries) {
    final before = entry.value;
    final out = const CourseMerger().unify(before);
    print('== ${entry.key}：${before.length} 条 → ${out.length} 条 ==');
    for (final o in out) {
      print('  ${o.weekday} ${o.spanLabel} ${o.title}${o.location.isEmpty ? '' : ' @${o.location}'}');
    }
    print('');
  }
}
