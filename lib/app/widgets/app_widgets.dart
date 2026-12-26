/// R20 通用 UI 组件统一出口（`import '../../app/widgets/app_widgets.dart';`）。
///
/// - `AppCard` / `SectionHeader` / `EmptyState` / `AppBadge` / `AppSnackBar` / `AppBottomSheet`
/// - `AppHelpButton`（页面左侧「?」帮助入口，R21；R26 起由 `AppPageAppBar` 统一放左侧）
/// - `AppPageAppBar`（7 个有帮助页的统一 AppBar：`?` 在左、二级页返回键在 `?` 左侧、
///   操作按钮在右，R26 W3）
/// - `PressScale` / `AppReveal` / `AppStateChange` / `AppStagger`（动效组装件）
///
/// 设计规则见根目录 `DESIGN.md` 与 `docs/ui/motion-decisions.md`。
library;

export 'app_badge.dart';
export 'app_bottom_sheet.dart';
export 'app_card.dart';
export 'app_empty_state.dart';
export 'app_help_button.dart';
export 'app_motion.dart';
export 'app_page_app_bar.dart';
export 'app_section_header.dart';
export 'app_snack_bar.dart';
