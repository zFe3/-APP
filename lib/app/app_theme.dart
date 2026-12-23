import 'package:material_ui/material_ui.dart';

import 'design_tokens.dart';

/// 主题组装器：`ThemeData` 只从 [AppThemeBundle] / [AppThemeSpec] 生成。
///
/// 主题包 = 一套风格的数据（id/显示名 + 亮/暗 `AppThemeSpec`：ColorScheme、语义色、
/// 圆角、卡片阴影、字阶、组件形态）。本轮实装默认包 **B 晨光青绿**
/// （`AppThemeBundles.freshMorningTeal`）；不提供切换入口/持久化，后续多主题时
/// 增补 bundle 并让入口选择即可；组件/页面统一从 `Theme` 与 `AppThemeTokens` 取值。
///
/// 只覆盖视觉（颜色、字阶、圆角、间距、描边、阴影、按压态），不改任何业务结构。
abstract final class AppTheme {
  /// 默认主题包（B 晨光青绿）。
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
    final textTheme = AppTypography.textTheme(scheme, spec.type);
    final card = scheme.surfaceContainerLowest;
    final canvas = scheme.surface;
    final sunken = scheme.surfaceContainer;
    final outlineVariant = scheme.outlineVariant;
    final outline = scheme.outline;

    final shapeCard = RoundedRectangleBorder(
      borderRadius:
          BorderRadius.all(Radius.circular(shapes.cardRadius)),
      side: BorderSide(
        color: outlineVariant,
        width: shapes.cardBorderWidth,
      ),
    );
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(shapes.buttonRadius)),
    );
    final textButtonShape = RoundedRectangleBorder(
      borderRadius:
          BorderRadius.all(Radius.circular(shapes.textButtonRadius)),
    );
    final inputRadius = BorderRadius.all(Radius.circular(shapes.inputRadius));

    final primaryButtonStyle = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(
        Size(64, AppSizes.buttonHeight),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.md),
      ),
      shape: WidgetStatePropertyAll(buttonShape),
      textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
      elevation: const WidgetStatePropertyAll(0),
      animationDuration: AppMotion.press,
      tapTargetSize: MaterialTapTargetSize.padded,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: canvas,
      canvasColor: canvas,
      cardColor: card,
      dividerColor: outlineVariant,
      textTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[
        semantic,
        AppThemeTokens.fromSpec(bundleId: bundle.id, spec: spec),
      ],
      appBarTheme: AppBarThemeData(
        backgroundColor: canvas,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: canvas,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: AppSizes.appBarHeight,
        titleSpacing: AppSpacing.lg,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
        iconTheme: IconThemeData(color: scheme.onSurface, size: AppSizes.iconLg),
        actionsIconTheme:
            IconThemeData(color: scheme.onSurface, size: AppSizes.iconLg),
      ),
      cardTheme: CardThemeData(
        color: card,
        surfaceTintColor: card,
        shadowColor: isDark ? Colors.transparent : const Color(0xFF000000),
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: shapeCard,
      ),
      filledButtonTheme: FilledButtonThemeData(style: primaryButtonStyle),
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
          foregroundColor: WidgetStatePropertyAll(scheme.primary),
          side: WidgetStatePropertyAll(
            BorderSide(color: outline.withValues(alpha: 0.7), width: 1),
          ),
          elevation: const WidgetStatePropertyAll(0),
          animationDuration: AppMotion.press,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, 40)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
          ),
          shape: WidgetStatePropertyAll(textButtonShape),
          textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
          foregroundColor: WidgetStatePropertyAll(scheme.primary),
          animationDuration: AppMotion.press,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStatePropertyAll(scheme.onSurfaceVariant),
          overlayColor: WidgetStatePropertyAll(
            scheme.primary.withValues(alpha: 0.08),
          ),
          animationDuration: AppMotion.press,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: sunken,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 14,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        floatingLabelStyle: textTheme.bodySmall?.copyWith(
          color: scheme.primary,
          fontWeight: FontWeight.w600,
        ),
        helperStyle: textTheme.bodySmall,
        errorStyle: textTheme.bodySmall?.copyWith(
          color: semantic.danger,
        ),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
        border: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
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
        backgroundColor: sunken,
        selectedColor: scheme.primaryContainer,
        disabledColor: sunken.withValues(alpha: 0.55),
        checkmarkColor: scheme.primary,
        side: BorderSide(color: outlineVariant),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(shapes.chipRadius)),
        ),
        labelStyle: textTheme.labelMedium?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: scheme.onPrimaryContainer,
          fontWeight: FontWeight.w700,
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
          borderRadius:
              BorderRadius.all(Radius.circular(shapes.dialogRadius)),
        ),
        titleTextStyle: textTheme.titleLarge?.copyWith(color: scheme.onSurface),
        contentTextStyle:
            textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: card,
        modalBackgroundColor: card,
        surfaceTintColor: card,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: true,
        dragHandleColor: scheme.onSurfaceVariant.withValues(alpha: 0.35),
        dragHandleSize: const Size(36, 4),
        shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(shapes.sheetRadius)),
        ),
        clipBehavior: Clip.antiAlias,
        modalBarrierColor: Colors.black.withValues(alpha: isDark ? 0.62 : 0.4),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        actionTextColor: scheme.inversePrimary,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.all(Radius.circular(shapes.buttonRadius)),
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
        iconColor: scheme.onSurfaceVariant,
        textColor: scheme.onSurface,
        titleTextStyle: textTheme.titleMedium?.copyWith(color: scheme.onSurface),
        subtitleTextStyle:
            textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xs,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(shapes.inputRadius)),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: outlineVariant,
        thickness: 1,
        space: 1,
      ),
      tooltipTheme: TooltipThemeData(
        textStyle: textTheme.bodySmall?.copyWith(
          color: scheme.onInverseSurface,
        ),
        decoration: BoxDecoration(
          color: scheme.inverseSurface,
          borderRadius: radii.smAll,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        waitDuration: const Duration(milliseconds: 400),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: sunken,
        circularTrackColor: sunken,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(shapes.fabRadius)),
        ),
      ),
    );
  }
}
