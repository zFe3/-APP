# DESIGN.md — 学生每日总览 视觉与交互规则（R23 起 · B 晨光青绿；R26/R27/R28 增补）

> 给下一个改 UI 的 agent/人：动 UI 前先读这一页、`docs/ui/motion-decisions.md`、`docs/ui/r23-candidates.md`（W1 候选与 §11 落地对照）、`docs/ui/r23-icon-map.md`（Phosphor 映射与 W3 执行结果）、`docs/ui/r23-guide-motion.md`（R23 引导动效决策记录；R26 现行规则以本文件与 `docs/开发日志.md` 顶部 R26 条目为准）。
> 规则来源：用户 2026-12-21「仿照大厂 APP 做 UI 改良优化」+ 2026-12-22「用 emilkowalski/skills 做一次尝试，不满意要能回档」；R20 默认拍板「克制工具型大厂风、断言默认不改、0.4.0+50」；R21 新手引导/帮助/城市精简。**R23（2026-12-23/24，`0.4.3+53`）**：用户拍板 **B 晨光青绿** + **Phosphor 图标 P1 自嵌** + **引导动效**；只动视觉/图标/引导动效，不改业务/算法/schema（仍 v10）/状态机/页面结构/文案/Key；无新 pub 依赖（`pubspec.lock` 未变，仅新增字体资产）；不 push/tag/release。**R26（2026-12-26，`0.4.6+56`，已发布 v0.4.6）**：体验快修——反馈校准（正好零写入 / 数值 / 重置校准 / 同日同城护栏）、引导本体高亮（去 200ms 洞插值）、AppBar 统一（`?` 左上 / 操作右上）、帮助与引导文案同步（R29 课表口径）；不改穿搭公式 / 引擎 / 通知 / 课表 / 待办 / 洗衣 / 锁定 / 专注等业务，schema 仍 v10；反馈校准、AppBar 布局与帮助/引导文案按批准调整，既有 Key / Tooltip / 点击行为 / 按钮类型契约保持；无新依赖（`pubspec.lock` 未变）；OCR / 切块 / 解析 0 改动；不 push/tag/release。**R27（2026-12-27，`0.4.7+57`，已发布 v0.4.7）**：试衣间三栏重做（左模型 / 中已穿清单 + 空槽行 / 右衣柜门+子衣柜 / 选中拎起）+ 穿衣标准 −0.06 clo；发布前小修：空槽行去掉行首 `+` 图标（只保留「＋槽名」+「空」，构建 commit `0c4cb64`）；不改其它业务、schema 仍 v10、`pubspec.lock` 未变；已发布（2026-12-27；tag `v0.4.7` → `0c4cb64`）。**R28 阶段一（2026-12-27，`0.4.8+58`，已发布 v0.4.8）**：试衣间内置 `acc-*` 配件纳入可拖穿脱（右栏子衣柜合并真实件 + 内置候选；中列内置行可拖回衣柜；`acc-cap`/`acc-sunglasses` 可选不参与保暖；同品类压制只计参与保暖真实件 `thermalR>0`）；不改其它业务/schema/公式；R28 阶段二（UI 彻底改版/定制图标/样张）另令。每条规则后的 *Why* 若标「推断」= 本轮按原则推导；用户明确纠正后以用户原话为准并更新本文件。
> 机器能查的规则已做成测试：`test/design_tokens_test.dart`（对比度、曲线、时长、标尺）、`test/app_theme_test.dart`（亮/暗主题）、`test/theme_bundle_test.dart`（主题包结构，6 条）、`test/app_components_test.dart` / `test/app_motion_test.dart`、`test/phosphor_icons_test.dart`（图标 7 条）、`test/guide_motion_test.dart`（引导动效 6 条；R26-01 改写其中 1 条为直切）/ `test/guide_patch_test.dart`（R21 行为 10 条）、`test/guide_target_highlight_test.dart`（R26 本体高亮 15 条）、`test/appbar_help_layout_test.dart`（R26 AppBar 与文案 14 条）、`test/outfit_calibration_test.dart`（R26 反馈校准 26 条）。

## Surfaces（窗口 / 卡片 / 内容三层）

- **页面画布 = `colorScheme.surface`（亮 `#F2F7F3` / 暗 `#0C1412`）；卡片 = 亮 `#FFFFFF` / 暗 `#141F1C`（`surfaceContainerLowest`）；卡内胶囊/输入/压凹块 = 薄荷灰 `sunken`（亮 `#E5F0E9` / 暗 `#1B2B26`，`surfaceContainer`）。** 三层显式给值，不用 M3 动态染色。*Why：B 晨光青绿＝淡薄荷画布 → 纯白卡 → 薄荷灰压凹；清晨干净透气。*
- **卡片统一 `AppCard`**：圆角 **20**、1px `outlineVariant` 描边、亮色一组两层软影（`0 6px 20px rgba(16,35,30,.08)` + `0 1px 2px rgba(16,35,30,.04)`）、暗色**仅描边无影**、elevation 0；不再裸用 `Card`。**`AppCard` 的圆角/阴影/描边从 `AppThemeTokens` 读取**（`radii` / `cardShadows` / `shapes.cardRadius`），不得写死 16/20。可点卡片用 `AppCard(onTap:)`（自带 0.985 按压反馈），不再在卡内再套一层 `InkWell`。*Why：一个卡片组件 = 一致的层级与按压手感；亮色软影提层次，暗色影不可见所以用描边；主题包化后组件跟着包走。*
- **列表页行卡也走 `AppCard`**（W3）：衣柜每件衣物/鞋一行卡（左软底图标块 + 名称/属性 + 尾菜单）、脏衣篓每件一行卡（左图标块 + 名称/明细 + 状态徽标 + 动作行）、待办每行一卡；行卡之间距 8、卡内 12–16，保持紧凑（脏衣篓 420×1200 内全部动作不需滚动可点；待办行 ≤88dp）。*Why：卡片是统一的「可读信息单元」；同时给动作留出稳定触控区。*
- **整页空态**：`EmptyState` 居中（图标圆 + 标题 + 说明 + 主/次动作）；行内/卡内空提示用 `compact` 或纯文字，不撑高。*Why：空态是引导不是主角。*
- **不再新增页面级阴影/渐变/毛玻璃/新拟态/纹理**；B 只有一组两层柔影，不做多层重影。*Why：克制；性能与一致性。*
- 背景装饰、**插画（`OutfitMannequin` / 试衣间 `FittingMannequin`）保持现有绘制与配色**；人体模型/试衣间层色与课表内容色（7 色板）属于衣物/课程识别信息，**不随主题改**。*Why：颜色代表衣服与课程，改了会误读；R23 只换皮肤，不重画插画。*

## Color

- **品牌色 `#D2503C` 是 seed / 装饰 / 品牌印记，不再当主交互色**（on 画布 3.91 / on 卡片 4.24，只够大字/装饰）；B 里由「暖签名」`secondary` 承载品牌温度（亮 `#B8432F`、暗 `#FF9A84`；on 卡片 5.41 / 8.22）。不要用 `#D2503C` 直接做正文/小字/按钮底。*Why：用户选定 B；品牌红延续成暖色签名，可读性优先。*
- **B 主色 = 青绿**：`primary` 亮 `#0E6E63`（on 卡片 6.12、白字 6.12）/ 暗 `#7BD6BF`（on 卡片 9.83、onPrimary `#04382F` 7.58）；`primaryContainer` 亮 `#D2EFE7` / 暗 `#145046`，字 `onPrimaryContainer` 亮 `#073B34` / 暗 `#C7F4E8`。主操作/链接/选中/激活/待办/专注/引导进度走 `primary`。*Why：B 的主识别色；容器浅薄荷块用于选中胶囊、图标底、提示。*
- **暖签名 `secondary`**：亮 `#B8432F` / 暗 `#FF9A84`；容器 `#FBE3DC` / `#5A2016`，字 `#47150C` / `#FFDAD2`。设计角色是锁定/换装/脏衣篓/手动这类「品牌温度」落点；**实装落点**：`AppBadgeTone.brand`（手动、晾晒倒计时、锁定/试衣间锁定徽标等）、**锁定按钮**（未锁 `secondary` / 锁定态 `secondaryContainer` + `onSecondaryContainer`）、**脏衣篓入口**（默认 `secondaryContainer` + `onSecondaryContainer`，拖入高亮 `secondary` 实底 + `onSecondary`）、**穿搭卡头 `t-shirt` 图标**、**人形「已锁定」锁标**、试衣间暖色强调（`secondary`/`secondaryContainer`）与试衣间/人形头部、配件层色；**换装按钮、主操作、待办、专注仍为 `primary` 青绿**（与 B 样张一致）。*Why：暖签名做锁定/脏衣篓/穿搭卡头/手动等「品牌温度」落点，青绿做主操作；两者分工清晰、不牺牲可读性。*
- **第三色 `tertiary`（琥珀）**：亮 `#8F5E00` / 暗 `#F0C36A`；容器 `#FBF0CE` / `#45330D`，字 `#3F2C00` / `#FFE7B8`。用于天气太阳/提醒/次级暖强调；不替代 warning（warning 是语义状态）。*Why：B 的「青绿为底、暖橘点睛」；太阳与提醒是暖色语义。*
- **语义色**走 `AppSemanticColors.of(context)`（success / warning / danger / info 各带 `Container` / `onContainer`），页面不写死红/绿/黄/粉：

  | 语义 | 亮：文字 / 容器 / 容器字 | 暗：文字 / 容器 / 容器字 |
  |---|---|---|
  | success | `#2E6F45` / `#DFF0E3` / `#12351D` | `#8BD59B` / `#1E3B28` / `#CBEFD4` |
  | warning | `#8A5A00` / `#F8ECCB` / `#3D2A00` | `#F0C36A` / `#45330D` / `#FFE7B8` |
  | danger | `#B3261E` / `#FBE7E5` / `#410E0B` | `#FF9A90` / `#4A1512` / `#FFDAD6` |
  | info | `#25618C` / `#E0EDF8` / `#0B2940` | `#9CC9F0` / `#14354E` / `#D5E8FF` |

  成功=绿、警告=琥珀、危险=红、信息=蓝；**待洗/逾期/高优先级用 danger/warning；中性标签用 sunken + onSurfaceVariant；主操作/选中/链接/待办/专注/换装用 primary；锁定、脏衣篓、穿搭卡头、手动/晾晒等品牌强调用暖签名**。*Why：语义固定；暖签名与 danger 红分开用（暖签名不表示错误）。*
- **关键词表（亮 / 暗）**：

  | 角色 | 亮 | 暗 |
  |---|---|---|
  | canvas | `#F2F7F3` | `#0C1412` |
  | card（`surfaceContainerLowest`） | `#FFFFFF` | `#141F1C` |
  | sunken（`surfaceContainer`） | `#E5F0E9` | `#1B2B26` |
  | on / onVariant | `#10231E` / `#486056` | `#E9F3EE` / `#B1C6BB` |
  | outline / outlineVariant | `#7B9186` / `#CFE0D6` | `#7D9489` / `#2A3C35` |
  | primary / onPrimary | `#0E6E63` / `#FFFFFF` | `#7BD6BF` / `#04382F` |
  | primaryContainer / on | `#D2EFE7` / `#073B34` | `#145046` / `#C7F4E8` |
  | secondary / on | `#B8432F` / `#FFFFFF` | `#FF9A84` / `#3F0E06` |
  | secondaryContainer / on | `#FBE3DC` / `#47150C` | `#5A2016` / `#FFDAD2` |
  | tertiary / on | `#8F5E00` / `#FFFFFF` | `#F0C36A` / `#3D2A00` |
  | tertiaryContainer / on | `#FBF0CE` / `#3F2C00` | `#45330D` / `#FFE7B8` |

  完整 31 token 与候选 A/C 色板见 `docs/ui/r23-candidates.md` 附录 A；实装以 `AppThemeBundles.freshMorningTeal` 为准（与附录 B 一致）。
- **对比度（实测）**：正文 on 画布/卡片 **15.12 / 16.39**；次文 **6.28 / 6.81**；主按钮文字 **6.12**；控件描边 **3.11 / 3.37**；暗色正文 **16.47 / 14.91**、主按钮文字 **7.58**。**规则：正文/次文/容器文字 ≥ 4.5:1，控件描边/图标 ≥ 3:1**；`design_tokens_test` 逐对断言（含语义色），改色必须同时改 tokens、测试与本表。*Why：可读性是硬线，不靠肉眼。*
- 课程块 7 色板（`timetable_page.dart`）是“同一门课永远同色”的识别信息，**不改成品牌色/主题色**；深色主题沿用现有 HSV 适配。*Why：颜色在课表里是数据，不是装饰。*
- 主题包之外**不新增独立色板/自定义主题**；后续多主题只加 `AppThemeBundle`（见「主题包结构」）。*Why：颜色只能有一个来源，避免页面各自漂移。*

## Typography

- **中文系统字体（不下载/不引入中文字体包）**；字阶只在 `AppTypography.textTheme(scheme, [type])` 里按 `AppTypeSpec` 生成（默认 B）：
  - `displayMedium 46/w700/1.05`（体感大数字；`displayLarge 48`、`displaySmall 34` 备用）
  - `titleLarge 20/w700`（AppBar 页面标题；**保持 20，不放大**，避免 360dp 下右侧 4 个动作 + 长城市名挤压（R26 起 `?` 在左，不再挤占右侧））
  - `titleMedium 16/w600/1.35`（令牌值，**保持 16**）；**卡头 18/700 由 `SectionHeader` 组件级使用 `type.sectionTitle`**，不放大 `titleMedium`
  - `bodyMedium 15/w400/1.55`（正文/列表/说明；`bodyLarge 15/1.5` 备用）
  - `bodySmall 13/w400/1.4`（次要/说明，默认 `onSurfaceVariant`）
  - `labelLarge 13.5/w600/1.35`（按钮）；`labelMedium 12.5/w600/1.35`（胶囊/标签）；`labelSmall 12/w500/1.4`（辅助标注/眉题）；**`AppBadge` 12/700**（组件级，圆角 pill）
- 字重只用 400/500/600/700；标题略松行高（1.25–1.3）、正文 1.55；数字 tabular；中文不加大字距（标签可 +0.1–0.2）；不做斜体/全大写中文。*Why：B 的编辑节奏：大号体感 + 18 卡头 + 15 正文；系统 sans 靠字阶/字重/留白。*
- **页面标题用 `AppBar` 的 `titleLarge`；卡片标题用 `SectionHeader`（18/700）；正文不用 `fontSize` 手写**（例外：专注计时 72、课表块 11/9.5、人体模型内文字、引导卡正文行高 1.45 的矮屏适配）。*Why：一套字阶就够；手写字号会各自漂移。*
- 说明/脚注统一 `bodySmall`（`onSurfaceVariant`）；关键数字（体感温度、计时）才用 display 级。*Why：主次分明。*
- 长文本中文可换行，不要用 `maxLines: 1` 截断关键信息（标题除外）。*Why：信息完整优先。*

## Spacing & layout

- 间距只用 `AppSpacing`：4 / 8 / 12 / 16 / 20 / 24（**R23 不改间距标尺**）；页面左右 16；卡内 16（首页主卡 20）；大分区 24；卡间距 12（列表卡 8）。*Why：统一节奏，避免 6/10/18 等野值。*
- 圆角只用 B 标尺：**8（sm：文本按钮/小元素）/ 14（md：按钮/输入/内嵌面板）/ 20（lg：卡片/Dialog）/ 24（xl：大卡/占位）/ 28（sheet：底部弹层顶/引导卡）/ 999（pill：胶囊/徽标）**。组件级映射：卡片 20、按钮 14、输入 14、胶囊/徽标 999、弹层 28、Dialog 20、FAB 20、文本按钮 8、列表项 14。**页面/组件圆角读 `AppThemeTokens.of(context).radii` / `shapes`**（R23 已把 16 个文件、32 处圆角 token 化）；`AppRadius.*` 是默认包 B 的兼容常量。*Why：B 更圆更软；统一由主题包提供，避免页面写死。*
- 触控目标 ≥ 44×44；表单底部留 96（列表/FAB/键盘安全区）。*Why：手势技能 touch checklist；真机好点。*
- **微距例外（允许，不要扩散）**：`AppBadge` 纵向内边距 2（12/700 小字保持 ~18–20dp 高）；`SectionHeader` 标题与副标题 2；`EmptyState` 整页 padding 32（=2×16，空态呼吸感）；专注计时 72、课表块 11/9.5、人体模型内文字；`AppSpacing.xs` 用于图标与文字 4px 间隙；**引导卡**：上下内边距 12（`lg→md`）、两处组间距 8（`md→sm`）、正文行高 1.45（抵消 15 字号增高，保住 R21 320×480 矮屏「空态入口可滚到卡片上方」的几何余量）。其余新增间距/圆角一律走标尺。*Why：强塞 4/8 会让徽标/空态变形；把例外写清楚，避免下次又发明新野值；引导卡例外是 R21 矮屏回归的生产侧适配（未改测试）。*
- 首页节奏固定：**天气卡 → 今天穿什么（PE 选择 + 模型 + 明细 + 锁定/篮子）→ 待办卡 → 专注卡**（R23 **不改顺序/结构**）。基准信息（天气/温度/穿搭）先给，行动（待办/专注）在后。*Why：用户 R20 计划；晨报第一屏先看“今天什么天气、穿什么”。*
- 首页卡片标题/操作对齐：左标题 + 右徽标/操作（锁、篮、查看全部）；PE 选择器紧跟天气卡、三枚 `ChoiceChip`（B 为 pill）同一行（窄屏可换行但不能图标孤行）。*Why：PE 影响“今天穿什么”；测试把「今天没体育课」当拖拽落点。*
- 设置页分组固定：**城市与定位 / 提醒 / 课表 / 天气源 / 使用贴士 / 帮助 / 关于**（R20 W3 原 6 组；R21 在「使用贴士」之后新增「帮助」组：**新手引导**（重放，不写库）+ **使用帮助**（帮助中心），原「使用贴士」仍为第 5 组静态卡、不改名）。页面用 `SingleChildScrollView + Column`（不懒加载，保证 800×600 下输入框/状态文案可命中）；底部保存栏固定、不挪进滚动区；「使用贴士/关于」是纯静态卡：无 Key、无点击、不显示版本号、不引依赖；「帮助」组是唯一可点的入口卡。*Why：用户 12-22 拍板 6 组 + R21 要求「使用贴士」组之后放新手引导/使用帮助；入口可预期、不抢命名。*
- 首页两级节奏：AppBar（左 `?` + 城市标题 + 右 4 个入口；R26）→ 天气卡 → PE 选择器（紧凑一行）→ 穿搭卡（标题/锁定 → 脏衣篓入口 → 天气行 + 适配徽标 → 人形 → 提示/明细/穿脱 → 换一套/调整衣柜 → 反馈条）→ 待办卡 → 专注卡 → 免责声明。*Why：先看天气与穿搭，再处理待办和专注；PE 与穿搭紧邻。*
- 锁标记只留两处：**卡头「已锁定」按钮 + 人形锁徽标**；锁定提示条只留文字与浅底。（R22 起旧长按换装面板退役、改为试衣间；原「换装面板说明 3 行收 1 行」的约束随旧面板退役，试衣间顶部只留「定位：…」一行。）*Why：同一语义不重复三次；操作前少读两行（用户 12-22 小修）。*
- **R23 不改布局/页面结构**；B 字号增高只通过上述微距例外与引导卡适配消化；320×480 / 420×1200 的 R20/R21 断言保持通过。*Why：换肤不重排。*

## 主题包结构（R23 新增）

> 目的：把「一套风格」做成数据（bundle/spec），组件与页面只从 `Theme` / `ThemeExtension` 取值，后续加第二套主题不必再翻页面。**本轮只注册 B，不做切换 UI、不做 `theme_id` 存储**。

- **数据层（`lib/app/design_tokens.dart`）**
  - `AppRadii`：主题包的圆角（B：8 / 14 / 20 / 24 / 28 / 999）。
  - `AppShadowSpec`：主题包的阴影规范（B 亮色一组两层软影；暗色空列表）。
  - `AppTypeSpec`：主题包的字阶字号（B：`displayMedium 46`、`sectionTitle 18`、`bodyMedium 15`、`labelLarge 13.5`、`labelMedium 12.5`、`labelSmall 12` 等；字重/行高统一在 `AppTypography`）。
  - `AppComponentShapes`：主题包的组件圆角/描边（卡片 20、按钮 14、文本按钮 8、胶囊 999、输入 14、Dialog 20、弹层 28、FAB 20、徽标 999、卡片描边 1）。
  - `AppThemeSpec`：一个主题包在某个亮度下的完整规格 = `brightness` + `ColorScheme` + `AppSemanticColors` + `AppRadii` + `cardShadows` + `AppTypeSpec` + `AppComponentShapes`。
  - `AppThemeBundle`：`id` / `name` + 亮/暗两份 `AppThemeSpec`（`specFor(brightness)`）。
  - `AppThemeBundles`：主题包注册表；当前只有 `freshMorningTeal`（`id: 'fresh-morning-teal'`，名「晨光青绿」）并设为 `defaultBundle`。
  - `AppThemeTokens`（`ThemeExtension`）：`bundleId` + 上述全部规格；`AppThemeTokens.of(context)` 读取，没有挂扩展的裸 `MaterialApp`（单测等）回退默认包 B。
- **组装层（`lib/app/app_theme.dart`）**
  - `AppTheme.build(bundle, brightness)`：唯一入口——由 `bundle.specFor(brightness)` 生成 `ThemeData`（`colorScheme`、`textTheme`、AppBar/Card/FilledButton/OutlinedButton/TextButton/Input/Chip/Dialog/BottomSheet/SnackBar/ListTile/Divider/Tooltip/FAB 等）并挂 `extensions: [semantic, AppThemeTokens]`。
  - `AppTheme.light()` / `AppTheme.dark()` / `AppTheme.of(brightness)`：默认包 B（`AppThemeBundles.defaultBundle`）。
  - **只注册 B**：无主题切换入口、无 `theme_id` 持久化、无多包 UI；`app.dart` 仍走 `AppTheme.light()/dark()`。
- **消费层**
  - 组件/页面取色：`Theme.of(context).colorScheme` / `AppSemanticColors.of(context)`；取圆角/阴影/字阶/组件形态：`AppThemeTokens.of(context)`（`radii`、`cardShadows`、`typeScale`、`shapes`）。
  - `AppCard` 读 tokens 的圆角/阴影/描边；`AppBadge` 读 `badgeRadius` + `labelSmall`（12/700，`brand` = 暖签名）；`SectionHeader` 读 `sectionTitle`（18/700）；`AppSnackBar` 反色深青绿底 + 语义图标；`AppHelpButton`/`EmptyState` 随主题。
  - `lib/features/**` 16 个文件的 32 处圆角改读 `AppThemeTokens.of(context).radii.*`；插画/人形/课表内容色未动。
  - **spacing / motion 仍是静态标尺**（`AppSpacing` / `AppMotion`，`docs/ui/motion-decisions.md` 的 emil 规则），不进主题包——换主题不改变节奏与动效物理。
  - **兼容常量**：`AppColors`（B 亮/暗色板 + `brand`）、`AppRadius`、`AppShadows`、`AppSemanticColors`、`AppTypography` 保留为**默认包 B** 的兼容常量/旧引用与测试对照；新代码优先走 `Theme` / `AppThemeTokens`。`AppColors.colorScheme(brightness)` 返回默认包 B 的 `ColorScheme`。
- **后续加主题包的步骤与约束**
  1. 在 `design_tokens.dart` 增补该包的 `AppRadii`、`AppShadowSpec`、`AppTypeSpec`、`AppComponentShapes` 与亮/暗 `AppThemeSpec`（含完整 `ColorScheme` + `AppSemanticColors`）；所有正文/次文/容器对比度 ≥ 4.5:1、描边 ≥ 3:1；暗色不靠阴影分层，靠描边 + 明度。
  2. 在 `AppThemeBundles` 注册 `AppThemeBundle`；如需默认包切换，再改 `defaultBundle`（这属于产品决策，本轮不做）。
  3. 若未来做切换 UI/存储：必须另立任务与 schema 决策；不得在页面里偷偷读写 `theme_id`。
  4. 新增/调整包后：`theme_bundle_test`、`design_tokens_test`、`app_theme_test` 与全量测试通过；亮/暗真机各看一遍。
  5. **硬约束**：组件/页面只从 `Theme` / `AppThemeTokens` 取色/圆角/阴影/字阶；不新增页面级 `Color(0x…)` / 圆角常量；不引入动态取色/在线字体；图标家族全局统一（Phosphor），不按主题换图标包。
  *Why：B 换肤时把所有视觉数据收进 bundle/spec，避免页面写死；本轮只加 B 但把接口留好，后续扩展不破坏现有组件与测试。*

## 图标（Phosphor · P1 自嵌）

> 取代 R20 的「Material `Icons.*` 为主、不引第三方图标包」规则。R23 W3 已全量替换（commit `4f4cf52`）；映射与执行结果见 `docs/ui/r23-icon-map.md`。

- **字体资产**：`assets/fonts/Phosphor-Regular.ttf`（488,636 B）+ `Phosphor-Fill.ttf`（449,252 B）+ `Phosphor-LICENSE.txt`（MIT + 来源）；`pubspec.yaml` 只新增 `assets`（LICENSE）与两个 `fonts` family（`PhosphorRegular` / `PhosphorFill`，weight 400）；**不引 `phosphor_flutter` / `phosphor_icons` / `phosphoricons_flutter` 等三方包**，`pubspec.lock` 未变。*Why：Flutter 3.50 的 `IconData` 已是 `final class`，`phosphor_flutter 2.1.0` 的 `extends IconData` 不能编译；已拍板 P1 自嵌——无三方包、只声明两套字体，图标树摇后包体增量很小。*
- **const 表**：`lib/app/icons/phosphor_icons.dart` —— `@staticIconProvider`；`PhosphorRegular` / `PhosphorFill` 各 **103** 个 `static const IconData`（共 206）；码点来自 Phosphor 2.1.0 包内 `codepoints.json`；全部 `matchTextDirection: true`；生成脚本在仓库外 `E:\dev\_tools\r23_w2\gen_phosphor_icons.py`（表头注明来源与用法，勿手改）。*Why：const 表是 release 图标树摇的前提；生成表避免手抄码点错。*
- **用法硬规则**
  - **只引用 const 成员**：`Icon(PhosphorRegular.house)` / `PhosphorFill.lock` / `icon: PhosphorRegular.gear`；**禁止**运行时 `IconData(codePoint, ...)`、运行时 name→code 映射或动态 helper（release 图标树摇会报 `Avoid non-constant invocations of IconData`）。
  - **Regular 默认**（描边）；**Fill 仅用于**选中/激活/锁定/完成/主操作（FAB `plus`、`play`/`pause`、`check`、`lock`）/危险/成功/警告状态与 SnackBar 语义图标（全 App 20 处：`PhosphorFill.info/checkCircle/warning/xCircle/lock/play/pause/pauseCircle/plus/check/sealCheck` 等）；不整页 Fill。
  - **不与 Material `Icons.*` 混用**；`lib/` 已无 `Icons.*`（`phosphor_icons_test` 守卫；生成表头注释里的 “Phosphor Icons.” 不算）；新增/替换图标只能从 const 表取。
  - **尺寸**：`AppSizes.iconSm=16` / `iconMd=20` / `iconLg=24`；AppBar 24、按钮内 18–20、空态 22/26、徽标/SnackBar 16–18；不新增随机尺寸。
  - **颜色**：普通 `onSurfaceVariant` / `onSurface`；主操作/激活/链接 `primary`；选中/主操作 `primary`；锁定/已锁定锁标用暖签名 `secondary`/`secondaryContainer`（容器内 `onSecondaryContainer`）；成功 `success`、警告 `warning`、危险/失败 `danger`、信息 `info`；SnackBar 反色底用 `onInverseSurface` + 对应语义色（`AppSemanticColors.dark` 的语义图标）；**图标对比 ≥ 3:1**；不写死色值。
  - **按语境拆分**：衣柜/入口 `coat-hanger`、今天穿什么/上身/换装 `t-shirt`；雪 `cloud-snow` / 保暖层 `snowflake` / 外层 `coat-hanger`；脏衣篓 `basket` / 洗衣 `washing-machine`；`error_outline` → `warning` / `x-circle` / `warning-circle`；`inventory_2` → `tray` / `archive` 等。110 个旧图标 → 94 个 Phosphor 名，全部有映射；见 `docs/ui/r23-icon-map.md` 与 `E:\dev\_tools\r23_w2\icon_replacement_plan.md`（执行以 `icon_replacement.json` 为准）。
  - **AppBar 契约（R26 起；取代 R23「AppBar 末尾 `?`」）**：7 个有帮助页面统一用 `AppPageAppBar`——`?` 固定左上、操作仍在右上。根页 / 直接 pump（`ModalRoute.canPop != true`）：`leading` 仅 `AppHelpButton`（`leadingWidth` 56，不画返回键）；二级页 push 后：`leading` = 返回键 + `?` 并排（`leadingWidth` 96；返回键最左、`?` 紧随；各 48×48 热区）。首页右侧仍恰 4 个 `IconButton`（顺序 衣柜→刷新天气→待办→设置）、课表右侧仍恰 2 个（`import-action` 导入→清空），其余二级页 actions 为空；帮助入口仍**不是** `IconButton`、key `app-help-button`、Tooltip「怎么用」、48×48；返回键为 Phosphor `arrowLeft` + 本地化 Tooltip（测试 `Back` / 中文 App「返回」）+ `maybePop`；所有既有 Key / Tooltip / 点击行为 / 按钮类型不变（试衣间 / 校对页 / 帮助中心 / 首启 / 编辑面板 / 对话框不在此列）。*Why：`?` 统一在左上、操作在右上符合大厂阅读路径；根页能放下 4 个动作，二级页用 96 宽并排返回与帮助；不改 Key / 计数契约，既有测试稳定。*
- **验证与包体**：`phosphor_icons_test` 7 条（代表性码点/家族、Regular=Fill 同码点不同家族、206 常量、无 `Icons.`、无三方包、字体资产与 MIT、关键语义映射）；W3 授权断言 27 条（`app_components` 9、`help_empty_states` 6、`todo_focus_r20` 1、`weather_card_weather_now` 10、`home_laundry_drag` 1）改 Phosphor 常量，其余既有断言 0 改动；`Icons.*` 归零守卫在 `phosphor_icons_test`。APK 字体树摇：Regular 488,636→26,132 B、Fill 449,252→2,780 B；APK 内两字体 + LICENSE 1,705 B、MaterialIcons 2,408 B、CupertinoIcons 844 B；`FontManifest.json` 含 `PhosphorRegular`/`PhosphorFill`。*Why：自嵌既要把包体压下去（树摇），也要有测试防回归（映射、许可、零 Material 残留）。*

## 引导高亮与动效（R23 W4 → R26 W2 本体高亮）

> 完整决策、边界、测试与未做项见 `docs/ui/r23-guide-motion.md`（R23 历史）与 `docs/开发日志.md` 顶部 R26 条目（R26 现行）；此处只留硬规则。R21 的可滚/洞跟随/避让/吞返回行为必须保持。**R23 历史**：`_AnimatedSpotlight` 的 200ms 洞矩形插值已在 R26 W2 移除（记录保留在 `docs/ui/r23-guide-motion.md` 与开发日志；现行规则以 R26 为准）。

- **高亮洞（R26 起）**：删 `_AnimatedSpotlight` 与 200ms 洞插值/追踪；`holes` 每帧直取当前锚点（首帧即新矩形、无中间态、结束不排帧），`GuideSpotlightPainter.holes` 语义不变（当前帧要高亮的目标矩形，屏幕坐标；空 = 整屏遮罩；多个 = 多洞）；滚动中不做任何过渡，洞始终就是当前帧的 `holes`。*Why：R26 按「高亮画在目标本体上、滚动无延迟」执行；旧 200ms 插值会让高亮滞后于目标。*
- **本体高亮（R26 起）**：洞外 `scheme.scrim@0.64` 静态压暗并挖洞（`Path.combine(difference)`；洞内不压暗、不再叠 64% 黑）；洞内叠 `primary@0.10` 极低透明度提亮；主色 `primary@0.40` 外发光（笔宽 6、`MaskFilter.blur` σ4）；本体 `primary` 2.25 实线描边；圆角 `tokens.radii.lg` 20；引导卡阴影 `scheme.shadow@0.4`。高亮色只由 `scheme.primary` 派生（亮/暗主题自动跟随，无写死色值）；`GuideSpotlightPainter` 一次性静态绘制，`shouldRepaint` 只由洞 / 遮罩 / 描边 / 圆角变化决定。*Why：先让眼睛看到「就是这一块」，描边 + 提亮 + 柔光比单纯压暗更明确，又不遮住目标内容。*
- **宿主补帧与 1 帧边界（R26 起）**：`_tick` 在锚点矩形变化 `setState` 后补 `_scheduleMeasureFrame()`（persistent frame callback 阶段 `setState` 不会自己排帧；补一帧确认，下一帧不变即停）；滚动中洞最多滞后 1 帧测量（约 16ms），停止后精确=锚点；空闲不排帧（`pumpAndSettle` 可结束）。*Why：R21 每帧测量保留，但末帧不能停上一帧；只补必要的一帧，不引入常驻动画。*
- **R23 历史（已由 R26 取代，不删记录）**：`_AnimatedSpotlight`（`AnimationController` 200ms `AppMotion.easeOut`）在**同数量、非空、非减弱动效**时做矩形插值；滚动中每次更新从**当前显示值**续到新值，停止后 200ms 内收敛，动画结束不再排帧（空闲可 `pumpAndSettle`）；**首帧 / 空列表 / 数量变化（单洞↔多洞）/ 减弱动效 → 直切**（保住 R21「单帧测量即最新洞」断言与跟手手感）；同长多洞按逐洞插值。*Why（R23 当时）：滚动与换锚点时洞不跳变；R26 因「本体高亮」去掉了洞插值。*
- **卡片/进度**：步骤切换时新内容 `AppReveal`（淡入 + 4px 上移，200ms；`ValueKey('guide-card-enter-$step')`）；进度胶囊 160ms 淡入 + 2px 上移（`AppMotion.fast`）；**旧内容不保留第二份、不重复 Key**；离开不加重动画（快于进入）。*Why：状态/步骤切换防跳变；同一 Key 不双实例。*
- **按压**：跳过/上一步/下一步包 `PressScale`（0.97 / 120ms `easeOut`；减弱动效不缩放；不拦点击、不拖住回调）。*Why：按钮按压必须响应；不改按钮类型/Key/文案。*
- **减弱动效**（`MediaQuery.disableAnimations`）：洞直切；卡片/进度只留 120ms 淡入、**无位移/无缩放**；`PressScale` 不缩放。*Why：减弱 ≠ 零，但不能让人晕。*
- **视觉走 B tokens**：引导卡 `surfaceContainerLowest`、顶部圆角 `radii.sheet` 28、进度 pill 999、主色青绿、洞描边 / 光晕 / 提亮走 `scheme.primary`（R26 本体高亮参数见上；洞圆角 `radii.lg` 20）；R21 矮屏适配见 Spacing 例外。*Why：引导属于 B 皮肤。*
- **护栏与测试**：5 步内容 / 顺序 / 锚点不变（R26 仅同步第 5 步正文）；R21 行为（可滚、洞逐帧跟随、目标避让卡片、吞系统返回键）不退化；`guide_patch_test` 10/10、`guide_state_test` / `guide_flow_test` 既有断言 0 改动；`guide_motion_test` 6 条（R26-01 授权把旧 200ms 插值 1 条改写为零延迟直切；其余 5 条保留）；新增 `guide_target_highlight_test` 15 条（零延迟直切 / 减弱动效与结构保留 / `GuideSpotlightPainter` 本体高亮语义 / 亮暗像素探针 / 全 App 集成滚动至多滞后 1 帧）。**未做**：离开动画、视差、循环/呼吸、进度数字滚动。*Why：引导是首次/重放场景；性能与 R21 手感优先。*

## Motion

完整决策表与不该动清单见 `docs/ui/motion-decisions.md`；此处只留硬规则（**R23 未改 `AppMotion` 曲线/时长，引导动效沿用同一套；R26 亦未改 `AppMotion` 曲线/时长，仅移除引导洞 200ms 插值**）：

- **100+/天的操作一律不动画**：待办勾选/增删、设置开关/输入、周次切换、课表格点、滚动、专注计时数字、返回、AppBar 图标。*Why：高频操作要即时（emil 频率分档）。*
- **按压反馈**：按钮 `scale(0.97)`、整卡 `scale(0.985)`、120ms `easeOut`（`PressScale`/`AppCard`）；保留 Material 水波纹。*Why：界面要“听到”按下。*
- **入场**：禁止 `scale(0)`；从 `0.96` + `opacity 0` 起，200ms `easeOut`；状态切换/结果提示用 `AppStateChange` / `AppReveal`；离开立即或 140ms 内（快于进入）。*Why：emil；防止跳变。*
- **底部弹层**：`showAppBottomSheet`（从底边滑入 280ms `easeDrawer`，关闭 140ms `easeOut`）+ `AppBottomSheet`（圆角 28、拖拽条、标题）；不做居中缩放。*Why：空间一致；弹层从触发方向来。*
- **曲线**：进入/退出/按压 `Cubic(0.23,1,0.32,1)`；屏幕内位移 `Cubic(0.77,0,0.175,1)`；抽屉/弹层 `Cubic(0.32,0.72,0,1)`。不用 `ease-in`。*Why：emil 三条曲线。*
- **降级**：`MediaQuery.disableAnimations`（系统「移除动画」）时位移/缩放归零，只留 120ms 透明度/颜色过渡。*Why：减弱动效 ≠ 零，但不能让人晕。*
- **触觉**：锁定/解锁 `lightImpact`、拖拽落点/丢脏衣篓 `mediumImpact`、反馈 chip `selectionClick`，每语义一次、与视觉同帧；其余交互不震动。*Why：震动是语义确认，不是装饰。*
- **换一套**不做整套内容动画；**页面转场**沿用 Android 默认（PredictiveBack/FadeForwards），不自定义。*Why：克制；高频内容切换要即时。*
- **引导（R26 起）**：高亮本体直切（无洞插值；本体高亮参数见「引导高亮与动效」）、卡片/进度 `AppReveal`、按钮 `PressScale`；卡片/进度/按压与减弱动效沿用 R23；细节与边界见「引导高亮与动效」与 `docs/ui/r23-guide-motion.md`（R23 历史）。*Why：引导是少数可给标准动效的场景；仍守 emil 规则。*
- **不做**：循环/呼吸动画、数字滚动、骨架屏闪烁、hover 效果、列表 stagger。`AppStagger` 组件保留但**首页未启用**（CP2 评估后决定「不为了有动效而加」；若复审想要首屏轻微节奏可点名启用，40ms 步进、不阻塞交互）。*Why：`review-animations` 的 Remedial 1 是「删」；工具型 App 宁可少。*
- **试衣间（R27）**：右栏/三列宽度 200ms `easeInOut` 插值（闭门 60dp / 展开 40% / 左 36→34% / 中 26%）；拎起上移 13 画布 px + 放大 1.05 200ms `easeOut`（减弱动效直切）；拖拽兼容高亮只变色、不改几何；成功拖放后直接回 `closed`（不做关栏动画）；不做循环/呼吸/骨架。*Why：三栏重排是空间变化，给一次短过渡即可；拖拽反馈要跟手。*
- **评审记录**：`docs/ui/emil-review.md`（R20 Before/After/Why + 逐层结论：Approve；残留风险仅 `AppStagger` 未启用、减弱动效未在 Android 10 系统开关上实测）；R23 引导动效的 Before/After/Why 与未做项见 `docs/ui/r23-guide-motion.md`。

## Interaction

- 按钮层级：**主 = `FilledButton`；次 = `OutlinedButton`（或 `FilledButton.tonal` 的次主）；文本 = `TextButton`**；同一屏主按钮最多 1 个（首页/弹层各自算）。不要为“统一”改已有按钮的类型（测试会 `tester.widget<FilledButton/OutlinedButton>()`）。*Why：层级清楚；既有契约稳定。*
- 空态统一 `EmptyState`（图标 + 标题 + 说明 + 主/次动作；`compact` 用于行内/卡内）；空态文案与 Key 沿用原句。加载用 `CircularProgressIndicator`/`LinearProgressIndicator`，**不要无限循环的装饰动画**（会让 `pumpAndSettle` 卡死）。*Why：一致 + 测试稳定。*
- 提示统一 `AppSnackBar.show`（悬浮反色胶囊：B 亮色深青绿反色底 + 语义图标 + 3s；错误 4s；暗色用容器反色）；错误给可行动作（重试/去设置）时不加多余文案。
- 底部弹层统一 `showAppBottomSheet` + `AppBottomSheet`（圆角 28）；对话框保持 `AlertDialog`（圆角 20；权限引导/清空/学期设置/自定义时长/城市搜索），不改成弹层。*Why：对话框是“必须决策”，弹层是“补充操作”。*
- 图标：Phosphor **Regular** 为主，**Fill** 仅用于选中/锁定/完成/主操作/危险/成功等强调；**只引用 const 表**；不混用 Material Icons；不引三方图标包。尺寸 16/20/24、语义色走 token。*Why：一套图标家族最干净；P1 自嵌已在 W3 全量替换。*
- 不新增入口/不搬既有入口（衣柜/待办 FAB、课表 AppBar 导入、设置底部保存栏保持原位）。*Why：用户已形成的路径 + 测试。*

## 反馈条与校准（R26）

> 实装在 `lib/features/home/widgets/today_outfit_section.dart`（`_OutfitFeedbackBar`）与 `lib/app/providers.dart`（`OutfitFeedback` / `FeedbackVote`）；测试 `test/outfit_calibration_test.dart` 26 条。

- **chips**：`ActionChip` ×3，顺序 有点冷 / 正好 / 有点热；反馈条旁常显「重置校准」（`TextButton.icon`，key `outfit-feedback-reset`）；锁定态 chips 禁用并显示「已锁定，解锁后可反馈」（`outfit-feedback-locked-hint`），重置仍可点。
- **冷 / 热**：先落当天这套方案并写 `calibration_bins`，**当场按新偏置重算**（可能换套）；提示条（`outfit-feedback-result`）给出本次**实际生效**增量 `after-before`（带符号两位小数）与该温度段累计 `rBias`，到 ±0.45 上限按实际增量（可为 `+0.00`）并标「已达上限」；自动文案 `已记下：有点冷 · 需求偏置 +0.03 clo（本温度段累计 +0.06 clo），已按新偏置重算`；手动文案尾句 `不改当前手动搭配，会用于之后推荐校准`（手动套只写校准、不重算/覆盖手动）。
- **正好 = 零写入**（R26 批复）：不写 DB、不调 `recordFeedback`、不挪偏置、不重算/不换套、不显示文字条，只清旧提示；手动套同；`OutfitRepository.recordFeedback(justRight)` 防御分支保留但产品路径不调用。
- **同日同城护栏**：`FeedbackVote` 记 `dayKey`（`outfitDateKey(now)`）+ `cityId`（当前默认城市 id，可空），只在两者都与当前一致时显示；重算换套后仍显示同模式最新数值；跨天/换城不显示（无定时器，依赖界面重建触发（回前台 / 交互 / 重算等））；锁定视图（无 key）隐藏；手动/自动不串；`outfitFeedbackProvider` 仅内存态，重启即清。
- **重置校准**：确认框 `重置校准？` / `把已累积的体感校准（全部温度段偏置与样本数）清零，之后推荐按默认算法` / 取消·重置；确认后清空 `calibration_bins` 全表、清提示、invalidate 推荐/手动/today，SnackBar「已重置校准」；锁定视图也可重置（只清校准、不动锁定快照）。
- **不变**：算法公式 / delta 常量 / `maxBias` 0.45 / schema v10；反馈 chip 类型与 Key（`outfit-feedback-<feedback.name>`）不变；提示仅内存态、由 provider 驱动。*Why：按 R26 批复口径——冷热当场重算且给数值、正好不该写库、提示条只认同日同城、提供重置入口。*

## 试衣间三栏（R27）

> 实装在 `lib/features/fitting/fitting_room_page.dart`（三栏/状态机/拖放/摘要）与 `lib/features/home/widgets/outfit_mannequin.dart` 的 `FittingMannequin` 段（拎起；`OutfitMannequin` 未动）；规则/评估在 `lib/domain/fitting.dart`（R27 未改）；测试 `test/fitting_room_test.dart` 37 条（旧 R22 双栏 25 条由 R27 三栏整体替换）+ `test/thermal_standard_test.dart` 15 条（−0.06 clo）；**R28 阶段一（0.4.8+58）** 新增 `test/fitting_accessory_drag_test.dart` 12 条（域 4 + Widget 8），`test/fitting_room_test.dart` 仅 T7/T8/T17 按 `交接/R28-阶段一-授权清单.md` §8 调整（全量 1175 绿）；域新增 `fittingPartCanUnequip` / `fittingBuiltinAccessoryItem` / `fittingBuiltinAccessoryCandidates`（旧规则/公式未改）。Key 清单与授权见 `交接/R27-授权清单.md`、`交接/R28-阶段一-授权清单.md`；回归证据 `交接/R27-交付.md`、`交接/R28-阶段一-交付.md`。发布前小修：空槽行去掉行首 `+` 图标与 `SizedBox(width: 3)`（保留「＋槽名」+「空」；构建 commit `0c4cb64`，见 `交接/R27-交付.md`「## R27 小修」）。

- **三栏（竖屏 360–420dp）**：左模型 36%（展开右栏 34%）/ 中已穿清单（展开 26%；闭门吃余量 ≈45–47%）/ 右衣柜（闭门窄条 60dp；展开 40%）。三列同一 `Row`，宽度用 `TweenAnimationBuilder`（`AppMotion.motion(context, AppMotion.base)` = 200ms，减弱直切）同时插值；过渡中不溢出。320×480 不溢出、中列/右栏/摘要可滚、「完成」固定底部；360×800 同。
- **左栏（模型）**：复用 `FittingMannequin` 5 落点（`fitting-zone-head/upper/lower/feet/accessory`）、定位高亮 `fitting-focus-highlight`、空槽虚线 `fitting-empty-<slot>`、层图例/分层顺序、兼容落点高亮 `fitting-highlight-<zone>`（只变色不改几何）。**模型件不再包拖拽**（旧「拖模型件脱下」退役）；新增**拎起**：被选中件整件上移 13 画布 px + 放大 1.05（围绕该件绘制外接框中心）+ 主色描边/光晕 + `fitting-lifted-<partId>`（200ms；减弱动效直切）；未选中件不动。锁定分支不包任何 `DragTarget`。
- **中栏（已穿清单 + 空槽行）**：`fitting-middle-list`；按 `kFittingGroupOrder` + 层顺序（上内 → 上中 → 上外 → 外壳 → 秋裤 → 下装 → 鞋 → 头饰 → 配件）列 9 槽。有件槽为已穿行 `fitting-worn-<partId>`（色块 `fitting-worn-swatch-<partId>`、名称、层标签；真实 DB 件与内置 `acc-*` 配件均可长按拖回右列（真实件 feedback「`<名> → 放回衣柜`」/ 内置件「`<名> → 脱下`」；R28 阶段一起内置可拖脱））；无件槽为紧凑空槽行 `fitting-slot-<slot.name>`（「＋槽名」+「空」）。选中行 `fitting-selected-<partId>`（主色边框/底色 + `fitting-lifted`）。
- **右栏（三态 `closed | categories | group`）**：`closed` = 60dp 门按钮 `fitting-wardrobe-door`（Phosphor `coatHanger` +「衣柜」）；`categories` = `fitting-wardrobe-categories`（6 类别 `fitting-group-<group>`：上内 / 上外 / 下装 / 鞋 / 头部 / 配件 + `fitting-wardrobe-close`）；`group` = `fitting-wardrobe-panel`（`fitting-group-title`、`fitting-wardrobe-back`→categories、`fitting-wardrobe-close`→closed、`fitting-group-list`、空组 `fitting-group-empty-<group>`、卡片 `fitting-item-<id>`：名称 / `保暖 N` 或「不参与保暖」/ 颜色色块+色名 / `层 · 槽位`；候选 = 该类真实可穿未穿件（清洗中 / 晾晒中 / 已归档 / 已删 / 已穿不列）+ 内置配件候选（属于该组、未穿、同品类没有参与保暖的真实可穿件 `thermalR>0`；`acc-cap`/`acc-sunglasses` 可选不参与保暖；真实可选件不压制）；空提示仅在真实件 + 内置候选都空时显示）。整列为 `fitting-wardrobe` 脱下落点；拖已穿件时 `fitting-wardrobe-drop-highlight`。
- **选中/拎起**：点已穿件 → `_selectedPartId` + 拎起 + 右栏自动 `group = fittingGroupOfSlot(part.slot)`；再点同件 → 取消 + `closed`；点别件切换；手动 `back`/`close` 只收右栏、保留选中/拎起；门始终 → `categories`。成功拖放后清选中/拎起并回 `closed`；失败回滚 `_view`/`_evaluation`（选中/右栏保持拖放前）+ SnackBar「换装没成功，请再试一次」。
- **落点语义**：右栏件 → 已穿件行按 zone 兼容走 `planFittingDrop`（同槽 / 配件同品类替换；不同品类共存；同大区其余按自动落位），不兼容 `fittingRejectionMessage` 提示；→ 空槽行仅 `planFittingDrop` 落位 == 该槽才生效，否则按该槽 zone 提示；→ 模型区兼容穿/换、不兼容按 `_zoneAt` 落点区提示（`Rect.fromPoints` 用 FittedBox 变换后两角）；→ 外部 / 摘要 / AppBar / 右栏自身 no-op。真实已穿件与内置 `acc-*` 已穿行 → `fitting-wardrobe` = `planFittingRemove`（空槽行/占位恢复；真实件回衣柜、内置件脱下，feedback 区分）；中列内置件拖到其它目标 = no-op。越规则放行 + `fitting-rule-*` + `kManualOutfitHint`。锁定：无 `Draggable`/`DragTarget`、无高亮/拒绝；可点选拎起/浏览只读；`fitting-lock-hint` =「已锁定，暂不能拖拽换装」（摘要底部另「已锁定：解锁后才能拖拽换装」）。
- **定位 / 配件 / 小屏 / 图标**：`focusPart` 在套内 → 初始选中/拎起/展开 group；否则按 `focusSlot` 高亮 + 展开 group；`fitting-focus-label` 文本不变。配件沿用 R22（同品类替换 / 不同品类共存 / `rValue=0` 显示「不参与保暖」且不计）；R28 阶段一起内置配件也可拖穿脱：`acc-cap`/`acc-sunglasses` 可选不参与保暖、其余按 warmth 计暖；真实可选件（rValue=0）不压制内置件。320×480、360×800 无 overflow（展开首帧 60dp 用紧凑按钮/间距：图标按钮 24×24、类别按钮 padding 4、箭头 9）。图标全 Phosphor（门 `coatHanger`、类别 `tShirt/hoodie/pants/sneaker/sun/watch`、back `arrowLeft`、close `x`、箭头 `caretRight`、空槽 `plus`、拖回 `archive`、把手 `dotsSixVertical`）；无硬编码色 / 无 `Icons.*`。*Why：用户 12-24 反馈旧双栏窄屏拥挤、找件与脱下不顺；改「左看 / 中清单 / 右开柜取件」，脱下统一走中列行 → 右衣柜；右栏默认只留 60dp 门，给模型与清单让出空间。*

## 新手引导与帮助（R21；R23 更新视觉与动效；R26 更新高亮/入口/文案）

- **首启引导 = 蒙层高亮 + 底部分步卡片**（5 步，`lib/features/guide`）：**R26 起本体高亮**——洞外 `scheme.scrim@0.64` 静态压暗 + 挖圆角 20 洞、洞内不压暗并叠 `primary@0.10` 提亮 + `primary` 2.25 描边 + `primary@0.40` 光晕（宽 6 / blur σ4）；R23 及以前为全屏 `black@0.64` 遮罩 + 主色 2px 描边（R26 已取代，参数见「引导高亮与动效」）；底部固定卡片（B 卡片面 `surfaceContainerLowest`、顶部圆角 28、`SafeArea`、最高 68% 屏高、正文区可滚；卡内上下 12 / 组距 8 / 正文行高 1.45（R23 矮屏适配））：「第 X / 5 步」pill + 标题 + 正文 + 「跳过 / 上一步 / 下一步（末步「完成」）」；首步「上一步」禁用仍显示；**遮罩只拦点击**（点下层不误触），**不吞纵向滚动**：蒙层上竖直拖动经 `onScrollBy` 转发给当前页主滚动体（R21 补丁 W1）；卡片自身拦点击/拖动。不引新依赖（`Stack` + `CustomPaint` + `Path.combine`）；入场/步骤切换走 B 的 `AppReveal`/`PressScale`（R23 W4；见「引导高亮与动效」）；宿主逐帧测量（引导激活时每帧结束重测锚点、变了才 setState；R26 起锚点变化后补 `_scheduleMeasureFrame()`，滚动中洞最多滞后 1 帧测量、停止后精确=锚点；无 30 帧上限、关闭即停、空闲不排帧、不拖死 `pumpAndSettle`，R21 W2）。*Why：用户 12-22 拍板「蒙层高亮 + 分步卡片（约 5 步，可跳过、可上一步）」；12-23 真机反馈「引导中不能滑、高亮显示不全」→ 可滚 + 洞跟随 + 完整可见；R23 按 B 换肤并加动效；R26 起改「本体高亮」并去掉 200ms 洞插值。*
- **锚点与定位**：页面用 `GuideAnchor(id: ...)` 包住目标区域（`GuideAnchorIds` 集中）；首页 `ListView` 用 `scrollCacheExtent: 2400` 整页常驻（首屏外锚点也能量/能滚到）；`GuideScrollArea(page, controller)` 登记各页主滚动体 + 视口（首页 `ListView` / 课表网格·空态）；宿主稳定后按**卡片实际顶边**把目标（本步锚点 ∪ `scrollAnchor`）滚进「卡片以上可见区」，页面底部预留卡片高度（`guideCardBottomInset`）让余下内容能滑到卡片上方；目标比可见区高时先对齐顶部、可继续拖动看余下（W3）。课表步由宿主 push `TimetablePage`（路由包 `PopScope(canPop: false)`）并 pop 回首页；引导期间系统返回被吞（首页 `didPopRoute` 返回 true；课表路由 `maybePop` 走 `doNotPop`），跳过/完成后恢复（W4）。锚点缺失时退化为整屏遮罩 + 卡片，不崩。*Why：滚动页锚点会偏位；只高亮当前可见目标；返回键不打断引导、不退化遮罩。*
- **持久化与重放**：`user_profiles.guide_version`（schema v9→v10）；新用户首启走完/跳过写当前版本（`kCurrentGuideVersion`），重启不再弹；老用户迁移时视为已看当前版本、不自动弹全屏；设置「新手引导」/ 各页「?」弹层 / 帮助中心「重看引导」随时可重放（先回首页），重放不写库、不改已看状态。*Why：用户 12-22 拍板「老用户不自动弹、可在设置里重复打开」。*
- **「?」帮助入口（R26 起在左上）**：7 页（首页 / 课表 / 待办 / 专注 / 衣柜 / 脏衣篓 / 设置）统一由 `AppPageAppBar` 把 `AppHelpButton` 放在左上——根页 `leading` 仅 `?`（56，不画返回键）；二级页 `leading` = 返回键 + `?`（96，返回键最左、`?` 紧随，各 48×48 热区）；首页 4 / 课表 2 个 `IconButton` 仍在右上，R20 计数契约保持；`?` 仍**不是** `IconButton`（自定义 `InkResponse` 48×48 + `Tooltip('怎么用')` + `Semantics`，key `app-help-button`；R23 图标换为 `PhosphorRegular.question`）；返回键为 Phosphor `arrowLeft` + 本地化 Tooltip + `maybePop`。R23 及以前为「AppBar 末尾 `?`」，R26 已取代（AppBar 完整契约见「图标」节）。点开 `showAppBottomSheet`（上限 85% 屏高、整层可滚）：`X怎么用` + 4–6 条（图标 + 小标题 + 正文）+「重看引导（Outlined）/ 知道了（Filled）」。帮助条目集中在 `help_content.dart`（页面 → 条目；帮助中心 8 类主题 + 5 条 FAQ 复用同一数据）；全离线、无埋点、无版本号、不出现开发术语；文案对照当前按钮名。**R26 文案同步**：首页入口改「左上角问号与右上角入口」；课表「先校对再保存」补截图导入周次二选一、「学期和周次」补周视图只改当前周 / 显式选「全部」才整门改；引导第 5 步正文改右上角衣柜/设置 + 左上角问号可重看；其余帮助 / 贴士 / 引导条目未改；试衣间仍无帮助页 / `?`。*Why：不遮挡主要操作、空态按钮保留；入口集中在「?」；R26 统一左上后右侧操作区更干净。*
- **帮助中心**：`HelpCenterPage`（设置「使用帮助」进入）：顶部「第一次用？」+「重看引导」+ `SectionHeader('功能目录')` + 8 类主题卡（天气与穿搭 / 衣柜 / 洗衣·脏衣篓 / 课表 / 待办 / 专注 / 提醒 / 常见问题）。*Why：用户 12-22 拍板目录项。*
- **空态下一步**：`EmptyState.nextHint`（可选；渲染在说明与动作之间：小箭头 + 主色 `bodySmall/w600`；不传时布局与 R20 完全一致）；课表/衣柜/待办/脏衣篓空态各加一句「下一步怎么做」，**旧标题/说明/按钮逐字保留**。*Why：空态是引导；「旧文案不改」是既有测试契约。*

## Copy

- 全部中文、短句、动词开头；保留既有文案与 Key（R20 不改文案；R21 仅按规格加文案；R23 不改文案；R26 仅按批准同步帮助首页入口、课表两处与引导第 5 步正文，其余不变；R27 仅新增/调整试衣间三栏文案——门「衣柜」、空槽「＋槽名」+「空」、锁定「已锁定，暂不能拖拽换装」、拖拽 feedback「`<名> → 放回衣柜`」等，摘要/完成/旧文案保留；R28 阶段一新增内置件拖脱 feedback「`<名> → 脱下`」，真实件仍「`<名> → 放回衣柜`」）。空态/错误给“下一步怎么做”。*Why：用户与既有断言都依赖这些原句。*
- 不出现英文按钮名、不带表情符号、不出现第三方品牌/版权营销素材；不写“AI 生成”类话术。Phosphor 的 MIT 许可与版权声明只随 `assets/fonts/Phosphor-LICENSE.txt` 留档（不进 UI 文案）。*Why：克制工具型；字体许可要件单独满足。*

## 检查（改 UI 后必跑）

1. `flutter test --no-pub test/design_tokens_test.dart test/app_theme_test.dart test/theme_bundle_test.dart test/app_components_test.dart test/app_motion_test.dart test/phosphor_icons_test.dart test/guide_motion_test.dart test/guide_patch_test.dart test/guide_target_highlight_test.dart test/appbar_help_layout_test.dart test/outfit_calibration_test.dart`（令牌/主题包/组件/动效/图标/引导/AppBar/反馈校准硬约束）。
2. `flutter test --no-pub`（全量；**R28 阶段一终态 1175 全绿**（R27 终态 1163；R26 终态 1136；R23 终态 999）；既有断言默认不改，确需改列清单报批）。
3. `flutter analyze --no-pub lib test`（或 `dart analyze lib test`）。
4. 真机亮/暗各看一遍：首页（B 皮肤 + Phosphor 图标 + 锁定/待洗/手动/拖拽高亮 + R26 反馈条数值/重置/正好无变化）、试衣间（R27 三栏：左模型/中已穿清单+空槽行/右门→类别→子衣柜；点选拎起、拖换/拖加/拖脱、锁定只读、320×480 展开不溢出；R28 阶段一：右栏头部/配件组出现默认配件 → 拖到中列/空槽/模型；中列内置配件拖回衣柜脱下；可选棒球帽/墨镜「不参与保暖」；真实同品类（参与保暖）在柜时内置不出；真实可选件在柜时内置仍出）、设置 7 分组、衣柜/脏衣篓卡片、课表（空态/网格/周次/编辑/校对）、待办（列表/编辑弹层）、专注、引导 5 步（R26 本体高亮、滚动无 200ms 拖尾、减弱动效）、`?` 左上 / 操作右上（根页 / 二级页返回 + `?`）与帮助/引导新文案；确认无 overflow、对比度够、动效不拖沓。
5. 静态复查：`lib/features` 不应再有裸 `Card(` / `SnackBar(` / `showModalBottomSheet` / 手写 `Color(0x…)`（课表调色板/人体模型/试衣间层色/`app` seed 除外；引导蒙层遮罩用 `scheme.scrim@0.64`（R26 起；R23 为 `black@0.64`）属遮罩语义，高亮色只由 `scheme.primary` 派生；7 页 AppBar 统一走 `AppPageAppBar`，不得回退到 AppBar 末尾 `?`）；`lib/` 无 `Icons.*`、无 `phosphor_flutter` / `phosphor_icons` / `phosphoricons_flutter` 依赖；除 `assets/fonts/` 与 `pubspec.yaml` 的字体/许可声明外无新增依赖，`pubspec.lock` 未变。
6. 测试契约：`E:\dev\_tools\r20_ui_contract.md`（高危 TOP24、`pump()` 敏感点、Key/类型/文案唯一性）；改布局/顺序前先查；R20 的 `settings_page_test` 3 处 `ensureVisible` 与 `home_outfit_upper_panel_test` 的 2 条负断言、R21 的授权用例（`settings_city_preset_test` 重写、`settings_page_test` 第 1 条、`city_service_test` 2 条、`city_repository_test` 2 条 + 夹具、`settings_r20_groups_test` 6→7 组、迁移版本机械调整）、R22 的授权清单（试衣间，见 `交接/R22-授权清单.md`）为已批准例外。**R23 授权**：既有 980 条断言仅 **41 条**按批准更新（W2 14：`design_tokens_test` 3、`app_theme_test` 7、`app_components_test` 4；W3 27：`app_components_test` 9、`help_empty_states_test` 6、`todo_focus_r20_test` 1、`weather_card_weather_now_test` 10、`home_laundry_drag_test` 1；W4 **0** 改动），其余既有断言 0 改动；新增 19 条（`theme_bundle_test` 6 + `phosphor_icons_test` 7 + `guide_motion_test` 6）→ **999 全绿**（逐条见 `交接/R23-授权清单.md`）。R21 补丁仍为「既有 921 条 0 改动 + 新增 10 条 `guide_patch_test`」。**R26 授权**：既有 1081 条中仅 R26-01 改写 1 条（`test/guide_motion_test.dart:72-92` 旧 200ms 洞插值 → 零延迟直切，`:12` 注释同步；不删用例），其余 1080 条 0 改动；新增 55 条（`outfit_calibration_test` 26 + `guide_target_highlight_test` 15 + `appbar_help_layout_test` 14）→ **1136 全绿**（逐条见 `docs/开发日志.md` 顶部 R26 条目）。**R27 授权**：既有 1136 条中 **A 组** `test/fitting_room_test.dart` 旧 25 条双栏整体替换为 37 条三栏（删旧文件/新文件改名回 `fitting_room_test.dart`，内容不变；映射见 `交接/R27-授权清单.md` §2）、**B 组 22 条**（−0.06：`fitting_rules_test` 12、`upper_outfit_candidates_test` 3、`outfit_calibration_test` 3、`outfit_service_test` 1、`outfit_lock_repository_test` 1、`outfit_lock_provider_test` 1、`home_outfit_weather_test` 1）、**C 组 6 条**（三栏/key：`home_outfit_lock_test` 4、`home_fitting_entry_test` 2）；其余既有断言 0 改动；新增 52 条（`thermal_standard_test` 15 + `fitting_room_test` 37）→ **1163 全绿**（逐条实际行号/改前后见 `交接/R27-授权清单.md` §7 与 `交接/R27-交付.md` §3/§4）。**R28 阶段一授权**：既有 1163 条中仅 `test/fitting_room_test.dart` 的 T7/T8/T17 按 R28A-01..04 改写（空组列内置候选 / 内置行可拖；其余 1160 条既有断言 0 改动；`fitting_rules_test` 0 改动）；新增 12 条（`fitting_accessory_drag_test` 域 4 + Widget 8）→ **1175 全绿**；`realKinds` 按 §8 批复只计参与保暖真实件（`thermalR>0`）；逐条见 `交接/R28-阶段一-授权清单.md` §8/§9 与 `交接/R28-阶段一-交付.md`。

## 组件速查

| 需求 | 用 |
| --- | --- |
| 主题包/令牌 | `AppTheme.build(bundle, brightness)`；`AppThemeTokens.of(context)`（颜色/圆角/阴影/字阶/组件形态）；`AppSemanticColors.of(context)`；主题包 `AppThemeBundle` / `AppThemeBundles.freshMorningTeal` |
| 卡片 | `AppCard`（圆角 20 / 柔影 / 暗色仅描边，读 tokens；`tone: raised / inset`；`onTap`） |
| 卡头/分组标题 | `SectionHeader`（18/700，读 `typeScale.sectionTitle`；`leading`/`trailing`/`subtitle`） |
| 空态 | `EmptyState`（`actions` 多动作；`compact` 行内） |
| 小徽标 | `AppBadge`（pill 999；12/700；`tone`；`brand` = 暖签名；`filled`；`labelKey` 给测试读 Text） |
| 提示条 | `AppSnackBar.show(context, message, tone: …)`（B 反色深青绿底 + `PhosphorFill` 语义图标） |
| 底部弹层 | `showAppBottomSheet` + `AppBottomSheet`（圆角 28） |
| 按压反馈 | `PressScale`（按钮）/ `AppCard(onTap:)`（整卡） |
| 入场/状态过渡 | `AppReveal`（提示淡入 + 4px）/ `AppStateChange`（状态徽标/锁定文字） |
| 首页首屏分组入场 | `AppStagger`（最多 4 张；CP2 评估，未启用） |
| 图标 | `PhosphorRegular.*` / `PhosphorFill.*`（`lib/app/icons/phosphor_icons.dart`；只引用 const；Regular 默认，Fill 仅强调） |
| 引导锚点 | `GuideAnchor(id: ...)`（`GuideAnchorIds.*`；只包一层 `KeyedSubtree`，不改布局） |
| 引导滚动/定位 | `GuideScrollArea(page, controller)`（登记主滚动体+视口）；`revealGuideStep(step, cardTop)`（按卡片顶边定位）；`guideCardBottomInset`（页面底部留卡片高度） |
| 引导高亮/动效 | `GuideSpotlightPainter`（R26 本体高亮 / 零延迟直切；无 200ms 洞插值；`QuickStartGuideOverlay` 直传 `holes`）；卡片/进度 `AppReveal`；按钮 `PressScale`；R21 定位/滚动见上；`docs/ui/r23-guide-motion.md`（R23 历史） |
| 页面 AppBar | `AppPageAppBar(title:, helpPage:, actions:)`（R26：`?` 左上 / 操作右上；根页 56 / 二级页 96；返回键 `PhosphorRegular.arrowLeft` + 本地化 Tooltip + `maybePop`；7 页统一） |
| 页面「?」帮助 | `AppHelpButton`（非 `IconButton`，`PhosphorRegular.question`，key `app-help-button`，48×48；R26 起由 `AppPageAppBar` 放左上）+ `showPageHelp(context, HelpPage.xxx)` |
| 帮助中心 | `HelpCenterPage`（设置「使用帮助」/ `settings-help-center`） |
| 空态下一步 | `EmptyState(nextHint: '...')`（旧文案逐字保留） |
| 首页反馈条 / 校准 | `_OutfitFeedbackBar`（`today_outfit_section.dart`）+ `outfitFeedbackProvider`（`OutfitFeedback` / `FeedbackVote`：冷热重算 + 数值、正好零写入、重置校准、同日同城护栏；`outfit-feedback-*` keys） |
| 试衣间三栏（R27） | `FittingRoomPage`（`fitting_room_page.dart`：三栏/门·类别·子衣柜/中列已穿+空槽行/拎起/拖放/摘要；`fitting-middle-list`、`fitting-wardrobe-door/categories/panel`、`fitting-group-*`、`fitting-slot-*`、`fitting-worn-*`、`fitting-selected-*`、`fitting-lifted-*`）+ `FittingMannequin(liftPartId:)`；规则/评估仍走 `fitting.dart` |
| 试衣间内置配件可拖穿脱（R28 阶段一） | `FittingRoomPage._groupPanel` 真实件 + 内置候选、`_wornRow`/`_rightColumn` 用 `fittingPartCanUnequip`、`_onWornDropped` 走 `planFittingRemove`；`fitting.dart` 的 `fittingBuiltinAccessoryCandidates`/`fittingBuiltinAccessoryItem`；卡片 `fitting-item-<id>`（`acc-*`）、反馈「`<名> → 脱下`」；测试 `fitting_accessory_drag_test.dart` 12 条 |

*更新记录：2026-12-22 初版（R20 W1/W2/W4，CP1）；2026-12-22 CP2 增补：W3 二级页卡片/设置 6 分组（使用贴士/关于）/空态规则、锁标记三处留两处、换装面板说明收一行、AppStagger 未启用、例外断言清单、emil-review 结论；2026-12-22 R21 增补：设置 7 分组（+ 帮助组：新手引导/使用帮助）、新手引导蒙层+分步卡片、7 页「?」帮助与帮助中心、空态 `nextHint`、城市选择精简（定位/搜索，无预设）、例外断言清单扩展；2026-12-23 R21 补丁增补：引导中蒙层只拦点击+纵向拖动转发、锚点逐帧测量/洞跟随、按卡片实际顶边定位+页面底部留白、系统返回键吞掉（课表路由 PopScope）、课表空态可滚不溢出、测试 931（既有断言 0 改动）；2026-12-23/24 **R23 增补（0.4.3+53）**：B 晨光青绿主题包（`AppThemeBundle/Spec/Tokens`，只注册 B、无切换；默认包兼容常量）、Phosphor 图标 P1 自嵌（Regular/Fill 各 103 const；`Icons.*` 归零；MIT 随仓库）、引导动效（洞 200ms 插值/直切边界、卡片/进度 AppReveal、PressScale、减弱动效）、R21 矮屏引导卡生产侧适配、测试 999（授权 41 + 新增 19）、R19 顺延 `0.4.4+54`、Unipage 改名待补。*；2026-12-24 R23 收尾：B 暖签名落点补齐（锁定/脏衣篓/穿搭卡头/天气现象图标/人形锁标；换装/主操作仍青绿）；2026-12-26 **R26 增补（0.4.6+56，已发布 v0.4.6）**：AppBar 统一（`AppPageAppBar`：`?` 左上 / 操作右上；根页 56 / 二级页返回键 + `?` 96；返回键 Phosphor `arrowLeft` + 本地化 Tooltip + `maybePop`；首页 4 / 课表 2 `IconButton` 计数与 Key 契约不变）、引导本体高亮（去 200ms 洞插值 / `_AnimatedSpotlight`；洞外 `scrim@0.64` / 洞内 `primary@0.10` / 光晕 `primary@0.40` 宽 6 σ4 / 描边 2.25 / 圆角 20；宿主补帧与 1 帧边界；`GuideSpotlightPainter.holes` 语义）、反馈条与校准（正好零写入 / 数值 / 重置校准 / 同日同城护栏 / 锁定禁用 / 手动不重算）、帮助与引导文案同步（R29 课表口径；7 页帮助入口不变；试衣间无 `?`）、测试 1136（既有仅 R26-01 改写 1 条 + 新增 55）、遗留（`AppThemeTokens` / `AppSemanticColors` 缺 `==` / `hashCode`、引导滚动 1 帧滞后、提示条跨天/换城依赖重建、APK debug 签名、Unipage 待补、已发布 v0.4.6）；2026-12-27 **R27 增补（0.4.7+57，已发布 v0.4.7）**：试衣间三栏（左模型/中已穿清单+空槽行/右衣柜门 60dp→6 类别→子衣柜；`TweenAnimationBuilder` 三列宽度 60dp/40%/36→34%/26%；选中拎起 13px/1.05/主色描边光晕；模型件拖拽退役；已穿件行/空槽行/模型区落点、拖回脱下、拒绝/栏外 no-op、越规则、锁定只读、定位、失败回滚、320×480/360×800 不溢出；紧凑按钮适配展开首帧 60dp；`_zoneAt` 修 FittedBox 缩放命中框）、穿衣标准 −0.06 clo（`demandOffsetClo` 只降躯干/上肢/下肢；头手/阈值/其余常量不变；`offset=0` 回归锚）、测试 1163（旧 25 双栏 → 37 三栏 + 15 标准；B 22 + C 6 授权改；其余 0 改动）、DB/demo 平手排序口径说明、遗留（`AppThemeTokens`/`AppSemanticColors` 缺 `==`/`hashCode`、引导滚动 1 帧滞后、提示条跨天/换城依赖重建、debug-only 白屏、APK debug 签名、Unipage 待补、R27 已发布 v0.4.7；发布前小修空槽行去重＋（C2 `0c4cb64`））；2026-12-27 **R28 阶段一增补（0.4.8+58，已发布 v0.4.8）**：试衣间内置 `acc-*` 配件可拖穿脱（右栏真实件 + 内置候选；中列内置行可拖回衣柜；可选 cap/墨镜不参与保暖；同品类压制只计参与保暖真实件 `thermalR>0`；真实可选件不压制）；测试 1175（新增 12；既有仅 T7/T8/T17 授权改）；OCR 221 行 0 差异；APK `0.4.8+58`（构建 commit `7e728e8`）；R28 阶段二 UI 改版/定制图标未做。*
