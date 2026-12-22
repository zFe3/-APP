# R20 动效自查（review-animations 格式）

> 评审对象：`exp/r20-ui` 相对 `b4d935f` 的全部动效/交互改动（W1–W5；重点 `lib/app/widgets/app_motion.dart`、`app_card.dart`、`app_bottom_sheet.dart`、`app_snack_bar.dart`、`features/home/**`、`features/laundry/laundry_basket_button.dart`）。
> 依据：`docs/ui/skills/review-animations/SKILL.md` + `STANDARDS.md`（emil 十项标准、频率表、三条曲线、时长预算、物理性、可打断、减弱动效）。**只评审动效/手感**，不改业务。
> 方法：① 代码逐处对照 STANDARDS；② `test/app_motion_test.dart`（10 条）+ `test/app_components_test.dart`（底/弹层/减弱动效）+ `test/design_tokens_test.dart`（曲线/时长/减弱）；③ 真机 PPA-AL20（release 包）亮/暗与锁定/面板/拖拽路径手感走查（`E:\dev\_tools\r20_shots\cp2\`、`cp1\`）；④ `review-animations` 的「默认挑刺、批准要挣」：下表只列评审中发现并已修/已杀的问题，以及最终保留的判断。

## Part 1 — Findings（Before → After → Why）

| Before（R20 过程中 / R18 旧行为） | After（R20 最终） | Why |
| --- | --- | --- |
| 旧版所有卡片/按钮无按压反馈，只有 Material 水波纹 | `PressScale`：`scale(0.97)`、`120ms`、`Cubic(0.23,1,0.32,1)`（`app_motion.dart:12-47`）；整卡 `AppCard(onTap)` 用 `0.985`（`app_card.dart:78-82`）。水波纹保留 | 按压是「界面听到了」的最短反馈；0.97/0.985 足够可感又不晃；120ms 落在 100–160ms 预算 |
| 想给「换一套」整套模型+清单做 Fade/Slide（曾列入候选） | **删掉**：换一套立即换内容；只保留适配徽标/锁定文字的 200ms 状态过渡（`outfit_card.dart:208,675`）。`AppStagger` 组件保留但**首页未使用**（不为了「有动效」而加） | 换一套是数十/天、用户用来对比两套的操作用户正盯着内容；动画会拖慢对比。emil：高频/比较型内容「删除」优先（Remedial 1） |
| 状态文字/徽标想用 `AnimatedSwitcher` 做交叉淡入 | 改用 `AppStateChange`：`TweenAnimationBuilder` 以 `stateKey` 重置，`scale 0.96→1` + `opacity 0→1`、200ms `easeOut`（`app_motion.dart:97-129`）；子树里带 Key 的 Text（`outfit-lock-status`、`outfit-lock-status` 等）始终唯一实例 | 避免过渡期同 Key 双实例（`tester.widget<Text>` 会 Too many，也是真实语义重复）；起 0.96 而非 `scale(0)`；可打断（非 keyframe） |
| 锁定/解锁、换一套后提示条与结果条「凭空出现」，撑高卡片 | `AppReveal`：挂载时 `opacity 0→1` + `translateY 4→0`、200ms `easeOut`（`app_motion.dart:58-86`）；只包内联提示（`outfit-locked-hint`/`outfit-manual-hint`/`outfit-notice`/warning/gaps/天气提示/已记下），**不包列表项、不改变布局尺寸**、不用 `AnimatedSize` | 防止跳变；不触发布局重排（只 transform/opacity，GPU 友好）；离开时立即移除（快于进入） |
| 底部弹层用默认 M3 进出（约 250ms，且与其它弹层无统一节奏） | `showAppBottomSheet`：进 `280ms` `Cubic(0.32,0.72,0,1)`，出 `140ms` `Cubic(0.23,1,0.32,1)`（`app_bottom_sheet.dart:22-32`）；主题统一顶圆角 28 + 拖拽条；从底边 origin 滑入，不做居中缩放 | 弹层是偶发、标准动画档；iOS sheet 曲线陡起稳落；**离开快于进入**；底部弹层 origin 天然在底边（不套弹窗的居中 scale） |
| 拖拽落点想加 `AnimatedScale` 让目标「弹一下」 | **只做颜色/描边 120ms**：`_PartHitTarget` 的 `DecoratedBox→AnimatedContainer`（`outfit_mannequin.dart:950`）；脏衣篓 `AnimatedContainer`（`laundry_basket_button.dart:40`）；**不加缩放、不改边框宽度/几何** | 手势技能：拖拽 track 阶段 1:1；测试/真机在拖拽前采样目标中心，高亮若改几何会偏；颜色已足够表达「可放」 |
| 待洗角标/数字变化考虑过 `AnimatedSwitcher` 或计数跳动 | 角标 `AppStateChange` 轻缩放 + 淡入（`laundry_basket_button.dart:83`）；`laundry-basket-count` 结构与文本保持 | 状态指示、不打断操作；数字本身不做滚动动画（信息要立刻读） |
| 适配徽标放在卡头 trailing，长文案（如「上身偏薄，建议加一件」）会挤标题「今天穿什么」 | 徽标移到天气行，与天气同行 `Wrap`（`outfit_card.dart:200-222`）：放得下同排、放不下自动换行；卡头只留标题 + 锁定按钮 | 窄屏（393dp）下标题不被 ellipsis；长状态文案自然折行，不挤掉主标题 |
| 锁定态 3 处锁标记（卡头按钮「已锁定」+ 提示条锁图标 + 人形锁徽标）重复 | **留 2 处**：卡头「已锁定」按钮 + 人形锁徽标；`outfit-locked-hint` 只留文案与浅底（`outfit_card.dart:167-186`） | 同一语义不重复三次；提示条只负责解释「解锁后能做什么」；测试要求的文案/Key 保留 |
| 上身换装面板顶部 3 行说明（按住备选… / 内层候选… / 长按模型…）占 3 行、把候选压到屏外 | **收成 1 行**：「按住备选拖到模型对应层；松手别处不变」（`upper_outfit_candidates.dart:81-83`）；外层/内层分组标题 + 候选槽位标签已能表达落点 | 操作前少读两行；候选更早出现在首屏；重复信息删除（用户 12-22 小修，2 条旧文案断言替换为负断言，见交付） |
| SnackBar 曾想自定义 200ms 进 / 140ms 出（`SnackBar.animation` 只接受 `Animation<double>`，不是 `AnimationStyle`） | 保留 `ScaffoldMessenger` 默认进出；统一 `AppSnackBar` 外观：反色胶囊、圆角 12、语义图标、悬停 3s/错误 4s、`replaceCurrent` 等价旧 hide+show（`app_snack_bar.dart`） | 不为 60ms 的差别去接管 `ScaffoldMessenger` 的排队/无障碍逻辑；统一外观与语义已达成「一致」目标（Cohesion） |
| 拖拽/长按/反馈没有触觉；曾考虑所有点击都加 | 仅 3 个语义：锁定/解锁 `lightImpact`、拖拽替换/丢脏衣篓 `mediumImpact`、反馈 chip `selectionClick`；其余（勾选、开关、弹层、普通点击）**无震动** | 触觉是语义确认，不是装饰；每语义一次、与视觉同帧（`today_outfit_section.dart:270,297,543,800`、`laundry_basket_button.dart:150`） |
| 减弱动效：曾考虑直接把所有动画时长设 0 | `AppMotion.reduced(context)=MediaQuery.disableAnimationsOf`；`motion()` 位移/缩放归零；`fade()` 保留 120ms 淡入；`movement()` 归零；`PressScale` 不缩放；`AppReveal/AppStateChange` 只淡入不位移/不缩放；`AppStagger` 直接返回 child（`design_tokens.dart` `AppMotion`、`app_motion.dart`） | 减弱动效 ≠ 零：保留透明度/颜色帮助理解状态变化，去掉会造成不适的位移/缩放 |
| 页面转场曾考虑自定义 fade+slide | **不自定义**：沿用 Android 默认 `PredictiveBackPageTransitionsBuilder`（FadeForwards）；不设 `pageTransitionsTheme` | 系统已给 Material 3 转场；自造只会更慢/更不一致；高频导航（emil：能删就删） |
| 列表/勾选/开关/周次/计时：曾讨论加统一入场 | **均不加**：待办勾选/增删、设置开关/输入、课表周次/格点、专注计时数字、滚动全部即时；`focus_page` 不加任何过渡（测试 100ms 断言 + 高频） | 100+/天操作「永不动画」；数据要能立刻读；保证 `pumpAndSettle` 与既有 100ms 断言 |
| 待办行卡曾用 `AppCard(onTap:)` 整卡 0.985 按压（W3 初版） | **改回**：行卡不带 `onTap`（无按压缩放），只有内容区 `InkWell` 进编辑；Checkbox 勾选不触发任何缩放/位移动画（`todo_page.dart` `_TodoRow`；新测试钉住 `card.onTap == null` + 行高 ≤88 + 点标题进编辑） | 待办勾选是 100+/天核心操作；整卡按压会把「勾选」也带进 120ms 缩放，违背频率分档；编辑是偶发操作、有 InkWell 水波纹即可 |
| `PressScale` 注意：`Listener` 默认 `deferToChild`，空 `SizedBox` 不可命中 | 只包有真实子节点的按钮/卡片；测试覆盖「包 FilledButton 不吞点击、`tester.widget<FilledButton>` 仍可取」（`test/app_motion_test.dart`） | 不改变点击语义/类型断言；`onPressed` 同步触发，按压动画不延迟动作 |

## Part 2 — Verdict（按影响层，最高优先在前）

1. **Feel-breaking regressions**：无。没有 `ease-in`、没有 `scale(0)`、没有 UI 元素 >300ms（弹层 280ms 属模态/抽屉例外；SnackBar 由系统管理）、没有键盘/100+ 操作的动画、没有 `transition: all` 类「全属性动画」（Flutter 侧只动 transform/opacity 与 AnimatedContainer 的颜色/描边）。`onPressed` 全部同步（按压 scale 只影响视觉，不包手势延迟）；`focus_page` 的 100ms 断言、拖拽中心采样、`getCenter('今天穿什么'/'今天没体育课')` 均不受影响（全量测试 + 真机验证）。
2. **Missed simplifications**：已执行 3 处删除/收手——换一套整套内容动画（不做）、页面转场（不自定义）、首页首屏 stagger（组件保留但不用，避免启动显慢）；「待洗/适配」只做状态过渡不做循环/闪烁。**残留可评估项**：`AppStagger` 未使用——若 CP2 复审觉得首页首屏「一次性全出现」略生硬，可只给 3 张卡 40ms 步进（不阻塞交互）；默认保持不做（宁可少，不要多）。
3. **Performance**：全部动效走 `Transform`/`Opacity`/`AnimatedContainer`（颜色/描边），无 `AnimatedSize`/高度/宽度/margin/padding 动画；`AppReveal` 不改布局尺寸；`AppStateChange` 仅替换单个小节点（徽标/文字），不重建列表；`AppCard` 的 `PressScale` 只包单卡。拖拽过程保持原 1:1 跟手实现，未引入每帧 setState 的高亮（`AnimatedContainer` 仅状态切换一次）。真机 release 连续操作（锁定/换一套/面板/拖拽/切页）未见掉帧/卡顿。
4. **Interruptibility & timing**：状态/提示用 `TweenAnimationBuilder`（按 `stateKey` 重置）而非 `AnimatedSwitcher`/keyframe——可打断、不出现同 Key 双实例；弹层用 `showModalBottomSheet` 的 `AnimationStyle`（可中途返回/下滑关闭），不是自绘 keyframe；按压用 `AnimatedScale`，连续点按从当前值回弹。进入/退出不对称：弹层 280→140ms；提示 200ms 进、移除即时；SnackBar 由系统管理。stagger（若未来用）为 40ms 步进 ≤80ms 且不阻塞交互。
5. **Origin, physicality & cohesion**：弹层从底边 origin 滑入（不居中缩放）；整卡/按钮按压 0.97–0.985；提示从下方 4px 淡入（与内容出现方向一致）；锁定/适配徽标「原地呼吸」而非从 0 弹出；全 App 同一套曲线/时长/圆角/语义色；动效克制程度与「工具型」定位一致（无弹跳、无弹簧、无庆祝动画）。两处小收手（锁标记 3→2、面板说明 3 行→1 行）让状态表达更干净：锁标记只出现在「操作按钮」与「人形本体」，说明只留一行。
6. **Accessibility**：减弱动效已覆盖全部自绘动效（`AppMotion.reduced`；`PressScale`/`AppReveal`/`AppStateChange`/`AppStagger` 与 `AppCard` 均读取），测试 10 条覆盖（`app_motion_test.dart`、`design_tokens_test.dart`）——位移/缩放归零、保留 120ms 淡入；无 hover 类动效（移动端）；无闪烁/自动循环；触控目标：按钮最小高 44、锁定按钮 44、卡片整卡可点、`gestures` 的「拖拽跟手 1:1」保留。**未在真机无障碍开关上实测**（Android 10「移除动画」路径由 `MediaQuery.disableAnimations` 驱动，widget 测试已覆盖；如后续有 Android 12+ 真机可补一次走查）。
7. **Cohesion / 未纳入动效的诚实清单**：没有为「看起来更高级」加：列表 stagger、数字滚动、骨架闪烁、页面级位移动画、呼吸/扫光、弹簧回弹、下拉刷新自定义、长按菜单缩放。`docs/ui/motion-decisions.md` 的「不该动清单」逐条对照，均未加。

**Decision：Approve**（无 feel-breaking 回归；无该删未删的高频动画；时长/曲线在预算内；可打断性与减弱动效已处理）。残留风险只有两条，均为「有意保留 + 可复审」：① `AppStagger` 未启用（若你想要首屏轻微节奏感，可在复审时点名启用）；② 减弱动效仅 widget 测试与代码走查，未做 Android 10 系统开关实测。

---

*证据：`test/app_motion_test.dart`（10 条）、`test/app_components_test.dart`（36 条内）、`test/design_tokens_test.dart`（26 条内）、`docs/ui/motion-decisions.md`、全量 `flutter test --no-pub` **859 全绿**（`E:\dev\_tools\r20_full_test_w5.log`）、真机截图 `E:\dev\_tools\r20_shots\cp1\` 与 `cp2\`。*
