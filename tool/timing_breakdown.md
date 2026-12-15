# 课表导入耗时分解（R4 W1，真机 2026-12-15）

测量探针：`integration_test/timing_probe_test.dart`（只测不改，给 `TimetableImporter` 注入计时用的 `OcrEngine` 包装，并订阅 `scan` 已有的 `onProgress` 回调）。

- 设备：HBDYD21705202585（华为 PPA-AL20，Android 10，arm64-v8a）
- 命令：`flutter test integration_test/timing_probe_test.dart -d HBDYD21705202585 --reporter expanded --no-pub`
- 样本：`n04.jpg`（1220×2700，11 块）、`t1.jpg`（1260×2736，14 块）；**同一个进程里先 n04 后 t1**，所以 t1 的 `init` 已经是 0
- 原始日志：`E:\dev\_samples\probe_timing1.txt`
- 引擎参数与生产 `lib/domain/timetable/ocr_engine.dart:57-67` 完全一致

## 各段对应 `lib/domain/timetable/timetable_importer.dart` 的行号

| 段 | 行号 | 说明 |
| --- | --- | --- |
| 引擎首次 init | `:65`（阶段开始）→ `:78` 的 `_engine.recognize` 内部 → `ocr_engine.dart:74-78` | `PaddleOcr.init` 加载 9.9 MB det + 21.2 MB rec 模型 |
| 整图预处理（decode + toByteData + encodePng） | `:66`、`:71`、`:77` | 1260×2736 的图 PNG 编码一次就要 ~0.9–1.7 s |
| 整图 recognize（det + rec） | `:78` | 输出 87–92 个词框，网格全靠它 |
| 网格 / 列 / 切块 / 作息 | `:82-130` | `GridGeometry.detect`、`columnsFromBlocks`（仅推断列时）、`CellSegmenter.detect`、`detectPeriodTimes` |
| 每块裁剪预处理（`cropToPng`：放大 + `enhanceForOcr` + 留白 + PNG 编码） | `:135`（定义 `:242-303`、`enhanceForOcr` `:307-365`） | 另有 `:138` 写文件 |
| 每块 recognize | `:139` | 逐块调用，每次还要 det 一遍 |
| 每块解析（`OcrEngine.sortLines` + `_parser.parse` + `spanFor`） | `:140-149` | 包含在「每块 total − recognize」里 |
| 补认（课名为空时 `scale: 4` 再认一次） | `:152-175` | 单独列出 |
| 合并 / 统一 / 清洗 | `:182-202` | 纯 Dart，几十毫秒 |
| 落库（`ScheduleRepository.replaceAll`） | `timetable_page.dart:322-324` | 不在 `scan` 内，探针用内存库量 |

## n04（11 块，冷启动第一次导入）总 25 739 ms

| 段 | 耗时 | 占比 |
| --- | ---: | ---: |
| 引擎 init | 848 ms | 3.3% |
| 整图预处理（decode + encodePng） | 1 717 ms | 6.7% |
| 整图 OCR（wall 8 487，扣 init 后 7 639；native det 2 054 + rec 6 091） | 8 487 ms | 33.0% |
| 网格 / 切块 / 作息 | 263 ms | 1.0% |
| 逐块合计（11 块） | 15 207 ms | 59.1% |
| 　其中 10 块正常：每块 1 106–1 246 ms | 11 346 ms | |
| 　其中地块 5（0 个词框 → 补认一次）：660 + 2 116 ms | 3 861 ms | |
| 合并 / 解析 / 清洗 | 57 ms | 0.2% |
| `replaceAll` 落库（内存库） | 399 ms | 不在 scan 内 |

每块正常耗时 ≈ **0.28 s 预处理 + 0.85 s 识别**；识别里 det ≈ 0.60 s、rec ≈ 0.22 s。
补认那一块：原图 crop 的 det 643 ms 一个词框都没有，改用 `scale: 4` 重认 det 1 820 ms + rec 231 ms。

## t1（14 块，同进程第二次导入）总 38 010 ms

| 段 | 耗时 | 占比 |
| --- | ---: | ---: |
| 引擎 init | **0 ms**（已在本进程 init 过） | 0% |
| 整图预处理 | 893 ms | 2.3% |
| 整图 OCR（wall 8 287；native det 1 917 + rec 6 118） | 8 287 ms | 21.8% |
| 网格 / 切块 / 作息 | 269 ms | 0.7% |
| 逐块合计（14 块） | 28 532 ms | 75.1% |
| 　其中 10 块正常：每块 0 737–2 020 ms（长块更贵） | 14 065 ms | |
| 　其中 4 块触发了补认（块 5、7、10、11）合计 | 14 467 ms | |
| 　　补认本身 recognize：1 916 + 1 907 + 1 407 + 1 778 | 7 008 ms | |
| 合并 / 解析 / 清洗 | 29 ms | 0.1% |
| `replaceAll` 落库（内存库） | 32 ms | 不在 scan 内 |

## 结论（直接回答计划里要的「8.8 秒 = ?」）

1. **`正在准备识别引擎` 那个阶段不是 8.8 秒的 init**：真正 init 只有 **0.85 秒**；
   8.8 秒里另外约 **1.7 秒**是整图 decode + PNG 编码、约 **7.6 秒**是整图 det 2.0 + rec 6.1。
   → W2 引擎复用的真实收益是每张 **约 0.85 秒**（冷启动第一次才有），不是 8–9 秒。
2. **单张慢的主因是逐块 OCR**：t1 14 块 × 约 1.3 秒 ≈ 19 秒，再加 4 次补认约 7 秒；
   n04 11 块 ≈ 11.3 秒 + 1 次补认 3.9 秒。
3. **每块 ~1 秒 = 约 0.28 秒预处理（放大 2x + enhance + 留白 + PNG） + 约 0.85 秒识别（det 占大头）**。
   预处理里 det 前的 `cropToPng` 只占约四分之一到三分之一。
4. 无星期表头/推断列的图（n04 等）走 `columnsFromBlocks` 也只有 263 ms，不是瓶颈。
5. 结论用于 R4 W2/W3 判定：
   - 目标「冷启动 ≤15 秒 / 同进程 ≤10 秒」**不可能靠 W2 引擎复用达到**（最多省 0.85 秒）；
   - 真正的杠杆是逐块数量与逐块 det（含 4 次补认），但改切块/补认/引擎参数都不在本轮允许范围内。
