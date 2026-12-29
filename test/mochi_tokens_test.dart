import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/app_theme.dart';
import 'package:student_overview/app/design_tokens.dart';

/// R28 阶段二 2B：Mochi 默认令牌（亮/暗全量来自 `_shared/base.css`）与对比度硬约束。
///
/// 覆盖：
/// - 亮/暗关键色值（画布/卡/二级/主色/主容器/正文/次文/分隔/主按钮）；
/// - 正文/次文 ≥ 4.5:1；主色文字与主按钮 ≥ 4.5:1；暗色主按钮 7.67:1；
/// - 6 个实心图标块白图标 ≥ 3.0:1（橙块用 #D97706，#F2994A 仅装饰）；
/// - 软色底上的语义 ink ≥ 4.5:1；
/// - 形：26dp 分组卡、同心 inner = outer − inset（≥4）、28dp/6.25 图标块、
///   底栏 32dp 外框/80 高、卡片无阴影、阴影白名单；
/// - 字阶：32/700、42/700、13.5/600、11/400；动效 R26 口径不变。
void main() {
  // WCAG 2.1 相对亮度与对比度。
  double channel(double c) => c <= 0.04045
      ? c / 12.92
      : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

  double luminance(Color c) =>
      0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);

  double contrast(Color fg, Color bg) {
    final a = luminance(fg);
    final b = luminance(bg);
    final hi = a > b ? a : b;
    final lo = a > b ? b : a;
    return (hi + 0.05) / (lo + 0.05);
  }

  void expectContrast(String label, Color fg, Color bg, {double min = 4.5}) {
    expect(
      contrast(fg, bg),
      greaterThanOrEqualTo(min),
      reason: '$label 对比度不足（${contrast(fg, bg).toStringAsFixed(2)} < $min）',
    );
  }

  group('Mochi 亮色令牌（base.css 亮色全量）', () {
    const m = MochiColors.light;

    test('关键色值与拍板口径逐字一致', () {
      expect(m.canvas, const Color(0xFFF2F4F9));
      expect(m.card, const Color(0xFFFFFFFF));
      expect(m.card2, const Color(0xFFF7F8FB));
      expect(m.primary, const Color(0xFF3C6CF5));
      expect(m.primaryContainer, const Color(0xFFE4EBFF));
      expect(m.ink, const Color(0xFF1C1C1E));
      expect(m.ink2, const Color(0xFF6E6E73));
      expect(m.divider, const Color(0xFFE5E5EA));
      expect(m.track, const Color(0xFFEEF1F6));
      expect(m.weatherOuter, const Color(0xFFE4EBFF));
      expect(m.weatherInner, const Color(0xFFFFFFFF));
      expect(m.navBg, const Color(0xFFFFFFFF));
      expect(AppSizes.touchTarget, 48); // 48dp 热区
    });

    test('正文/次文/主色文字/主按钮/主容器文字 ≥ 4.5:1', () {
      expectContrast('ink/card', m.ink, m.card);
      expectContrast('ink/canvas', m.ink, m.canvas);
      expectContrast('ink/card2', m.ink, m.card2);
      expectContrast('ink2/card', m.ink2, m.card);
      expectContrast('ink2/canvas', m.ink2, m.canvas);
      expectContrast('ink2/card2', m.ink2, m.card2);
      expectContrast('primary/card', m.primary, m.card);
      expectContrast('primary2/canvas', m.primary2, m.canvas);
      expectContrast('primary2/card', m.primary2, m.card);
      expectContrast('onPrimary/primary', m.onPrimary, m.primary);
      expectContrast('onPrimaryContainer/primaryContainer',
          AppColors.lightOnPrimaryContainer, m.primaryContainer);
      // blue-soft 上的可读蓝字（标签/软按钮）：用 primary2（#2F58CF）。
      expectContrast('primary2/blueSoft', m.primary2, m.blueSoft);
    });

    test('6 个实心图标块白图标 ≥ 3.0:1；橙块用可访问 #D97706，#F2994A 仅装饰', () {
      expectContrast('white/iconBlue', m.onIconBlock, m.iconBlue, min: 3.0);
      expectContrast('white/iconOrange', m.onIconBlock, m.iconOrange, min: 3.0);
      expectContrast('white/iconGreen', m.onIconBlock, m.iconGreen, min: 3.0);
      expectContrast('white/iconPurple', m.onIconBlock, m.iconPurple, min: 3.0);
      expectContrast('white/iconRed', m.onIconBlock, m.iconRed, min: 3.0);
      expectContrast('white/iconSlate', m.onIconBlock, m.iconSlate, min: 3.0);
      // 橙块底必须是 #D97706；#F2994A 只作非图标装饰（白图标 2.23:1 不达标）。
      expect(m.iconOrange, const Color(0xFFD97706));
      expect(m.iconOrange, isNot(const Color(0xFFF2994A)));
      expect(m.orangeDecor, const Color(0xFFF2994A));
      expect(contrast(m.onIconBlock, m.iconOrange), greaterThanOrEqualTo(3.0));
      expect(
        contrast(m.onIconBlock, m.orangeDecor),
        lessThan(3.0),
        reason: '#F2994A 不能承载白图标（文档口径）',
      );
    });

    test('语义软色底上的 ink ≥ 4.5:1（含可访问红 ink 微调）', () {
      final s = AppSemanticColors.light;
      expect(s.orangeInk, const Color(0xFFA85714));
      expect(s.greenInk, const Color(0xFF1F7A37));
      expect(s.purpleInk, const Color(0xFF6E45D9));
      expect(s.redInk, const Color(0xFFBE332B)); // #C93A31 在 red-soft 上仅 4.46 → 微调
      expectContrast('orangeInk/orangeSoft', s.orangeInk, s.orangeSoft);
      expectContrast('greenInk/greenSoft', s.greenInk, s.greenSoft);
      expectContrast('purpleInk/purpleSoft', s.purpleInk, s.purpleSoft);
      expectContrast('redInk/redSoft', s.redInk, s.redSoft);
      expectContrast('onWarningContainer/warningContainer', s.onWarningContainer, s.warningContainer);
      expectContrast('onSuccessContainer/successContainer', s.onSuccessContainer, s.successContainer);
      expectContrast('onDangerContainer/dangerContainer', s.onDangerContainer, s.dangerContainer);
      expectContrast('onInfoContainer/infoContainer', s.onInfoContainer, s.infoContainer);
    });
  });

  group('Mochi 暗色令牌（base.css 暗色全量）', () {
    const m = MochiColors.dark;

    test('关键色值与拍板口径逐字一致', () {
      expect(m.canvas, const Color(0xFF000000));
      expect(m.card, const Color(0xFF1C1C1E));
      expect(m.card2, const Color(0xFF2C2C2E));
      expect(m.divider, const Color(0xFF3A3A3C));
      expect(m.primary, const Color(0xFF7EA2FF));
      expect(m.primaryContainer, const Color(0xFF26345B));
      expect(m.ink, const Color(0xFFFFFFFF));
      expect(m.ink2, const Color(0xFF98989F));
      expect(m.weatherOuter, const Color(0xFF1E2A46));
      expect(m.weatherInner, const Color(0xFF1C1C1E));
      expect(m.navBg, const Color(0xFF1C1C1E));
    });

    test('正文/次文/主色/主按钮 ≥ 4.5:1；暗色主按钮 7.67:1', () {
      expectContrast('ink/card', m.ink, m.card);
      expectContrast('ink/canvas', m.ink, m.canvas);
      expectContrast('ink/card2', m.ink, m.card2);
      expectContrast('ink2/card', m.ink2, m.card);
      expectContrast('ink2/canvas', m.ink2, m.canvas);
      expectContrast('ink2/card2', m.ink2, m.card2);
      expectContrast('primary/card', m.primary, m.card);
      expectContrast('primary/canvas', m.primary, m.canvas);
      expectContrast('onPrimary/primary', m.onPrimary, m.primary);
      expectContrast('primaryText/primaryContainer', m.primaryText, m.primaryContainer);
      expectContrast('onPrimaryContainer/primaryContainer',
          AppColors.darkOnPrimaryContainer, m.primaryContainer);
      expectContrast('primaryText/card', m.primaryText, m.card);
      // 暗色主按钮 #7EA2FF 底 + #0A1020 字：7.67:1（拍板硬口径）。
      expect(m.primary, const Color(0xFF7EA2FF));
      expect(m.onPrimary, const Color(0xFF0A1020));
      expect(
        contrast(m.onPrimary, m.primary),
        closeTo(7.67, 0.02),
        reason: '暗色主按钮对比度应为 7.67:1',
      );
    });

    test('6 个实心图标块白图标 ≥ 3.0:1（暗色同样用饱和底）', () {
      expectContrast('white/iconBlue', m.onIconBlock, m.iconBlue, min: 3.0);
      expectContrast('white/iconOrange', m.onIconBlock, m.iconOrange, min: 3.0);
      expectContrast('white/iconGreen', m.onIconBlock, m.iconGreen, min: 3.0);
      expectContrast('white/iconPurple', m.onIconBlock, m.iconPurple, min: 3.0);
      expectContrast('white/iconRed', m.onIconBlock, m.iconRed, min: 3.0);
      expectContrast('white/iconSlate', m.onIconBlock, m.iconSlate, min: 3.0);
      expect(m.iconOrange, const Color(0xFFD97706));
    });

    test('语义软色底上的提亮 ink ≥ 4.5:1', () {
      final s = AppSemanticColors.dark;
      expectContrast('orangeInk/orangeSoft', s.orangeInk, s.orangeSoft);
      expectContrast('greenInk/greenSoft', s.greenInk, s.greenSoft);
      expectContrast('purpleInk/purpleSoft', s.purpleInk, s.purpleSoft);
      expectContrast('redInk/redSoft', s.redInk, s.redSoft);
      expectContrast('onWarningContainer/warningContainer', s.onWarningContainer, s.warningContainer);
      expectContrast('onSuccessContainer/successContainer', s.onSuccessContainer, s.successContainer);
      expectContrast('onDangerContainer/dangerContainer', s.onDangerContainer, s.dangerContainer);
      expectContrast('onInfoContainer/infoContainer', s.onInfoContainer, s.infoContainer);
    });
  });

  group('Mochi 形与字阶', () {
    test('26dp 分组卡、同心 inner、28dp/6.25 图标块、底栏 80/32', () {
      final b = AppTheme.defaultBundle;
      expect(b.id, 'mochi');
      expect(b.name, 'Mochi');
      expect(b.light.shapes.cardRadius, 26);
      expect(b.light.shapes.cardBorderWidth, 0);
      expect(b.light.radii.sheet, 28);
      expect(b.light.radii.pill, 999);
      expect(b.light.cardShadows, isEmpty, reason: 'Mochi 正文卡片无阴影');
      expect(b.dark.cardShadows, isEmpty);
      expect(AppRadius.innerOf(28, 16), 12); // 天气 28 → 16 → 12
      expect(AppRadius.innerOf(26, 10), 16); // 卡内二级
      expect(AppRadius.innerOf(10, 20), 4); // 下限 4
      expect(AppSizes.iconBlock, 28);
      expect(AppSizes.iconBlockRadius, 6.25);
      expect(AppSizes.iconBlockIcon, 16);
      expect(AppSizes.navHeight, 80);
      expect(AppSizes.navOuterRadius, 32);
      expect(AppSizes.navCapsuleWidth, 58);
      expect(AppSizes.navCapsuleHeight, 32);
      expect(AppSizes.touchTarget, 48);
      // 阴影白名单：底栏/浮层/FAB/Toast/开关拇指非空；卡片空。
      expect(AppShadows.navLight, isNotEmpty);
      expect(AppShadows.navDark, isNotEmpty);
      expect(AppShadows.overlay, isNotEmpty);
      expect(AppShadows.fab, isNotEmpty);
      expect(AppShadows.toast, isNotEmpty);
      expect(AppShadows.switchThumb, isNotEmpty);
      expect(AppShadows.lightCard, isEmpty);
    });

    test('字阶：页面 32/700、天气 42/700、行标题 13.5/600、副文 11/400', () {
      final t = AppTheme.light().textTheme;
      expect(t.displayLarge!.fontSize, 32);
      expect(t.displayLarge!.fontWeight, FontWeight.w700);
      expect(t.displayMedium!.fontSize, 42);
      expect(t.displayMedium!.fontWeight, FontWeight.w700);
      expect(t.titleSmall!.fontSize, 13.5);
      expect(t.titleSmall!.fontWeight, FontWeight.w600);
      expect(t.bodySmall!.fontSize, 11);
      expect(t.bodySmall!.fontWeight, FontWeight.w400);
      expect(t.titleSmall!.color, MochiColors.light.ink);
      expect(t.bodySmall!.color, MochiColors.light.ink2);
      // 亮/暗正文颜色显式、不落回纯黑/纯白。
      expect(t.bodyMedium!.color, MochiColors.light.ink);
      expect(AppTheme.dark().textTheme.bodyMedium!.color, MochiColors.dark.ink);
    });

    test('动效令牌保持 R26 口径（曲线/时长/减弱动效）', () {
      expect(AppMotion.easeOut.transform(0.5),
          closeTo(const Cubic(0.23, 1, 0.32, 1).transform(0.5), 1e-9));
      expect(AppMotion.sheetDuration.inMilliseconds, 280);
      expect(AppMotion.exit.inMilliseconds, 140);
      expect(AppMotion.pressScale, 0.97);
    });
  });

  group('ThemeData / ThemeExtension', () {
    test('亮/暗 ThemeData 使用 Mochi ColorScheme 与扩展', () {
      final light = AppTheme.light();
      final dark = AppTheme.dark();
      expect(light.brightness, Brightness.light);
      expect(dark.brightness, Brightness.dark);
      expect(light.colorScheme.primary, const Color(0xFF3C6CF5));
      expect(light.colorScheme.surface, const Color(0xFFF2F4F9));
      expect(light.colorScheme.surfaceContainerLowest, const Color(0xFFFFFFFF));
      expect(light.colorScheme.surfaceContainerLow, const Color(0xFFF7F8FB));
      expect(light.colorScheme.onSurface, const Color(0xFF1C1C1E));
      expect(light.colorScheme.onSurfaceVariant, const Color(0xFF6E6E73));
      expect(light.colorScheme.outlineVariant, const Color(0xFFE5E5EA));
      expect(light.scaffoldBackgroundColor, const Color(0xFFF2F4F9));
      expect(light.cardTheme.color, const Color(0xFFFFFFFF));
      expect((light.cardTheme.shape! as RoundedRectangleBorder).side, BorderSide.none);
      expect(dark.colorScheme.primary, const Color(0xFF7EA2FF));
      expect(dark.colorScheme.onPrimary, const Color(0xFF0A1020));
      expect(dark.colorScheme.surface, const Color(0xFF000000));
      expect(dark.colorScheme.surfaceContainerLowest, const Color(0xFF1C1C1E));
      expect(dark.scaffoldBackgroundColor, const Color(0xFF000000));
      expect(light.extension<AppThemeTokens>()!.mochi, MochiColors.light);
      expect(dark.extension<AppThemeTokens>()!.mochi, MochiColors.dark);
      expect(light.extension<AppSemanticColors>(), AppSemanticColors.light);
      expect(dark.extension<AppSemanticColors>(), AppSemanticColors.dark);
      // 弹层/输入/按钮/开关主题跟随 Mochi。
      expect(light.bottomSheetTheme.backgroundColor, const Color(0xFFFFFFFF));
      expect(dark.bottomSheetTheme.backgroundColor, const Color(0xFF1C1C1E));
      expect(light.filledButtonTheme.style!.backgroundColor!.resolve({}),
          const Color(0xFF3C6CF5));
      expect(dark.filledButtonTheme.style!.backgroundColor!.resolve({}),
          const Color(0xFF7EA2FF));
      expect(light.switchTheme.trackColor!.resolve({WidgetState.selected}),
          MochiColors.light.switchOn);
      expect(light.switchTheme.trackColor!.resolve({}), MochiColors.light.switchOff);
    });

    testWidgets('裸 MaterialApp 下 AppThemeTokens.of 回退 Mochi；ThemeExtension 可 lerp', (
      tester,
    ) async {
      late AppThemeTokens tokens;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              tokens = AppThemeTokens.of(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(tokens.bundleId, 'mochi');
      expect(tokens.mochi.canvas, MochiColors.light.canvas);

      const a = AppSemanticColors.light;
      const b = AppSemanticColors.dark;
      final mid = a.lerp(b, 0.5);
      expect(mid.orangeInk, Color.lerp(a.orangeInk, b.orangeInk, 0.5));
      expect(mid.blueSoft, Color.lerp(a.blueSoft, b.blueSoft, 0.5));
      expect(a.copyWith(redInk: const Color(0xFF123456)).redInk,
          const Color(0xFF123456));
    });
  });
}
