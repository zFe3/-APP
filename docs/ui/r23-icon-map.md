# R23 W3 图标审计与 Phosphor 映射（W1 预研 · W3 已执行：P1 自嵌）

> **状态：W3 已执行（P1 自嵌，commit `4f4cf52`，2026-12-23）**——本文件保留 W1 预研结论与 110 个旧图标映射作为历史依据；**实际替换以 `E:\dev\_tools\r23_w2\icon_replacement_plan.md` / `icon_replacement.json` 为准**。执行结果及与 W1 预研的差异见 §0；版本 `0.4.3+53`、W4 后全量 999 测试全绿。本轮未引三方包（`pubspec.lock` 未变），仅新增字体资产与 const 表。
> **为什么现在就有这份**：W1 做样张时发现原批准的 `phosphor_flutter 2.1.0` 在当前 Flutter 上不能编译，且 `lib/` 图标映射需要提前量；本文件把结论与 110 个旧图标 → Phosphor 映射先落盘，供选风格时一并拍板 W3 路径。
> **一句话**：① `phosphor_flutter 2.1.0` 不可用（`IconData` 已是 `final class`）；W3 走 **P1 自嵌 Regular/Fill + 自建 const 表（推荐）** 或 **P2 同源 `phosphor_icons 3.0.1`**，待用户确认；② 110 个唯一 Material 图标 **全部有映射（0 缺失）**，合并 89 个唯一 Phosphor 名（27 个在 skill 精选、62 个取自 1512 全集）；③ 包体探针：P2 仅引 Regular/Fill 时未引用的 4 个字体整包进 APK → **+0.8 MB**；P1 自嵌两套字体 + 树摇 **< 0.05 MB**；全 6 字体不摇约 +1.2 MB。
> **证据**：`E:\dev\_tools\r23_w1\icon-audit.md`（81 KB 完整版，含 236 处出现位置附录）、`phosphor/`（字体、`codepoints.json`、兼容/包体探针）、`raw/icon_verification.md`、`raw/icon_digest_section.md`；W1 样张脚本 `E:\dev\_tools\r23_w1\mock\`。W3 执行证据：`E:\dev\_tools\r23_w2\`（`icon_replacement.json` / `icon_replacement_plan.md` / `gen_phosphor_icons.py` / `apply_icon_replacement.py` / `verify_icons.py`）、`test/phosphor_icons_test.dart`、`E:\dev\_tools\r23_w5\build_release.log` / `apk_fonts.py`。
> **口径**：Regular 为默认（Phosphor Regular 即描边风格）；Fill 仅用于选中/激活/锁定/完成/强调；颜色全部走 `colorScheme` / `AppSemanticColors`，不写死色值；图标尺寸沿用 `AppSizes.iconSm/Md/Lg = 16/20/24`。W3 需先扫描 `test/`（`Icons.*` 48 处 / 21 名 / 5 文件；`find.byIcon`、`byType(Icon...)` 约 26 处）逐条列清单报批。

---

## 0. 执行结果（W3 已执行：P1 自嵌，commit `4f4cf52`）

> 执行日：2026-12-23；基线：W2 `33ac6ab`；版本 `0.4.3+53`；用户拍板 P1。以下为最终落点；详细逐条替换见 `E:\dev\_tools\r23_w2\icon_replacement_plan.md` §2–§3 与 `icon_replacement.json`。

- **资产与依赖**：新增 `assets/fonts/Phosphor-Regular.ttf`（488,636 B）、`Phosphor-Fill.ttf`（449,252 B）、`Phosphor-LICENSE.txt`（MIT + 来源，35 行）；`pubspec.yaml` 仅新增 `assets`（LICENSE）与 `fonts`（family `PhosphorRegular` / `PhosphorFill`，weight 400）；**无 `phosphor_flutter` / `phosphor_icons` / `phosphoricons_flutter` 依赖，`pubspec.lock` 未变**。
- **const 表**：`lib/app/icons/phosphor_icons.dart`（`@staticIconProvider`）——Regular / Fill 各 **103** 个 `static const IconData`（共 **206**；2.1.0 包内码点；`matchTextDirection: true`；`fontFamily` 本地、无 `fontPackage`）；生成脚本在仓库外 `E:\dev\_tools\r23_w2\gen_phosphor_icons.py`；生成表头注明来源、用法与 MIT。仅 `static const` 成员，满足 Flutter 3.50 的 `@staticIconProvider` 约束与图标树摇要求。
- **全 App 替换**：236 处 / 24 文件 / 110 个唯一旧 Material 图标 → **94 个唯一 Phosphor 名**；**Regular 216 处 + Fill 20 处**；`apply_icon_replacement.py` 236/236、0 problem；**`lib/` 已无 `Icons.*`**（仅生成表头注释里的 "Phosphor Icons."；`phosphor_icons_test` 去注释后校验）。按语境拆分落地：衣柜 / 入口 `coat-hanger`、今天穿什么 / 上身 / 换装 `t-shirt`；雪 `cloud-snow` / 保暖层 `snowflake` / 外层 `coat-hanger`；脏衣篓 `basket` / 洗衣 `washing-machine`；`error_outline` → `warning` / `x-circle` / `warning-circle`；`inventory_2` → `tray` / `archive` 等。首页 4 个 `IconButton` + 非 `IconButton` 的 `AppHelpButton` 契约不变；所有 Key / Tooltip / 文案 / 布局 / 颜色逻辑未动（只替换图标表达式）。
- **测试**：授权清单 W3-01~27 全部执行——`app_components_test` 9、`help_empty_states_test` 6、`todo_focus_r20_test` 1、`weather_card_weather_now_test` 10、`home_laundry_drag_test` 1（5 个测试文件，逐条见 `交接/R23-授权清单.md`）；新增 `test/phosphor_icons_test.dart` 7 条（代表性码点与家族、Regular=Fill 同码点不同家族、206 常量 + 表完整性、`lib/` 无 `Icons.`、无三方图标包依赖、字体资产与 MIT、关键语义映射）；**`Icons.*` 归零守卫在该测试**。既有 980 条断言中 W3 仅改这 27 条，其余 0 改动；W4 后全量 **999 全绿**（`E:\dev\_tools\r23_w5\test_043.log`）。
- **APK / 字体树摇**（`0.4.3+53`，构建 commit `9b3775e`；版本提交 `3e4f3b2`）：`Phosphor-Regular.ttf` 488,636 → **26,132 B**、`Phosphor-Fill.ttf` 449,252 → **2,780 B**；APK 内两字体 + LICENSE 1,705 B，MaterialIcons 2,408 B、CupertinoIcons 844 B；`FontManifest.json` 含 `PhosphorRegular` / `PhosphorFill`；APK 100,689,693 B（相对 0.4.2 的 100,685,349 B 增 **+4,344 B**）；日志 `E:\dev\_tools\r23_w5\build_release.log`、`apk_fonts.py`。
- **与 W1 预研的差异（以 `icon_replacement_plan.md` 为准）**：
  - 预研 110 → **89** 个建议 Phosphor 名；实装 **94** 个（按语境拆分更细 + W3 补充场景名，如 `shirt-folded`、`calendar-blank`、`cloud-rain`、`power`、`archive`、`square`、`x-circle` 等）；§7 的 110 映射表保留为 W1 依据，**实际逐条替换以 `icon_replacement.json` / `icon_replacement_plan.md` 为准**。
  - 预研统计 `test/` 中 `Icons.*` 48 处 / 21 名 / 5 文件、`find.byIcon` / `byType(Icon...)` 约 26 处；实际按授权清单 W3-01~27 改 **27 条断言**（仍 5 个文件），其余测试 0 改动；未把全部查找改成 `find.byKey`（保留 `find.byIcon(Phosphor...)` 断言语义）。
  - 实装 Fill **20 处**，与预研 §2/§10 的 Fill 策略一致（其中 `seal-check`、`pause-circle` 两处保留为 Fill，未降回 Regular）；`matchTextDirection: true` 按 W3 要求全部设置（预研未定；本 App 为中文 / 拉丁 LTR，无视觉影响）。
  - 包体：预研 P1 估计树摇后 <0.05 MB；实测两字体合计 **28,912 B**（26,132 + 2,780；相对原 TTF 937,888 B），APK 相对 0.4.2 总增量 +4,344 B。
  - 预研的 `phosphor_flutter 2.1.0` / `phosphor_icons 3.0.1` 兼容性结论仍有效（§2）；最终未引任何三方包。

---

### 2. 兼容性结论（W3 必读）

#### 2.1 `phosphor_flutter 2.1.0` 在本项目 Flutter 上不可编译

- 本项目 `.metadata` / 本机工具链：**Flutter 3.50.2 stable**（Dart 3.14.2，2026-12）；`E:\dev\student_overview\pubspec.yaml` 约束 `sdk: ^3.14.0`。
- Flutter 3.50 的 `packages/flutter/lib/src/widgets/icon_data.dart` 第 24 行：`final class IconData`（并新增 `@staticIconProvider` 注释，见该文件 143–162 行）。
- `phosphor_flutter 2.1.0` 的 `lib/src/phosphor_icon_data.dart` 第 5 行：`class PhosphorIconData extends IconData`；`PhosphorFlatIconData`/`PhosphorDuotoneIconData` 再继承它。**final 类不可继承**。
- **本机实测**（`compat-probe/` + `pkg/extracted` 内 `flutter analyze`）：
  - `error - The class 'IconData' can't be extended outside of its library because it's a final class - lib\src\phosphor_icon_data.dart:5:32`
  - 另一最小探针 `class MyIconData extends IconData` 同样报 `invalid_use_of_type_outside_library`。
- 因此 `dependencies: phosphor_flutter: ^2.1.0` 在本项目当前 Flutter 上**不能上线**；不要把它作为 W3 方案。

#### 2.2 可用的同源分支：`phosphor_icons 3.0.1`

调查 pub.dev 后确认：

| 包 | 最新版 / 发布 | 与 2.1.0 的关系 | 兼容性 | 许可 |
|---|---|---|---|---|
| `phosphor_flutter` | 2.1.0 / 2024-05-10 | 官方原包 | ❌ 继承 final IconData | MIT |
| **`phosphor_icons`** | **3.0.1 / 2026-07-16** | 同源 fork：**6 个字体与 2.1.0 逐字节一致（SHA-256 相同）；1512 图标码点 Regular/Fill 等 6 weight 全部一致**；`PhosphorIconData` 改为 `typedef IconData`；每 weight 直接 `static const IconData(..., fontFamily, fontPackage)` + `@staticIconProvider`（`lib/src/phosphor_icon_data.dart` 注释明确写 “Flutter marked IconData as final in 3.43+”） | ✅ 面向 Flutter 3.43+；本机 `size-probe` 实测编译/打包通过（见 §4） | MIT（同 Phosphor 版权） |
| `phosphoricons_flutter` | 1.1.1 / 2026-10-08 | 另一独立实现，1530 图标，自有 API（`PhosphorIcon` 处理 duotone）；字体同 6 个 | 源码无 extends IconData | MIT（© 2026 Lucas Zafret） |
| `forui_phosphor` | 0.28.0 / 2026-11-15 | Forui 的 Phosphor 包，要求 Flutter ≥3.50 | 源码无 extends IconData | 未评估（与 Forui 生态绑定） |

**结论**：若 W3 想“引包”，用 **`phosphor_icons: ^3.0.1`**：`import 'package:phosphor_icons/phosphor_icons.dart';`，用法与原包相同（`PhosphorIconsRegular.house`、`PhosphorIconsFill.checkCircle`、`PhosphorIcon(...)`；不要再走 `PhosphorIcons.pencil(PhosphorIconsStyle.fill)` 动态 helper）。本目录 `codepoints.json` 与 `fonts/` 对两者都适用。

#### 2.3 但 W3 更推荐：只自嵌 Regular/Fill + 自建 const 表（若 W3 只需两套 weight）

- 理由：① 不引入对某个 fork 的依赖；② 只声明 2 个字体，**彻底避免未引用 weight 整包带入**（§4）；③ 避免 6 套 1512 图标的 Dart 表与 `phosphor_icons` 包体/编译时间；④ 仍需遵守 MIT（随包附 `LICENSE`/版权声明）。
- 做法：把 `phosphor/fonts/Phosphor-Regular.ttf`、`Phosphor-Fill.ttf`（或全部 6 个按需）放进 App `assets/fonts/`，在 `pubspec.yaml` 用**自有 family 名**（建议 `PhosphorRegular`/`PhosphorFill`，避免与未来包冲突）声明；生成如下纯 `IconData` 表（Flutter 3.50 官方推荐写法）：
```dart
@staticIconProvider
abstract final class PhosphorRegular {
  static const String fontFamily = 'PhosphorRegular';
  static const IconData house = IconData(0xE2C2, fontFamily: fontFamily, matchTextDirection: true);
  // ... 其余从 codepoints.json 生成；仅 static const 成员
}
```
- 注意：Flutter 3.50 的 `@staticIconProvider` 要求该类**只有 static const 成员**；所有使用点都必须直接引用这些 const（`const` 上下文或 `Icon(PhosphorRegular.house)`），不要 `IconData(code)` 运行时拼码点，否则 release 图标摇树会失败（`Avoid non-constant invocations of IconData ...`）。
- 我可以按 `codepoints.json` 生成 `Regular/Fill` 的 Dart 表（W3 若需要，告诉 lead 或直接复用本目录脚本 `scripts/` 的映射数据）。

### 4. 引入的包体影响与 tree-shaking

#### 4.1 估算（未压缩 vs 压缩）

| 方案 | 打包内容 | 未压缩字体 B | 压缩后约 B（zlib 40%） | 预计 APK 增量 |
|---|---|---:|---:|---|
| 不处理（全部 6 字体进包；debug 或 `--no-tree-shake-icons`） | 6 个 TTF | 3,072,784（2.93 MiB） | 1,223,022 | **≈ +1.2 MB（APK 内压缩后）；原始资产 +2.93 MiB** |
| 只引用 Regular/Fill，无 guard（本机实测） | Regular/Fill 被裁剪到 852/876 B；Thin/Light/Bold/Duotone **整包** 2,134,896 B | ≈ 2.14 MB | ≈ 0.85 MB | **+0.8 MB（实测 13.0 → 13.8 MB）** |
| 全 6 权重都有至少一个 const 引用（guard） | 6 个字体都被裁剪到实际字形（约 1 KB/个） | 通常 < 0.2 MB | < 0.05 MB | **≈ +0.01–0.05 MB** |
| W3 自嵌 Regular+Fill 并只声明这 2 个 family | 2 个 TTF（若全量）或树摇后子集 | 937,888（全量） | 374,932（全量） | **全量未摇 ≈ +0.37 MB；const 树摇后 ≈ +0.002 MB（< 0.05 MB）** |

**本机实测（`size-probe/`，arm64 release，Flutter 3.50.2）**：无图标基线 APK 13.0 MB；使用 `phosphor_icons 3.0.1` + 1 个 Regular（house）+ 1 个 Fill（check-circle）的 APK 13.8 MB（增量 0.8 MB）；包内字体文件：APK 内 6 个字体：Regular=852 B（树摇后）、Fill=876 B（树摇后）、Thin=535152 B、Light=536628 B、Bold=495308 B、Duotone=567808 B；字体条目压缩后合计 851,991 B；FontManifest 仍列出全部 6 个 family。

#### 4.2 tree-shaking 判断（针对 Flutter 3.50.2 本机行为）

- **`phosphor_flutter 2.1.0`：无法进入 tree-shaking 环节**——`extends IconData` 在 Flutter 3.50 编译期就报错（§2.1）。下面讨论的是同源 `phosphor_icons 3.0.1`/未来的直接 `IconData` 方案。
- **可以摇，但有前提**：`phosphor_icons 3.0.1` 每个图标是 `static const IconData`（`fontFamily`/`fontPackage` 为 const），类带 `@staticIconProvider`；`phosphor_flutter` 2.1.0 的 const 实例也满足旧机制。release 默认 `--tree-shake-icons`，Flutter 会从编译产物中收集 **const IconData**，按 family 调 `font-subset` 裁剪（本机工具源码：`flutter_tools/.../icon_tree_shaker.dart`，按 `recorded_uses` 收集；`--no-tree-shake-icons` 可关，debug 构建不启用）。
- **非常量 IconData 会直接让 release 构建失败**：`Avoid non-constant invocations of IconData or try ... --no-tree-shake-icons`。不要运行时拼 `IconData(codePoint, fontFamily: ...)`；不要把码点/图标名放进运行时 map 再构造；表必须是 const。
- **只 import 某个 weight 的类 ≠ 只打该 weight 字体**：本机 `icon_tree_shaker.dart` 的 `_getIconData` 只为“收集到 const 引用”的 family 建立 subset 数据；FontManifest 中没有任何 const 引用的 family 不会进 `_iconData`，**原样整包保留**（Flutter issue #191733：“Icon tree shaking ships unreferenced package icon fonts at full size”；同类问题也见于 `forui_phosphor` 的 #190902）。因此只用 Regular/Fill 时，Thin/Light/Bold/Duotone 仍各约 0.5 MB 进包，直到你引用它们每个至少 1 个 const 图标（guard）或改用本地只声明所需字体。
- **guard 思路**（若坚持用 `phosphor_icons`）：在某个不显示/零尺寸的组件里引用每个未用 weight 的 1 个 const 图标（如 `PhosphorIconsThin.acorn`、`PhosphorIconsLight.acorn`、`PhosphorIconsBold.acorn`），让 shaker 把它们裁到单个 glyph；但最干净仍是**自嵌且只声明 Regular/Fill**（§2.3）。
- **不要用动态 helper**：`phosphor_icons` README 明确 “Use the style classes for smaller font file size. The alternative syntax `PhosphorIcons.pencil(PhosphorIconsStyle.fill)` is not recommended as it prevents tree shaking.” 每个 `PhosphorIconsRegular.*`/`PhosphorIconsFill.*` 直接引用；`PhosphorIcon` 仅 duotone 需要（会引入 duotone 类型/映射，如只用 Regular/Fill 直接用 `Icon`/`PhosphorIcon` 均可，但别引用 `PhosphorIconsDuotone`）。
- **验证方法**：`flutter build apk --release --analyze-size`（或查看 build 产物 `FontManifest.json`/APK 内 `assets/flutter_assets/fonts/*.ttf` 实际大小）；release 构建日志会打印每个字体的 “Font asset ... was tree-shaken, reducing it from X to Y bytes”。

### 7. 110 个唯一 Material 图标 → Phosphor 映射表

规则：**默认 Regular**（Phosphor Regular 即描边风格）；**选中态 / 强调 / 状态徽标用 Fill**（表中备注）。颜色沿用 `colorScheme` 与 `AppSemanticColors`，不写死色值。所有建议名均已在 1512 全集中存在（**缺失 0**）；`icons.csv` 标记：✅ = 在 100 个精选图标中，— = 不在精选、取自 1512 全集（`name` 均存在）。
- 建议 unique Phosphor 名称 **89** 个；其中在 icons.csv 的 100 图标内：**27** 个被用到；**62** 个不在精选清单（清单见 §12）。
- `icons.csv` 实为 105 行数据 = **100 个图标 + 5 条风格/规范行**（第 101–105 行是 bold/academia/cyberpunk/web3 风格与 icon-context 规范，不是图标）；skill 的 `curatedValidatedCount` 也是 100。

#### 导航 · 时间 · 通用操作

| Material 图标 | 次数 | 建议 Phosphor | 精选？ | 码点 | 备注 / 跨语境 |
|---|---:|---|---|---|---|
| `chevron_right` | 8 | **`caret-right`** | —（全集） | `U+E13A` | 列表尾 / 下一周；前进 CTA 用 curated 的 arrow-right；选中/强调可用 Fill |
| `schedule_outlined` | 5 | **`clock`** | ✅ | `U+E19A` | 时间 / 排程 / 提醒时间（curated） |
| `add` | 4 | **`plus`** | ✅ | `U+E3D4` | FAB / 添加按钮（curated）；FAB 与强调按钮建议 Fill |
| `search` | 3 | **`magnifying-glass`** | ✅ | `U+E30C` | 搜索输入 / 搜索按钮（curated） |
| `refresh` | 2 | **`arrows-clockwise`** | ✅ | `U+E094` | 刷新天气（curated） |
| `refresh_rounded` | 2 | **`arrows-clockwise`** | ✅ | `U+E094` | 重试 / 刷新（curated） |
| `arrow_drop_down` | 1 | **`caret-down`** | ✅ | `U+E136` | 下拉 / 展开（curated）；展开态可用 caret-up |
| `arrow_forward_rounded` | 1 | **`arrow-right`** | ✅ | `U+E06C` | 下一步提示 / 前进（curated） |
| `chevron_left` | 1 | **`caret-left`** | —（全集） | `U+E138` | 上一周；显式返回按钮用 curated 的 arrow-left（系统返回不改） |
| `home_outlined` | 1 | **`house`** | ✅ | `U+E2C2` | 首页快速添加（curated） |
| `more_horiz_rounded` | 1 | **`dots-three`** | —（全集） | `U+E1FE` | 更多 / 右上角入口；圆点更接近 Material 语义 |

#### 天气与环境

| Material 图标 | 次数 | 建议 Phosphor | 精选？ | 码点 | 备注 / 跨语境 |
|---|---:|---|---|---|---|
| `ac_unit` | 3 | **`snowflake`** | —（全集） | `U+E5AA` | 雪 / 保暖层；外层用 coat-hanger；天气行雪用 cloud-snow（跨语义，见 §9） |
| `wb_sunny_outlined` | 3 | **`sun`** | —（全集） | `U+E472` | 晴；主色 / 天气强调色 |
| `cloud_outlined` | 2 | **`cloud`** | —（全集） | `U+E1AA` | 阴 / 和风天气（可选源） |
| `water_drop_outlined` | 2 | **`drop`** | —（全集） | `U+E210` | 降水百分比；毛毛雨/雨/阵雨在天气行用 cloud-rain |
| `air` | 1 | **`wind`** | —（全集） | `U+E5D2` | 风 / 风力 |
| `blur_on` | 1 | **`cloud-fog`** | —（全集） | `U+E53C` | 雾 |
| `cloud_off` | 1 | **`cloud-x`** | —（全集） | `U+EA96` | 天气获取失败；备选 cloud-slash |
| `cloud_off_outlined` | 1 | **`cloud-x`** | —（全集） | `U+EA96` | 首页天气错误卡（有重试） |
| `cloud_queue` | 1 | **`cloud`** | —（全集） | `U+E1AA` | 未识别天气兜底 |
| `hourglass_disabled` | 1 | **`hourglass-low`** | —（全集） | `U+E2B6` | 今日配额用尽；备选 prohibit |
| `thermostat_outlined` | 1 | **`thermometer`** | —（全集） | `U+E5C6` | 气温 / 体感 |
| `thunderstorm_outlined` | 1 | **`cloud-lightning`** | —（全集） | `U+E1B2` | 雷雨 |
| `verified_outlined` | 1 | **`seal-check`** | —（全集） | `U+E606` | 双源校验（成功徽标可用 Fill） |
| `wb_cloudy_outlined` | 1 | **`cloud-sun`** | —（全集） | `U+E540` | 多云 |

#### 穿搭 · 衣柜 · 洗衣

| Material 图标 | 次数 | 建议 Phosphor | 精选？ | 码点 | 备注 / 跨语境 |
|---|---:|---|---|---|---|
| `checkroom` | 10 | **`coat-hanger`** | —（全集） | `U+E7FE` | 衣柜入口 / 衣物行 / 空态；『上身』与『今天穿什么』用 t-shirt（跨语义，见 §9） |
| `local_laundry_service_outlined` | 6 | **`washing-machine`** | —（全集） | `U+EDE8` | 洗衣页 / 清洗中 / 洗衣服按钮 / 帮助 |
| `shopping_basket_outlined` | 6 | **`basket`** | —（全集） | `U+E964` | 脏衣篓入口 / 拖拽反馈 / 空态 / 帮助（跨语义，见 §9） |
| `do_not_step_outlined` | 4 | **`sneaker`** | —（全集） | `U+E80C` | 鞋 / 鞋柜；靴类可用 boot |
| `drag_indicator` | 4 | **`dots-six-vertical`** | —（全集） | `U+EAE2` | 拖拽手柄（6 点竖排）；备选 dots-six |
| `checkroom_outlined` | 3 | **`t-shirt`** | —（全集） | `U+E670` | 穿搭卡头 / 换装按钮 / 穿搭空态 |
| `inventory_2_outlined` | 3 | **`tray`** | —（全集） | `U+E4AA` | 缺件清单；拖回衣柜用 archive；备选 package（跨语义，见 §9） |
| `playlist_add` | 3 | **`list-plus`** | —（全集） | `U+E2F8` | 从常用清单添加 / 帮助 |
| `accessibility_new` | 2 | **`pants`** | —（全集） | `U+EC88` | 下装 / 裤子；比人形准确 |
| `dry_outlined` | 2 | **`wind`** | —（全集） | `U+E5D2` | 晾晒中 / 晾晒天数；与防风的 wind 语义共享 |
| `lightbulb_outline` | 2 | **`lightbulb`** | —（全集） | `U+E2DC` | 可选配件 / 使用贴士 |
| `watch` | 2 | **`watch`** | —（全集） | `U+E4E6` | 配件 / 饰品（参与保暖计算） |
| `autorenew` | 1 | **`arrows-clockwise`** | ✅ | `U+E094` | 换一套按钮（curated；与刷新同图标不同语义） |
| `dry_cleaning` | 1 | **`hoodie`** | —（全集） | `U+ECD0` | 薄外套 / 抓绒层；备选 coat-hanger |
| `remove_circle_outline` | 1 | **`minus-circle`** | —（全集） | `U+E32C` | 移除（实际归档）；备选 archive |
| `swap_horiz` | 1 | **`arrows-left-right`** | —（全集） | `U+E0A0` | 换一套后的提示条 |
| `thermostat` | 1 | **`thermometer-cold`** | —（全集） | `U+E5C8` | 秋裤 / 保暖层 |
| `timeline` | 1 | **`list-dashes`** | —（全集） | `U+E2F4` | 一天里的穿脱阶段；Phosphor 无 timeline |
| `wash_outlined` | 1 | **`washing-machine`** | —（全集） | `U+EDE8` | 一键洗衣服 / 帮助；与洗衣页同图标 |
| `wind_power` | 1 | **`wind`** | —（全集） | `U+E5D2` | 冲锋衣 / 风衣层（防风） |

#### 待办

| Material 图标 | 次数 | 建议 Phosphor | 精选？ | 码点 | 备注 / 跨语境 |
|---|---:|---|---|---|---|
| `checklist_rounded` | 5 | **`list-checks`** | —（全集） | `U+EADC` | 待办入口 / 清单 / 空态；AppBar 与卡头同图标 |
| `edit_outlined` | 5 | **`pencil-simple`** | ✅ | `U+E3B4` | 编辑待办 / 手动加课 / 编辑衣物（curated） |
| `event_outlined` | 3 | **`calendar-dot`** | —（全集） | `U+E7B2` | 截止日期（单个日期点） |
| `play_circle_outline` | 3 | **`play-circle`** | —（全集） | `U+E3D2` | 开始日期；设置『自启动』改用 power（跨语义，见 §9） |
| `close` | 2 | **`x`** | ✅ | `U+E4F6` | 关闭弹层 / 删掉校对行（curated） |
| `delete_outline` | 2 | **`trash`** | ✅ | `U+E4A6` | 删除待办 / 清除凭据（curated） |
| `event_busy_outlined` | 2 | **`calendar-x`** | —（全集） | `U+E10C` | 无截止 / 课表不在学期 |
| `add_task_outlined` | 1 | **`list-plus`** | —（全集） | `U+E2F8` | 快速添加待办输入框前缀 |
| `check_box_outlined` | 1 | **`check-square`** | —（全集） | `U+E186` | 勾选完成；已勾选用 Fill（选中态） |
| `today_outlined` | 1 | **`calendar-dot`** | —（全集） | `U+E7B2` | 今日 / 截止今天 |

#### 专注

| Material 图标 | 次数 | 建议 Phosphor | 精选？ | 码点 | 备注 / 跨语境 |
|---|---:|---|---|---|---|
| `notifications_active_outlined` | 6 | **`bell-ringing`** | —（全集） | `U+E5E8` | 到点提醒 / 通知权限 / 每日提醒；开启状态可用 Fill |
| `timer_outlined` | 5 | **`timer`** | —（全集） | `U+E492` | 专注 / 计时 / 晾晒倒计时；与 clock 分工 |
| `local_fire_department_outlined` | 2 | **`fire`** | —（全集） | `U+E242` | 今日专注统计 / 连续专注 |
| `notifications_outlined` | 2 | **`bell`** | ✅ | `U+E0CE` | 通知权限 / 提醒贴士（curated） |
| `play_arrow_rounded` | 2 | **`play`** | ✅ | `U+E3D0` | 开始 / 继续；主按钮建议 Fill（curated） |
| `restart_alt_rounded` | 2 | **`arrow-counter-clockwise`** | ✅ | `U+E038` | 重置（curated） |
| `skip_next_rounded` | 2 | **`skip-forward`** | —（全集） | `U+E5A6` | 跳过休息 |
| `tune_rounded` | 2 | **`sliders-horizontal`** | —（全集） | `U+E434` | 时长设置 / 调整 |
| `center_focus_strong_outlined` | 1 | **`target`** | —（全集） | `U+E47C` | 专注中；Phosphor 无 center-focus，target 表聚焦 |
| `coffee_outlined` | 1 | **`coffee`** | —（全集） | `U+E1C2` | 休息中 |
| `info_outline_rounded` | 1 | **`warning`** | ✅ | `U+E4E0` | 『未授予精确闹钟』警告条；按原语义保留 info 也可，但建议 warning + warning 色 |
| `logout_rounded` | 1 | **`sign-out`** | ✅ | `U+E42A` | 离开页面会结束专注（curated 的 sign-out） |
| `notifications_off_outlined` | 1 | **`bell-slash`** | —（全集） | `U+E0D4` | 通知权限未开 |
| `pause_circle_outline` | 1 | **`pause-circle`** | —（全集） | `U+E3A0` | 暂停状态；状态强调用 Fill |
| `pause_rounded` | 1 | **`pause`** | ✅ | `U+E39E` | 暂停；主按钮建议 Fill（curated） |
| `play_circle_outline_rounded` | 1 | **`play-circle`** | —（全集） | `U+E3D2` | 帮助条目『开始专注』 |
| `volume_off_outlined` | 1 | **`speaker-slash`** | —（全集） | `U+E45A` | 通知渠道静音 / 关闭 |

#### 课表

| Material 图标 | 次数 | 建议 Phosphor | 精选？ | 码点 | 备注 / 跨语境 |
|---|---:|---|---|---|---|
| `calendar_month_outlined` | 6 | **`calendar-dots`** | —（全集） | `U+E7B4` | 课表 / 日历 / 空态；通用备选 curated 的 calendar，空态可用 calendar-blank |
| `upload_file_outlined` | 5 | **`upload-simple`** | ✅ | `U+E4C0` | 导入课表（curated）；文件导入项可用 file-arrow-up |
| `check` | 2 | **`check`** | ✅ | `U+E182` | 周次 / 未排课选中（curated；选中态用 Fill） |
| `edit_calendar_outlined` | 2 | **`calendar-plus`** | —（全集） | `U+E714` | 学期设置（设定开学日 / 周数）；也可退用 pencil-simple |
| `photo_library_outlined` | 2 | **`images`** | —（全集） | `U+E836` | 从截图导入（OCR）/ 相册 |
| `school_outlined` | 2 | **`graduation-cap`** | —（全集） | `U+E62C` | 体育课 / 学校 |
| `date_range_outlined` | 1 | **`calendar-dots`** | —（全集） | `U+E7B4` | 学期 / 周次范围；备选 calendar |
| `delete_sweep_outlined` | 1 | **`trash`** | ✅ | `U+E4A6` | 清空课表（属于危险操作，配 danger 色） |
| `directions_run` | 1 | **`person-simple-run`** | —（全集） | `U+E730` | 课表块里的体育课标记（11px） |
| `event_available_outlined` | 1 | **`calendar-check`** | —（全集） | `U+E712` | 按课表自动判断体育课 / 已排期 |
| `fact_check_outlined` | 1 | **`checks`** | —（全集） | `U+E53A` | 先校对再保存 / 帮助 |
| `warning_amber_rounded` | 1 | **`warning`** | ✅ | `U+E4E0` | 校对警告（curated；配 warning 色） |

#### 设置 · 帮助 · 引导 · 定位

| Material 图标 | 次数 | 建议 Phosphor | 精选？ | 码点 | 备注 / 跨语境 |
|---|---:|---|---|---|---|
| `location_on_outlined` | 3 | **`map-pin`** | ✅ | `U+E316` | 城市 / 定位贴士（curated） |
| `add_circle_outline_rounded` | 2 | **`plus-circle`** | —（全集） | `U+E3D6` | 帮助条目『添加待办 / 添加衣服』 |
| `auto_awesome_outlined` | 2 | **`sparkle`** | —（全集） | `U+E6A2` | 新手引导 / 第一次用（帮助中心） |
| `help_outline` | 2 | **`question`** | —（全集） | `U+E3E8` | 帮助 / 暂无数据；question 为圆圈问号，最贴近 help_outline |
| `help_outline_rounded` | 2 | **`question`** | —（全集） | `U+E3E8` | 页面右上角『?』帮助入口（Regular；激活/强调用 Fill） |
| `location_city_outlined` | 2 | **`buildings`** | —（全集） | `U+E102` | 城市 / 城市搜索结果；备选 city |
| `my_location` | 2 | **`crosshair`** | —（全集） | `U+E1D6` | 使用当前位置 / 定位 |
| `vpn_key_outlined` | 2 | **`key`** | ✅ | `U+E2D6` | 和风 Key（curated） |
| `wifi_tethering` | 2 | **`plugs-connected`** | —（全集） | `U+EB5A` | 测试连接 / 和风源校验 |
| `alarm_on_outlined` | 1 | **`alarm`** | —（全集） | `U+E006` | 精确闹钟 |
| `battery_saver_outlined` | 1 | **`battery-charging`** | —（全集） | `U+E0BA` | 电池优化白名单 |
| `list_alt_outlined` | 1 | **`list-bullets`** | ✅ | `U+E2F2` | 按时间分组列表（curated 的 list-bullets） |
| `my_location_outlined` | 1 | **`crosshair`** | —（全集） | `U+E1D6` | 试衣间『定位』部位标签 |
| `settings_outlined` | 1 | **`gear`** | ✅ | `U+E270` | 设置入口 / AppBar（curated） |
| `touch_app_outlined` | 1 | **`hand-tap`** | —（全集） | `U+EC90` | 长按换装 / 拖拽手势帮助 |

#### 状态 · 反馈 · 空态 · 锁定

| Material 图标 | 次数 | 建议 Phosphor | 精选？ | 码点 | 备注 / 跨语境 |
|---|---:|---|---|---|---|
| `info_outline` | 6 | **`info`** | ✅ | `U+E2CE` | 信息 / 说明 / 中性 SnackBar（curated） |
| `error_outline` | 5 | **`warning-circle`** | ✅ | `U+E4E2` | 通用错误/警告；SnackBar warning 用 warning，danger 用 x-circle（跨语义，见 §9） |
| `error_outline_rounded` | 3 | **`warning-circle`** | ✅ | `U+E4E2` | 表单校验 / 加载失败；失败态也可用 x-circle |
| `check_circle_outline` | 2 | **`check-circle`** | ✅ | `U+E184` | 成功（curated；SnackBar 成功建议 Fill） |
| `lock` | 2 | **`lock`** | ✅ | `U+E2FA` | 已锁定（curated；锁定态用 Fill，解锁用 lock-open） |
| `lock_outline` | 2 | **`lock`** | ✅ | `U+E2FA` | 锁定提示 / 试衣间锁定提示（Regular 即描边；强调用 Fill） |
| `check_circle_outline_rounded` | 1 | **`check-circle`** | ✅ | `U+E184` | 连接成功 / 引导完成（成功色；可用 Fill） |
| `location_off_outlined` | 1 | **`map-pin`** | ✅ | `U+E316` | 未选城市空态；Phosphor 无 map-pin-slash，配文案即可 |
| `lock_open` | 1 | **`lock-open`** | ✅ | `U+E306` | 未锁定 / 解锁（curated） |
| `lock_outline_rounded` | 1 | **`lock`** | ✅ | `U+E2FA` | 帮助 FAQ / 锁定说明 |
| `search_off_outlined` | 1 | **`magnifying-glass`** | ✅ | `U+E30C` | 城市搜索无结果；Phosphor 无 search-off，配文案即可 |

### 8. 场景速查（覆盖导航/AppBar、天气、穿搭、待办、专注、课表、衣柜、洗衣、设置、帮助/引导、状态、空态、按钮）

| 场景 | 现用 → 建议（默认 Regular；注明的用 Fill） |
|---|---|
| AppBar · 首页 | 衣柜 `checkroom`→`coat-hanger`；刷新 `refresh`→`arrows-clockwise`；待办 `checklist_rounded`→`list-checks`；设置 `settings_outlined`→`gear`；帮助 `help_outline_rounded`→`question`。均为 22–24px、`onSurface`/`onSurfaceVariant`，不填色。 |
| AppBar · 二级页 | 课表：导入 `upload-simple`、清空 `trash`（danger 色）、帮助 `question`；待办/衣柜/洗衣/专注：右侧仅 `question`；设置页底部保存按钮文字不改。 |
| 返回 / 前进 / 展开 | 返回 `arrow-left`（curated；系统返回不变）；上一周 `caret-left`；下一周 `caret-right`；前进 CTA `arrow-right`（curated）；下拉/展开 `caret-down`（curated）；折叠 `caret-up`；更多 `dots-three`。 |
| 天气 · 现象 | 晴 `sun`；多云 `cloud-sun`；阴 `cloud`；雾 `cloud-fog`；毛毛雨/雨/阵雨 `cloud-rain`；雪 `cloud-snow`；雷雨 `cloud-lightning`；未知 `cloud`。16px，`primary` 或 `onSurfaceVariant`。 |
| 天气 · 指标与状态 | 风 `wind`；降水 `drop`；气温 `thermometer`；双源校验 `seal-check`（成功色，可 Fill）；单源 `info`；配额用尽 `hourglass-low`；获取失败 `cloud-x`；无数据 `question`；高温/低温警告 `warning`；刷新 `arrows-clockwise`。 |
| 穿搭卡 | 卡头/换装/穿搭空态 `t-shirt`；上身 `t-shirt`；外层 `coat-hanger`；下装 `pants`；鞋 `sneaker`；配件 `watch`；可选 `lightbulb`；锁定 `lock`（锁定态 Fill）/解锁 `lock-open`；换一套 `arrows-clockwise`；拖拽 `dots-six-vertical`；脏衣篓 `basket`；缺件 `tray`；穿脱时间轴 `list-dashes`；提示/警告 `warning`/`info`。 |
| 待办 | 入口/清单/空态 `list-checks`；FAB `plus`（Fill 强调）；快速添加 `list-plus`；截止 `calendar-dot`；无截止/不在学期 `calendar-x`；开始 `play-circle`；勾选 `check-square`（已勾选 Fill）；编辑 `pencil-simple`；删除 `trash`；关闭 `x`；加载失败 `warning-circle`；重试 `arrows-clockwise`。 |
| 专注 | 入口/计时 `timer`；开始/继续 `play`（主按钮 Fill）；暂停 `pause`（Fill）；暂停态 `pause-circle`（Fill）；重置 `arrow-counter-clockwise`；跳过休息 `skip-forward`；专注中 `target`；休息 `coffee`；统计 `fire`（info 色）；时长 `sliders-horizontal`；提醒 `bell-ringing`；通知未开 `bell-slash`；渠道静音 `speaker-slash`；精确闹钟警告 `warning`；离开结束 `sign-out`。 |
| 课表 | 日历/空态 `calendar-dots`（空态可 `calendar-blank`）；导入 `upload-simple`（文件项 `file-arrow-up`）；清空 `trash`；学期设置 `calendar-plus`；周次/学期 `calendar-dots`；体育课自动 `calendar-check`；体育课/学校 `graduation-cap`；截图导入 `images`；课表块 PE 标记 `person-simple-run`；校对 `checks`；校对警告 `warning`；周次选中 `check`（Fill）。 |
| 衣柜 / 洗衣 | 衣柜页/空态/入口 `coat-hanger`；衣物行（按角色）`t-shirt`/`snowflake`/`wind`/`hoodie`/`pants`/`thermometer-cold`/`watch`；鞋 `sneaker`；洗衣/清洗中/洗衣服 `washing-machine`；晾晒 `wind`；脏衣篓 `basket`；移除 `minus-circle`（语义是归档，可用 `archive`）；从清单添加 `list-plus`；添加 `plus`；编辑 `pencil-simple`。 |
| 设置 | 城市 `map-pin`；定位 `crosshair`；搜索 `magnifying-glass`；课表 `calendar-dots`；学期 `calendar-plus`；通知 `bell`/`bell-ringing`；精确闹钟 `alarm`；电池优化 `battery-charging`；自启动 `power`；测试连接 `plugs-connected`；和风 Key `key`；帮助 `question`；新手引导 `sparkle`；每日提醒 `bell-ringing`；删除凭据 `trash`。 |
| 帮助 / 引导 | 帮助入口/帮助中心 `question`（Regular；打开/强调可 Fill）；新手引导 `sparkle`；长按/拖拽提示 `hand-tap`；首页快速添加 `house`；分组列表 `list-bullets`；添加待办/衣服 `plus-circle`；使用贴士 `lightbulb`；退出/结束专注 `sign-out`；编辑 `pencil-simple`；Key `key`；提醒 `bell-ringing`；锁定 `lock`；刷新 `arrows-clockwise`。 |
| 状态语义 | 成功 `check-circle`（Fill 用于 SnackBar/完成徽标）；警告 `warning`（curated）；危险/失败 `x-circle`（Fill）；信息 `info`（curated）；中性 SnackBar `info`；锁定 `lock`（Fill）；日历 `calendar-dots`/`calendar-dot`/`calendar-x`/`calendar-check`；时间 `clock`/`timer`；铃铛 `bell`/`bell-ringing`/`bell-slash`；搜索 `magnifying-glass`；关闭 `x`；返回 `arrow-left`；前进 `arrow-right`；添加 `plus`；编辑 `pencil-simple`；删除 `trash`；完成 `check`/`check-circle`；展开 `caret-down`。颜色：`check-circle→success`、`warning→warning`、`x-circle/warning-circle→danger`、`info→info`、`lock→primary`；见 §9/§10。 |
| 空态（集中） | 首页无城市 `map-pin`；天气失败 `cloud-x`；无数据 `question`；配额 `hourglass-low`；穿搭不可用 `coat-hanger`；待办空 `list-checks`；待办加载失败 `warning-circle`；课表空 `calendar-dots`（可 `calendar-blank`）；不在学期 `calendar-x`；脏衣篓空 `basket`；衣柜空 `coat-hanger`；城市搜索无结果 `magnifying-glass`；启动失败 `warning-circle`。空态圆底 44/56 保持，图标 22/26；用 `onSurfaceVariant`。 |
| 按钮 / FAB | FAB `plus`（建议 Fill）；主按钮（开始/暂停）`play`/`pause`（Fill）；次按钮图标 Regular：`pencil-simple`、`trash`（danger foreground）、`arrows-clockwise`、`play-circle`、`upload-simple`、`images`；文本按钮 `arrow-right` 用于 nextHint（14px，primary）；SnackBar 语义图标建议 Fill、18px。不要给图标外加描边/发光。 |

### 9. 关键跨语义复用提醒（同一个 Material 图标被多处复用，必须按语境拆）

| 现用 Material | 出现 | 语义冲突 / 建议拆分 |
|---|---:|---|
| `checkroom`（10） | 衣柜 AppBar、衣柜页/空态、衣物行、帮助『今天穿什么』/『衣柜』、洗衣衣物行、完身『上身』 | **衣柜/衣物 → `coat-hanger`**；**『上身』/『今天穿什么』→ `t-shirt`**；不要 10 处都填 `coat-hanger`，也不要用 `t-shirt` 表示整个衣柜。 |
| `checkroom_outlined`（3） | 穿搭卡头、换装按钮、穿搭空态 | 全部 `t-shirt`；与 `coat-hanger` 形成“穿衣 vs 衣柜”分工。 |
| `ac_unit`（3） | 天气『雪』、衣柜『羽绒/棉服』、穿搭明细『外层』 | 天气 → `cloud-snow`；保暖层 → `snowflake`；外层行 → `coat-hanger`。同一旧图标三种语义。 |
| `shopping_basket_outlined`（6） | 脏衣篓按钮/页/空态、帮助、衣柜菜单『放进脏衣篓』、拖拽反馈 | 统一 `basket`；**洗衣动作**用 `washing-machine`，不要混淆。空态 56px 可 `basket` + sunken 圆。 |
| `local_laundry_service_outlined`（6） + `wash_outlined`（1） | 洗衣页、清洗中分区、洗衣服按钮、帮助一键洗衣 | 全部 `washing-machine`；`dry_outlined` 晾晒用 `wind`，`dry_cleaning` 薄外套用 `hoodie`——三者不要都叫 wind。 |
| `error_outline`（5） | SnackBar warning/danger、天气警告条、启动失败 | warning 提示 → `warning`（琥珀）；danger SnackBar → `x-circle`（红）；一般错误/警告空态 → `warning-circle`（红/琥珀按 tone）。**不要再让 warning/danger 共用一个图标**。 |
| `notifications_active_outlined`（6） | 专注到点提醒、每日提醒、权限、帮助、提醒 FAQ | 全部 `bell-ringing`（提醒/开启）；普通通知权限 `bell`；未开/静音 `bell-slash`；帮助里“到点提醒”保持 `bell-ringing`。开启/强调可 Fill。 |
| `event_outlined` / `event_busy_outlined` / `event_available_outlined` / `today_outlined` | 待办截止、无截止、课表不在学期、课表自动体育课、今天 | 截止/今天 `calendar-dot`；无截止/不在学期 `calendar-x`；已排期/自动体育课 `calendar-check`；周次选中 `check`；学期设置 `calendar-plus`；通用日历/课表 `calendar-dots`。 |
| `inventory_2_outlined`（3） | 缺件清单、拖回衣柜反馈、试衣间缺件 | 缺件 → `tray`（空托盘）；拖回衣柜 → `archive`（收纳）；备选 `package`。 |
| `play_circle_outline`（3） | 待办开始日期、设置自启动、帮助开始专注 | 开始日期/开始专注 → `play-circle`；**自启动 → `power`**（更准确）。 |
| `timer_outlined`（5） vs `schedule_outlined`（5） | 专注计时/晾晒倒计时 vs 时间/排程/提醒/天气徽标 | 计时/倒计时 → `timer`；时间/排程 → `clock`（curated）。不要都映射到 `timer`。 |
| `checkroom` AppBar 与 `refresh` 等 | 首页 AppBar 4 入口 + 帮助『右上角入口』 | 换图标后 AppBar 仍保持 4 个 `IconButton`（测试契约）；帮助入口仍是非 `IconButton` 的 `AppHelpButton`。 |
| `lock` / `lock_outline` / `lock_outline_rounded` / `lock_open` | 穿搭锁定按钮（锁/解锁切换）、人形锁徽标、试衣间锁定徽标/提示、帮助 FAQ | 统一 `lock`（Regular 即描边）；**锁定态/徽标用 Fill**；解锁态用 `lock-open`；不要给 lock 再配 `lock-simple` 造成两套。 |
| `calendar` 家族 | 课表、待办、设置、帮助、天气徽标 | 用 `calendar-dots`（通用/课表）、`calendar-dot`（截止/今天）、`calendar-x`（取消/不在学期/无截止）、`calendar-check`（已排期）、`calendar-plus`（新增学期/设置）；curated 的 `calendar` 可作通用备选。 |

其它语义保持：`bell` 系列→铃铛；`map-pin`→地点；`key`→和风 Key；`lock`→锁定；`trash`→删除（`delete_sweep` 清空也是 trash，但配 danger 色）；`pencil-simple`→编辑；`plus`→添加；`x`→关闭；`caret-*`→展开/前后；`arrow-left/right`→返回/前进。

### 10. 权重与颜色策略（建议 W3 统一）

- **Regular（默认）**：导航、AppBar、列表/设置行、按钮、正文旁图标、帮助条目、空态（16–24 px）。Phosphor Regular 本身就是描边；不要再叠加 Material 的 `_outlined` 变体概念。
- **Fill（强调 / 选中 / 状态）**：选中 tab / 当前导航项、已勾选 `check-square`、已锁定 `lock`、已开启提醒 `bell-ringing`、成功 `check-circle`、危险/失败 `x-circle`、警告 `warning`、SnackBar 语义图标、主操作 FAB `plus`、主按钮 `play`/`pause`、完成态/徽标。Fill 只应在“状态确实被强调”的地方出现，不要整页 Fill。
- **尺寸**：沿用 `AppSizes.iconSm=16`、`iconMd=20`、`iconLg=24`；AppBar 22–24；按钮内 18–20；空态 22/26；页脚/徽标 11–14。Phosphor 的视觉重量比 Material 略轻，若 16px 看起来偏细，可升到 18 或在该处用 Bold/Fill，而不是加粗描边。
- **颜色**（沿用令牌，不写死）：普通图标 `colorScheme.onSurfaceVariant` 或 `onSurface`；激活/链接/主操作 `colorScheme.primary`；锁定/选中 `primary`（容器内用 `onPrimaryContainer`）；成功 `AppSemanticColors.success`；警告 `warning`；危险/失败 `danger`；信息 `info`；SnackBar 反色底用 `onInverseSurface`，语义图标用 `isDark ? AppSemanticColors.light : AppSemanticColors.dark` 的对应色（与现状 `app_snack_bar.dart` 一致）。
- **Fill 与语义色搭配**：`check-circle`→success，`warning`/`warning-circle`→warning 或 danger（按场景），`x-circle`→danger，`info`→info，`lock`→primary，`fire`→info（今日统计容器），`bell-ringing`→primary/warning。

### 11. 测试 / 规范影响（W3 已处理；执行结果见 §0；以下为 W1 预研）

> 已在 W3 执行：`test/` 27 条授权断言改为 Phosphor 常量；新增 `phosphor_icons_test` 7 条守卫（含无 `Icons.`、无三方包、字体与 MIT）；`DESIGN.md` 图标段已随 R23 更新。以下保留 W1 预研记录。

- `test/` 中 `Icons.*` 共 **48 处、21 个唯一图标名**；`find.byIcon` / `find.byType(Icon...)` 相关 26 处。换图标后这些断言/查找会失效，需同步（或改为 `find.byKey`/语义查找）。
- 现有测试契约：首页 AppBar 恰 4 个 `IconButton`（+ 非 `IconButton` 的 `AppHelpButton`）；课表 AppBar 恰 2 个 `IconButton`；帮助入口 `AppHelpButton` 不可改成 `IconButton`；保留 Key（如 `app-help-button`、`home-todo-button`、FAB key）。
- `DESIGN.md` 第 64 行“图标：`Icons.*_outlined` 系为主…不引第三方图标包”需随 W3 更新为 Phosphor 规范；`docs/` 中的截图/说明如有旧图标需同步。
- `AppSizes`/`AppSpacing`/`AppRadius` 不动；图标尺寸沿用 `AppSizes`；不新增 `IconTheme` 全局包裹（避免影响 Material Icons 其他残留处）。

### 12. 精选清单（icons.csv）覆盖情况

- 本审计建议共 89 个 unique Phosphor 名称：**27 个在 icons.csv 的 100 个图标内**，**62 个不在**（均来自 1512 全集且 `name` 存在）。
- **在精选内（被用到）**：`arrow-counter-clockwise`, `arrow-right`, `arrows-clockwise`, `bell`, `caret-down`, `check`, `check-circle`, `clock`, `gear`, `house`, `info`, `key`, `list-bullets`, `lock`, `lock-open`, `magnifying-glass`, `map-pin`, `pause`, `pencil-simple`, `play`, `plus`, `sign-out`, `trash`, `upload-simple`, `warning`, `warning-circle`, `x`
- **不在精选（取自全集）**：`alarm`, `arrows-left-right`, `basket`, `battery-charging`, `bell-ringing`, `bell-slash`, `buildings`, `calendar-check`, `calendar-dot`, `calendar-dots`, `calendar-plus`, `calendar-x`, `caret-left`, `caret-right`, `check-square`, `checks`, `cloud`, `cloud-fog`, `cloud-lightning`, `cloud-sun`, `cloud-x`, `coat-hanger`, `coffee`, `crosshair`, `dots-six-vertical`, `dots-three`, `drop`, `fire`, `graduation-cap`, `hand-tap`, `hoodie`, `hourglass-low`, `images`, `lightbulb`, `list-checks`, `list-dashes`, `list-plus`, `minus-circle`, `pants`, `pause-circle`, `person-simple-run`, `play-circle`, `plugs-connected`, `plus-circle`, `question`, `seal-check`, `skip-forward`, `sliders-horizontal`, `sneaker`, `snowflake`, `sparkle`, `speaker-slash`, `sun`, `t-shirt`, `target`, `thermometer`, `thermometer-cold`, `timer`, `tray`, `washing-machine`, `watch`, `wind`

> 说明：icons.csv 中 105 行 = 100 图标 + 5 条风格/规范（`bold-typography-icon-system`、`cyberpunk-icon-system`、`academia-icon-system`、`web3-bitcoin-icon-system`、`icon-context-accessibility`）；上表按 100 图标判断。未在精选内的图标并不代表质量差；它们多数是为本项目语义专门挑选（如 `washing-machine`、`coat-hanger`、`bell-ringing`、`calendar-dots`），但若团队要求“只用精选”，替代方案见各备注（如 `clock`、`house`、`gear`、`arrow-*`、`check*`、`x-circle`、`info`、`lock`、`map-pin`、`key`、`sign-out`、`bell`）。
