import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/app_theme.dart';
import 'package:student_overview/app/design_tokens.dart';

/// R28 阶段二 2B：ThemeData 亮/暗两套的 colorScheme、字阶与组件主题（Mochi）。
///
/// 令牌数值与对比度由 `mochi_tokens_test.dart` 锁定；本文件保留 ThemeData 各组件
/// 主题（AppBar / 卡片 / 按钮 / 输入框 / 芯片 / 弹层 / 列表项）的 Mochi 断言。
void main() {
  group('亮色主题', () {
    final theme = AppTheme.light();

    test('colorScheme 与基础色', () {
      final s = theme.colorScheme;
      expect(theme.brightness, Brightness.light);
      expect(theme.useMaterial3, isTrue);
      expect(s.brightness, Brightness.light);
      expect(s.primary, AppColors.lightPrimary);
      expect(s.primary, const Color(0xFF3C6CF5));
      expect(s.onPrimary, const Color(0xFFFFFFFF));
      expect(s.surface, AppColors.lightCanvas);
      expect(s.surfaceContainerLowest, AppColors.lightCard);
      expect(s.surfaceContainerLow, AppColors.lightCard2);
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

    test('字阶：display/title/body/label 的 size/weight/height 且颜色显式', () {
      final t = theme.textTheme;
      expect(t.displayLarge!.fontSize, 32);
      expect(t.displayLarge!.fontWeight, FontWeight.w700);
      expect(t.displayMedium!.fontSize, 42);
      expect(t.displayMedium!.fontWeight, FontWeight.w700);
      expect(t.displayMedium!.height, 1.05);
      expect(t.titleLarge!.fontSize, 18);
      expect(t.titleLarge!.fontWeight, FontWeight.w700);
      expect(t.titleMedium!.fontSize, 15.5);
      expect(t.titleMedium!.fontWeight, FontWeight.w600);
      expect(t.titleSmall!.fontSize, 13.5);
      expect(t.titleSmall!.fontWeight, FontWeight.w600);
      expect(t.bodyMedium!.fontSize, 13.5);
      expect(t.bodyMedium!.height, 1.5);
      expect(t.bodySmall!.fontSize, 11);
      expect(t.bodySmall!.fontWeight, FontWeight.w400);
      expect(t.bodySmall!.color, AppColors.lightOnVariant);
      expect(t.labelLarge!.fontSize, 13);
      expect(t.labelLarge!.fontWeight, FontWeight.w600);
      // 亮色下所有正文/标题样式都必须显式带颜色，不能落回纯黑/纯白。
      expect(t.titleMedium!.color, AppColors.lightOn);
      expect(t.bodyMedium!.color, AppColors.lightOn);
      expect(t.labelMedium!.color, AppColors.lightOnVariant);
    });

    test('AppBar：画布底、无阴影、左对齐、标题 17/w700', () {
      final appBar = theme.appBarTheme;
      expect(appBar.backgroundColor, AppColors.lightCanvas);
      expect(appBar.elevation, 0);
      expect(appBar.scrolledUnderElevation, 0);
      expect(appBar.centerTitle, isFalse);
      expect(appBar.toolbarHeight, AppSizes.appBarHeight);
      expect(appBar.titleTextStyle!.fontSize, 17);
      expect(appBar.titleTextStyle!.fontWeight, FontWeight.w700);
      expect(appBar.titleTextStyle!.color, AppColors.lightOn);
      expect(appBar.foregroundColor, AppColors.lightOn);
    });

    test('卡片：纸面白、零 elevation、26 圆角、无描边无阴影', () {
      final card = theme.cardTheme;
      expect(card.color, AppColors.lightCard);
      expect(card.elevation, 0);
      expect(card.margin, EdgeInsets.zero);
      expect(card.shadowColor, Colors.transparent);
      final shape = card.shape! as RoundedRectangleBorder;
      expect(shape.borderRadius, AppRadius.cardAll);
      expect(shape.borderRadius, const BorderRadius.all(Radius.circular(26)));
      // Mochi：正文卡片无描边（阴影只给底栏/浮层/FAB/菜单/Toast/开关）。
      expect(shape.side, BorderSide.none);
    });

    test('按钮层级：Filled 主 / Outlined 次 / Text 文本', () {
      final filled = theme.filledButtonTheme.style!;
      final outlined = theme.outlinedButtonTheme.style!;
      final text = theme.textButtonTheme.style!;
      expect(filled.shape!.resolve({}), isA<RoundedRectangleBorder>());
      final filledShape = filled.shape!.resolve({})! as RoundedRectangleBorder;
      expect(filledShape.borderRadius, AppRadius.lgAll);
      expect(filled.minimumSize!.resolve({})!.height, AppSizes.buttonHeight);
      final filledText = filled.textStyle!.resolve({})!;
      expect(filledText.fontSize, 13);
      expect(filledText.fontWeight, FontWeight.w600);
      // 主按钮：显式主色底 + onPrimary 字（Mochi 不再走 M3 默认，暗色也不再是 null）。
      expect(filled.backgroundColor!.resolve({}), AppColors.lightPrimary);
      expect(filled.foregroundColor!.resolve({}), const Color(0xFFFFFFFF));
      // 次按钮：软色底（secondaryBtn）+ 正文色字、无描边、16 圆角。
      expect(outlined.foregroundColor!.resolve({}), AppColors.lightOn);
      expect(
        outlined.backgroundColor!.resolve({}),
        MochiColors.light.secondaryBtn,
      );
      expect(outlined.side!.resolve({}), BorderSide.none);
      final outlinedShape =
          outlined.shape!.resolve({})! as RoundedRectangleBorder;
      expect(outlinedShape.borderRadius, AppRadius.lgAll);
      // 文本按钮：主色文字（Mochi 亮色小字用 primary2）+ 12 圆角。
      expect(text.foregroundColor!.resolve({}), AppColors.lightPrimary2);
      expect(
        (text.shape!.resolve({})! as RoundedRectangleBorder).borderRadius,
        AppRadius.mdAll,
      );
      expect(filled.animationDuration, AppMotion.press);
    });

    test('输入框：填充 card2、14 圆角、无边框、聚焦主色 1.5 描边', () {
      final input = theme.inputDecorationTheme;
      expect(input.filled, isTrue);
      expect(input.fillColor, AppColors.lightCard2);
      expect(input.fillColor, const Color(0xFFF7F8FB));
      expect(input.contentPadding, isNotNull);
      final focused = input.focusedBorder! as OutlineInputBorder;
      expect(focused.borderRadius, const BorderRadius.all(Radius.circular(14)));
      expect(focused.borderSide.color, AppColors.lightPrimary);
      expect(focused.borderSide.width, 1.5);
      // 默认/启用态无边框（Mochi 输入框以填充而非描边区分层级）。
      final base = input.border! as OutlineInputBorder;
      expect(base.borderRadius, const BorderRadius.all(Radius.circular(14)));
      expect(base.borderSide, BorderSide.none);
      final enabled = input.enabledBorder! as OutlineInputBorder;
      expect(enabled.borderSide, BorderSide.none);
      expect(enabled.borderRadius, const BorderRadius.all(Radius.circular(14)));
    });

    test('芯片：默认 track 底、选中 primaryContainer、全 pill 999、无描边', () {
      final chip = theme.chipTheme;
      expect(chip.backgroundColor, MochiColors.light.track);
      expect(chip.backgroundColor, AppColors.lightSunken);
      expect(chip.selectedColor, AppColors.lightPrimaryContainer);
      expect(chip.checkmarkColor, AppColors.lightPrimary);
      expect(chip.side, BorderSide.none);
      expect(
        chip.shape,
        const RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
      );
    });

    test('SnackBar / 弹层 / 对话框 / 列表项', () {
      final snack = theme.snackBarTheme;
      expect(snack.behavior, SnackBarBehavior.floating);
      // Toast 底：亮色也用深卡（#1C1C1E），不是 inverseSurface 的旧口径。
      expect(snack.backgroundColor, MochiColors.light.toastBg);
      expect(snack.backgroundColor, const Color(0xFF1C1C1E));
      expect(snack.contentTextStyle!.color, MochiColors.light.toastFg);
      expect(
        (snack.shape! as RoundedRectangleBorder).borderRadius,
        const BorderRadius.all(Radius.circular(16)),
      );
      expect(snack.elevation, 0);

      final sheet = theme.bottomSheetTheme;
      expect(sheet.backgroundColor, AppColors.lightCard);
      expect(sheet.showDragHandle, isTrue);
      expect(sheet.dragHandleSize, const Size(36, 4));
      final sheetShape = sheet.shape! as RoundedRectangleBorder;
      expect(sheetShape.borderRadius, AppRadius.sheetTop);
      expect(sheetShape.borderRadius, const BorderRadius.vertical(top: Radius.circular(28)));
      expect(sheet.clipBehavior, Clip.antiAlias);

      final dialog = theme.dialogTheme;
      expect(dialog.backgroundColor, AppColors.lightCard);
      expect(
        (dialog.shape! as RoundedRectangleBorder).borderRadius,
        AppRadius.cardAll,
      );
      expect(
        (dialog.shape! as RoundedRectangleBorder).borderRadius,
        const BorderRadius.all(Radius.circular(26)),
      );

      final tile = theme.listTileTheme;
      expect(tile.titleTextStyle!.fontSize, 15.5);
      expect(tile.titleTextStyle!.fontWeight, FontWeight.w600);
      expect(tile.subtitleTextStyle!.fontSize, 11);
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
      expect(s.primary, const Color(0xFF7EA2FF));
      expect(s.onPrimary, const Color(0xFF0A1020));
      expect(s.surface, AppColors.darkCanvas);
      expect(s.surfaceContainerLowest, AppColors.darkCard);
      expect(s.surfaceContainerLow, AppColors.darkCard2);
      expect(s.surfaceContainer, AppColors.darkSunken);
      expect(s.onSurface, AppColors.darkOn);
      expect(s.onSurfaceVariant, AppColors.darkOnVariant);
      expect(theme.scaffoldBackgroundColor, AppColors.darkCanvas);
      expect(theme.canvasColor, AppColors.darkCanvas);
      expect(theme.cardColor, AppColors.darkCard);
      expect(theme.extension<AppSemanticColors>(), AppSemanticColors.dark);
    });

    test('字阶颜色与卡片/按钮/弹层跟随暗色', () {
      final t = theme.textTheme;
      expect(t.bodyMedium!.color, AppColors.darkOn);
      expect(t.bodySmall!.color, AppColors.darkOnVariant);
      expect(theme.cardTheme.color, AppColors.darkCard);
      final cardShape = theme.cardTheme.shape! as RoundedRectangleBorder;
      expect(cardShape.borderRadius, AppRadius.cardAll);
      expect(cardShape.side, BorderSide.none);
      // 暗色 Filled 主题显式主色底 + onPrimary 字（不再是 null / 默认）。
      final filled = theme.filledButtonTheme.style!;
      expect(filled.backgroundColor!.resolve({}), const Color(0xFF7EA2FF));
      expect(filled.foregroundColor!.resolve({}), const Color(0xFF0A1020));
      // 暗色 Outlined 次按钮：深灰底（secondaryBtn）+ 白字。
      final outlined = theme.outlinedButtonTheme.style!;
      expect(
        outlined.backgroundColor!.resolve({}),
        MochiColors.dark.secondaryBtn,
      );
      expect(outlined.foregroundColor!.resolve({}), AppColors.darkOn);
      expect(theme.bottomSheetTheme.backgroundColor, AppColors.darkCard);
      expect(theme.snackBarTheme.backgroundColor, MochiColors.dark.toastBg);
      expect(theme.snackBarTheme.backgroundColor, const Color(0xFF2C2C2E));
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
