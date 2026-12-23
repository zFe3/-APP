import 'dart:math' show pow;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:student_overview/app/app_theme.dart';
import 'package:student_overview/app/design_tokens.dart';
import 'package:student_overview/app/widgets/app_card.dart';

/// R23 W2：主题包结构（bundle / spec / ThemeExtension）+ B 晨光青绿默认包。
///
/// 验收点：
/// - 默认包 = B；亮/暗规格独立；主题包令牌可被 Theme 取到；
/// - 兼容常量（AppColors/AppRadius/AppSemanticColors/AppShadows/AppTypeSpec）与 B 一致；
/// - 换一个 bundle → buildTheme 的 ColorScheme / 圆角 / 阴影 / 组件形态全量跟随
///   （为后续多主题切换留口；本轮不做切换入口/存储）；
/// - AppCard 等通用组件从 AppThemeTokens 取圆角/阴影，不写死。
void main() {
  group('R23 主题包（B 晨光青绿）', () {
    test('默认包 = B：id/显示名 + 亮暗规格 + 关键令牌', () {
      final b = AppTheme.defaultBundle;
      expect(b.id, 'fresh-morning-teal');
      expect(b.name, '晨光青绿');
      expect(b.light.brightness, Brightness.light);
      expect(b.dark.brightness, Brightness.dark);
      expect(b.light.scheme.primary, const Color(0xFF0E6E63));
      expect(b.dark.scheme.primary, const Color(0xFF7BD6BF));
      expect(b.light.scheme.surface, const Color(0xFFF2F7F3));
      expect(b.dark.scheme.surface, const Color(0xFF0C1412));
      expect(b.light.scheme.secondary, const Color(0xFFB8432F));
      expect(b.light.radii.lg, 20);
      expect(b.light.radii.sheet, 28);
      expect(b.light.radii.pill, 999);
      expect(b.light.shapes.cardRadius, 20);
      expect(b.light.shapes.chipRadius, 999);
      expect(b.light.shapes.badgeRadius, 999);
      expect(b.light.type.displayMedium, 46);
      expect(b.light.type.sectionTitle, 18);
      expect(b.light.type.bodyMedium, 15);
      expect(b.light.type.labelLarge, 13.5);
      expect(b.light.cardShadows, isNotEmpty);
      expect(b.dark.cardShadows, isEmpty);
      expect(b.specFor(Brightness.light), same(b.light));
      expect(b.specFor(Brightness.dark), same(b.dark));
    });

    test('buildTheme 生成亮/暗 ThemeData 并挂 AppThemeTokens + 语义扩展', () {
      final light = AppTheme.build(AppTheme.defaultBundle, Brightness.light);
      final dark = AppTheme.build(AppTheme.defaultBundle, Brightness.dark);
      expect(light.brightness, Brightness.light);
      expect(dark.brightness, Brightness.dark);
      expect(light.scaffoldBackgroundColor, const Color(0xFFF2F7F3));
      expect(dark.scaffoldBackgroundColor, const Color(0xFF0C1412));
      expect(light.colorScheme.primary, const Color(0xFF0E6E63));
      expect(dark.colorScheme.primary, const Color(0xFF7BD6BF));
      expect(light.extension<AppSemanticColors>(), AppSemanticColors.light);
      expect(dark.extension<AppSemanticColors>(), AppSemanticColors.dark);
      final lt = light.extension<AppThemeTokens>();
      final dt = dark.extension<AppThemeTokens>();
      expect(lt, isNotNull);
      expect(dt, isNotNull);
      expect(lt!.bundleId, 'fresh-morning-teal');
      expect(lt.scheme.primary, const Color(0xFF0E6E63));
      expect(lt.radii.sm, 8);
      expect(lt.shapes.cardRadius, 20);
      expect(lt.cardShadows, isNotEmpty);
      expect(dt!.cardShadows, isEmpty);
      // 兼容入口：AppTheme.light()/dark()/of() 仍是默认包 B。
      expect(AppTheme.light().colorScheme.primary, AppColors.lightPrimary);
      expect(AppTheme.dark().colorScheme.primary, AppColors.darkPrimary);
      expect(AppTheme.of(Brightness.dark).brightness, Brightness.dark);
    });

    test('兼容常量与 B 主题包一致（AppColors / AppRadius / 语义 / 阴影 / 字阶）', () {
      final spec = AppTheme.defaultBundle.light;
      expect(AppColors.brand, const Color(0xFFD2503C));
      expect(AppColors.lightCanvas, spec.scheme.surface);
      expect(AppColors.lightCard, spec.scheme.surfaceContainerLowest);
      expect(AppColors.lightSunken, spec.scheme.surfaceContainer);
      expect(AppColors.lightOn, spec.scheme.onSurface);
      expect(AppColors.lightOnVariant, spec.scheme.onSurfaceVariant);
      expect(AppColors.lightOutline, spec.scheme.outline);
      expect(AppColors.lightOutlineVariant, spec.scheme.outlineVariant);
      expect(AppColors.lightPrimary, spec.scheme.primary);
      expect(AppColors.lightPrimaryContainer, spec.scheme.primaryContainer);
      expect(AppColors.lightOnPrimaryContainer, spec.scheme.onPrimaryContainer);
      final darkSpec = AppTheme.defaultBundle.dark;
      expect(AppColors.darkCanvas, darkSpec.scheme.surface);
      expect(AppColors.darkCard, darkSpec.scheme.surfaceContainerLowest);
      expect(AppColors.darkPrimary, darkSpec.scheme.primary);
      expect(AppSemanticColors.light, spec.semantic);
      expect(AppSemanticColors.dark, darkSpec.semantic);
      expect(AppRadius.sm, spec.radii.sm);
      expect(AppRadius.md, spec.radii.md);
      expect(AppRadius.lg, spec.radii.lg);
      expect(AppRadius.xl, spec.radii.xl);
      expect(AppRadius.sheet, spec.radii.sheet);
      expect(AppRadius.pill, spec.radii.pill);
      expect(AppRadius.lgAll, spec.radii.lgAll);
      expect(AppRadius.sheetTop, spec.radii.sheetTop);
      expect(AppRadius.pillAll, spec.radii.pillAll);
      expect(AppShadows.lightCard, spec.cardShadows);
      expect(AppColors.colorScheme(Brightness.light).primary, spec.scheme.primary);
      expect(AppColors.colorScheme(Brightness.dark).primary, darkSpec.scheme.primary);
      final text = AppTypography.textTheme(spec.scheme);
      expect(text.displayMedium!.fontSize, spec.type.displayMedium);
      expect(text.bodyMedium!.fontSize, spec.type.bodyMedium);
      expect(text.labelLarge!.fontSize, spec.type.labelLarge);
      expect(text.bodySmall!.fontSize, spec.type.bodySmall);
      expect(text.bodySmall!.color, spec.scheme.onSurfaceVariant);
    });

    test('换 bundle 即换肤：buildTheme 的色板/圆角/组件形态/阴影全量跟随 spec', () {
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
      expect(theme.colorScheme.primary, const Color(0xFF123456));
      expect(theme.scaffoldBackgroundColor, const Color(0xFFF0F0F0));
      final tokens = theme.extension<AppThemeTokens>()!;
      expect(tokens.bundleId, 'alt-test');
      expect(tokens.radii.lg, 4);
      expect(tokens.shapes.cardRadius, 4);
      expect(tokens.cardShadows, isEmpty);
      final card = theme.cardTheme.shape! as RoundedRectangleBorder;
      expect(card.borderRadius, const BorderRadius.all(Radius.circular(4)));
      expect(card.side.width, 2);
      final filled = theme.filledButtonTheme.style!.shape!.resolve({})!
          as RoundedRectangleBorder;
      expect(filled.borderRadius, const BorderRadius.all(Radius.circular(3)));
      final outlined = theme.outlinedButtonTheme.style!.shape!.resolve({})!
          as RoundedRectangleBorder;
      expect(outlined.borderRadius, const BorderRadius.all(Radius.circular(3)));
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
      // 默认包仍是 B（换 bundle 只影响 build 出的 ThemeData，不改全局默认）。
      expect(AppTheme.defaultBundle.id, 'fresh-morning-teal');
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

    test('B 品牌色关系：D2503C 不作小字，暖签名用 B8432F/FF9A84', () {
      // 收敛值固定，避免以后有人把 brand 直接当主色/正文色。
      final light = AppTheme.defaultBundle.light;
      final dark = AppTheme.defaultBundle.dark;
      expect(light.scheme.primary, const Color(0xFF0E6E63));
      expect(light.scheme.secondary, const Color(0xFFB8432F));
      expect(dark.scheme.secondary, const Color(0xFFFF9A84));
      expect(AppColors.brand, const Color(0xFFD2503C));
      // 对比度：主按钮白字、暖签名 on 卡片、正文 on 画布/卡片均 ≥ 4.5。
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
      expect(ratio(const Color(0xFFFFFFFF), light.scheme.primary), greaterThanOrEqualTo(4.5));
      expect(ratio(light.scheme.secondary, light.scheme.surfaceContainerLowest), greaterThanOrEqualTo(4.5));
      expect(ratio(light.scheme.onSurface, light.scheme.surface), greaterThanOrEqualTo(4.5));
      expect(ratio(light.scheme.onSurfaceVariant, light.scheme.surface), greaterThanOrEqualTo(4.5));
    });
  });
}
