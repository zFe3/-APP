# UI UX Pro Max（设计参考 skill）留档子集

- 来源仓库：https://github.com/nextlevelbuilder/ui-ux-pro-max-skill （MIT，Copyright 2024 Next Level Builder，见同目录 `LICENSE`）
- 克隆 commit：`8b5fb8cac306bca82d2842e99231f3ff561955ef`（`2026-12-23 14:04:49 +0700`，`fix(threejs): subtract the canvas offset in pointer-to-NDC snippets (#722)`）
- skill 版本：`ui-ux-pro-max` `2.15.0`（`skill.json`）；数据：`@phosphor-icons/core` 2.1.1（`data/phosphor-icons-upstream.json`，1,512 图标）
- 克隆日期：2026-12-23；本地只读参考位置：`E:\dev\_tools\ui-ux-pro-max-skill`（不在仓库内）
- R23 W1 用途：生成 3 套候选设计系统的风格/色板/字体/图标/UX 依据（见 `docs/ui/r23-candidates.md`）。
- 本目录只放**实际用到的**脚本/数据/参考 + LICENSE（19 文件，约 1.57 MB）；未拷 Web/Tailwind/CSS 组件代码、GA 字体文件/Google Fonts 清单、`--preview` 模板、`tests/`、`.git/`、仓库截图。
- 复跑示例（在本目录下）：
  - `python scripts/search.py "warm paper diary journal student planner app" --design-system --json`
  - `python scripts/search.py "fresh campus morning routine student productivity app" --design-system --json`
  - `python scripts/search.py "swiss modernism academic blue student calendar dashboard" --design-system --json --density 7`
  - 分域：`--domain style|color|typography|icons|ux`；Flutter：`--stack flutter`
  - 注意：`--design-system` 下 `--stack flutter` 会被忽略（stderr 提示），Flutter 准则需单独 `--stack flutter` 查询；未使用 `--persist`/`--preview`（会写文件）。
- 取舍：仅取设计系统/准则作为参考与生成器；**未**把 Web 组件、Tailwind/CSS、Google Fonts 下载或任何联网字体引入 App。正式落地以 `docs/ui/r23-candidates.md` 的收敛 token 为准（skill 原始输出直接照搬会与 Flutter/Android、中文系统字体、现有结构冲突）。
- 数据版本注意：`phosphor-icons-upstream.json`（core 2.1.1）与 `phosphor_flutter` 2.1.0 的 1,512 个图标 name 全量一致，但有 9 个 codepoint 偏移（如 `question-mark`、`building-office` 等）；W3 换图标时以**包内** `codepoints` 为准，不照抄 skill 的 codepoint。
- License 文件：`LICENSE`（MIT，Next Level Builder）。
