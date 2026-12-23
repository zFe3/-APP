import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/app_theme.dart';
import 'package:student_overview/app/design_tokens.dart';

/// R20 W1：ThemeData 亮/暗两套的 colorScheme、字阶与组件主题。
void main() {
  group('亮色主题', () {
    final theme = AppTheme.light();

    test('colorScheme 与基础色', () {
      final s = theme.colorScheme;
      expect(theme.brightness, Brightness.light);
      expect(theme.useMaterial3, isTrue);
      expect(s.brightness, Brightness.light);
      expect(s.primary, AppColors.lightPrimary);
      expect(s.onPrimary, const Color(0xFFFFFFFF));
      expect(s.surface, AppColors.lightCanvas);
      expect(s.surfaceContainerLowest, AppColors.lightCard);
      expect(s.surfaceContainer, AppColors.lightSunken);
      expect(s.onSurface, AppColors.lightOn);
      expect(s.onSurfaceVariant, AppColors.lightOnVariant);
      expect(theme.scaffoldBackgroundColor, AppColors.lightCanvas);
      expect(theme.canvasColor, AppColors.lightCanvas);
      expect(theme.cardColor, AppColors.lightCard);
    });

    test('语义色扩展随主题挂载', () {
      final sem = theme.extension<AppSemanticColors>();
      expect(sem, isNotNull);
      expect(sem, AppSemanticColors.light);
      expect(sem!.success, AppSemanticColors.light.success);
      expect(sem.danger, AppSemanticColors.light.danger);
    });

    test('字阶：display/title/body/caption 的 size/weight/height 且颜色显式', () {
      final t = theme.textTheme;
      expect(t.displayMedium!.fontSize, 46);
      expect(t.displayMedium!.fontWeight, FontWeight.w700);
      expect(t.displayMedium!.height, 1.05);
      expect(t.titleLarge!.fontSize, 20);
      expect(t.titleLarge!.fontWeight, FontWeight.w700);
      expect(t.titleMedium!.fontSize, 16);
      expect(t.titleMedium!.fontWeight, FontWeight.w600);
      expect(t.bodyMedium!.fontSize, 15);
      expect(t.bodyMedium!.height, 1.55);
      expect(t.bodySmall!.fontSize, 13);
      expect(t.bodySmall!.color, AppColors.lightOnVariant);
      expect(t.labelLarge!.fontSize, 13.5);
      expect(t.labelLarge!.fontWeight, FontWeight.w600);
      // 亮色下所有正文/标题样式都必须显式带颜色，不能落回纯黑/纯白。
      expect(t.titleMedium!.color, AppColors.lightOn);
      expect(t.bodyMedium!.color, AppColors.lightOn);
      expect(t.labelMedium!.color, AppColors.lightOnVariant);
    });

    test('AppBar：画布底、无阴影、左对齐、标题 20/w700', () {
      final appBar = theme.appBarTheme;
      expect(appBar.backgroundColor, AppColors.lightCanvas);
      expect(appBar.elevation, 0);
      expect(appBar.scrolledUnderElevation, 0);
      expect(appBar.centerTitle, isFalse);
      expect(appBar.toolbarHeight, AppSizes.appBarHeight);
      expect(appBar.titleTextStyle!.fontSize, 20);
      expect(appBar.titleTextStyle!.fontWeight, FontWeight.w700);
      expect(appBar.foregroundColor, AppColors.lightOn);
    });

    test('卡片：纸面白、零 elevation、16 圆角 + 细描边', () {
      final card = theme.cardTheme;
      expect(card.color, AppColors.lightCard);
      expect(card.elevation, 0);
      expect(card.margin, EdgeInsets.zero);
      final shape = card.shape! as RoundedRectangleBorder;
      expect(shape.borderRadius, AppRadius.lgAll);
      expect(shape.side.color, AppColors.lightOutlineVariant);
    });

    test('按钮层级：Filled 主 / Outlined 次 / Text 文本', () {
      final filled = theme.filledButtonTheme.style!;
      final outlined = theme.outlinedButtonTheme.style!;
      final text = theme.textButtonTheme.style!;
      expect(filled.shape!.resolve({}), isA<RoundedRectangleBorder>());
      final filledShape = filled.shape!.resolve({})! as RoundedRectangleBorder;
      expect(filledShape.borderRadius, AppRadius.mdAll);
      expect(filled.minimumSize!.resolve({})!.height, AppSizes.buttonHeight);
      expect(filled.textStyle!.resolve({})!.fontWeight, FontWeight.w600);
      // 主按钮默认走 colorScheme.primary/onPrimary（M3 默认），不被主题覆盖掉。
      expect(filled.backgroundColor, isNull);
      expect(outlined.foregroundColor!.resolve({}), AppColors.lightPrimary);
      expect(
        outlined.side!.resolve({})!.color,
        AppColors.lightOutline.withValues(alpha: 0.7),
      );
      expect(text.foregroundColor!.resolve({}), AppColors.lightPrimary);
      expect(filled.animationDuration, AppMotion.press);
    });

    test('输入框：填充太阳底、12 圆角、聚焦主色 1.5 描边', () {
      final input = theme.inputDecorationTheme;
      expect(input.filled, isTrue);
      expect(input.fillColor, AppColors.lightSunken);
      expect(input.contentPadding, isNotNull);
      final focused = input.focusedBorder! as OutlineInputBorder;
      expect(focused.borderRadius, AppRadius.mdAll);
      expect(focused.borderSide.color, AppColors.lightPrimary);
      expect(focused.borderSide.width, 1.5);
      final enabled = input.enabledBorder! as OutlineInputBorder;
      expect(enabled.borderSide.color, AppColors.lightOutlineVariant);
    });

    test('芯片：默认太阳底、选中 primaryContainer、全 pill 999', () {
      final chip = theme.chipTheme;
      expect(chip.backgroundColor, AppColors.lightSunken);
      expect(chip.selectedColor, AppColors.lightPrimaryContainer);
      expect(chip.checkmarkColor, AppColors.lightPrimary);
      expect(
        chip.shape,
        const RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
      );
    });

    test('SnackBar / 弹层 / 对话框 / 列表项', () {
      final snack = theme.snackBarTheme;
      expect(snack.behavior, SnackBarBehavior.floating);
      expect(
        snack.backgroundColor,
        AppColors.colorScheme(Brightness.light).inverseSurface,
      );
      expect(
        (snack.shape! as RoundedRectangleBorder).borderRadius,
        AppRadius.mdAll,
      );

      final sheet = theme.bottomSheetTheme;
      expect(sheet.backgroundColor, AppColors.lightCard);
      expect(sheet.showDragHandle, isTrue);
      final sheetShape = sheet.shape! as RoundedRectangleBorder;
      expect(sheetShape.borderRadius, AppRadius.sheetTop);
      expect(sheet.clipBehavior, Clip.antiAlias);

      final dialog = theme.dialogTheme;
      expect(dialog.backgroundColor, AppColors.lightCard);
      expect(
        (dialog.shape! as RoundedRectangleBorder).borderRadius,
        AppRadius.lgAll,
      );

      final tile = theme.listTileTheme;
      expect(tile.titleTextStyle!.fontSize, 16);
      expect(tile.subtitleTextStyle!.fontSize, 13);
      expect(tile.titleTextStyle!.color, AppColors.lightOn);
    });
  });

  group('暗色主题', () {
    final theme = AppTheme.dark();

    test('colorScheme 与基础色', () {
      final s = theme.colorScheme;
      expect(theme.brightness, Brightness.dark);
      expect(s.brightness, Brightness.dark);
      expect(s.primary, AppColors.darkPrimary);
      expect(s.onPrimary, const Color(0xFF04382F));
      expect(s.surface, AppColors.darkCanvas);
      expect(s.surfaceContainerLowest, AppColors.darkCard);
      expect(s.surfaceContainer, AppColors.darkSunken);
      expect(s.onSurface, AppColors.darkOn);
      expect(s.onSurfaceVariant, AppColors.darkOnVariant);
      expect(theme.scaffoldBackgroundColor, AppColors.darkCanvas);
      expect(theme.extension<AppSemanticColors>(), AppSemanticColors.dark);
    });

    test('字阶颜色与卡片/按钮/弹层跟随暗色', () {
      final t = theme.textTheme;
      expect(t.bodyMedium!.color, AppColors.darkOn);
      expect(t.bodySmall!.color, AppColors.darkOnVariant);
      expect(theme.cardTheme.color, AppColors.darkCard);
      expect(theme.filledButtonTheme.style!.foregroundColor, isNull);
      expect(theme.bottomSheetTheme.backgroundColor, AppColors.darkCard);
      expect(
        theme.snackBarTheme.backgroundColor,
        AppColors.colorScheme(Brightness.dark).inverseSurface,
      );
      final tile = theme.listTileTheme;
      expect(tile.titleTextStyle!.color, AppColors.darkOn);
      expect(theme.dialogTheme.backgroundColor, AppColors.darkCard);
    });
  });

  group('AppTheme.of', () {
    test('按亮度分发', () {
      expect(AppTheme.of(Brightness.light).brightness, Brightness.light);
      expect(AppTheme.of(Brightness.dark).brightness, Brightness.dark);
    });
  });
}
