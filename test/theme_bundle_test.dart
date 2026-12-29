import 'dart:math' show pow;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:student_overview/app/app_theme.dart';
import 'package:student_overview/app/design_tokens.dart';
import 'package:student_overview/app/widgets/app_card.dart';

/// R28 阶段二 2B：主题包结构（bundle / spec / ThemeExtension）+ Mochi 默认包。
///
/// 验收点：
/// - 默认包 = Mochi（`mochi`）；`freshMorningTeal` 仅为兼容别名；亮/暗规格独立；
/// - 兼容常量（AppColors/AppRadius/AppSemanticColors/AppShadows/AppTypeSpec）与 Mochi 一致；
/// - 换一个 bundle → buildTheme 的 ColorScheme / 圆角 / 组件形态 / 阴影跟随 spec
///   （alt spec 未传 `mochi` 色板时按实现口径回退默认 Mochi 色板）；
/// - AppCard 等通用组件从 AppThemeTokens 取圆角/阴影，不写死。
void main() {
  group('R28 主题包（Mochi）', () {
    test('默认包 = Mochi：id/显示名 + 亮暗规格 + 关键令牌', () {
      final b = AppTheme.defaultBundle;
      expect(b.id, 'mochi');
      expect(b.name, 'Mochi');
      expect(b, same(AppThemeBundles.mochi));
      // 旧名 `freshMorningTeal` 仅保留为同一包的兼容别名。
      expect(AppThemeBundles.freshMorningTeal, same(AppThemeBundles.mochi));
      expect(b.light.brightness, Brightness.light);
      expect(b.dark.brightness, Brightness.dark);
      expect(b.light.scheme.primary, const Color(0xFF3C6CF5));
      expect(b.dark.scheme.primary, const Color(0xFF7EA2FF));
      expect(b.dark.scheme.onPrimary, const Color(0xFF0A1020));
      expect(b.light.scheme.surface, const Color(0xFFF2F4F9));
      expect(b.dark.scheme.surface, const Color(0xFF000000));
      expect(b.light.scheme.secondary, const Color(0xFF8B5CF6));
      expect(b.dark.scheme.secondary, const Color(0xFFB49BFF));
      expect(b.light.mochi, MochiColors.light);
      expect(b.dark.mochi, MochiColors.dark);
      expect(b.light.radii.sm, 8);
      expect(b.light.radii.md, 12);
      expect(b.light.radii.lg, 16);
      expect(b.light.radii.xl, 20);
      expect(b.light.radii.sheet, 28);
      expect(b.light.radii.pill, 999);
      expect(b.light.shapes.cardRadius, 26);
      expect(b.light.shapes.cardBorderWidth, 0);
      expect(b.light.shapes.buttonRadius, 16);
      expect(b.light.shapes.textButtonRadius, 12);
      expect(b.light.shapes.chipRadius, 999);
      expect(b.light.shapes.inputRadius, 14);
      expect(b.light.shapes.dialogRadius, 26);
      expect(b.light.shapes.sheetRadius, 28);
      expect(b.light.shapes.fabRadius, 20);
      expect(b.light.shapes.badgeRadius, 999);
      expect(b.light.type.displayLarge, 32);
      expect(b.light.type.displayMedium, 42);
      expect(b.light.type.sectionTitle, 13.5);
      expect(b.light.type.bodyMedium, 13.5);
      expect(b.light.type.bodySmall, 11);
      expect(b.light.type.labelLarge, 13);
      expect(b.light.cardShadows, isEmpty, reason: 'Mochi 正文卡片无阴影');
      expect(b.dark.cardShadows, isEmpty);
      expect(b.specFor(Brightness.light), same(b.light));
      expect(b.specFor(Brightness.dark), same(b.dark));
    });

    test('buildTheme 生成亮/暗 ThemeData 并挂 AppThemeTokens + 语义扩展', () {
      final light = AppTheme.build(AppTheme.defaultBundle, Brightness.light);
      final dark = AppTheme.build(AppTheme.defaultBundle, Brightness.dark);
      expect(light.brightness, Brightness.light);
      expect(dark.brightness, Brightness.dark);
      expect(light.scaffoldBackgroundColor, const Color(0xFFF2F4F9));
      expect(dark.scaffoldBackgroundColor, const Color(0xFF000000));
      expect(light.colorScheme.primary, const Color(0xFF3C6CF5));
      expect(dark.colorScheme.primary, const Color(0xFF7EA2FF));
      expect(dark.colorScheme.onPrimary, const Color(0xFF0A1020));
      expect(light.extension<AppSemanticColors>(), AppSemanticColors.light);
      expect(dark.extension<AppSemanticColors>(), AppSemanticColors.dark);
      final lt = light.extension<AppThemeTokens>();
      final dt = dark.extension<AppThemeTokens>();
      expect(lt, isNotNull);
      expect(dt, isNotNull);
      expect(lt!.bundleId, 'mochi');
      expect(lt.scheme.primary, const Color(0xFF3C6CF5));
      expect(lt.mochi, MochiColors.light);
      expect(lt.radii.sm, 8);
      expect(lt.shapes.cardRadius, 26);
      expect(lt.cardShadows, isEmpty);
      expect(dt!.bundleId, 'mochi');
      expect(dt.mochi, MochiColors.dark);
      expect(dt.cardShadows, isEmpty);
      // 正文卡片：26dp、无描边（Mochi 无阴影无描边）。
      final cardShape = light.cardTheme.shape! as RoundedRectangleBorder;
      expect(cardShape.borderRadius, const BorderRadius.all(Radius.circular(26)));
      expect(cardShape.side, BorderSide.none);
      // 兼容入口：AppTheme.light()/dark()/of() 仍是默认包 Mochi。
      expect(AppTheme.light().colorScheme.primary, AppColors.lightPrimary);
      expect(AppTheme.dark().colorScheme.primary, AppColors.darkPrimary);
      expect(AppTheme.of(Brightness.dark).brightness, Brightness.dark);
      expect(
        AppTheme.of(Brightness.light).colorScheme.primary,
        const Color(0xFF3C6CF5),
      );
    });

    test('兼容常量与 Mochi 主题包一致（AppColors / AppRadius / 语义 / 阴影 / 字阶）', () {
      final spec = AppTheme.defaultBundle.light;
      final darkSpec = AppTheme.defaultBundle.dark;
      // 品牌色 = 主色（Mochi 靛蓝 #3C6CF5）。
      expect(AppColors.brand, const Color(0xFF3C6CF5));
      expect(AppColors.brand, spec.scheme.primary);
      expect(AppColors.lightCanvas, spec.scheme.surface);
      expect(AppColors.lightCard, spec.scheme.surfaceContainerLowest);
      expect(AppColors.lightCard2, spec.scheme.surfaceContainerLow);
      expect(AppColors.lightCard2, spec.mochiColors.card2);
      expect(AppColors.lightSunken, spec.scheme.surfaceContainer);
      expect(AppColors.lightOn, spec.scheme.onSurface);
      expect(AppColors.lightOnVariant, spec.scheme.onSurfaceVariant);
      expect(AppColors.lightOutline, spec.scheme.outline);
      expect(AppColors.lightOutlineVariant, spec.scheme.outlineVariant);
      expect(AppColors.lightPrimary, spec.scheme.primary);
      expect(AppColors.lightPrimary, const Color(0xFF3C6CF5));
      expect(AppColors.lightPrimary2, MochiColors.light.primary2);
      expect(AppColors.lightPrimaryContainer, spec.scheme.primaryContainer);
      expect(AppColors.lightOnPrimaryContainer, spec.scheme.onPrimaryContainer);
      expect(AppColors.darkCanvas, darkSpec.scheme.surface);
      expect(AppColors.darkCard, darkSpec.scheme.surfaceContainerLowest);
      expect(AppColors.darkCard2, darkSpec.scheme.surfaceContainerLow);
      expect(AppColors.darkCard2, darkSpec.mochiColors.card2);
      expect(AppColors.darkSunken, darkSpec.scheme.surfaceContainer);
      expect(AppColors.darkOn, darkSpec.scheme.onSurface);
      expect(AppColors.darkOnVariant, darkSpec.scheme.onSurfaceVariant);
      expect(AppColors.darkPrimary, darkSpec.scheme.primary);
      expect(AppColors.darkPrimary, const Color(0xFF7EA2FF));
      expect(AppColors.darkOnPrimaryContainer, darkSpec.scheme.onPrimaryContainer);
      expect(AppSemanticColors.light, spec.semantic);
      expect(AppSemanticColors.dark, darkSpec.semantic);
      expect(AppRadius.sm, spec.radii.sm);
      expect(AppRadius.md, spec.radii.md);
      expect(AppRadius.lg, spec.radii.lg);
      expect(AppRadius.xl, spec.radii.xl);
      expect(AppRadius.sheet, spec.radii.sheet);
      expect(AppRadius.pill, spec.radii.pill);
      expect(AppRadius.card, spec.shapes.cardRadius);
      expect(AppRadius.lgAll, spec.radii.lgAll);
      expect(AppRadius.sheetTop, spec.radii.sheetTop);
      expect(AppRadius.pillAll, spec.radii.pillAll);
      // Mochi：卡片阴影为空（AppShadows.lightCard 兼容名同为空）。
      expect(AppShadows.lightCard, spec.cardShadows);
      expect(AppShadows.lightCard, isEmpty);
      expect(AppColors.colorScheme(Brightness.light).primary, spec.scheme.primary);
      expect(AppColors.colorScheme(Brightness.dark).primary, darkSpec.scheme.primary);
      final text = AppTypography.textTheme(spec.scheme);
      expect(text.displayMedium!.fontSize, spec.type.displayMedium);
      expect(text.displayMedium!.fontSize, 42);
      expect(text.bodyMedium!.fontSize, spec.type.bodyMedium);
      expect(text.bodyMedium!.fontSize, 13.5);
      expect(text.labelLarge!.fontSize, spec.type.labelLarge);
      expect(text.labelLarge!.fontSize, 13);
      expect(text.bodySmall!.fontSize, spec.type.bodySmall);
      expect(text.bodySmall!.fontSize, 11);
      expect(text.bodySmall!.color, spec.scheme.onSurfaceVariant);
    });

    test('换 bundle 即换肤：buildTheme 的色板/圆角/组件形态/阴影跟随 spec', () {
      final base = AppTheme.defaultBundle.light;
      const altShape = AppComponentShapes(
        cardRadius: 4,
        buttonRadius: 3,
        textButtonRadius: 2,
        chipRadius: 7,
        inputRadius: 3,
        dialogRadius: 4,
        sheetRadius: 6,
        fabRadius: 4,
        badgeRadius: 7,
        cardBorderWidth: 2,
      );
      final alt = AppThemeSpec(
        brightness: Brightness.light,
        scheme: base.scheme.copyWith(
          primary: const Color(0xFF123456),
          surface: const Color(0xFFF0F0F0),
        ),
        semantic: base.semantic,
        radii: const AppRadii(sm: 2, md: 3, lg: 4, xl: 5, sheet: 6, pill: 7),
        cardShadows: const <BoxShadow>[],
        type: base.type,
        shapes: altShape,
      );
      final bundle = AppThemeBundle(
        id: 'alt-test',
        name: 'Alt Test',
        light: alt,
        dark: AppTheme.defaultBundle.dark,
      );
      final theme = AppTheme.build(bundle, Brightness.light);
      // 色板（ColorScheme）跟随 alt spec。
      expect(theme.colorScheme.primary, const Color(0xFF123456));
      expect(theme.colorScheme.surface, const Color(0xFFF0F0F0));
      // alt spec 未传 `mochi` 全量色板 → 按实现口径回退默认 Mochi 色板，
      // scaffold/canvas 取 Mochi canvas（#F2F4F9），不走 scheme.surface 覆盖。
      expect(theme.scaffoldBackgroundColor, MochiColors.light.canvas);
      final tokens = theme.extension<AppThemeTokens>()!;
      expect(tokens.bundleId, 'alt-test');
      expect(tokens.scheme.primary, const Color(0xFF123456));
      expect(tokens.mochi, MochiColors.light);
      expect(tokens.radii.lg, 4);
      expect(tokens.shapes.cardRadius, 4);
      expect(tokens.cardShadows, isEmpty);
      final card = theme.cardTheme.shape! as RoundedRectangleBorder;
      expect(card.borderRadius, const BorderRadius.all(Radius.circular(4)));
      // alt 的 cardBorderWidth=2 不再画到卡片上：Mochi 正文卡片无描边。
      expect(card.side, BorderSide.none);
      final filled = theme.filledButtonTheme.style!.shape!.resolve({})!
          as RoundedRectangleBorder;
      expect(filled.borderRadius, const BorderRadius.all(Radius.circular(3)));
      final outlined = theme.outlinedButtonTheme.style!.shape!.resolve({})!
          as RoundedRectangleBorder;
      expect(outlined.borderRadius, const BorderRadius.all(Radius.circular(3)));
      final textButton = theme.textButtonTheme.style!.shape!.resolve({})!
          as RoundedRectangleBorder;
      expect(textButton.borderRadius, const BorderRadius.all(Radius.circular(2)));
      final chip = theme.chipTheme.shape! as RoundedRectangleBorder;
      expect(chip.borderRadius, const BorderRadius.all(Radius.circular(7)));
      final input = theme.inputDecorationTheme.focusedBorder! as OutlineInputBorder;
      expect(input.borderRadius, const BorderRadius.all(Radius.circular(3)));
      final dialog = theme.dialogTheme.shape! as RoundedRectangleBorder;
      expect(dialog.borderRadius, const BorderRadius.all(Radius.circular(4)));
      final sheet = theme.bottomSheetTheme.shape! as RoundedRectangleBorder;
      expect(sheet.borderRadius, const BorderRadius.vertical(top: Radius.circular(6)));
      final fab = theme.floatingActionButtonTheme.shape! as RoundedRectangleBorder;
      expect(fab.borderRadius, const BorderRadius.all(Radius.circular(4)));
      // 默认包仍是 Mochi（换 bundle 只影响 build 出的 ThemeData，不改全局默认）。
      expect(AppTheme.defaultBundle.id, 'mochi');
    });

    testWidgets('AppCard 从 AppThemeTokens 取圆角与阴影（不写死）', (tester) async {
      final base = AppTheme.defaultBundle.light;
      final alt = AppThemeSpec(
        brightness: Brightness.light,
        scheme: base.scheme,
        semantic: base.semantic,
        radii: base.radii,
        cardShadows: const <BoxShadow>[],
        type: base.type,
        shapes: const AppComponentShapes(
          cardRadius: 4,
          buttonRadius: 3,
          textButtonRadius: 2,
          chipRadius: 7,
          inputRadius: 3,
          dialogRadius: 4,
          sheetRadius: 6,
          fabRadius: 4,
          badgeRadius: 7,
          cardBorderWidth: 1,
        ),
      );
      final bundle = AppThemeBundle(
        id: 'alt-card',
        name: 'Alt Card',
        light: alt,
        dark: AppTheme.defaultBundle.dark,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(bundle, Brightness.light),
          home: const Scaffold(body: AppCard(child: Text('卡片'))),
        ),
      );
      final material = tester.widget<Material>(
        find.descendant(of: find.byType(AppCard), matching: find.byType(Material)).first,
      );
      final shape = material.shape! as RoundedRectangleBorder;
      expect(shape.borderRadius, const BorderRadius.all(Radius.circular(4)));
      // 自定义 bundle 的卡片阴影为空 → 不包阴影 DecoratedBox（不写死阴影）。
      expect(
        find.descendant(
          of: find.byType(AppCard),
          matching: find.byType(DecoratedBox),
        ),
        findsNothing,
      );
    });

    test('Mochi 品牌色关系：brand=primary=#3C6CF5，小字用 primary2，暗主按钮 7.67', () {
      // 品牌色与主色同色（Mochi 靛蓝）；旧暖签名 #D2503C / #B8432F 不再使用。
      final light = AppTheme.defaultBundle.light;
      final dark = AppTheme.defaultBundle.dark;
      expect(light.scheme.primary, const Color(0xFF3C6CF5));
      expect(dark.scheme.primary, const Color(0xFF7EA2FF));
      expect(AppColors.brand, const Color(0xFF3C6CF5));
      expect(AppColors.brand, light.scheme.primary);
      expect(light.scheme.secondary, const Color(0xFF8B5CF6));
      expect(dark.scheme.secondary, const Color(0xFFB49BFF));
      expect(AppColors.brand, isNot(const Color(0xFFD2503C)));
      expect(light.scheme.secondary, isNot(const Color(0xFFB8432F)));
      expect(dark.scheme.secondary, isNot(const Color(0xFFFF9A84)));

      double ratio(Color a, Color b) {
        double lum(Color c) {
          double ch(double v) =>
              v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();
          return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
        }
        final x = lum(a), y = lum(b);
        final hi = x > y ? x : y, lo = x > y ? y : x;
        return (hi + 0.05) / (lo + 0.05);
      }

      // 白字 / 主色 = 4.51:1（主按钮、实心徽标）。
      expect(
        ratio(const Color(0xFFFFFFFF), light.scheme.primary),
        closeTo(4.51, 0.02),
      );
      expect(
        ratio(const Color(0xFFFFFFFF), light.scheme.primary),
        greaterThanOrEqualTo(4.5),
      );
      // 小字主色用 primary2（#2F58CF）：卡片上 6.14:1、画布上 5.58:1、blueSoft 上 5.16:1。
      expect(
        ratio(AppColors.lightPrimary2, light.scheme.surfaceContainerLowest),
        closeTo(6.14, 0.02),
      );
      expect(
        ratio(AppColors.lightPrimary2, light.scheme.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        ratio(AppColors.lightPrimary2, MochiColors.light.blueSoft),
        greaterThanOrEqualTo(4.5),
      );
      // primary 直接作小字在画布上只有 4.10:1 → 不作小字。
      expect(ratio(light.scheme.primary, light.scheme.surface), lessThan(4.5));
      // 暗色主按钮 #7EA2FF 底 + #0A1020 字 = 7.67:1。
      expect(
        ratio(const Color(0xFF0A1020), dark.scheme.primary),
        closeTo(7.67, 0.02),
      );
      // 正文 on 画布/卡片、次文 on 画布/卡片均 ≥ 4.5。
      expect(
        ratio(light.scheme.onSurface, light.scheme.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        ratio(light.scheme.onSurface, light.scheme.surfaceContainerLowest),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        ratio(light.scheme.onSurfaceVariant, light.scheme.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        ratio(light.scheme.onSurfaceVariant, light.scheme.surfaceContainerLowest),
        greaterThanOrEqualTo(4.5),
      );
    });
  });
}
