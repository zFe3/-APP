import 'package:material_ui/material_ui.dart';

/// R20 设计令牌：颜色、间距、圆角、字阶、卡片层级与动效。
///
/// 原则见 `docs/ui/motion-decisions.md` 与根目录 `DESIGN.md`：
/// - 品牌色 `#D2503C` 是 seed 与装饰色；亮色主题里「可当文字/按钮底」的主色
///   用同色系加深的 `brandDark`（与白字 5.41:1），暗色主题用提亮的
///   `brandLight`（与深色面 8.4:1），保证正文/交互文字 ≥ 4.5:1。
/// - 页面 = 画布（canvas），卡片 = 纸面（card），卡片里的胶囊/输入框 = 太阳底
///   （sunken）。三层用显式色值，不依赖 M3 动态取色。
abstract final class AppColors {
  /// 品牌色（沿用晨报 PDF 的 #D2503C；B 方案里作「暖签名」，非主色）。
  static const Color brand = Color(0xFFD2503C);

  // ---- 亮色（B 晨光青绿）----
  static const Color lightCanvas = Color(0xFFF2F7F3);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightSunken = Color(0xFFE5F0E9);
  static const Color lightOn = Color(0xFF10231E);
  static const Color lightOnVariant = Color(0xFF486056);
  static const Color lightOutline = Color(0xFF7B9186);
  static const Color lightOutlineVariant = Color(0xFFCFE0D6);
  static const Color lightPrimary = Color(0xFF0E6E63);
  static const Color lightPrimaryContainer = Color(0xFFD2EFE7);
  static const Color lightOnPrimaryContainer = Color(0xFF073B34);

  // ---- 暗色（B 晨光青绿 · 深青墨）----
  static const Color darkCanvas = Color(0xFF0C1412);
  static const Color darkCard = Color(0xFF141F1C);
  static const Color darkSunken = Color(0xFF1B2B26);
  static const Color darkOn = Color(0xFFE9F3EE);
  static const Color darkOnVariant = Color(0xFFB1C6BB);
  static const Color darkOutline = Color(0xFF7D9489);
  static const Color darkOutlineVariant = Color(0xFF2A3C35);
  static const Color darkPrimary = Color(0xFF7BD6BF);
  static const Color darkPrimaryContainer = Color(0xFF145046);
  static const Color darkOnPrimaryContainer = Color(0xFFC7F4E8);

  /// 亮/暗两套 ColorScheme：返回**默认主题包**（B 晨光青绿）的色板数据。
  ///
  /// 新代码请从 [AppThemeTokens]（ThemeExtension）或 `Theme.of(context)` 取色；
  /// 这里保留给旧引用/测试与主题包的默认值对照。
  static ColorScheme colorScheme(Brightness brightness) =>
      AppThemeBundles.freshMorningTeal.specFor(brightness).scheme;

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

  static const EdgeInsets pagePadding = EdgeInsets.fromLTRB(page, 12, page, 32);
  static const EdgeInsets cardPadding =
      EdgeInsets.all(lg); // 16，常规卡片内边距
  static const EdgeInsets cardPaddingWide =
      EdgeInsets.all(xl); // 20，首页主卡内边距
}

/// 一套主题包的圆角数据（B：8 / 14 / 20 / 24 / 28 / 999）。
///
/// 组件通过 [AppThemeTokens.of] 读取（可随主题包切换）；[AppRadius] 保留为
/// 默认主题包 B 的兼容常量，供旧引用与单测对照。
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

  static const AppRadii freshMorningTeal = AppRadii(
    sm: 8,
    md: 14,
    lg: 20,
    xl: 24,
    sheet: 28,
    pill: 999,
  );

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

/// 兼容别名：默认主题包 B 的圆角常量（旧引用/测试；新代码从 [AppThemeTokens] 取）。
abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 24;
  static const double sheet = 28;
  static const double pill = 999;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius sheetTop =
      BorderRadius.vertical(top: Radius.circular(sheet));
  static const BorderRadius pillAll = BorderRadius.all(Radius.circular(pill));
}

/// 尺寸常量：图标、触控目标、卡片内边距、描边。
abstract final class AppSizes {
  static const double iconSm = 16;
  static const double iconMd = 20;
  static const double iconLg = 24;

  /// 触控目标最小边长（手势技能：≥ 44）。
  static const double touchTarget = 44;

  /// 常规按钮高度。
  static const double buttonHeight = 44;

  static const double border = 1;
  static const double appBarHeight = 56;
  static const double emptyIconBox = 56;
}

/// 卡片层级（默认主题包 B）：亮色用一组柔和两层影（0 6 20 8% + 0 1 2 4%），
/// 暗色只用描边（阴影在深色不可见）。新代码从 [AppThemeTokens.cardShadows] 取。
abstract final class AppShadows {
  static const List<BoxShadow> lightCard = [
    BoxShadow(
      color: Color(0x1410231E),
      blurRadius: 20,
      offset: Offset(0, 6),
    ),
    BoxShadow(
      color: Color(0x0A10231E),
      blurRadius: 2,
      offset: Offset(0, 1),
    ),
  ];

  static const List<BoxShadow> none = [];
}

/// 主题包携带的阴影规范（亮色卡片影；暗色为空列表）。
@immutable
class AppShadowSpec {
  const AppShadowSpec({required this.card});

  final List<BoxShadow> card;

  static const AppShadowSpec freshMorningTeal =
      AppShadowSpec(card: AppShadows.lightCard);
}

/// 语义状态色（成功 / 警告 / 危险 / 信息），通过 [ThemeExtension] 随亮暗切换。
///
/// 用法：`AppSemanticColors.of(context).danger`；不要直接写死红/绿/黄。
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

  static const AppSemanticColors light = AppSemanticColors(
    success: Color(0xFF2E6F45),
    successContainer: Color(0xFFDFF0E3),
    onSuccessContainer: Color(0xFF12351D),
    warning: Color(0xFF8A5A00),
    warningContainer: Color(0xFFF8ECCB),
    onWarningContainer: Color(0xFF3D2A00),
    danger: Color(0xFFB3261E),
    dangerContainer: Color(0xFFFBE7E5),
    onDangerContainer: Color(0xFF410E0B),
    info: Color(0xFF25618C),
    infoContainer: Color(0xFFE0EDF8),
    onInfoContainer: Color(0xFF0B2940),
  );

  static const AppSemanticColors dark = AppSemanticColors(
    success: Color(0xFF8BD59B),
    successContainer: Color(0xFF1E3B28),
    onSuccessContainer: Color(0xFFCBEFD4),
    warning: Color(0xFFF0C36A),
    warningContainer: Color(0xFF45330D),
    onWarningContainer: Color(0xFFFFE7B8),
    danger: Color(0xFFFF9A90),
    dangerContainer: Color(0xFF4A1512),
    onDangerContainer: Color(0xFFFFDAD6),
    info: Color(0xFF9CC9F0),
    infoContainer: Color(0xFF14354E),
    onInfoContainer: Color(0xFFD5E8FF),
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
    );
  }
}

/// 一套主题包的字阶（字号数据；字重/行高在 [AppTypography] 统一）。
///
/// B 晨光青绿：displayMedium 46、卡头（SectionHeader）18、正文 15、
/// 按钮 labelLarge 13.5、胶囊 labelMedium 12.5、徽标/辅助 labelSmall 12。
@immutable
class AppTypeSpec {
  const AppTypeSpec({
    this.displayLarge = 48,
    this.displayMedium = 46,
    this.displaySmall = 34,
    this.headlineLarge = 28,
    this.headlineMedium = 26,
    this.headlineSmall = 22,
    this.titleLarge = 20,
    this.titleMedium = 16,
    this.titleSmall = 14,
    this.sectionTitle = 18,
    this.bodyLarge = 15,
    this.bodyMedium = 15,
    this.bodySmall = 13,
    this.labelLarge = 13.5,
    this.labelMedium = 12.5,
    this.labelSmall = 12,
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

  static const AppTypeSpec freshMorningTeal = AppTypeSpec();
}

/// 字阶：display / title / body / label 的 size / weight / height。
///
/// 系统字体（不下载字体）。颜色显式给定，避免 `defaultTextTheme.merge` 把
/// 未指定颜色的样式落回纯黑/纯白。[type] 是主题包的字阶数据（默认 B）。
abstract final class AppTypography {
  static TextTheme textTheme(
    ColorScheme scheme, [
    AppTypeSpec type = AppTypeSpec.freshMorningTeal,
  ]) {
    final on = scheme.onSurface;
    final onVariant = scheme.onSurfaceVariant;
    return TextTheme(
      displayLarge: TextStyle(
        fontSize: type.displayLarge,
        fontWeight: FontWeight.w700,
        height: 1.05,
        color: on,
      ),
      displayMedium: TextStyle(
        fontSize: type.displayMedium,
        fontWeight: FontWeight.w700,
        height: 1.05,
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
        height: 1.35,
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
        height: 1.5,
        color: on,
      ),
      bodyMedium: TextStyle(
        fontSize: type.bodyMedium,
        fontWeight: FontWeight.w400,
        height: 1.55,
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
        height: 1.35,
        color: on,
      ),
      labelMedium: TextStyle(
        fontSize: type.labelMedium,
        fontWeight: FontWeight.w600,
        height: 1.35,
        color: onVariant,
      ),
      labelSmall: TextStyle(
        fontSize: type.labelSmall,
        fontWeight: FontWeight.w500,
        height: 1.4,
        color: onVariant,
      ),
    );
  }
}

/// 动效令牌：三条 emil 曲线 + 时长档 + 按压/入场参数。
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

  static const AppComponentShapes freshMorningTeal = AppComponentShapes(
    cardRadius: 20,
    buttonRadius: 14,
    textButtonRadius: 8,
    chipRadius: 999,
    inputRadius: 14,
    dialogRadius: 20,
    sheetRadius: 28,
    fabRadius: 20,
    badgeRadius: 999,
    cardBorderWidth: 1,
  );
}

/// 一套主题在某个亮度下的完整规格：色彩、语义色、圆角、阴影、字阶、组件形态。
///
/// `AppThemeBundle` = 一个主题包的亮/暗两份 `AppThemeSpec`；`buildTheme` 只吃它。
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
  });

  final Brightness brightness;
  final ColorScheme scheme;
  final AppSemanticColors semantic;
  final AppRadii radii;
  final List<BoxShadow> cardShadows;
  final AppTypeSpec type;
  final AppComponentShapes shapes;
}

/// 主题包：一套风格的完整定义（id / 显示名 + 亮暗规格）。
///
/// 本轮只实装 B `freshMorningTeal`，不提供切换入口/持久化；后续多主题时
/// 增补 bundle 即可（页面/组件从 `Theme` / `AppThemeTokens` 取色、圆角、阴影、字阶）。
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

/// 主题包注册表（当前仅 B）。
abstract final class AppThemeBundles {
  static const AppThemeBundle freshMorningTeal = AppThemeBundle(
    id: 'fresh-morning-teal',
    name: '晨光青绿',
    light: AppThemeSpec(
      brightness: Brightness.light,
      scheme: ColorScheme(
        brightness: Brightness.light,
        primary: Color(0xFF0E6E63),
        onPrimary: Color(0xFFFFFFFF),
        primaryContainer: Color(0xFFD2EFE7),
        onPrimaryContainer: Color(0xFF073B34),
        secondary: Color(0xFFB8432F),
        onSecondary: Color(0xFFFFFFFF),
        secondaryContainer: Color(0xFFFBE3DC),
        onSecondaryContainer: Color(0xFF47150C),
        tertiary: Color(0xFF8F5E00),
        onTertiary: Color(0xFFFFFFFF),
        tertiaryContainer: Color(0xFFFBF0CE),
        onTertiaryContainer: Color(0xFF3F2C00),
        error: Color(0xFFB3261E),
        onError: Color(0xFFFFFFFF),
        errorContainer: Color(0xFFFBE7E5),
        onErrorContainer: Color(0xFF410E0B),
        surface: Color(0xFFF2F7F3),
        onSurface: Color(0xFF10231E),
        surfaceDim: Color(0xFFE7F0EB),
        surfaceBright: Color(0xFFFFFFFF),
        surfaceContainerLowest: Color(0xFFFFFFFF),
        surfaceContainerLow: Color(0xFFF8FBF9),
        surfaceContainer: Color(0xFFE5F0E9),
        surfaceContainerHigh: Color(0xFFDAEAE2),
        surfaceContainerHighest: Color(0xFFCFE3D8),
        onSurfaceVariant: Color(0xFF486056),
        outline: Color(0xFF7B9186),
        outlineVariant: Color(0xFFCFE0D6),
        shadow: Color(0xFF000000),
        scrim: Color(0xFF000000),
        inverseSurface: Color(0xFF0B4A42),
        onInverseSurface: Color(0xFFF2FBF8),
        inversePrimary: Color(0xFFFFD9A8),
        surfaceTint: Color(0xFFFFFFFF),
      ),
      semantic: AppSemanticColors.light,
      radii: AppRadii.freshMorningTeal,
      cardShadows: AppShadows.lightCard,
      type: AppTypeSpec.freshMorningTeal,
      shapes: AppComponentShapes.freshMorningTeal,
    ),
    dark: AppThemeSpec(
      brightness: Brightness.dark,
      scheme: ColorScheme(
        brightness: Brightness.dark,
        primary: Color(0xFF7BD6BF),
        onPrimary: Color(0xFF04382F),
        primaryContainer: Color(0xFF145046),
        onPrimaryContainer: Color(0xFFC7F4E8),
        secondary: Color(0xFFFF9A84),
        onSecondary: Color(0xFF3F0E06),
        secondaryContainer: Color(0xFF5A2016),
        onSecondaryContainer: Color(0xFFFFDAD2),
        tertiary: Color(0xFFF0C36A),
        onTertiary: Color(0xFF3D2A00),
        tertiaryContainer: Color(0xFF45330D),
        onTertiaryContainer: Color(0xFFFFE7B8),
        error: Color(0xFFFF9A90),
        onError: Color(0xFF4A1512),
        errorContainer: Color(0xFF4A1512),
        onErrorContainer: Color(0xFFFFDAD6),
        surface: Color(0xFF0C1412),
        onSurface: Color(0xFFE9F3EE),
        surfaceDim: Color(0xFF0C1412),
        surfaceBright: Color(0xFF1E302B),
        surfaceContainerLowest: Color(0xFF141F1C),
        surfaceContainerLow: Color(0xFF101A17),
        surfaceContainer: Color(0xFF1B2B26),
        surfaceContainerHigh: Color(0xFF223A33),
        surfaceContainerHighest: Color(0xFF2A463E),
        onSurfaceVariant: Color(0xFFB1C6BB),
        outline: Color(0xFF7D9489),
        outlineVariant: Color(0xFF2A3C35),
        shadow: Color(0xFF000000),
        scrim: Color(0xFF000000),
        inverseSurface: Color(0xFF145046),
        onInverseSurface: Color(0xFFC7F4E8),
        inversePrimary: Color(0xFFFFDAD2),
        surfaceTint: Color(0xFF141F1C),
      ),
      semantic: AppSemanticColors.dark,
      radii: AppRadii.freshMorningTeal,
      cardShadows: AppShadows.none,
      type: AppTypeSpec.freshMorningTeal,
      shapes: AppComponentShapes.freshMorningTeal,
    ),
  );

  static const AppThemeBundle defaultBundle = freshMorningTeal;
}

/// 主题包令牌（ThemeExtension）：色板、语义色、圆角、卡片阴影、字阶、组件形态。
///
/// 组件/页面通过 [AppThemeTokens.of] 读取；没有挂该扩展的裸 `MaterialApp`
/// （单测等）回退到默认主题包 B，避免空指针。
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
  });

  final String bundleId;
  final ColorScheme scheme;
  final AppSemanticColors semantic;
  final AppRadii radii;
  final List<BoxShadow> cardShadows;
  final AppTypeSpec typeScale;
  final AppComponentShapes shapes;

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
  }) {
    return AppThemeTokens(
      bundleId: bundleId ?? this.bundleId,
      scheme: scheme ?? this.scheme,
      semantic: semantic ?? this.semantic,
      radii: radii ?? this.radii,
      cardShadows: cardShadows ?? this.cardShadows,
      typeScale: typeScale ?? this.typeScale,
      shapes: shapes ?? this.shapes,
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
    );
  }
}
