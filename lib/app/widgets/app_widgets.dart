/// R20 通用 UI 组件统一出口（`import '../../app/widgets/app_widgets.dart';`）。
///
/// - `AppCard` / `SectionHeader` / `EmptyState` / `AppBadge` / `AppSnackBar` / `AppBottomSheet`
/// - `AppHelpButton`（页面右上角「?」帮助入口，R21）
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
export 'app_section_header.dart';
export 'app_snack_bar.dart';
