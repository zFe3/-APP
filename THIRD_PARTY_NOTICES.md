# 第三方组件与数据来源（THIRD_PARTY_NOTICES）

本文件只列名称与许可类别（不列版本号）；具体条款以各组件包内 `LICENSE` 与发布元数据为准。除下列第三方内容外，本项目按根目录 [LICENSE](LICENSE)（Apache-2.0）提供；再分发时请同时保留 [NOTICE](NOTICE)。

## 框架与运行时

- **Flutter / Dart SDK** — BSD-3-Clause（含 Material Icons；SDK 附带的第三方组件按其各自许可）

## Dart / Flutter 依赖（`pubspec.yaml` / `pubspec.lock`）

- **MIT**：`drift`、`drift_flutter`、`sqlite3_flutter_libs`、`sqlite3`、`flutter_riverpod`、`riverpod`、`archive`、`excel`、`geolocator`、`workmanager`、`cupertino_icons`
- **BSD-3-Clause**：`go_router`、`path_provider`、`http`、`intl`、`image_picker`、`material_ui`、`flutter_local_notifications`、`flutter_secure_storage`、`flutter_lints`（开发依赖）
- **BSD-2-Clause**：`timezone`
- **Apache-2.0**：`paddle_ocr_native`（见其包内 `LICENSE` 与 `NOTICE`；其内嵌 PaddleOCR / PP-OCR 模型、ONNX Runtime、OpenCV 等第三方组件亦见该 `NOTICE`）
- **开发依赖**：`drift_dev`（MIT）、`build_runner`（BSD-3-Clause）；其余传递依赖见各包内 `LICENSE` / pub 发布元数据

## 字体与图标

- **UnipageIcons**（`assets/fonts/UnipageIcons.ttf`、`lib/app/icons/unipage_icons.dart`）— 本项目自绘原创，非第三方字体；声明见 `assets/fonts/UnipageIcons-LICENSE.txt`
- 历史版本曾使用 Phosphor 图标字体（MIT），已随图标迁移移除，不再随当前版本分发

## 数据与服务

- **Open-Meteo**（天气与地理编码数据）— CC BY 4.0，使用须署名 Open-Meteo.com；API 使用条款见 https://open-meteo.com/
- **和风天气（QWeather）** — 可选 BYOK 天气源，按和风开放平台条款与用户自有 Key 使用
- **BigDataCloud** — 逆地理编码服务，按 BigDataCloud 服务条款使用
- 上述数据 / 服务的许可与条款以其官网及发布元数据为准

## 设计参考文档（`docs/ui/skills/`）

- **skills 共享声明** — MIT（Copyright (c) 2026 Emil Kowalski，见 `docs/ui/skills/LICENSE`）
- **`ui-ux-pro-max/`** — MIT（Copyright (c) 2024 Next Level Builder，见 `docs/ui/skills/ui-ux-pro-max/LICENSE`）

> 如本文件与某组件包内 `LICENSE` 不一致，以该组件包内 `LICENSE` 与发布元数据为准。
