# DESIGN.md — Unipage 视觉与交互规则（R30 · 0.5.1 · Mochi 默认）

> **现行（2026-12-30，R30）**：显示名 **Unipage**（暂定；中文副标「一页校园」；包名 `cn.pcxx.student_overview` / 仓库名 / DB 名不变）；默认主题 **Mochi**；五 Tab（今天/试衣间/课表/待办/设置）；自绘 **Unipage Icons**（B 1.75px，85 枚）；版本目标 `0.5.1+60`（**待发布**；最新已发布仍为 v0.5.0，发布状态见 `交接/发布-v0.5.1-草稿.md` 与 README）。
> **来源**：`stage2/_shared/base.css` → `lib/app/design_tokens.dart`（`MochiColors`/`AppThemeTokens`/`AppSemanticColors`）；主题 `app_theme.dart`、组件 `app/widgets/`、壳层 `app_shell.dart`、图标 `icons/unipage_icons.dart`。**数值以代码 + 对比度测试为准**，改值同步 tokens/测试/本表；拍板见 `R28-阶段二-2B-计划.md`、`授权清单.md`（§5/§8）；样张只作方向参考。
> **证据**：测试总数、APK/SHA、OCR、真机截图见 `交接/R30-交付.md`，本文件不重复未核数字。
> **历史**：R23 B 晨光青绿 + Phosphor 与 R28 2B 重写见 §16；R26 反馈/高亮、R27 三栏、R28A 配件语义保留。

## 1. 主题与视觉语言

- **Mochi**：浅灰蓝画布 `#F2F4F9` + 白 26dp 卡 + 靛蓝 `#3C6CF5`；暗色纯黑画布 + 深灰卡 + 提亮 `#7EA2FF`（主按钮 `#7EA2FF` 底 + `#0A1020` 字）。三层 `canvas → card → card2`，轨道 `track`；层级靠留白、字阶、软色，不靠投影/描边；卡片/行/按钮/分段/输入/彩色块无阴影无描边（`cardBorderWidth 0`、`cardShadows []`），阴影仅 §2.4 白名单。
- **单主题**：`AppThemeBundles.mochi`（id `mochi`）唯一，`defaultBundle = mochi`；无切换/`theme_id`；`AppTheme.light()/dark()` + `ThemeMode.system`；`AppTheme.build` 挂 `AppThemeTokens`+`AppSemanticColors`。页面只读 Theme/tokens（硬编码色白名单：`design_tokens`、`unipage_icons`、`outfit_mannequin` 衣物色、`timetable_importer` 画布白）。
- **兼容/数据**：`AppColors`（brand `#3C6CF5`）、`AppRadius`、`AppShadows`、`freshMorningTeal` 系列=Mochi（仅旧引用/测试）；多主题只加 bundle。课表块用 4 色软色循环（蓝/紫/绿/橙，按课名 hash 稳定同色）；衣物/模型色属数据不改。

## 2. Color tokens（亮 / 暗全表）

> 表内即 `MochiColors.light/dark` 全量。偏离 `base.css`：亮 `redInk #BE332B`（base.css `#C93A31`，red-soft 上 4.99:1）；`iconOrange #D97706`（白图标 3.19:1；`#F2994A` 仅 `orangeDecor`）。`segOn`/`toast*`/`icon*`/`onIconBlock`/`navShadow` 为代码补充。

| token | 亮 | 暗 | token | 亮 | 暗 |
|---|---|---|---|---|---|
| `canvas` | `#F2F4F9` | `#000000` | `card` | `#FFFFFF` | `#1C1C1E` |
| `card2` | `#F7F8FB` | `#2C2C2E` | `ink` | `#1C1C1E` | `#FFFFFF` |
| `ink2` | `#6E6E73` | `#98989F` | `ink3` | `#9A9AA1` | `#6E6E73` |
| `divider` | `#E5E5EA` | `#3A3A3C` | `track` | `#EEF1F6` | `#2C2C2E` |
| `segOn` | `#FFFFFF` | `#3D3D41` | `primary` | `#3C6CF5` | `#7EA2FF` |
| `primary2` | `#2F58CF` | `#A9C0FF` | `primaryText` | `#3C6CF5` | `#9DB7FF` |
| `primaryContainer` | `#E4EBFF` | `#26345B` | `onPrimary` | `#FFFFFF` | `#0A1020` |
| `secondaryBtn` | `#E9EDF4` | `#2C2C2E` | `slate` | `#8E8E93` | `#8E8E93` |
| `navBg` | `#FFFFFF` | `#1C1C1E` | `weatherOuter` | `#E4EBFF` | `#1E2A46` |
| `weatherInner` | `#FFFFFF` | `#1C1C1E` | `switchOff` | `#E3E6EC` | `#3A3A3C` |
| `switchOn` | `#34A853` | `#4BBE63` | `toastBg` | `#1C1C1E` | `#2C2C2E` |
| `toastFg` | `#FFFFFF` | `#FFFFFF` | `orange` | `#F2994A` | `#F2994A` |
| `orangeInk` | `#A85714` | `#FFB570` | `green` | `#34A853` | `#34A853` |
| `greenInk` | `#1F7A37` | `#7BD894` | `purple` | `#8B5CF6` | `#8B5CF6` |
| `purpleInk` | `#6E45D9` | `#B49BFF` | `red` | `#FF453A` | `#FF453A` |
| `redInk` | `#BE332B` | `#FF8078` | `orangeSoft` | `#FEF1E4` | `#3A2A1D` |
| `greenSoft` | `#E9F6EC` | `#1D3325` | `purpleSoft` | `#F1ECFE` | `#2F2649` |
| `redSoft` | `#FFECEA` | `#3B2320` | `slateSoft` | `#F0F1F4` | `#2C2C2E` |
| `blueSoft` | `#E4EBFF` | `#22304F` | `iconBlue` | `#3C6CF5` | `#3C6CF5` |
| `iconOrange` | `#D97706` | `#D97706` | `iconGreen` | `#34A853` | `#34A853` |
| `iconPurple` | `#8B5CF6` | `#8B5CF6` | `iconRed` | `#FF453A` | `#FF453A` |
| `iconSlate` | `#8E8E93` | `#8E8E93` | `onIconBlock` | `#FFFFFF` | `#FFFFFF` |
| `orangeDecor` | `#F2994A` | `#F2994A` | — | — | — |

- **语义色**（文字/容器/容器字）：success 亮 `#1F7A37/#E9F6EC/#14532A`、暗 `#7BD894/#1D3325/#C9F2D4`；warning 亮 `#A85714/#FEF1E4/#7A3E0C`、暗 `#FFB570/#3A2A1D/#FFE0C4`；danger 亮 `#BE332B/#FFECEA/#8E241D`、暗 `#FF8078/#3B2320/#FFDAD6`；info 亮 `#2F58CF/#E4EBFF/#1F3A93`、暗 `#9DB7FF/#26345B/#DCE6FF`。
- **用法/对比度**：主操作/选中/链接/专注用 `primary`；品牌强调 `AppBadgeTone.brand` 用 `purple`；中性 `slateSoft`/`track`+`ink2`；无 R23 暖签名/青绿。对比度单测：正文/次文/主色文字/主按钮/软底语义 ink ≥4.5:1；6 色块白图标 ≥3.0:1（橙 `#D97706` 3.19；`#F2994A` 白图标 <3 不用于图标块）；暗色主按钮 7.67:1；控件/图标 ≥3:1。改色同步 tokens+测试+本表+亮暗复核。

### 2.4 阴影白名单

- 仅允许：底栏 `navShadow`（`AppShadows.navLight/navDark`）、浮层/菜单 `overlay`、FAB `fab`、Toast `toast`、开关拇指 `switchThumb`、引导卡（elevation 10 + `scheme.shadow@0.4`）；值读 `AppShadows`/`MochiColors.navShadow`。不新增页面级阴影/渐变/毛玻璃/纹理。

## 3. 字阶 / 形 / 间距 / 热区

中文系统字体、不引字体包；字重 400–700；字阶由 `AppTypography.textTheme`（`AppTypeSpec`）生成：

| 场景 | 规格 | 用例 |
|---|---|---|
| 大标题 / 天气数字 | 32/700/1.15；`displayMedium` 42/700/1.05、字距 -1.2 | `MochiLargeTitle`；天气大数字 |
| AppBar / 页头 | 17/700；`titleLarge` 18/700 | AppBar；弹层标题；关于品牌 22 例外 |
| 区块 / 行标题 | 15.5/600；13.5/600；`sectionTitle` 13.5/600 | hero/空态；列表/卡片行；`SectionHeader`（R23 18/700 已废） |
| 正文 / 副文 | 13.5/400/1.5；11/400/1.4 且 `ink2` | 说明/帮助；行副文/脚注；`bodyLarge 14.5` 备用 |
| 按钮 / 标签 | 13/600；11.5/600；10.5/600 | 按钮；胶囊 11/600、分段 11.5；徽标 10/600、底栏 10.5 |
| 备用 / 例外 | `displaySmall 30`、`headlineLarge 28`、`headlineMedium 26`、`headlineSmall 22` | 概览 clo 30；专注 72/700（tabular）；课表块 9.5–10.5；三栏窄列 9.5–12；其余不手写字号 |

- **圆角**：8/12/14/16/20/26/28/999；映射：卡/Dialog 26、弹层 28、按钮 16、文本按钮 12、输入 14、FAB 20、胶囊/徽标 999、图标块 6.25、卡内二级 16、底栏外框 32、选中胶囊 16；同心 `innerOf(outer,inset)=max(4, outer−inset)`（天气 28→16→12）；`cardBorderWidth 0`。
- **间距/尺寸**：`AppSpacing` 4/8/12/16/20/24；页面左右 16（`pagePadding` 16/8/16/24）；卡内 14；大分区 24；行 ≥52；按钮 46；AppBar 56；空态盒 56（compact 44）；图标 16/20/24；图标块 28/6.25/16（hero 48/16/27）；底栏 80+安全区/32 外框/胶囊 58×32/图标 20/字 10.5；拖拽条 36×4；分隔线缩进 52（无块 14）。
- **热区**：≥48×48（`MochiPillButton` 32+48、`MochiCircleIconButton` 36+48、`MochiSegmented` 36/48、`MochiListRow` ≥52、`?`/返回 48）。**唯一例外（§5-2）**：三栏右栏 24dp 紧凑图标按钮（`fitting-wardrobe-back/close`；类别入口为整行 ~30dp）不得再小/不扩散。W5 实测：`material_ui 1.13` 的 M2 `IconButton` 会把 `VisualDensity.compact` 叠加到 `tightFor(24,24)` 上变成 16×16，已改 `VisualDensity.standard` 并用 `fitting_overview_test` T16 钉住真实 24×24。微距例外：徽标 8/3、引导卡 12/8/行高 1.45、课表块 9.5–10.5、三栏窄列 9.5–12、专注 72。

## 4. 图标（Unipage Icons · 自绘 B 变体）

- **字体**：`assets/fonts/UnipageIcons.ttf`（**23,588 B**；86 glyph=`.notdef`+85；B 1.75px 圆头、24 网格、UPM 1024、单字重 400）+ `UnipageIcons-LICENSE.txt`；`pubspec` 只声明 family `UnipageIcons`+许可；不引三方图标/字体包，`pubspec.lock` 未变。旧 Phosphor 两 TTF（**937,888 B**）/`phosphor_icons.dart`/旧许可已删；**937,888→23,588 B（−97.5%）**。
- **const 表**：`lib/app/icons/unipage_icons.dart`，`@staticIconProvider`；仅 85 个 `static const IconData`+`fontFamily`；PUA **U+E100–U+E154**（固定不复用/重排）；`matchTextDirection: true`；生成器仅开发机（`E:\dev\_tools\r28b\gen_icons.py`），不进 app 依赖。
- **映射/用法**：85 枚/9 组；`icon-map.csv` 103 旧名→85 新名（19 合并吸收 37 名、62 重绘/改名、4 新增 `hat/accessories/bag/wardrobe`），0 缺项；`accessories`（眼镜）取代 `scarf` 图标（领域 `scarf` 保留）。只引用 `UnipageIcons.*` const；禁运行时 `IconData`、name→code map、`Icons.*`、emoji；无 Fill 家族；`lib/` 旧引用 0（注释历史除外）；尺寸 15–28，颜色走 token，6 色块白图标 ≥3:1。
- **验证**：`unipage_icons_test`（85 const/码位/家族/`@staticIconProvider`/103 映射/关键语义/TTF+许可/pubspec/旧物清理/旧引用 0/85 全被引用）；release 树摇 **85/85**、Phosphor 0（构建后核对，证据见交付）。

## 5. 组件（Mochi 优先 + 兼容层）

统一从 `lib/app/widgets/app_widgets.dart` 导出；新页面用 Mochi 组件，旧组件保留 API 但换 Mochi 皮肤。

| 组件 | 要点 |
|---|---|
| `MochiGroupCard` | 26dp/padding 14/可点 `PressScale(0.985)`/无阴影无描边；`AppCard` 兼容（raised 26；inset card2+16）。 |
| `MochiListSection`/`MochiListRow` | 行 ≥52/图标块 28+10/尾值、开关、chevron；`enabled:false` 降 0.45+语义；分隔线缩进 52。 |
| `MochiIconBlock` | 28/6.25/图标 16；`size:48` hero（16/27）；6 实心+6 软色；橙块 `#D97706`。 |
| `MochiLargeTitle(Page)` | 32/700+11/400 副文+可选 trailing；页眉 20/2/16/10。 |
| `MochiBottomNav` | 80+安全区/32 上圆角/`navBg`/`navShadow`/20 图标+10.5 标签/选中胶囊 58×32（`primaryContainer`+主色）/整项可点/`shell-tab-*`。 |
| `MochiWeatherHero` | 28→16→12/内卡最小高 86/kicker 12,600 主色/数字 42,700/现象 12,600/副文 11,400/48 软橙块/footer 可选/`mochi-weather-hero`。 |
| `MochiSegmented` | 36 轨道/48 热区/`track`+`segOn`/11.5,600/`itemKeys`/`enabled`；反馈、今天\|明天、今天\|周。 |
| 按钮族 | `MochiPrimaryButton`（Filled）/`MochiSecondaryButton`（Outlined 无描边）/`MochiSoftButton`（Filled 主容器）均 46/16；`MochiPillButton` 32 视觉/48 热区/图标 14/字 11,600（plain/primary/soft/danger/compact）；`MochiCircleIconButton` 36/48/icon 18/必填 tooltip；包 `PressScale`。 |
| 弹层/提示/错态 | `showMochiSheet`+`MochiSheet`（28 顶圆角/拖拽条/标题 18,700/`scrollable`；`AppBottomSheet` 别名）；`MochiNotice`（12/11 字/icon 15/5 tone）；`MochiErrorState`（EmptyState+Outlined 重试 `error-retry`）。 |
| 兼容组件 | `SectionHeader` 13.5,600；`EmptyState`（56/16 或 compact 44/12/标题 15.5/说明 11/`nextHint`/多动作）；`AppBadge`（999/10,600/软色或 filled/7 tone）；`AppSnackBar`（悬浮 16/`toastBg`/图标 18/3s、错 4s）；`AppHelpButton`（36/48/`help`/`app-help-button`/「怎么用」）。 |

**AppBar 契约**（`AppPageAppBar`）：

- 根页 `?` 左上、`leadingWidth 56`、无返回；二级页 返回+`?`（96；`app-page-back`+`app-help-button`；返回 `IconButton`+`chevronLeft`+本地化 Tooltip+`maybePop`）；`?` 与根页动作都不是 `IconButton`。
- **今天**：0 个 `IconButton`；仅 `home-refresh-weather`（`MochiCircleIconButton`，刷新天气）；无铃铛/衣橱/待办/设置；标题=城市名（缺省「今天」）。
- **试衣间**：标题 `Unipage`；`衣橱`/`锁定这套` pill（`fitting-overview-wardrobe-manage`/`fitting-overview-lock`）。
- **课表**：标题 `Unipage`（`<380` 隐藏）；**2 pill + `⋯`**（`semester-settings*`、`import-action`、`timetable-more`）；**无清空 pill**，清空只在 `⋯`。
- **待办**：`+`（`todo-add-fab`）；**设置**无动作；试衣间/课表 `<360` pill compact。
- **二级页**：返回+`?`；三栏锁定 actions `AppBadge('已锁定')`（`fitting-lock-badge`）；其余按 `helpPage`。**帮助 8 页**：今天/试衣间/课表/待办/专注/衣橱/脏衣篓/设置；弹层标题 `'${页名}怎么用'`；新增页补 `HelpPage`+`help_content.dart`。

## 6. 页面信息架构（五 Tab + 二级页 / 弹层 / 空态 / 暗色）

### 6.1 壳层 `AppShell`

- 五 Tab：今天/试衣间/课表/待办/设置（`ShellTab`；底栏 key `shell-tab-*`；图标 `home/hanger/calendar/tasks/settings`）；`IndexedStack` 懒构建、已访问 Tab 保活；默认今天。返回：非今天→今天；今天→交系统；引导激活吞返回；二级页 pop 回原 Tab；主 Tab 不 push；`openShellTab`/`ShellScope` 迁移入口（无壳层回退 push）；首启档案空→`OnboardingPage`，有档案→`AppShell`+按 `guide_version` 引导；底栏锚点 `shell-bottom-nav`。

### 6.2 今天（B）

- AppBar `?`+城市名+刷新天气；大标题「今天」+副文 `M月D日 周X · 第 N 周 · 城市`；下拉刷新；底部免责声明。**无专注卡、无 4 顶栏图标、无人体模型/拖衣/锁定按钮/换一套/脏衣篓。**
- 天气 hero（`WeatherCard`→`MochiWeatherHero`）：kicker/大数字/现象/副文/footer 见 §7-8；空错态给重试。
- PE 行：绿 `activity` 块+ChoiceChip `今天没体育课`/`体育课 · 室内`/`体育课 · 室外`；自动判定时补 `按课表：室内/室外` 徽标（brand）。
- 今天穿什么：真实件名标题+其余件名或 `共 N 件 · 保暖 X.XX clo`；结论/手动徽标；锁定只读与提示见 §7-7；当前天气行见 §7-8；反馈见 §11；底行 `进入试衣间`（`home-enter-fitting`，锁定仍可点→试衣间 Tab）。
- 今日安排：`今天|明天` 分段+课程/待办 28dp 图标块行（今天可勾选/快速添加/编辑，明天只读；`已逾期` 标签；`还有 N…` 截断；`查看全部`→待办 Tab；空提示分今天/明天）。锚点 `home-weather`/`home-outfit`/`home-todo`。

### 6.3 试衣间（C · 纯概览 → 全屏 R27 三栏）

- AppBar `?`+`衣橱`/`锁定这套` pill；大标题「试衣间」+副文「今日穿搭概览 · 点按条目进入三栏编辑」；**Tab 不做三栏**。
- 概览：hero（`人物模型`+`已穿 N / 9 槽`（动态）+结论徽标+模型盒+`保暖评估` `X.XX clo`+结论/建议/缺件/越规则+`体感 X° · 目标 X.XX clo`（`rNeed`）+`换装` 行）；已穿清单两行 `上装`/`下装 / 鞋 / 头部 / 配件`（真实件名+动态 `N 件`）；双卡 `衣柜门`（→三栏）+`脏衣篓`（→脏衣篓页；副文 §7-3）；锁定禁用编辑。
- 动作：`保存手动搭配`+`换个方案`；`草稿已自动保存 · 锁定后只读`/`已锁定 · 只读`；锁定提示 §7-7。保存=落手动；**换个方案（R30 P1，任意态）=以当前展示套为基准换到下一套推荐，存为当日手动并持久保持**（今天卡/概览/三栏同套；`deck` ≤1 套时禁用不写库；snack「已换成下一套推荐，今天保持这套」）；锁定=快照；**解锁=只解锁定、保留当前套/手动套**；**重置校准确认=清校准+清手动→回推荐首套**；失败回滚/提示。错误 `试衣间概览加载失败`；空 `衣橱还是空的`/`今天还没有可穿的搭配`（`去衣橱添加`）。三栏见 §12。

### 6.4 课表（A）

- 大标题「课表」+副文（日期范围+`下一节 HH:MM 课名`/`本周 X 节`/`未排课 N 门`/`不在学期内`）；`MochiSegmented` 今天|周+周切换（`week-prev`/`week-picker`/`week-next`；末页未排课）。
- 周视图 7 列（26dp 卡、`card2` 网格线）；列头周一–周日+日期，今日 `primaryContainer`+橙点；课程块 4 色软色、12 圆角、无阴影无描边；块内时间/课名/地点 9.5/10.5/9.5。`<360` 网格横滚（最小 360）、整页不溢出；`<360` pill compact、`<380` 隐藏品牌字；360/390 不横滚。
- 今天视图（`今天没课`/`今天加一节课`）；学期进度卡（`2026 秋季学期`+`第 N / M 周`+进度条+`本周 X 节 · Y 门课程`+`周X N 节`；无开学日→`还没设置开学日`+`去设置`）。
- 空态 `还没有课表`+截图/文件导入+`或者手动加一门课`；导入菜单 `从截图导入（OCR）`/`从文件导入（PDF / Excel / ICS）`；`⋯` 只放 `清空课表`（红字+trash）→`清空课表？` 二次确认。学期/导入/OCR/PDF/R29 周次策略不动。

### 6.5 待办（B）

- AppBar `?`+`Unipage`+`+`；大标题「待办」+副文 `N 项待办 · 今天 N 项 · 已完成 N 项`。
- 专注小条：绿 `timer` 块+`专注钟 · MM:SS`（默认 25:00，跟随当前设置）+今日统计或 `一段不被打扰的时间`+`开始`；整条/开始进专注页，返回刷新。
- 本周进度：`x / y 已完成`+6dp 条（§7-4）；三组 今天/接下来/已完成；空库仍渲染小条+进度，下方 `EmptyState('还没有待办')`；错误 `待办加载失败` 重试。

### 6.6 设置（A · 4 组 9 行，无课表）

- AppBar `?`+`Unipage`；大标题「设置」+副文 `把一页调成你的 · v0.5.1`；`SectionHeader` 13.5/600+`MochiListSection`。
- 4 组 9 行：**城市与定位**（当前城市/使用当前位置）→**提醒与天气**（每日晨报提醒/锁定换装提醒/天气源/和风天气 Key）→**使用贴士 · 帮助**（重看新手引导/使用帮助中心）→**关于**（关于 Unipage，尾 `v0.5.1`）。
- 锁定换装提醒=**禁用占位**（§7-1）；底部固定保存栏（`settings-save-button`，只保存天气源凭据，其余即时生效）；弹层 `settings-credentials-sheet`/`settings-reminder-permissions`。**无课表组/学期/导入。**

### 6.7 二级页 / 弹层 / 空态 / 暗色

- **衣橱**（`?`+「衣橱」，FAB「添加」）：行卡+尾「更多」；更多菜单 `放进脏衣篓`/`移除`（48dp，**无锁定门控**）；添加/常用清单弹层；空 `衣橱是空的`。**脏衣篓唯一入口是衣橱「更多 → 放进脏衣篓」**（加概览「脏衣篓」卡看洗护）。
- **脏衣篓**（`?`+「脏衣篓」）：`清洗中 N 件 · 晾晒中 N 件`+`洗衣服`（无待洗禁用）；两段+行动作；空 `脏衣篓是空的`（§7.3）+`回试衣间`。
- **帮助中心**（`?` 设置）：`第一次用？`+`重看引导`+`功能目录`+8 类主题+FAQ 5；**无版本号**。**关于**：品牌卡 `Unipage` / 副标「一页校园」+`v0.5.1`（`about-version`）+隐私/贴士/图标/开源。**其它**：专注页、学期设置、导入、PDF 校对、待办编辑、帮助弹层、确认对话框、Onboarding（无 `?`、Mochi 卡+「开始使用」）；空错态 `EmptyState`/`MochiErrorState`（`error-retry`）。**暗色**：五 Tab、概览/三栏、衣橱/脏衣篓/帮助中心/关于/专注、引导、Onboarding、空错态/弹层全过暗色（`dark_theme_pages_test`+各页用例）。

## 7. R28 2B 拍板口径（2A 六项 + §5 + 文案 A）

### 7.1 2A 必改 6 项（全部已落）

1. **左上 `?` 归位**：五 Tab+设置+二级页用 `AppPageAppBar`；根 56/二级 96；保留 `app-help-button`/`app-page-back`；`?` 非 `IconButton`。
2. **橙块对比度**：`#D97706`（白图标 3.19:1）；`#F2994A` 仅 `orangeDecor`；6 色块/正文/暗色 7.67:1 单测锁。
3. **课表字号/320dp**：块内 9.5–10.5；`<360` 横滚（最小 360），360/390 不横滚；320/360 无 overflow。
4. **概览动态计数**：已穿 N/9 槽、两行件数/名称、clo/结论/缺件/建议由 `view.parts`+`evaluateFitting` 派生；不写死、不写示例。
5. **暗色补全**：全页/弹层/空错态/引导/Onboarding。
6. **无死按钮**：顶栏收敛；48dp 热区；锁定换装提醒禁用占位；无图标/按钮无动作。

### 7.2 §5 拍板（授权清单 §8 已批）

| # | 口径 |
|---|---|
| 1 | 锁定换装提醒=**禁用占位**（无业务/存储；整行不可点、`Switch.onChanged == null`、副文「暂未开放 · 后续版本接入」；2A 样张占位，README/交付注明） |
| 2 | 三栏 24dp 紧凑按钮为**唯一热区例外**（右栏返回/关闭；类别入口为整行 ~30dp；W5 修正 M2 density 后实测 24×24、T16 钉住；不得再小） |
| 3 | 脏衣篓副文：N=清洗中+晾晒中；最近洗护=晾晒中 `laundryDoneAt` 最大；无则只 `N 件待洗`；空 `暂无待洗衣物` |
| 4 | 本周进度：`dueAt`/`createdAt`/(`done && doneAt`) 在本周；x=其中 done 数，y=总数；空 `0 / 0`；只读派生（`todo_week.dart`） |
| 5 | 空库待办仍渲染专注小条+本周进度；空态在下方；保引导第 4 步锚点 |
| 6 | 概览「目标」=`rNeed` → `目标 X.XX clo`；不臆造区间 |
| 7 | 今天锁定态可点 `home-enter-fitting`；提示「已锁定，去试衣间可解锁；解锁后才能反馈」；反馈禁用+「已锁定，解锁后可反馈」；三栏仍只读；解锁只在概览顶栏 |
| 8 | `weather-now` 在 hero kicker；缺现象/只有昨日→`城市 · 天气 · N 级风`（不重复「天气」、不写现象/「当前」/昨日气温；R30 去重）；`outfit-weather-now` 保留「现象 · 当前 X℃ · 体感 Y℃」（无现象不显示）；两处共用同一 `now`/`weatherNowOf` |
| 9 | 关于页 `v0.5.1`（`about-version`）、设置副文/关于行 `v0.5.1`；`kAppVersionName` 与 pubspec 同步；**帮助中心无版本号** |
| 10 | 「衣橱」：衣橱页 AppBar/空态/帮助页名/帮助中心主题；三栏「衣柜门/右栏/类别面板」仍「衣柜」 |
| 11 | `timetable_week_edit_test:427` 既有日期夹具，W5 固定（与业务无关） |

### 7.3 文案修正 A（R27 遗留，2026-12-29 授权）

- 三栏无脏衣篓落点；**只写**：衣橱「更多 → 放进脏衣篓」（锁定仍可放、标「待洗」不补位；解锁后重算；洗完晾够自动回可穿）；试衣间概览「脏衣篓」卡看洗护。
- 已改 `help_content.dart`（试衣间·脏衣篓/洗衣·怎么把衣服放进来/FAQ 标题+正文）与 `laundry_page.dart` 空态 message/nextHint。**禁写**「三栏拖进脏衣篓」「锁定后拖进去只标待洗」；旧 `LaundryBasketButton` 无页面调用，R30 W4 **已删除**（`lib/features/laundry/laundry_basket_button.dart` 与 1 条测试），不作入口。

### 7.4 明确不做

不做多主题/`theme_id`；不引 mochi-compose 或三方 UI/图标/字体包；不做 Tab 内三栏/设置内课表/3 pill；不写死示例课/待办/「已穿 7 件」；不做死按钮；不改业务/算法/schema v10/OCR/专注/洗衣/反馈/锁定语义；不把今天页 4 图标/专注卡/人体模型加回来。

## 8. 新手引导与帮助

- **5 步**（`kGuideSteps`；`kCurrentGuideVersion = 1`）：① `home` 天气（`home-weather`）；② `outfit` 今天穿什么/反馈/进入试衣间（`home-outfit`）；③ `timetable` 课表 Tab 导入（`timetable-import`+`timetable-body`）；④ `todo` 待办/专注（`todo-focus-strip`+`todo-progress`）；⑤ `tabs` 底栏（`shell-bottom-nav`）。
- **宿主**：`QuickStartGuideHost` 挂 `MaterialApp.builder`；有壳层按步骤切 Tab（今天/课表/待办），完成/跳过回今天；无壳层回退 push；吞返回；卡片自拦点击/拖动，遮罩只拦点击、纵向拖动转发给页面主滚动体。
- **卡片/高亮**：底部固定卡片（`surfaceContainerLowest`/顶 28 圆角/≤68% 屏高/正文可滚；padding 20/12、组距 8、行高 1.45）；进度 pill「第 X / 5 步」、标题、正文、跳过/上一步/下一步（末步完成）；卡片/进度 `AppReveal`、按钮 `PressScale`。高亮（R26）：洞外 `scrim@0.64`、`Path.combine(difference)` 挖 20 圆角洞、洞内 `primary@0.10`、`primary@0.40` 光晕（宽 6/blur σ4）、`primary` 2.25 描边；`holes` 每帧直取（**无 200ms 插值**）；逐帧测量、锚点变化补一帧（滚动最多滞后 1 帧）、空闲不排帧；颜色只由 `scheme` 派生；缺锚点退化整屏遮罩+卡片。
- **持久化/帮助**：`guide_version < kCurrentGuideVersion` 首启自动弹，完成/跳过写 `guide_version`，老用户迁移视为已看；设置/帮助「重看」先回今天、不写库。帮助 8 页 `?`；弹层 `'${页名}怎么用'`+4–6 条+`重看引导`/`知道了`（≤85% 屏高可滚）；帮助中心 8 类+FAQ 5；无版本号、离线；文案对照现行入口。

## 9. Motion（R26 口径沿用，`AppMotion` 未改）

- **高频操作不动画**：待办勾选/增删、开关、输入、周次/格点、滚动、计时数字、返回、AppBar 图标、Tab 切换（`IndexedStack` 直切）。
- **按压**：按钮 0.97/整卡 0.985/120ms `easeOut`（`PressScale`；`MochiGroupCard/AppCard(onTap)` 自带）；保留水波纹。**入场**：禁 `scale(0)`；`AppReveal` 淡入+4px/200ms；`AppStateChange` 0.96+淡入/200ms；离开立即或 140ms 内。
- **弹层**：`showMochiSheet` 280ms `easeDrawer` 进/140ms `easeOut` 出；不做居中缩放。**减弱**：`disableAnimations` 时位移/缩放归零、只留 120ms 淡入；引导高亮直切。
- **曲线**：`easeOut Cubic(0.23,1,0.32,1)`、`easeInOut Cubic(0.77,0,0.175,1)`、`easeDrawer Cubic(0.32,0.72,0,1)`。
- **触觉**：锁定/解锁 `lightImpact`、三栏拖放成功 `mediumImpact`、反馈 `selectionClick`、专注结束 `focus_alert` 震动；其余不震动。
- **不做**：循环/呼吸/数字滚动/骨架闪/hover/列表 stagger（`AppStagger` 保留但未启用）；换套不做整卡动画；页面转场用系统默认。三栏/引导特例见 §12/§8。

## 10. Interaction

- **按钮层级**：主=`FilledButton`（`MochiPrimaryButton`/`MochiSoftButton` 也构造 FilledButton）；次=`OutlinedButton`（`MochiSecondaryButton`，无描边）；文本=`TextButton`；每屏主按钮最多 1 个（每弹层各自算）；不改既有按钮类型/key。
- **可点区域**：≥48dp（三栏 24dp 例外）；`MochiListRow` ≥52；图标按钮必须有真实动作或明确禁用（`null`+降透明+语义/副文），不做死按钮；纯图标必须 Tooltip+Semantics。
- **提示**：轻量 inline 用 `MochiNotice`；操作结果用 `AppSnackBar.show`（悬浮、`toastBg`、语义图标、3s/错误 4s、可带 action）；持久状态用 Badge/行尾/Notice，不用 SnackBar 表达持久状态。
- **弹层 vs 对话框**：补充操作/选择用 `showMochiSheet`/`showPageHelp`；必须决策用 `AlertDialog`（重置校准、清空课表、确认删除；26 圆角、elevation 0、取消+危险/确认）；对话框不改弹层。
- **入口/失败**：五 Tab+二级页；今天不堆功能；不恢复旧 4 图标/专注卡/课表设置组；保存/锁定/解锁/拖放失败回滚并提示；锁定态编辑入口统一禁用+提示，解锁只在概览顶栏。

## 11. 反馈条与校准（R26，2B 仅换 Mochi 分段）

- 实装 `today_outfit_section.dart`（`_CompactOutfitSection`）+`outfitFeedbackProvider`；key 不变；`outfit_calibration_test` 业务断言保持（UI 断言按授权改）。
- 分段：`MochiSegmented` 有点冷|正好|有点热（`outfit-feedback-slightlyCold/justRight/slightlyHot`）；干净态默认「正好」，点「正好」仍零写入；锁定 `enabled:false`+`outfit-feedback-locked-hint`「已锁定，解锁后可反馈」；`outfit-feedback-reset` 常显、锁定可点。
- 冷/热：先落当天这套并写 `calibration_bins`，当场按新偏置重算；`outfit-feedback-result` 给本次 `after − before`（带符号两位）与该温度段累计 `rBias`；±0.45 上限按实际增量并标「已达上限」；自动尾句 `已按新偏置重算`，手动尾句 `不改当前手动搭配，会用于之后推荐校准`。
- 正好=零写入：不写 DB/不调 `recordFeedback`/不挪偏置/不重算/不显示文字条，只清旧提示；手动同；仓储防御分支保留但产品路径不调用。
- 同日同城护栏：`FeedbackVote` 记 `dayKey`+`cityId`，仅与当前一致才显示；换套后仍显示最新校准；跨天/换城不显示；锁定无 key 隐藏；手动/自动不串；provider 仅内存态。
- 重置：`AlertDialog('重置校准？' / '把已累积的体感校准（全部温度段偏置与样本数）清零，之后推荐按默认算法；今天的手动搭配会清除，回到推荐首套' / 取消·重置)`；确认清 `calibration_bins`、清提示、`clearManual(now)`（清今天手动）、invalidate 推荐/手动/today、SnackBar「已重置校准」；**今天回推荐首套**；锁定也可重置（清校准与手动，不动锁定快照）。不变：算法/公式/delta/`maxBias 0.45`/schema v10/反馈 key/提示内存态/`outfit-manual-hint`。

## 12. 试衣间三栏（R27 + R28A 配件）

> 全屏实装 `lib/features/fitting/fitting_room_page.dart`；规则/评估在 `lib/domain/fitting.dart`（2B 未改公式/落库）；测试 `fitting_room_test`（37）、`fitting_accessory_drag_test`（12）、`fitting_overview_test`；R28A 语义保留。

- **三栏**：左模型 36%→34%；右衣柜闭门 60dp→展开 40%；中列吃余量（闭门约 45–47%、展开约 26%）；三列 200ms `easeInOut`（减弱直切）；320×480/360×800 不溢出，中列/右栏/摘要可滚，`完成` 固定底部；摘要文字区 ≤ 可视高约 1/4（84–190）。
- **左栏**：`FittingMannequin` 5 落点（`fitting-zone-head/upper/lower/feet/accessory`）、`fitting-focus-highlight`、空槽 `fitting-empty-<slot>`、层图例/分层顺序/提示行；模型件不拖拽；选中拎起=上移 13 画布 px+放大 1.05+主色描边/光晕（`fitting-lifted-<partId>`，200ms；减弱直切）；锁定不包 `DragTarget`。
- **中栏**：`fitting-middle-list` 9 槽（上内/上中/上外/外壳/秋裤/下装/鞋/头饰/配件）；有件 `fitting-worn-<partId>`（真实件与内置 `acc-*` 均可长按拖回右列：真实件 `<名> → 放回衣柜`、内置 `<名> → 脱下`）；空槽 `fitting-slot-<slot.name>`；选中 `fitting-selected-<partId>`。
- **右栏**：`closed|categories|group`——60dp 门 `fitting-wardrobe-door`（衣柜）→ 6 类 `fitting-group-<group>`（上身内层/上身外层/下装/鞋/头部（帽·墨镜）/配件）→ `fitting-wardrobe-panel`（标题/返回/关闭、`fitting-group-list`、空 `fitting-group-empty-<group>`、`fitting-item-<id>`：名称、`保暖 N` 或 `不参与保暖`、色点+色名、`层 · 槽位`、`drag`）；整列 `fitting-wardrobe` 为脱下落点（`fitting-wardrobe-drop-highlight`）。
- **R28A/落点**：真实可穿未穿件在前（清洗中/晾晒中/已归档/已删/已穿不列），内置 `acc-*` 在后（同组、未穿、同品类无参与保暖真实件 `thermalR>0`；真实可选件 `rOverride=0` 不压制）。内置 6 枚（手套/围巾/棉帽/棒球帽/袖套/墨镜）；`acc-cap`/`acc-sunglasses` 可选（不参与保暖、不计配件保暖），其余计暖；已穿不列、脱下回列；`fittingPartCanUnequip` 统一判定可拖脱。落点：已穿行按 zone 兼容 `planFittingDrop`（同槽/同品类配件替换、不同品类共存、其余自动落位），不兼容 `fittingRejectionMessage`；空槽仅落位该槽；模型区兼容穿/换，不兼容按 `_zoneAt`；外部/摘要/AppBar/右栏 no-op；已穿件/内置件 → `fitting-wardrobe` 走 `planFittingRemove`（空槽/占位恢复）；**越规则放行**+`fitting-rule-*`+`kManualOutfitHint`（warning）。选中后 `back/close` 只收右栏，成功拖放回 `closed`，失败回滚+SnackBar「换装没成功，请再试一次」。
- **锁定/持久化**：锁定后无拖拽/高亮/拒绝，可点选浏览；`fitting-lock-hint`「已锁定，暂不能拖拽换装」；左栏/摘要只读提示；顶栏 `AppBadge('已锁定')`。成功变化写今日手动方案（`outfits.is_manual=1`+明细），摘要按 `evaluateFitting` 重算；定位 `focusPart`/`focusSlot` 展开对应组（`fitting-focus-label`）；摘要 `fitting-summary`（结论/保暖/建议/缺件/越规则、无天气提示、`完成` 40 高；pop 回概览刷新）。
- **同步**：概览是唯一摘要/锁定入口；三栏返回 invalidate 手动/今日/概览；草稿自动保存；锁定快照在概览/今天/三栏一致只读；解锁只能从概览顶栏。

## 13. Copy

- 全部中文、短句、动词开头；不出现英文按钮名、emoji、第三方品牌/营销语、「AI 生成」、开发术语。保留既有文案与 key；2B 只按批准同步入口/帮助/引导/空态文案与 A 修正（§7.3）。
- 必背：`已锁定，去试衣间可解锁；解锁后才能反馈`、`已锁定，解锁后可反馈`、`草稿已自动保存 · 锁定后只读`、`已换成下一套推荐，今天保持这套`、`点已穿件拎起；长按中列拖到右边衣柜可脱下`、`<名> → 放回衣柜`、`<名> → 脱下`、`还没有待办`、`还没有课表`、`衣橱是空的`、`脏衣篓是空的`。
- 帮助弹层 `'${页名}怎么用'`、帮助中心 `使用帮助`（无版本号）；关于页 `v0.5.1`；空态/错误给「下一步」。旧入口清零：设置找课表/首页专注卡/首页右上角 4 图标/右下角添加待办/三栏拖进脏衣篓/长按今天穿的衣服/首页脏衣篓。

## 14. 检查（改 UI 后必跑）

1. **测试**：先跑 UI 契约子集（`mochi_tokens` 等 12 新测 + `design_tokens`/`app_theme`/`theme_bundle`/`app_components`/`appbar_help_layout`/`outfit_calibration`/`fitting_room` 等），再 `flutter test --no-pub` 全量 + `flutter analyze --no-pub lib test` 干净；实际总数/改删/承接见交付与授权清单，不写死。
2. **OCR**：课表 18 张样本零差异（输入/切块/解析/OCR 未改；跑法与结果见交付）。
3. **尺寸/亮暗/真机**：320×480、360×800、390×844；关键页亮暗无 overflow（课表 320 横滚、三栏/概览/待办/引导/空态）；真机亮/暗各 9 类（今天/试衣间概览/三栏/课表/待办/设置/帮助/引导/空态），核对 §5-1 占位与 §5-7 锁定态；R30 另核对桌面名 Unipage、关于页 Unipage/一页校园/v0.5.1、换个方案持久、解锁保留、重置回首套、kicker 兜底（§17）。
4. **静态/产物**：`lib/` 无 Phosphor/`Icons.*`/表外 `IconData`/运行时 map/硬编码色（白名单除外）/`scarf`/旧入口文案；设置无课表组；85/85 引用；pubspec 无旧图标包/字体；无白名单外阴影；关于 `v0.5.1` 与 pubspec 同步；release 树摇 `UnipageIcons` 85/85、Phosphor 0；APK 五项与数据恢复见交付（本文件不复制未核数字）。
5. **测试契约**：改布局/顺序/Key/文案前查既有测试与授权清单；R20/R21/R23/R26/R27/R28A 历史授权继续有效；本轮测试改写不扩大范围。

## 15. 组件速查

- **基础**：`AppThemeTokens`/`MochiColors`/`AppSemanticColors`；`MochiGroupCard`/`AppCard`、`MochiListSection`+`MochiListRow`、`MochiIconBlock`、`SectionHeader`、`EmptyState`、`AppBadge`、`MochiNotice`、`MochiErrorState`；`MochiLargeTitle(Page)`。
- **壳层/交互**：`AppShell`+`MochiBottomNav`+`MochiNavDestination`；`ShellTab`/`shellTabProvider`/`ShellScope`/`openShellTab`；`AppPageAppBar`+`AppHelpButton`/`showPageHelp`；`MochiWeatherHero`+`WeatherCard`+`WeatherNowRow`；`MochiSegmented`；`MochiPrimaryButton`/`MochiSecondaryButton`/`MochiSoftButton`/`MochiPillButton`/`MochiCircleIconButton`；`showMochiSheet`+`MochiSheet`（`AppBottomSheet`）；`AppSnackBar.show`。
- **引导/页面/动效**：`QuickStartGuideHost`/`kGuideSteps`/`GuideAnchor`/`GuideAnchorIds`/`GuideScrollArea`/`revealGuideStep`/`guideCardBottomInset`/`GuideSpotlightPainter`；`HelpCenterPage`/`PageHelpSheet`/`HelpEntryTile`/`pageHelpEntries`；`TodayOutfitSection`+`outfitFeedbackProvider`；`FittingOverviewPage`→`FittingRoomPage`/`FittingMannequin`/`fitting.dart`；`TimetablePage`/`TodoPage`+`todo_week.dart`/`SettingsPage`/`WardrobePage`/`LaundryPage`/`AboutPage`/`FocusPage`/`OnboardingPage`；`PressScale`/`AppReveal`/`AppStateChange`/`AppStagger`；`AppMotion`/`AppSpacing`/`AppRadius`/`AppShadows`/`AppSizes`。

## 16. 历史（R23 B 晨光青绿 / Phosphor）

- **R23（`0.4.3+53`，2026-12-24）** 曾选 B 晨光青绿：青绿主色（亮 `#0E6E63`/暗 `#7BD6BF`）、薄荷画布、暖签名、圆角 8/14/20/24/28/999、卡片亮色软影+暗色描边、AppBar 标题 20、`SectionHeader` 18/700、Phosphor Regular/Fill 各 103 const（字体 937,888 B）；R26/R27/R28A 在 B 皮肤下演进。
- **R28 阶段二 2B（2026-12-29）** 默认包切 Mochi、图标切 Unipage Icons（85 枚 B 1.75px），Phosphor 资产/表/许可/声明删除；`freshMorningTeal` 仅余等值别名；旧规则不再现行（`docs/ui/r23-*`）。

## 17. R30（0.5.1+60）显示名与体验一致性

> 2026-12-30；A+B 合并；目标 `0.5.1+60`（**待发布**，最新已发布仍为 v0.5.0）；详 `交接/R30-交付.md`、`交接/R30-计划.md`。业务/算法/数据/schema 未动（仍 v10）。

- **显示名（D1/D2）**：桌面名（`android:label`）与 `MaterialApp.title` = **Unipage**（暂定）；关于页主标题 `Unipage` + 中文副标 **「一页校园」**；关于页/设置版本 `v0.5.1`。**不改**包名 `cn.pcxx.student_overview`、仓库名、DB 名、通知渠道/标题、iOS plist。
- **天气 kicker（W2）**：有当前现象 `城市 · 天气 · 现象 · N 级风`；无当前现象/仅昨日 `城市 · 天气 · N 级风`（不再重复「天气」；仍不冒充现象/昨日；`outfit-weather-now` 口径不变）。
- **旧称**：课表空态/清空两处「首页」→「今天页」；洗衣完成「放回衣柜」→「放回衣橱」；衣橱「可穿衣柜」→「可穿衣橱」；引导「按天气和衣柜」→「按天气和衣橱」。三栏「→ 放回衣柜」与「衣柜门/右栏衣柜」保留。
- **换个方案 = 存为当日手动（D4 = P1）**：任意态（推荐/手动）以当前展示套为基准（包装/鞋/配件不算换了一套）找下一套推荐 → `saveManualOutfit(view: OutfitView.fromRecommendation(deck[nextIdx]), day: now)` 落为当日手动；不改推荐算法；今天卡/概览/三栏读同一 `manualOutfitProvider`；重启仍在、跨天自然失效；`deck` 为空/仅 1 套时按钮禁用且不写库。snack 统一「已换成下一套推荐，今天保持这套」；失败「换一套没成功，请再试一次」；旧句「已换回推荐搭配，手动调整已覆盖」移除。
- **解锁**：只 `clearLock(now)`，**不**清手动、**不**归下标；锁的是手动套则解锁后仍是该套并可编辑，锁的是推荐首套则仍是推荐首套；今天锁定态消失、反馈/入口恢复；snack「已解锁」。
- **重置校准**：确认框副文新增「今天的手动搭配会清除，回到推荐首套」；确认 = `resetCalibration()` + `clearManual(now)` + invalidate `manualOutfitProvider`（今天回推荐首套）；取消无副作用；锁定也可重置（清校准+手动，不动锁定快照）。
- **删除孤儿组件（D3）**：`lib/features/laundry/laundry_basket_button.dart` 已删除；对应 1 条测试（含 `_BasketDragHost`）与 import/头注释同步；`lib`/`test` 引用 0；README/DESIGN 历史段保持原样，0.5.1 节注明已删。
- **不变量**：`lib/domain/**`、`lib/data/**`、schema v10、`pubspec.lock`、依赖、OCR/解析、通知、算法 0 改动；测试 **1343 全绿**（1341 −1 删除 + 3 新增）；analyze 干净；OCR 18 张/221 行 0 差异；APK 与真机证据见交付。

*更新记录：2026-12-22 初版（R20）；2026-12-24 R23；2026-12-26 R26；2026-12-27 R27+R28A；2026-12-29 R28 阶段二 2B：重写为 Mochi 默认（五 Tab、Unipage Icons、2A 六项、§5 拍板、文案 A），旧 B/Phosphor 转历史；**2026-12-30 R30：显示名 Unipage（暂定）/一页校园、kicker 去重、换个方案=当日手动、解锁保留、重置清手动、删 LaundryBasketButton**。*
