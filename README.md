# 学生每日总览（student_overview）

把「一个学生今天该知道的事」收进一次打开：**天气 → 穿搭 → 衣柜 → 今日待办**，再留一段不被打扰的专注。
一个 Flutter 应用，为「早上七点站在衣柜前」这个场景做的。

> 本项目源于「攀登杯」赛题方向的持续迭代，算法部分经历过一次完整重构（v1 单标量热阻 → v2 分区热模型），
> 重构前后的对照见 [`docs/算法设计.md`](docs/算法设计.md)，当时的诊断与方案见 [`docs/算法重构方案.md`](docs/算法重构方案.md)。

---

## 下载

- **Android APK（侧载）**：[v0.4.8](https://github.com/zFe3/-APP/releases/tag/v0.4.8) 是当前最新发布版，直接下载 `student_overview-0.4.8.apk`（R28 阶段一——试衣间配件可拖穿脱（内置默认配件进右栏子衣柜可拖上、中列可拖下；可选件不参与保暖；真实配件不变）；2026-12-28 发布；`0.4.8+58`；versionCode 58 / versionName 0.4.8；构建 commit `7e728e8`）：**100,755,269 B** / SHA256 `9AFE4A41A84ED46E4B6B1EC55754F815D659D1755EEA53DBBEC6C143EE7974A3`。已发布历史版本：[v0.4.7](https://github.com/zFe3/-APP/releases/tag/v0.4.7)（`0.4.7+57`，R27 试衣间三栏重做（左模型 / 中已穿清单 / 右衣柜门+子衣柜 / 选中拎起高亮）+ 穿衣标准 −0.06 clo；2026-12-27 发布；100,755,265 B / SHA256 `670ABEB4A837E1098993B61238506F323ABCB8B5D4C4639BDA4A05EF6EECD2B7`）、[v0.4.6](https://github.com/zFe3/-APP/releases/tag/v0.4.6)（`0.4.6+56`，R26 体验快修：反馈校准（「正好」零写入 / 冷热写数值 / 重置校准）+ 引导本体高亮（去 200ms 追踪）+ `?` 左上 / 操作右上全局统一；100,755,265 B / SHA256 `8D7476E5CF5836F84BFF94758800E9CDB48548BECD77B57F5EC67A95DDA7197E`；2026-12-26 发布）、[v0.4.5](https://github.com/zFe3/-APP/releases/tag/v0.4.5)（`0.4.5+55`，R29 课表导入周次策略：截图导入后选「暂按每周都上 / 只排到某一周（默认当前周）」，周视图改、增、删只作用于当前周；100,689,693 B / SHA256 `1D5C221FEA4C2277665E0B0EBFD84A735F8F95225D32A04B433414471DCF406F`；2026-12-25 发布）、[v0.4.4](https://github.com/zFe3/-APP/releases/tag/v0.4.4)（`0.4.4+54`，R19 首页「今天 / 明天」聚合卡 + R19 补丁：明天待办 B2（今天到期带「已逾期」标签）+ 冷启动预热修复；100,689,693 B / SHA256 `851A602522311850D6A969162AD5347C60FFB730B99C2165D7526CC9222848EF`；2026-12-25 发布）、[v0.4.3](https://github.com/zFe3/-APP/releases/tag/v0.4.3)（`0.4.3+53`，R23 UI 二期：B 晨光青绿新皮肤 + Phosphor 图标 + 新手引导动效；含 R22 试衣间；100,689,693 B / SHA256 `05BCB253690A9FFD0083BF95FFCB3BCAA6C595868537425DAE1DF4F3E149A1C8`；2026-12-24 发布）、[v0.4.2](https://github.com/zFe3/-APP/releases/tag/v0.4.2)（`0.4.2+52`，R22 试衣间：左人物模型 + 右衣柜双栏拖拽换装，拖放后重算冷热/保暖值，真实配件可穿卸，旧长按候选面板退役；2026-12-23 发布）、[v0.4.1](https://github.com/zFe3/-APP/releases/tag/v0.4.1)（`0.4.1+51`，新手引导与使用帮助 + 城市选择精简；含 R21 补丁：引导中可滚 / 高亮洞跟随 / 目标避让卡片 / 系统返回键；2026-12-23 发布）；更早版本（含 v0.4.0 UI 优化、v0.3.7 定位与天气 / 换装面板）在 [Releases](https://github.com/zFe3/-APP/releases) 列表里。`0.4.2` 产物见 `交接/发布-v0.4.2-草稿.md`，R23 产物与校验见 `docs/开发日志.md` 顶部 R23 条目、`交接/R23-进度-2026-12-23.md`；0.4.4 产物与校验见 `交接/发布-v0.4.4-记录.md`；0.4.5 产物与校验见 `交接/发布-v0.4.5-记录.md`；0.4.6 产物与校验见 `交接/发布-v0.4.6-记录.md`。0.4.7 产物与校验见 `交接/发布-v0.4.7-记录.md`；**0.4.8 产物与校验见 `交接/发布-v0.4.8-记录.md`**。
- 当前包只含 **arm64-v8a**（离线 OCR 引擎仅有 arm64 原生库），32 位机与 x86 模拟器装不上。
- 当前包使用 Flutter 模板的 debug 签名，**只能侧载，不能上架商店**；换 keystore 后才能发布。
- 首次启动先选城市（「使用当前位置」或「搜索城市」，没有内置预设）；完成「开始使用」后首次进首页会弹 5 步「快速上手」引导（随时可跳过；之后可在「设置 → 帮助 → 新手引导」或各页「?」重看）。天气默认走 Open-Meteo（无需 Key），和风天气为可选项，在设置页填自己的 Key。
- **R27（`0.4.7+57`）已发布 v0.4.7**：试衣间三栏重做 + 穿衣标准 −0.06 clo（2026-12-27；release [v0.4.7](https://github.com/zFe3/-APP/releases/tag/v0.4.7)；下载区已切到 v0.4.7；发布前小修：空槽行去掉重复＋图标，构建 commit `0c4cb64`）。详见下方「试衣间三栏重做 + 穿衣标准 −0.06 clo（0.4.7 · R27）」与 `交接/发布-v0.4.7-记录.md`。
- **R28 阶段一（`0.4.8+58`）已发布 v0.4.8**：试衣间内置配件 `acc-*` 可拖穿脱（右栏头部/配件组列默认配件并可拖到中列/空槽/模型；中列内置配件可拖回 `fitting-wardrobe` 脱下；可选棒球帽/墨镜「不参与保暖」；同品类真实可穿件压制规则见下）。**下载区已切到 v0.4.8**；构建/验证见 `交接/R28-阶段一-交付.md`、`交接/发布-v0.4.8-记录.md`。

---

## 功能

### 首页「今天 / 明天」聚合卡（0.4.4 · R19 + R19 补丁；已发布 v0.4.4）
- **卡片形态**：原首页「今天」待办卡升级为聚合卡（`HomeTodoCard`，外层仍 `Key('home-todo-card')`）；卡头＝分段「今天 | 明天」+ 右侧「查看全部」（两档都显示，`home-todo-view-all` 保留）；切换状态存卡内 `State`（默认今天、重建回今天）。**今天**＝今日课程 + 今天/逾期待办按时间混排 + 快速添加（`home-todo-quick-add-field`/`-button`、hint「添加今天的待办」保留）；**明天**＝明日课程 + 明天待办（口径 B2：未完成且已开始＝`start_at` 为空或开始日期 ≤ 明天；含已逾期 / 今天到期 / 明天到期 / 以后到期 / 无截止），**只读预览**（无 Checkbox、行不可点开编辑、无快速添加）。
- **课程行**：`Key('home-agenda-course-<slotId>')`，`HH:mm` + 课名 + 教室（`locationText` 非空才出）+ 节次。过滤：`enabled` 且 `weekday == 目标日.weekday`；有开学日按 `weekNumberFor` + `weeksMaskContains`（`mask=0` 恒真；**不用 `maxWeek` 截断**）；无开学日只认 `mask=0`；明天先 `+1 天` 再算周（周日→周一自然进下一周）；排序 `startMin → title → id`。节次：`fromPeriod`/`toPeriod` 都非空优先（同节「第 A 节」、否则「第 A–B 节」），否则按 `schedulePeriodsProvider`（缺省 `kDefaultPeriodTimes`）分钟反推；推不出只显示时间。
- **混排**：今天视图＝逾期在前（`board.overdue` 原序）→ 今天里带具体时刻的待办与课程按分钟升序（同分钟课在前）→ 无时刻/已开始长期待办最后（`board.today` 原序）；**没有课程时与旧卡 `todayAndOverdue.take(3)` 逐项一致**。明天视图（R19 补丁 B2）＝逾期区（`due < 明天`：已逾期 + 今天到期，保集合原序）→ `due == 明天 && todoDueHasTime` 的待办与课程按分钟升序（同分钟课在前）→ 其余（无时刻 / 明天以后到期 / 无截止，保原序）；**明天无课程时按集合原序**；`DayAgendaEntry.minute` 非今天视图仅 `due 日期 == 目标日` 且带时刻才给。明天待办集合＝未完成 && 已开始（`start_at` 空或 ≤ 明天），原序＝`[...board.overdue, ...board.today, ...board.tomorrow, ...board.later]` 过滤，**先截断到 3 条再混排**；不含已完成、未来才开始（`start > 明天`）；R15 后 `board.tomorrow` 恒空、口径 A 已作废（2026-12-25 规划方批准 B2）。
- **「已逾期」与标签（明天视图）**：`due < 明天`（已逾期 + 今天到期）进逾期区并按 danger 着色；`due == 今天` 截止文案＝`今天` / `今天 HH:mm` + 行尾 `Key('home-agenda-overdue-tag-<id>')`「已逾期」`AppBadge(tone: danger)`；`due < 今天` 沿用 `todoDueText` 自带「已逾期 ·」前缀、不重复加标签；`due >= 明天` / 无截止无标签。判定集中在 `day_agenda.dart`（`todoOverdueAsOf` / `todoOverdueTagAsOf` / `DayAgenda.isOverdue` / `showsOverdueTag`），UI 不自行比日期；**今天视图 0 改动**。
- **截断**：待办、课程各自最多 3 条后再混排；待办沿用 `home-todo-more`「还有 N 条」，课程新增 `home-agenda-more-courses`「还有 N 节课」。
- **空态**：今天无课 `home-agenda-empty-today-courses`「今天没课」；今天无待办仍 `home-todo-empty` + 逐字「今天没有待办」（有课也显示这一行；两者都无时两行都在、不合并）；明天无课 `home-agenda-empty-tomorrow-courses`「明天没课」、明天无待办 `home-agenda-empty-tomorrow-todos`「明天没有待办」、两者都无合并一行 `home-agenda-empty-tomorrow`「明天没课，也没有待办」。
- **边界与验证**：不改通知/`daily_brief`（仍只含待办）、我的课表页、待办页、识别/解析/课表导入、穿搭/洗衣/锁定/专注、`weekNumberFor`/`weeksMaskContains`/`groupTodos`/`todoDueText`、引导/帮助文案；schema 仍 v10（无迁移/新表）；无新依赖（`pubspec.lock` 未变）；`lib/domain/day_agenda.dart` 纯函数 + `dayAgendaProvider`（与待办分组同一 `todoClockProvider` 时刻）。测试 **999 → 1031 → 1044**（R19 原 32 → 39：`test/day_agenda_test.dart` 22 + `test/home_agenda_card_test.dart` 17，另新增 `test/startup_prewarm_test.dart` 6；既有 999 基线断言 0 改动，R19 新用例改/删逐条见 `交接/R19-交付.md`「## R19 补丁」）；`flutter analyze --no-pub lib test` 干净；OCR 不改相关代码，按 R21 补丁先例**不重跑**（基线仍 `w5r23w5_all.txt` 221 行 / 14,385 B / `D8CC3F5F…6903`）；APK `0.4.4+54` **100,689,693 B** / SHA256 `851A602522311850D6A969162AD5347C60FFB730B99C2165D7526CC9222848EF`（构建 commit `3e8b525`；`assembleRelease` 108.4s / 总 112.9s）；冷启动：`_prewarmCachedMorning` 移至 `lib/app/startup_prewarm.dart`，预热期间持临时监听防 Riverpod 3 暂停挂起 + 1.8s 超时兜底 + 异常只日志，不阻塞 `runApp`（详见 `交接/R19-交付.md`「## R19 补丁」）；**已发布 v0.4.4（2026-12-25）**。

### 体验快修（0.4.6 · R26，已发布 v0.4.6）
> R26（2026-12-26）体验快修，版本 `0.4.6+56`（versionCode 56 / versionName 0.4.6；基线 `a123a07`，构建 commit `612f6ae`）。**已发布 v0.4.6**（2026-12-26，tag `v0.4.6` → 构建 commit `612f6ae`；见 `交接/发布-v0.4.6-记录.md`）；下载区与发布信息已收口。本轮不改穿搭公式 / `outfit_engine` / `thermal_model` / `outfit_service` / `fitting`、通知 / `daily_brief` / 课表 / 待办 / 洗衣 / 锁定 / 专注等业务，schema 仍 v10；反馈校准、AppBar 布局与帮助/引导文案按批准调整；既有 Key / Tooltip / 点击行为 / 按钮类型契约保持（首页 4 / 课表根 2 个 `IconButton` 计数不变）；无新依赖（`pubspec.lock` 未变）；OCR / 切块 / 解析代码 0 改动。

- **反馈校准（W1 + W5）**：首页每套方案下仍是三个 `ActionChip`（有点冷 / 正好 / 有点热），顺序不变。
  - **冷 / 热**：先落当天这套方案并写 `calibration_bins`，**当场按新偏置重算**（可能换一套）；提示条给出本次实际生效增量 `after-before`（带符号两位小数）与该温度段累计 `rBias`——自动套 `已记下：有点冷 · 需求偏置 +0.03 clo（本温度段累计 +0.06 clo），已按新偏置重算`；手动套尾句改为 `不改当前手动搭配，会用于之后推荐校准`（仍只写校准、不重算/覆盖手动套）；到 ±0.45 上限时按实际增量（可为 `+0.00`）并标「已达上限」。
  - **正好 = 零写入**（W5 批复）：不写 DB、不调 `recordFeedback`、不挪偏置、不重算/不换套、不显示文字条，只清旧提示；手动套同。`OutfitRepository.recordFeedback(justRight)` 防御分支保留但产品路径不调用。
  - **提示条护栏**：`FeedbackVote` 记 `dayKey` + `cityId`，只在**同日同城**显示；重算换套后仍显示同模式最新数值；跨天/换城不显示（无定时器，依赖界面重建触发（回前台 / 交互 / 重算等））；锁定视图隐藏；手动/自动不串；`outfitFeedbackProvider` 仅内存态，重启即清。
  - **重置校准**：反馈条旁常显「重置校准」→ 确认框（`重置校准？` / `把已累积的体感校准（全部温度段偏置与样本数）清零，之后推荐按默认算法` / 取消·重置）→ 清空 `calibration_bins` 全表 → invalidate 推荐/手动/today → SnackBar「已重置校准」；锁定也可重置。
  - 锁定这套时反馈禁用；算法公式 / delta 常量 / `maxBias` 未改；schema 仍 v10。
- **引导本体高亮（W2）**：删 `_AnimatedSpotlight` 与 ~200ms 洞矩形插值；`holes` 每帧直取当前锚点（首帧即新矩形、无中间态、结束/空闲不排帧）。`GuideSpotlightPainter`：洞外 `scheme.scrim@0.64` 静态压暗 + 挖洞、洞内不压暗并叠 `primary@0.10` 提亮、`primary@0.40` 宽 6 / blur σ4 外发光、本体 `primary` 2.25 实线描边；圆角 `tokens.radii.lg` 20；引导卡阴影 `scheme.shadow@0.4`；高亮色只由 `scheme.primary` 派生（暗色自动跟随）。保留：整层淡入 200ms（减弱 120ms）、卡片 `AppReveal` / 进度 / `PressScale`、减弱动效、5 步与锚点、R21 可滚/避让/吞返回。宿主 `_tick` 在锚点变化 `setState` 后补 `_scheduleMeasureFrame()`；滚动中洞最多滞后 1 帧测量（约 16ms），停止后精确=锚点，空闲不排帧。
- **AppBar 统一（W3）**：新增 `AppPageAppBar`（`lib/app/widgets/app_page_app_bar.dart`）；7 页（首页 / 课表 / 待办 / 专注 / 衣柜 / 脏衣篓 / 设置）统一为「`?` 在左上、操作在右上」。根页 / 直接 pump：`leading` 仅 `AppHelpButton`（`leadingWidth` 56），不画返回键；二级页 push 后：`leading` = 返回键 + `?` 并排（`leadingWidth` 96；返回键最左、`?` 紧随，各 48×48 热区）。首页右侧 4 个 `IconButton` 顺序不变（衣柜→刷新天气→待办→设置）；课表右侧 2 个（`import-action` 导入→清空）；其余二级页 actions 为空。返回键为 Phosphor `arrowLeft` + 本地化 tooltip（测试 `Back` / 中文 App「返回」）+ `maybePop`；`AppHelpButton` 仍非 `IconButton`、key `app-help-button`、48×48、tooltip「怎么用」。试衣间 / 校对页 / 帮助中心 / 首启 / 编辑面板 / 对话框不动。
- **帮助与引导文案同步（W3）**：`help_content.dart` 首页入口 title 改 `左上角问号与右上角入口`、body 改 `左上角的问号就是这份说明；右上角从左到右是衣柜、刷新天气、待办和设置。`；课表「先校对再保存」补截图导入周次二选一（「暂按每周都上」/「只排到某一周」），「学期和周次」补周视图改/删旧课默认只改当前周、显式选「全部」才整门改；`guide_content.dart` 第 5 步正文改为 `右上角「衣柜」管理衣物和鞋，脏衣篓收着要洗的衣服；「设置」里可以重新定位城市、开启每日提醒。想重看这份引导，点左上角的问号。`（5 步 id / title / anchors / 顺序不变；锚点仍 `homeAppBarWardrobe` / `homeAppBarSettings`）；其它帮助 / 贴士 / 引导条目未改（设置页贴士与第 3 步「右上角导入」仍成立）。
- **边界与验证**：`flutter test --no-pub` **1136 全绿**（基线 1081 + 新增 55：`test/outfit_calibration_test.dart` 26 + `test/guide_target_highlight_test.dart` 15 + `test/appbar_help_layout_test.dart` 14；既有 1081 条仅 R26-01 授权改写 1 条 `test/guide_motion_test.dart:72-92` 旧 200ms 洞插值 → 零延迟直切、`:12` 注释同步，不删用例，其余 1080 条 0 改动；全量日志 `E:\dev\_tools\r26_w5_full_test.log`）；`flutter analyze --no-pub lib test` 干净（`E:\dev\_tools\r26_w5_analyze.log`）；OCR 18 张 / 221 行 / 14,385 B / SHA256 `D8CC3F5FFDF17EC23068BF305EA447B9E9BA50692685A9E2E3287132F53D6903`，与 `w5r23w5_all.txt` 逐字节 0 差异（`E:\dev\_tools\r26_w5_compare.txt`；在代码 commit `912c11b` 上运行，OCR / 切块 / 解析 0 改动）；本地 release 构建 `0.4.6+56` **100,755,265 B** / SHA256 `8D7476E5CF5836F84BFF94758800E9CDB48548BECD77B57F5EC67A95DDA7197E`（`assembleRelease` 533.1s；较 0.4.5 大 65,572 B；versionCode 56 / minSdk 26 / targetSdk 36 / arm64-v8a / debug 签名；**已发布 v0.4.6**，2026-12-26；产物与校验见 `交接/发布-v0.4.6-记录.md`）；真机 PPA-AL20（Android 10）快测通过：`?` 左上 / 4 动作右上、帮助/引导新文案、重置校准（SnackBar + 推荐重算）、冷提示 +0.03（累计 +0.03/+0.06）、正好零写入（拉库 `feedback=None` 且 bins 不变）、引导本体高亮 / 滚动跟随；冷启动 COLD 989ms / 1 帧；`installed_base.apk` = 构建产物（match=True）；恢复 `ALL_IDENTICAL=True`；终态 = `0.4.6+56` release + 用户数据（`pre/` 保留）；具体见 `docs/开发日志.md` 顶部 R26 条目、`E:\dev\_tools\r26_w5_device\README.md` 与 `交接/发布-v0.4.6-记录.md`。**已发布 v0.4.6（2026-12-26）**：tag `v0.4.6` → 构建 commit `612f6ae`。

### 试衣间三栏重做 + 穿衣标准 −0.06 clo（0.4.7 · R27，已发布 v0.4.7）
> R27（2026-12-27），版本 `0.4.7+57`（versionCode 57 / versionName 0.4.7；基线 `78d37de`，构建 commit `0c4cb64`（C2，发布前小修））。**已发布 v0.4.7**（2026-12-27；release https://github.com/zFe3/-APP/releases/tag/v0.4.7 ；记录 `交接/发布-v0.4.7-记录.md`）。发布前小修：`_emptySlotRow` 去掉行首 `+` 图标与 `SizedBox(width: 3)`，只保留「＋槽名」+「空」（测试 1163 全绿；真机复核无双加号）。本轮不改 schema（仍 v10）/`pubspec.lock`（无新依赖）；不改 `OutfitEngine` / `OutfitService` / `fitting.dart` 逻辑与 `evaluateFitting` 公式、`OutfitMannequin` 既有行为、通知 / `daily_brief` / 课表 / 待办 / 洗衣 / 锁定通知 / 专注 / 帮助 / 引导 / AppBar R26；不新增帮助页（试衣间仍无 `?`）。

- **穿衣标准 −0.06 clo（W1）**：`ThermalParams` 新增 `demandOffsetClo = -0.06`；`needLo` 只对**躯干 / 上肢 / 下肢**生效：躯干 `max(0, torsoThermal(t) + torsoWindBonus*windStress + offset)`、上肢 `max(0, armsThermal(t) + offset)`、下肢 `max(0, legsThermal(t) + offset)`；头/手/脚需求与 `headAccessoryTrigger` / `beanieTrigger` / `gloveTrigger` 不变。中性温度 / `rPerDegree*` / `max*Thermal` / 舒适带常量（`bandHi`/`bandHiFor` 随新 `needLo` 同公式派生，腿仍用 `legBandScale/legBandSlack`） / 惩罚权重 / 风·雨常量 / PE / 安全上限 / `rBias` 校准箱与步长（±0.03 / ±0.45） / 重置校准全未动；`offset=0` 时与旧值逐项一致。预期与真机表现：同样天气需求略降 → 推荐略轻一档；冷热结论 / `fitLabel` / 试衣间评估随新需求重算（既有用户 `calibration_bins` 偏置保留，可在首页「重置校准」清零）。
- **三栏布局（W2）**：左人物模型（约 36%，展开右栏时 34%）/ 中已穿清单 + 空槽行（展开 26%，闭门时吃掉右栏让出的宽度 ≈45–47%）/ 右衣柜门（闭门窄条 60dp，展开 40%；三列宽度用 `TweenAnimationBuilder` 200ms 同时插值，减弱动效直切）。摘要条 / 完成按钮 / AppBar / 加载与错误态 / 既有 key 保留。
  - **左栏**：`FittingMannequin` 保留 5 落点（头 / 上身 / 下装 / 脚 / 配件兜底）、定位高亮、空槽虚线占位（`fitting-empty-<slot.name>`）、层图例与分层顺序；**模型件不再包拖拽**（旧「拖模型件脱下」退役）。新增**拎起**：选中件上移 13 画布 px + 放大 1.05（围绕该件绘制外接框中心）+ 主色描边/光晕 + `fitting-lifted-<partId>`（200ms；减弱动效直切；未选中件不动）。
  - **中栏**：`fitting-middle-list` 按 `kFittingGroupOrder` + 层顺序列 9 槽（上内 / 上中 / 上外 / 外壳 / 秋裤 / 下装 / 鞋 / 头饰 / 配件）；有件槽为已穿行 `fitting-worn-<partId>`（色块 `fitting-worn-swatch-<partId>`、名称、层标签；内置 `acc-*` R27 时只展示/可点选不可拖（R28 阶段一起可拖穿脱，见下）），无件槽为紧凑空槽行 `fitting-slot-<slot.name>`（「＋槽名」+「空」）；选中行 `fitting-selected-<partId>`（主色边框/底色）。真实 DB 已穿件可长按拖回右列（feedback「<名> → 放回衣柜」）；R28 阶段一起内置配件也可拖回（feedback「<名> → 脱下」）。
  - **右栏**：三态 `closed | categories | group`——`closed` 为 60dp 衣柜门按钮 `fitting-wardrobe-door`（Phosphor `coatHanger` +「衣柜」）；`categories` 列 6 类别 `fitting-group-<group>`（上内 / 上外 / 下装 / 鞋 / 头部 / 配件）+ `fitting-wardrobe-close`；`group` 有 `fitting-wardrobe-panel` / `fitting-group-title` / `fitting-wardrobe-back` / `fitting-wardrobe-close` / `fitting-group-list`，R27 时只列该类**可穿且未穿的真实件**（清洗中 / 晾晒中 / 已归档 / 已删 / 已穿 / 内置不列；空组 `fitting-group-empty-<group>`）；R28 阶段一起合并内置配件候选（见下），卡片 `fitting-item-<id>`（名称 / `保暖 N` 或「不参与保暖」/ 颜色色块与色名 / `层 · 槽位`）可长按拖拽。整列为 `fitting-wardrobe` 脱下目标；拖已穿件时显示 `fitting-wardrobe-drop-highlight`。
- **交互（W2）**：点已穿件 → 选中 + 拎起 + 右栏自动展开 `fittingGroupOfSlot(part.slot)`；再点同件 → 取消选中（撤拎起）+ 右栏回 `closed`；点另一件切换；手动 `back`/`close` 只收右栏、保留选中/拎起；点门始终进 `categories`。右栏件 → 已穿件行：zone 兼容按自动落位（同槽替换；配件同品类替换、不同品类共存；同大区其余按自动落位），不兼容拒绝提示；→ 空槽行：仅 `planFittingDrop` 落位该槽才生效，否则按该槽 zone 拒绝提示；→ 模型落点区：兼容穿/换、不兼容按落点区拒绝（如「这件外套不能放到脚」）；拖到外部 / 摘要条 / AppBar / 右栏自身 → no-op（不写库、不弹拒绝）。真实已穿件拖到 `fitting-wardrobe` → 卸下（空槽行/占位恢复）；R28 阶段一起内置 `acc-*` 也可拖回脱下（见下）。**越规则**（如短袖配厚羽绒、暖天穿羽绒、零下薄外套）仍**放行** + 摘要列 `fitting-rule-*` + 非阻塞 `kManualOutfitHint`。**锁定**：不包任何拖拽（无 `Draggable`/`DragTarget`）、无高亮/拒绝；可点选拎起与浏览子衣柜只读；`fitting-lock-hint` 显示「已锁定，暂不能拖拽换装」（摘要底部另为「已锁定：解锁后才能拖拽换装」）。
- **保存 / 定位 / 配件 / 小屏**：每次成功变化写今日手动方案（`outfits.is_manual=1` + 明细），成功清选中/拎起并回 `closed`，摘要按新标准 `evaluateFitting` 重算；失败回滚 `_view`/`_evaluation` 并提示「换装没成功，请再试一次」。定位：`focusPart` 在套内 → 初始选中/拎起 + 展开其子衣柜；否则按 `focusSlot` 高亮大区 + 展开对应子衣柜（`fitting-focus-label` 文本不变）。配件沿用 R22 规则（同品类替换 / 不同品类共存 / `rValue=0` 显示「不参与保暖」且不计保暖；R27 时内置只展示，R28 阶段一起可拖穿脱 / 可选内置不参与保暖，见下）。小屏 320×480、360×800 无 overflow（中列/右栏/摘要均可滚；展开首帧内容按紧凑布局适配 60dp）。
- **边界与验证**：测试 **1136 → 1163 全绿**（1136 基线 − 旧 `test/fitting_room_test.dart` 25 条双栏用例 + 新 `thermal_standard_test` 15 + 新 `fitting_room_test` 37 条三栏；旧 25 条按授权由三栏 37 条整体替换，逐条映射见 `交接/R27-授权清单.md` §2；既有测试按授权清单改 **B 22 条**（−0.06：`outfit_service` 1、`fitting_rules` 12、`upper_outfit_candidates` 3、`outfit_lock_repository` 1、`outfit_lock_provider` 1、`home_outfit_weather` 1、`outfit_calibration` 3）与 **C 6 条**（三栏/key：`home_outfit_lock` 4、`home_fitting_entry` 2），其余 0 改动；`flutter analyze --no-pub lib test` 干净）；发布前小修后复跑：`flutter test --no-pub` **1163 全绿**（`E:\dev\_tools\r27p_full_test.log`）、`flutter analyze --no-pub lib test` 干净（`r27p_analyze.log`）；测试断言 0 改动。OCR 18 张 / 221 行 / 14,385 B / SHA256 `D8CC3F5FFDF17EC23068BF305EA447B9E9BA50692685A9E2E3287132F53D6903`，与 `w5r23w5_all.txt` 逐字节 0 差异（`E:\dev\_tools\r27_w5_compare.txt`；在 W4 测试 commit `bbadd4a` 上运行；OCR / 切块 / 解析 0 改动；批 6 的 n10 首跑瞬态 `did not complete`，单批重跑 `probe_r27w5r6` 通过并逐字节一致）；**小修不重跑 OCR**（纯视觉、非 OCR 链路）；新 APK `student_overview-0.4.7.apk` **100,755,265 B** / SHA256 `670ABEB4A837E1098993B61238506F323ABCB8B5D4C4639BDA4A05EF6EECD2B7`（`E:\dev\student_overview\build\app\outputs\flutter-apk\student_overview-0.4.7.apk`；构建 commit `0c4cb64`；`assembleRelease` 83.3s；versionCode 57 / versionName 0.4.7 / minSdk 26 / targetSdk 36 / arm64-v8a / debug 签名；与 0.4.6 同大小 100,755,265 B；小修前旧包作废）；真机 PPA-AL20（Android 10）：首轮快测（三栏门→类别→子衣柜、点选拎起、拖换/拖脱/拖加、锁定只读、−0.06 后推荐略轻、重置校准）与数据恢复 `ALL_IDENTICAL=True` 见 `交接/R27-交付.md` 与 `E:\dev\_tools\r27_w5_device\README.md`；小修后（C2）覆盖装新包复核：中列空槽行显示「＋ 外壳 空」「＋ 秋裤 空」无双加号、`pm path` 拉回 = 构建产物（`670ABEB4…ECD2B7`，match=True）、`pre/` 保留，见 `E:\dev\_tools\r27p_w5_device\README.md`。**已发布 v0.4.7（2026-12-27）**；tag `v0.4.7` → 构建 commit `0c4cb64`；README 收口与发布记录见 `交接/发布-v0.4.7-记录.md`。

### 试衣间配件可拖穿脱（0.4.8 · R28 阶段一，已发布 v0.4.8）
> R28 阶段一（2026-12-27），版本 `0.4.8+58`（versionCode 58 / versionName 0.4.8；基线 `a5f8172`，构建 commit `7e728e8`）。**已发布 v0.4.8**（2026-12-28；release [v0.4.8](https://github.com/zFe3/-APP/releases/tag/v0.4.8)；tag `v0.4.8` → 构建 commit `7e728e8`；见 `交接/发布-v0.4.8-记录.md`）。本阶段只做「配件可拖穿脱」；R28 阶段二（UI 彻底改版 / 定制图标 / 样张）待另令、未做。不改 schema（仍 v10）/`pubspec.lock`（无新依赖）；不改 `OutfitEngine` / `OutfitService` / `fitting.dart` 既有规则与公式、`OutfitMannequin`、通知 / `daily_brief` / 课表 / 待办 / 洗衣 / 锁定通知 / 专注 / 帮助 / 引导 / AppBar R26；不新增帮助页（试衣间仍无 `?`）。

- **内置配件纳入可拖穿脱**：`OutfitEngine.accessoryPool` 6 件——`acc-beanie` 棉帽 / `acc-cap` 棒球帽 / `acc-sunglasses` 墨镜 → 头部组 `FittingGroup.head`；`acc-scarf` 围巾 / `acc-gloves` 手套 / `acc-sleevelet` 袖套 → 配件组 `FittingGroup.accessory`。右栏子衣柜候选 = 现有真实可穿未穿件 + 内置配件候选；内置候选需同时满足：属于该组、未穿（id 不在 `_view.parts`）、同品类没有**参与保暖**的真实可穿件（`thermalR(c) > 0`，与 `OutfitEngine._own` 一致；`rValue=0` 的真实可选件不压制内置件）。`acc-cap` / `acc-sunglasses` 构造为可选内置件（`rOverride=0` / `isOptionalAccessory=true`），卡片显示「不参与保暖」、`evaluateFitting` 不计入 `accessoryLines`；其余内置件按 `accessoryPool` warmth 正常计暖；`allowedSlots` / `category` / `slotTag` / `layerTag` 走既有 `FittingItem`。空组提示 `fitting-group-empty-<group>` 仅在「真实件 + 内置候选都空」时显示（如配件组 3 件内置全穿且无真实件）。
- **中列已穿件可拖脱**：真实 DB 已穿件（原有）+ 内置 `acc-*`（head/accessory 槽）都包 `LongPressDraggable<OutfitPartView>`（`Key('fitting-worn-<partId>')` 不变）；feedback 真实件「`<名> → 放回衣柜`」、内置件「`<名> → 脱下`」；拖到右列 `fitting-wardrobe`（整列任意状态）→ `planFittingRemove` + `_applyEdit` 落手动方案：内置件 `clothingId=null` + 名称快照（重启按 `builtInAccessoryIdForName` 还原，schema 不动）；脱下后摘要重算（配件行/结论变化）。
- **交互沿用 R27**：右栏内置件 → 中列已穿件行 = 同品类替换 / 不同品类共存；→ 空槽行 / 模型落点 = 添加；→ 外部 / 摘要条 = no-op；中列内置件 → 非衣柜目标 = no-op；锁定仍全部禁拖（内置卡片 / 内置已穿行均不可拖，点选拎起 / 浏览只读照旧）；定位 / 持久化 / 保存失败回滚照旧。`fittingPartCanRemove` / `fittingRemovableParts` / `isRealId` 旧语义保留（真实件才 true；拖脱统一走新增 `fittingPartCanUnequip`）；域新增 `fittingBuiltinAccessoryItem` / `fittingBuiltinAccessoryCandidates`（纯函数）。
- **边界与验证**：测试 **1163 → 1175 全绿**（新增 `test/fitting_accessory_drag_test.dart` 12 条 = 域 4 + Widget 8；按 `交接/R28-阶段一-授权清单.md` §8 仅改既有 `test/fitting_room_test.dart` 的 T7/T8/T17 三个测试（空组列内置候选 / 内置行可拖；R28A-01..04），其余 1160 条既有断言 0 改动、`fitting_rules_test` 0 改动；`realKinds` 按批复对齐引擎 `thermalR>0`；`flutter analyze --no-pub lib test` 干净）；OCR 18 张 / 221 行 / 14,385 B / SHA256 `D8CC3F5FFDF17EC23068BF305EA447B9E9BA50692685A9E2E3287132F53D6903`，与 `w5r23w5_all.txt` 逐字节 0 差异（`E:\dev\_tools\r28a_w5_compare.txt`；在版本/构建前代码 commit `100e353` 上运行；OCR / 切块 / 解析 0 改动）；APK `student_overview-0.4.8.apk` **100,755,269 B** / SHA256 `9AFE4A41A84ED46E4B6B1EC55754F815D659D1755EEA53DBBEC6C143EE7974A3`（构建 commit `7e728e8`；`assembleRelease` 673.0s；versionCode 58 / versionName 0.4.8 / minSdk 26 / targetSdk 36 / arm64-v8a / debug 签名）；真机 PPA-AL20（Android 10）快测（右栏头部/配件组出现默认配件 → 拖到中列/空槽/模型穿上；中列内置配件拖回 `fitting-wardrobe` 脱下；可选棒球帽/墨镜「不参与保暖」、不计 `accessoryLines`；真实同品类（参与保暖）在柜时内置不出；真实可选件在柜时内置仍出；重启手动方案仍在）与 `pre/` 数据恢复见 `交接/R28-阶段一-交付.md`；证据 `E:\dev\_tools\r28a_w5_device\README.md`。**已发布 v0.4.8（2026-12-28；`0.4.8+58`；release [v0.4.8](https://github.com/zFe3/-APP/releases/tag/v0.4.8)；构建 commit `7e728e8`）；R28 阶段二未做、待另令。**

### 界面与交互（0.4.3 · R23 UI 二期）
- **B 晨光青绿新皮肤 + 主题包结构**：用户 12-23 从 A/B/C 三套候选中选定 **B 晨光青绿**（`docs/ui/r23-candidates.md`，含 17 张样张与落地对照）。`lib/app/design_tokens.dart`：主色青绿亮 `#0E6E63` / 暗 `#7BD6BF`；暖签名（品牌红可读版）亮 `#B8432F` / 暗 `#FF9A84`；琥珀亮 `#8F5E00` / 暗 `#F0C36A`；三层表面亮 `#F2F7F3 / #FFFFFF / #E5F0E9`、暗 `#0C1412 / #141F1C / #1B2B26`；品牌 `#D2503C` 只作 seed / 装饰 / 品牌印记；语义色四组随亮暗切换；圆角 8/14/20/24/28/999（卡片 20、按钮/输入 14、胶囊/徽标 999、弹层 28、Dialog 20、FAB 20、文本按钮 8、列表项 14）；亮色卡片一组两层软影（`0 6px 20px rgba(16,35,30,.08)` + `0 1px 2px rgba(16,35,30,.04)`），暗色仅描边；字阶 `displayMedium 46`、卡头 18（`SectionHeader` 组件级，不动 `titleMedium 16`）、AppBar 20、正文 15/1.55、按钮 13.5、胶囊 12.5、徽标 12/700。**主题包**：`AppThemeBundle / AppThemeSpec / AppThemeTokens`（+ `AppRadii / AppShadowSpec / AppTypeSpec / AppComponentShapes`）；`AppTheme.build(bundle, brightness)` 生成 `ThemeData` + extensions；`AppTheme.light()/dark()/of()` 走默认包 B；**只注册 B**（无切换 UI / 无 `theme_id` 存储），后续加主题=增补 bundle；`AppCard`/`AppBadge`/`SectionHeader`/`AppSnackBar` 及 16 个 features 文件的圆角从 tokens 读取；`AppColors / AppRadius / ...` 保留为默认包 B 兼容常量；插画 / 人形 / 课表内容色未动。**暖签名落点**：锁定按钮（未锁 `secondary`、锁定态 `secondaryContainer/onSecondaryContainer`）、脏衣篓入口（默认 `secondaryContainer`、拖入高亮 `secondary`）、穿搭卡头 `t-shirt` 图标、人形锁标、手动/晾晒徽标、试衣间暖色强调；天气现象图标用琥珀 `tertiary`；换装/主操作/待办/专注仍 `primary` 青绿。对比度实算：正文 on 画布/卡片 **15.12 / 16.39**、次文 **6.28 / 6.81**、主按钮文字 **6.12**、控件描边 **3.11 / 3.37**（暗色正文 **16.47 / 14.91**、主按钮文字 **7.58**）；`design_tokens_test` 等 14 条按 B 更新（授权清单 W2-01~14），新增 `theme_bundle_test` 6 条。
- **Phosphor 图标（P1 自嵌）**：自嵌 `assets/fonts/Phosphor-Regular.ttf`（488,636 B）+ `Phosphor-Fill.ttf`（449,252 B）+ `Phosphor-LICENSE.txt`（MIT + 来源）；`lib/app/icons/phosphor_icons.dart` 为 `@staticIconProvider` 的 const 表（Regular / Fill 各 103 个，码点取 Phosphor 2.1.0 包内表）；**不引 `phosphor_flutter` / `phosphor_icons` 等三方包，`pubspec.lock` 未变**（`pubspec.yaml` 仅加 assets 与两个 font family）。全 App 替换：236 处 `Icons.*` / 24 文件 / 110 个旧图标 → 94 个 Phosphor 名（Regular 216 + Fill 20），`lib/` 已无 `Icons.*`；按语境拆分（衣柜/入口 `coat-hanger`、今天穿什么/上身/换装 `t-shirt`、雪 `cloud-snow`、保暖层 `snowflake`、外层 `coat-hanger`、脏衣篓 `basket`、洗衣 `washing-machine`、`error_outline` → `warning` / `x-circle` / `warning-circle`、`inventory_2` → `tray` / `archive` 等）；Fill 仅用于选中/激活/锁定/完成/主操作/危险/成功/状态（20 处）；首页 4 个 `IconButton` + 非 `IconButton` 的 `AppHelpButton` 契约不变（R26 起 `?` 移到左上、4 个操作仍在右上，见「体验快修（0.4.6 · R26）」）。W3 授权 27 条断言改 Phosphor 常量，新增 `phosphor_icons_test` 7 条（码点 / 家族 / Regular=Fill 同码点 / 206 常量 / 无 `Icons.` / 无三方包 / 字体与 MIT）；完整映射与执行结果见 `docs/ui/r23-icon-map.md`。APK 字体树摇：Regular 488,636→26,132 B、Fill 449,252→2,780 B（APK 内两字体 + LICENSE 1,705 B、MaterialIcons 2,408 B、CupertinoIcons 844 B；`FontManifest.json` 含 `PhosphorRegular` / `PhosphorFill`）。
- **引导动效（W4；R23 历史，R26 起改为本体高亮/零延迟）**：R23 时 `quick_start_guide_overlay.dart` 高亮洞同长非空时 ~200ms 矩形插值（`_AnimatedSpotlight`，`AppMotion.easeOut`；滚动中从当前显示值续到新值，停止后 200ms 收敛、结束不排帧）；首帧 / 空 / 数量变化 / 减弱动效直切；步骤卡片 `AppReveal`（淡入 + 4px 上移，200ms）、进度 160ms + 2px、按钮 `PressScale`（0.97 / 120ms）；减弱动效仅 120ms 淡入、无位移/缩放；引导卡视觉走 B tokens（sheet 28、pill 999、主色青绿、洞描边 / 圆角）。**R26 起**：删 `_AnimatedSpotlight` / 200ms 插值，洞=当前锚点直切，改「本体高亮」（洞外 `scrim@0.64` 压暗、洞内 `primary@0.10` 提亮、主色 0.40 光晕宽 6 σ4、2.25 描边、圆角 20）；卡片 / 进度 / 按压 / 减弱动效保留。**5 步内容 / 顺序 / 锚点不变（R26 仅按批准同步第 5 步正文）**，R21 补丁行为保持；R23 时既有 guide 断言 0 改动，新增 `guide_motion_test` 6 条（R26-01 授权改写其中 1 条为直切断言）；决策记录 `docs/ui/r23-guide-motion.md`（R23 历史；R26 现行规则见「体验快修（0.4.6 · R26）」）。
- **R21 矮屏引导回归（生产侧适配）**：B 字号让引导卡长高 → 320×480 课表步空态入口被滚出 20px；W2 在**生产侧**调引导卡内边距 `lg→md`、两处组间距 `md→sm`、正文行高 1.55→1.45，`guide_patch_test` 10/10；未改测试，未改 5 步内容 / 文案 / 顺序 / 锚点。
- **边界与验证**：R23 只动视觉 / 图标 / 引导动效，不改业务 / 算法 / schema（仍 v10）/ 状态机 / 页面结构 / 文案 / Key；无新 pub 依赖（`pubspec.lock` 未变，仅新增字体资产）；`flutter test --no-pub` **999 全绿**（既有 980 条断言中仅授权清单 41 条改动：W2 14 + W3 27、W4 0；其余 0 改动；新增 19 条 = `theme_bundle_test` 6 + `phosphor_icons_test` 7 + `guide_motion_test` 6）；`flutter analyze --no-pub lib test` = No issues found；APK `0.4.3+53` **100,689,693 B** / SHA256 `05BCB253690A9FFD0083BF95FFCB3BCAA6C595868537425DAE1DF4F3E149A1C8`（相对 0.4.2 +4,344 B；`assembleRelease` 89.4s / 总 93.1s；构建 commit `9b3775e`）；真机截图见 `E:\dev\_tools\r23_w5_device\`（首页 / 试衣间 / 设置 / 引导亮暗）；OCR 18 张 221 行 0 差异（`E:\dev\_tools\r23_w5_compare.txt`）；真机终态 0.4.3+53 release + 基线 v10 数据（`E:\dev\_tools\r23_w5_device\README.md`、`final_check.txt`、`icon_compare_old_vs_new.png`）。**已发布 v0.4.3（2026-12-24，下载与校验见 `## 下载`）；R19 首页聚合卡 + R19 补丁已发布 v0.4.4（`0.4.4+54`，2026-12-25）；Unipage 改名待补。**

### 界面与交互（0.4.0）

> 以下为 0.4.0 当时的落地记录；配色、圆角、字阶、图标已由 0.4.3 的 B 晨光青绿 / Phosphor 主题包取代（见上「界面与交互（0.4.3）」），通用组件、首页结构、轻量动效规则继续有效。

- **设计系统 + 亮/暗主题**：新增设计 tokens（`lib/app/design_tokens.dart`）与亮/暗两套 `ThemeData`（`lib/app/app_theme.dart`）：暖白画布 / 白纸卡片 / 太阳底三层色，品牌色 `#D2503C` 作 seed 与点缀，语义色（成功 / 警告 / 危险 / 信息）随亮暗切换；间距 4/8/12/16/20/24、圆角 8/12/16/20（底部弹层 28）、统一字阶与卡片层级。正文 / 次要文字 / 主色 / 语义色在亮暗两套都 ≥4.5:1（`test/design_tokens_test.dart` 逐对断言）。
- **通用组件**：`AppCard` / `SectionHeader` / `EmptyState` / `AppBadge` / `AppSnackBar` / `AppBottomSheet`（`showAppBottomSheet`：圆角 28 + 拖拽条 + 标题，进 280ms / 出 140ms）+ 按压/淡入/状态过渡组装件；首页卡、衣柜、脏衣篓、课表、待办、专注、设置、首启全量替换，页面内不再各写一套 `Card` / `SnackBar` / 裸弹层。
- **首页重排**：天气卡 → 今天穿什么（体育课选择一行 + 模型 + 明细 + 锁定 / 脏衣篓 / 待洗）→ 待办卡 → 专注卡；天气卡体感大数字与高低温分层（修复窄屏横向溢出）；脏衣篓入口收进穿搭卡卡头，待洗角标与状态徽标语义化；锁标记只留两处（卡头「已锁定」按钮 + 人形锁徽标）；换装面板说明收成一行。
- **二级页统一**：设置页 6 分组（城市与定位 / 提醒 / 课表 / 天气源 / **使用贴士** / 关于；底部保存栏固定）；衣柜 / 脏衣篓每件一行 `AppCard`（图标块 + 名称 / 属性 / 明细 + 状态徽标 + 原菜单/动作）；课表周次栏 / 未排课 / 空态 / 导入菜单 / 周次弹层 / 改课面板 / 校对页统一，网格与字段顺序不变；待办分组头 + 行卡（行卡不做整卡按压，勾选是高频操作）；专注计时卡 / 时长卡 / 告警语义色；首启分组卡与设置同一套语言。
- **轻量动效**：按 `emilkowalski/skills` 原则（只取原则 + Flutter 映射，MIT，原文 `docs/ui/skills/`）落：按压 `scale(0.97)`/`0.985` 120ms、状态切换 200ms（起 0.96 + 淡入，不从 `scale(0)`）、提示 200ms 淡入 + 4px、弹层 280ms/140ms、拖拽落点只变色 120ms、SnackBar 统一外观；减弱动效（`MediaQuery.disableAnimations`）时位移/缩放归零、保留 120ms 淡入；高频操作（待办勾选、开关、周次、计时、滚动）与换一套内容不做动画；触觉仅锁定/解锁、拖拽替换/丢脏衣篓、反馈 chip 三处语义。决策表 `docs/ui/motion-decisions.md`、自查 `docs/ui/emil-review.md`、设计规则 `DESIGN.md`。
- **边界**：0.4.0 只动视觉/交互层，schema 仍 v9（19 表、无迁移）、无新依赖、不改业务逻辑/算法（仅修复反馈落库按注入时钟取当天行的一行日期缺陷）；既有 778 条断言中仅 5 处经批准适配（设置页 3 处 `ensureVisible` + 换装面板 2 条旧文案改负断言），测试总数 859；**不做**：自定义字体、主题皮肤、iOS、R19 聚合卡、R21 引导/帮助。

### 新手引导与使用帮助（0.4.1）
- **首启「快速上手」分步引导**：完成「开始使用」后首次进首页自动弹 5 步——① 首页天气 + 今天穿什么；② 穿搭卡：换一套 / 锁定 / 长按部位换装 / 拖进脏衣篓（锁定后拖进只标「待洗」）；③ 课表：截图 / PDF 导入 + 体育课自动判断；④ 待办与专注：快速添加、起止日期、专注钟；⑤ 衣柜与脏衣篓 + 设置里的城市定位与每日提醒。深色蒙层 + 目标区域镂空高亮（**R26 起「本体高亮」**：洞外 `scrim@0.64` 压暗、洞内不压暗并叠主色轻提亮 + 主色 2.25 描边 / 光晕；R23 及以前为黑遮罩 + 2px 描边，见「体验快修（0.4.6 · R26）」）+ 底部分步卡片；可「跳过」「上一步」「下一步 / 完成」；不引新依赖（内置 `Stack`/`CustomPaint` 自实现）；320×480 不溢出；引导期间遮罩阻断下层点击。
- **引导期间可滚动 + 高亮完整可见（R21 补丁，2026-12-23 重出 `0.4.1+51`）**：蒙层只拦点击、不吞纵向滚动——在蒙层上上下拖动会滚动当前页（首页 / 课表页；课表空态入口也能拖到卡片上方），点下层仍被拦截不误触；高亮洞随滚动、异步加载与布局变化**逐帧跟随**（不再「稳定即停」后停在旧位置；引导关闭即停止，空闲不排帧；R26 起洞=当前锚点直切、无 200ms 插值，滚动中最多滞后 1 帧测量）；进入每步按**卡片实际顶边**把目标滚进「卡片以上可见区」（首页含待办/专注步、课表步通用；首页列表底部预留卡片高度，待办步的专注卡、穿搭卡余下都能滑到卡片上方看全；目标比可见区高时先对齐顶部、可继续拖动看余下）；**引导期间系统返回键被吞掉**（课表步按返回不再 pop 课表、不退化整屏遮罩），跳过/完成后恢复。
- **只弹一次、老用户不打扰**：`user_profiles.guide_version`（schema v9→v10，迁移前备份 `app.db.v9.bak`）；新用户首启走完 / 跳过写当前版本，重启不再弹；老用户从旧库升级时迁移视为已看当前版本，不自动弹全屏；`kCurrentGuideVersion` 常量预留后续版本（以后新增功能可只对未看版本提示）。
- **随时重看**：设置页「使用贴士」之后新增「帮助」组——**新手引导**（重放首启引导）与 **使用帮助**（帮助中心）；各页「?」帮助弹层与帮助中心也都有「重看引导」。重放不写库、不改已看状态，可重复打开；从任意页重看会先回首页再开始。
- **各页「?」帮助**：首页 / 课表 / 待办 / 专注 / 衣柜 / 脏衣篓 / 设置 7 页都提供「?」帮助（自定义按钮，不是 `IconButton`，既有 AppBar 图标计数不变）；**R26 起统一在左上**（`AppPageAppBar`：根页 `leading` 仅 `?`（56）；二级页 push 后为返回键 + `?` 并排（96），返回键最左、`?` 紧随；首页 4 个 / 课表 2 个操作仍在右上；R23 及以前在 AppBar 末尾，见「体验快修（0.4.6 · R26）」），点开该页「怎么用」底部弹层（4–6 条步骤 + 关键手势 / 按钮说明 + 「重看引导」「知道了」）。
- **使用帮助中心**：8 类主题（天气与穿搭 / 衣柜 / 洗衣·脏衣篓 / 课表 / 待办 / 专注 / 提醒 / 常见问题），常见问题含「为什么推荐变了」「课表为什么少了几节」「锁定后拖进脏衣篓为什么只标待洗」「为什么提醒会晚几分钟」「不填和风 Key 也能用吗」。帮助条目集中在 `lib/features/help/help_content.dart`，全离线、无埋点、无版本号（R26 同步了首页入口与课表两处文案；8 类主题 / FAQ 数量未变）。
- **空态补齐下一步**：课表空态（先导入课表 → 自动判断体育课）、衣柜空态（添加后回首页有推荐）、待办空态（快速添加 / 回首页输入）、脏衣篓空态（长按拖衣入口）；用 `EmptyState.nextHint` 新参数，旧标题 / 说明 / 按钮逐字保留。
- **城市选择精简（0.4.1）**：设置页与首启页都只留「当前城市」+「使用当前位置」+「搜索城市」；删除 8 个内置预设与 `kCityPresets` / `selectPreset` / `upsertPreset` / `city_presets.dart`；首启必须先选定城市才能「开始使用」；凭据「保存」不再写 / 覆盖城市；「测试连接」用当前城市坐标，无城市时先提示设置城市。详见「定位与城市」。

### 天气
- 双源合并：Open-Meteo（免 Key）+ 和风天气（BYOK），气温差 ≤1.5℃ 才取均值，超过则回退并降置信度。
- 五状态仓储：`fresh` / `cachedFresh` / `cachedStale` / `quotaExhausted` / `failed`。
  取数失败不会变成「没有结果」——有缓存就给缓存并标时效；API 配额计数落库，进程被杀也不清零。
- 天气卡显示今天/明天的气温区间、体感、风级、降水概率，以及早/中/晚三段的体感差异。
- **实时天气现象（0.3.7）**：逐小时取 Open-Meteo `weather_code` 并随缓存保存（`HourlyPoint.weatherCode`；缓存 JSON 键 `wc`；和风只有 `condition` 文本时按同一组现象词兜底）。映射：0 晴 / 1–2 多云 / 3 阴 / 45,48 雾 / 51–57 毛毛雨 / 61–67 雨 / 71–77 雪 / 80–82 阵雨 / 95–99 雷雨；不在表内的码不硬猜。天气卡与穿搭卡共用 `weatherNowOf` + `WeatherNowRow`：只取**当天**最近整点，显示「现象 · 当前气温 · 体感」（如 `晴 · 当前 -1℃ · 体感 -5℃`），两处逐字一致；没有现象数据或缓存停在昨天时不显示天气行（不硬编占位）。原「体感大数字 = 白天均值 / 气温区间」口径不变。

### 定位与城市（0.3.7；0.4.1 起精简为定位 + 搜索）
- **设置页城市选择（0.4.1）**：只保留「当前城市」+「使用当前位置」+「搜索城市」；8 个内置预设与预设代码已删除。定位 / 搜索选定后**立即**写库并设默认；底部「保存」只保存和风凭据，不再写 / 覆盖 / 造城市；「测试连接」用当前城市坐标，没有城市时先提示「请先设置城市（使用当前位置或搜索城市）」。
- **首启页城市选择（0.4.1）**：同样只有「使用当前位置」+「搜索城市」；选定后显示城市名（可重新定位 / 重搜），未选城市点「开始使用」给中文提示且**不写库**；选好后才写 `cities` + `user_profiles.default_city_id`（新用户 `guide_version=0`，进首页后弹首启引导）；和风 Key 仍可选、底部固定「开始使用」布局不变。
- **搜索城市（只搜城市名）**：中文或拼音城市名 → Open-Meteo Geocoding（`geocoding-api.open-meteo.com/v1/search?name=…&language=zh&count=8`，无 Key、不填经纬度）；结果列表显示「城市名 + 省份 · 国家」，同名城市可区分；选中 → 写 `cities` + 设 `user_profiles.default_city_id` → 刷新天气 / 穿搭 / 每日通知。空输入提示「请输入城市名」、无结果「没有找到这个城市，换个城市名试试」、网络或服务失败「搜索失败，请检查网络后重试」，都不写库。
- **使用当前位置（GPS）**：引入 `geolocator`（MIT，14.0.1），只申请前台定位（Manifest 仅加 `ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION`；不申请后台定位、不做地图 SDK / 地图展示）；运行时申请，拒绝 / 永久拒绝给中文说明 +「去设置」打开应用信息页，定位服务关闭给「去开启」打开系统定位设置，定位超时 / 失败给中文提示且不写库。
- **最近城市名**：取到坐标后调无密钥逆地理 BigDataCloud `reverse-geocode-client`（`localityLanguage=zh-Hans`；实测 `zh` 对大连返回繁体「大連市」，`zh-Hans` 返回简体「大连市」；总超时 ≤4s）：取城市名（`city` 优先、`locality` 回退）+ 省 / 国家 + 坐标写 `cities` 并设默认。逆地理失败 / 超时 / 空名 → 降级城市名「当前位置」+ 坐标（复用固定行），不阻塞定位；不自己编造城市名；`中华人民共和国` 缩写为 `中国`。
- **去重**：复用 `cities` 表（本表结构未变；当前 schema v10）：同 `remoteId` → 同名且 `admArea` 不冲突 → 坐标各差 ≤0.1° 近似，命中则复用并更新（例如搜索「大连市」复用已有「大连·凌水」行，`default_city_id` 不变）。
- **刷新**：写库后作废当天天气缓存 → invalidate `profileProvider` / `defaultCityProvider` / `weatherProvider`（穿搭系随依赖自动重算）→ 用最新缓存重排下一次每日通知；天气拉完仍走既有 `onWeatherLoaded` 重排。
- **不做**：地图展示 / 地图选点 / 接地图 SDK；手填经纬度；后台定位；逆地理失败时自造城市名。

### 穿搭（v2 分区热模型）
- **按部位分别算需求**：上身、胳膊、下身各自有舒适区间，再按衣柜实际供给做匹配。
  这是 v1 最大的结构性缺陷——v1 把全身压成一个热阻总和，于是「上身够暖、下身差一截」也算过关。
- **非对称惩罚**：少了罚得重（3.0 线性），多了罚得轻（1.0 平方）。宁可略捂，不能冻着。
- **风是减法不是加法**：风不增加保暖需求，只削弱不防风那几层衣服的有效热阻（v1 用「防风热阻加成」，和体感温度里已经含的风寒重复计了一次）。
- **衣柜可行性分档**：给出解的同时算 `coverage`（最紧部位的满足率）。低于 0.85 会明说「衣柜不足以应对 −15℃：上身缺 0.3，建议补一件更厚的外层」，而不是硬凑一套看着像样但会冷的东西。
- **早晚温差**：主方案按早上出门的体感求解，再给「中午能脱哪一件」和「傍晚要不要加回来」。中午那一档靠逐层做减法验证（`OutfitEngine.inspect`），不会凭空换一身。
- **体育课**：区分室内/室外。室外给两阶段——「路上 / 8:00」全副武装出门，到操场脱掉保暖中层只留防风外壳；室内会加一段「下课回程，刚运动完最容易着凉」。
- **配件分两类**：围巾/手套/棉帽**参与保暖计算**（有对应部位需求才触发，30℃ 大风不会给围巾）；棒球帽/袖套/墨镜只是提示，不影响保暖。
- **鞋与衣共用同一套降水判据**：湿冷且下雨才强制防水鞋，只是「带伞即可」的雨天不让鞋跟着换季。
- **穿衣标准 −0.06 clo（0.4.7 · R27）**：躯干 / 上肢 / 下肢需求统一下调 0.06 clo——躯干先叠加风需求再减偏移、三部位最后与 0 取大；头 / 手 / 脚需求与配件触发阈值不变；中性温度 / 斜率 / 上限 / 舒适带 / 惩罚权重 / 风·雨 / PE / 安全上限全未动（`bandHi` 随新需求同公式派生）。同样天气下推荐略轻一档，冷热结论 / `fitLabel` / 试衣间评估随新需求重算；`demandOffsetClo: 0` 时与旧口径逐项一致。既有用户 `calibration_bins` 偏置保留（可首页「重置校准」清零）。
- **平手排序口径（R27 说明）**：候选罚分在 `tieEpsilon` 内视为等价、按衣物 id 排序。真实数据用数据库 id（`cN`/`sN`）；若改用演示清单原始 id 直算，个别温度会选出不同但等价的推荐（例：−10℃ 数据库口径 = 薄长袖 + 卫衣 + 小羽绒外套 + 加绒冬裤；演示口径 = 保暖秋衣 + 薄外套（中层）+ 小羽绒外套 + 加绒冬裤；评估同为 `0.36 / 0.28` 正好）。真实使用走数据库 id，不影响推荐质量；测试夹具按各文件数据源取口径。

### 衣柜
- 本地 drift 数据库（19 张业务表，schema v10；0.4.1 起）。衣物与鞋**可自己录入、编辑、归档**，也能从「常用清单」勾选现成的。v10 不可降级；从 v9 覆盖安装会先把旧库备份成 `app.db.v9.bak`（从 v8 升级备份 `app.db.v8.bak`，从 v7 升级备份 `app.db.v7.bak`，从 v6 升级备份 `app.db.v6.bak`，从 v5 升级备份 `app.db.v5.bak`，从 v4 升级备份 `app.db.v4.bak`），降级需要清数据重导。
- 录入只问用户感知得到的属性：类别、厚薄 1–10、长短袖、防不防风、防不防水；热阻这类内部量由算法换算。
- 鞋单独一柜：鞋型、保暖、透气、防滑、防水——雨靴、防水鞋套都能自己加。
- **四类分法**：上身（内搭 / 外套）、下身（裤子 / 裙子）、特殊（连衣裙 / 旗袍）、配件；配件勾掉「参与保暖」就不用填厚薄，也不会被算进保暖。

### 洗衣 / 脏衣篓（0.3.5）
- **数据**：`clothings` / `shoes` 各加 `laundry_done_at`（NULL = 清洗中；非空 = 已洗完时刻）与 `dry_days`（NULL = 默认 2 天，可改 1–7 天）；`status` 沿用 `laundry`。schema **v7→v8** 只加这四列，升级前备份 `app.db.v7.bak`，旧数据两列均为 NULL；v8 不可降级。
- **入口**：首页穿搭推荐上方、靠右的「脏衣篓」篮子（带数量角标；**不放 AppBar，也不进衣柜页 AppBar**）；有推荐时旁边提示「长按衣服拖进脏衣篓」。
- **拖入**：长按今日穿搭卡里落库的衣 / 裤 / 鞋 / 自有配件，拖到篮子上松手 → 该件置 `laundry`、`laundry_done_at=NULL`（清洗中）；拖到别处不生效。内置配件（没有数据库行，如内置棉帽 / 围巾 / 手套）只展示、不能拖。衣柜列表每一项的「更多」菜单保留「放进脏衣篓」兜底入口（衣、鞋都有）。
- **脏衣篓页**：两段「清洗中（待洗）」「晾晒中（还剩 N 天；各件倒计时不同时标题写『按件倒计时』）」；顶部「洗衣服」一次性把清洗中的全部 → 晾晒中（`laundry_done_at=now`，默认 2 天），已在晾晒中的不动。每件可单独「已洗完」（清洗中→晾晒中）、「改回清洗中」、「已可穿」放回衣柜/鞋柜，并可改晾干天数 1–7 天。
- **按天结算**：可穿日 = 洗完日 + N 天（**日期比较 `today ≥ 洗完日 + N 天`**，不按小时）；洗完当天「还剩 N 天」、次日「还剩 N-1 天」、可穿日 00:00 起到期自动回 `available`；到期结算在 App 启动 / 回前台、打开衣柜、打开脏衣篓时执行。晾晒中显示「还剩 N 天 / 今天可穿」，到期自动回可穿（通常打开脏衣篓时已直接回到衣柜，不再留在晾晒段）。
- **推荐**：`wardrobe_repository` 的 `available` 只返回可穿；清洗中 / 晾晒中不进推荐、「换一套」与反馈重算；到期后重新可被推荐。
- **不做**：洗衣统计、「该洗了」提醒、按件清洗耗时。

### 今日穿搭卡：锁定 + 人体模型换装（0.3.6）
- **人体模型**：穿搭卡里用不依赖照片的简笔人形展示当前这一套（帽/墨镜、上身内层/中层/外层/外壳、下身、鞋、配件）；短袖 / 长袖 / 卫衣 / 薄外套 / 羽绒 / 冲锋衣 / 短裤 / 长裤 / 裙 / 连衣裙 / 各类鞋 / 帽 / 围巾 / 手套 / 袖套 / 墨镜各有样式；颜色优先用衣柜里记的 `color`，没记则按品类给默认色；缺上身 / 下装 / 鞋时显示「未选…」占位。名称与部位可通过长按/Semantics 读到。
- **锁定**：穿搭卡标题行右侧是开锁/闭锁按钮；点一下把**当前展示这一套**按当天 `YYYY-MM-DD` 写进 `outfit_locks` 快照（部件 id/名称/品类/颜色、鞋、fitLabel、时间线、提示、体感），卡上显示闭锁 +「已锁定」。锁定时**不重算、不 `saveToday`**；换一套 / 反馈 / 模型替换都禁用并提示；「调整衣柜」仍可用但不改锁定卡。重启仍锁、次日自动失效；解锁回到与未锁定相同的 recompute 入口（第 1 套，不含待洗/晾晒件）。
- **待洗徽标**：锁定时把衣服从卡片拖进脏衣篓（或衣柜菜单「放进脏衣篓」）→ 该件仍在原位，名字后跟徽标：清洗中「待洗」、晾晒中「晾晒中（剩 N 天）」、回可穿消失；徽标与模型上的是同一数据源；已进篓的件不再可拖。未锁定时保持 0.3.5 行为（拖走即剔除重算补位）。
- **换装（0.3.6 → 0.4.2）**：0.3.6 起为「长按部位弹备选、拖到模型对应部位替换」；0.3.7 起上身加「外层 + 内层」两组候选面板；**0.4.2 起整套换成「试衣间」双栏拖拽换装（见下「试衣间」），旧长按候选面板（含上身上下层两组与下装/鞋/头/配件单槽位面板）退役**。历史行为：替换结果即今天用户穿搭——写当天 `outfits.is_manual=1` + `outfit_items` / `outfit_shoes`，重启仍在；「换一套」覆盖手动结果并给提示；手动方案上的反馈只写校准、不重算覆盖手动；手动换件保留已有点评；替换后点锁定，锁的就是当前手动这套。这些口径 0.4.2 继续沿用。
- **换装面板补强（0.3.7，0.4.2 起退役）**：原「长按上身任一部件 → 外层/内层两组候选 → 拖到同层替换候选所属槽位」面板与下装/鞋/头/配件单槽位面板已在 0.4.2 由试衣间取代；纯映射/分组规则（`candidatesForPart`、上身上下层分组）保留在 `outfit_candidates.dart` 复用为试衣间自动判定依据与单测覆盖。
- **天气行（0.3.7）**：穿搭卡在模型上方显示当前天气现象 + 当前气温 / 体感（与天气卡同一个 `WeatherNowRow`，见「天气」）；随 `OutfitView` 一起进锁定快照，锁定后刷新天气不改锁定卡；无现象数据时不显示。
- **数据**：schema **v8→v9** 只新增 `outfit_locks`（`brief_date` 唯一、`snapshot_json`、`created_at`）；旧表结构/旧数据不动，升级前备份 `app.db.v8.bak`；v9 不可降级。手动方案复用已有 `outfits.is_manual`。
- **0.3.7 / 0.4.0 未改 schema**：当时仍 v9、19 张表；天气 `weather_code` 只进 `HourlyPoint` 缓存 JSON（`wc`），城市 / 定位复用 `cities` 与 `user_profiles`，不新增表 / 列、无迁移、无新备份；0.4.0 UI 优化同样不动表结构。**0.4.1 v9→v10** 只给 `user_profiles` 加 `guide_version`（INTEGER NOT NULL DEFAULT 0；旧用户迁移时置当前版本），`cities` / 穿搭 / 衣柜 / 课表 / 待办 / 专注等旧表结构与旧数据不动；升级前备份 `app.db.v9.bak`。
- **不做**：不锁未来/历史、不多套同时锁、不设定时解锁、不做真实照片抠图 / 3D / 动画、不做历史穿搭日历；不改穿搭算法公式与洗衣状态机。

### 试衣间：左人物模型 + 右衣柜双栏拖拽换装（0.4.2，R27 起改为三栏；本节为 R22 历史）
> R27（0.4.7）起改为「左模型 / 中已穿清单 / 右衣柜门 + 子衣柜」三栏，并新增选中拎起、空槽行、已穿件行落点；模型件拖拽退役（脱下统一走中列行 → 右衣柜）。现行规则见上方「试衣间三栏重做 + 穿衣标准 −0.06 clo（0.4.7 · R27）」；以下保留 R22 双栏记录。R28 阶段一起内置 `acc-*` 配件也可拖穿脱、右栏合并默认配件（见上「试衣间配件可拖穿脱（0.4.8 · R28 阶段一）」）。
- **入口与旧面板退役**：穿搭卡操作行新增「换装」按钮；长按模型任一部位也可进入（带入定位该部位/层：顶部显示「定位：上身外层」等，对应落点高亮，右栏滚到对应分组）。**旧 R18 长按候选面板（`upper_outfit_candidates.dart` 的「上身换装」外层/内层两组，以及下装/鞋/头/配件单槽位面板）退役**：入口与面板 UI 删除；`candidatesForPart` 与上身上下层映射/分组规则保留在 `outfit_candidates.dart` 复用为自动判定依据。锁定时「换装」按钮禁用、长按只给中文提示；试衣间内部也检查锁定状态，锁定时禁拖。
- **左栏（约 46%）**：沿用 R20/R21 简笔人形与设计 tokens；层图例「内层 / 外层 / 配件」（色块 + 轮廓色）、当前分层顺序（如 `内层 → 中层 → 外层 → 鞋`）、空槽虚线占位（`内层 / 中层 / 外层 / 外壳 / 下装 / 秋裤 / 鞋 / 头部 / 配件`）；5 个落点大区：头部、上身、下装、脚、配件（配件区兼作整张画布兜底）。真实 DB 穿着件可长按拖出；内置 `acc-*` 只展示不可拖。
- **右栏（约 54%）**：衣柜列表按 6 组展示——上身内层 / 上身外层 / 下装 / 鞋 / 头部（帽·墨镜）/ 配件；**只列 `available` 且未穿在身上的真实件**（清洗中、晾晒中、已删除、已穿上的不列出；内置配件不上列表）；卡片含名称、颜色色块 + 色名（有则显示）、`保暖 N`（不参与保暖的可选配件显示「不参与保暖」）、`层 · 槽位` 标签（如 `内层/中层 · 上身内层`、`外层壳 · 上身外壳`）；长按起拖、短滑滚动列表。
- **双向拖拽与自动判定**：右 → 左按角色/品类自动判定槽位（沿用 R18 规则）：base → 内层；长袖 base → 内层/中层（内层空 → 内层；内层已占且中层空 → 中层；都占 → 替换内层）；长袖薄外套 `outerLight` → 外层/中层（外层空 → 外层；外层是羽绒且中层空 → 中层；其余 → 替换外层）；`insulation` → 外层；`shell` → 外壳；`bottom` → 下装；`bottomInner` → 下装内层；`dress/qipao` → 内层（连体）；鞋 → 脚；`accessory` 的帽/墨镜 → 头部，其余 → 配件（同品类替换、不同品类共存：帽 + 墨镜、围巾 + 手套；可选配件不参与保暖）。空槽 → 穿上；已占 → 同槽替换（被换下件回右栏）；左 → 右拖到右栏任意区域 → 卸下（空槽保留、空槽占位恢复、件回右栏、可再拖回）。**位置不兼容 → 拒绝 + 中文提示**（如「这双鞋不能放到上身」「这件外套不能放到脚」）+ 数据不变；**位置兼容但穿法/保暖越规则**（如短袖配厚羽绒、薄外套当中层、暖天穿羽绒）→ **放行** + 非阻塞提示 `kManualOutfitHint`（摘要条同时列出具体规则句）；拖到两栏之外松手不变。拖拽中兼容落点只变色高亮、不兼容不高亮（不改几何）；长按起拖与列表短滑滚动不冲突。
- **拖放后重算冷热**：每次成功穿/换/卸后，按当前天气（体感/风/降水/体育课/个人偏置，与首页推荐同一口径）+ 当前这套（含空槽）调用**现有** `OutfitEngine.inspect` + `thermal_model` 评估（**不改公式**），底部摘要条显示：`保暖 0.60 / 需要 0.63 clo`（`rWear` / `rNeed`，两位小数）、冷热结论「可能偏冷 / 正好 / 可能偏热」、建议句（与 `fitLabel` 同规则，如「上身略薄，建议加一件」「刚刚好，按当前天气不用调整」「上身偏厚，可以减一件」）、缺件/缺层提示（缺上衣 / 缺内层 / 缺外层 / 缺下装 / 缺鞋）、配件保暖行（头颈 / 手：已保暖或建议戴帽/围巾/手套；非可选配件才计入）、越规则规则句；「完成」返回首页。
- **持久化与卡片**：每次成功变化写今日手动方案（`outfits.is_manual=1` + `outfit_items` / `outfit_shoes`），重启仍在；替换后点锁定 = 锁当前手动这套；保存失败回滚 UI 并提示「换装没成功，请再试一次」。**手动方案卡片不再固定「手动搭配」**：改为**冷热结论徽标 +「手动」徽标**（如「可能偏冷」+「手动」；`manualView` 有天气时按当前这套重算结论与 `rNeed/rWear`，无天气时只显示「手动」徽标）；`kManualOutfitHint` 非阻塞 banner 保留；手动方案上的反馈仍只写 `calibration_bins`、不重算/覆盖手动。
- **边界**：不做 3D / 照片 / 真实布料、不做历史穿搭日历、不做 iOS；不改识别/解析/课表/番茄钟/洗衣状态机/锁定逻辑（除换装入口）/`cities`/schema（仍 v10）；内置 `acc-*` 不可拖；不做引导/动效；自动判定歧义（长袖 base、长袖薄外套）按上述规则钉死并有单测；试衣间只列真实衣柜件且不含已穿件；右栏定位滚动用整页常驻缓存（6 组均可见）；小屏 320×480 摘要条文字区内部可滚、「完成」固定底部。
- **测试 / 验证**：全量 **980 条全绿**（既有 931 条中按授权清单删 14 条旧面板用例 + 改写 `home_outfit_lock_test.dart` 4 条整测 + 1 条局部 + 3 个文件的 3 处「手动搭配」断言改为精确冷热结论；其余既有断言 0 改动；新增 63 条：`fitting_rules_test` 32 + `fitting_room_test` 25 + `home_fitting_entry_test` 6 → 917 + 63 = 980）；`dart analyze lib test` 干净；OCR 18 张 221 行 0 差异（`E:\dev\_tools\r22_w5_compare.txt`）；真机截图 `E:\dev\_tools\r22_device\`（试衣间亮/暗、拖拽中、偏冷/正好/偏热、首页手动卡）。逐条改/删见 `交接/R22-授权清单.md` 与 `交接/R22-交付.md`。

### 课表
- 截图导入：整图定网格 → 逐格判断有没有课 → 逐格裁剪、放大并做连续灰度拉伸再识别 → 「识别结果先当草稿，逐条改完再存」。
- 识别引擎是端侧离线的 **PaddleOCR（PP-OCRv6）**，不联网、不依赖 Google 服务；参数针对手机长截图调过（检测边长 1536、box 阈值 0.45、unclip 1.3）。
- 换一套课表软件也能认：没有「周一…周日」文字时靠日期行或色块横坐标推七列；一格印「上课/下课」两个时间的表，按行归属配对起止；左侧没写时间就按 +45 分钟推。
- **左侧节次时间跟着截图走**：图上的作息会存进 `TimetablePrefs`，课表左边那一列改用它显示，不再套本机默认 8:00/8:50。
- 名字与地点按 `课名@地点` 的 `@` 切；没有 `@` 的图用内置课程名词库找切点（约 500 条，长名优先），词库没命中才退回逐行启发式；认错的字按编辑距离纠一到两字，被切开的长课靠同课投票与碎片合并拼回去。
- 按周一到周日 × 节次画成格子，一门课一个色块（同门课永远同色），**点任意一格加课、点色块改这门课**（改周几/节次/课名/地点/周次，或直接删掉）。
- **教务 PDF 导入**：课表页右上角只有一个「导入课表」图标入口（带 Tooltip，无文字），点开底部菜单两项——「从截图导入（OCR）」「从文件导入（PDF / Excel / ICS）」；空课表页同样直接给这两项。选「从文件导入」并选中教务导出的学生大课表 PDF（端侧 PDFBox 解析，不上传、不打印姓名学号；文件里的姓名学号不落库）→ 开学日期弹窗（用 PDF 的「自 YYYY-MM-DD 开始执行」预填、可改）→ 校对页「确认 PDF 课表」确认有排课课程与未排课课程 → 保存。当前样例解析出 8 门有排课、3 门无时间课程（AI大模型及其应用、军训、英语综合能力认证，进「未排课」页）。
- **其他学校 Excel / CSV / ICS 导入**：同一个「导入课表」入口 →「从文件导入（PDF / Excel / ICS）」→ 系统文件选择器选任意文件 → 按扩展名分派（大小写不敏感）：`.pdf` 走上面的 PDF 流程（仍先弹开学日并预填），`.xlsx` / `.csv` / `.ics` 走 Excel/CSV/ICS 解析 → 库里没有开学日时弹「开学日期」（已有就直接用）→ 校对页「确认导入的课表」确认 → 保存。空课表页同样有「从截图导入（OCR）」「从文件导入（PDF / Excel / ICS）」并保留「或者手动加一门课」。和 PDF 导入同一套落库（整表替换，旧排课与未排课一起清掉，写入周次与学期字段；保存后周次切换 / 未排课 / 首页体育课判断照常）。
  - **矩阵型 Excel（星期 × 节次）**：`0.3.2` 起支持教务打印版表格——A 列 `第一节…第十二节`、表头行 `星期日…星期六`、合并单元格（如 `D2:F2=星期日`、`G3:I4=1–2 节`）。格内按行读 班级 / 课程名+代码 / 周次 教师 校区 教室 / 考核方式；课程名剥掉末尾代码，教师不入库，教室按「校区 + 教室」原样拼；同一格两门课拆成两门，同一门课不同周次/教室拆成多条，同天同节同教室的多段周次取并集；底部 `未排具体节次课程` 进「未排课」表。**0.3.4 起所有行级/表头错误与日志均不回显单元格或表头原文**（只报行号 + 字段名，如「第 3 行「星期」看不懂，请检查这一列」；工作表名/A1 标题同样不出现）。
  - **Excel（`.xlsx`）/ CSV**：一行一节课，表头自动识别（不做手动选列；认不出就报中文错误并指出缺哪列）。列名别名：课名 `课程名称` / `课程` / `课名` / `名称`；星期 `星期` / `周几` / `周`；节次 `节次` / `节次范围`（或拆成 `开始节` + `结束节`）；周次 `周次` / `上课周次` / `周`；教室 `教室` / `地点` / `上课地点`（可缺）；教师 `教师` / `老师` / `任课教师`（可缺，不入库）。节次可写 `1-2`、`5~6`、`第3,4节`、`3-4`、`3`；周次可写 `1-16`、`1-16 单周`、`4-15`、`1-8,10-16`、`1-16周`。同一门课多行自动合并（同天同节同教室并周次）。示例表头（一行一节课）：

    | 课程名称 | 星期 | 节次 | 周次 | 教室 | 教师 |
    | --- | --- | --- | --- | --- | --- |
    | 高等数学A | 周一 | 1-2 | 1-16 | 教101 | 张老师 |
    | 大学英语 | 星期二 | 第3,4节 | 1-16 单周 | 外语楼203 | 李老师 |
    | 体育（篮球） | 周三 | 5~6 | 4-15 | 操场 | 王老师 |
  - **ICS（`.ics`）**：读 `VEVENT` 的 `SUMMARY`（课名）、`LOCATION`（教室，可缺）、`DTSTART`/`DTEND`/`DURATION` 与 `RRULE`；支持 `FREQ=WEEKLY`、`INTERVAL`（单 / 双周）、`BYDAY`（含一周两次）、`COUNT`、`UNTIL`、`WKST`。带 `TZID`（常见时区，含 `Asia/Shanghai`）或 `Z`（UTC）的时间先换算成本地时间再对作息；周次按「开学日所在周 = 第 1 周」算。全天事件与不支持的重复规则跳过并写日志，不崩。
  - **限制**：单个文件 ≤ 5 MB；Excel/CSV 数据行 ≤ 200 行；旧版 `.xls` 不解析（提示「不支持旧版 .xls 文件：请在 Excel 里另存为 .xlsx 后再导入。」）；CSV 需 UTF-8（Excel 里另存为「CSV UTF-8（逗号分隔）」）；其他扩展名（如 `.txt`）提示「不支持 .txt 文件」并列出只支持 `.pdf` / `.xlsx` / `.csv` / `.ics`；取不到扩展名或认不出类型也给中文提示，不崩、不动库。
- **周次**：开学日所在自然周（周一首日）算第 1 周；默认显示本周，可切换任意周（1..最大周），最后一页是「未排课」；课程按 `weeks_mask` 位图过滤（0 表示每周都上），节次优先显示 `from_period/to_period`、没有时回退按分钟反推。不在学期内（周数 ≤0 或 > 最大周）显示引导空态。手动加/改课可选「全部 / 单周 / 双周 / 自选周」（自选周写 `4-15`、`3,5,7-16`、`3-17 单周` 都行）；改 PDF 导入课的节次/课名时保留它原来的周次，旧课（`weeks_mask=0`）仍按每周显示（0.4.5 起周视图改 / 删 / 增只作用当前周，见下两条）。
- **导入周次口径（0.4.5 · R29）**：截图导入在校对页点「保存」后、落库前弹「这份课表先按什么周次算？」——① 暂按每周都上（全部周，默认；`weeks_mask=0`）；② 只排到某一周 + 周数输入（默认 = 当前显示周；没设开学日默认第 1 周并提示；有最大周时 1..最大周，否则 1..53；非法输入不关弹层、不写库）；点取消 / 关闭弹层 = 取消本次导入、原课表不动；选② 成功后提示「已保存 N 门课（只排到第 X 周）」。PDF / Excel / CSV / ICS 导入不弹此选项。
- **周视图作用域（0.4.5 · R29）**：当前显示第 W 周（翻到的周；没翻过 = 今天第几周）时——点旧课（`weeks_mask=0`）默认「仅第 W 周」，保存只改第 W 周（原课拆成「除第 W 周外」+「仅第 W 周」两行，其它周保持原样）；显式改选「全部 / 单周 / 双周 / 自选周」= 整门课改、不拆分；删旧课只删第 W 周（整学期只有 1 周时直接删整门）；手点空格新增默认只排第 W 周（面板仍可改全部 / 单周 / 双周 / 自选周）；翻到别的周再操作以那一周为界；带具体周次的课（PDF / 只排到某一周 / 手动多周 / 单双周）仍整门改 / 整条删；没设开学日（不知道第几周）保持旧语义（改=整门、删=整条、新增=每周，面板会提示）；拆分同一事务，撞时间 / 撞唯一键回滚并沿用「这个时间已经有一门课了」提示。
- **边界与验证（0.4.5 · R29）**：不改 OCR / 切块 / 解析、PDF / Excel / CSV / ICS 导入、`weekNumberFor` / `weeksMaskContains`、首页聚合卡 / 体育课 / 待办 / 通知 / 其他页面、帮助 / 引导 / 设置贴士文案；schema 仍 v10（无迁移 / 新表）；无新依赖（`pubspec.lock` 未变）；全量 `flutter test --no-pub` **1081 全绿**（1044 基线 + 新增 37；既有断言仅授权改写 1 条 `test/timetable_week_edit_test.dart:209` R29-01，其余 1043 条 0 改动）；`flutter analyze --no-pub lib test` 干净；OCR 18 张 221 行 0 差异（`E:\dev\_tools\r29_w5_compare.txt`）；APK `0.4.5+55` **100,689,693 B** / SHA256 `1D5C221FEA4C2277665E0B0EBFD84A735F8F95225D32A04B433414471DCF406F`（构建 commit `ea6b24d`；versionCode 55 / arm64-v8a / debug 签名）。
- **学期设置**：设置页的「学期设置」或课表页周次栏右侧的日历图标，可改开学日与最大周；保存后「第 N 周」与周次选择器范围立刻跟着变。重新导入 PDF 会替换整份课表（旧排课与未排课一起清掉，并更新学期字段）。
- 存进 `ScheduleSlots`，首页据此自动判断「今天有没有体育课、在馆里还是操场」（按本周周次判断：体育课不在本周就不算；截图导入无周次限制的课任何周都算），手点 chip 仍然优先。
- 识别不做百分百承诺：小字、跨行课程名会认错，所以流程总是「识别 → 校对 → 保存」。

### 反馈
- 首页每套方案下面三个 chip：有点冷 / 正好 / 有点热。**R26 起**：点「有点冷 / 有点热」会先落当天这套方案并写 `calibration_bins`，**当场按新偏置重算**（可能换一套）；提示条给出本次实际生效增量（`after-before`，带符号两位小数）与该温度段累计 `rBias`，如 `已记下：有点冷 · 需求偏置 +0.03 clo（本温度段累计 +0.06 clo），已按新偏置重算`；到 ±0.45 上限时按实际增量（可为 `+0.00`）并标「已达上限」；还觉得不对可以接着点。
- **正好 = 零写入**（R26 批复）：不写 DB、不调 `recordFeedback`、不挪偏置、不重算/不换套、不显示文字条，只清旧提示；手动套同。`OutfitRepository.recordFeedback(justRight)` 防御分支保留但产品路径不调用。
- 提示条只在**同日同城**显示（`FeedbackVote.dayKey` + `cityId`；重算换套后仍显示同模式最新数值；跨天/换城不显示，依赖界面重建触发（回前台 / 交互 / 重算等）；锁定视图隐藏；手动/自动不串；`outfitFeedbackProvider` 仅内存态，重启即清）。
- 反馈条旁常显「重置校准」：确认框（`重置校准？` / `把已累积的体感校准（全部温度段偏置与样本数）清零，之后推荐按默认算法` / 取消·重置）→ 清空 `calibration_bins` 全表 → invalidate 推荐/手动/today → SnackBar「已重置校准」；锁定也可重置。
- 锁定这套时反馈禁用；手动搭配上的反馈只记校准、**不重算覆盖手动这套**（提示尾句为「不改当前手动搭配，会用于之后推荐校准」）；手动替换保留已有点评，两者互不破坏；手动/自动提示互不串。
- 算法公式 / delta 常量 / `maxBias` 未改；schema 仍 v10；反馈 chip 仍 `ActionChip`、顺序不变。

### 通知与清晨预取（0.3.0）
- 设置页「每日提醒」：开关、通知时间（默认 07:00，可改到任意分钟）、通知 / 精确闹钟权限状态，以及华为/荣耀的「电池优化白名单」「自启动」系统页跳转。**开关默认关闭**，打开后才会申请权限并开始排程。
- 每天到点只发一条「今日总览」：`今天 3 节课 · 第 1 节 08:00 综2-B401`（无课日 `今天没课`，还没导课表 `今日总览`）；正文是 `体感 -2℃ · 风 4 级` + `主方案：羽绒 + 毛衣`；当天有逾期/今天到期（含已开始但截止在未来或没有截止）的未完成待办时再追加一行 `待办 2 件（1 件逾期）`（没有待办不显示）；天气、穿搭、待办都没有时给最小内容「打开看看今天的安排」。低打扰渠道（`Importance.low`，不响铃、不震动、不弹头）。
- **准点靠先后顺序**：通知在排程那一刻就把文案写死，用 `zonedSchedule` + `exactAllowWhileIdle` 提前排好，并用 `matchDateTimeComponents: time` 每天重复；06:40（通知前 20 分钟）WorkManager 后台预取拉天气 → 写现有缓存 → 算穿搭 → **用新结果重排同一个通知 id**，因此 07:00 发出的是新内容。即使 EMUI 跳过预取，07:00 仍按上次排好的旧内容准点发；打开 App 发现缓存停在昨天或更早会立刻重拉并重排。
- 预取失败用旧缓存并在通知里标注「旧数据，N 小时前」；当天缓存仍在 TTL 内时，冷启动会先把首页依赖的天气/穿搭算完再出首帧，不转圈；R19 补丁起预热期间持临时监听并带 1.8s 超时兜底，任一 Future 卡住也不会把启动卡在 splash（超时/异常只打日志放行，首页按常规路径继续）。
- 权限：Android 13+ 运行时申请 `POST_NOTIFICATIONS`；Android 12+ 用 `ACTION_REQUEST_SCHEDULE_EXACT_ALARM` 申请精确闹钟（不用 `USE_EXACT_ALARM`），被拒才降级为不精确并在设置页提示「未授权精确闹钟，可能晚几分钟」；Android 10 无需该权限。真机 PPA-AL20（Android 10）已实测；**Android 12+ / 13+ 授权路径已接入但未在真机验证**。
- 不承诺 100% 准点：Doze / 国产 ROM 仍可能延迟或杀后台；不承诺预取一定执行（被跳过时按旧缓存）。不做雨前提醒、不发第二条通知、不做 iOS。

### 待办（0.3.1；0.3.4 起止点，含补丁 B）
- **数据**：`todos` 表（0.3.4 起为 schema v7；0.3.5 的 v8 未改本表）：标题必填、备注可选、`start_at` 可空（NULL = 立即生效，旧数据不回填）、`due_at` 可空、`due_label`、优先级（`0 低 / 1 中 / 2 高`，默认中）、完成 / 完成时间、创建时间。`0.3.4` 的 v6→v7 只给 `todos` 加 `start_at` 一列，升级前备份 `app.db.v6.bak`；旧表与旧数据不动。v7 不可降级。
- **入口**：首页 AppBar 新增「待办」图标；首页天气/穿搭之后新增「今天」待办卡，不加底部导航。
- **首页「今天」卡**：`今天 = 未完成 &&（start_at 为空 或 开始日期 ≤ 今天）`；`start_at` 为空 = **立即生效**（旧数据不回填，也直接进「今天」）。逾期永远排最前，最多 3 条（超出显示「还有 N 条」）；「下节课前」与「从今天起的长期 / 无截止」一旦开始就一直在「今天」，即使截止在未来；未来才开始的不占今天。同组高优先级在前，同优先级按截止/创建时间。行内勾选完成；输入标题回车即建（开始/截止都默认今天、中优先级）；「查看全部」进待办页；无待办时只给一行轻量空态。**0.3.4 修掉快速添加「粘住」**：点别处 / 提交 / 切到别的页面或后台都会退出编辑并收起键盘，返回首页不再自动弹起。
- **待办页**：按「逾期 / 今天 / 以后 / 已完成」分组（`明天`、`无日期` 枚举/UI 保留兼容，新口径下不再产生任务）；底部弹层增删改：标题必填、备注、优先级 高/中/低（默认中）、起止四选一——**今日** / **下节课前** / **自定义起止** / **无截止**（前三个与无截止的开始默认今天；自定义起止 = 开始必选、截止可空，开始不能晚于截止；截止仍可加可选时间，24 小时制）。旧待办（`start_at` 为空）编辑时保持空起点（显示「立即生效」，不主动回填）；新建或主动选了开始日期后才写入起点。条目显示优先级标记。
- **下节课前（口径 B）**：添加/编辑时选「下节课前」→ 选一门课 → 按当前时间与课表取这门课的下一次上课时间（有开学日按自然周 + `weeksMask` 跳过不上周，并受最大周限制；没有开学日只认 `weeksMask=0`，与旧截图课表语义一致）。`due_at` 写成那节课的开始时间，`due_label` 写 `下节课前 · 周X HH:MM 教室`。没有课表、没设开学日算不出、或课程没有未来课时时，该选项禁用并给中文提示。
- **取舍**：`下节课前` 的 `due_at` 是添加/编辑当下按当前课表算死的时间点；之后重新导入课表或改开学日，已有待办的截止时间**不会自动跟着变**（要改就重新选一次课程）。旧数据 `start_at` 为空不回填，按「NULL = 立即生效」直接进「今天」（不会进「明天 / 无日期」）；要在某天之后才开始，请在「自定义起止」里选开始日期。新口径下「从今天开始的未来截止」留在「今天」，「明天才开始」进「以后」。
- **每日通知**：正文追加一行待办数，口径与首页「今天」卡**同源**（截至目标日的逾期 + 今天，含已开始但截止在未来/无截止，仅未完成），如 `待办 2 件（1 件逾期）`；没有待办不显示。待办变更不单独重排已排通知，按既有节奏（打开 App / 天气加载 / 06:40 预取）带上最新待办数。
- **0.4.4 起首页卡升级**：首页待办卡变成「今天 / 明天」聚合卡（今天 = 今日课程 + 今天/逾期待办按时间混排；明天 = 明日课程 + 明天待办（B2 口径；今天到期带「已逾期」标签）只读预览）；待办分组/排序/截止文案/通知口径不变，详见上「首页「今天 / 明天」聚合卡」。
- **明确不做**：标签 / 子任务 / 重复待办、单条待办提醒通知、番茄钟（专注钟已在 0.3.3 R14 落地，不按上下课倒排）。

### 专注钟（0.3.3）
- **入口**：首页待办卡下方新增「专注」小卡（**不进 AppBar**——那里已有 4 个图标）；卡片显示今天专注了几次、共多少分钟，点卡片或「开始专注」进专注页；专注页显示「今天：N 次 · 共 X 分钟」。
- **两阶段**：默认 25 分钟专注 + 5 分钟休息；都可自定义（专注 1–120、休息 1–60；专注另有 15 / 25 / 45 预设），自定义时长会持久化（`focus_prefs` 单行表），重开 App 仍生效。**专注到点自动进入休息**（可「跳过休息」）；**休息到点停在「完成」**，不自动开下一轮；中途可暂停 / 继续 / 重置。
- **计时口径**：真相是当前阶段的「结束时间戳」`endAt`，UI 每 250ms 只用注入时钟重算剩余，不靠每秒累加；切后台 / 锁屏回来按真实时间重算，不丢秒。暂停冻结剩余，继续时以「现在 + 剩余」重设 `endAt`。
- **到点提示**：本地通知（专用高优先级渠道 `focus_timer`「专注计时」：系统默认提示音 + 震动 + 弹头）+ 前台 `HapticFeedback` 震动 + 页内提示横幅；专注结束时写一条 `completed=true` 的 `focus_sessions` 记录（`ended_at` 用实际到点时间），休息段不入表；中途重置 / 退出记为未完成（`completed=false` + `ended_at`）。
- **后台到点**：开始专注时同时预约两条到点通知（专注结束 4201 / 休息结束 4202），切后台 / 锁屏由系统闹钟触发；前台到点若预约尚未触发就取消预约并立即弹一次，避免重复通知；回前台按真实时间补写完成记录与页内提示，不重复弹已触发过的通知。Android 12+ 未授精确闹钟时自动降级为不精确，页面给提示。
- **预约取整（0.3.4）**：FLN 原生侧会把预约时间截到整秒，R14 的通知比 `endAt` 早 0.3–0.9 秒；0.3.4 在交给插件前把带亚秒的 `endAt` 向上取整到下一整秒（整秒不推迟），保证预约时刻 ≥ `endAt`、通知不再早于 `endAt`；前台仍按 250ms tick 在 `endAt` 之后判定并兜底。真机 release 前台与「Home 后杀进程」的原生闹钟入栏均晚于 `endAt`（+83.6ms / +682.5ms；R14 基线 −863ms）。
- **通知的两个独立开关**：系统通知权限（Android 13+ 运行时权限）与「专注计时」通知渠道是否被静音 / 关闭；专注页分别诊断并提示（「通知权限未开：到点只有页内提示与震动」/「『专注计时』通知渠道被静音 / 关闭」），都可一键去开启 / 去设置。权限或声音被关时不崩，仍有页内提示与前台震动。
- **数据**：新增 `focus_sessions`（`id / started_at / ended_at 可空 / planned_minutes / completed / created_at`）与 `focus_prefs`（单行：专注 / 休息时长），R14 时 schema v5→v6；升级前备份 `app.db.v5.bak`；0.3.4 的 v7 未改这两张表。
- **明确不做**：不按下节课倒排；不做白噪音、统计图表、连续天数；不做多轮自动循环；不引入前台服务（进程被杀时本轮不落完成记录，下次开始会收口遗留 open 行）。退出专注页 = 结束当前专注（未完成）。

---

## 代码结构

```
lib/
  app/                 主题包与设计 tokens（design_tokens.dart：AppThemeBundle/Spec/Tokens、B 晨光青绿；app_theme.dart：AppTheme.build）、Phosphor const 表（icons/phosphor_icons.dart；R23）、通用 UI 组件（widgets/：AppCard、SectionHeader、EmptyState、AppBadge、AppSnackBar、AppBottomSheet、PressScale/AppReveal/AppStateChange、AppHelpButton（R21）、AppPageAppBar（R26：`?` 左上 / 操作右上））、路由观察
  core/constants/      枚举：部位、层角色、袖长、场景、体育课场地……
  domain/              纯 Dart，无 IO，可单测
    thermal_model.dart   分区需求曲线、衣物覆盖向量、风衰减、舒适带（R27：demandOffsetClo −0.06 只降躯干/上肢/下肢需求）
    weather_context.dart 体感/风/湿度的连续量（风压、湿冷压力、是否需要挡雨）
    outfit_engine.dart   枚举候选 × 硬剪枝 × 分区罚分 × 稳定择优
    outfit_service.dart  组装：主方案 + 早晚时间线 + 鞋 + 人话评价
    outfit_view.dart     卡片/人体模型共用展示视图、锁定快照 JSON（含当前天气字段）、手动替换与投票键
    outfit_candidates.dart 某部位可替换备选（按槽位、只取可穿、排除已穿）；0.3.7 上身按外层/内层与占用槽位分组全列
    fitting.dart         0.4.2 试衣间纯规则：衣柜件分组/标签/允许槽位、落点兼容与拒绝句、自动落位、穿/换/卸、配件同品类替换、冷热重算（调用现有 outfit_engine/thermal_model，不复制公式）、缺件/配件/越规则提示、手动方案视图
    shoe_selector.dart   鞋的硬过滤与打分
    weather_condition.dart 天气现象映射（WMO weather_code + 和风文本兜底）、当天最近整点当前天气与统一文案
    weather_digest.dart  逐小时 → 早/中/晚三段均值 + 决策窗口极值
    daily_brief.dart     总览通知文案（课程 / 体感 / 穿搭；无课日与无缓存兜底）
    reminder_time.dart   下一次通知与「通知前 20 分钟」预取的时间计算
    reminder_settings.dart 每日提醒设置（沿用 user_profiles 的 notify_*）
    todo.dart             待办优先级/起止点与今天口径、分组排序、截止文案、下节课前计算、通知待办口径
    laundry.dart          洗衣/晾晒按天口径（洗完日 + N 天）、倒计时文案、脏衣篓引用与条目模型
    focus_timer.dart      专注钟纯状态机（结束时间戳计时、专注↔休息流转、mm:ss 格式化）
    focus_summary.dart    今日专注汇总（次数 / 分钟 / 文案）
    day_agenda.dart       0.4.4 首页「今天 / 明天」聚合：课程过滤/节次/待办混排与截断（纯函数）
    timetable/           课表截图识别：PaddleOCR 封装、网格定位、格子切分、课程名词库、名字/地点切分；PDF 解析、Excel（含矩阵型）/CSV/ICS 导入、周次位图
  data/                drift 表、双源天气客户端与合并、secure storage、仓储层
    datasources/geo/     Open-Meteo 城市名搜索（Geocoding）、BigDataCloud 无密钥逆地理（4s 超时）
    location/            geolocator 前台定位封装（权限/服务关闭/超时/跳系统设置）
    city_service.dart    城市搜索/定位/逆地理/降级 → 写 cities + 默认城市编排
    repositories/city_repository.dart 城市去重（remoteId → 同名不冲突 → 坐标 ≤0.1°）与默认城市
    reminders/          通知平台适配、WorkManager 后台预取、缓存兜底、权限与设置仓库
    focus/              专注通知平台适配（高优先级「专注计时」渠道、到点预约、权限/渠道诊断、震动）
  features/            首启页（定位/搜索选城）、首页（天气卡/穿搭卡+人体模型/今天·明天聚合卡/专注卡；0.4.0 重排、R19 聚合卡；R26 反馈校准/重置校准）、试衣间（features/fitting：R27 三栏——左模型/中已穿清单+空槽行/右衣柜门+类别+子衣柜、选中拎起、拖换/拖加/拖脱、摘要条保暖值与冷热结论、每次变化落手动方案；R28 阶段一内置 acc-* 配件可拖穿脱——右栏真实件+内置候选、中列内置行可拖回衣柜、可选件不参与保暖；R22 双栏为历史）、首页聚合卡（R19）/待办页、专注卡/专注页、衣柜页、脏衣篓页/篮子入口、课表页、设置页（7 分组：城市与定位 / 提醒 / 课表 / 天气源 / 使用贴士 / 帮助 / 关于）、新手引导（features/guide：5 步蒙层高亮+分步卡片、guide_version 持久化、可重复重放、引导中可纵向滚动/洞逐帧跟随/按卡片顶边定位/吞系统返回键（R21 补丁）、引导高亮与动效：R26 起本体高亮/零延迟直切（`GuideSpotlightPainter`）、卡片 AppReveal/按钮 PressScale/减弱动效（R23 W4 → R26 W2））、使用帮助（features/help：集中帮助数据、各页「?」弹层、帮助中心；R26 同步文案）、定位/城市（R18，0.4.1 精简为定位+搜索）
assets/fonts/         Phosphor-Regular.ttf / Phosphor-Fill.ttf + Phosphor-LICENSE.txt（R23 W3 自嵌，MIT；仅加资产与 font family，无新依赖）
tool/                  诊断探针（真实天气链路、温度表、分区自检）
docs/                  开发日志、算法设计；docs/ui/ 动效决策表、review 自查与 emil skills 参考（MIT）、R23 候选/图标映射/引导动效记录；仓库根 DESIGN.md 为 UI 设计规则
test/                  1175 个单测/Widget 测试：求解器边界、单位回归、时间线、仓储、录入表单、课表识别与格子视图、首启页布局、校对页提示、PDF 导入与周次迁移、体育课按周、手动课周次、学期设置、Excel（含矩阵型）/CSV/ICS 导入、合并导入入口与文件分派、通知时间/文案/排程/预取/缓存兜底/设置页、待办起止点/今天口径/优先级/下节课前/迁移备份/页面/首页卡/快速添加焦点/通知待办数、行列级错误与日志隐私、专注钟状态机/控制器/数据层/通知平台/页面/首页卡/通知预约取整、洗衣按天口径/仓库状态机/迁移 v8/推荐剔除/首页拖拽/脏衣篓页/开衣柜结算、穿搭锁定快照/跨天失效/手动方案/模型样式颜色与徽标/首页锁定拖拽/长按备选与拖拽替换、城市名搜索/逆地理/定位权限与超时/城市去重与默认/设置页搜索与定位引导（R18 W1+W2）、weather_code 解析与缓存/当前天气取点与两卡一致/锁定与手动保留（R18 W3）、上身外层+内层换装面板/同层落点替换候选槽位/错层不变/多槽位全列与空层（R18 W4）、设计 tokens 亮暗对比度与动效令牌/主题/通用组件与动效组装件/首页 420 布局/设置 7 分组与使用贴士·帮助·关于/衣柜·脏衣篓卡片/课表壳层/待办·专注·首启收口（R20 W1–W5）、首启引导 5 步/跳过/重启不弹/老用户不自动弹/设置与帮助重看/课表路由联动/锚点测量（R21 guide）、引导中拖动滚动/洞逐帧跟随/目标避让卡片/系统返回键（R21 补丁 guide_patch 10）、schema v9→v10 迁移与备份/旧数据/guide_version（R21 migration/db_backup）、设置与首启城市精简/定位/搜索/先选城再开始/测试连接/无 overflow（R21 city）、7 页「?」帮助弹层/帮助中心 8 类与 FAQ/重看引导/空态下一步/首页待办步滚动（R21 help）、试衣间规则与评估（R22 fitting_rules：分组/标签/允许槽位/拒绝句/自动落位/穿换卸/配件同品类与共存/折减/三档结论/缺件/配件保暖/越规则/与推荐逐项对齐）、试衣间页面（R22 fitting_room：双栏/分组/卡片/空槽/图例/拖拽穿换卸/拒绝/越规则提示/高亮只变色/定位/持久化/锁定/小屏/回滚）、首页入口与手动卡（R22 home_fitting_entry：换装按钮/长按定位/锁定禁用/冷热结论+手动徽标）、R23 主题包（theme_bundle 6：默认包 B/亮暗 ThemeData 与扩展/兼容常量/换 bundle 换肤/AppCard 读 tokens/品牌色关系）、Phosphor 图标（phosphor_icons 7：码点/家族/206 常量/无 Icons./无三方包/字体与 MIT/语义映射）、引导动效（guide_motion 6：洞插值/直切/减弱动效/步骤过渡/按压/收敛）、首页聚合卡（R19 day_agenda 22：课程过滤/跨周/weeksMask/无开学日/不用 maxWeek/节次优先级/今天待办/无课输出/混排/截断/明天待办/明天混排；home_agenda_card 17：今天/明天切换、只读、勾选、快速添加、查看全部、引导锚点、空态、课程>3、待办>3、重建回今天、已逾期标签/今天到期/后天/无截止/截断；R19 补丁 B2 集合/逾期区/其余/分钟/截断；startup_prewarm 6：超时/正常等待/异常/paused 根因对照/prewarm 回归；R29 课表周次策略：schedule_week_scope 6（weekBit/allWeeksMask/maskExceptWeek 边界与等价）、schedule_repository 新增 12（replaceAll 周次/拆分/退化/回滚/唯一键/remove 作用域/add 周范围）、timetable_import_weeks 8（①全周/②第 N 周/默认当前周/无开学日/取消不落库/非法提示/上限）、timetable_week_edit 新增 11（改只当周/删只当周/翻周/新增默认当周/显式整门/非 0 整门/无开学日/单周学期/撞键回滚/删后补回）、R26 体验快修（outfit_calibration 26：冷热数值/正好零写入/手动/锁定/上限/重置/同日同城护栏；guide_target_highlight 15：零延迟直切/减弱与结构保留/本体高亮语义与像素探针/滚动 1 帧边界；appbar_help_layout 14：7 页 `?` 左上/二级页返回 + `?`/首页 4 动作与课表 2 动作/帮助与引导文案；R26-01 授权改写 `guide_motion` 1 条）、R27 试衣间三栏 + 穿衣标准（thermal_standard 15：三部位 −0.06/风叠加顺序/下限 0/头手不变/阈值不变/bandHi 同公式/offset=0 回归锚/自定义 offset/rBias/引擎·服务·评估同参；fitting_room 37：三栏与宽度/中列 9 槽/拎起几何/门·类别·子衣柜/点选 toggle/拖换·拖加·拖脱/空槽行/不兼容拒绝/栏外 no-op/越规则/锁定只读/定位/持久化/失败回滚/无天气/320×480+360×800/完成/连续换装；旧 25 条双栏 → 37 条三栏整体替换；既有授权改 B 22 + C 6）、R28 阶段一 试衣间配件可拖穿脱（fitting_accessory_drag 域 4 + Widget 8；既有仅 T7/T8/T17 授权改，其余 0 改动））
```

---

## 已知限制

- 课表识别只当草稿：小字与跨行课程名会认错，必须过一遍校对页；同一门课分两处、地点不同时可能被并成一条。
- **适用排版**：彩色课程块 + 能看清星期表头（「周一…周日」或单字「一…日」+ 日期数字）的截图。白底表格线框型（细灰线分格、格内是「课号/课名/周次/教师/地点」多行小字）暂时认不出课程块，会提示「没认出课表格子」或「没读出课名」，这时用「手动加一门课」逐条录入，或换一张彩色块版截图。
- **一定过校对页**：并排或上下紧贴的两门课偶发被并成一条（表现为一节课 5 小时以上），跨列的大块可能落到隔壁星期；在校对页删掉这条、按实际补一条即可，不用重新识别。截图里的浮层按钮/水印也可能被当成一节课（「展开」「收起」已自动过滤，其余浮层仍会保留），删掉即可。
- **课表周次作用域（0.4.5 · R29）**：「除第 W 周外」位图只覆盖 1..最大周；被改 / 删过的旧课在最大周之外的周（之后调大最大周或改早开学日）不再显示，未编辑的旧课仍每周显示；没设最大周时导入允许 1..53 周、课表页周次仍按 18 周兜底（要看到第 19 周以后请在学期设置里设最大周）；选② 后不自动跳周；不逐周复制整表、不做「任何视图任何课都只改当前周」；帮助中心 / 设置贴士 / 引导文案本轮未同步（**R26 起**帮助课表两处、首页入口与引导第 5 步已补同步；设置贴士仍未改，见「体验快修（0.4.6 · R26）」）。
- **耗时现状与目标**（真机 PPA-AL20 / Android 10 实测）：单张截图导入约 20–35 秒（整图定位约 8–9 秒，逐块识别约 1.1 秒/块，含偶尔的补认重试）；同进程再次导入会复用已加载的 OCR 引擎。性能目标：冷启动首次 ≤15 秒、同进程二次 ≤10 秒，仍在优化中。
- **PDF 导入**：只支持教务系统导出的「学生大课表」版式（表格 + 注释区课程清单）；无排课的课程进「未排课」页，不占课表格子。引入 PDFBox、`excel`、`archive` 与通知/预取依赖后 release APK 约 95.3 MB（0.3.2：99,671,160 B；0.3.3：99,803,464 B；0.3.4：99,869,000 B；R15 补丁后重出同为 99,869,000 B，新 SHA256 `C3E661D2…06CE8`；0.3.5：99,935,040 B，SHA256 `29C2B553…81DF9`；0.3.6：100,131,844 B，SHA256 `827C1208…FF2C`；0.3.7：100,486,833 B，SHA256 `61111577…BCA8F`；0.4.0：100,487,437 B，SHA256 `BA2DEF51…18CA`；0.4.1：100,554,225 B，SHA256 `D16BADA5…8FA5`（2026-12-23 补丁重出；旧 `EC108B5D…6C54` 作废）；0.4.2：100,685,349 B，SHA256 `0890A451A94BF70FD09F4329FAA5826F9C2AC651A2CBE49EA98087F72EB6EA21`（R22 试衣间；已发布 v0.4.2；内容已包含在 0.4.3）；0.4.3：100,689,693 B，SHA256 `05BCB253690A9FFD0083BF95FFCB3BCAA6C595868537425DAE1DF4F3E149A1C8`（R23 UI 二期；已发布 v0.4.3）；详见 `交接/发布-v0.3.x-草稿.md`、`交接/发布-v0.4.0-草稿.md`、`交接/发布-v0.4.1-草稿.md`、`交接/发布-v0.4.2-草稿.md`、`交接/发布-v0.4.3-草稿.md`）。数据库 **v10 不可降级**，降级需清数据重导（从 v9 升级会备份 `app.db.v9.bak`，从 v8 升级备份 `app.db.v8.bak`，从 v7 升级备份 `app.db.v7.bak`，从 v6 升级备份 `app.db.v6.bak`，从 v5 升级备份 `app.db.v5.bak`）；0.2.27 / 0.2.28 / 0.2.29 / 0.3.0 为 v4，0.3.1 / 0.3.2 为 v5，0.3.3 为 v6，0.3.4 为 v7，0.3.5 为 v8，0.3.6 / 0.3.7 / 0.4.0 为 v9，0.4.1 为 v10（0.4.1 只加 `user_profiles.guide_version`）。
- **其他学校 Excel / CSV / ICS 导入**：Excel 支持「一行一节课」与「矩阵型（星期 × 节次）」两种版式；矩阵型要求 A 列至少 3 个 `第N节`、表头行有 `星期X`，课程格按行写 班级 / 课程名+代码 / 周次 教师 校区 教室 / 考核方式（同格多门课、多段周次/教室会拆开或并周；教师不存；同天同节同教室的不同周次合并为一条）；其他学校表格只认上面列出的表头别名，不做手动选列映射；一行一节课时合并单元格的课名要在每行重复，`星期` / `节次` / `周次` 列必填，`教室` 可空；`.xls` 老格式不解析；CSV 需 UTF-8；ICS 只支持 `FREQ=WEEKLY`（含 `INTERVAL` / `BYDAY` / `COUNT` / `UNTIL` / `WKST`），`EXDATE` / `RDATE` 与其它 `FREQ` 跳过，未知 `TZID` 按手机本地时间处理；单个文件 ≤ 5 MB、数据行 ≤ 200 行。0.2.28 / 0.2.29 仍未改 schema（v4）。**0.3.4 已清掉 R13 留下的行级错误回显尾巴**：5 处报错文案改为只留行号 + 字段名（如「第 3 行「星期」看不懂，请检查这一列」），CSV 表头不再回显「当前表头」原文，CSV 表头日志只记行号，文件导入失败日志对非 `FormatException` 只记运行时类型；解析器层与 UI/日志均不再带单元格、表头、工作表名或 A1 标题原文（既有 18 条逐字断言已按授权改写；另 `migration_test`/`db_backup_test` 随 schema 版本机械调整，其余既有断言未动）。
- 只发 arm64-v8a 包：32 位安卓机与 x86 模拟器装不上（离线 OCR 原生库只发布 arm64）。
- 数据仅本地：没有账号、没有云同步。
- **通知与清晨预取**：只发一条总览；开关默认关闭；Doze/EMUI 可能延迟或跳过 06:40 预取——此时 07:00 仍按上次缓存准点发旧内容，直到下次预取/打开 App 重排；不承诺 100% 准点。Android 12+ 精确闹钟与 Android 13+ 通知权限路径已实现但未在真机验证（真机 Android 10）。不做雨前提醒/智能推送，不做 iOS。
- **待办**：不做标签/子任务/重复/单条提醒通知/番茄钟（专注钟已在 0.3.3 R14 落地）。`下节课前` 的截止时间在添加/编辑时写死，重导课表不会自动重算；截止只选日期不选时间按当天 00:00 存（显式选 00:00 也按无时间显示）。新口径下「今天」是已开始且未完成（含未来截止/无截止）；`start_at` 为空（NULL）视为立即生效，旧数据不回填也进「今天」；「明天 / 无日期」不再产生任务。通知里的待办数随既有重排节奏更新（打开 App / 天气加载 / 06:40 预取），新增或勾掉待办不会立刻改已排通知。
- **专注钟**：不做白噪音 / 统计图表 / 连续天数 / 多轮自动循环 / 按下节课倒排；不引入前台服务——切后台时到点通知靠预排的系统闹钟，进程被杀时本轮不会落 `completed=true` 记录（下次开始会把遗留 open 行收口为未完成）；退出专注页即结束当前专注（记未完成）。今日统计按 `started_at` 归日（跨午夜的一轮算开始那天）。Android 12+ 未授精确闹钟时后台到点可能延迟（降级不精确）；通知权限 / 渠道静音时只有页内提示与前台震动。Android 13+ 通知权限与 12+ 精确闹钟路径已接入但未在真机验证（真机为 Android 10）。通知预约已向上取整到整秒，不再早于 `endAt`；仍不承诺 100% 准点（系统调度/Doze 可能延迟）。
- **洗衣 / 脏衣篓**：不做洗衣统计 /「该洗了」提醒 / 按件清洗耗时；每件晾干天数限 1–7 天；内置配件（棉帽 / 围巾 / 手套 / 帽 / 袖套 / 墨镜，无数据库行）只展示、不能拖；只有落库的衣 / 裤 / 鞋 / 自有配件可放进脏衣篓。按本地日期结算，手动改手机日期会改变倒计时；到期结算发生在 App 启动 / 回前台、打开衣柜、打开脏衣篓时，页面一直停留跨午夜不会自动刷新（重新进入即结算）。
- **今日穿搭锁定 / 人体模型**：只锁当天当前展示这一套（不锁未来/历史、不支持多套同时锁或定时解锁）；锁定只认当天日期键，App 一直停在后台跨午夜时下一次打开/回前台触发洗衣重载后失效；0.3.6–0.4.1 的手动替换只允许换同部位/槽位、不增删层（**0.4.2 起改为试衣间：允许穿/换/卸/空槽**，见下 R22）；允许越规则但不重算算法推荐；0.4.2 起手动卡 fitLabel 显示冷热结论 +「手动」徽标（不再固定「手动搭配」）；不做真实照片抠图、3D、动画、历史穿搭日历；不提供按颜色筛选/录入（颜色列有值则用于模型，否则按品类默认色）。未锁定时把当前（含手动）方案里的件拖进脏衣篓仍按 0.3.5 行为剔除重算。
- **换装面板补强（0.3.7，0.4.2 起退役）**：原「长按上身任一部件弹外层 + 内层两组候选、同层落点替换候选所属槽位」与下装/鞋/头/配件单槽位面板已由试衣间取代；`candidatesForPart` 与上身上下层映射/分组规则保留在 `outfit_candidates.dart` 复用为自动判定依据与单测覆盖。旧面板相关 14 条用例（`home_outfit_upper_panel_test.dart`）按授权整文件删除；`home_outfit_lock_test.dart` 4 条整测改写为试衣间流程 + 1 条局部（锁定长按不面试衣间、锁定提示「替换」→「换装」）；`home_outfit_weather_test.dart` / `outfit_lock_provider_test.dart` / `outfit_lock_repository_test.dart` 各 1 条「手动搭配」断言改为精确冷热结论（含保暖值）；其余既有断言 0 改动（逐条见 `交接/R22-授权清单.md` / `R22-交付.md`）。
- **试衣间（0.4.2）**：落点为身体大区（头/上身/下装/脚/配件），层与槽位按角色/品类自动判定（歧义规则见上「试衣间」节）；不做手动选层/拖动排序/多选/批量换；右栏只列可穿且未穿的真实件（清洗/晾晒/删除/已穿不列）；内置 `acc-*` 只展示不可拖（不可卸下），仅真实衣柜配件可穿/卸；空槽允许存在（可全卸，缺件提示与可能偏冷照常）；手动换上的件在清洗/归档/删除后 `manualView` 失效回推荐（沿用 R17 口径）；试衣间只在有天气时评估（无天气时提示无法评估、仍可换装保存）；评估结果只用于展示/落库 `rNeed/rWear`，不改算法公式、不反写推荐/校准；「完成」返回首页后显示手动方案；试衣间不做历史穿搭日历、3D/照片/真实布料、动效引导。（R28 阶段一起内置配件可拖穿脱，见上「试衣间配件可拖穿脱（0.4.8 · R28 阶段一）」节）
- **定位与城市（0.3.7 ；0.4.1 起精简）**：只做前台定位、只在用户点「使用当前位置」时申请；不申请后台定位、不做地图展示 / 地图选点 / 接地图 SDK；不手填经纬度。**0.4.1 起设置页与首启页都不再有内置预设城市**（`kCityPresets` / `selectPreset` / `upsertPreset` / `city_presets.dart` 已删）；首启页必须先选城市才能「开始使用」（未选只提示、不写库）。逆地理走第三方免费接口 BigDataCloud（无 Key；`zh-Hans`），不可达 / 超时（总超时 ≤4s）/ 空名时降级「当前位置」+ 坐标（复用固定行），不显示省 / 国家、不自造城市名，也不覆盖真实城市行。搜索只按城市名（中文 / 拼音）查 Open-Meteo Geocoding，未按 `feature_code` 过滤（同名 / 乡镇级结果靠「省份 · 国家」区分）；不提供城市收藏 / 历史 / 删除入口。城市去重按 remoteId → 同名且 admArea 不冲突 → 坐标各差 ≤0.1° 近似，极端情况下相邻/同名城市可能复用同一行。GPS 权限被拒 / 定位关闭 / 超时只给中文提示与系统设置引导，不反复弹窗；iOS 未加定位权限描述（本轮仅 Android 真机验证）。选城市后刷新天气 / 穿搭并重排每日通知；通知排程失败不阻塞选城市。
- **实时天气现象（0.3.7）**：天气卡与穿搭卡只显示**当天**最近整点的现象 + 当前气温 / 体感（数据来自当前合并后的逐小时；`weather_code` 优先、和风 `condition` 文本兜底）；缓存停在昨天、或旧缓存无 `weather_code` 且无和风文本时不显示天气行（不硬编占位）。天气现象不参与穿搭公式；大数字体感仍是白天均值。
- **界面与交互（0.4.0）**：UI 优化为试验轮定稿，schema 当时仍 v9（0.4.1 已升 v10）、无新依赖；新增 81 条测试（设计 tokens/主题 26、组件与动效 36、首页 420 布局 2、设置 6 分组与使用贴士·关于等 17），当时总数 859；既有 778 条断言仅 5 处经批准适配（设置页 3 处 `ensureVisible` + 换装面板 2 条旧文案改负断言）；减弱动效由 widget 测试覆盖、未在 Android 10 无障碍「移除动画」开关上真机实测；`AppStagger` 首屏交错组件保留未启用；不做自定义字体 / 主题皮肤 / Web·RN 依赖；R19 聚合卡未做，R21 引导/帮助当时未做（0.4.1 已做）。
- **新手引导与使用帮助（0.4.1）**：引导与帮助全部离线、无埋点、无联网教程/视频；首启引导只在「新用户完成开始使用后首次进首页」自动弹一次，随时可跳过；老用户升级不自动弹全屏（迁移视为已看当前版本），只在各页「?」、帮助中心与设置「新手引导」入口可见；设置/帮助「重看引导」不写库、不改已看状态。引导步骤当前 5 步均为 v1（`kCurrentGuideVersion=1`，后续新增功能可升版本/追加步骤后再提示）。**R21 补丁（2026-12-23 重出 `0.4.1+51`）**：引导期间系统返回键被吞掉（课表步按返回不 pop 课表、不退化整屏遮罩；跳过/完成后恢复）；蒙层只拦点击、不吞纵向滚动（蒙层上竖直拖动转发给当前页主滚动体；首页列表 / 课表网格·空态；点下层仍被拦截）；高亮洞由宿主逐帧测量跟随（无 30 帧上限、空闲不排帧、不拖住 `pumpAndSettle`）；进入每步按卡片实际顶边把目标滚进「卡片以上可见区」（首页列表 / 课表页底部预留卡片高度；目标更高时先对齐顶部、可继续拖动看余下；课表空态入口在 360×800 直接全可见、矮屏可上滑看全）。**已知边界**：引导期间点遮罩以外的下层操作仍被拦截；课表步空态在矮屏 320×480 需上滑看入口（不再 overflow）；极窄屏引导卡片正文内部可滚动；帮助弹层整层一起滚（上限 85% 屏高，极小屏需下滑到按钮）；文案与帮助数据集中在 `help_content.dart`，改页面按钮文案时需同步核对。测试 931 条全绿（既有 921 条断言 0 改动 + 新增 10 条 `guide_patch_test`）；R21 既有断言改动仅 W4 预设授权用例 + `settings_r20_groups_test`（R21 要求「使用帮助」落地，原断言写明「留给 R21」）+ 迁移版本机械调整改动（逐条见 `交接/R21-交付.md`）。
- **界面与交互（0.4.3 · R23）**：同时只注册一套主题包 B（`freshMorningTeal`），**无主题切换 UI / 无 `theme_id` 存储**；后续多主题=增补 bundle（步骤见 `DESIGN.md`「主题包结构」）。品牌 `#D2503C` 退为 seed / 装饰 / 品牌印记；**暖签名 `secondary`（`#B8432F` / `#FF9A84`）用于锁定按钮、脏衣篓入口、穿搭卡头图标、人形锁标、手动/晾晒徽标与试衣间暖色强调；`tertiary` 琥珀用于天气现象图标/提醒；换装/主操作/待办/专注仍 `primary` 青绿**。Phosphor 走 P1 自嵌（Regular/Fill 各 103 const，`Icons.*` 归零；不引三方图标包；字体 MIT 随仓库）；实装用到 94 个图标名（W1 预研 89 个，差异以 `icon_replacement_plan.md` 为准）；MaterialIcons / CupertinoIcons 字体仍随 Flutter 框架打包（树摇后 2,408 / 844 B）；`matchTextDirection: true` 面向中文 / LTR 场景，未做 RTL 回归。引导动效未做离开动画 / 视差 / 循环 / 数字滚动；5 步仍为 v1（`kCurrentGuideVersion=1`）；引导卡矮屏适配只在生产侧调布局，未改 R21 测试。减弱动效由 `guide_motion_test` 的 widget 级 `disableAnimations` 覆盖，**真机系统「移除动画」开关未单独实测**。OCR 18 张 221 行 0 差异；真机终态与数据恢复见 `交接/R23-交付.md` / `E:\dev\_tools\r23_w5_device\README.md`；**Unipage 改名待补**；R19 首页聚合卡 + R19 补丁（B2 + 冷启动兜底）已发布 v0.4.4（`0.4.4+54`，2026-12-25）。真机仅 Android 10（PPA-AL20 / 1080×2400）；iOS 不做。
- **首页「今天 / 明天」聚合卡（0.4.4 · R19；含 R19 补丁 B2 + 冷启动兜底）**：只做今天/明天两档（不做本周其他天/昨天）；明天视图只读（不勾选/不进编辑/不添加）；明天待办按 **B2**（未完成且已开始：`start_at` 空或 ≤ 明天；含已逾期/今天到期/明天到期/以后到期/无截止；不含未来才开始/已完成；2026-12-25 规划方批准，原口径 A 作废；R15 后 `board.tomorrow` 恒空）；已逾期/今天到期进逾期区并着 danger 色，今天到期加「已逾期」标签、`due < 今天` 沿用 dueText 前缀、`due >= 明天`/无截止无标签；集合先截断到 3 条再混排；课程/待办各最多 3 条（课程「还有 N 节课」/待办「还有 N 条」）；无开学日只认 `weeksMask=0`、不用 `maxWeek` 截断（与 `todayPeProvider` 同口径）；冷启动：`_prewarmCachedMorning` 预热期间持临时监听（防 Riverpod 3 暂停挂起）+ 1.8s 超时兜底 + 异常只日志，不阻塞 `runApp`（不改首页加载/缓存/通知预取语义）；不改每日总览通知（仍只含待办）、课表页、待办页；`help_content.dart` 里「首页待办卡」表述留下一轮同步；无新依赖、schema 仍 v10。
- **体验快修（0.4.6 · R26，已发布 v0.4.6）**：① `AppThemeTokens` / `AppSemanticColors` 未实现 `==` / `hashCode`，新建 `ThemeData` 重建 `MaterialApp` 会被 `AnimatedTheme` 视作换主题触发 200ms 过渡（真实 App 仅 profile 重建时发生；后续可选缓存 `ThemeData` 或补 `==` / `hashCode`）；② 引导滚动中洞最多滞后 1 帧测量（约 16ms；停止后精确=锚点，空闲不排帧；后续真机若仍感知延迟再审视）；③ 提示条跨天/换城依赖界面重建触发（回前台 / 交互 / 重算等；无定时器；`outfitFeedbackProvider` 仅内存态、重启即清）；④ 试衣间无帮助页 / `?`；Unipage 改名仍待补；⑤ APK 仍 debug 签名（只能侧载）；⑥ 发布已完成（2026-12-26，v0.4.6；tag `v0.4.6` → 构建 commit `612f6ae`；见 `交接/发布-v0.4.6-记录.md`；下载区已收口）。真机仅 Android 10（PPA-AL20 / 1080×2400），iOS / 性能 / 内存未测；真机快测结果 / 冷启动 / 截图见 `docs/开发日志.md` 顶部 R26 条目与 `E:\dev\_tools\r26_w5_device\README.md`。
- **试衣间三栏 + 穿衣标准 −0.06 clo（0.4.7 · R27，已发布 v0.4.7）**：① **推荐平手排序**：`OutfitEngine._stableOrder` 在 `tieEpsilon` 内按衣物 id 排序，因此数据库口径（`cN`/`sN`）与演示清单口径（原始 id）在个别温度会选出不同但等价的推荐（如 −10℃；评估同为 `0.36/0.28` 正好）——既有行为、本轮未改引擎；真实使用走数据库 id，不影响推荐质量，测试夹具按数据源取口径；② **试衣间无帮助页 / `?`** 沿用；锁定后首页「换装」按钮禁用、长按模型只给提示（R22 既定），**锁定态试衣间只读**无产品入口（由 Widget 测试覆盖；真机验证锁定后入口被拦 + 提示）；③ 三栏展开首帧右列 60dp，类别/子衣柜按钮采用紧凑布局（icons 14/15、按钮 24×24、列表/按钮 padding 收紧）避免 overflow，展开 200ms 内随宽度重排；④ 拎起为静态/200ms 变换（上移 13 画布 px、放大 1.05、整件绘制外接框描边/光晕；减弱动效直切）；⑤ 试衣间仍只评估有天气时、无天气可换装保存；不做手动选层/拖动排序/多选/批量换、不做 3D/照片/历史穿搭日历；⑥ 沿用 R26 遗留：`AppThemeTokens` / `AppSemanticColors` 缺 `==` / `hashCode`、引导滚动 1 帧测量滞后、提示条跨天/换城依赖重建、APK debug 签名、真机仅 Android 10、debug 构建带已有档案白屏（R19 已知 debug-only；本轮 debug 仅用于 `run-as` 恢复/拉库）、Unipage 改名待补；⑦ **R27 已发布 v0.4.7**（2026-12-27；`0.4.7+57`；构建 commit `0c4cb64`；空槽行双加号已在发布前小修去掉，只保留「＋槽名」+「空」）。本地构建 APK 五项与真机快测/小修复核见 `交接/R27-交付.md`、`E:\dev\_tools\r27p_w5_device\README.md`。
- **试衣间配件可拖穿脱（0.4.8 · R28 阶段一，已发布 v0.4.8）**：① 同品类压制按「参与保暖真实可穿件（`thermalR>0`）」判定；真实可选件（`rValue=0`）不压制内置件；② 右栏 = 真实件在前 + 内置候选在后；内置件已穿不列、脱下后回列；③ 中列内置件拖回衣柜落库 `clothingId=null` + 名称快照，重启按 `builtInAccessoryIdForName` 还原；④ `fittingPartCanRemove`/`fittingRemovableParts`/`isRealId` 旧语义保留（真实件才 true；拖脱统一走 `fittingPartCanUnequip`）；⑤ 沿用 R27 遗留（试衣间无 `?`、APK debug 签名、真机仅 Android 10、`AppThemeTokens`/`AppSemanticColors` 缺 `==`/`hashCode` 等）；⑥ **R28 阶段二（UI 彻底改版 / 定制图标 / 样张）未做**；⑦ **R28 阶段一已发布 v0.4.8（2026-12-28；`0.4.8+58`；release [v0.4.8](https://github.com/zFe3/-APP/releases/tag/v0.4.8)；tag `v0.4.8` → 构建 commit `7e728e8`；R28 阶段二未做）**。

## Roadmap

- [x] 课表导入 → 自动识别体育课与场地（室内/室外）
- [x] 用户反馈闭环：穿完点一下「冷/正好/热」，按部位回写偏置
- [ ] 衣柜拍照录入与颜色/风格搭配
- [x] 通知与清晨预取（每日 07:00 总览 + 06:40 WorkManager 预取 + 缓存兜底）
- [x] 待办（A）：首页今天卡（R19 起升级为「今天 / 明天」聚合卡）+ 分组待办页 + 下节课前 + 每日通知待办数
- [x] 矩阵型 Excel（星期 × 节次）导入 + 未排具体节次课程（0.3.2）
- [x] 专注钟（R14，25 分钟专注 + 5 分钟休息可自定义、首页入口、到点通知/声音/震动）
- [x] 待办起止点（今日 / 下节课前 / 自定义起止 / 无截止）+ 快速添加「粘住」修复 + 行级错误去回显 + 专注通知预约取整（R15，0.3.4；补丁 B：NULL 旧待办立即生效）
- [x] 洗衣状态与脏衣篓（清洗中 / 晾晒中、拖今日穿搭进篓、一键洗衣服、每件改倒计时/状态、按天到期自动回可穿；R16，0.3.5）
- [x] 今日穿搭卡：锁定 + 不依赖照片的人体模型换装（锁定快照、待洗徽标、长按部位备选、拖拽替换并持久化；R17，0.3.6）
- [x] 定位与天气显示（GPS 最近城市名 / 只搜城市名的城市搜索 / weather_code 实时天气现象）+ 上身换装面板补强（外层+内层全列、同层落点替换候选槽位；R18，0.3.7，已发布 v0.3.7）
- [x] UI 优化（R20，0.4.0）：设计 tokens + 亮/暗主题 + 通用组件全量替换 + 首页重排 + 二级页统一（设置 6 分组 / 衣柜·脏衣篓卡片 / 课表壳层 / 待办·专注·首启）+ 轻量动效与触觉 + `DESIGN.md` / `emil-review`（试验轮定稿，schema 仍 v9）
- [x] 新手引导与使用帮助 + 城市选择精简（R21，0.4.1+51，已发布 v0.4.1（2026-12-23）；补丁重出包：引导中可滚动/洞跟随/目标避让卡片/吞系统返回键）：首启 5 步蒙层高亮引导（可跳过/上一步、重放不写库）+ 7 页「?」帮助弹层 + 使用帮助中心 + 空态下一步 + schema v9→v10 `guide_version` + 设置/首启城市只留定位/搜索（删 8 预设与预设代码）
- [x] 试衣间：左人物模型 + 右衣柜双栏拖拽换装，换完重算冷热与保暖值（R22，0.4.2+52，已发布 v0.4.2；内容已包含在 0.4.3+53；旧 R18 长按候选面板退役；真实配件可穿/卸、内置 `acc-*` 只展示；手动卡改冷热结论 +「手动」徽标）
- [x] UI 二期（R23，0.4.3+53，已发布 v0.4.3）：B 晨光青绿 + 主题包结构（只注册 B、无切换）+ Phosphor 图标 P1 自嵌（236 处 / 110→94、无三方包、`Icons.*` 归零）+ 引导动效（洞 200ms 插值 / 卡片 AppReveal / 按压反馈 / 减弱动效）+ R21 矮屏引导适配；999 测试
- [x] 首页「今天 / 明天」聚合卡（R19 + R19 补丁，0.4.4+54，已发布 v0.4.4，2026-12-25）：分段「今天 | 明天」+ 查看全部；今日课程 + 今天/逾期待办按时间混排（逾期在前、带时刻按分钟同分钟课在前、无时刻最后）；明天只读预览（明天课程 + 明天待办 B2：含已逾期/今天到期/明天及以后/无截止；今天到期加「已逾期」标签；逾期区→明天带时刻与课程→其余）；课程/待办各最多 3 条（还有 N 节课 / 还有 N 条）；空态与既有 key 保全；R19 补丁含冷启动预热不阻塞 runApp（临时监听 + 1.8s 超时兜底）；1044 测试
- [x] 课表导入周次策略：图片导入后选「暂按每周都上 / 只排到某一周」，周视图改 / 增 / 删只作用于当前周（R29，0.4.5+55，已发布 v0.4.5，2026-12-25）：1081 测试
- [x] 体验快修（R26，0.4.6+56，已发布 v0.4.6，2026-12-26）：反馈校准（冷/热当场重算 + 数值提示；正好零写入；重置校准；提示条同日同城护栏）+ 引导本体高亮（去 200ms 洞插值 + 宿主补帧 / 1 帧边界）+ AppBar 统一（`?` 左上 / 操作右上，7 页；二级页返回键 + `?`）+ 帮助/引导文案同步（R29 课表口径）+ 1136 测试
- [x] 试衣间三栏重做 + 穿衣标准 −0.06 clo（R27，0.4.7+57，已发布 v0.4.7，2026-12-27）：左模型（拎起 13px/1.05/主色描边光晕；模型件拖拽退役）/ 中已穿清单 + 空槽行（9 槽、已穿行、选中行、真实件拖回）/ 右衣柜门（60dp）→ 6 类别 → 子衣柜（只列可穿未穿真实件）；点选切换/自动展开/拖换/拖加/拖脱/拒绝/栏外 no-op/越规则/锁定只读/定位/持久化/失败回滚；穿衣标准躯干/上肢/下肢 −0.06 clo（头手/阈值/其余不动）；1163 测试（旧 25 双栏 → 37 三栏 + 15 标准 + B 22 + C 6 授权改）
- [x] 试衣间配件可拖穿脱（R28 阶段一，0.4.8+58，已发布 v0.4.8，2026-12-28）：内置 acc-* 6 件纳入右栏候选 + 中列拖脱；同品类参与保暖真实件压制、真实可选件不压制；可选棒球帽/墨镜不参与保暖；1175 测试（+12）；R28 阶段二 UI 改版/定制图标未做
- [ ] Unipage 改名（待补任务；R23 未做）

---

## 开发

```bash
flutter pub get
flutter test          # 1175 项
flutter build apk --release
```

国内网络下构建可能需要 `FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn`，
以及一个能解析 `io.flutter:*` 引擎产物的 Maven 镜像（见 `docs/` 与项目 memory）。

## License

[The Unlicense](LICENSE) —— 公有领域，随意取用。
