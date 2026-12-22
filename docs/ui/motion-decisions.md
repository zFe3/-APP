# R20 动效决策表（emil skills → Flutter）

> 来源：`emilkowalski/skills`（MIT；2026-12-22 通过 codeload tarball 抓取，`skills.tar.gz` SHA256 `389ED965…09B9F`）。只取原则，不照搬 CSS/RN 代码、不引任何 Web/RN 依赖。精选 5 个 skill 原文放在 `docs/ui/skills/`（`emil-design-eng` / `gestures` / `review-animations` / `find-animation-opportunities` / `learn-taste` + 根 `LICENSE`）。
> 本轮定位：**克制工具型大厂风**，每天打开多次的个人工具。日常操作宁可不加动效；只在「状态变了但不解释会突兀」「按压没有反馈」「弹层凭空出现」这三类时刻给最短、最快的动效。
> 落地令牌：`lib/app/design_tokens.dart` 的 `AppMotion`；组装件：`lib/app/widgets/app_motion.dart`（`PressScale` / `AppReveal` / `AppStateChange` / `AppStagger`）。

## 1. 从 5 个 skill 采纳的原则

| 来源 | 采纳 | 落到本 App |
| --- | --- | --- |
| emil-design-eng | 频率分档：100+/天不做动画、数十/天只做极轻、偶发标准、罕见可多给一点 | 见 §2；待办勾选/设置开关/周次切换/滚动一律不动 |
| emil-design-eng | 每条动效必须答「为什么」：反馈 / 空间一致 / 状态指示 / 防止跳变，否则删 | 见 §3 的「目的」列；「好看」不作为理由 |
| emil-design-eng | 三条自定义曲线；不用 ease-in；UI <300ms；弹层/抽屉例外 ≤500ms | `AppMotion.easeOut/easeInOut/easeDrawer`；`press 120ms / fast 160 / base 200 / slow 240 / sheet 280 / exit 140` |
| emil-design-eng | 按压 `scale(0.97)` 100–160ms；禁止 `scale(0)`，起 `0.95`+opacity 0 | `PressScale` 0.97/120ms；`AppStateChange` 起 0.96 + 透明度 |
| emil-design-eng | 离开快于进入；弹层从触发点 origin；stagger 30–80ms | `exit 140 < fast 160 < base 200 < slow 240`；底部弹层从底部 origin 滑入；`AppStagger 40ms`（仅分组入场用，不阻塞交互） |
| emil-design-eng | 减弱动效 ≠ 零：保留透明度/颜色，去掉位移/缩放 | `MediaQuery.disableAnimations` → `AppMotion.motion()=0`、`movement()=0`，`fade()` 保留 120ms 淡入 |
| emil-design-eng | 只动 transform/opacity；不用布局属性做动画 | 只做 `AnimatedScale` / `Transform` / `Opacity` / 颜色（`AnimatedContainer` 用于边框/底色） |
| gestures | 拖拽跟手 1:1、无缓动；松手才交给物理；反弹只属于拖拽 | 保留现有 `Draggable`/`LongPressDraggable` 1:1 跟手实现，只补「落点高亮」与松手反馈；不给拖动本身加缓动 |
| gestures | 弹层/底部面板从触发方向进入、离开同轴；可打断（不用 keyframe） | `showAppBottomSheet` 的 `AnimationStyle`（进 280ms `easeDrawer` / 出 140ms `easeOut`）；状态徽标用 `TweenAnimationBuilder`/`AnimatedScale`（可打断，不用 `AnimationController` keyframe） |
| review-animations | 收尾十项标准 + Before/After/Why 表；默认挑刺、批准要挣 | `docs/ui/emil-review.md`（CP2 收尾） |
| find-animation-opportunities | 四问 Gate + **拒绝清单** + 最多 5–7 条建议 | 见 §2/§4；本 App 只采纳 6 处，其余明确不动 |
| learn-taste | 把用户纠正/确认沉淀成带 why 的规则（`DESIGN.md`），能机器查的做成测试/约束 | `DESIGN.md` + `design_tokens_test.dart`（对比度/时长/曲线硬断言） |
| learn-taste | 规则只来自用户明确表达的偏好，不把 agent 个人口味写成铁律 | `DESIGN.md` 每条标来源；本轮无新用户纠正，规则来自 R20 计划/默认拍板与本次实测，待用户 CP1/CP2 反馈后增补 |

### 不适用（Web/RN 专属，明确不搬）

- `@starting-style`、`clip-path`（hold-to-delete 的 2s 线性填充本轮不做）、`transform-origin: var(--transform-origin)`/CSS 变量、`@media (hover:hover)`、`prefers-reduced-motion` 媒体查询、`transition: all` 类 CSS 写法。
- Motion/Framer、WAAPI、React 渲染周期/`pointermove` 重渲染、`data-base-ui-swipe-ignore`/`touch-action`、`dragElastic` 等库参数。
- Sonner 的 400ms `ease`（toast 专属；本 App SnackBar 沿用 `ScaffoldMessenger` 默认进出动画 + 3s 停留（错误 4s），只统一外观/图标/圆角。
- 滑动删除、下拉抽屉、hold-to-delete、横向拖拽、长按菜单等手势本轮不加新交互；只给现有拖拽加落点高亮。
- 跳过的 skill：`ask-sonner`、`mobile-native`、`fix-layout-shift`、`animate-expo`、`pick-ui-library`、`apple-design`（Android M3，不引 Web/RN 库）。

### 触觉（HapticFeedback，每语义一次、同帧）

| 语义 | 触觉 | 落点 |
| --- | --- | --- |
| 锁定 / 解锁成功 | `HapticFeedback.lightImpact`（1 次） | `today_outfit_section.dart` 锁定按钮回调 |
| 拖拽替换成功（换上/换下/丢进脏衣篓） | `HapticFeedback.mediumImpact`（1 次） | 模型落点 `onAccept`、脏衣篓 `onAccept` |
| 反馈 chip（有点冷/正好/有点热） | `HapticFeedback.selectionClick`（1 次） | `_OutfitFeedbackBar._submit` |
| 其余：滚动、勾选待办、设置开关、弹层开合、按钮普通点击 | **无触觉** | — |

## 2. 频率分档（本 App 实际盘点）

| 档位 | 操作 |
| --- | --- |
| **100+/天**（一律不动画） | 滚动；待办勾选/新增/删除（列表项即时反映）；设置开关/输入/保存；课表周次切换与课表格点按；AppBar 图标；返回；日期/时间选择器；专注计时数字跳动；天气数据刷新；拖拽跟手过程本身 |
| **数十/天**（只做极轻或不做） | 换一套（不做整套内容动画，见 §3）；反馈 chip（仅按压+结果淡入）；长按模型部件（只动弹层）；拖拽落点高亮；点开待办/专注/衣柜（页面转场用系统默认） |
| **偶发**（标准） | 锁定/解锁状态；换装面板；待办编辑/衣柜添加/课表选择弹层；SnackBar；保存成功提示；手动方案提示/「已记下」→ 淡入 |
| **罕见/首次**（可多一点） | 引导页、空态、专注完成——**本轮不加新动效**（R21 引导再做；空态先统一静态样式） |

## 3. 决策表（CP1 落地项标 ✅；CP2 收尾项标 ⏳）

| # | 元素 | 频率档 | 动不动 | 目的 | 曲线 · 时长 | Flutter 落点 | 真机手感验证项 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 ✅ | 可点卡片（首页专注卡、待办卡内可点区域、列表可点卡） | 数十/天 | 动（极轻） | 反馈 | `easeOut` · 120ms · scale `0.985` | `AppCard(onTap:)` 内建 `AnimatedScale`（`AppMotion.press`/`cardPressScale`） | 按下即缩、松手即回；长按拖动时不抖；和 Material 水波纹不打架 |
| 2 ✅ | 主/次/文本按钮按压（保存、开始专注、添加待办、锁定、换一套、重试等） | 数十/天 | 动（轻） | 反馈 | `easeOut` · 120ms · scale `0.97` | `PressScale` 包 CTA（保留原 `FilledButton`/`OutlinedButton`/`TextButton` 类型、Key 与文案）；水波纹保留 | 轻点不迟滞；快速连点不卡；按钮中心不偏移；`tester.widget<TextButton>` 等既有断言仍成立 |
| 3 ✅ | 底部弹层（换装面板、待办编辑、衣柜添加/预设、课表课程/周次选择） | 偶发 | 动（弹层） | 空间一致 | 进 `easeDrawer` · 280ms；出 `easeOut` · 140ms；从底部 origin 滑入 | `showAppBottomSheet`（`sheetAnimationStyle`）+ `AppBottomSheet`（圆角 28 + 拖拽条 + 标题）；仍走 `showModalBottomSheet` 语义 | 面板从底边滑出不居中缩放；连续开关不积压；关闭快于打开；拖拽条跟手 |
| 4 ✅ | 状态徽标/锁定按钮文字：`刚刚好/偏冷/偏热`、`锁定/已锁定`、待洗计数 | 偶发 | 动（状态指示，极短） | 状态指示 | `easeOut` · 200ms · 起 `scale 0.96` + opacity 0→1（减弱动效：仅 120ms 淡入） | `AppStateChange(stateKey: …)`（`TweenAnimationBuilder` 以 stateKey 重置，避免 AnimatedSwitcher 同 Key 双实例） | 文案/Key 仍在；切换不跳字；连续点反馈不闪烁；减弱动效时只淡入 |
| 5 ✅ | 内联提示/结果条：`outfit-notice`、锁定/手动/待洗提示、天气提示、反馈「已记下」 | 偶发 | 动（淡入 + 4px 上移） | 防止跳变 | `easeOut` · 200ms（减弱：仅 120ms 淡入，无位移） | `AppReveal`（挂载时 opacity 0→1 + `translateY 4→0`，不改变布局尺寸）；不包列表项、不包 100+/天元素 | 提示出现不顶跳整页；连续提示不叠影；减弱动效无位移 |
| 6 ✅ | 拖拽落点高亮（模型部位 / 脏衣篓） | 数十/天 | 动（颜色 + 极轻缩放） | 反馈 + 状态指示 | `easeOut` · 120ms：边框/底色过渡，目标 scale `1.02`；减弱动效仅颜色 | 现有 `mannequin-drop-highlight` / `mannequin-target-*` 外层 `AnimatedContainer`/`AnimatedScale`；`LaundryBasketButton` 高亮同法 | 高亮跟手不闪；拖到别处立刻消失；拖拽中不掉帧；原 Key 不变 |
| 7 ✅ | SnackBar | 偶发 | 动（沿用系统悬浮进出；统一外观与停留） | 空间一致 + 防止跳变 | 进出由 `ScaffoldMessenger` 默认管理（Material：约 250ms）；停留 3s（错误 4s）；悬浮圆角 12 + 语义图标 | `AppSnackBar.show(context, message, tone: …)`；替换各页 `SnackBar(...)`；`SnackBarTheme` 兜底 | 不挡底部保存栏；连发不排队卡顿；长文案换行不溢出；错误/成功一眼可分 |
| 8 ✅ | 换装拖拽本身（长按部件/拖候选/拖进脏衣篓） | 数十/天 | **不动**（保持 1:1 跟手） | 直接操作 | 无缓动；松手由现有落点逻辑收尾 | 保留 `Draggable`/`LongPressDraggable`；只加落点高亮与一次触觉 | 跟随手指无延迟；落点判定不漂移；松手即生效 |
| 9 | 换一套（整套模型 + 清单切换） | 数十/天 | **不动整套内容**；仅徽标/计数走 #4 | 克制：主体内容切换动画会拖慢对比 | — | — | 点「换一套」立即看到下一套；无中间态 |
| 10 | 页面切换（首页↔二级页/弹层路由） | 数十/天 | **不动自定义转场** | 系统已给 Material 3 转场，不重复造轮子 | Android 默认 `PredictiveBackPageTransitionsBuilder`（FadeForwards） | 不设 `pageTransitionsTheme` | 进出页不拖沓；返回手势与预测性返回正常 |
| 11 | 待办勾选/列表增删、设置开关、周次切换、日历/时间选择 | 100+/天 | **不动** | 高频操作要即时 | — | — | 勾选即时生效；无延迟感 |
| 12 | 专注计时数字、天气刷新/加载、下拉刷新 | 功能数据/高频 | **不动**（保留系统 `RefreshIndicator`/转圈） | 数据要可读、要快 | — | — | 计时数字稳定不抖；刷新转圈不遮内容 |
| 13 ❌ | 分组入场（首页首屏卡片 stagger） | 每次启 | **不启用**（CP2 复核：宁可少，不为「有动效」而加；`AppStagger` 组件保留在 `app_motion.dart`，未来若用户点名可启） | 防止一次全弹 | 若启用：`easeOut` 200ms + 40ms 步进、不阻塞交互；减弱动效直接显示 | 未使用 | 不适用（未启用）；若未来启用再验「启动不显慢」 |
| 14 ❌ | 专注完成/空态的主题化入场 | 罕见 | **本轮不做** | 仅此处可用一点「delight」 | — | — | — |

## 4. 不该动清单（明确拒绝；review 时按此自查）

1. **待办列表**：勾选、添加、删除、编辑保存、快速添加展开/收起——全部即时，不加动画（100+/天；也是测试最密集区）。
2. **设置页**：开关、输入、保存、定位/搜索状态——即时；只在保存成功给一次 SnackBar。
3. **课表**：周次切换、格点、导入/保存/编辑——即时；课表网格不做动画（信息密集、要读）。
4. **专注计时/统计**：数字、暂停/继续/结束、预设切换——即时；只给按钮按压反馈。
5. **滚动、下拉刷新、AppBar、返回**：都用系统默认。
6. **拖拽跟手**：不给拖动加缓动/弹簧/延迟（手势技能：track 阶段 1:1）。
7. **数据读取**：天气数字、穿搭温度、待洗倒计时——不做数字滚动/计数动画（信息要能立刻读）。
8. **换一套**：不做整套内容 Fade/Slide（只换内容，不加中间态）。
9. **所有 hover 类效果**：移动端无 hover，不做。
10. **弹层居中缩放**：底部弹层永远从底部 origin；不用 `scale(0)`；不做「居中弹出」。
11. **减弱动效时**：禁止位移/缩放；保留透明度/颜色过渡（不把动效全部归零）。
12. **新依赖 / 新业务状态**：不引动画库（不引 `flutter_animate` 等），不加 schema。

## 5. Flutter 映射速查（照此写，不写 CSS/RN）

| emil 规则 | Flutter 写法 |
| --- | --- |
| `cubic-bezier(0.23,1,0.32,1)` | `Cubic(0.23, 1, 0.32, 1)` → `AppMotion.easeOut` |
| `cubic-bezier(0.77,0,0.175,1)` | `Cubic(0.77, 0, 0.175, 1)` → `AppMotion.easeInOut` |
| `cubic-bezier(0.32,0.72,0,1)` | `Cubic(0.32, 0.72, 0, 1)` → `AppMotion.easeDrawer` |
| 按压 `scale(0.97)` 100–150ms | `AnimatedScale`/`TweenAnimationBuilder` + `AppMotion.press`/`pressScale`（`PressScale`） |
| 禁止 `scale(0)` | 入场起 `0.96` + `opacity 0`（`AppMotion.enterScale`） |
| 弹层从触发点 origin | 底部弹层从底边滑入；`showModalBottomSheet` + `AppBottomSheet`；不做居中缩放 |
| 离开快于进入 | `exit 140ms` < `fast 160ms` < `base 200ms` < `slow 240ms`；弹层 280/140 |
| stagger 30–80ms | `AppMotion.stagger = 40ms`（若做，仅分组入场且不阻塞交互） |
| 减弱动效 | `MediaQuery.disableAnimationsOf(context)` → `AppMotion.reduced/motion/fade/movement` |
| 触觉 | `HapticFeedback.lightImpact/mediumImpact/selectionClick`（`package:flutter/services.dart`），每语义一次、与视觉同帧 |
| 100+/天 | 不加任何 `Animated*`/`TweenAnimationBuilder`（见 §4） |

## 6. 真机手感验证清单（CP1 必过；CP2 复验）

- [ ] 首页：点「锁定」→ 锁图标/文字/提示在同帧换态 + 一次轻震；再点解锁同样；无跳字。
- [ ] 首页：点「换一套」→ 无延迟直接换；徽标若变只做 200ms 淡入缩放，不拖慢内容。
- [ ] 首页：卡片/按钮按压 0.97/0.985 → 松手回弹干净；快速连点 5 次不卡、不位移累积。
- [ ] 首页：长按模型部件 → 换装面板从底边滑出（280ms）；下拉/返回关闭（140ms）；连续开关 3 次不积压。
- [ ] 首页：拖候选到部位/脏衣篓 → 目标高亮 120ms 跟手；落点成功一次中震；拖到别处高亮立即消失。
- [ ] 首页：反馈 chip → 一次选择感震动；「已记下」淡入不顶跳。
- [ ] 待办：勾选/新增/删除/编辑弹层保存——列表即时，无动画拖拽感；编辑弹层进出与换装面板一致。
- [ ] 设置：开关/保存/搜索/定位——无多余动效；保存 SnackBar 统一、不挡底部保存栏。
- [ ] 衣柜/洗衣/课表/专注：按压反馈一致；空态/列表无动画干扰；专注计时数字不抖。
- [ ] 系统「移除动画」（减弱动效）开：press/弹层位移归零，只保留淡入；不出现闪黑/闪白。
- [ ] release 包（非 debug）真机：连续操作 10 分钟无掉帧、无 jank（eyes + `dumpsys gfxinfo` 抽查）。
- [ ] 亮/暗两套都看：动效期间颜色不闪（尤其卡片白/暗底切换）。

## 7. 验证记录（CP1 → CP2）

- CP1（2026-12-22）：落 #1–#7 七项；真机亮/暗截图与手感记录见 `交接/R20-CP1-报告.md`。
- CP2（2026-12-22）：落 #1–#7 定稿 + 小修（锁标记 3→2、换装面板说明 3 行→1 行）；#13 评估后**不启用**、#14 不做；`emil-review.md`（Before/After/Why + Approve）与 `DESIGN.md` 定稿；减弱动效由 `design_tokens_test.dart` / `app_motion_test.dart`（widget 测试）覆盖，未在 Android 10 无障碍开关上实测；真机亮/暗截图见 `E:\dev\_tools\r20_shots\cp2\`；全量测试与 OCR 221 行回归结果见 `交接/R20-交付.md` / `20-交付.md ## R20 交付`。
