# R23 UI 二期 · W1 候选设计系统与样张（3 套；已选定 B 晨光青绿 · W2–W5 已落地）

> **状态（2026-12-24 更新）：已选定 B 晨光青绿**（2026-12-23 用户拍板）；**W2–W4 已按 B 落地**（commit `33ac6ab` 换肤 + 主题包 / `4f4cf52` Phosphor P1 / `5f6dbe2` 引导动效）；**W5 收尾**（`0.4.3+53`，版本 commit `3e4f3b2` + 暖签名收尾/构建 commit `9b3775e`，APK 已出、待发布；OCR / 真机终态见 `交接/R23-交付.md`）。**实际落点与样张差异见 §11「落地对照」**；A/B/C 三套候选的色板、样张与 W1 判断保留为历史记录。
> **W1 闸门（历史）**：W1 只出 **3 套候选设计系统 + 静态样张**供用户挑一套（或混合）；**未改 `lib/`、`pubspec.yaml`、`test/`、未跑构建/APK**。选定后才进 W2–W5（版本 `0.4.3+53`；R19 顺延 `0.4.4+54`）。
> 日期：2026-12-23；基线：v0.4.2+52（`8c9c75a`；980 测试全绿；schema v10）。
> 依据：UI UX Pro Max skill（MIT，v2.15.0，commit `8b5fb8c`；留档 `docs/ui/skills/ui-ux-pro-max/`；原始输出与对照见 `E:\dev\_tools\r23_w1\`）+ 现状事实卡 + 对比度实算。SKILL 只作设计参考/生成器；**未引入 Web/Tailwind/CSS 代码、未引字体包、未下载联网字体**。

## 0. 30 秒怎么选（W1 原文；已选定 B）

| 先看 | 位置 |
|---|---|
| 三套首屏 + 现状实拍并排（亮/暗） | [`r23-candidates/00-overview-first-light.png`](r23-candidates/00-overview-first-light.png) · [`00-overview-first-dark.png`](r23-candidates/00-overview-first-dark.png) |
| 三套首页全页并排（含天气/穿搭/待办/专注） | [`r23-candidates/00-overview-full-light.png`](r23-candidates/00-overview-full-light.png) |
| 单套全页亮/暗、组件板亮/暗 | 见 §9 样张清单（`A/B/C-home-light|dark.png`、`A/B/C-components-light|dark.png`） |
| 现状对照（v0.4.2 实拍亮 / R20 实拍暗） | `r23-candidates/current-home-light.png`、`current-home-dark.png` |

- **A 暖纸编辑**：把每天早晨排成一份只属于你的晨报——暖燕麦纸面 + 发丝描边 + 报刊字阶，**品牌陶土红仍是主色**；最稳、最像「大工晨报」的升级。
- **B 晨光青绿**：清晨第一眼干净透气——淡薄荷画布 + 深青绿主色 + 陶土红暖点缀，圆润软影；最清新、最明显换新。
- **C 墨蓝学院**：一本排版讲究的学院手账——冷白纸面 + 学院藏蓝 + 红笔/黄铜点缀，更方更扁更安静；最克制、最有辨识度、工具感最强。
- **我的推荐排序：C > A > B**（理由见 §7）。若最看重「品牌红继续当主角 / 风险最低」选 A；最想要「明显换新、亲和治愈」选 B；想要「克制有辨识度、耐看不网红」选 C。
- 可以混合（如 C 的排版 + A 的暖纸底），但建议**以一套为底只换 1–2 个 token**（底纸或主色），避免两套圆角/阴影规则打架。
- 选定后请回复：**「R23 选 X」**（可加一句想微调的点）；同时请一并确认 **W3 图标实现路径**：**P1 自嵌 Regular/Fill 字体 + 自建 const 表（推荐，无第三方包）** 或 **P2 引同源 `phosphor_icons 3.0.1`**——原因见 §6（原批准的 `phosphor_flutter 2.1.0` 在当前 Flutter 3.50.2 上**无法编译**，不能直接加）。

> **已拍板（2026-12-23）**：风格选 **B 晨光青绿**；W3 走 **P1 自嵌**。以上排序 / 推荐 / 回复方式是 W1 当时的文本，保留为历史记录；实际执行见 §11。

## 1. 一览（对照现状）

| 维度 | 现状 v0.4.2+52 | A 暖纸编辑 | B 晨光青绿 | C 墨蓝学院 |
|---|---|---|---|---|
| 风格来源（skill 命中） | —（R20 手工克制工具风） | Diary & Journal App → **Soft UI Evolution**（+ E-Ink/Paper、Editorial Grid 理念） | Productivity Tool → **Flat Design**（+ Soft UI Evolution 柔影） | Academic Journal → **Swiss Modernism 2.0**（`--density 7` → App Shell） |
| 主色 / 画布（亮） | `#B8432F` / `#F7F5F2` | **`#B8432F`**（品牌红保留）/ `#F4EFE4` 暖燕麦 | **`#0E6E63`** 深青绿 / `#F2F7F3` 淡薄荷 | **`#1E3A5F`** 学院藏蓝 / `#F5F7FA` 冷白 |
| 品牌 `#D2503C` 角色 | seed + 装饰 | **主色**：`#B8432F` 承载白字/链接/按钮（5.41:1），`#D2503C` 作装饰/大图标 | **暖色签名**：`#B8432F`（亮）/`#FF9A84`（暗）用于天气日、锁定、脏衣篓、手动，约 5–8% 面积 | **红笔/印章**：`#B8432F` 用于锁定、换装、手动、提示，约 3–5% 面积 |
| 次色 / 第三色（亮） | 无独立次色（语义色为主） | 墨蓝 `#33566B` + 黄铜 `#8A5A00` | 品牌陶土红 `#B8432F` + 琥珀 `#8F5E00` | 品牌陶土红 `#B8432F` + 引用金 `#8A5A00` |
| 卡片圆角 / 按钮 | 16 / 12 | **12 / 10**（更方） | **20 / 14**（更圆） | **10 / 8**（最方） |
| 阴影（亮） | 双层极轻影（blur 14 + 2） | 双层更轻影（blur 8 + 2）+ 发丝边 | 一组软影（blur 20 + 2）+ 淡边 | 几乎无影（0 1 2）+ 1px 冷边 |
| 卡头 / 正文 / 大数字 | 16/700 / 14 / 44 | **18/700 / 15 / 46** | **18/700 / 15 / 46** | **18/700 / 15 / 46** |
| 体感（一句话） | 暖白纸卡 + 砖红单强调的克制晨报 | 纸感、发丝线、报刊字阶；暖而克制 | 薄荷底 + 青绿主色 + 暖橘；清新亲和 | 冷白 + 藏蓝 + 红笔；冷静有秩序 |
| 密度 | 中高（整页 ~2 屏） | 中（留白略增、行高 1.6） | 中（圆润呼吸感） | 中高（行高 1.5、更方更紧凑） |
| 图标（Phosphor） | 现为 Material 线性 236 处/110 个 | Regular 默认 + Fill 选中/锁定/强调；16/20/24 | 同左（圆角底块更常见） | 同左（细笔触、克制） |
| 主要风险 | — | 变化幅度最小，可能「换了又没换」 | 绿色主视觉偏离品牌；偏「治愈/网红」；暖冷混搭需克制 | 偏冷、红笔面积小；若处理不好显「公文/学院」 |
| 最适用户 | — | 想保留品牌红与暖意、要晨报/杂志感 | 想明显换新气象、更亲和治愈 | 想更克制、更工具感、更耐看 |

> 现状暗色实拍只有 R20 cp2（v0.4.0；AppBar 少 R21 的 `?`、数据不同）；三套候选暗色均为按方向重新调过的独立色板（**不是**反色、也不是 skill 的通用 slate），对比度逐项复测（见 §3.3 / §4.3 / §5.3 与附录 A）。

## 2. 现状基线（对照用，细节见 `E:\dev\_tools\r23_w1\current-ui-facts.md`）

- **三层表面**：画布 `#F7F5F2` → 白纸卡 `#FFFFFF`（圆角 16、1px `#E3DDD7`、亮色双层极轻影；暗色仅描边）→ 太阳底 `#F0ECE7`；暗色 `#121110 / #1C1A18 / #272320`。
- **首页顺序（不变）**：AppBar（城市名 + 衣柜 / 刷新 / 待办 / 设置 / `?` 帮助）→ 天气卡 → 体育课三 chips → 穿搭卡（卡头+锁定 → 脏衣篓行 → 天气行+适配徽标 → 人体模型 → 明细 → 算账块 → 一天里的穿脱 → 换一套 / 换装 / 调整衣柜）→ 卡外反馈条 → 待办卡 → 专注卡 → 免责声明。无底部导航/Tab/Drawer。
- **图标**：`Icons.*` 236 处 / 110 唯一 / 24 文件；无 CupertinoIcons / 自定义 IconData / 第三方图标包。
- **与现状的差异（三套共同）**：体感大数 44→46；卡头 16→18（由 `SectionHeader` 组件级设置，不动 `titleMedium` 令牌）；正文 14→15；卡头/按钮/徽标/输入/列表/弹层按各自风格换肤；**不动结构/文案/Key/业务**。AppBar 标题保持 20/700（不放大，避免 360dp 下 5 个动作 + 长城市名挤压）。
- **样张口径**：候选样张按 390×844 逻辑画布绘制（@2x）；现状实拍为 360×800dp（1080×2400@3x）。总览按同宽缩放，现状画面约大 8%，仅作风格对照；正式实现以 360dp 真机为准。样张中「交高数作业 / 取快递」为演示数据，不改/不新增正式文案；人体模型为简化示意，正式实现沿用现有自绘插画。

## 3. 候选 A · 暖纸编辑（Warm Paper Editorial）

> 一句话：**把每天早晨，排成一份只属于你的晨报。**

### 3.1 设计要点

- **纸感**：暖燕麦画布 `#F4EFE4` + 纸白卡 `#FFFDF8` + `1px` 暖发丝描边 `#DCD3C2`；卡片比现状更平（几乎只靠描边+极轻影），像一张压印的纸。
- **报刊字阶**：体感 46/700（紧字距 −0.5）→ 卡头 18/700 → 正文 15/400（行高 1.6）→ 标签 13/600；去掉大圆角与厚阴影，改用「大数字 + 细线 + 留白」的编辑节奏。
- **品牌红继续当主角**：`#B8432F` 是主色（按钮、链接、选中态、图标），`#D2503C` 用于装饰/大图标/品牌印记；墨蓝 `#33566B`（课程/信息/链接辅助）与黄铜 `#8A5A00`（提醒/次级强调）是**备用辅助色**，默认只占很小面积；样张首页以砖红 + 墨色为主。
- **圆角收紧**：卡 12、按钮 10、胶囊/徽标 6、底部弹层 24；比现状（16/12/8/28）更「印刷品」。
- **AppBar 底部 1px 发丝线**（拟经 `AppBarTheme.shape` 的 `Border(bottom: ...)` 实现；W2 验证 `material_ui` 支持；如不支持则退回无底线，不为底线改页面结构），像报头分隔线。

### 3.2 Skill 依据（采用与改写）

- **采用 query**：`warm paper diary journal student planner app` → **Diary & Journal App → Soft UI Evolution**；色板 `Diary & Journal App`（原始：primary `#92400E`、secondary `#A16207`、accent `#6366F1`、bg `#FFFBEB`、card `#FFFFFF`、muted `#F8F3F0`、border `#F1E8E2`；notes「Warm journal brown + ink violet」）；字体对 Kalam / Patrick Hand（手写；**不采用**）；Pattern Scroll-Triggered Storytelling（Web landing；**不采用**）。
- **分域补充**：`--domain style "editorial paper"` → **E-Ink / Paper**、**Editorial Grid / Magazine**（E-Ink 明确 dark `not-recommended`；Editorial Grid 明确不适用于 App/Dashboard）→ **只借纸面/高对比/编辑排版原则**；`--domain typography "warm editorial serif"` → Magazine Style / Editorial Classic / News Editorial（只借理念，不引字体包）。
- **Skill 原始效果/反模式/清单**：Effects「Improved shadows (softer than flat, clearer than neumorphism), modern (200–300ms), focus visible, measured contrast targets」；anti-pattern「Excessive decoration」；checklist：对比度可测、软影现代、圆角 8–12、动效 200–300ms、可见焦点、色彩层级清晰。
- **人工收敛（为什么）**：
  1. 主色保留品牌 `#B8432F`（skill 原始 `#92400E` 暖棕被品牌红替代，保证 #D2503C 延续；`#B8432F` 白字 5.41:1）。
  2. 不用 skill 的 ink violet `#6366F1`（on `#FFFBEB` 仅 4.31、暖纸+紫偏「网红」）；改墨蓝 `#33566B`（卡上 7.70:1）+ 黄铜 `#8A5A00`（卡上 5.83:1）作小面积信息色。
  3. 暗色**不采用** skill 的通用 slate（`#0F172A/#111827`）；按暖纸重调暖墨 `#16130F / #201C17 / #2A251E`，品牌提亮 `#FF9A84`。
  4. 圆角用 12/10/6/24（Soft UI 的 8–12 落到移动端卡片 12）；阴影用两层极轻暖影（0 1 2 6% + 0 2 8 5%），暗色仅描边。
  5. 字体全部系统 sans；编辑感来自字阶/字距/细线/留白，不靠衬线或手写体。
  6. Pattern 不做滚动叙事/视差；首页保持现有固定顺序，动效守 R20 `motion-decisions`。

### 3.3 色板（亮 / 暗，核心；完整 31 token 见附录 A）

| 角色 | 亮色 | 暗色 |
|---|---|---|
| 画布 canvas | `#F4EFE4` | `#16130F` |
| 卡片 card | `#FFFDF8` | `#201C17` |
| 压凹/输入 sunken | `#EBE4D5` | `#2A251E` |
| 正文 on / 次文 onVariant | `#1D1A16` / `#5A5347` | `#F3EDE2` / `#C4BBAE` |
| 描边 outline / 细线 outlineVariant | `#8B8272` / `#DCD3C2` | `#91887B` / `#3B342C` |
| 主色 primary / onPrimary | `#B8432F` / `#FFFFFF` | `#FF9A84` / `#3F0E06` |
| 主色容器 primaryContainer / 字 | `#F7E1DA` / `#45150C` | `#5A2016` / `#FFDAD2` |
| 强调 secondary（墨蓝）/ onSecondary | `#33566B` / `#FFFFFF` | `#A9C4D2` / `#102B38` |
| 强调容器 / 字 | `#DDE8EE` / `#0E2A37` | `#213B48` / `#D5E7F0` |
| 第三色 tertiary（黄铜）/ onTertiary | `#8A5A00` / `#FFFFFF` | `#EBC572` / `#3D2A00` |
| 第三色容器 / 字 | `#F6E8C8` / `#3A2800` | `#45330D` / `#FFE7B8` |

| 语义 | 亮：文字 / 容器 / 容器字 | 暗：文字 / 容器 / 容器字 |
|---|---|---|
| success | `#2F6B3F` / `#E2EEDD` / `#16351E` | `#86C892` / `#213B28` / `#C9EFD2` |
| warning | `#8A5A00` / `#F8ECCB` / `#3D2A00` | `#EBC572` / `#45330D` / `#FFE7B8` |
| danger | `#B3261E` / `#FBE7E5` / `#410E0B` | `#FF9A90` / `#4A1512` / `#FFDAD6` |
| info | `#2F5B7A` / `#E2ECF4` / `#0F2A3B` | `#9DC5E2` / `#16344A` / `#D4E5FF` |

**品牌关系**：`#D2503C` on 画布 3.70 / on 卡片 4.17 → **只作装饰/大图标/非小字**；可读文字/按钮用 `#B8432F`（on 画布 4.72、on 卡片 5.32、白字 5.41）；暗色用 `#FF9A84`（on 卡片 8.23、onPrimary `#3F0E06` 7.99）。

**关键对比度**：正文 on 画布 **15.12** / on 卡片 **17.05**；次文 on 画布 **6.63** / on 卡片 **7.48**；onVariant on sunken **6.00**；主色 on 画布 **4.72**；主按钮文字 **5.41**；主容器字 **12.26**；描边 on 画布 **3.31** / on 卡片 **3.73**（均 ≥ 4.5 / ≥ 3.0）。暗色：正文 15.89 / 14.54；次文 9.76 / 8.93；主色 9.00 / 8.23；主按钮文字 7.99；描边 5.30 / 4.85。

### 3.4 字阶 / 字重（中文系统字体，不引字体包）

| 层级 | 设计值 | 现状对应 | 用途 / 落地 |
|---|---|---|---|
| Display | 46 / w700 / 1.05 / −0.5 | `displayMedium` 44/700/1.05 | 体感大数字（`FittedBox` 已保护）；tabular 数字 |
| Headline | 28 / w700 / 1.22 | `headlineLarge` 30（现未使用） | 预留：帮助中心/引导大标题可选；不强制新增文案 |
| Title | 18 / w700 / 1.3 | `SectionHeader` 16/700 → **18**；`titleLarge` 20 不变 | 卡片标题（卡头）；AppBar 标题保持 20/700 |
| Body | 15 / w400 / 1.6 | `bodyMedium` 14 → **15**；`bodyLarge` 15 不变 | 正文、说明行、列表 |
| Secondary | 13 / w400 / 1.4（onVariant） | `bodySmall` 13/400 不变 | 次要说明、页脚、明细 |
| Label | 13.5 / w600 / 1.35 | `labelLarge` 14/600 → **13.5** | 按钮；胶囊 12.5/600；徽标 12/700（`AppBadge` 内联 11 需同步） |
| Caption | 12 / w500 / 1.4（onVariant） | `labelSmall` 11/500 → **12/500** | 辅助标注、眉题 |

> 字重只用 400/500/600/700；不用 800/900；不做斜体；中文不加大字距（仅 12–13 的眉题/标签可 +0.2–0.4）。

### 3.5 圆角 / 间距 / 阴影 / 背景层级

- **圆角**：`sm 6`（胶囊/徽标/输入内件）、`md 10`（按钮/输入框/内嵌面板）、`lg 12`（卡片）、`xl 16`、`sheet 24`（底部弹层）、`pill 999`。
- **间距**：沿用 4 / 8 / 12 / 16 / 20 / 24；页边 16、卡距 12、卡内 16 / 主卡 20、区段 24（`AppSpacing` 不改，减少测试与布局扰动）。
- **阴影**：亮色 `0 1px 2px rgba(29,26,22,.06)` + `0 2px 8px rgba(29,26,22,.05)`；暗色无阴影，仅描边；卡片 1px `outlineVariant`；elevation 0；无渐变/模糊背景/纹理图（纸感靠颜色+描边+字阶，不靠噪声图/Shader，性能成本 ≈ 现状）。
- **背景层级**：`canvas` 暖燕麦 → `card` 纸白 → `sunken` 压凹纸（卡内面板 / 输入 / 头像底）；三套暗色 `#16130F → #201C17 → #2A251E`，靠明度差+描边分层。

### 3.6 组件外观要点（W2 落 `app_theme.dart` + `app/widgets`）

- **AppBar**：画布底、标题 20/700、图标 22 onSurface；**底部 1px `outlineVariant` 发丝线**（同 A：拟经 `AppBarTheme.shape`，W2 验证，不支持则退回无底线）；无阴影/无染色。
- **AppCard**：圆角 12、`card` 纸白、1px `outlineVariant`、极轻暖影（暗色仅边）；内嵌面板 sunken 圆角 10。
- **按钮**：Filled=primary/onPrimary 圆角 10；Outlined=primary 字 + `outline` 边；Text=primary；Tonal=primaryContainer/onPrimaryContainer；高度 44；按压 0.97 / 120ms（不变）。
- **胶囊/选择**：圆角 6–8；未选 `sunken` + `outlineVariant` 边 + onVariant；选中 `primaryContainer` + onPrimaryContainer + 1.2px primary 边。
- **徽标**：圆角 5–6 小标签；neutral=sunken/onVariant；brand=primaryContainer；success/warning/danger/info 用各自容器对。
- **输入/搜索**：`sunken` 底、1px `outlineVariant`、圆角 8–10；聚焦 2px primary；16 输入字。
- **列表/分隔**：行高不压；1px `outlineVariant` 发丝线；列表项 14–15/500；勾选框为 Phosphor `square`/`check-square`。
- **SnackBar**：墨色底（亮 `on` / 纸白字；暗色保持反色墨底）+ 圆角 8；危险用 `dangerContainer/onDangerContainer`。
- **BottomSheet**：顶部圆角 24、纸白底、把手 `outlineVariant`。
- **Dialog**：纸白卡、圆角 16、标题 20/700、细边。
- **动效**：沿用 R20 `AppMotion`（按压 120ms、入场 200ms、离开 140ms、弹层 280ms、减弱动效降级）；不新增装饰动画；引导洞 200ms 插值见 W4。

### 3.7 图标风格（Phosphor）

- **重量**：Regular 默认（1.5px 描边，A 的纸感细线相配）；**Fill** 只用于选中/锁定/强调/完成态（如 `lock`、`check-square`、`timer`、`sun` 的强调态）；**不混 Bold/Duotone**；空态大图标可用 Regular（48–64）或后续评估 Duotone。
- **尺寸**：16 内联/徽标；20 卡头、按钮、列表；22–24 AppBar；不新增随机尺寸。
- **语义色**：主操作/卡头/锁定/天气现象 = primary（`#B8432F`/`#FF9A84`）；课程/信息 = secondary 墨蓝；warnings/提醒 = tertiary 黄铜（`#8A5A00`/`#EBC572`）；次要图标 onVariant；语义状态用 success/warning/danger/info。图标对比 ≥ 3:1。

### 3.8 适用理由 / 风险

- **适用**：最贴合「大工晨报」与既有暖白/砖红资产；品牌识别零断层；纸感+字阶升级能明显「更精致、更晨报」；亮/暗都稳；风险最低，W2 落地最可预期。
- **风险**：① 与现状同属暖色系，**变化幅度最小**，用户可能觉得「换了又没换」；② 去掉厚圆角/厚影后，低端屏上纸卡与画布对比靠描边，需真机确认不糊；③ 编辑字阶依赖字号/字距，中文系统字体无衬线，若字重渲染偏粗会失「纸刊」感（真机 3x 屏需验证）；④ 墨蓝+黄铜+砖红三色，需严格控制小面积，否则花；⑤ 体感 46 + 卡片 18 需过 320×480/420×1200 溢出回归。
- **样张**：[`A-home-light.png`](r23-candidates/A-home-light.png) · [`A-home-dark.png`](r23-candidates/A-home-dark.png) · [`A-components-light.png`](r23-candidates/A-components-light.png) · [`A-components-dark.png`](r23-candidates/A-components-dark.png)

## 4. 候选 B · 晨光青绿（Fresh Morning Teal）

> 一句话：**清晨第一眼，干净、透气、带一点暖。**

### 4.1 设计要点

- **晨光薄荷**：画布 `#F2F7F3` 淡薄荷白 + 纯白卡 `#FFFFFF` + `sunken` 薄荷灰 `#E5F0E9`；卡面比现状更亮、更透，像清晨开窗。
- **深青绿主色**：`#0E6E63` 用于按钮/链接/选中/激活（白字 6.12:1）；比 skill 原始 `#0D9488` 深一档（原色白字只有 3.74，不达标）。
- **品牌红变「暖签名」**：陶土红 `#B8432F`/`#FF9A84` 用于穿搭卡头、锁定、脏衣篓按钮、手动/暖意提示（约 5–8% 面积）；天气太阳用琥珀 `#8F5E00`；整体是「青绿为底、暖橘点睛」。
- **更圆更软**：卡 20、按钮 14、胶囊全 pill、底部弹层 28；一组柔和两层影（blur 20 + 2），有明显但不过分的「软」。
- **友好细节**：主色容器浅薄荷用于脏衣篓/专注图标块/选中胶囊/输入底（浅色块而非重描边）；`刚刚好` 等状态仍走低饱和容器 + 深字。

### 4.2 Skill 依据（采用与改写）

- **采用 query**：`fresh campus morning routine student productivity app` → **Productivity Tool → Flat Design**；色板 `Productivity Tool`（原始：primary `#0D9488`、secondary `#14B8A6`、accent `#EA580C`、bg `#F0FDFA`、fg `#134E4A`、card `#FFFFFF`、muted `#E8F1F4`、border `#99F6E4`；notes「Teal focus + action orange」）；字体对 Plus Jakarta Sans / Plus Jakarta Sans（不引包）；Pattern Product Demo + Features（Web landing；不采用）。
- **分域补充**：`--domain style` → Soft UI Evolution（柔影/200–300ms）、Nature Distilled / Organic Biophilic（只借「清新、自然、柔和」气质，不取泥土/大地色，避免与 A 撞）；`--domain color` 邻近参考 Calendar & Scheduling、Weather App、Timer & Pomodoro。
- **Skill 原始效果/反模式/清单**：Effects「No gradients/shadows, simple hover (color/opacity shift), fast loading, clean transitions (150–200ms ease), minimal icons」；anti-pattern「Complex onboarding + Slow performance」；checklist：无渐变/影、4–6 实色、线条干净、简单形状、图标为主、快加载；constraints `keyboard-shortcuts`（移动端改写为保留外接键盘/焦点/返回键，不新增快捷键）；`--stack flutter` 单独查（ThemeData/ColorScheme/性能/列表）。
- **人工收敛（为什么）**：
  1. `#0D9488`（白字 3.74、on 薄荷 3.59）不达正文/按钮要求 → 主色加深为 **`#0E6E63`**（白字 6.12、on 画布 5.65）；不采用 skill 的 `on_primary=#000000`（黑字青绿）以保持明亮感。
  2. 橙 `#EA580C` 不达 4.5 → 暖色改用品牌 `#B8432F`（5.41）作 secondary；琥珀 `#8F5E00`（卡上 5.57）作 tertiary（天气/提醒）。
  3. bg 由高饱和 `#F0FDFA` 收敛为 `#F2F7F3`（更耐看、长时间看不刺眼）；border `#CFE0D6`。
  4. 圆角 8/14/20/24/28（不照搬 Flat 的 2px 方角；项目移动端更亲和）；阴影只保留一组两层软影（Flat 的「无影」在纯白卡+淡薄荷底上会缺少层级），暗色取消阴影、靠描边+明度。
  5. 暗色重调深青墨 `#0C1412 / #141F1C / #1B2B26`，主色提亮 `#7BD6BF`、onPrimary 深绿 `#04382F`；暖签名 `#FF9A84`。
  6. 字体系统 sans：用字重 700/600/500 与圆角/圆底块传达亲和；数字 tabular。

### 4.3 色板（亮 / 暗，核心；完整 31 token 见附录 A）

| 角色 | 亮色 | 暗色 |
|---|---|---|
| 画布 canvas | `#F2F7F3` | `#0C1412` |
| 卡片 card | `#FFFFFF` | `#141F1C` |
| 压凹/输入 sunken | `#E5F0E9` | `#1B2B26` |
| 正文 on / 次文 onVariant | `#10231E` / `#486056` | `#E9F3EE` / `#B1C6BB` |
| 描边 outline / 细线 outlineVariant | `#7B9186` / `#CFE0D6` | `#7D9489` / `#2A3C35` |
| 主色 primary / onPrimary | `#0E6E63` / `#FFFFFF` | `#7BD6BF` / `#04382F` |
| 主色容器 primaryContainer / 字 | `#D2EFE7` / `#073B34` | `#145046` / `#C7F4E8` |
| 强调 secondary（品牌暖红）/ onSecondary | `#B8432F` / `#FFFFFF` | `#FF9A84` / `#3F0E06` |
| 强调容器 / 字 | `#FBE3DC` / `#47150C` | `#5A2016` / `#FFDAD2` |
| 第三色 tertiary（琥珀）/ onTertiary | `#8F5E00` / `#FFFFFF` | `#F0C36A` / `#3D2A00` |
| 第三色容器 / 字 | `#FBF0CE` / `#3F2C00` | `#45330D` / `#FFE7B8` |

| 语义 | 亮：文字 / 容器 / 容器字 | 暗：文字 / 容器 / 容器字 |
|---|---|---|
| success | `#2E6F45` / `#DFF0E3` / `#12351D` | `#8BD59B` / `#1E3B28` / `#CBEFD4` |
| warning | `#8A5A00` / `#F8ECCB` / `#3D2A00` | `#F0C36A` / `#45330D` / `#FFE7B8` |
| danger | `#B3261E` / `#FBE7E5` / `#410E0B` | `#FF9A90` / `#4A1512` / `#FFDAD6` |
| info | `#25618C` / `#E0EDF8` / `#0B2940` | `#9CC9F0` / `#14354E` / `#D5E8FF` |

**品牌关系**：`#D2503C` on 画布 3.91 / on 卡片 4.24 → 不直接作小字；暖签名用 `#B8432F`（on 卡片 5.41）；暗色 `#FF9A84`（on 卡片 8.22）。新主色 `#0E6E63`（on 卡片 6.12、白字 6.12）；暗色 `#7BD6BF`（on 卡片 9.83、onPrimary `#04382F` 7.58）。

**关键对比度**：正文 on 画布 **15.12** / on 卡片 **16.39**；次文 on 画布 **6.28** / on 卡片 **6.81**；onVariant on sunken **5.83**；主色 on 画布 **5.65**；主按钮文字 **6.12**；主容器字 **10.24**；强调 on 卡片 **5.41**；描边 on 画布 **3.11** / on 卡片 **3.37**。暗色：正文 16.47 / 14.91；次文 10.37 / 9.39；主色 10.86 / 9.83；主按钮文字 7.58；描边 5.75 / 5.21。

### 4.4 字阶 / 字重

| 层级 | 设计值 | 现状对应 | 用途 / 落地 |
|---|---|---|---|
| Display | 46 / w700 / 1.05 / −0.5 | `displayMedium` 44 | 体感大数字 |
| Headline | 28 / w700 / 1.25 | 预留 | 帮助中心/引导大标题可选 |
| Title | 18 / w700 / 1.3 | `SectionHeader` 16→18；AppBar 20 不变 | 卡片标题 |
| Body | 15 / w400 / 1.55 | `bodyMedium` 14→15 | 正文、列表、说明行 |
| Secondary | 13 / w400 / 1.4 onVariant | `bodySmall` 13 不变 | 次要说明/页脚 |
| Label | 13.5 / w600 / 1.35 | `labelLarge` 14→13.5 | 按钮；胶囊 12.5/600；徽标 12/700 |
| Caption | 12 / w500 / 1.4 onVariant | `labelSmall` 11→12/500 | 辅助标注 |

- 字重 400/500/600/700；标题略松行高（1.25–1.3），正文 1.55；数字 tabular；中文不加大字距（标签可 +0.1–0.2）。

### 4.5 圆角 / 间距 / 阴影 / 背景层级

- **圆角**：`sm 8`、`md 14`（按钮/输入/内嵌面板）、`lg 20`（卡片）、`xl 24`、`sheet 28`、`pill 999`（胶囊/徽标）。
- **间距**：沿用 4/8/12/16/20/24；页边 16、卡距 12、卡内 16/主卡 20、区段 24。
- **阴影**：亮色 `0 6px 20px rgba(16,35,30,.08)` + `0 1px 2px rgba(16,35,30,.04)`；暗色无阴影仅描边；卡片 1px `outlineVariant`；elevation 0；**无渐变/毛玻璃/纹理**；单组两层影，GPU 成本低（不新增动画阴影）。
- **背景层级**：淡薄荷 `canvas` → 纯白 `card` → 薄荷灰 `sunken`；重点块用 `primaryContainer`（脏衣篓/专注图标块/选中胶囊/输入）；暗色 `#0C1412 → #141F1C → #1B2B26`。

### 4.6 组件外观要点

- **AppBar**：画布底、标题 20/700、图标 22 onSurface；无底线（更干净）；无阴影。
- **AppCard**：圆角 20、纯白、1px 淡边 `#CFE0D6`、柔和两层影（暗色仅边）。
- **按钮**：Filled=primary/onPrimary 圆角 14；Outlined=primary 字 + `outline` 边；Text=primary；Tonal=primaryContainer/onPrimaryContainer（「开始专注」）；高度 44；按压 0.97 / 140ms。
- **胶囊/选择**：全 pill（h 32）；未选 `sunken` + 边；选中 `primaryContainer` + onPrimaryContainer + primary 边；脏衣篓按钮用 **secondaryContainer/暖红**（品牌暖签名）。
- **徽标**：全 pill；neutral=sunken/onVariant；brand=secondaryContainer（暖红）；success/warning/danger/info 用各自容器对。
- **输入/搜索**：`sunken` 薄荷底、1px 边、圆角 14；聚焦 2px primary。
- **列表/分隔**：1px `outlineVariant`；行距略松；勾选框 `square`/`check-square`。
- **SnackBar**：亮色深青绿底（primary）白字；暗色 `primaryContainer` + onPrimaryContainer；危险用 `dangerContainer/onDangerContainer`；圆角 14。
- **BottomSheet**：顶部圆角 28、纯白底、把手 `outlineVariant`。
- **Dialog**：白卡、圆角 20、标题 20/700、1px 边。
- **动效**：沿用 R20 `AppMotion`（按压 120ms、入场 200ms、离开 140ms、弹层 280ms、减弱动效降级）；不新增装饰动画；引导洞 200ms 插值见 W4。

### 4.7 图标风格（Phosphor）

- **重量**：Regular 默认；**Fill** 用于选中/锁定/强调（`lock`、`check-square`、`timer`、`sun`、`play`）；不混 Bold/Duotone；圆角容器 + 单色图标（专注 40×40 圆角 14 浅薄荷底 + `timer` 22）。
- **尺寸**：16 / 20 / 22–24；与 A 相同层级。
- **语义色**：主操作/激活/待办/专注 = primary（青绿）；**穿搭卡头、锁定、脏衣篓、手动 = secondary 暖红**；天气太阳/提醒 = tertiary 琥珀；课程/信息 = info/onVariant；语义状态用四色；图标对比 ≥ 3:1。

### 4.8 适用理由 / 风险

- **适用**：三套中「换新感」最强、最亲和治愈，符合校园清晨的情绪；暖红点缀保留品牌温度；圆润软影对年轻用户友好；亮/暗对比全部达标；实现上只换 token/主题，结构不动。
- **风险**：① 主色从品牌红改为青绿，**品牌识别迁移最大**（品牌红只占 5–8%）；② 青绿/薄荷易被读成「健康/养生/饮品」或「校园清新套路」，有轻微「网红风」风险（尤其配圆角 20+软影）；③ 暖红（品牌）与 danger 红、琥珀 warning 在同一屏时需严格区分用法（暖红只做签名/强调，不表示错误）；④ 浅薄荷底在低亮度/强光下可能显灰，需真机亮/暗确认；⑤ 卡头 18 / 正文 15 与 A 相同的溢出回归风险；⑥ 阴影虽轻但比 A/C 多一层，低端机仍需实测滚动帧率。
- **样张**：[`B-home-light.png`](r23-candidates/B-home-light.png) · [`B-home-dark.png`](r23-candidates/B-home-dark.png) · [`B-components-light.png`](r23-candidates/B-components-light.png) · [`B-components-dark.png`](r23-candidates/B-components-dark.png)

## 5. 候选 C · 墨蓝学院（Ink Navy Academy）

> 一句话：**像一本排版讲究的学院手账：清醒、有秩序。**

### 5.1 设计要点

- **冷白纸面**：画布 `#F5F7FA` 冷灰白 + 纯白卡 `#FFFFFF` + `1px` 冷灰边 `#D6DEE6`；几乎无阴影（最多 0 1 2 5%），卡片像裁切整齐的纸页，干净利落。
- **学院藏蓝主色**：`#1E3A5F` 用于主按钮/链接/选中/激活（白字 11.50:1），对比最强、最稳；正文/表格/导航都偏墨蓝-石墨。
- **品牌红变「红笔/印章」**：`#B8432F` 用于「锁定」、换装、手动/提示等红笔标记（约 3–5% 面积）；黄铜 `#8A5A00` 用于天气/提醒；整体「藏蓝 + 冷灰 + 一点红笔/黄铜」。
- **更方更扁**：卡 10、按钮 8、胶囊 6、底部弹层 20；发丝线分隔、无大圆角、无厚影；AppBar 底部 1px 发丝线；标签式 chip（非全胶囊）。
- **更紧凑清晰**：正文行高 1.5；区段间距 24→20（仅此一处间距收紧）；卡片内边距保持 20/16；信息密度比 A/B 略高但不过密（不照搬 density 7 的 4/8 大间距或 density 8 的 12px 小字）。

### 5.2 Skill 依据（采用与改写）

- **采用 query**：`swiss modernism academic blue student calendar dashboard` + `--density 7` → **Academic Journal / Scholarly Publishing → Swiss Modernism 2.0**（Pattern 由 Newsletter 切到 **App Shell**）；色板 `Academic Journal / Scholarly Publishing`（原始：primary `#1E3A5F`、secondary `#334155`、accent `#B45309`、bg `#F8FAFC`、card `#FFFFFF`、muted `#E9EEF5`、border `#CBD5E1`；notes「Scholarly navy + citation gold」）；字体对 Crimson Pro / Atkinson Hyperlegible（衬线；不引包）；Pattern App Shell（侧栏+数据表；不照搬）。
- **分域补充**：`--domain style` → Swiss Modernism 2.0、Minimalism & Swiss Style、Data-Dense Dashboard（Mobile-Friendly `conditional`，不照搬 12px/36px 行高）、Academia (Scholarly Mobile)（暖木/羊皮纸；**不采用**，避免与 A 撞且方向相反）；Material 3 / Flutter 仅借 token/state layer/安全区。
- **Skill 原始效果/反模式/清单**：Effects「12-col grid, 1rem gap, mathematical ratios, clear hierarchy」（移动端改写为 4/8 节奏 + 8/10/12 圆角）；anti-pattern「Low contrast + Visual clutter + motion-heavy chrome」；checklist：12 列栅格/数学间距/层级清晰/单一强调/无装饰/高对比；constraints 中 `abstract-doi-prominence`/`citation-links`/`issue-browse` 为学术出版语义 → 删除；`wcag-aaa` 降为项目 AA 4.5:1（`muted #475569 on #E9EEF5` 6.5 未达 7，不宣称 AAA）；`search-first` 只保留为课表/待办/衣柜内的轻搜索。
- **人工收敛（为什么）**：
  1. 主色保留 `#1E3A5F`（白字 11.50、on 画布 10.72）；次色 `#334155` 被品牌 `#B8432F` 替代（红笔角色）；accent `#B45309` 保留为黄铜 `#8A5A00`（文字达标 5.93；容器 `#F8ECCB`）。
  2. bg 由 `#F8FAFC` 微调为 `#F5F7FA`（避免纯冷白偏蓝过亮）；border `#D6DEE6`；暗色重调冷墨蓝 `#0B1119 / #121B26 / #1A2735`，主色提亮 `#8DB8E8`、onPrimary `#06233F`；红笔 `#FF9A84`；金 `#F0C36A`。
  3. 圆角 6/8/10/12/20（Swiss 的 0px 太硬，移动端保留小圆角）；阴影几乎去掉（0 1 2 5%）；卡片靠 1px 冷边 + 明度；**无渐变/无玻璃/无新拟态**。
  4. 字体不引 Crimson Pro/Atkinson；用系统 sans 单族 + 字重/字号/字距 + tabular 数字营造「Swiss 学院」；**衬线气质丢失是已知妥协**。
  5. App Shell 的侧栏/数据表 → 手机端仍是现状单列卡片；只借「KPI/状态条、1px 分隔、语义徽章、扫描效率」；`--density 7` 的间距只取「区段 20」这一处收紧，避免触控过密（≥ 8dp 间隙、48dp 热区）。

### 5.3 色板（亮 / 暗，核心；完整 31 token 见附录 A）

| 角色 | 亮色 | 暗色 |
|---|---|---|
| 画布 canvas | `#F5F7FA` | `#0B1119` |
| 卡片 card | `#FFFFFF` | `#121B26` |
| 压凹/输入 sunken | `#E9EEF4` | `#1A2735` |
| 正文 on / 次文 onVariant | `#0F1C2B` / `#4B5A6A` | `#E8EFF6` / `#ADBDCD` |
| 描边 outline / 细线 outlineVariant | `#7E8C9A` / `#D6DEE6` | `#7E90A2` / `#2A3949` |
| 主色 primary / onPrimary | `#1E3A5F` / `#FFFFFF` | `#8DB8E8` / `#06233F` |
| 主色容器 primaryContainer / 字 | `#DCE7F3` / `#0C2238` | `#173B5C` / `#D6E7FA` |
| 强调 secondary（品牌红笔）/ onSecondary | `#B8432F` / `#FFFFFF` | `#FF9A84` / `#3F0E06` |
| 强调容器 / 字 | `#F7E2DC` / `#47150C` | `#5A2016` / `#FFDAD2` |
| 第三色 tertiary（黄铜）/ onTertiary | `#8A5A00` / `#FFFFFF` | `#F0C36A` / `#3D2A00` |
| 第三色容器 / 字 | `#F8ECCB` / `#3D2A00` | `#45330D` / `#FFE7B8` |

| 语义 | 亮：文字 / 容器 / 容器字 | 暗：文字 / 容器 / 容器字 |
|---|---|---|
| success | `#2C6743` / `#E0EEE4` / `#11341E` | `#89D19A` / `#1D3B28` / `#C9F0D4` |
| warning | `#8A5A00` / `#F8ECCB` / `#3D2A00` | `#F0C36A` / `#45330D` / `#FFE7B8` |
| danger | `#B3261E` / `#FBE7E5` / `#410E0B` | `#FF9A90` / `#4A1512` / `#FFDAD6` |
| info | `#1F5FA8` / `#E1EDFA` / `#0A2B4D` | `#9CC7F2` / `#14344F` / `#D5E8FF` |

**品牌关系**：`#D2503C` on 画布 3.95 / on 卡片 4.24 → 不直接作小字；红笔用 `#B8432F`（on 卡片 5.41）；暗色 `#FF9A84`（on 卡片 8.43）。主色 `#1E3A5F`（on 画布 10.72、白字 11.50）；暗色 `#8DB8E8`（on 卡片 8.39、onPrimary `#06233F` 7.69）。

**关键对比度**：正文 on 画布 **16.02** / on 卡片 **17.19**；次文 on 画布 **6.59** / on 卡片 **7.07**；onVariant on sunken **6.06**；主色 on 画布 **10.72**；主按钮文字 **11.50**；主容器字 **12.88**；红笔 on 卡片 **5.41**；描边 on 画布 **3.21** / on 卡片 **3.44**。暗色：正文 16.34 / 14.96；次文 9.87 / 9.04；主色 9.16 / 8.39；主按钮文字 7.69；描边 5.77 / 5.29。

### 5.4 字阶 / 字重

| 层级 | 设计值 | 现状对应 | 用途 / 落地 |
|---|---|---|---|
| Display | 46 / w700 / 1.05 / −0.6 | `displayMedium` 44 | 体感大数字（更紧字距，tabular） |
| Headline | 27 / w700 / 1.22 | 预留 | 帮助中心/引导大标题可选 |
| Title | 18 / w700 / 1.3 | `SectionHeader` 16→18；AppBar 20 不变 | 卡片标题（略小于 A/B 的观感来自更紧行高/字距） |
| Body | 15 / w400 / 1.5 | `bodyMedium` 14→15 | 正文、列表；紧凑但仍 15，不降字号换密度 |
| Secondary | 13 / w400 / 1.4 onVariant | `bodySmall` 13 不变 | 说明/明细/页脚 |
| Label | 13.5 / w600 / 1.35 / +0.2 | `labelLarge` 14→13.5 | 按钮/标签；胶囊 12.5/600；徽标 12/700（+0.3 字距） |
| Caption | 12 / w500 / 1.4 / +0.2 onVariant | `labelSmall` 11→12/500 | 眉题/辅助说明 |

- 字重 400/500/600/700；标签/眉题可 +0.2–0.3 字距；数字 tabular；不斜体；不用全大写中文（避免「公文感」）。

### 5.5 圆角 / 间距 / 阴影 / 背景层级

- **圆角**：`sm 6`、`md 8`（按钮/输入/内嵌面板）、`lg 10`（卡片）、`xl 12`、`sheet 20`、`pill 999`（仅真正的胶囊/徽标；PE chips 用 6 的标签式）。
- **间距**：4/8/12/16/20/24；页边 16、卡距 12、卡内 16/主卡 20；**区段间距 24→20**（唯一收紧）；不采用 density 7 的 4/8/16/24/32/48/64 全量（触控过疏/过密都不合适）。
- **阴影**：亮色仅 `0 1px 2px rgba(15,28,43,.05)`（或直接无影）；暗色无影；卡片 1px `outlineVariant`；elevation 0；无渐变/纹理/模糊。
- **背景层级**：冷白 `canvas` → 纯白 `card` → 冷灰 `sunken`；卡片靠 1px 边 + 明度差分层；暗色 `#0B1119 → #121B26 → #1A2735`。

### 5.6 组件外观要点

- **AppBar**：冷白底、标题 20/700、图标 22 onSurface；**底部 1px `outlineVariant` 发丝线**；无阴影。
- **AppCard**：圆角 10、纯白、1px `#D6DEE6`、几乎无影；卡内面板 `sunken` 圆角 8；卡头下可加 1px 规则线（组件内边距内，不改结构）。
- **按钮**：Filled=primary/onPrimary 圆角 8；Outlined=primary 字 + `outline` 边；Text=primary；Tonal=primaryContainer/onPrimaryContainer；高度 44；按压 0.98 / 100ms（减弱动效照旧）。**「换装」用 secondary 红笔**。
- **胶囊/选择**：标签式圆角 6（h 32）；未选 `sunken` + 边；选中 `primaryContainer` 浅蓝 + onPrimaryContainer + primary 边。
- **徽标**：圆角 4–5 标签；neutral=sunken/onVariant；brand=secondaryContainer（红笔）；success/warning/danger/info 用各自容器对；`中`/优先级用 warning 容器。
- **输入/搜索**：`sunken` 冷灰底、1px 边、圆角 8；聚焦 2px primary；16 输入字。
- **列表/分隔**：1px 发丝线；列表项 14–15/500；勾选框 `square`/`check-square`；表格化明细用 `sunken` 块。
- **SnackBar**：墨蓝底（亮 primary；暗 primaryContainer）+ 白字/容器字；危险 `dangerContainer`；圆角 8。
- **BottomSheet**：顶部圆角 20、纯白底、把手 `outlineVariant`。
- **Dialog**：白卡、圆角 12、标题 20/700、1px 边。
- **动效**：沿用 R20 `AppMotion`（按压 120ms、入场 200ms、离开 140ms、弹层 280ms）；C 的「克制」靠圆角/影/线条与缩减装饰实现，不靠改时长；减弱动效不变。

### 5.7 图标风格（Phosphor）

- **重量**：Regular 默认（细笔触与发丝线、藏蓝相配）；**Fill** 用于选中/锁定/强调/完成态（`lock`、`check-square`、`timer`、`sun`、`play`）；不混 Bold/Duotone。
- **尺寸**：16 / 20 / 22–24；层级同 A/B。
- **语义色**：主操作/激活/卡头 = primary 藏蓝；**锁定、换装、手动、提示 = secondary 红笔**；天气/提醒 = tertiary 黄铜；课程/信息 = info/onVariant；语义状态用四色；图标对比 ≥ 3:1。

### 5.8 适用理由 / 风险

- **适用**：辨识度最强且不靠「网红色」；藏蓝+冷白+红笔很耐看，最贴「工具/学院手账」；亮暗对比最强（主色 10.7–11.5）；阴影最少、最省性能；视觉上「明显换新」但克制，符合项目一贯的克制工具气质。
- **风险**：① 色温偏冷，清晨/冬天可能显得「严肃/冷」；需要靠红笔点缀与暖色插画协调；② 品牌红只占 3–5%，若用户希望品牌红更醒目，可把主按钮改成品牌红（即「C + A 混」）——但会削弱学院蓝的主辨识；③ 藏蓝 + 黄铜 + 品牌红三色要注意面积（金/红只做小面积，避免「校方公文」或「红蓝打架」）；④ 衬线/学术感由系统 sans 近似，可能不如 skill 的 Crimson Pro 有「书卷气」；⑤ 卡头 18 / 正文 15 / 紧行高 + 区段 20，仍需 320×480 / 420×1200 溢出回归；⑥ 细边+无影在低亮度/低端屏上可能分层弱（靠 1px 边 + 明度，真机确认）。
- **样张**：[`C-home-light.png`](r23-candidates/C-home-light.png) · [`C-home-dark.png`](r23-candidates/C-home-dark.png) · [`C-components-light.png`](r23-candidates/C-components-light.png) · [`C-components-dark.png`](r23-candidates/C-components-dark.png)

## 6. 图标（Phosphor）与 W3 依赖决策（W1 预研；已拍板 P1 自嵌）

> 2026-12-23 用户拍板 **P1**；W3 已按 P1 执行（commit `4f4cf52`），执行结果与 W1 预研差异见 `docs/ui/r23-icon-map.md` §0。以下为 W1 决策记录。

- **已拍板**：图标家族 = **Phosphor**（与 skill 图标清单 1:1）。W1 样张中的图标全部用 Phosphor 实际字形渲染（`Phosphor-Regular.ttf` / `Phosphor-Fill.ttf`，包内码点；不是 Material/近似图形）。
- **⚠️ W1 新发现（会改变原批准的依赖）**：本机 **Flutter 3.50.2 的 `IconData` 已是 `final class`**；`phosphor_flutter 2.1.0` 的 `PhosphorIconData extends IconData` **无法编译**（`flutter analyze` 实测：`The class 'IconData' can't be extended outside of its library because it's a final class`）。因此**不能按原名直接 `dependencies: phosphor_flutter`**；不改 Flutter 版本。详见 `E:\dev\_tools\r23_w1\icon-audit.md` §2。
- **W3 可选路径（请选风格时一并拍板）**：
  - **P1（推荐）自嵌 Phosphor Regular + Fill 字体 + 自建 `const IconData` 表**：把 2 个 TTF 放 `assets/fonts/`（family `PhosphorRegular` / `PhosphorFill`），按包内码点生成 `@staticIconProvider` 的 const 表（只含 static const）；**不引第三方包**；字体 MIT（随包保留 `LICENSE`/版权声明）；APK：树摇后字体增量 **< 0.05 MB**（未摇全量约 +0.37 MB）；不用 fork、不受 `phosphor_flutter` 兼容问题影响；需新增字体资产 + 生成表（W3 报清单）。
  - **P2 改引同源 `phosphor_icons: ^3.0.1`**（2026-07，MIT；6 个字体与 2.1.0 **逐字节一致**、1512×6 码点逐项一致；改为直接 `IconData`）：用法与 `phosphor_flutter` 相同（`PhosphorIconsRegular.*` / `PhosphorIconsFill.*`）；**注意**：实测仅引用 Regular/Fill 时，Thin/Light/Bold/Duotone 4 个字体**整包进 APK → +0.8 MB**（13.0→13.8 MB 探针）；如给 4 个未用 weight 各加 1 个 const 引用（guard）可裁到 **< 0.05 MB**；需批准「新依赖名由 `phosphor_flutter` 改为 `phosphor_icons`」。
  - **P3 `phosphoricons_flutter 1.1.1`**：另一独立实现（1530 图标），**不推荐**（引入新包且非 1:1 同一套）。
- **W3 映射预研（不阻塞选风格）**：`lib/` 共 236 处 `Icons.*` / **110 个唯一 Material** / 24 文件；**110 个全部有 Phosphor 建议映射（0 缺失）**，合并后 **89 个唯一 Phosphor 名**（27 个在 skill 精选 `icons.csv` 100 图标内、62 个取自 1512 全集且 name 均存在）；**按语境拆分**跨语义图标（如 `checkroom`：衣柜/衣物→`coat-hanger`、今天穿什么/上身→`t-shirt`；`ac_unit`：雪→`cloud-snow`、保暖层→`snowflake`、外层→`coat-hanger`；`error_outline`：warning→`warning`、danger→`x-circle`、通用错误→`warning-circle`；`inventory_2`：缺件→`tray`、拖回衣柜→`archive`）；完整映射见 [`docs/ui/r23-icon-map.md`](r23-icon-map.md)（W1 预研稿，W3 定稿）与 `icon-audit.md`。
- **W3 测试影响（预估，先报批后动）**：`test/` 中 `Icons.*` **48 处 / 21 名 / 5 文件**；`find.byIcon` / `byType(Icon...)` 等查找约 **26 处**（4–5 文件）；W3 开工前逐条扫描清单报批（或改 `find.byKey`/语义查找）；首页 4 个 `IconButton` + 非 `IconButton` 的 `AppHelpButton` 契约不变。`DESIGN.md`「不引第三方图标包」段落随 W3 方案更新。
- **W1 样张与 W3 的关系**：样张图标按上述映射选型（`sun`、`cloud-sun`、`thermometer`、`wind`、`drop`、`info`、`arrows-clockwise`、`gear`、`list-checks`、`question`、`coat-hanger`、`t-shirt`、`lock`、`basket`、`check-square`、`square`、`list-plus`、`plus`、`timer`、`graduation-cap`、`clock`、`caret-right`）；W2 换肤不换图标（仍 Material），W3 再统一换 Phosphor。

## 7. 推荐排序与理由

> 以下为 W1 当时判断（推荐 C > A > B）；用户最终选定 **B**，实际执行见 §11。

1. **首选 C · 墨蓝学院**：最符合「第一次 UI 大改版」的诉求，同时不牺牲克制/耐看；学院藏蓝 + 冷白 + 红笔 + 黄铜的组合有辨识度、不像常见模板；对比度最强（主色 10.7–11.5、正文 16+）；阴影最少、最省性能；与「学生每日总览 / 课表 / 待办 / 专注」的工具气质最合；红笔保留品牌 `#D2503C` 的「印记」。**代价**：色温偏冷，品牌红面积小（约 3–5%）。
2. **次选 A · 暖纸编辑**：若「品牌陶土红必须继续当主角 / 想零风险过审」→ 选 A。它把现有暖白+砖红升级成「晨报/纸刊」：纸面更暖、卡更平、字阶更编辑；W2 落地最可预期。**代价**：与现状同色系，变化最克制，可能觉得不够「新」。
3. **第三 B · 晨光青绿**：若「最想明显换新、想更亲和治愈」→ 选 B。视觉上最跳、最有清晨感，暖红点缀保留品牌温度；但主色迁移最大，青绿+大圆角+软影的组合也最容易被说「清新/网红」；适合想要「年轻、轻快、治愈」的用户。
- **混合建议**：C 底 + 品牌红主按钮（把 `primary` 换回 `#B8432F`、`secondary` 用藏蓝/红笔调整）→ 更暖、品牌更醒目；或 A 底 + C 的字距/标签式 chip → 更利落的纸刊。混合时只动 1–2 个 token，不混两套圆角/阴影规则。
- 无论选哪套，建议保留：**亮/暗两套独立色板、正文 ≥ 4.5:1、图标 ≥ 3:1、Weak 动效、无渐变/玻璃/新拟态、中文系统字体、不改结构/文案**。

## 8. Skill 依据与留档

- **Skill**：UI UX Pro Max `2.15.0`，MIT（Copyright 2024 Next Level Builder）；源仓库 `https://github.com/nextlevelbuilder/ui-ux-pro-max-skill`，克隆 commit `8b5fb8cac306bca82d2842e99231f3ff561955ef`（2026-12-23）；本地只读参考 `E:\dev\_tools\ui-ux-pro-max-skill`。
- **留档**：`docs/ui/skills/ui-ux-pro-max/`（LICENSE + SKILL.md + scripts/{search,core,design_system,reasoning_contract}.py + data/{styles,colors,products,ui-reasoning,typography,icons,ux-guidelines,app-interface,landing}.csv + data/stacks/flutter.csv + data/phosphor-icons-upstream.json + references/{quick-reference,pro-rules}.md；19 文件 ≈ 1.57 MB；说明见 `SOURCE.md`）；**未**把 `.git/`、预览/tests、Google Fonts 清单、Web 组件或任何 CSS/Tailwind 代码带进仓库。
- **三套采用 query 与命中**（原始 JSON 在 `E:\dev\_tools\r23_w1\raw\`；完整整理 `skill-digest.md`）：
  - A：`warm paper diary journal student planner app` → Diary & Journal App / **Soft UI Evolution** / 色板 Diary & Journal App / 字体 Kalam+Patrick Hand（不用）/ Pattern Scroll-Triggered Storytelling（不用）。风格域：E-Ink / Paper、Editorial Grid / Magazine（只借理念）。
  - B：`fresh campus morning routine student productivity app` → Productivity Tool / **Flat Design** / 色板 Productivity Tool / Plus Jakarta Sans（不用）/ Pattern Product Demo + Features（不用）。风格域：Soft UI Evolution、Nature Distilled（只借气质）。
  - C：`swiss modernism academic blue student calendar dashboard` + `--density 7` → Academic Journal / Scholarly Publishing / **Swiss Modernism 2.0** / App Shell / 色板 Academic Journal / Crimson Pro+Atkinson（不用）。
  - 跑偏查询（A 的 `warm editorial paper ...` 被拉到 Academic Journal、B 的 `fresh green` 拉到 Recipe、C 的 `... calendar` 拉到 Flat 等）均留档在 `raw/`，未伪造结果；`--stack flutter` 在 `--design-system` 下被忽略（stderr 提示已留档），Flutter 准则另查。
- **关键事实（skill 原始 vs 收敛）**：skill 三套暗色都是通用 slate（`#0F172A/#111827`），不能直接用 → 三套各自重调；skill 字体全是 Google Fonts → 不引包，只取字阶理念；skill 的 Web landing Pattern（叙事/演示/订阅）不适用移动工具 → 全部重写为「单屏总览」；图标 `icons.csv` 只有 100 个精选且天气/穿搭/洗衣/待办/专注查询 0 命中 → 用 1512 全集按语义核对（110 映射 0 缺失）；信息密度/反渐变玻璃新拟态/图标不混用不在 UX 规则表里，分别由 `--density`、风格库/项目约束、`pro-rules`/`icons.csv` 承担。
- **UX 准则落点**（`ux-guidelines.csv` 15 条 + 补充）：正文/容器 ≥4.5:1（No.36/76）；不只靠颜色（No.37，图标+文字+徽章）；触控 44/48dp + 8dp 间距（No.22/23，不改现有热区）；减弱动效（No.9/99，守 R20）；加载/空态（No.10/79）；正文 ≥16 为理想但项目现状 14 → 本轮到 15（No.67，妥协需记）；行高 1.5–1.6（No.72）；焦点可见（No.28）；图标按钮可访问名（No.40）；错误靠近问题（No.33）；不可逆确认/可逆撤销（No.35/140）；返回键（No.4）；防跳动（No.19）；不截断关键信息（No.113/115）。Flutter 栈缺 reduced-motion/safe-area 独立条目，由 app-interface/ux/pro-rules 补。
- **原始证据（不在仓库）**：`E:\dev\_tools\r23_w1\` — `current-ui-facts.md`（现状事实）、`skill-digest.md`（75 KB，含 §0 速览/§2 原始依据/§3 改写/§4 图标/§5 UX/§6 留档）、`raw/`（83 条命令 + 全部原始 JSON + 对比度表）、`icon-audit.md`（81 KB，110 映射 + 包体/兼容实测）、`phosphor/`（字体、码点、探针）、`mock/`（样张渲染脚本）。

## 9. 样张清单与口径（`docs/ui/r23-candidates/`）

| 文件 | 内容 |
|---|---|
| `00-overview-first-light.png` / `00-overview-first-dark.png` | 现状 + A/B/C 首屏（390×844）并排对照（2360 px 宽） |
| `00-overview-full-light.png` | A/B/C 首页全页并排（天气 + PE + 穿搭含人物/穿脱/操作 + 反馈 + 待办 + 专注 + 页脚） |
| `current-home-light.png` | 现状亮色实拍：R22 `p17_final_handoff_home.png`（0.4.2+52，1080×2400） |
| `current-home-dark.png` | 现状暗色实拍：R20 CP2 `cp2_dark_home_1.png`（0.4.0+50；AppBar 少 R21 的 `?`、数据不同；仅作暗色观感对照） |
| `{A,B,C}-home-light.png` / `-home-dark.png` | 每套首页全页（390×~1453 逻辑 @2x）：天气卡 + PE + 穿搭卡（人物/统计/穿脱/操作）+ 反馈 + 待办 + 专注 + 页脚 |
| `{A,B,C}-components-light.png` / `-dark.png` | 每套组件板（1120×~H @2x）：31 色板、字阶、按钮/胶囊/徽标/输入/SnackBar、卡片/列表/圆角/阴影/间距/动效、Phosphor 图标（Regular/Fill）、对比度实测 |

- **生成方式**：Pillow 静态合成（`E:\dev\_tools\r23_w1\mock\`，不进仓库）；中文以 **Noto Sans SC** 近似系统字体（正式 App 不引字体包）；图标为 **Phosphor 2.1.0 实际字形**（PUA 码点，Regular/Fill）；人形为简化示意（正式实现不改现有自绘人形/衣色逻辑）；样张内「交高数作业 / 取快递」为演示数据，非正式文案；演示装修饰（眉题/标签）只为展示字阶，W2 不新增文案。
- **未做**：未改 `lib/`、`pubspec.yaml`、`test/`、`DESIGN.md`、`README.md`；未跑 `flutter test` / build / APK（W1 仅静态样张）；未引字体/图标依赖（W3 才加）；未 push/tag/release。

## 10. 用户拍板后（W2–W5 预告；已执行，结果见 §11）

- **W2 换风格**：按选定候选改 `lib/app/design_tokens.dart`（`AppColors` 亮/暗、`AppSemanticColors`、`AppTypography`、`AppRadius`、`AppShadows`；间距/动效不动）+ `lib/app/app_theme.dart`（AppBar/Card/Button/Input/Chip/Dialog/BottomSheet/SnackBar/ListTile/Divider）+ `lib/app/widgets/*` 外观（AppCard/SectionHeader/EmptyState/AppBadge/AppSnackBar/AppBottomSheet/AppHelpButton）；页面结构/文案/Key/业务 0 改动；对比度测试更新并跑全量；亮/暗真机截图。**先报 W2 断言授权清单**（预估涉及 `design_tokens_test`/`app_theme_test`/`app_components_test`/`guide_state_test`/`timetable_r20_shell_test`/`home_r20_layout_test` 等中颜色/圆角/阴影/字号断言；W1 不改任何测试）。
- **W3 换图标**：按 P1 或 P2 落 Phosphor；全 App 图标替换（AppBar/导航/卡片头/状态/空态/按钮/引导/帮助/各页）；统一 Regular/Fill + 16/20/24 + 语义色；不混用；`find.byIcon` 等断言清单先报批、逐条列明；报 APK 包体变化（探针实测：P1 树摇后 <0.05 MB；P2 无 guard +0.8 MB / guard 后 <0.05 MB）。
- **W4 引导动效 + 适配**：按 `motion-decisions` 给 5 步引导加动效（高亮洞矩形插值 ~200ms、卡片淡入+轻微上移、离开更快、进度过渡、减弱动效退化）；5 步内容/顺序/锚点不变；R21 补丁行为（可滚/洞跟随/避让/吞返回）不退化；引导视觉跟新风格。
- **W5 回归 + APK 0.4.3+53 + 草稿**：18 张 OCR 221 行 0 差异；既有 980 断言除授权清单外不改；新增约 15–25 → 约 995–1005 全绿；analyze 干净；README/DESIGN/docs/ui 更新；APK `0.4.3+53` 写「### 产物」；`0.4.3` 草稿相对 0.4.2 增量；真机亮/暗截图；**不 push/tag/release**。
- **用户选定记录**：写入 `协作/30-决策.md` 与本文件状态；W2 开工时把本文件「推荐/选定」改为「已选 X」并保留 3 套记录。
- **红线**：不改业务逻辑/算法/schema（仍 v10）/状态机；不动 OCR/课表/番茄钟/洗衣/锁定逻辑；中文系统字体；不引 Web/CSS/Tailwind；不重写页面结构/文案；不 push/tag/release（发布由用户）。

---

## 11. 落地对照：B 实际实现 vs 样张（W2–W5）

> 结论：**以 B 晨光青绿为底完整落地**（换肤 + 主题包 + Phosphor 图标 + 引导动效）；整体色板、圆角、字阶、软影、组件外观与样张一致。以下列出实际实现与样张的差异 / 取舍，供后续迭代对照；规则以 `DESIGN.md` 为准，图标以 `docs/ui/r23-icon-map.md` 为准，真机截图见 `E:\dev\_tools\r23_w5_device\`。

### 11.1 已按 B 落地

- **色板 / 语义色**：`lib/app/design_tokens.dart` 的 `AppColors` 与 `AppThemeBundles.freshMorningTeal` 采用附录 B 的 B 亮/暗 31 token（primary `#0E6E63` / `#7BD6BF`、暖签名 `#B8432F` / `#FF9A84`、tertiary `#8F5E00` / `#F0C36A`、canvas `#F2F7F3` / `#0C1412`、card `#FFFFFF` / `#141F1C`、sunken `#E5F0E9` / `#1B2B26` 等）；品牌 `#D2503C` 只作 seed / 装饰 / 品牌印记，不直接做小字或按钮底；对比度实算全部达标（正文 on 画布/卡片 15.12 / 16.39、次文 6.28 / 6.81、主按钮文字 6.12、描边 3.11 / 3.37；暗色正文 16.47 / 14.91、主按钮文字 7.58）。
- **圆角 / 阴影**：卡片 20、按钮 / 输入 14、胶囊 / 徽标 999、弹层 28、Dialog 20、FAB 20、文本按钮 8、列表项 14；亮色卡片一组两层软影（`0 6px 20px rgba(16,35,30,.08)` + `0 1px 2px rgba(16,35,30,.04)`），暗色仅描边、无影；elevation 0；无渐变 / 毛玻璃 / 新拟态 / 纹理。
- **字阶**：`displayMedium 46`、卡头 18/700（`SectionHeader` 组件级，`titleMedium` 仍 16）、AppBar 20/700、正文 15/400/1.55、`bodySmall 13`、按钮 `labelLarge 13.5/600`、胶囊 `labelMedium 12.5/600`、辅助 `labelSmall 12/500`、徽标 12/700；中文系统字体，不引字体包。
- **主题包**：`AppThemeBundle / AppThemeSpec / AppThemeTokens`（+ `AppRadii / AppShadowSpec / AppTypeSpec / AppComponentShapes`）；`AppTheme.build(bundle, brightness)` 由包生成 `ThemeData` + extensions；**只注册 B**（无切换 UI / 无 `theme_id` 存储）；`AppCard` / `AppBadge` / `SectionHeader` / `AppSnackBar` 与 16 个 features 文件 32 处圆角读 tokens；`AppColors / AppRadius / AppShadows / AppSemanticColors / AppTypography` 保留为默认包 B 兼容常量；后续多主题 = 增补 bundle（步骤见 `DESIGN.md`「主题包结构」）。
- **组件外观**：`AppCard`（20 + 1px `outlineVariant` + 软影）、`SectionHeader`（18/700）、`AppBadge`（pill + 12/700；`brand` = 暖签名）、`AppSnackBar`（反色深青绿底 + 语义图标）；AppBar 画布底、无底线 / 无阴影；Filled / Outlined / Text 按钮圆角 14 / 14 / 8；输入 14；弹层 28；Dialog 20；FAB 20。
- **图标**：Phosphor P1 自嵌（Regular 216 处 + Fill 20 处；110 个旧图标 → 94 个 Phosphor 名；Regular / Fill 表各 103 个 const）；`lib/` 无 `Icons.*`；不引三方包。详见 `docs/ui/r23-icon-map.md` §0。
- **引导**：5 步蒙层 + 分步卡片保留，视觉走 B tokens（sheet 28、pill 999、主色青绿）；W4 加高亮洞 200ms 插值、卡片 / 进度 `AppReveal`、按钮 `PressScale`、减弱动效；5 步内容 / 文案 / 顺序 / 锚点未动，R21 行为保持。决策见 `docs/ui/r23-guide-motion.md`。
- **边界与验证**：不改业务 / 算法 / schema（v10）/ 状态机 / 页面结构 / 文案 / Key；无新 pub 依赖（`pubspec.lock` 未变，仅新增 `assets/fonts/`）；测试 999 全绿（既有 980 中授权 41 条 + 新增 19 条）；APK `0.4.3+53` 100,689,693 B / SHA256 `05BCB253…A1C8`（相对 0.4.2 +4,344 B；构建 commit `9b3775e`；字体树摇 Regular 26,132 B / Fill 2,780 B，见 `E:\dev\_tools\r23_w5\build_release2.log`）；OCR 18 张 221 行 0 差异（`E:\dev\_tools\r23_w5_compare.txt`；在版本提交 `3e4f3b2` 上运行，收尾 `9b3775e` 仅 4 处颜色改动）；真机终态见 `E:\dev\_tools\r23_w5_device\README.md`；R19 顺延 `0.4.4+54`，Unipage 改名未做。

### 11.2 与样张的差异 / 取舍

- **人形与插画**：正式沿用现有 `OutfitMannequin` 与试衣间 `FittingMannequin` 的自绘实现与配色，没有按样张重画（样张里是简化示意）；人体 / 试衣间层色与衣物颜色属于识别信息，未随 B 主题改；课表 7 色板亦未动。
- **字体**：样张中文用 Noto Sans SC 近似系统字体；实装用系统 sans（中文不引字体包），仅图标使用自嵌 Phosphor 字体；因此个别字重 / 字宽与样张可能有 ±1 细节差异。
- **暖签名落点（已对齐 §4.7；W5 收尾 `9b3775e`）**：`secondary` 用于锁定按钮（未锁 `secondary`、锁定态 `secondaryContainer` + `onSecondaryContainer`）、脏衣篓入口（默认 `secondaryContainer`、拖入高亮 `secondary` 实底）、穿搭卡头 `t-shirt` 图标、人形「已锁定」锁标、`AppBadgeTone.brand`（手动/晾晒/锁定/试衣间锁定徽标）、试衣间暖色强调与人形头/配件层色；`tertiary` 琥珀用于天气现象图标（`WeatherNowRow`）/提醒。**换装按钮、主操作、待办、专注仍 `primary` 青绿**（与 B 样张一致；B 样张里换装/「换一套」本来就是青绿）。
- **样张演示性内容未引入**：眉题 / 装饰标签与演示数据（「交高数作业 / 取快递」）不进入正式文案；AppBar 标题保持 20；不新增页面结构 / 文案。
- **引导卡**：样张未覆盖引导卡；实装由 B tokens 组合（sheet 28、pill 999、主色青绿），并按 R21 矮屏回归把卡内上下内边距调到 12、组距 8、正文行高 1.45（生产侧适配值）。
- **交互与状态**：样张只展示静态外观；锁定 / 拖拽 / 换装 / 引导 / 暗色切换等交互与状态按现网实现保留；引导动效是 R23 新增，样张无对应画面。
- **差异范围**：色值 / 圆角 / 字阶 / 阴影 / 图标映射以附录 B、`DESIGN.md` 与 `docs/ui/r23-icon-map.md` 为准；样式细节（字体渲染、1px 描边、图标光学大小、个别间距）可能仍有 ±1 观感差异，以真机截图为准，不以样张像素为契约。
- **未覆盖 / 边界**：OCR 回归 18 张 221 行 0 差异、真机终态（含数据恢复/校验）已完成，见 `交接/R23-交付.md` 与 `E:\dev\_tools\r23_w5_device\`；Unipage 改名未做；R19 顺延 `0.4.4+54`；真机仅 Android 10（PPA-AL20），iOS / 性能未测。

---

## 附录 A · 完整 token 表（W2 落地用；亮 / 暗）

> 对比度实算：WCAG 2.x sRGB 相对亮度；脚本 `E:\dev\_tools\r23_w1\mock\designs.py`；全部 31 token 的逐对校验：`E:\dev\_tools\r23_w1\raw\contrast1.txt`（由本文件同源值生成；B/C 最终值见下表与 `contrast_check`）。所有正文/次文/容器文字 ≥ 4.5:1，控件描边 ≥ 3:1。

### A 暖纸编辑

| token | 亮色 | 暗色 |
|---|---|---|
| `canvas` | `#F4EFE4` | `#16130F` |
| `card` | `#FFFDF8` | `#201C17` |
| `sunken` | `#EBE4D5` | `#2A251E` |
| `on` | `#1D1A16` | `#F3EDE2` |
| `onVariant` | `#5A5347` | `#C4BBAE` |
| `outline` | `#8B8272` | `#91887B` |
| `outlineVariant` | `#DCD3C2` | `#3B342C` |
| `primary` | `#B8432F` | `#FF9A84` |
| `onPrimary` | `#FFFFFF` | `#3F0E06` |
| `primaryContainer` | `#F7E1DA` | `#5A2016` |
| `onPrimaryContainer` | `#45150C` | `#FFDAD2` |
| `secondary` | `#33566B` | `#A9C4D2` |
| `onSecondary` | `#FFFFFF` | `#102B38` |
| `secondaryContainer` | `#DDE8EE` | `#213B48` |
| `onSecondaryContainer` | `#0E2A37` | `#D5E7F0` |
| `tertiary` | `#8A5A00` | `#EBC572` |
| `onTertiary` | `#FFFFFF` | `#3D2A00` |
| `tertiaryContainer` | `#F6E8C8` | `#45330D` |
| `onTertiaryContainer` | `#3A2800` | `#FFE7B8` |
| `success` | `#2F6B3F` | `#86C892` |
| `successContainer` | `#E2EEDD` | `#213B28` |
| `onSuccessContainer` | `#16351E` | `#C9EFD2` |
| `warning` | `#8A5A00` | `#EBC572` |
| `warningContainer` | `#F8ECCB` | `#45330D` |
| `onWarningContainer` | `#3D2A00` | `#FFE7B8` |
| `danger` | `#B3261E` | `#FF9A90` |
| `dangerContainer` | `#FBE7E5` | `#4A1512` |
| `onDangerContainer` | `#410E0B` | `#FFDAD6` |
| `info` | `#2F5B7A` | `#9DC5E2` |
| `infoContainer` | `#E2ECF4` | `#16344A` |
| `onInfoContainer` | `#0F2A3B` | `#D4E5FF` |

### B 晨光青绿

| token | 亮色 | 暗色 |
|---|---|---|
| `canvas` | `#F2F7F3` | `#0C1412` |
| `card` | `#FFFFFF` | `#141F1C` |
| `sunken` | `#E5F0E9` | `#1B2B26` |
| `on` | `#10231E` | `#E9F3EE` |
| `onVariant` | `#486056` | `#B1C6BB` |
| `outline` | `#7B9186` | `#7D9489` |
| `outlineVariant` | `#CFE0D6` | `#2A3C35` |
| `primary` | `#0E6E63` | `#7BD6BF` |
| `onPrimary` | `#FFFFFF` | `#04382F` |
| `primaryContainer` | `#D2EFE7` | `#145046` |
| `onPrimaryContainer` | `#073B34` | `#C7F4E8` |
| `secondary` | `#B8432F` | `#FF9A84` |
| `onSecondary` | `#FFFFFF` | `#3F0E06` |
| `secondaryContainer` | `#FBE3DC` | `#5A2016` |
| `onSecondaryContainer` | `#47150C` | `#FFDAD2` |
| `tertiary` | `#8F5E00` | `#F0C36A` |
| `onTertiary` | `#FFFFFF` | `#3D2A00` |
| `tertiaryContainer` | `#FBF0CE` | `#45330D` |
| `onTertiaryContainer` | `#3F2C00` | `#FFE7B8` |
| `success` | `#2E6F45` | `#8BD59B` |
| `successContainer` | `#DFF0E3` | `#1E3B28` |
| `onSuccessContainer` | `#12351D` | `#CBEFD4` |
| `warning` | `#8A5A00` | `#F0C36A` |
| `warningContainer` | `#F8ECCB` | `#45330D` |
| `onWarningContainer` | `#3D2A00` | `#FFE7B8` |
| `danger` | `#B3261E` | `#FF9A90` |
| `dangerContainer` | `#FBE7E5` | `#4A1512` |
| `onDangerContainer` | `#410E0B` | `#FFDAD6` |
| `info` | `#25618C` | `#9CC9F0` |
| `infoContainer` | `#E0EDF8` | `#14354E` |
| `onInfoContainer` | `#0B2940` | `#D5E8FF` |

### C 墨蓝学院

| token | 亮色 | 暗色 |
|---|---|---|
| `canvas` | `#F5F7FA` | `#0B1119` |
| `card` | `#FFFFFF` | `#121B26` |
| `sunken` | `#E9EEF4` | `#1A2735` |
| `on` | `#0F1C2B` | `#E8EFF6` |
| `onVariant` | `#4B5A6A` | `#ADBDCD` |
| `outline` | `#7E8C9A` | `#7E90A2` |
| `outlineVariant` | `#D6DEE6` | `#2A3949` |
| `primary` | `#1E3A5F` | `#8DB8E8` |
| `onPrimary` | `#FFFFFF` | `#06233F` |
| `primaryContainer` | `#DCE7F3` | `#173B5C` |
| `onPrimaryContainer` | `#0C2238` | `#D6E7FA` |
| `secondary` | `#B8432F` | `#FF9A84` |
| `onSecondary` | `#FFFFFF` | `#3F0E06` |
| `secondaryContainer` | `#F7E2DC` | `#5A2016` |
| `onSecondaryContainer` | `#47150C` | `#FFDAD2` |
| `tertiary` | `#8A5A00` | `#F0C36A` |
| `onTertiary` | `#FFFFFF` | `#3D2A00` |
| `tertiaryContainer` | `#F8ECCB` | `#45330D` |
| `onTertiaryContainer` | `#3D2A00` | `#FFE7B8` |
| `success` | `#2C6743` | `#89D19A` |
| `successContainer` | `#E0EEE4` | `#1D3B28` |
| `onSuccessContainer` | `#11341E` | `#C9F0D4` |
| `warning` | `#8A5A00` | `#F0C36A` |
| `warningContainer` | `#F8ECCB` | `#45330D` |
| `onWarningContainer` | `#3D2A00` | `#FFE7B8` |
| `danger` | `#B3261E` | `#FF9A90` |
| `dangerContainer` | `#FBE7E5` | `#4A1512` |
| `onDangerContainer` | `#410E0B` | `#FFDAD6` |
| `info` | `#1F5FA8` | `#9CC7F2` |
| `infoContainer` | `#E1EDFA` | `#14344F` |
| `onInfoContainer` | `#0A2B4D` | `#D5E8FF` |

> 注：`AppShadows` 每套亮色仅 1 组（A/B 两层、C 一层极轻）；暗色 0 组；`AppMotion` 不改。`pill 999` 仅用于胶囊/圆形；A/B/C 的 `sm/md/lg/xl/sheet` 见 §3.5/§4.5/§5.5。
