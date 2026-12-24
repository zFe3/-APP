# R23 W4 · 新手引导动效决策记录（2026-12-23）

> **状态**：已实施（commit `5f6dbe2`，版本 `0.4.3+53`）。5 步内容 / 文案 / 顺序 / 锚点不变；R21 补丁行为（可滚 / 洞逐帧跟随 / 目标避让卡片 / 吞系统返回键）保持。
> **决策底座**：`docs/ui/motion-decisions.md`（emil 频率分档 / ease-out / 有限 / 减弱动效）与 `DESIGN.md`「引导动效」。
> **实现**：`lib/features/guide/quick_start_guide_overlay.dart`（`_AnimatedSpotlight`、`AppReveal`、`PressScale`）；**测试**：`test/guide_motion_test.dart`（6 条）、`test/guide_patch_test.dart`（10 条，既有）；**证据**：`E:\dev\_tools\r23_w5\test_043.log`、真机 `E:\dev\_tools\r23_w5_device\guide_step{1,2,3}_light.png` / `guide_step{1,2}_dark.png`。

## 1. 目标与约束

- **目标**：用户 12-22「后续更改 UI 的时候我希望新手引导加入动画」；R23 W4 给 5 步引导补上「滚动/换锚点时高亮洞不跳变」「步骤切换不凭空出现」「按钮按压有反馈」，并按 B 皮肤重做引导视觉；动效是**状态指示与防跳变**，不是展示。
- **频率档**：引导只在首启 / 重放出现（罕见/首次档），允许标准 160–200ms 动效；与「100+/天的操作一律不动画」（待办勾选、开关、滚动内容本身等）不冲突——**滚动/拖动本身仍 1:1 跟手、不加缓动**，被动画化的只是高亮洞的显示位置。
- **硬约束**：
  - 不改引导 5 步的 `kGuideSteps` 内容、文案、顺序、锚点；不改 `GuideAnchor` / `GuideScrollArea` / `revealGuideStep` / `guideCardBottomInset` 的 R21 行为；不改按钮类型 / Key（`guide-skip` / `guide-prev` / `guide-next` / `guide-progress` / `guide-spotlight` / `guide-card`）与文案。
  - 不引新依赖；不改 `guide_version` 持久化与重放逻辑；不改业务 / 算法 / schema（仍 v10）/ 页面结构。
  - 动效有限、可 `pumpAndSettle`；空闲不排帧；不拖死 R21 的单帧测量断言；不动画布局属性（只动 opacity / transform / 矩形的绘制值）。
  - 减弱动效（`MediaQuery.disableAnimations`）必须退化：不位移、不缩放，保留短淡入。
  - 不做循环 / 呼吸 / 视差 / 装饰性动画。
- **为什么不多做**：引导的功能是「讲清 5 步 + 让用户看到高亮目标」；R21 刚修完滚动与洞跟随，本轮优先保住跟手与可测性；离开动画 / 视差 / 数字滚动等对理解无帮助，明确不做（见 §8）。

## 2. 动效清单

| 元素 | 触发 | 动效 | 曲线 · 时长 | 减弱动效 | 实现 | 覆盖测试 |
| --- | --- | --- | --- | --- | --- | --- |
| 高亮洞（同数量） | 滚动 / 换锚点 / 同长多洞更新 | 逐洞矩形插值；每次更新从**当前显示值**续到新值 | `AppMotion.easeOut` · 200ms（`AppMotion.base`） | 直切 | `_AnimatedSpotlight`（`AnimationController` + `Rect.lerp` + `AnimatedBuilder`） | `guide_motion_test` #1 / #6 |
| 高亮洞（直切边界） | 首帧 / 空列表 / 数量变化（单洞↔多洞）/ 减弱动效 | 直接到位，不插值 | — | — | `didUpdateWidget` 的 `canAnimate` | `guide_motion_test` #2 / #3 |
| 引导卡 | 步骤切换（`stepIndex` 变） | 新内容淡入 + 4px 上移；旧内容立即移除，不保留第二份 | `AppReveal`：`easeOut` · 200ms · `AppSpacing.xs`（4px） | 120ms 淡入、无位移 | `AppReveal(key: ValueKey('guide-card-enter-$index'))` | `guide_motion_test` #4 |
| 进度胶囊 | 步骤切换 | 淡入 + 2px 上移 | `AppReveal(duration: AppMotion.fast)`：`easeOut` · 160ms · 2px | 120ms 淡入、无位移 | `AppReveal(key: ValueKey('guide-progress-enter-$index'))` | `guide_motion_test` #4 |
| 跳过 / 上一步 / 下一步 | 按下 | 轻缩放 0.97；不拦点击、不拖住回调；上一步禁用仍显示 | `PressScale`：`easeOut` · 120ms | 不缩放 | `PressScale` 包既有 `TextButton` / `FilledButton` | `guide_motion_test` #5 |
| 遮罩 / 可滚 / 卡片外壳 | — | **不动**（R21 行为） | — | — | 蒙层只拦点击、纵向拖动转发；卡片外壳拦点击 / 拖动 | `guide_patch_test` 10 条 |
| 背景、洞描边、洞圆角、卡片几何 | — | **不动**（静态 B 视觉） | — | — | 描边 `scheme.primary` 2px；洞圆角 `tokens.radii.lg`（20）；卡片 `sheet` 28 / `pill` 999 | `guide_*` 既有断言 |

> 触觉：引导按钮是普通点击，不加 `HapticFeedback`（沿用 `motion-decisions` 触觉表：仅锁定/解锁、拖拽落点、反馈 chip 三处）。

## 3. 高亮洞：200ms 插值与直切边界

**同数量插值**

- `canAnimate = !reduced && oldWidget.holes.isNotEmpty && widget.holes.isNotEmpty && oldWidget.holes.length == widget.holes.length`。满足时：`_from = _displayedHoles()`（**当前屏幕上显示的值**，不是上一次的目标）、`_to = 新 holes`、`_controller.forward(from: 0)`。
- 每个洞按索引 `Rect.lerp(_from[i], _to[i], easeOut(t))`；`GuideSpotlightPainter` 只收到插值后的矩形，描边与遮罩形状跟着走。
- **滚动中连续更新**：宿主逐帧重测锚点并 setState → 每次 `didUpdateWidget` 都从当前显示值续到新值，因此手指拖动时洞平滑追随、不积压、不回跳；停止滚动后最多 200ms 收敛到最新锚点。
- **终态精确**：`t = 1` 时返回 `_to`（精确等于新锚点矩形），不依赖浮点累积；`Rect.lerp` 在两端点返回原值。
- **空闲不排帧**：控制器非循环，`forward` 一次即停；动画结束后 `AnimatedBuilder` 不再触发重建，无常驻 ticker / 定时器；`pumpAndSettle` 可收敛，`tester.binding.hasScheduledFrame` 为 false（`guide_motion_test` #1 / #6 断言）。
- **同长多洞**（如两个锚点同时移动）同样逐洞插值；测试 #2 的「多洞」指**数量变化**（单洞→多洞），走直切。

**直切边界**（`canAnimate == false`）

| 边界 | 行为 | 原因 |
| --- | --- | --- |
| 首帧 / 初始化 | `_from = _to = holes`，不插值 | 首次出现不该从旧位置飞来 |
| 空列表 | 直接置空（整屏遮罩） | 「洞」没有可插值的对应物；锚点未量到/当前页无锚点 |
| 数量变化（单洞↔多洞、长度变化） | 直接取新列表 | 新旧洞没有一一对应关系；硬插值会产生语义错误的形变 |
| 减弱动效 | 直接到位 | 不做位移过渡 |
| 动画进行中收到直切更新 | 停掉控制器，直接到位 | 避免旧动画继续跑、下一帧覆盖新洞 |

**为什么直切对 R21 关键**：`guide_state_test` 在单帧 `pump()` 后读 `painter.holes`，且 `guide_patch_test` 依赖「滚完一帧即最新洞」的跟手；若数量变化也做 200ms 插值，单帧断言会读到中间值、R21 的跟手也会被延迟。直切边界保证既有 10 条 `guide_patch_test` 与 `guide_state_test` **0 改动**通过。

**不动的东西**：洞的圆角（`radii.lg` 20）、描边宽度（2px）、遮罩颜色（`black@0.64`）、卡片几何、滚动位置；不做洞的「变形 / 呼吸 / 磁吸 / 弹簧」。

## 4. 卡片与进度：AppReveal

- **步骤卡**：`stepIndex` 变化时，卡片内容替换为带 `ValueKey('guide-card-enter-$index')` 的 `AppReveal`；`TweenAnimationBuilder` 0→1，`easeOut`，默认 `AppMotion.base`（200ms）、`offsetY = AppSpacing.xs`（4px）；首帧 `opacity 0 + translateY 4px`，终帧 `opacity 1 + 0px`。
- **进度胶囊**：`AppReveal(key: ValueKey('guide-progress-enter-$index'), duration: AppMotion.fast, offsetY: 2)` → 160ms、2px；文案随步骤更新（`第 X / 5 步`）。
- **旧内容不保留**：没有用 `AnimatedSwitcher` 做交叉淡出；Key 变化直接移除旧子树。这样过渡期不会出现两份 `guide-next` / `guide-title` / `guide-body`（同 Key 双实例会破坏 `find.byKey` 与测试），也不会让「点下一步」在旧卡上误触；离开动画因此**没有**（新内容进入 200ms，旧内容立即消失）。
- **有限且不排帧**：`TweenAnimationBuilder` 播完即停；`AppReveal` 不持有定时器；`pumpAndSettle` 在 200ms 内收敛。
- **减弱动效**：`AppReveal` 自动把 duration 降为 `AppMotion.reducedFade`（120ms）、`dy = 0`；仍保留透明度淡入（减弱 ≠ 零）。
- **为什么不放大位移**：4px/2px 足以提示「新内容出现」；引导卡贴近屏幕底部，大位移会与卡片 SafeArea、键盘避让和 320×480 矮屏布局冲突。

## 5. 按钮：PressScale

- 跳过 / 上一步 / 下一步各自包在 `PressScale` 外层：`Listener` 监听 pointer down/up/cancel → `AnimatedScale` 0.97，`AppMotion.press`（120ms）、`AppMotion.easeOut`；不改按钮组件类型、Key、文案、点击回调。
- `PressScale` 用 `Listener`，不参加手势竞争、不拦点击；`guide_motion_test` #5 验证 `guide-next` / `guide-skip` 的按压包裹存在、点击回调照常触发；禁用态「上一步」保持显示。
- 减弱动效：`PressScale` 内部 `active = enabled && !reduced && _pressed`，不缩放（仍保留 Material 水波纹）；不加触觉。
- 蒙层 / 卡片外壳的拖动转发与点击拦截保持 R21 原样，不包按压反馈（它们是手势面，不是按钮）。

## 6. 减弱动效

- 入口：`MediaQuery.disableAnimations` → `AppMotion.reduced(context)`；`_AnimatedSpotlight` 在 `didChangeDependencies` 缓存 `_reduced`，`AppReveal` / `PressScale` 每次 build 读取。
- 行为：洞直切（不插值）；卡片 / 进度 120ms 淡入、`dy = 0`；`PressScale` 不缩放；帧数仍然有限、仍可 settle、空闲不排帧。
- 测试：`guide_motion_test` #3（洞直切、卡片无位移、保留淡入、可 settle）；#5 的静态 `PressScale` 包裹断言在非减弱路径。
- **已知边界**：Android 10 系统「移除动画」开关未单独真机实测；与 R20 相同，由 widget 测试的 `MediaQuery(disableAnimations: true)` 覆盖。

## 7. 测试与 R21 护栏

- **既有**：`guide_patch_test` 10/10、`guide_state_test`、`guide_flow_test` 全部原样通过（**0 断言改动**）；5 步内容 / 文案 / 顺序 / 锚点与 R21 行为（蒙层可滚、洞逐帧跟随、按卡片顶边定位、吞系统返回键、课表路由 `PopScope`）未改。
- **新增 `test/guide_motion_test.dart` 6 条**：
  1. 高亮洞同长过渡：~200ms 矩形插值（首帧仍是旧洞、100ms 为中间值）、终态=新锚点、结束不排帧、无异常。
  2. 多洞 / 空列表 / 长度变化：直切（1→2 洞不插值、清空直切、可 settle、无异常）。
  3. 减弱动效：洞直切；卡片无上移、保留短淡入；可 settle、无异常。
  4. 步骤切换：新内容首帧淡入 + 上移，100ms 为中间值，settle 后 opacity 1 / dy 0；旧步骤标题不残留、无重复 Key；进度文案跟随。
  5. 按钮按压：三个按钮都在 `PressScale` 内；点击 `guide-next` / `guide-skip` 回调各触发一次、不拦点击。
  6. 连续滚动式更新：5 次连续洞更新后收敛到最新矩形、停止后不排帧、空闲再等 120ms 仍不排帧。
- **实跑**：guide 相关 4 文件 32 条全绿；全量 **999 全绿**（`E:\dev\_tools\r23_w5\test_043.log`）；`flutter analyze --no-pub lib test` 无问题。
- **真机**：PPA-AL20（Android 10）引导第 1 / 2 / 3 步亮暗截图（`E:\dev\_tools\r23_w5_device\`）显示 B 卡片面 / pill / 主色 / 新洞描边；**未录屏**、未在真机系统「移除动画」上复测减弱动效；OCR 后数据已恢复并校验（`restore_check.txt` `ALL_IDENTICAL=True`）；设备终态 0.4.3+53 release + 基线 v10 数据（`E:\dev\_tools\r23_w5_device\final_check.txt`）（见 `交接/R23-交付.md`）。

## 8. 未做与后续可调项

**明确未做**

- 卡片**离开动画**（旧内容立即消失，快于进入；不做交叉淡出）；
- 遮罩颜色渐变、洞形变 / 合并 / 分裂动画（数量变化直接切）；
- 视差、循环、呼吸、进度数字滚动、步骤方向性转场（上一步 / 下一步同款淡入上移）；
- 引导页背景元素的 stagger / 装饰动画；
- 引导按钮触觉（只有三处既有语义触觉，不加）；
- 录屏 / 真机系统减弱动效专项验证。

**后继可调项（需改则同步更新测试与本文档）**

| 项 | 当前值 | 可调方向 | 约束 |
| --- | --- | --- | --- |
| 洞插值时长 | `AppMotion.base` 200ms | 若低端机滚动跟手偏重，可试 160ms；不建议 <120ms | 只动显示值，不延迟锚点测量；保持 ease-out；数量变化仍直切以保 R21 单帧断言 |
| 洞直切规则 | 空 / 数量变化 / 首帧 / 减弱动效 | 若未来要「多洞↔单洞」形变，需单独设计并同步调整 `guide_state_test` / `guide_patch_test` 的契约 | 不能破坏 R21 单帧最新洞 |
| 卡片入场 | 200ms / 4px | 可微调 3–6px；不超过 300ms | 不保留旧内容；不新增重复 Key |
| 进度入场 | 160ms / 2px | 可微调 2–4px | 同上 |
| 按压 | 0.97 / 120ms | 可试 0.98（更轻）；不建议 0.95 以下 | 减弱动效禁用；不拦点击 |
| 减弱动效 | 120ms 淡入、无位移 | 保持现值 | 不得归零成闪切；不得位移 / 缩放 |
| 步骤离开 | 无（立即） | 如确需离开动画，须先评估按钮 Key 双实例与 `pumpAndSettle` | 离开应快于进入（≤140ms）；本轮不做 |

**开放问题**：真机系统「移除动画」路径未实测；引导过渡视频未录（交付以截图为准）；若后续指南步骤增多 / 同屏多锚点频繁变化，需重新评估 200ms 插值与 200ms 收敛在低端机上的滚动帧率。

## 9. 证据索引

- 实现：`lib/features/guide/quick_start_guide_overlay.dart`（`_AnimatedSpotlight` / `GuideSpotlightPainter` / `AppReveal` / `PressScale`）；`lib/app/widgets/app_motion.dart`（通用动效件）。
- 测试：`test/guide_motion_test.dart`（6 条）、`test/guide_patch_test.dart`（10 条，既有）、`test/guide_state_test.dart`、`test/guide_flow_test.dart`。
- 运行：`E:\dev\_tools\r23_w5\test_043.log`（全量 999，exit 0，1:13）；`E:\dev\_tools\r23_w2\guide_tests.log`（guide 4 文件 32 条）；真机截图 `E:\dev\_tools\r23_w5_device\guide_step*.png`。
- 相关规则：`DESIGN.md`「引导动效」「新手引导与帮助（R21）」；`docs/ui/motion-decisions.md`；`docs/ui/r23-candidates.md` §11。
