import 'outfit_service.dart';
import 'reminder_time.dart';

/// 通知里的一节课（只保留展示需要的字段）。
class DailyCourse {
  const DailyCourse({
    required this.startMin,
    required this.title,
    this.period,
    this.location,
  });

  /// 从 0 点算的分钟数。
  final int startMin;

  /// 第几节；认不出时只显示「第 1 节」这种序号。
  final int? period;

  final String title;
  final String? location;
}

/// 通知里展示的天气摘要：与首页天气卡使用同一份合并结果和同一套聚合。
class BriefWeather {
  const BriefWeather({
    required this.feelsC,
    required this.windScale,
    this.stale = false,
    this.age,
  });

  /// 首页天气卡展示的体感温度（`MergedWeather.feelsUsed`）。
  final double feelsC;

  /// 白天窗口内的最大风级（`WeatherDigest.windScale`），与穿搭卡一致。
  final int windScale;

  /// 是否为旧缓存（取数失败降级，或跨天沿用）。
  final bool stale;

  /// 缓存年龄；用于「旧数据，2 小时前」的时效标注。
  final Duration? age;
}

/// 一条通知的最终文案。**在排程时写死**，之后预取只负责重排更新。
class DailyBrief {
  const DailyBrief({
    required this.title,
    required this.body,
    required this.hasClasses,
  });

  final String title;
  final String body;
  final bool hasClasses;
}

/// 每日总览里的待办摘要：当天到期 + 逾期未完成（与首页「今天」卡同一口径）。
class DailyTodoBrief {
  const DailyTodoBrief({required this.count, required this.overdue});

  /// 今天到期 + 逾期未完成的总数。
  final int count;

  /// 其中已逾期的数量。
  final int overdue;

  /// 通知正文里的一行；没有待办返回 null（不占行）。
  String? get line {
    if (count <= 0) return null;
    final late = overdue < 0 ? 0 : (overdue > count ? count : overdue);
    return late > 0 ? '待办 $count 件（$late 件逾期）' : '待办 $count 件';
  }
}

/// 把 `Duration` 写成「2 小时前 / 35 分钟前 / 2 天前」。
String formatAgeAgo(Duration age) {
  if (age.inMinutes < 1) return '刚刚';
  if (age.inMinutes < 60) return '${age.inMinutes} 分钟前';
  if (age.inHours < 24) return '${age.inHours} 小时前';
  return '${age.inDays} 天前';
}

/// 体感温度取整：-0.4℃ 显示 0℃，不要出现「-0℃」。
String formatFeelsC(double feelsC) {
  final rounded = feelsC.round();
  return rounded == 0 ? '0' : '$rounded';
}

/// 上身主方案（外→内）：外层 / 防风壳 / 中层 / 内搭。
///
/// 与首页穿搭卡同一套推荐结果；通知里只说最关键的几件，下装与鞋留到 App 里看。
/// 例子：外层「羽绒」+ 内搭「毛衣」→ `羽绒 + 毛衣`。
List<String> mainOutfitGarments(OutfitRecommendation rec) {
  final s = rec.solution;
  return [
    if (s.outer != null) s.outer!.name,
    if (s.shell != null) s.shell!.name,
    if (s.mid != null) s.mid!.name,
    s.base.name,
  ];
}

/// 生成「今天总览」通知文案。
///
/// - 有课：`今天 3 节课 · 第 1 节 08:00 综2-B401`
/// - 有课表但今天没课：`今天没课`
/// - 没有课表：`今日总览`
/// - 天气：`体感 -2℃ · 风 4 级`；旧缓存追加 `（旧数据，2 小时前）`
/// - 穿搭：`主方案：羽绒 + 毛衣`
/// - 待办：[todos] 的 `待办 2 件（1 件逾期）`，没有待办时整行不出现
/// - 天气和穿搭都没有：最小内容 `打开看看今天的安排`
///
/// [hasSchedule] 表示库里有没有课表数据：有课表但今天为空才说「今天没课」，
/// 从没导入过课表时说「今日总览」，避免把「没导课表」误报成「今天没课」。
DailyBrief buildDailyBrief({
  required List<DailyCourse> classes,
  required bool hasSchedule,
  BriefWeather? weather,
  List<String>? outfitMain,
  DailyTodoBrief? todos,
}) {
  final sorted = [...classes]..sort((a, b) => a.startMin.compareTo(b.startMin));
  final hasClasses = sorted.isNotEmpty;

  final title = switch ((hasClasses, hasSchedule)) {
    (true, _) => _classLine(sorted),
    (false, true) => '今天没课',
    (false, false) => '今日总览',
  };

  final lines = <String>[];
  if (weather != null) {
    final aged = weather.stale
        ? (weather.age == null
            ? '（旧数据）'
            : '（旧数据，${formatAgeAgo(weather.age!)}）')
        : '';
    lines.add(
      '体感 ${formatFeelsC(weather.feelsC)}℃ · 风 ${weather.windScale} 级$aged',
    );
  }
  if (outfitMain != null && outfitMain.isNotEmpty) {
    lines.add('主方案：${outfitMain.join(' + ')}');
  }
  final todoLine = todos?.line;
  if (todoLine != null) {
    lines.add(todoLine);
  }
  final body = lines.isEmpty ? '打开看看今天的安排' : lines.join('\n');

  return DailyBrief(title: title, body: body, hasClasses: hasClasses);
}

String _classLine(List<DailyCourse> classes) {
  final first = classes.first;
  final period = first.period ?? 1;
  final room = first.location?.trim() ?? '';
  final where = room.isEmpty ? '' : ' $room';
  return '今天 ${classes.length} 节课 · 第 $period 节 '
      '${formatClock(first.startMin ~/ 60, first.startMin % 60)}$where';
}
