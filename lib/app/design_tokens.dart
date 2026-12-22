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
  /// 品牌色（沿用晨报 PDF 的 #D2503C）。
  static const Color brand = Color(0xFFD2503C);

  // ---- 亮色 ----
  static const Color lightCanvas = Color(0xFFF7F5F2);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightSunken = Color(0xFFF0ECE7);
  static const Color lightOn = Color(0xFF1C1A18);
  static const Color lightOnVariant = Color(0xFF5E5852);
  static const Color lightOutline = Color(0xFF8C857D);
  static const Color lightOutlineVariant = Color(0xFFE3DDD7);
  static const Color lightPrimary = Color(0xFFB8432F);
  static const Color lightPrimaryContainer = Color(0xFFFBE6E1);
  static const Color lightOnPrimaryContainer = Color(0xFF4A170E);

  // ---- 暗色 ----
  static const Color darkCanvas = Color(0xFF121110);
  static const Color darkCard = Color(0xFF1C1A18);
  static const Color darkSunken = Color(0xFF272320);
  static const Color darkOn = Color(0xFFF4F0EC);
  static const Color darkOnVariant = Color(0xFFC2BBB4);
  static const Color darkOutline = Color(0xFF8E877F);
  static const Color darkOutlineVariant = Color(0xFF3A3531);
  static const Color darkPrimary = Color(0xFFFF9A84);
  static const Color darkPrimaryContainer = Color(0xFF5C2016);
  static const Color darkOnPrimaryContainer = Color(0xFFFFDAD2);

  /// 亮/暗两套 ColorScheme。`surface` = 画布；`surfaceContainerLowest` = 卡片；
  /// `surfaceContainer` = 太阳底/胶囊；显式给定，避免 M3 动态取色把白纸染粉。
  static ColorScheme colorScheme(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const ColorScheme(
        brightness: Brightness.dark,
        primary: darkPrimary,
        onPrimary: Color(0xFF350D06),
        primaryContainer: darkPrimaryContainer,
        onPrimaryContainer: darkOnPrimaryContainer,
        secondary: Color(0xFFD8C2BA),
        onSecondary: Color(0xFF3A2A25),
        secondaryContainer: Color(0xFF3E2E28),
        onSecondaryContainer: Color(0xFFF5DED6),
        tertiary: Color(0xFFE8C36A),
        onTertiary: Color(0xFF3F2D00),
        tertiaryContainer: Color(0xFF43330F),
        onTertiaryContainer: Color(0xFFFFE7B8),
        error: Color(0xFFFF9A90),
        onError: Color(0xFF4A1512),
        errorContainer: Color(0xFF4A1512),
        onErrorContainer: Color(0xFFFFDAD6),
        surface: darkCanvas,
        onSurface: darkOn,
        surfaceDim: Color(0xFF121110),
        surfaceBright: Color(0xFF2A2725),
        surfaceContainerLowest: darkCard,
        surfaceContainerLow: Color(0xFF191715),
        surfaceContainer: darkSunken,
        surfaceContainerHigh: Color(0xFF2C2926),
        surfaceContainerHighest: Color(0xFF35312E),
        onSurfaceVariant: darkOnVariant,
        outline: darkOutline,
        outlineVariant: darkOutlineVariant,
        shadow: Color(0xFF000000),
        scrim: Color(0xFF000000),
        inverseSurface: Color(0xFFF4F0EC),
        onInverseSurface: Color(0xFF2F2B28),
        inversePrimary: lightPrimary,
        surfaceTint: darkCard,
      );
    }
    return const ColorScheme(
      brightness: Brightness.light,
      primary: lightPrimary,
      onPrimary: Color(0xFFFFFFFF),
      primaryContainer: lightPrimaryContainer,
      onPrimaryContainer: lightOnPrimaryContainer,
      secondary: Color(0xFF6E5A52),
      onSecondary: Color(0xFFFFFFFF),
      secondaryContainer: Color(0xFFF3E7E2),
      onSecondaryContainer: Color(0xFF3E2A24),
      tertiary: Color(0xFF8A5A00),
      onTertiary: Color(0xFFFFFFFF),
      tertiaryContainer: Color(0xFFFBEFD5),
      onTertiaryContainer: Color(0xFF3F2A00),
      error: Color(0xFFB3261E),
      onError: Color(0xFFFFFFFF),
      errorContainer: Color(0xFFFBE7E5),
      onErrorContainer: Color(0xFF410E0B),
      surface: lightCanvas,
      onSurface: lightOn,
      surfaceDim: Color(0xFFEFEBE6),
      surfaceBright: Color(0xFFFFFFFF),
      surfaceContainerLowest: lightCard,
      surfaceContainerLow: Color(0xFFFAF8F6),
      surfaceContainer: lightSunken,
      surfaceContainerHigh: Color(0xFFECE7E1),
      surfaceContainerHighest: Color(0xFFE6E0DA),
      onSurfaceVariant: lightOnVariant,
      outline: lightOutline,
      outlineVariant: lightOutlineVariant,
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
      inverseSurface: Color(0xFF2F2B28),
      onInverseSurface: Color(0xFFF5F1ED),
      inversePrimary: Color(0xFFFFB4A4),
      surfaceTint: lightCanvas,
    );
  }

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

/// 圆角标尺 8 / 12 / 16 / 20，底部弹层 28。
abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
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

/// 卡片层级：亮色用「极轻阴影 + 细描边」，暗色只用描边（阴影在深色不可见）。
abstract final class AppShadows {
  static const List<BoxShadow> lightCard = [
    BoxShadow(
      color: Color(0x12000000),
      blurRadius: 14,
      offset: Offset(0, 4),
    ),
    BoxShadow(
      color: Color(0x0A000000),
      blurRadius: 2,
      offset: Offset(0, 1),
    ),
  ];

  static const List<BoxShadow> none = [];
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
    success: Color(0xFF2E6B3E),
    successContainer: Color(0xFFE2F0E5),
    onSuccessContainer: Color(0xFF17381E),
    warning: Color(0xFF8A5A00),
    warningContainer: Color(0xFFFBEFD5),
    onWarningContainer: Color(0xFF3F2A00),
    danger: Color(0xFFB3261E),
    dangerContainer: Color(0xFFFBE7E5),
    onDangerContainer: Color(0xFF410E0B),
    info: Color(0xFF1F5FA8),
    infoContainer: Color(0xFFE4EEF9),
    onInfoContainer: Color(0xFF0E2B4D),
  );

  static const AppSemanticColors dark = AppSemanticColors(
    success: Color(0xFF7FCB92),
    successContainer: Color(0xFF1F3A26),
    onSuccessContainer: Color(0xFFC9EFD2),
    warning: Color(0xFFF0C36A),
    warningContainer: Color(0xFF43330F),
    onWarningContainer: Color(0xFFFFE7B8),
    danger: Color(0xFFFF9A90),
    dangerContainer: Color(0xFF4A1512),
    onDangerContainer: Color(0xFFFFDAD6),
    info: Color(0xFF8FBCF5),
    infoContainer: Color(0xFF17304D),
    onInfoContainer: Color(0xFFD4E5FF),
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

/// 字阶：display / title / body / caption 的 size / weight / height。
///
/// 系统字体（不下载字体）。颜色显式给定，避免 `defaultTextTheme.merge` 把
/// 未指定颜色的样式落回纯黑/纯白。
abstract final class AppTypography {
  static TextTheme textTheme(ColorScheme scheme) {
    final on = scheme.onSurface;
    final onVariant = scheme.onSurfaceVariant;
    return TextTheme(
      displayLarge: TextStyle(
        fontSize: 48,
        fontWeight: FontWeight.w700,
        height: 1.05,
        color: on,
      ),
      displayMedium: TextStyle(
        fontSize: 44,
        fontWeight: FontWeight.w700,
        height: 1.05,
        color: on,
      ),
      displaySmall: TextStyle(
        fontSize: 34,
        fontWeight: FontWeight.w700,
        height: 1.1,
        color: on,
      ),
      headlineLarge: TextStyle(
        fontSize: 30,
        fontWeight: FontWeight.w700,
        height: 1.2,
        color: on,
      ),
      headlineMedium: TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        height: 1.25,
        color: on,
      ),
      headlineSmall: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 1.3,
        color: on,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        height: 1.3,
        color: on,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.35,
        color: on,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.35,
        color: on,
      ),
      bodyLarge: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: on,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: on,
      ),
      bodySmall: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: onVariant,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.25,
        color: on,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.25,
        color: onVariant,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        height: 1.25,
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
