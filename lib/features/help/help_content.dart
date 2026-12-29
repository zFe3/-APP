import 'package:material_ui/material_ui.dart';

import '../../app/icons/unipage_icons.dart';

/// 帮助覆盖的页面（与 `AppHelpButton` 所在页一一对应）。
///
/// R28 2B：新增 `fitting`（试衣间概览根页的 `?`）；旧 `home` 保留（今天页 `?`）。
enum HelpPage { home, fitting, timetable, todo, focus, wardrobe, laundry, settings }

/// 页面在帮助里的名字：弹层标题为 `'${helpPageTitle(page)}怎么用'`。
String helpPageTitle(HelpPage page) => switch (page) {
  HelpPage.home => '今天',
  HelpPage.fitting => '试衣间',
  HelpPage.timetable => '课表',
  HelpPage.todo => '待办',
  HelpPage.focus => '专注',
  HelpPage.wardrobe => '衣橱',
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
///
/// R28 2B 文案口径：课表是底栏 Tab（右上角「学期设置」「导入课表」+「⋯」清空）；
/// 专注钟在待办顶部小条；换装/锁定在试衣间概览（点「换装」进三栏编辑）；设置
/// 只有 4 组 9 行、不再有课表入口。旧入口描述（设置内找课表、今天页专注卡、
/// 待办在右下角添加等）全部清零。
final Map<HelpPage, List<HelpEntry>> pageHelpEntries = {
  HelpPage.home: const [
    HelpEntry(
      icon: UnipageIcons.sun,
      title: '看天气',
      body: '最上面是此刻天气和今天温度；点右上角的刷新图标，就会重新取一次天气。',
    ),
    HelpEntry(
      icon: UnipageIcons.tshirt,
      title: '今天穿什么',
      body: '穿搭卡按天气和衣橱搭好一套；点「有点冷 / 正好 / 有点热」反馈体感，想换衣服就点「进入试衣间」。',
    ),
    HelpEntry(
      icon: UnipageIcons.handTap,
      title: '进入试衣间换装',
      body: '进入试衣间后，在概览点「换装」进三栏编辑：点已穿件拎起，长按拖到右边衣柜可脱下。',
    ),
    HelpEntry(
      icon: UnipageIcons.calendar,
      title: '今日安排',
      body: '「今天 | 明天」看课程和待办；待办卡里直接输入就能记一条，点「查看全部」去待办页。',
    ),
    HelpEntry(
      icon: UnipageIcons.timer,
      title: '待办和专注',
      body: '待办在底栏第四个 Tab：顶部专注小条点「开始」开专注钟；下面勾选完成或点右上角「＋」新建待办。',
    ),
    HelpEntry(
      icon: UnipageIcons.help,
      title: '左上角问号与底部 Tab',
      body: '左上角问号就是这份说明；右上角是刷新天气；底部五个 Tab：今天/试衣间/课表/待办/设置。',
    ),
  ],
  HelpPage.fitting: const [
    HelpEntry(
      icon: UnipageIcons.hanger,
      title: '试衣间概览',
      body: '试衣间 Tab 是今日穿搭概览：模型、保暖评估、已穿清单两行，还有衣柜门和脏衣篓入口。',
    ),
    HelpEntry(
      icon: UnipageIcons.handTap,
      title: '换装进三栏编辑',
      body: '点「换装」或已穿清单/衣柜门进入全屏三栏：左模型、中已穿、右衣柜，点已穿件拎起、拖到模型或衣柜换穿脱。',
    ),
    HelpEntry(
      icon: UnipageIcons.lock,
      title: '锁定后只读',
      body: '点「锁定这套」固定今天的搭配：换装、换方案、保存和拖拽都会停用；解锁后恢复编辑。',
    ),
    HelpEntry(
      icon: UnipageIcons.swap,
      title: '保存、换个方案与衣橱',
      body: '「保存手动搭配」保存当前这套；「换个方案」按天气和衣橱重新推荐；顶栏「衣橱」去增减衣物。',
    ),
    HelpEntry(
      icon: UnipageIcons.laundryBasket,
      title: '脏衣篓',
      body: '点「脏衣篓」看清洗和晾晒；在试衣间把不穿的衣服拖进脏衣篓，锁定后只标「待洗」不补位。',
    ),
  ],
  HelpPage.timetable: const [
    HelpEntry(
      icon: UnipageIcons.calendar,
      title: '课表是底栏 Tab',
      body: '底栏第三个 Tab 就是课表；右上角放「导入课表」和「学期设置」，点「⋯」可以清空课表。',
    ),
    HelpEntry(
      icon: UnipageIcons.upload,
      title: '导入课表',
      body: '点右上角「导入课表」：可以选「从截图导入（OCR）」或「从文件导入」，后者支持 PDF / Excel / CSV / ICS。',
    ),
    HelpEntry(
      icon: UnipageIcons.checks,
      title: '先校对再保存',
      body: '识别不会全对：导入后逐条核对课程名、时间、地点和周次，确认没问题再点保存；截图导入保存前会问「暂按每周都上」还是「只排到某一周」。',
    ),
    HelpEntry(
      icon: UnipageIcons.graduationCap,
      title: '学期和周次',
      body: '周次栏可左右切周；点右上角「学期设置」填开学日期和总周数，周次和单双周才算得准。改或删旧课默认只改当前周，选「全部」才整门改。',
    ),
    HelpEntry(
      icon: UnipageIcons.activity,
      title: '体育课自动判断',
      body: '课表里排了体育课，今天页会自动判断今天有没有体育课，并据此调整穿衣建议。',
    ),
    HelpEntry(
      icon: UnipageIcons.calendarPlus,
      title: '空课表也能开始',
      body: '还没有课表时，页面上有截图导入、文件导入、手动加课三个入口，任选一个就能开始。',
    ),
  ],
  HelpPage.todo: const [
    HelpEntry(
      icon: UnipageIcons.plus,
      title: '添加待办',
      body: '点右上角「＋」添加待办，填标题就能记下；还能加备注、选起止日期（今日/下节课前/自定义）和优先级。',
    ),
    HelpEntry(
      icon: UnipageIcons.home,
      title: '在「今天」页快速添加',
      body: '在「今天」页的今日安排里直接输入就能快速添加；点「查看全部」进入待办页。',
    ),
    HelpEntry(
      icon: UnipageIcons.timer,
      title: '专注在顶部小条',
      body: '待办页顶部有专注小条：点「开始」启动专注钟，返回待办会刷新今天的专注统计。',
    ),
    HelpEntry(
      icon: UnipageIcons.tasks,
      title: '按时间分组',
      body: '待办分成「今天」「接下来」「已完成」三组：逾期和今天到期的都在「今天」，先做哪件一眼看清。',
    ),
    HelpEntry(
      icon: UnipageIcons.checkSquare,
      title: '勾选完成',
      body: '点左边的小方框就完成，条目会挪到「已完成」分组；再点一次可以恢复。',
    ),
    HelpEntry(
      icon: UnipageIcons.edit,
      title: '改一改或删掉',
      body: '点一条待办可改标题、日期和优先级；编辑页底部还有「删除待办」。',
    ),
  ],
  HelpPage.focus: const [
    HelpEntry(
      icon: UnipageIcons.play,
      title: '开始专注',
      body: '在待办页顶部小条点「开始」进入专注页，默认 25 分钟；中途可暂停、继续或重置。',
    ),
    HelpEntry(
      icon: UnipageIcons.sliders,
      title: '调专注和休息时长',
      body: '在「时长设置」点 15 / 25 / 45 分钟，或点「自定义时长」填专注 1–120、休息 1–60 分钟。',
    ),
    HelpEntry(
      icon: UnipageIcons.bell,
      title: '到点提醒',
      body: '专注结束会提醒你休息；想收到提醒，请允许通知权限，并关掉「专注计时」渠道的静音。',
    ),
    HelpEntry(
      icon: UnipageIcons.logout,
      title: '离开本页会结束专注',
      body: '退出本页会结束当前专注并记为未完成；想提前停下就点「重置」。',
    ),
    HelpEntry(
      icon: UnipageIcons.flame,
      title: '今日专注统计',
      body: '页面上会显示今天专注了几次、共多少分钟；「完成」后可以再开下一段。',
    ),
  ],
  HelpPage.wardrobe: const [
    HelpEntry(
      icon: UnipageIcons.shirt,
      title: '添加衣服和鞋',
      body: '点右下角「添加」，选「自己录入一件衣物」或「自己录入一双鞋」，填名称、类别和厚度。',
    ),
    HelpEntry(
      icon: UnipageIcons.tasks,
      title: '从常用清单挑',
      body: '点右下角「添加」→「从常用清单添加」，勾选你实际有的，一次加进来。',
    ),
    HelpEntry(
      icon: UnipageIcons.edit,
      title: '改一改或移除',
      body: '点一件衣服就能编辑；点右侧「更多」→「移除」，它就不再参与搭配。',
    ),
    HelpEntry(
      icon: UnipageIcons.laundryBasket,
      title: '放进脏衣篓',
      body: '点衣服或鞋右侧的「更多」→「放进脏衣篓」，它就从可穿衣橱移走并标为「待洗」。',
    ),
    HelpEntry(
      icon: UnipageIcons.washingMachine,
      title: '洗好晾好再穿',
      body: '脏衣篓里点「洗衣服」或「已洗完」开始晾晒；晾够天数会自动回到可穿衣橱。',
    ),
  ],
  HelpPage.laundry: const [
    HelpEntry(
      icon: UnipageIcons.washingMachine,
      title: '两段状态',
      body: '「清洗中（待洗）」是要洗的，「晾晒中」是洗完在晾的；每件都会显示还剩几天。',
    ),
    HelpEntry(
      icon: UnipageIcons.washingMachine,
      title: '一键洗衣服',
      body: '点「洗衣服」把待洗的全部标为已洗完，按默认 2 天晾晒；也可以单件点「已洗完」。',
    ),
    HelpEntry(
      icon: UnipageIcons.wind,
      title: '晾晒天数',
      body: '点「晾 N 天」可改每件的晾干天数（1–7 天）；到期自动回到可穿衣橱。',
    ),
    HelpEntry(
      icon: UnipageIcons.laundryBasket,
      title: '怎么把衣服放进来',
      body: '在试衣间概览点已穿清单/衣柜门进三栏，把不穿的衣服拖进脏衣篓；或在衣橱的「更多」里点「放进脏衣篓」。',
    ),
  ],
  HelpPage.settings: const [
    HelpEntry(
      icon: UnipageIcons.mapPin,
      title: '城市与定位',
      body: '「当前城市」可搜索切换，「使用当前位置」按定位更新；切城市后天气和推荐会重算。',
    ),
    HelpEntry(
      icon: UnipageIcons.bell,
      title: '每日晨报提醒与权限',
      body: '打开「每日晨报提醒」并选好时间；点「提醒权限」按提示开通知权限、精确闹钟、电池优化白名单和自启动。',
    ),
    HelpEntry(
      icon: UnipageIcons.lock,
      title: '锁定换装与天气源',
      body: '「锁定换装提醒」暂未开放；「天气源」看当前来源；「和风天气 Key」可选，不填也能用 Open-Meteo。',
    ),
    HelpEntry(
      icon: UnipageIcons.lightbulb,
      title: '使用贴士 · 帮助',
      body: '「重看新手引导」重看一遍上手步骤；「使用帮助中心」按功能查说明和常见问题。',
    ),
    HelpEntry(
      icon: UnipageIcons.info,
      title: '关于 Unipage',
      body: '「关于 Unipage」可看应用信息、隐私说明和开源致谢；数据只保存在本机，不上传。',
    ),
  ],
};

/// 帮助中心的 8 类主题：前 7 类复用各页条目，最后一类为常见问题。
///
/// 下面的下标对应 `pageHelpEntries[页]` 的条目顺序；调整某页条目顺序时，
/// 记得同步这里的下标。`fitting` 条目并入「天气与穿搭」「衣橱」两类。
final List<HelpCenterTopic> _helpCenterTopics = [
  HelpCenterTopic(
    title: '天气与穿搭',
    icon: UnipageIcons.sun,
    entries: [
      pageHelpEntries[HelpPage.home]![0],
      pageHelpEntries[HelpPage.home]![1],
      pageHelpEntries[HelpPage.fitting]![0],
      pageHelpEntries[HelpPage.fitting]![1],
    ],
  ),
  HelpCenterTopic(
    title: '衣橱',
    icon: UnipageIcons.wardrobe,
    entries: [
      pageHelpEntries[HelpPage.wardrobe]![0],
      pageHelpEntries[HelpPage.wardrobe]![1],
      pageHelpEntries[HelpPage.wardrobe]![2],
      pageHelpEntries[HelpPage.fitting]![2],
    ],
  ),
  HelpCenterTopic(
    title: '洗衣·脏衣篓',
    icon: UnipageIcons.washingMachine,
    entries: [
      pageHelpEntries[HelpPage.laundry]![0],
      pageHelpEntries[HelpPage.laundry]![1],
      pageHelpEntries[HelpPage.laundry]![2],
      pageHelpEntries[HelpPage.laundry]![3],
    ],
  ),
  HelpCenterTopic(
    title: '课表',
    icon: UnipageIcons.calendar,
    entries: [
      pageHelpEntries[HelpPage.timetable]![0],
      pageHelpEntries[HelpPage.timetable]![1],
      pageHelpEntries[HelpPage.timetable]![2],
      pageHelpEntries[HelpPage.timetable]![3],
    ],
  ),
  HelpCenterTopic(
    title: '待办',
    icon: UnipageIcons.tasks,
    entries: [
      pageHelpEntries[HelpPage.todo]![0],
      pageHelpEntries[HelpPage.todo]![1],
      pageHelpEntries[HelpPage.todo]![2],
      pageHelpEntries[HelpPage.todo]![3],
    ],
  ),
  HelpCenterTopic(
    title: '专注',
    icon: UnipageIcons.timer,
    entries: [
      pageHelpEntries[HelpPage.focus]![0],
      pageHelpEntries[HelpPage.focus]![1],
      pageHelpEntries[HelpPage.focus]![2],
      pageHelpEntries[HelpPage.focus]![3],
    ],
  ),
  HelpCenterTopic(
    title: '提醒',
    icon: UnipageIcons.bell,
    entries: [
      pageHelpEntries[HelpPage.settings]![1],
      pageHelpEntries[HelpPage.focus]![2],
      const HelpEntry(
        icon: UnipageIcons.clock,
        title: '提醒没响或来晚了',
        body: '先确认通知权限和「专注计时」渠道没被静音；再到系统里允许精确闹钟、电池优化白名单和自启动。',
      ),
    ],
  ),
  const HelpCenterTopic(
    title: '常见问题',
    icon: UnipageIcons.help,
    entries: [
      HelpEntry(
        icon: UnipageIcons.refresh,
        title: '为什么推荐变了？',
        body: '推荐会跟着天气、衣橱、体育课和锁定状态变：换了城市、改了衣橱、今天有体育课，或者解锁了，都会重新算。想固定一套就点「锁定这套」。',
      ),
      HelpEntry(
        icon: UnipageIcons.calendar,
        title: '课表为什么少了几节？',
        body: '多半是周次过滤：单双周、起止周的课只在对应周显示。到课表 Tab 点右上角「学期设置」核对开学日期和总周数；没排上时间的课在「未排课」里。',
      ),
      HelpEntry(
        icon: UnipageIcons.lock,
        title: '锁定后拖进脏衣篓为什么只标「待洗」？',
        body: '锁定的是今天定好的整套搭配，不会自动补位；在试衣间三栏把衣服拖进脏衣篓只标「待洗」留在原位，解锁后才会重新搭配。',
      ),
      HelpEntry(
        icon: UnipageIcons.bell,
        title: '为什么提醒会晚几分钟？',
        body: '系统省电会推迟提醒。到设置点「提醒权限」授权精确闹钟，并把本应用加入电池优化白名单、允许自启动，到点会更准。',
      ),
      HelpEntry(
        icon: UnipageIcons.key,
        title: '不填和风 Key 也能用吗？',
        body: '能。不填和风 Key 也能用 Open-Meteo，只是精度可能略低；填了会多一份数据源校验，更稳。在设置的「和风天气 Key」行填上就行。',
      ),
    ],
  ),
];

/// 帮助中心数据：8 类主题，顺序固定（前 7 类功能目录 + 常见问题）。
List<HelpCenterTopic> get helpCenterTopics => _helpCenterTopics;
