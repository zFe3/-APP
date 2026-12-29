import 'package:material_ui/material_ui.dart';

import 'design_tokens.dart';

/// 主题组装器：`ThemeData` 只从 [AppThemeBundle] / [AppThemeSpec] 生成。
///
/// R28 阶段二 2B 起默认主题包 = **Mochi**（`AppThemeBundles.mochi`，单主题；
/// 替换 R20/R23 的 B 晨光青绿）。不提供切换入口/持久化；组件/页面统一从
/// `Theme` 与 [AppThemeTokens]（含 [MochiColors]）取值。
///
/// 只覆盖视觉（颜色、字阶、圆角、间距、描边、阴影、按压态），不改任何业务结构。
/// Mochi 口径：正文卡片/行/按钮/分段无阴影无描边；阴影白名单 = 底栏、浮层外框、
/// FAB、菜单、Toast、开关拇指。
abstract final class AppTheme {
  /// 默认主题包（Mochi）。
  static AppThemeBundle get defaultBundle => AppThemeBundles.defaultBundle;

  static ThemeData light() => build(defaultBundle, Brightness.light);

  static ThemeData dark() => build(defaultBundle, Brightness.dark);

  static ThemeData of(Brightness brightness) => build(defaultBundle, brightness);

  static ThemeData build(AppThemeBundle bundle, Brightness brightness) {
    final spec = bundle.specFor(brightness);
    final isDark = brightness == Brightness.dark;
    final scheme = spec.scheme;
    final semantic = spec.semantic;
    final radii = spec.radii;
    final shapes = spec.shapes;
    final mochi = spec.mochiColors;
    final textTheme = AppTypography.textTheme(scheme, spec.type);
    final canvas = mochi.canvas;
    final card = mochi.card;
    final card2 = mochi.card2;
    final divider = mochi.divider;
    final track = mochi.track;

    final radiusCard = BorderRadius.circular(shapes.cardRadius);
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(shapes.buttonRadius),
    );
    final textButtonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(shapes.textButtonRadius),
    );
    final inputRadius = BorderRadius.circular(shapes.inputRadius);

    final primaryButtonStyle = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(
        Size(64, AppSizes.buttonHeight),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.md),
      ),
      shape: WidgetStatePropertyAll(buttonShape),
      textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
      backgroundColor: WidgetStatePropertyAll(mochi.primary),
      foregroundColor: WidgetStatePropertyAll(mochi.onPrimary),
      overlayColor: WidgetStatePropertyAll(
        mochi.onPrimary.withValues(alpha: 0.12),
      ),
      elevation: const WidgetStatePropertyAll(0),
      animationDuration: AppMotion.press,
      tapTargetSize: MaterialTapTargetSize.padded,
    );

    const minimumTouch = Size(48, 48);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: canvas,
      canvasColor: canvas,
      cardColor: card,
      dividerColor: divider,
      disabledColor: mochi.ink3,
      textTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[
        semantic,
        AppThemeTokens.fromSpec(bundleId: bundle.id, spec: spec),
      ],
      appBarTheme: AppBarThemeData(
        backgroundColor: canvas,
        foregroundColor: mochi.ink,
        surfaceTintColor: canvas,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: AppSizes.appBarHeight,
        titleSpacing: 0,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: mochi.ink,
        ),
        iconTheme: IconThemeData(color: mochi.ink, size: 22),
        actionsIconTheme: IconThemeData(color: mochi.ink, size: 22),
      ),
      cardTheme: CardThemeData(
        color: card,
        surfaceTintColor: card,
        shadowColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: radiusCard),
      ),
      filledButtonTheme: FilledButtonThemeData(style: primaryButtonStyle),
      elevatedButtonTheme: ElevatedButtonThemeData(style: primaryButtonStyle),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size(64, AppSizes.buttonHeight),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(
              horizontal: AppSpacing.xl,
              vertical: AppSpacing.md,
            ),
          ),
          shape: WidgetStatePropertyAll(buttonShape),
          textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
          backgroundColor: WidgetStatePropertyAll(mochi.secondaryBtn),
          foregroundColor: WidgetStatePropertyAll(mochi.ink),
          side: const WidgetStatePropertyAll(BorderSide.none),
          elevation: const WidgetStatePropertyAll(0),
          animationDuration: AppMotion.press,
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, 44)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
          ),
          shape: WidgetStatePropertyAll(textButtonShape),
          textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
          foregroundColor: WidgetStatePropertyAll(
            isDark ? mochi.primaryText : mochi.primary2,
          ),
          overlayColor: WidgetStatePropertyAll(
            mochi.primary.withValues(alpha: 0.08),
          ),
          animationDuration: AppMotion.press,
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(minimumTouch),
          foregroundColor: WidgetStatePropertyAll(mochi.ink2),
          overlayColor: WidgetStatePropertyAll(
            mochi.primary.withValues(alpha: 0.08),
          ),
          animationDuration: AppMotion.press,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: card2,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 14,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(color: mochi.ink2),
        labelStyle: textTheme.bodyMedium?.copyWith(color: mochi.ink2),
        floatingLabelStyle: textTheme.bodySmall?.copyWith(
          color: isDark ? mochi.primaryText : mochi.primary2,
          fontWeight: FontWeight.w600,
        ),
        helperStyle: textTheme.bodySmall?.copyWith(color: mochi.ink2),
        errorStyle: textTheme.bodySmall?.copyWith(color: semantic.danger),
        prefixIconColor: mochi.ink2,
        suffixIconColor: mochi.ink2,
        border: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: mochi.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: semantic.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: semantic.danger, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: track,
        selectedColor: mochi.primaryContainer,
        disabledColor: track.withValues(alpha: 0.55),
        checkmarkColor: mochi.primary,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(shapes.chipRadius),
        ),
        labelStyle: textTheme.labelMedium?.copyWith(
          color: mochi.ink2,
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: isDark ? mochi.primaryText : mochi.primary2,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        labelPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        elevation: 0,
        pressElevation: 0,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        surfaceTintColor: card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(shapes.dialogRadius),
        ),
        titleTextStyle: textTheme.titleLarge?.copyWith(color: mochi.ink),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: mochi.ink2,
          height: 1.5,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: card,
        modalBackgroundColor: card,
        surfaceTintColor: card,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: true,
        dragHandleColor: mochi.ink3.withValues(alpha: 0.45),
        dragHandleSize: const Size(36, 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(shapes.sheetRadius),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        modalBarrierColor: Colors.black.withValues(alpha: isDark ? 0.62 : 0.4),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: mochi.toastBg,
        actionTextColor: MochiColors.dark.primaryText,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: mochi.toastFg,
          fontWeight: FontWeight.w500,
        ),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(shapes.buttonRadius),
        ),
        insetPadding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        showCloseIcon: false,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: mochi.ink2,
        textColor: mochi.ink,
        titleTextStyle: textTheme.titleMedium?.copyWith(
          color: mochi.ink,
          fontSize: 15.5,
        ),
        subtitleTextStyle: textTheme.bodySmall?.copyWith(color: mochi.ink2),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xs,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(shapes.inputRadius),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: divider,
        thickness: 1,
        space: 1,
      ),
      tooltipTheme: TooltipThemeData(
        textStyle: textTheme.bodySmall?.copyWith(
          color: mochi.toastFg,
          fontSize: 11.5,
        ),
        decoration: BoxDecoration(
          color: mochi.toastBg,
          borderRadius: BorderRadius.circular(radii.sm),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        waitDuration: const Duration(milliseconds: 400),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: mochi.primary,
        linearTrackColor: track,
        circularTrackColor: track,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return mochi.card;
          }
          return Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return mochi.switchOff.withValues(alpha: 0.5);
          }
          return states.contains(WidgetState.selected)
              ? mochi.switchOn
              : mochi.switchOff;
        }),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        overlayColor: WidgetStatePropertyAll(
          mochi.primary.withValues(alpha: 0.08),
        ),
        materialTapTargetSize: MaterialTapTargetSize.padded,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: mochi.primary,
        foregroundColor: mochi.onPrimary,
        elevation: 3,
        focusElevation: 3,
        hoverElevation: 3,
        highlightElevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(shapes.fabRadius),
        ),
      ),
      // 分段/滑杆等其它组件统一跟随 Mochi 主色；不引额外包。
      sliderTheme: SliderThemeData(
        activeTrackColor: mochi.primary,
        inactiveTrackColor: track,
        thumbColor: mochi.primary,
        overlayColor: mochi.primary.withValues(alpha: 0.12),
      ),
    );
  }
}
