import 'guide_anchors.dart';

/// 引导步骤要展示的页面：今天 / 课表 / 待办（对应壳层 Tab；设置/试衣间入口
/// 在底栏，由最后一步在「今天」页高亮底栏讲清）。
enum GuideStepPage { home, timetable, todo }

/// 首启「快速上手」的一步：卡片标题/正文 + 要高亮的目标锚点 id。
class GuideStep {
  const GuideStep({
    required this.id,
    required this.title,
    required this.body,
    required this.anchors,
    required this.page,
    this.scrollAnchor,
  });

  /// 稳定标识（首页据此决定滚到顶部 / 滚到待办区）。
  final String id;

  /// 卡片标题（测试按标题文案定位步骤）。
  final String title;

  /// 卡片正文：用户语言、短句、不出现开发术语。
  final String body;

  /// 本步高亮的目标锚点（见 [GuideAnchorIds]）；多个锚点 = 多个高亮洞。
  final List<String> anchors;

  /// 本步显示在哪个页面之上。
  final GuideStepPage page;

  /// 页面步骤的滚动参考锚点；null = 不滚动。
  final String? scrollAnchor;
}

/// 当前版本的 5 步引导（约 5 步，用户随时可跳过/上一步/下一步）。
///
/// R28 2B 文案同步：课表是独立 Tab（右上角「导入课表」+ ⋯ 清空）；专注钟在
/// 待办顶部小条；换装/锁定在试衣间概览（点「换装」进三栏编辑）；设置里不再
/// 有课表入口。
///
/// 以后新增功能需要提示时：把 [kCurrentGuideVersion] +1，并在这里追加步骤；
/// 老用户只会在新版本上再次看到「未看过」的提示（`guide_version` 比较）。
const List<GuideStep> kGuideSteps = <GuideStep>[
  GuideStep(
    id: 'home',
    title: '今天：天气和今天穿什么',
    body: '最上面是此刻天气，下面「今天穿什么」已经按天气和衣柜替你搭好一套；'
        '往下是今天和明天的课与待办。',
    anchors: [GuideAnchorIds.homeWeather],
    page: GuideStepPage.home,
    scrollAnchor: GuideAnchorIds.homeWeather,
  ),
  GuideStep(
    id: 'outfit',
    title: '今天穿什么：反馈冷热、进入试衣间',
    body: '觉得有点冷、正好或有点热，点一下反馈，之后会按你的体感校准推荐；'
        '想换衣服就点「进入试衣间」，在试衣间概览里换装、锁定这套或换个方案。',
    anchors: [GuideAnchorIds.homeOutfit],
    page: GuideStepPage.home,
    scrollAnchor: GuideAnchorIds.homeOutfit,
  ),
  GuideStep(
    id: 'timetable',
    title: '课表：独立 Tab，截图或文件导入',
    body: '课表是底栏的第三个 Tab：右上角「导入课表」可以截一张课表图，或导入 '
        'PDF / Excel / CSV / ICS；导入后先逐条校对再保存。右上角「⋯」里可以清空课表。',
    anchors: [GuideAnchorIds.timetableImport, GuideAnchorIds.timetableBody],
    page: GuideStepPage.timetable,
  ),
  GuideStep(
    id: 'todo',
    title: '待办和专注：随手记、专注钟',
    body: '待办在底栏第四个 Tab：顶部绿色小条点「开始」就能开一段专注钟，到点提醒你休息；'
        '下面直接勾选完成或点右上角「＋」新建待办。',
    anchors: [GuideAnchorIds.todoFocusStrip, GuideAnchorIds.todoProgress],
    page: GuideStepPage.todo,
  ),
  GuideStep(
    id: 'tabs',
    title: '底栏：试衣间、课表、待办、设置',
    body: '底栏随时切换五个页面：试衣间里点「换装」进三栏编辑，可拖穿脱、换方案与保存；'
        '设置里能切换当前城市、开启每日提醒、重看这份引导或打开使用帮助中心。',
    anchors: [GuideAnchorIds.shellBottomNav],
    page: GuideStepPage.home,
    scrollAnchor: GuideAnchorIds.homeWeather,
  ),
];

/// 进度文案：`第 1 / 5 步`。
String guideProgressLabel(int index) =>
    '第 ${index + 1} / ${kGuideSteps.length} 步';
