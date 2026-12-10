# AGENTS.md — MeetBooks v2 (鸡 book 失) Release v4.0

## 核心架构与规范
- **四语全局切换**: 支持 `한국어 (ko)`、`简体中文 (zh)`、`English (en)`、`日本語 (ja)` 实时全局切换（`lib/l10n/app_strings.dart`）。
- **离线优先 + 本地持久化**: 使用 `shared_preferences` 作为手机端主数据库，断网或脱离电脑端 `json-server` 依然 100% 流畅运行。
- **真实 EPUB / PDF 解析**: `lib/services/book_importer.dart` 通过 `file_picker` + `archive` + `syncfusion_flutter_pdf` 原生解析本地 `.epub` / `.pdf` / `.txt` 英文书籍。
- **统一小鸡视觉规范**: `UnifiedChickPainter` 与 `ChickSliderThumbShape` 保证全身姿态与滑块旋钮头部比例完全一致。
