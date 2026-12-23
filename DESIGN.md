# DESIGN.md — 学生每日总览 视觉与交互规则（R20 起）

> 给下一个改 UI 的 agent/人：动 UI 前先读这一页和 `docs/ui/motion-decisions.md`。
> 规则来源：用户 2026-12-21「仿照大厂 APP 做 UI 改良优化」+ 2026-12-22「用 emilkowalski/skills 做一次尝试，不满意要能回档」；默认拍板「克制工具型大厂风、断言默认不改、0.4.0+50」；以及 R20 的 emil skills 原则与真机实测。每条规则后的 *Why* 若标「推断」= 本轮按原则推导、等用户 CP1/CP2 反馈确认；用户明确纠正后以用户原话为准并更新本文件。
> 机器能查的规则已做成测试：`test/design_tokens_test.dart`（对比度、曲线、时长、标尺）、`test/app_theme_test.dart`（亮/暗主题）、`test/app_components_test.dart` / `test/app_motion_test.dart`。

## Surfaces（窗口 / 卡片 / 内容三层）

- **页面画布 = `colorScheme.surface`（亮 `#F7F5F2` / 暗 `#121110`）；卡片 = `AppCard` 纸面（亮 `#FFFFFF` / 暗 `#1C1A18`）；卡内胶囊/输入框 = 太阳底（亮 `#F0ECE7` / 暗 `#272320`）。** 三层显式给定，不用 M3 动态染色把白纸染粉。*Why：工具型界面要干净、可读；M3 seed 染色会让整屏偏粉，层级糊在一起。*
- **卡片统一 `AppCard`**：圆角 16、1px `outlineVariant` 描边、亮色极轻阴影（`AppShadows.lightCard`）、暗色只用描边；不再裸用 `Card`。可点卡片用 `AppCard(onTap:)`（自带 0.985 按压反馈），不再在卡内再套一层 `InkWell`。*Why：一个卡片组件 = 一致的层级与按压手感；亮色阴影提层次，暗色阴影不可见所以用描边。*
- **列表页行卡也走 `AppCard`**（W3）：衣柜每件衣物/鞋一行卡（左软底图标块 + 名称/属性 + 尾菜单）、脏衣篓每件一行卡（左图标块 + 名称/明细 + 状态徽标 + 动作行）、待办每行一卡；行卡之间距 8、卡内 12–16，保持紧凑（脏衣篓 420×1200 内全部动作不需滚动可点；待办行 ≤88dp）。*Why：卡片是统一的「可读信息单元」；同时给动作留出稳定触控区。*
- **整页空态**：`EmptyState` 居中（图标圆 + 标题 + 说明 + 主/次动作）；行内/卡内空提示用 `compact` 或纯文字，不撑高。*Why：空态是引导不是主角。*
- **不再新增页面级阴影/渐变/毛玻璃/大圆角 Hero 卡**。*Why：克制；性能与一致性。*
- 背景装饰、插画（人体模型）保持现状；人体模型配色是衣物识别信息，不按主题改。*Why：模型颜色代表衣服，改了会误读。*

## Color

- **品牌色 `#D2503C` 是 seed 与装饰色**；亮色主题的交互主色/链接用同色系加深 `#B8432F`（白字 5.41:1），暗色主题用提亮 `#FF9A84`（深底 8.4:1）。**不要**把 `#D2503C` 直接当亮色正文/按钮底色（白字只有 4.24:1）。*Why：用户要品牌色延续 + 正文对比度 ≥4.5:1；`#D2503C` 只够大字/装饰。*
- **正文/次要文字/状态色全部走 `colorScheme` 或 `AppSemanticColors.of(context)`**（success/warning/danger/info + 各自 container/onContainer）；不要在页面里写死红/绿/黄/粉。*Why：亮暗两套都要过对比度；写死色在暗色会瞎。*
- 语义：成功=绿、警告=琥珀、危险=红、信息=蓝。**待洗/逾期/高优先级用 danger/warning；锁定/选中/主操作/链接用 primary；中性标签用 sunken + onSurfaceVariant。**
- 亮/暗所有正文组合 ≥ 4.5:1（`design_tokens_test.dart` 逐对断言，含语义色）。改色必须同时改测试和本表。*Why：可读性是硬线，不靠肉眼。*
- 课程块 7 色板（`timetable_page.dart`）是“同一门课永远同色”的识别信息，**不改成品牌色**；深色主题沿用现有 HSV 适配。*Why：颜色在课表里是数据，不是装饰。*

## Typography

- 系统字体（不下载字体）；字阶只在 `AppTypography` 里定义：`displayMedium 44/w700`（温度大数）、`titleLarge 20/w700`（页面标题）、`titleMedium 16/w600`（卡头）、`bodyMedium 14/w400/1.5`、`bodySmall 13/w400`（次要/说明，默认 `onSurfaceVariant`）、`labelLarge 14/w600`（按钮）、`labelSmall 11/w500`（徽标）。
- **页面标题用 `AppBar` 的 `titleLarge`；卡片标题用 `titleMedium/w700`（`SectionHeader`）；正文不用 `fontSize` 手写**（例外：专注计时 72、课表块 11/9.5、人体模型内文字）。*Why：一套字阶就够；手写字号会各自漂移。*
- 说明/脚注统一 `bodySmall`（`onSurfaceVariant`）；关键数字（体感温度、计时）才用 display 级。*Why：主次分明。*
- 长文本中文可换行，不要用 `maxLines: 1` 截断关键信息（标题除外）。*Why：信息完整优先。*

## Spacing & layout

- 间距只用 `AppSpacing`：4 / 8 / 12 / 16 / 20 / 24；页面左右 16；卡内 16（首页主卡 20）；大分区 24；卡间距 12（列表卡 8）。*Why：统一节奏，避免 6/10/18 等野值。*
- 圆角只用 `AppRadius`：8（chip/小元素）、12（按钮/输入框/提示条）、16（卡片）、20（对话框/大卡）、28（底部弹层顶）、999（胶囊）。
- 触控目标 ≥ 44×44；表单底部留 96（列表/FAB/键盘安全区）。*Why：手势技能 touch checklist；真机好点。*
- **微距例外（允许，不要扩散）**：`AppBadge` 纵向内边距 2（11px 小字保持 ~18–20dp 高）；`SectionHeader` 标题与副标题 2；`EmptyState` 整页 padding 32（=2×16，空态呼吸感）；专注计时 72、课表块 11/9.5、人体模型内文字；`AppSpacing.xs` 用于图标与文字 4px 间隙。其余新增间距/圆角一律走标尺。*Why：强塞 4/8 会让徽标/空态变形；把例外写清楚，避免下次又发明新野值。*
- 首页节奏固定：**天气卡 → 今天穿什么（PE 选择 + 模型 + 明细 + 锁定/篮子）→ 待办卡 → 专注卡**。基准信息（天气/温度/穿搭）先给，行动（待办/专注）在后。*Why：用户 R20 计划；晨报第一屏先看“今天什么天气、穿什么”。*
- 首页卡片标题/操作对齐：左标题 + 右徽标/操作（锁、篮、查看全部）；PE 选择器紧跟天气卡、三枚 `ChoiceChip` 同一行（窄屏可换行但不能图标孤行）。*Why：PE 影响“今天穿什么”；测试把「今天没体育课」当拖拽落点。*
- 设置页分组固定：**城市与定位 / 提醒 / 课表 / 天气源 / 使用贴士 / 帮助 / 关于**（R20 W3 原 6 组；R21 在「使用贴士」之后新增「帮助」组：**新手引导**（重放，不写库）+ **使用帮助**（帮助中心），原「使用贴士」仍为第 5 组静态卡、不改名）。页面用 `SingleChildScrollView + Column`（不懒加载，保证 800×600 下输入框/状态文案可命中）；底部保存栏固定、不挪进滚动区；「使用贴士/关于」是纯静态卡：无 Key、无点击、不显示版本号、不引依赖；「帮助」组是唯一可点的入口卡。*Why：用户 12-22 拍板 6 组 + R21 要求「使用贴士」组之后放新手引导/使用帮助；入口可预期、不抢命名。*
- 首页两级节奏：AppBar（城市 + 4 个入口）→ 天气卡 → PE 选择器（紧凑一行）→ 穿搭卡（标题/锁定 → 脏衣篓入口 → 天气行 + 适配徽标 → 人形 → 提示/明细/穿脱 → 换一套/调整衣柜 → 反馈条）→ 待办卡 → 专注卡 → 免责声明。*Why：先看天气与穿搭，再处理待办和专注；PE 与穿搭紧邻。*
- 锁标记只留两处：**卡头「已锁定」按钮 + 人形锁徽标**；锁定提示条只留文字与浅底。换装面板顶部说明只留一行「按住备选拖到模型对应层；松手别处不变」。*Why：同一语义不重复三次；操作前少读两行（用户 12-22 小修）。*

## Motion

完整决策表与不该动清单见 `docs/ui/motion-decisions.md`；此处只留硬规则：

- **100+/天的操作一律不动画**：待办勾选/增删、设置开关/输入、周次切换、课表格点、滚动、专注计时数字、返回、AppBar 图标。*Why：高频操作要即时（emil 频率分档）。*
- **按压反馈**：按钮 `scale(0.97)`、整卡 `scale(0.985)`、120ms `easeOut`（`PressScale`/`AppCard`）；保留 Material 水波纹。*Why：界面要“听到”按下。*
- **入场**：禁止 `scale(0)`；从 `0.96` + `opacity 0` 起，200ms `easeOut`；状态切换/结果提示用 `AppStateChange` / `AppReveal`；离开立即或 140ms 内（快于进入）。*Why：emil；防止跳变。*
- **底部弹层**：`showAppBottomSheet`（从底边滑入 280ms `easeDrawer`，关闭 140ms `easeOut`）+ `AppBottomSheet`（圆角 28、拖拽条、标题）；不做居中缩放。*Why：空间一致；弹层从触发方向来。*
- **曲线**：进入/退出/按压 `Cubic(0.23,1,0.32,1)`；屏幕内位移 `Cubic(0.77,0,0.175,1)`；抽屉/弹层 `Cubic(0.32,0.72,0,1)`。不用 `ease-in`。*Why：emil 三条曲线。*
- **降级**：`MediaQuery.disableAnimations`（系统「移除动画」）时位移/缩放归零，只留 120ms 透明度/颜色过渡。*Why：减弱动效 ≠ 零，但不能让人晕。*
- **触觉**：锁定/解锁 `lightImpact`、拖拽落点/丢脏衣篓 `mediumImpact`、反馈 chip `selectionClick`，每语义一次、与视觉同帧；其余交互不震动。*Why：震动是语义确认，不是装饰。*
- **换一套**不做整套内容动画；**页面转场**沿用 Android 默认（PredictiveBack/FadeForwards），不自定义。*Why：克制；高频内容切换要即时。*
- **不做**：循环/呼吸动画、数字滚动、骨架屏闪烁、hover 效果、列表 stagger。`AppStagger` 组件保留但**首页未启用**（CP2 评估后决定「不为了有动效而加」；若复审想要首屏轻微节奏可点名启用，40ms 步进、不阻塞交互）。*Why：`review-animations` 的 Remedial 1 是「删」；工具型 App 宁可少。*
- **评审记录**：`docs/ui/emil-review.md`（Before/After/Why + 逐层结论：Approve；残留风险仅 `AppStagger` 未启用、减弱动效未在 Android 10 系统开关上实测）。

## Interaction

- 按钮层级：**主 = `FilledButton`；次 = `OutlinedButton`（或 `FilledButton.tonal` 的次主）；文本 = `TextButton`**；同一屏主按钮最多 1 个（首页/弹层各自算）。不要为“统一”改已有按钮的类型（测试会 `tester.widget<FilledButton/OutlinedButton>()`）。*Why：层级清楚；既有契约稳定。*
- 空态统一 `EmptyState`（图标 + 标题 + 说明 + 主/次动作；`compact` 用于行内/卡内）；空态文案与 Key 沿用原句。加载用 `CircularProgressIndicator`/`LinearProgressIndicator`，**不要无限循环的装饰动画**（会让 `pumpAndSettle` 卡死）。*Why：一致 + 测试稳定。*
- 提示统一 `AppSnackBar.show`（悬浮反色胶囊 + 语义图标 + 3s；错误 4s）；错误给可行动作（重试/去设置）时不加多余文案。
- 底部弹层统一 `showAppBottomSheet` + `AppBottomSheet`；对话框保持 `AlertDialog`（权限引导/清空/学期设置/自定义时长/城市搜索），不改成弹层。*Why：对话框是“必须决策”，弹层是“补充操作”。*
- 图标：`Icons.*_outlined` 系为主，文字旁图标 16–18、按钮内 18–20、AppBar 24；不引第三方图标包。*Why：一套系统图标最干净。*
- 不新增入口/不搬既有入口（衣柜/待办 FAB、课表 AppBar 导入、设置底部保存栏保持原位）。*Why：用户已形成的路径 + 测试。

## 新手引导与帮助（R21）

- **首启引导 = 蒙层高亮 + 底部分步卡片**（5 步，`lib/features/guide`）：全屏 `black@0.64` 遮罩按目标锚点挖圆角 16 的洞 + 主色 2px 描边；底部固定卡片（纸面色、顶部圆角 28、`SafeArea`、最高 68% 屏高、正文区可滚）：「第 X / 5 步」胶囊 + 标题 + 正文 + 「跳过 / 上一步 / 下一步（末步「完成」）」；首步「上一步」禁用仍显示；**遮罩只拦点击**（点下层不误触），**不吞纵向滚动**：蒙层上竖直拖动经 `onScrollBy` 转发给当前页主滚动体（R21 补丁 W1）；卡片自身拦点击/拖动。不引新依赖（`Stack` + `CustomPaint` + `Path.combine`）；入场淡入走 `AppMotion.fade`（减弱动效无位移）；宿主逐帧测量（引导激活时每帧结束重测锚点、变了才 setState；变化后补一帧确认稳定；无 30 帧上限、关闭即停、空闲不排帧、不拖死 `pumpAndSettle`，W2）。*Why：用户 12-22 拍板「蒙层高亮 + 分步卡片（约 5 步，可跳过、可上一步）」；12-23 真机反馈「引导中不能滑、高亮显示不全」→ 可滚 + 洞跟随 + 完整可见。*
- **锚点与定位**：页面用 `GuideAnchor(id: ...)` 包住目标区域（`GuideAnchorIds` 集中）；首页 `ListView` 用 `scrollCacheExtent: 2400` 整页常驻（首屏外锚点也能量/能滚到）；`GuideScrollArea(page, controller)` 登记各页主滚动体 + 视口（首页 `ListView` / 课表网格·空态）；宿主稳定后按**卡片实际顶边**把目标（本步锚点 ∪ `scrollAnchor`）滚进「卡片以上可见区」，页面底部预留卡片高度（`guideCardBottomInset`）让余下内容能滑到卡片上方；目标比可见区高时先对齐顶部、可继续拖动看余下（W3）。课表步由宿主 push `TimetablePage`（路由包 `PopScope(canPop: false)`）并 pop 回首页；引导期间系统返回被吞（首页 `didPopRoute` 返回 true；课表路由 `maybePop` 走 `doNotPop`），跳过/完成后恢复（W4）。锚点缺失时退化为整屏遮罩 + 卡片，不崩。*Why：滚动页锚点会偏位；只高亮当前可见目标；返回键不打断引导、不退化遮罩。*
- **持久化与重放**：`user_profiles.guide_version`（schema v9→v10）；新用户首启走完/跳过写当前版本（`kCurrentGuideVersion`），重启不再弹；老用户迁移时视为已看当前版本、不自动弹全屏；设置「新手引导」/ 各页「?」弹层 / 帮助中心「重看引导」随时可重放（先回首页），重放不写库、不改已看状态。*Why：用户 12-22 拍板「老用户不自动弹、可在设置里重复打开」。*
- **「?」帮助入口**：7 页 AppBar 末尾用 `AppHelpButton`（自定义 `InkResponse` 48×48 + `Tooltip('怎么用')` + `Semantics`，**刻意不用 `IconButton`**，保住首页 4 / 课表 2 个 `IconButton` 的 R20 计数契约）；点开 `showAppBottomSheet`（上限 85% 屏高、整层可滚）：`X怎么用` + 4–6 条（图标 + 小标题 + 正文）+「重看引导（Outlined）/ 知道了（Filled）」。帮助条目集中在 `help_content.dart`（页面 → 条目；帮助中心 8 类主题 + 5 条 FAQ 复用同一数据）；全离线、无埋点、无版本号、不出现开发术语；文案对照当前按钮名。*Why：不遮挡主要操作、空态按钮保留；入口集中在「?」。*
- **帮助中心**：`HelpCenterPage`（设置「使用帮助」进入）：顶部「第一次用？」+「重看引导」+ `SectionHeader('功能目录')` + 8 类主题卡（天气与穿搭 / 衣柜 / 洗衣·脏衣篓 / 课表 / 待办 / 专注 / 提醒 / 常见问题）。*Why：用户 12-22 拍板目录项。*
- **空态下一步**：`EmptyState.nextHint`（可选；渲染在说明与动作之间：小箭头 + 主色 `bodySmall/w600`；不传时布局与 R20 完全一致）；课表/衣柜/待办/脏衣篓空态各加一句「下一步怎么做」，**旧标题/说明/按钮逐字保留**。*Why：空态是引导；「旧文案不改」是既有测试契约。*

## Copy

- 全部中文、短句、动词开头；保留既有文案与 Key（R20 不改文案）；空态/错误给“下一步怎么做”。*Why：用户与既有断言都依赖这些原句。*
- 不出现英文按钮名、不带表情符号、不出现品牌/版权素材；不写“AI 生成”类话术。*Why：克制工具型。*

## 检查（改 UI 后必跑）

1. `flutter test --no-pub test/design_tokens_test.dart test/app_theme_test.dart test/app_components_test.dart test/app_motion_test.dart`（令牌/主题/组件/动效硬约束）。
2. `flutter test --no-pub`（全量；既有断言默认不改，确需改列清单报批）。
3. `dart analyze lib test`。
4. 真机亮/暗各看一遍：首页（含锁定/待洗/手动/拖拽高亮）、设置 6 分组、衣柜/脏衣篓卡片、课表（空态/网格/周次/编辑/校对）、待办（列表/编辑弹层）、专注；确认无 overflow、对比度够、动效不拖沓。
5. 静态复查：`lib/features` 不应再有裸 `Card(` / `SnackBar(` / `showModalBottomSheet` / 手写 `Color(0x…)`（课表调色板/人体模型/`app` seed 除外；引导蒙层遮罩用 `black@0.64` 属遮罩语义）。
6. 测试契约：`E:\dev\_tools\r20_ui_contract.md`（高危 TOP24、`pump()` 敏感点、Key/类型/文案唯一性）；改布局/顺序前先查；`settings_page_test` 的 3 处 `ensureVisible` 与 `home_outfit_upper_panel_test` 的面板说明 2 条负断言是 R20 经用户批准的例外；R21 另经审批/规格要求改动：W4 预设相关用例（`settings_city_preset_test` 重写、`settings_page_test` 第 1 条、`city_service_test` 2 条、`city_repository_test` 2 条 + 1 处夹具）、`settings_r20_groups_test`（R21 要求「使用帮助」落地，6→7 组）、迁移版本机械调整（`migration_test`/`db_backup_test`）；其余既有断言不得动（逐条见 `交接/R21-交付.md`）。**R21 补丁未改任何既有断言**：921 条原样 + 新增 10 条 `test/guide_patch_test.dart` → 931 全绿。

## 组件速查

| 需求 | 用 |
| --- | --- |
| 卡片 | `AppCard`（`tone: AppCardTone.raised / inset`；`onTap`） |
| 卡头/分组标题 | `SectionHeader`（`leading`/`trailing`/`subtitle`） |
| 空态 | `EmptyState`（`actions` 多动作；`compact` 行内） |
| 小徽标 | `AppBadge`（tone；`filled`；`labelKey` 给测试读 Text） |
| 提示条 | `AppSnackBar.show(context, message, tone: …)` |
| 底部弹层 | `showAppBottomSheet` + `AppBottomSheet` |
| 按压反馈 | `PressScale`（按钮）/ `AppCard(onTap:)`（整卡） |
| 入场/状态过渡 | `AppReveal`（提示淡入）/ `AppStateChange`（状态徽标/锁定文字） |
| 首页首屏分组入场 | `AppStagger`（最多 4 张；CP2 评估） |
| 引导锚点 | `GuideAnchor(id: ...)`（`GuideAnchorIds.*`；只包一层 `KeyedSubtree`，不改布局） |
| 引导滚动/定位 | `GuideScrollArea(page, controller)`（登记主滚动体+视口）；`revealGuideStep(step, cardTop)`（按卡片顶边定位）；`guideCardBottomInset`（页面底部留卡片高度） |
| 页面「?」帮助 | `AppHelpButton`（非 `IconButton`）+ `showPageHelp(context, HelpPage.xxx)` |
| 帮助中心 | `HelpCenterPage`（设置「使用帮助」/ `settings-help-center`） |
| 空态下一步 | `EmptyState(nextHint: '...')`（旧文案逐字保留） |

*更新记录：2026-12-22 初版（R20 W1/W2/W4，CP1）；2026-12-22 CP2 增补：W3 二级页卡片/设置 6 分组（使用贴士/关于）/空态规则、锁标记三处留两处、换装面板说明收一行、AppStagger 未启用、例外断言清单、emil-review 结论；2026-12-22 R21 增补：设置 7 分组（+ 帮助组：新手引导/使用帮助）、新手引导蒙层+分步卡片、7 页「?」帮助与帮助中心、空态 `nextHint`、城市选择精简（定位/搜索，无预设）、例外断言清单扩展；2026-12-23 R21 补丁增补：引导中蒙层只拦点击+纵向拖动转发、锚点逐帧测量/洞跟随、按卡片实际顶边定位+页面底部留白、系统返回键吞掉（课表路由 PopScope）、课表空态可滚不溢出、测试 931（既有断言 0 改动）。*
