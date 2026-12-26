import 'guide_anchors.dart';

/// 引导步骤要展示的页面：首页或课表页（其余内容都在首页卡片/入口里讲）。
enum GuideStepPage { home, timetable }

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

  /// 首页步骤的滚动参考锚点；null = 不滚动。
  final String? scrollAnchor;
}

/// 当前版本的 5 步引导（约 5 步，用户随时可跳过/上一步/下一步）。
///
/// 以后新增功能需要提示时：把 [kCurrentGuideVersion] +1，并在这里追加步骤；
/// 老用户只会在新版本上再次看到「未看过」的提示（`guide_version` 比较）。
const List<GuideStep> kGuideSteps = <GuideStep>[
  GuideStep(
    id: 'home',
    title: '首页：天气和今天穿什么',
    body: '最上面是此刻天气，下面「今天穿什么」已经按天气和衣柜替你搭好一套；往下还有待办和专注。',
    anchors: [GuideAnchorIds.homeWeather],
    page: GuideStepPage.home,
    scrollAnchor: GuideAnchorIds.homeWeather,
  ),
  GuideStep(
    id: 'outfit',
    title: '穿搭卡：换一套、锁定、换装、拖进脏衣篓',
    body: '点「换一套」看别的搭配，点「锁定」把这套定下来；长按身上任一部位可单独换装。'
        '把不穿的衣服拖进脏衣篓，锁定后拖进去只会标「待洗」。',
    anchors: [GuideAnchorIds.homeOutfit],
    page: GuideStepPage.home,
    scrollAnchor: GuideAnchorIds.homeOutfit,
  ),
  GuideStep(
    id: 'timetable',
    title: '课表：截图或 PDF 导入，自动判断体育课',
    body: '在右上角点导入：截一张课表图，或导入 PDF / Excel / CSV / ICS；导入后先逐条校对，'
        '首页会自动判断今天有没有体育课、在哪上。',
    anchors: [GuideAnchorIds.timetableImport, GuideAnchorIds.timetableBody],
    page: GuideStepPage.timetable,
  ),
  GuideStep(
    id: 'todo',
    title: '待办和专注：随手记、专注钟',
    body: '待办卡里直接输入就能快速添加，点「查看全部」可设起止日期和优先级；'
        '专注卡点「开始专注」启动专注钟，到点提醒你休息。',
    anchors: [GuideAnchorIds.homeTodo, GuideAnchorIds.homeFocus],
    page: GuideStepPage.home,
    scrollAnchor: GuideAnchorIds.homeTodo,
  ),
  GuideStep(
    id: 'wardrobe-settings',
    title: '衣柜、脏衣篓和设置',
    body: '右上角「衣柜」管理衣物和鞋，脏衣篓收着要洗的衣服；「设置」里可以重新定位城市、'
        '开启每日提醒。想重看这份引导，点左上角的问号。',
    anchors: [GuideAnchorIds.homeAppBarWardrobe, GuideAnchorIds.homeAppBarSettings],
    page: GuideStepPage.home,
    scrollAnchor: GuideAnchorIds.homeWeather,
  ),
];

/// 进度文案：`第 1 / 5 步`。
String guideProgressLabel(int index) =>
    '第 ${index + 1} / ${kGuideSteps.length} 步';
