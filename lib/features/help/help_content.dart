import 'package:material_ui/material_ui.dart';
import '../../app/icons/phosphor_icons.dart';

/// 帮助覆盖的页面（与 `AppHelpButton` 所在页一一对应）。
enum HelpPage { home, timetable, todo, focus, wardrobe, laundry, settings }

/// 页面在帮助里的名字：弹层标题为 `'${helpPageTitle(page)}怎么用'`。
String helpPageTitle(HelpPage page) => switch (page) {
  HelpPage.home => '首页',
  HelpPage.timetable => '课表',
  HelpPage.todo => '待办',
  HelpPage.focus => '专注',
  HelpPage.wardrobe => '衣柜',
  HelpPage.laundry => '脏衣篓',
  HelpPage.settings => '设置',
};

/// 一条帮助：图标 + 小标题 + 正文（用户语言、短句、动词开头、纯离线静态文案）。
class HelpEntry {
  const HelpEntry({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;
}

/// 帮助中心的一类主题：标题 + 图标 + 若干条帮助。
class HelpCenterTopic {
  const HelpCenterTopic({
    required this.title,
    required this.icon,
    required this.entries,
  });

  final String title;
  final IconData icon;
  final List<HelpEntry> entries;
}

/// 各页「?」弹层的条目（唯一数据源；帮助中心前 7 类直接复用这里的条目）。
final Map<HelpPage, List<HelpEntry>> pageHelpEntries = {
  HelpPage.home: const [
    HelpEntry(
      icon: PhosphorRegular.sun,
      title: '看天气',
      body: '最上面是此刻天气和今天温度；点右上角的刷新图标，就会重新取一次天气。',
    ),
    HelpEntry(
      icon: PhosphorRegular.tShirt,
      title: '今天穿什么',
      body: '穿搭卡已按天气和衣柜搭好一套；点「换一套」看别的搭配，点「锁定」把这一套定下来。',
    ),
    HelpEntry(
      icon: PhosphorRegular.handTap,
      title: '长按换装和拖进脏衣篓',
      body: '长按身上任一部位可单独换一件；把不穿的衣服拖进脏衣篓，锁定后拖进去只标「待洗」。',
    ),
    HelpEntry(
      icon: PhosphorRegular.listChecks,
      title: '随手记待办',
      body: '在待办卡里直接输入就能添加；点「查看全部」去待办页，能设起止日期和优先级。',
    ),
    HelpEntry(
      icon: PhosphorRegular.timer,
      title: '开一段专注',
      body: '在专注卡点「开始专注」启动专注钟，到点会提醒你休息；退出专注页会结束当前专注。',
    ),
    HelpEntry(
      icon: PhosphorRegular.dotsThree,
      title: '左上角问号与右上角入口',
      body: '左上角的问号就是这份说明；右上角从左到右是衣柜、刷新天气、待办和设置。',
    ),
  ],
  HelpPage.timetable: const [
    HelpEntry(
      icon: PhosphorRegular.uploadSimple,
      title: '导入课表',
      body: '点右上角导入：可以选「从截图导入（OCR）」或「从文件导入」，后者支持 PDF / Excel / CSV / ICS。',
    ),
    HelpEntry(
      icon: PhosphorRegular.checks,
      title: '先校对再保存',
      body: '识别不会全对：导入后逐条核对课程名、时间、地点和周次，确认没问题再点保存；截图导入保存前会问「暂按每周都上」还是「只排到某一周」。',
    ),
    HelpEntry(
      icon: PhosphorRegular.graduationCap,
      title: '体育课自动判断',
      body: '课表里排了体育课，首页会自动判断今天有没有体育课，并据此调整穿衣建议。',
    ),
    HelpEntry(
      icon: PhosphorRegular.calendarDots,
      title: '学期和周次',
      body: '周次栏可左右切周；点「学期设置」填开学日期和总周数，周次和单双周才算得准。周视图里改或删旧课默认只改当前周，显式选「全部」才整门改。',
    ),
    HelpEntry(
      icon: PhosphorRegular.pencilSimple,
      title: '手动加一门课',
      body: '空课表时点「或者手动加一门课」；已有课表时，点格子里的空白处也能添一门。',
    ),
    HelpEntry(
      icon: PhosphorRegular.calendarDots,
      title: '空课表也能开始',
      body: '还没有课表时，页面上有截图导入、文件导入、手动加课三个入口，任选一个就能开始。',
    ),
  ],
  HelpPage.todo: const [
    HelpEntry(
      icon: PhosphorRegular.plusCircle,
      title: '添加待办',
      body: '点右下角「添加待办」，填标题就能记下；还能加备注、选开始与截止日期。',
    ),
    HelpEntry(
      icon: PhosphorRegular.calendarDot,
      title: '起止日期与优先级',
      body: '在待办里选「今日」「下节课前」「自定义起止」或「无截止」，再选优先级。',
    ),
    HelpEntry(
      icon: PhosphorRegular.checkSquare,
      title: '勾选完成',
      body: '点左边的小方框就完成，条目会挪到「已完成」分组；再点一次可以恢复。',
    ),
    HelpEntry(
      icon: PhosphorRegular.house,
      title: '首页快速添加',
      body: '在首页待办卡里直接输入就能快速添加；点卡片上的「查看全部」进入本页。',
    ),
    HelpEntry(
      icon: PhosphorRegular.listBullets,
      title: '按时间分组',
      body: '待办按「逾期 / 今天 / 明天 / 以后 / 无日期 / 已完成」分组，一眼看清先做哪件。',
    ),
    HelpEntry(
      icon: PhosphorRegular.pencilSimple,
      title: '改一改或删掉',
      body: '点一条待办可改标题、日期和优先级；编辑页底部还有「删除待办」。',
    ),
  ],
  HelpPage.focus: const [
    HelpEntry(
      icon: PhosphorRegular.playCircle,
      title: '开始专注',
      body: '点「开始专注」启动专注钟，默认 25 分钟；中途可暂停、继续或重置。',
    ),
    HelpEntry(
      icon: PhosphorRegular.slidersHorizontal,
      title: '调专注和休息时长',
      body: '在「时长设置」点 15 / 25 / 45 分钟，或点「自定义时长」填专注 1–120、休息 1–60 分钟。',
    ),
    HelpEntry(
      icon: PhosphorRegular.bellRinging,
      title: '到点提醒',
      body: '专注结束会提醒你休息；想收到提醒，请允许通知权限，并关掉「专注计时」渠道的静音。',
    ),
    HelpEntry(
      icon: PhosphorRegular.signOut,
      title: '离开本页会结束专注',
      body: '退出本页会结束当前专注并记为未完成；想提前停下就点「重置」。',
    ),
    HelpEntry(
      icon: PhosphorRegular.fire,
      title: '今日专注统计',
      body: '页面上会显示今天专注了几次、共多少分钟；「完成」后可以再开下一段。',
    ),
  ],
  HelpPage.wardrobe: const [
    HelpEntry(
      icon: PhosphorRegular.plusCircle,
      title: '添加衣服和鞋',
      body: '点右下角「添加」，选「自己录入一件衣物」或「自己录入一双鞋」，填名称、类别和厚度。',
    ),
    HelpEntry(
      icon: PhosphorRegular.listPlus,
      title: '从常用清单挑',
      body: '点右下角「添加」→「从常用清单添加」，勾选你实际有的，一次加进来。',
    ),
    HelpEntry(
      icon: PhosphorRegular.pencilSimple,
      title: '改一改或移除',
      body: '点一件衣服就能编辑；点右侧「更多」→「移除」，它就不再参与搭配。',
    ),
    HelpEntry(
      icon: PhosphorRegular.basket,
      title: '放进脏衣篓',
      body: '点衣服或鞋右侧的「更多」→「放进脏衣篓」，它就从可穿衣柜移走并标为「待洗」。',
    ),
    HelpEntry(
      icon: PhosphorRegular.washingMachine,
      title: '洗好晾好再穿',
      body: '脏衣篓里点「洗衣服」或「已洗完」开始晾晒；晾够天数会自动回到可穿衣柜。',
    ),
  ],
  HelpPage.laundry: const [
    HelpEntry(
      icon: PhosphorRegular.washingMachine,
      title: '两段状态',
      body: '「清洗中（待洗）」是要洗的，「晾晒中」是洗完在晾的；每件都会显示还剩几天。',
    ),
    HelpEntry(
      icon: PhosphorRegular.washingMachine,
      title: '一键洗衣服',
      body: '点「洗衣服」把待洗的全部标为已洗完，按默认 2 天晾晒；也可以单件点「已洗完」。',
    ),
    HelpEntry(
      icon: PhosphorRegular.wind,
      title: '晾晒天数',
      body: '点「晾 N 天」可改每件的晾干天数（1–7 天）；到期自动回到可穿衣柜。',
    ),
    HelpEntry(
      icon: PhosphorRegular.basket,
      title: '怎么把衣服放进来',
      body: '在首页长按今天穿的衣服拖进脏衣篓，或在衣柜的「更多」里点「放进脏衣篓」。',
    ),
  ],
  HelpPage.settings: const [
    HelpEntry(
      icon: PhosphorRegular.mapPin,
      title: '城市与定位',
      body: '点「使用当前位置」自动定位，或点「搜索城市」只输入城市名；切城市后天气和推荐会重算。',
    ),
    HelpEntry(
      icon: PhosphorRegular.bellRinging,
      title: '每日提醒与权限',
      body: '打开「每日提醒」并选好时间；按提示开通知权限、精确闹钟，再把本应用加入电池优化白名单并允许自启动。',
    ),
    HelpEntry(
      icon: PhosphorRegular.calendarDots,
      title: '课表与学期设置',
      body: '点「我的课表」去导入课表，点「学期设置」改开学日期和总周数；改完周次会跟着变。',
    ),
    HelpEntry(
      icon: PhosphorRegular.key,
      title: '和风 Key 可选',
      body: '不填和风 Key 也能查天气；填上会多一份数据源校验，更稳。想填就在「和风天气（可选）」里填。',
    ),
    HelpEntry(
      icon: PhosphorRegular.lightbulb,
      title: '使用贴士与帮助',
      body: '底部的「使用贴士」有常见用法；「帮助」里可以重看新手引导，或打开使用帮助。',
    ),
  ],
};

/// 帮助中心的 8 类主题：前 7 类复用各页条目，最后一类为常见问题。
///
/// 下面的下标对应 `pageHelpEntries[页]` 的条目顺序；调整某页条目顺序时，
/// 记得同步这里的下标。
final List<HelpCenterTopic> _helpCenterTopics = [
  HelpCenterTopic(
    title: '天气与穿搭',
    icon: PhosphorRegular.sun,
    entries: [
      pageHelpEntries[HelpPage.home]![0],
      pageHelpEntries[HelpPage.home]![1],
      pageHelpEntries[HelpPage.home]![2],
    ],
  ),
  HelpCenterTopic(
    title: '衣柜',
    icon: PhosphorRegular.coatHanger,
    entries: [
      pageHelpEntries[HelpPage.wardrobe]![0],
      pageHelpEntries[HelpPage.wardrobe]![1],
      pageHelpEntries[HelpPage.wardrobe]![2],
      pageHelpEntries[HelpPage.wardrobe]![3],
    ],
  ),
  HelpCenterTopic(
    title: '洗衣·脏衣篓',
    icon: PhosphorRegular.washingMachine,
    entries: [
      pageHelpEntries[HelpPage.laundry]![0],
      pageHelpEntries[HelpPage.laundry]![1],
      pageHelpEntries[HelpPage.laundry]![2],
      pageHelpEntries[HelpPage.laundry]![3],
    ],
  ),
  HelpCenterTopic(
    title: '课表',
    icon: PhosphorRegular.calendarDots,
    entries: [
      pageHelpEntries[HelpPage.timetable]![0],
      pageHelpEntries[HelpPage.timetable]![1],
      pageHelpEntries[HelpPage.timetable]![2],
      pageHelpEntries[HelpPage.timetable]![3],
    ],
  ),
  HelpCenterTopic(
    title: '待办',
    icon: PhosphorRegular.listChecks,
    entries: [
      pageHelpEntries[HelpPage.todo]![0],
      pageHelpEntries[HelpPage.todo]![1],
      pageHelpEntries[HelpPage.todo]![2],
      pageHelpEntries[HelpPage.todo]![3],
    ],
  ),
  HelpCenterTopic(
    title: '专注',
    icon: PhosphorRegular.timer,
    entries: [
      pageHelpEntries[HelpPage.focus]![0],
      pageHelpEntries[HelpPage.focus]![1],
      pageHelpEntries[HelpPage.focus]![2],
      pageHelpEntries[HelpPage.focus]![3],
    ],
  ),
  HelpCenterTopic(
    title: '提醒',
    icon: PhosphorRegular.bellRinging,
    entries: [
      pageHelpEntries[HelpPage.settings]![1],
      pageHelpEntries[HelpPage.focus]![2],
      const HelpEntry(
        icon: PhosphorRegular.clock,
        title: '提醒没响或来晚了',
        body: '先确认通知权限和「专注计时」渠道没被静音；再到系统里允许精确闹钟、电池优化白名单和自启动。',
      ),
    ],
  ),
  const HelpCenterTopic(
    title: '常见问题',
    icon: PhosphorRegular.question,
    entries: [
      HelpEntry(
        icon: PhosphorRegular.arrowsClockwise,
        title: '为什么推荐变了？',
        body: '推荐会跟着天气、衣柜、体育课和锁定状态变：换了城市、改了衣柜、今天有体育课，或者解锁了，都会重新算。想固定一套就点「锁定」。',
      ),
      HelpEntry(
        icon: PhosphorRegular.calendarDots,
        title: '课表为什么少了几节？',
        body: '多半是周次过滤：单双周、起止周的课只在对应周显示。点「学期设置」核对开学日期和总周数；没排上时间的课在「未排课」里。',
      ),
      HelpEntry(
        icon: PhosphorRegular.lock,
        title: '锁定后拖进脏衣篓为什么只标「待洗」？',
        body: '锁定的是今天定好的整套搭配，不会自动补位；拖进脏衣篓的衣服只标「待洗」留在原位，解锁后才会重新搭配。',
      ),
      HelpEntry(
        icon: PhosphorRegular.bellRinging,
        title: '为什么提醒会晚几分钟？',
        body: '系统省电会推迟提醒。到设置里授权「精确闹钟」，并把本应用加入电池优化白名单、允许自启动，到点会更准。',
      ),
      HelpEntry(
        icon: PhosphorRegular.key,
        title: '不填和风 Key 也能用吗？',
        body: '能。不填和风 Key 也能查天气，只是精度可能略低；填了会多一份数据源校验，更稳。在设置里的「和风天气（可选）」填上就行。',
      ),
    ],
  ),
];

/// 帮助中心数据：8 类主题，顺序固定（前 7 类功能目录 + 常见问题）。
List<HelpCenterTopic> get helpCenterTopics => _helpCenterTopics;
