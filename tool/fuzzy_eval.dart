// 用五张真实截图里 OCR 出来的字符串，量一下词库模糊匹配（方案 A）修得怎么样。
//
// 这些字符串是从真机探针输出里逐字摘的（E:\dev\_samples\probe3.txt），
// 不是编的，所以能直接说明「A 到底救得回几个」。
//
// 跑法：dart run tool\fuzzy_eval.dart
import 'package:student_overview/domain/timetable/course_lexicon.dart';

/// (真机上 OCR 出来的原样, 它其实是什么)
const _cases = <(String, String)>[
  ('马克思主又基孕原里', '马克思主义基本原理'),
  ('马克思主义基孕凉理', '马克思主义基本原理'),
  ('又基孕原里', '马克思主义基本原理'),
  ('义基孕凉理', '马克思主义基本原理'),
  ('体育惧乐部1', '体育俱乐部'),
  ('计算与人工智能基霍A机房', '计算与人工智能基础'),
  ('信息检综索', '信息检索'),
  ('大学物理实验B17大物实验', '大学物理实验'),
  ('大物实验', '大学物理实验'),
  ('高等', '高等数学'),
  ('建筑艺', '建筑艺术'),
  ('色社会主', '习近平新时代中国特色社会主义思想概论'),
  ('周三2习近平新时代中国特', '习近平新时代中国特色社会主义思想概论'),
];

void main() {
  var fixed = 0;
  var wrong = 0;
  var kept = 0;

  for (final (raw, truth) in _cases) {
    final got = CourseLexicon.fuzzy(raw);
    final status = got == null
        ? '不动'
        : (truth != null && got.startsWith(truth) ? '修好' : '改了');
    if (got == null) {
      kept++;
    } else if (got.startsWith(truth)) {
      fixed++;
    } else {
      wrong++;
    }
    print('$status  $raw  →  ${got ?? '（保持原样）'}');
  }

  print('');
  print('共 ${_cases.length} 条真机字符串：修好 $fixed，改了但不对 $wrong，保持原样 $kept');
}
