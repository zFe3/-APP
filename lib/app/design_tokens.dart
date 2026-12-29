import 'package:material_ui/material_ui.dart';

/// R28 阶段二 2B 设计令牌：**Mochi 默认方向**（单主题，替换 R20/R23 的 B 晨光青绿）。
///
/// 唯一来源：`协作/r28-design/stage2/_shared/base.css` 的亮/暗变量（逐项落到
/// [MochiColors] / [AppThemeTokens]）。口径：
/// - 亮：画布 `#F2F4F9`、卡 `#FFFFFF`、卡内二级 `#F7F8FB`、主色 `#3C6CF5`、
///   主容器 `#E4EBFF`、正文 `#1C1C1E`、次文 `#6E6E73`、分隔 `#E5E5EA`；
/// - 暗：画布 `#000000`、卡 `#1C1C1E`、二级 `#2C2C2E`、分隔 `#3A3A3C`、
///   主色 `#7EA2FF`、主容器 `#26345B`、正文 `#FFFFFF`、次文 `#98989F`、
///   主按钮 `#7EA2FF` 底 + `#0A1020` 字（7.67:1）。
/// - 形：26dp 分组卡、同心 inner = outer − inset（≥4dp）、28dp 图标块 6.25dp、
///   底栏 32dp 外框 + 同心选中胶囊 + raised 双层柔影；正文卡片/行/按钮/分段
///   无阴影无描边（阴影白名单：底栏、浮层、FAB、菜单、Toast、开关拇指）。
/// - 字阶：页面大标题 32/700、行标题 13.5/600、副文 11/400、天气数字 42/700；
///   中文继续系统字体，不引西文字体包。
///
/// 兼容说明：R20–R23 的公开名（[AppColors]、[AppRadius]、[AppRadii.freshMorningTeal]、
/// [AppShadows.lightCard]、[AppThemeBundles.freshMorningTeal] 等）保留为迁移别名，
/// 数值全部切到 Mochi；新代码优先用 [MochiColors] / [AppThemeTokens]。
/// 可访问性微调（与 2A 说明一致）：橙块底 `#F2994A → #D97706`（白图标 3.19:1），
/// 亮色 `redInk` 由 `#C93A31` 微调为 `#BE332B`（red-soft 上 4.99:1）。
abstract final class AppColors {
  /// 品牌色：Mochi 靛蓝（与主色同色；旧「暖签名」不再使用）。
  static const Color brand = Color(0xFF3C6CF5);

  // ---- 亮色（Mochi）----
  static const Color lightCanvas = Color(0xFFF2F4F9);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightCard2 = Color(0xFFF7F8FB);
  static const Color lightSunken = Color(0xFFEEF1F6);
  static const Color lightOn = Color(0xFF1C1C1E);
  static const Color lightOnVariant = Color(0xFF6E6E73);
  static const Color lightOnTertiary = Color(0xFF9A9AA1);
  static const Color lightOutline = Color(0xFF9A9AA1);
  static const Color lightOutlineVariant = Color(0xFFE5E5EA);
  static const Color lightPrimary = Color(0xFF3C6CF5);
  static const Color lightPrimary2 = Color(0xFF2F58CF);
  static const Color lightPrimaryContainer = Color(0xFFE4EBFF);
  static const Color lightOnPrimaryContainer = Color(0xFF1F3A93);

  // ---- 暗色（Mochi）----
  static const Color darkCanvas = Color(0xFF000000);
  static const Color darkCard = Color(0xFF1C1C1E);
  static const Color darkCard2 = Color(0xFF2C2C2E);
  static const Color darkSunken = Color(0xFF2C2C2E);
  static const Color darkOn = Color(0xFFFFFFFF);
  static const Color darkOnVariant = Color(0xFF98989F);
  static const Color darkOnTertiary = Color(0xFF6E6E73);
  static const Color darkOutline = Color(0xFF6E6E73);
  static const Color darkOutlineVariant = Color(0xFF3A3A3C);
  static const Color darkPrimary = Color(0xFF7EA2FF);
  static const Color darkPrimary2 = Color(0xFFA9C0FF);
  static const Color darkPrimaryContainer = Color(0xFF26345B);
  static const Color darkOnPrimaryContainer = Color(0xFFDCE6FF);

  /// 亮/暗两套 ColorScheme：返回**默认主题包**（Mochi）的色板数据。
  ///
  /// 新代码请从 [AppThemeTokens]（ThemeExtension）或 `Theme.of(context)` 取色；
  /// 这里保留给旧引用/测试与主题包的默认值对照。
  static ColorScheme colorScheme(Brightness brightness) =>
      AppThemeBundles.mochi.specFor(brightness).scheme;

  /// 当前主题的卡片/纸面颜色。
  static Color cardOf(BuildContext context) =>
      Theme.of(context).colorScheme.surfaceContainerLowest;

  /// 当前主题的太阳底（胶囊、输入框填充）颜色。
  static Color sunkenOf(BuildContext context) =>
      Theme.of(context).colorScheme.surfaceContainer;

  /// 当前主题的画布颜色。
  static Color canvasOf(BuildContext context) =>
      Theme.of(context).colorScheme.surface;

  /// 当前主题下可读性达标的品牌强调色（用于文字/图标/链接）。
  static Color accentOf(BuildContext context) =>
      Theme.of(context).colorScheme.primary;
}

/// Mochi 全量色板：`_shared/base.css` 的亮/暗变量逐项落表（唯一来源）。
///
/// 组件通过 `AppThemeTokens.of(context).mochi` 读取；不要在页面里硬编码色值。
/// 6 个实心图标块（蓝/橙/绿/紫/红/灰）上的白图标对比度均 ≥ 3.0:1；橙块用
/// 可访问的 `#D97706`，`#F2994A` 仅作非图标装饰（[orangeDecor]）。
@immutable
class MochiColors {
  const MochiColors({
    required this.canvas,
    required this.card,
    required this.card2,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.divider,
    required this.track,
    required this.segOn,
    required this.primary,
    required this.primary2,
    required this.primaryText,
    required this.primaryContainer,
    required this.onPrimary,
    required this.secondaryBtn,
    required this.orange,
    required this.orangeInk,
    required this.green,
    required this.greenInk,
    required this.purple,
    required this.purpleInk,
    required this.red,
    required this.redInk,
    required this.slate,
    required this.orangeSoft,
    required this.greenSoft,
    required this.purpleSoft,
    required this.redSoft,
    required this.slateSoft,
    required this.blueSoft,
    required this.navBg,
    required this.weatherOuter,
    required this.weatherInner,
    required this.switchOff,
    required this.switchOn,
    required this.toastBg,
    required this.toastFg,
    required this.iconBlue,
    required this.iconOrange,
    required this.iconGreen,
    required this.iconPurple,
    required this.iconRed,
    required this.iconSlate,
    required this.onIconBlock,
    required this.orangeDecor,
    required this.navShadow,
  });

  // 基础（base.css `:root` / `.phone.dark`）
  final Color canvas;
  final Color card;
  final Color card2;
  final Color ink;
  final Color ink2;
  final Color ink3;
  final Color divider;
  final Color track;
  final Color segOn;
  final Color primary;
  final Color primary2;
  final Color primaryText;
  final Color primaryContainer;
  final Color onPrimary;
  final Color secondaryBtn;
  final Color orange;
  final Color orangeInk;
  final Color green;
  final Color greenInk;
  final Color purple;
  final Color purpleInk;
  final Color red;
  final Color redInk;
  final Color slate;
  final Color orangeSoft;
  final Color greenSoft;
  final Color purpleSoft;
  final Color redSoft;
  final Color slateSoft;
  final Color blueSoft;
  final Color navBg;
  final Color weatherOuter;
  final Color weatherInner;
  final Color switchOff;
  final Color switchOn;
  final Color toastBg;
  final Color toastFg;

  // 6 个实心图标块 + 白图标（6 色块对比度单测锁住 ≥ 3.0）
  final Color iconBlue;
  final Color iconOrange;
  final Color iconGreen;
  final Color iconPurple;
  final Color iconRed;
  final Color iconSlate;
  final Color onIconBlock;
  final Color orangeDecor;

  final List<BoxShadow> navShadow;

  static const MochiColors light = MochiColors(
    canvas: Color(0xFFF2F4F9),
    card: Color(0xFFFFFFFF),
    card2: Color(0xFFF7F8FB),
    ink: Color(0xFF1C1C1E),
    ink2: Color(0xFF6E6E73),
    ink3: Color(0xFF9A9AA1),
    divider: Color(0xFFE5E5EA),
    track: Color(0xFFEEF1F6),
    segOn: Color(0xFFFFFFFF),
    primary: Color(0xFF3C6CF5),
    primary2: Color(0xFF2F58CF),
    primaryText: Color(0xFF3C6CF5),
    primaryContainer: Color(0xFFE4EBFF),
    onPrimary: Color(0xFFFFFFFF),
    secondaryBtn: Color(0xFFE9EDF4),
    orange: Color(0xFFF2994A),
    orangeInk: Color(0xFFA85714),
    green: Color(0xFF34A853),
    greenInk: Color(0xFF1F7A37),
    purple: Color(0xFF8B5CF6),
    purpleInk: Color(0xFF6E45D9),
    red: Color(0xFFFF453A),
    redInk: Color(0xFFBE332B),
    slate: Color(0xFF8E8E93),
    orangeSoft: Color(0xFFFEF1E4),
    greenSoft: Color(0xFFE9F6EC),
    purpleSoft: Color(0xFFF1ECFE),
    redSoft: Color(0xFFFFECEA),
    slateSoft: Color(0xFFF0F1F4),
    blueSoft: Color(0xFFE4EBFF),
    navBg: Color(0xFFFFFFFF),
    weatherOuter: Color(0xFFE4EBFF),
    weatherInner: Color(0xFFFFFFFF),
    switchOff: Color(0xFFE3E6EC),
    switchOn: Color(0xFF34A853),
    toastBg: Color(0xFF1C1C1E),
    toastFg: Color(0xFFFFFFFF),
    iconBlue: Color(0xFF3C6CF5),
    iconOrange: Color(0xFFD97706),
    iconGreen: Color(0xFF34A853),
    iconPurple: Color(0xFF8B5CF6),
    iconRed: Color(0xFFFF453A),
    iconSlate: Color(0xFF8E8E93),
    onIconBlock: Color(0xFFFFFFFF),
    orangeDecor: Color(0xFFF2994A),
    navShadow: [
      BoxShadow(
        color: Color(0x1A1C1C1E),
        blurRadius: 28,
        offset: Offset(0, -8),
      ),
      BoxShadow(
        color: Color(0x081C1C1E),
        blurRadius: 0,
        offset: Offset(0, -1),
      ),
    ],
  );

  static const MochiColors dark = MochiColors(
    canvas: Color(0xFF000000),
    card: Color(0xFF1C1C1E),
    card2: Color(0xFF2C2C2E),
    ink: Color(0xFFFFFFFF),
    ink2: Color(0xFF98989F),
    ink3: Color(0xFF6E6E73),
    divider: Color(0xFF3A3A3C),
    track: Color(0xFF2C2C2E),
    segOn: Color(0xFF3D3D41),
    primary: Color(0xFF7EA2FF),
    primary2: Color(0xFFA9C0FF),
    primaryText: Color(0xFF9DB7FF),
    primaryContainer: Color(0xFF26345B),
    onPrimary: Color(0xFF0A1020),
    secondaryBtn: Color(0xFF2C2C2E),
    orange: Color(0xFFF2994A),
    orangeInk: Color(0xFFFFB570),
    green: Color(0xFF34A853),
    greenInk: Color(0xFF7BD894),
    purple: Color(0xFF8B5CF6),
    purpleInk: Color(0xFFB49BFF),
    red: Color(0xFFFF453A),
    redInk: Color(0xFFFF8078),
    slate: Color(0xFF8E8E93),
    orangeSoft: Color(0xFF3A2A1D),
    greenSoft: Color(0xFF1D3325),
    purpleSoft: Color(0xFF2F2649),
    redSoft: Color(0xFF3B2320),
    slateSoft: Color(0xFF2C2C2E),
    blueSoft: Color(0xFF22304F),
    navBg: Color(0xFF1C1C1E),
    weatherOuter: Color(0xFF1E2A46),
    weatherInner: Color(0xFF1C1C1E),
    switchOff: Color(0xFF3A3A3C),
    switchOn: Color(0xFF4BBE63),
    toastBg: Color(0xFF2C2C2E),
    toastFg: Color(0xFFFFFFFF),
    iconBlue: Color(0xFF3C6CF5),
    iconOrange: Color(0xFFD97706),
    iconGreen: Color(0xFF34A853),
    iconPurple: Color(0xFF8B5CF6),
    iconRed: Color(0xFFFF453A),
    iconSlate: Color(0xFF8E8E93),
    onIconBlock: Color(0xFFFFFFFF),
    orangeDecor: Color(0xFFF2994A),
    navShadow: [
      BoxShadow(
        color: Color(0x8C000000),
        blurRadius: 30,
        offset: Offset(0, -10),
      ),
      BoxShadow(
        color: Color(0x0AFFFFFF),
        blurRadius: 0,
        offset: Offset(0, -1),
      ),
    ],
  );
}

/// 间距标尺 4 / 8 / 12 / 16 / 20 / 24（只允许用这些档位，见 DESIGN.md）。
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;

  /// 页面左右安全边距。
  static const double page = 16;

  /// 两个大分区之间的留白。
  static const double section = 24;

  static const EdgeInsets pagePadding = EdgeInsets.fromLTRB(page, 8, page, 24);
  static const EdgeInsets cardPadding = EdgeInsets.all(14);
  static const EdgeInsets cardPaddingWide = EdgeInsets.all(16);
}

/// 一套主题包的圆角数据（Mochi：8 / 12 / 16 / 20 / 28 / 999）。
///
/// 分组卡 26 走组件形态 [AppComponentShapes.cardRadius]；同心圆角用
/// `inner = outer - inset`（下限 4dp），见 [AppRadius.innerOf]。
@immutable
class AppRadii {
  const AppRadii({
    required this.sm,
    required this.md,
    required this.lg,
    required this.xl,
    required this.sheet,
    required this.pill,
  });

  final double sm;
  final double md;
  final double lg;
  final double xl;
  final double sheet;
  final double pill;

  static const AppRadii mochi = AppRadii(
    sm: 8,
    md: 12,
    lg: 16,
    xl: 20,
    sheet: 28,
    pill: 999,
  );

  /// 旧名兼容：同 [mochi]。
  static const AppRadii freshMorningTeal = mochi;

  BorderRadius get smAll => BorderRadius.all(Radius.circular(sm));
  BorderRadius get mdAll => BorderRadius.all(Radius.circular(md));
  BorderRadius get lgAll => BorderRadius.all(Radius.circular(lg));
  BorderRadius get xlAll => BorderRadius.all(Radius.circular(xl));
  BorderRadius get sheetTop =>
      BorderRadius.vertical(top: Radius.circular(sheet));
  BorderRadius get pillAll => BorderRadius.all(Radius.circular(pill));

  AppRadii copyWith({
    double? sm,
    double? md,
    double? lg,
    double? xl,
    double? sheet,
    double? pill,
  }) {
    return AppRadii(
      sm: sm ?? this.sm,
      md: md ?? this.md,
      lg: lg ?? this.lg,
      xl: xl ?? this.xl,
      sheet: sheet ?? this.sheet,
      pill: pill ?? this.pill,
    );
  }

  static AppRadii lerp(AppRadii a, AppRadii b, double t) {
    double l(double x, double y) => x + (y - x) * t;
    return AppRadii(
      sm: l(a.sm, b.sm),
      md: l(a.md, b.md),
      lg: l(a.lg, b.lg),
      xl: l(a.xl, b.xl),
      sheet: l(a.sheet, b.sheet),
      pill: l(a.pill, b.pill),
    );
  }
}

/// 兼容别名：默认主题包（Mochi）的圆角常量（旧引用/测试；新代码从 [AppThemeTokens] 取）。
abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double sheet = 28;
  static const double pill = 999;

  /// Mochi 分组卡 26dp（与 [AppComponentShapes.cardRadius] 一致）。
  static const double card = 26;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius cardAll = BorderRadius.all(Radius.circular(card));
  static const BorderRadius sheetTop =
      BorderRadius.vertical(top: Radius.circular(sheet));
  static const BorderRadius pillAll = BorderRadius.all(Radius.circular(pill));

  /// 同心圆角：`inner = outer − inset`，下限 4dp（Mochi 几何口径）。
  static double innerOf(double outer, double inset) {
    final v = outer - inset;
    return v < 4 ? 4 : v;
  }
}

/// 尺寸常量：图标、触控目标、卡片内边距、描边。
abstract final class AppSizes {
  static const double iconSm = 16;
  static const double iconMd = 20;
  static const double iconLg = 24;

  /// 触控目标最小边长（无死按钮：图标/按钮/Chip 热区 ≥ 48dp）。
  static const double touchTarget = 48;

  /// 常规按钮高度。
  static const double buttonHeight = 46;

  static const double border = 1;
  static const double appBarHeight = 56;
  static const double emptyIconBox = 56;

  // ---- Mochi 几何 ----
  /// 分组卡 26dp。
  static const double cardRadius = 26;

  /// 彩色图标块：28dp，圆角 6.25dp，白图标 16dp。
  static const double iconBlock = 28;
  static const double iconBlockRadius = 6.25;
  static const double iconBlockIcon = 16;

  /// 48dp 软色 hero 块（如天气图标、空态图标）：圆角 16，图标 27–28。
  static const double heroIconBlock = 48;
  static const double heroIconBlockRadius = 16;
  static const double heroIconBlockIcon = 27;

  /// 行高 ≥ 52dp（列表行）。
  static const double rowMinHeight = 52;

  /// 底栏：总高 80dp，32dp 外框圆角，选中胶囊 58×32。
  static const double navHeight = 80;
  static const double navOuterRadius = 32;
  static const double navCapsuleWidth = 58;
  static const double navCapsuleHeight = 32;

  /// 页面左右边距。
  static const double pageHPad = 16;
}

/// 阴影白名单（Mochi）：正文卡片 / 行 / 按钮 / 分段**无阴影、无描边**；
/// 阴影只允许出现在底栏、浮层外框、FAB、菜单、Toast、开关拇指。
abstract final class AppShadows {
  static const List<BoxShadow> none = <BoxShadow>[];

  /// 兼容旧名：Mochi 卡片不再投影（空列表）。
  static const List<BoxShadow> lightCard = <BoxShadow>[];

  /// 底栏（raised 双层柔影）；亮/暗分别取 [MochiColors.navShadow]。
  static const List<BoxShadow> navLight = [
    BoxShadow(color: Color(0x1A1C1C1E), blurRadius: 28, offset: Offset(0, -8)),
    BoxShadow(color: Color(0x081C1C1E), blurRadius: 0, offset: Offset(0, -1)),
  ];
  static const List<BoxShadow> navDark = [
    BoxShadow(color: Color(0x8C000000), blurRadius: 30, offset: Offset(0, -10)),
    BoxShadow(color: Color(0x0AFFFFFF), blurRadius: 0, offset: Offset(0, -1)),
  ];

  /// 浮层外框 / 菜单 / Toast / FAB（同属白名单）。
  static const List<BoxShadow> overlay = [
    BoxShadow(color: Color(0x291C1C1E), blurRadius: 32, offset: Offset(0, 12)),
  ];
  static const List<BoxShadow> fab = [
    BoxShadow(color: Color(0x473C6CF5), blurRadius: 20, offset: Offset(0, 8)),
  ];
  static const List<BoxShadow> toast = [
    BoxShadow(color: Color(0x2E000000), blurRadius: 24, offset: Offset(0, 8)),
  ];
  static const List<BoxShadow> switchThumb = [
    BoxShadow(color: Color(0x26000000), blurRadius: 4, offset: Offset(0, 1)),
  ];
}

/// 主题包携带的阴影规范（亮色卡片影；Mochi 卡片为空列表）。
@immutable
class AppShadowSpec {
  const AppShadowSpec({required this.card});

  final List<BoxShadow> card;

  static const AppShadowSpec mochi = AppShadowSpec(card: AppShadows.none);
  static const AppShadowSpec freshMorningTeal = mochi;
}

/// 语义状态色（成功 / 警告 / 危险 / 信息 + 橙绿紫红灰软色），随亮暗切换。
///
/// 用法：`AppSemanticColors.of(context).greenInk`；不要直接写死红/绿/黄。
/// 新字段带默认值（亮色值）以保持迁移期构造兼容；[AppSemanticColors.dark]
/// 显式给出暗色值。
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.success,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.danger,
    required this.dangerContainer,
    required this.onDangerContainer,
    required this.info,
    required this.infoContainer,
    required this.onInfoContainer,
    this.orange = const Color(0xFFF2994A),
    this.orangeSoft = const Color(0xFFFEF1E4),
    this.orangeInk = const Color(0xFFA85714),
    this.green = const Color(0xFF34A853),
    this.greenSoft = const Color(0xFFE9F6EC),
    this.greenInk = const Color(0xFF1F7A37),
    this.purple = const Color(0xFF8B5CF6),
    this.purpleSoft = const Color(0xFFF1ECFE),
    this.purpleInk = const Color(0xFF6E45D9),
    this.red = const Color(0xFFFF453A),
    this.redSoft = const Color(0xFFFFECEA),
    this.redInk = const Color(0xFFBE332B),
    this.slate = const Color(0xFF8E8E93),
    this.slateSoft = const Color(0xFFF0F1F4),
    this.blueSoft = const Color(0xFFE4EBFF),
  });

  final Color success;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color warning;
  final Color warningContainer;
  final Color onWarningContainer;
  final Color danger;
  final Color dangerContainer;
  final Color onDangerContainer;
  final Color info;
  final Color infoContainer;
  final Color onInfoContainer;

  // Mochi 扩展：6 色 + 软底 + 可读文字 ink（软底上 ≥ 4.5:1）。
  final Color orange;
  final Color orangeSoft;
  final Color orangeInk;
  final Color green;
  final Color greenSoft;
  final Color greenInk;
  final Color purple;
  final Color purpleSoft;
  final Color purpleInk;
  final Color red;
  final Color redSoft;
  final Color redInk;
  final Color slate;
  final Color slateSoft;
  final Color blueSoft;

  static const AppSemanticColors light = AppSemanticColors(
    success: Color(0xFF1F7A37),
    successContainer: Color(0xFFE9F6EC),
    onSuccessContainer: Color(0xFF14532A),
    warning: Color(0xFFA85714),
    warningContainer: Color(0xFFFEF1E4),
    onWarningContainer: Color(0xFF7A3E0C),
    danger: Color(0xFFBE332B),
    dangerContainer: Color(0xFFFFECEA),
    onDangerContainer: Color(0xFF8E241D),
    info: Color(0xFF2F58CF),
    infoContainer: Color(0xFFE4EBFF),
    onInfoContainer: Color(0xFF1F3A93),
  );

  static const AppSemanticColors dark = AppSemanticColors(
    success: Color(0xFF7BD894),
    successContainer: Color(0xFF1D3325),
    onSuccessContainer: Color(0xFFC9F2D4),
    warning: Color(0xFFFFB570),
    warningContainer: Color(0xFF3A2A1D),
    onWarningContainer: Color(0xFFFFE0C4),
    danger: Color(0xFFFF8078),
    dangerContainer: Color(0xFF3B2320),
    onDangerContainer: Color(0xFFFFDAD6),
    info: Color(0xFF9DB7FF),
    infoContainer: Color(0xFF26345B),
    onInfoContainer: Color(0xFFDCE6FF),
    orange: Color(0xFFF2994A),
    orangeSoft: Color(0xFF3A2A1D),
    orangeInk: Color(0xFFFFB570),
    green: Color(0xFF34A853),
    greenSoft: Color(0xFF1D3325),
    greenInk: Color(0xFF7BD894),
    purple: Color(0xFF8B5CF6),
    purpleSoft: Color(0xFF2F2649),
    purpleInk: Color(0xFFB49BFF),
    red: Color(0xFFFF453A),
    redSoft: Color(0xFF3B2320),
    redInk: Color(0xFFFF8078),
    slate: Color(0xFF8E8E93),
    slateSoft: Color(0xFF2C2C2E),
    blueSoft: Color(0xFF22304F),
  );

  static AppSemanticColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppSemanticColors>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  AppSemanticColors copyWith({
    Color? success,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? warning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? danger,
    Color? dangerContainer,
    Color? onDangerContainer,
    Color? info,
    Color? infoContainer,
    Color? onInfoContainer,
    Color? orange,
    Color? orangeSoft,
    Color? orangeInk,
    Color? green,
    Color? greenSoft,
    Color? greenInk,
    Color? purple,
    Color? purpleSoft,
    Color? purpleInk,
    Color? red,
    Color? redSoft,
    Color? redInk,
    Color? slate,
    Color? slateSoft,
    Color? blueSoft,
  }) {
    return AppSemanticColors(
      success: success ?? this.success,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      warning: warning ?? this.warning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      danger: danger ?? this.danger,
      dangerContainer: dangerContainer ?? this.dangerContainer,
      onDangerContainer: onDangerContainer ?? this.onDangerContainer,
      info: info ?? this.info,
      infoContainer: infoContainer ?? this.infoContainer,
      onInfoContainer: onInfoContainer ?? this.onInfoContainer,
      orange: orange ?? this.orange,
      orangeSoft: orangeSoft ?? this.orangeSoft,
      orangeInk: orangeInk ?? this.orangeInk,
      green: green ?? this.green,
      greenSoft: greenSoft ?? this.greenSoft,
      greenInk: greenInk ?? this.greenInk,
      purple: purple ?? this.purple,
      purpleSoft: purpleSoft ?? this.purpleSoft,
      purpleInk: purpleInk ?? this.purpleInk,
      red: red ?? this.red,
      redSoft: redSoft ?? this.redSoft,
      redInk: redInk ?? this.redInk,
      slate: slate ?? this.slate,
      slateSoft: slateSoft ?? this.slateSoft,
      blueSoft: blueSoft ?? this.blueSoft,
    );
  }

  @override
  AppSemanticColors lerp(ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      success: Color.lerp(success, other.success, t)!,
      successContainer: Color.lerp(successContainer, other.successContainer, t)!,
      onSuccessContainer:
          Color.lerp(onSuccessContainer, other.onSuccessContainer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningContainer: Color.lerp(warningContainer, other.warningContainer, t)!,
      onWarningContainer:
          Color.lerp(onWarningContainer, other.onWarningContainer, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerContainer: Color.lerp(dangerContainer, other.dangerContainer, t)!,
      onDangerContainer:
          Color.lerp(onDangerContainer, other.onDangerContainer, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoContainer: Color.lerp(infoContainer, other.infoContainer, t)!,
      onInfoContainer: Color.lerp(onInfoContainer, other.onInfoContainer, t)!,
      orange: Color.lerp(orange, other.orange, t)!,
      orangeSoft: Color.lerp(orangeSoft, other.orangeSoft, t)!,
      orangeInk: Color.lerp(orangeInk, other.orangeInk, t)!,
      green: Color.lerp(green, other.green, t)!,
      greenSoft: Color.lerp(greenSoft, other.greenSoft, t)!,
      greenInk: Color.lerp(greenInk, other.greenInk, t)!,
      purple: Color.lerp(purple, other.purple, t)!,
      purpleSoft: Color.lerp(purpleSoft, other.purpleSoft, t)!,
      purpleInk: Color.lerp(purpleInk, other.purpleInk, t)!,
      red: Color.lerp(red, other.red, t)!,
      redSoft: Color.lerp(redSoft, other.redSoft, t)!,
      redInk: Color.lerp(redInk, other.redInk, t)!,
      slate: Color.lerp(slate, other.slate, t)!,
      slateSoft: Color.lerp(slateSoft, other.slateSoft, t)!,
      blueSoft: Color.lerp(blueSoft, other.blueSoft, t)!,
    );
  }
}

/// 一套主题包的字阶（字号数据；字重/行高在 [AppTypography] 统一）。
///
/// Mochi：页面大标题 32/700、天气数字 42/700、行标题 13.5/600、副文 11/400、
/// 正文 13.5、按钮 13/600、徽标 10/600。
@immutable
class AppTypeSpec {
  const AppTypeSpec({
    this.displayLarge = 32,
    this.displayMedium = 42,
    this.displaySmall = 30,
    this.headlineLarge = 28,
    this.headlineMedium = 26,
    this.headlineSmall = 22,
    this.titleLarge = 18,
    this.titleMedium = 15.5,
    this.titleSmall = 13.5,
    this.sectionTitle = 13.5,
    this.bodyLarge = 14.5,
    this.bodyMedium = 13.5,
    this.bodySmall = 11,
    this.labelLarge = 13,
    this.labelMedium = 11.5,
    this.labelSmall = 10.5,
  });

  final double displayLarge;
  final double displayMedium;
  final double displaySmall;
  final double headlineLarge;
  final double headlineMedium;
  final double headlineSmall;
  final double titleLarge;
  final double titleMedium;
  final double titleSmall;

  /// 卡片/分区标题（`SectionHeader` 组件级使用；不放大 `titleMedium` 令牌）。
  final double sectionTitle;

  final double bodyLarge;
  final double bodyMedium;
  final double bodySmall;
  final double labelLarge;
  final double labelMedium;
  final double labelSmall;

  static const AppTypeSpec mochi = AppTypeSpec();
  static const AppTypeSpec freshMorningTeal = mochi;
}

/// 字阶：display / title / body / label 的 size / weight / height。
///
/// 系统字体（不下载字体）。颜色显式给定，避免 `defaultTextTheme.merge` 把
/// 未指定颜色的样式落回纯黑/纯白。[type] 是主题包的字阶数据（默认 Mochi）。
abstract final class AppTypography {
  static TextTheme textTheme(
    ColorScheme scheme, [
    AppTypeSpec type = AppTypeSpec.mochi,
  ]) {
    final on = scheme.onSurface;
    final onVariant = scheme.onSurfaceVariant;
    return TextTheme(
      displayLarge: TextStyle(
        fontSize: type.displayLarge,
        fontWeight: FontWeight.w700,
        height: 1.15,
        letterSpacing: 0.2,
        color: on,
      ),
      displayMedium: TextStyle(
        fontSize: type.displayMedium,
        fontWeight: FontWeight.w700,
        height: 1.05,
        letterSpacing: -1.2,
        color: on,
      ),
      displaySmall: TextStyle(
        fontSize: type.displaySmall,
        fontWeight: FontWeight.w700,
        height: 1.1,
        color: on,
      ),
      headlineLarge: TextStyle(
        fontSize: type.headlineLarge,
        fontWeight: FontWeight.w700,
        height: 1.2,
        color: on,
      ),
      headlineMedium: TextStyle(
        fontSize: type.headlineMedium,
        fontWeight: FontWeight.w700,
        height: 1.25,
        color: on,
      ),
      headlineSmall: TextStyle(
        fontSize: type.headlineSmall,
        fontWeight: FontWeight.w700,
        height: 1.3,
        color: on,
      ),
      titleLarge: TextStyle(
        fontSize: type.titleLarge,
        fontWeight: FontWeight.w700,
        height: 1.3,
        color: on,
      ),
      titleMedium: TextStyle(
        fontSize: type.titleMedium,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: on,
      ),
      titleSmall: TextStyle(
        fontSize: type.titleSmall,
        fontWeight: FontWeight.w600,
        height: 1.35,
        color: on,
      ),
      bodyLarge: TextStyle(
        fontSize: type.bodyLarge,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: on,
      ),
      bodyMedium: TextStyle(
        fontSize: type.bodyMedium,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: on,
      ),
      bodySmall: TextStyle(
        fontSize: type.bodySmall,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: onVariant,
      ),
      labelLarge: TextStyle(
        fontSize: type.labelLarge,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: on,
      ),
      labelMedium: TextStyle(
        fontSize: type.labelMedium,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: onVariant,
      ),
      labelSmall: TextStyle(
        fontSize: type.labelSmall,
        fontWeight: FontWeight.w600,
        height: 1.35,
        color: onVariant,
      ),
    );
  }
}

/// 动效令牌：三条 emil 曲线 + 时长档 + 按压/入场参数（R26 沿用，不改口径）。
///
/// - 进入/退出用 `easeOut`；屏幕内位移（换套、展开）用 `easeInOut`；
///   底部弹层用 `easeDrawer`。
/// - 离开快于进入：`exit` 140ms < `fast` 160ms < `base` 200ms < `slow` 240ms；
///   弹层 280ms（模态/抽屉例外，≤ 300ms）。
/// - 减弱动效：`MediaQuery.disableAnimations`（系统「移除动画」）为真时，
///   位移/缩放归零、只保留短暂透明度/颜色过渡（见 [motion]、[fade]）。
/// - 100+/天的操作（切 tab、勾选待办、设置开关、列表滚动）一律不加动画。
abstract final class AppMotion {
  /// 强 ease-out：进入/退出、按压反馈。
  static const Curve easeOut = Cubic(0.23, 1, 0.32, 1);

  /// 强 ease-in-out：屏幕内位移/形变（换一套、面板展开）。
  static const Curve easeInOut = Cubic(0.77, 0, 0.175, 1);

  /// 抽屉/底部弹层曲线（iOS sheet 曲线）。
  static const Curve easeDrawer = Cubic(0.32, 0.72, 0, 1);

  /// 语义化别名。
  static const Curve enter = easeOut;
  static const Curve exitCurve = easeOut;
  static const Curve move = easeInOut;
  static const Curve sheet = easeDrawer;

  /// 按压反馈 120ms（100–150ms 档）。
  static const Duration press = Duration(milliseconds: 120);

  /// 小元素进入/退出 160ms。
  static const Duration fast = Duration(milliseconds: 160);

  /// 常规状态切换 200ms。
  static const Duration base = Duration(milliseconds: 200);

  /// 稍大的内容切换 240ms。
  static const Duration slow = Duration(milliseconds: 240);

  /// 底部弹层/面板 280ms（模态例外，≤ 300ms）。
  static const Duration sheetDuration = Duration(milliseconds: 280);

  /// 离开 140ms（快于进入）。
  static const Duration exit = Duration(milliseconds: 140);

  /// 分组入场交错 40ms（30–80ms 档）。
  static const Duration stagger = Duration(milliseconds: 40);

  /// 减弱动效时仍保留的透明度过渡。
  static const Duration reducedFade = Duration(milliseconds: 120);

  /// 按压缩放（emil：0.97，0.95–0.98）。
  static const double pressScale = 0.97;

  /// 整卡可按压时的缩放（比按钮更轻）。
  static const double cardPressScale = 0.985;

  /// 入场起始缩放：禁止 scale(0)，从 0.95/0.96 + opacity 0 起步。
  static const double enterScale = 0.96;

  /// 减弱动效：系统「移除动画」或 `MediaQuery(disableAnimations: true)`。
  static bool reduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);

  /// 位移动画时长：减弱动效时归零。
  static Duration motion(BuildContext context, Duration d) =>
      reduced(context) ? Duration.zero : d;

  /// 透明度/颜色动画时长：减弱动效时保留短淡入（120ms），不归零。
  static Duration fade(BuildContext context, Duration d) =>
      reduced(context) ? reducedFade : d;

  /// 位移/缩放幅度：减弱动效时归零。
  static double movement(BuildContext context, double value) =>
      reduced(context) ? 0 : value;
}

/// 组件形态数据（圆角/描边）：随主题包切换，组件只读 [AppThemeTokens]。
@immutable
class AppComponentShapes {
  const AppComponentShapes({
    required this.cardRadius,
    required this.buttonRadius,
    required this.textButtonRadius,
    required this.chipRadius,
    required this.inputRadius,
    required this.dialogRadius,
    required this.sheetRadius,
    required this.fabRadius,
    required this.badgeRadius,
    required this.cardBorderWidth,
  });

  final double cardRadius;
  final double buttonRadius;
  final double textButtonRadius;
  final double chipRadius;
  final double inputRadius;
  final double dialogRadius;
  final double sheetRadius;
  final double fabRadius;
  final double badgeRadius;
  final double cardBorderWidth;

  /// Mochi：26 卡 / 16 按钮 / 12 文本按钮 / 999 胶囊 / 14 输入框 / 26 对话框 /
  /// 28 弹层 / 20 FAB / 999 徽标 / **0 描边**（正文卡片不描边）。
  static const AppComponentShapes mochi = AppComponentShapes(
    cardRadius: 26,
    buttonRadius: 16,
    textButtonRadius: 12,
    chipRadius: 999,
    inputRadius: 14,
    dialogRadius: 26,
    sheetRadius: 28,
    fabRadius: 20,
    badgeRadius: 999,
    cardBorderWidth: 0,
  );

  static const AppComponentShapes freshMorningTeal = mochi;
}

/// 一套主题在某个亮度下的完整规格：色彩、语义色、圆角、阴影、字阶、组件形态。
///
/// `AppThemeBundle` = 一个主题包的亮/暗两份 `AppThemeSpec`；`buildTheme` 只吃它。
/// [mochi] 可空：迁移期旧测试构造 `AppThemeSpec` 时不传，按亮度回退到
/// [MochiColors.light] / [MochiColors.dark]。
@immutable
class AppThemeSpec {
  const AppThemeSpec({
    required this.brightness,
    required this.scheme,
    required this.semantic,
    required this.radii,
    required this.cardShadows,
    required this.type,
    required this.shapes,
    this.mochi,
  });

  final Brightness brightness;
  final ColorScheme scheme;
  final AppSemanticColors semantic;
  final AppRadii radii;
  final List<BoxShadow> cardShadows;
  final AppTypeSpec type;
  final AppComponentShapes shapes;

  /// Mochi 全量色板（base.css 逐项）；缺省按亮度回退。
  final MochiColors? mochi;

  MochiColors get mochiColors =>
      mochi ?? (brightness == Brightness.dark ? MochiColors.dark : MochiColors.light);
}

/// 主题包：一套风格的完整定义（id / 显示名 + 亮暗规格）。
///
/// R28 2B 起默认包 = **Mochi**（`mochi`）；`freshMorningTeal` 保留为迁移别名。
/// 不提供切换入口/持久化；后续多主题时增补 bundle 即可。
@immutable
class AppThemeBundle {
  const AppThemeBundle({
    required this.id,
    required this.name,
    required this.light,
    required this.dark,
  });

  final String id;
  final String name;
  final AppThemeSpec light;
  final AppThemeSpec dark;

  AppThemeSpec specFor(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;
}

/// 主题包注册表（当前仅 Mochi；旧名 `freshMorningTeal` 指向同一包）。
abstract final class AppThemeBundles {
  static const AppThemeBundle mochi = AppThemeBundle(
    id: 'mochi',
    name: 'Mochi',
    light: AppThemeSpec(
      brightness: Brightness.light,
      scheme: ColorScheme(
        brightness: Brightness.light,
        primary: Color(0xFF3C6CF5),
        onPrimary: Color(0xFFFFFFFF),
        primaryContainer: Color(0xFFE4EBFF),
        onPrimaryContainer: Color(0xFF1F3A93),
        secondary: Color(0xFF8B5CF6),
        onSecondary: Color(0xFFFFFFFF),
        secondaryContainer: Color(0xFFF1ECFE),
        onSecondaryContainer: Color(0xFF4A2DA0),
        tertiary: Color(0xFFD97706),
        onTertiary: Color(0xFFFFFFFF),
        tertiaryContainer: Color(0xFFFEF1E4),
        onTertiaryContainer: Color(0xFF7A3E0C),
        error: Color(0xFFBE332B),
        onError: Color(0xFFFFFFFF),
        errorContainer: Color(0xFFFFECEA),
        onErrorContainer: Color(0xFF8E241D),
        surface: Color(0xFFF2F4F9),
        onSurface: Color(0xFF1C1C1E),
        surfaceDim: Color(0xFFE9EDF4),
        surfaceBright: Color(0xFFFFFFFF),
        surfaceContainerLowest: Color(0xFFFFFFFF),
        surfaceContainerLow: Color(0xFFF7F8FB),
        surfaceContainer: Color(0xFFEEF1F6),
        surfaceContainerHigh: Color(0xFFE9EDF4),
        surfaceContainerHighest: Color(0xFFE3E6EC),
        onSurfaceVariant: Color(0xFF6E6E73),
        outline: Color(0xFF9A9AA1),
        outlineVariant: Color(0xFFE5E5EA),
        shadow: Color(0xFF000000),
        scrim: Color(0xFF000000),
        inverseSurface: Color(0xFF1C1C1E),
        onInverseSurface: Color(0xFFFFFFFF),
        inversePrimary: Color(0xFF7EA2FF),
        surfaceTint: Color(0xFFFFFFFF),
      ),
      semantic: AppSemanticColors.light,
      radii: AppRadii.mochi,
      cardShadows: AppShadows.none,
      type: AppTypeSpec.mochi,
      shapes: AppComponentShapes.mochi,
      mochi: MochiColors.light,
    ),
    dark: AppThemeSpec(
      brightness: Brightness.dark,
      scheme: ColorScheme(
        brightness: Brightness.dark,
        primary: Color(0xFF7EA2FF),
        onPrimary: Color(0xFF0A1020),
        primaryContainer: Color(0xFF26345B),
        onPrimaryContainer: Color(0xFFDCE6FF),
        secondary: Color(0xFFB49BFF),
        onSecondary: Color(0xFF1A1033),
        secondaryContainer: Color(0xFF2F2649),
        onSecondaryContainer: Color(0xFFE4DBFF),
        tertiary: Color(0xFFFFB570),
        onTertiary: Color(0xFF3A1E00),
        tertiaryContainer: Color(0xFF3A2A1D),
        onTertiaryContainer: Color(0xFFFFE0C4),
        error: Color(0xFFFF8078),
        onError: Color(0xFF3A0C08),
        errorContainer: Color(0xFF3B2320),
        onErrorContainer: Color(0xFFFFDAD6),
        surface: Color(0xFF000000),
        onSurface: Color(0xFFFFFFFF),
        surfaceDim: Color(0xFF000000),
        surfaceBright: Color(0xFF1C1C1E),
        surfaceContainerLowest: Color(0xFF1C1C1E),
        surfaceContainerLow: Color(0xFF2C2C2E),
        surfaceContainer: Color(0xFF2C2C2E),
        surfaceContainerHigh: Color(0xFF3A3A3C),
        surfaceContainerHighest: Color(0xFF3A3A3C),
        onSurfaceVariant: Color(0xFF98989F),
        outline: Color(0xFF6E6E73),
        outlineVariant: Color(0xFF3A3A3C),
        shadow: Color(0xFF000000),
        scrim: Color(0xFF000000),
        inverseSurface: Color(0xFFF2F4F9),
        onInverseSurface: Color(0xFF1C1C1E),
        inversePrimary: Color(0xFF3C6CF5),
        surfaceTint: Color(0xFF1C1C1E),
      ),
      semantic: AppSemanticColors.dark,
      radii: AppRadii.mochi,
      cardShadows: AppShadows.none,
      type: AppTypeSpec.mochi,
      shapes: AppComponentShapes.mochi,
      mochi: MochiColors.dark,
    ),
  );

  /// 旧名兼容（R20–R23 B 晨光青绿 → R28 2B Mochi）。
  static const AppThemeBundle freshMorningTeal = mochi;

  static const AppThemeBundle defaultBundle = mochi;
}

/// 主题包令牌（ThemeExtension）：色板、语义色、圆角、卡片阴影、字阶、组件形态
/// + Mochi 全量色板 [mochi]。
///
/// 组件/页面通过 [AppThemeTokens.of] 读取；没有挂该扩展的裸 `MaterialApp`
/// （单测等）回退到默认主题包 Mochi，避免空指针。
@immutable
class AppThemeTokens extends ThemeExtension<AppThemeTokens> {
  const AppThemeTokens({
    required this.bundleId,
    required this.scheme,
    required this.semantic,
    required this.radii,
    required this.cardShadows,
    required this.typeScale,
    required this.shapes,
    required this.mochi,
  });

  final String bundleId;
  final ColorScheme scheme;
  final AppSemanticColors semantic;
  final AppRadii radii;
  final List<BoxShadow> cardShadows;
  final AppTypeSpec typeScale;
  final AppComponentShapes shapes;

  /// Mochi 全量色板（base.css 的亮/暗变量）。
  final MochiColors mochi;

  static AppThemeTokens of(BuildContext context) {
    final theme = Theme.of(context);
    final ext = theme.extension<AppThemeTokens>();
    if (ext != null) return ext;
    final spec = AppThemeBundles.defaultBundle.specFor(theme.brightness);
    return AppThemeTokens.fromSpec(
      bundleId: AppThemeBundles.defaultBundle.id,
      spec: spec,
    );
  }

  static AppThemeTokens? maybeOf(BuildContext context) =>
      Theme.of(context).extension<AppThemeTokens>();

  static AppThemeTokens fromSpec({
    required String bundleId,
    required AppThemeSpec spec,
  }) {
    return AppThemeTokens(
      bundleId: bundleId,
      scheme: spec.scheme,
      semantic: spec.semantic,
      radii: spec.radii,
      cardShadows: spec.cardShadows,
      typeScale: spec.type,
      shapes: spec.shapes,
      mochi: spec.mochiColors,
    );
  }

  @override
  AppThemeTokens copyWith({
    String? bundleId,
    ColorScheme? scheme,
    AppSemanticColors? semantic,
    AppRadii? radii,
    List<BoxShadow>? cardShadows,
    AppTypeSpec? typeScale,
    AppComponentShapes? shapes,
    MochiColors? mochi,
  }) {
    return AppThemeTokens(
      bundleId: bundleId ?? this.bundleId,
      scheme: scheme ?? this.scheme,
      semantic: semantic ?? this.semantic,
      radii: radii ?? this.radii,
      cardShadows: cardShadows ?? this.cardShadows,
      typeScale: typeScale ?? this.typeScale,
      shapes: shapes ?? this.shapes,
      mochi: mochi ?? this.mochi,
    );
  }

  @override
  AppThemeTokens lerp(covariant ThemeExtension<AppThemeTokens>? other, double t) {
    if (other is! AppThemeTokens) return this;
    return AppThemeTokens(
      bundleId: t < 0.5 ? bundleId : other.bundleId,
      scheme: ColorScheme.lerp(scheme, other.scheme, t),
      semantic: semantic.lerp(other.semantic, t),
      radii: AppRadii.lerp(radii, other.radii, t),
      cardShadows: BoxShadow.lerpList(cardShadows, other.cardShadows, t) ??
          (t < 0.5 ? cardShadows : other.cardShadows),
      typeScale: t < 0.5 ? typeScale : other.typeScale,
      shapes: t < 0.5 ? shapes : other.shapes,
      mochi: t < 0.5 ? mochi : other.mochi,
    );
  }
}
