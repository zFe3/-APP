/// 校对页的「静默错误」提示：只标两类可疑项，避免用户没意识到要改。
///
/// 判定尽量保守，只覆盖有把握的形态：
/// - 疑似并块：起止节跨度 ≥ 5 节（4 节连上的大课如 8:00–11:40 不标）；
/// - 疑似被截：课名以「…」结尾（截图里被省略号截断），或课名 ≤ 2 字却跨 ≥ 3 节。
///
/// 返回要显示在卡片上的提示文案，空列表表示没发现可疑信号。
List<String> reviewHints({
  required String title,
  required int from,
  required int to,
}) {
  final span = to - from + 1;
  final out = <String>[];
  if (span >= 5) {
    out.add('这条跨了 $span 节，可能把两门课并在一起了，请核对起止节');
  }
  final t = title.trim();
  final truncated = t.endsWith('…') || t.endsWith('...');
  final tooShort = t.runes.length <= 2;
  if (truncated) {
    out.add('课名以「…」结尾，可能被图里的宽度截断了，请对照原图补全');
  } else if (tooShort && span >= 3) {
    out.add('课名只有 ${t.runes.length} 个字却跨了 $span 节，可能没读全，请核对课名和节次');
  }
  return out;
}
