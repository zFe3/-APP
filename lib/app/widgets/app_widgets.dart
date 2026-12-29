/// R28 阶段二 2B 通用 UI 组件统一出口（`import '../../app/widgets/app_widgets.dart';`）。
///
/// Mochi 组件（新代码优先）：
/// - `MochiGroupCard`（26dp 白卡，无阴影无描边）
/// - `MochiListSection` / `MochiListRow`（52dp 行、28dp 图标块、分隔线内缩）
/// - `MochiIconBlock`（28dp / 6.25；48dp 软色 hero）
/// - `MochiLargeTitle` / `MochiLargeTitlePage`（32/700 大标题页框）
/// - `MochiBottomNav`（32dp 外框 + 同心选中胶囊 + raised 柔影）
/// - `MochiWeatherHero`（28 → 16 → 12 同心圆角 + 42/700 数字）
/// - `MochiSegmented`（36dp 轨道 / 48dp 热区）
/// - 按钮族：`MochiPrimaryButton` / `MochiSecondaryButton` / `MochiSoftButton` /
///   `MochiPillButton` / `MochiCircleIconButton`
/// - `MochiSheet` / `showMochiSheet`、`MochiErrorState` / `MochiNotice`
///
/// 兼容旧 API（Mochi 皮肤）：`AppCard` / `SectionHeader` / `EmptyState` /
/// `AppBadge` / `AppSnackBar` / `AppBottomSheet` / `AppHelpButton` /
/// `AppPageAppBar` / 动效组装件（`PressScale` / `AppReveal` / `AppStateChange` /
/// `AppStagger`）。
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
export 'mochi_bottom_nav.dart';
export 'mochi_buttons.dart';
export 'mochi_group_card.dart';
export 'mochi_icon_block.dart';
export 'mochi_large_title.dart';
export 'mochi_list.dart';
export 'mochi_segmented.dart';
export 'mochi_states.dart';
export 'mochi_weather_hero.dart';
