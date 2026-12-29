import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/design_tokens.dart';

/// R28 阶段二 2B：设计令牌的硬约束（Mochi 亮/暗色板对比度、动效曲线/时长、
/// 间距/圆角标尺、语义扩展）。
///
/// Mochi 新口径的逐项数值由 `mochi_tokens_test.dart` 锁定；本文件保留兼容/结构
/// 断言（AppColors/AppRadius/AppSpacing/AppSemanticColors 与 AppMotion/减弱动效）。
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

  group('品牌色与标尺', () {
    test('品牌色 = Mochi 主色 #3C6CF5，标尺为固定档位', () {
      expect(AppColors.brand, const Color(0xFF3C6CF5));
      expect(AppColors.brand, AppColors.lightPrimary);
      expect(AppSpacing.xs, 4);
      expect(AppSpacing.sm, 8);
      expect(AppSpacing.md, 12);
      expect(AppSpacing.lg, 16);
      expect(AppSpacing.xl, 20);
      expect(AppSpacing.xxl, 24);
      expect(AppRadius.sm, 8);
      expect(AppRadius.md, 12);
      expect(AppRadius.lg, 16);
      expect(AppRadius.xl, 20);
      expect(AppRadius.sheet, 28);
      expect(AppRadius.pill, 999);
      // Mochi 形：分组卡 26、触控目标 48、图标块 28/6.25、底栏 80/32。
      expect(AppRadius.card, 26);
      expect(AppSizes.touchTarget, 48);
      expect(AppSizes.iconBlock, 28);
      expect(AppSizes.iconBlockRadius, 6.25);
      expect(AppSizes.iconBlockIcon, 16);
      expect(AppSizes.navHeight, 80);
      expect(AppSizes.navOuterRadius, 32);
    });

    test('间距档位单调递增，页面/卡片内边距都来自标尺', () {
      final scale = [
        AppSpacing.xs,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xxl,
      ];
      for (var i = 1; i < scale.length; i++) {
        expect(scale[i], greaterThan(scale[i - 1]));
      }
      expect(AppSpacing.page, AppSpacing.lg);
      // Mochi：卡片内边距 14（wide 16），页面左右 16、分区 24。
      expect(AppSpacing.cardPadding, const EdgeInsets.all(14));
      expect(AppSpacing.cardPaddingWide, const EdgeInsets.all(16));
      expect(AppSpacing.pagePadding, const EdgeInsets.fromLTRB(16, 8, 16, 24));
      expect(AppSpacing.section, 24);
    });
  });

  group('亮色对比度 ≥ 4.5:1', () {
    const m = MochiColors.light;
    final sem = AppSemanticColors.light;

    test('正文 / 次要文字 / 主色文字', () {
      expectContrast('ink/card', m.ink, m.card);
      expectContrast('ink/canvas', m.ink, m.canvas);
      expectContrast('ink/card2', m.ink, m.card2);
      expectContrast('ink2/card', m.ink2, m.card);
      expectContrast('ink2/canvas', m.ink2, m.canvas);
      expectContrast('ink2/card2', m.ink2, m.card2);
      // 主色实心块上的白字（主按钮 / 实心徽标）：4.51:1。
      expectContrast('primary/card', m.primary, m.card);
      expectContrast('onPrimary/primary', m.onPrimary, m.primary);
      expect(contrast(m.onPrimary, m.primary), closeTo(4.51, 0.02));
      // 主色小字用 primary2（#2F58CF）：card 上 6.14、canvas 上 5.58、blueSoft 上 5.16；
      // primary 直接作小字在画布上仅 4.10:1，不作小字。
      expectContrast('primary2/card', m.primary2, m.card);
      expectContrast('primary2/canvas', m.primary2, m.canvas);
      expectContrast('primary2/blueSoft', m.primary2, m.blueSoft);
      expect(contrast(m.primary2, m.card), closeTo(6.14, 0.02));
      expect(contrast(m.primary, m.canvas), lessThan(4.5));
      expectContrast(
        'onPrimaryContainer/primaryContainer',
        AppColors.lightOnPrimaryContainer,
        m.primaryContainer,
      );
    });

    test('语义状态色', () {
      expectContrast('success/card', sem.success, m.card);
      expectContrast(
        'onSuccessContainer/successContainer',
        sem.onSuccessContainer,
        sem.successContainer,
      );
      expectContrast('warning/card', sem.warning, m.card);
      expectContrast(
        'onWarningContainer/warningContainer',
        sem.onWarningContainer,
        sem.warningContainer,
      );
      expectContrast('danger/card', sem.danger, m.card);
      expectContrast(
        'onDangerContainer/dangerContainer',
        sem.onDangerContainer,
        sem.dangerContainer,
      );
      expectContrast('info/card', sem.info, m.card);
      expectContrast(
        'onInfoContainer/infoContainer',
        sem.onInfoContainer,
        sem.infoContainer,
      );
      // 软色底上的可读 ink（Mochi 新语义，红 ink 经可访问性微调）≥ 4.5:1。
      expect(sem.redInk, const Color(0xFFBE332B));
      expectContrast('orangeInk/orangeSoft', sem.orangeInk, sem.orangeSoft);
      expectContrast('greenInk/greenSoft', sem.greenInk, sem.greenSoft);
      expectContrast('purpleInk/purpleSoft', sem.purpleInk, sem.purpleSoft);
      expectContrast('redInk/redSoft', sem.redInk, sem.redSoft);
      // 6 个实心图标块白图标 ≥ 3.0:1（橙块用可访问 #D97706；#F2994A 仅装饰）。
      expectContrast('white/iconBlue', m.onIconBlock, m.iconBlue, min: 3.0);
      expectContrast('white/iconOrange', m.onIconBlock, m.iconOrange, min: 3.0);
      expectContrast('white/iconGreen', m.onIconBlock, m.iconGreen, min: 3.0);
      expectContrast('white/iconPurple', m.onIconBlock, m.iconPurple, min: 3.0);
      expectContrast('white/iconRed', m.onIconBlock, m.iconRed, min: 3.0);
      expectContrast('white/iconSlate', m.onIconBlock, m.iconSlate, min: 3.0);
      expect(m.iconOrange, const Color(0xFFD97706));
      expect(m.iconOrange, isNot(const Color(0xFFF2994A)));
      expect(m.orangeDecor, const Color(0xFFF2994A));
      expect(contrast(m.onIconBlock, m.orangeDecor), lessThan(3.0));
    });

    test('亮色画布/纸面/卡内二级是三层显式色，不是动态染色', () {
      final s = AppColors.colorScheme(Brightness.light);
      expect(s.surface, AppColors.lightCanvas);
      expect(s.surfaceContainerLowest, AppColors.lightCard);
      expect(s.surfaceContainerLow, AppColors.lightCard2);
      expect(s.surfaceContainer, AppColors.lightSunken);
      expect(s.primary, AppColors.lightPrimary);
      expect(s.brightness, Brightness.light);
      expect(m.canvas, const Color(0xFFF2F4F9));
      expect(m.card, const Color(0xFFFFFFFF));
      expect(m.card2, const Color(0xFFF7F8FB));
    });
  });

  group('暗色对比度 ≥ 4.5:1', () {
    const m = MochiColors.dark;
    final sem = AppSemanticColors.dark;

    test('正文 / 次要文字 / 主色文字', () {
      expectContrast('ink/card', m.ink, m.card);
      expectContrast('ink/canvas', m.ink, m.canvas);
      expectContrast('ink/card2', m.ink, m.card2);
      expectContrast('ink2/card', m.ink2, m.card);
      expectContrast('ink2/canvas', m.ink2, m.canvas);
      expectContrast('ink2/card2', m.ink2, m.card2);
      expectContrast('primary/card', m.primary, m.card);
      expectContrast('primary/canvas', m.primary, m.canvas);
      expectContrast('onPrimary/primary', m.onPrimary, m.primary);
      // 暗色主按钮 #7EA2FF 底 + #0A1020 字 = 7.67:1（拍板硬口径）。
      expect(contrast(m.onPrimary, m.primary), closeTo(7.67, 0.02));
      expectContrast('primaryText/card', m.primaryText, m.card);
      expectContrast(
        'primaryText/primaryContainer',
        m.primaryText,
        m.primaryContainer,
      );
      expectContrast(
        'onPrimaryContainer/primaryContainer',
        AppColors.darkOnPrimaryContainer,
        m.primaryContainer,
      );
    });

    test('语义状态色', () {
      expectContrast('success/card', sem.success, m.card);
      expectContrast(
        'onSuccessContainer/successContainer',
        sem.onSuccessContainer,
        sem.successContainer,
      );
      expectContrast('warning/card', sem.warning, m.card);
      expectContrast(
        'onWarningContainer/warningContainer',
        sem.onWarningContainer,
        sem.warningContainer,
      );
      expectContrast('danger/card', sem.danger, m.card);
      expectContrast(
        'onDangerContainer/dangerContainer',
        sem.onDangerContainer,
        sem.dangerContainer,
      );
      expectContrast('info/card', sem.info, m.card);
      expectContrast(
        'onInfoContainer/infoContainer',
        sem.onInfoContainer,
        sem.infoContainer,
      );
      // 暗色软色底上的提亮 ink ≥ 4.5:1。
      expectContrast('orangeInk/orangeSoft', sem.orangeInk, sem.orangeSoft);
      expectContrast('greenInk/greenSoft', sem.greenInk, sem.greenSoft);
      expectContrast('purpleInk/purpleSoft', sem.purpleInk, sem.purpleSoft);
      expectContrast('redInk/redSoft', sem.redInk, sem.redSoft);
      // 6 个实心图标块白图标 ≥ 3.0:1（暗色同样用饱和底 + 橙块 #D97706）。
      expectContrast('white/iconBlue', m.onIconBlock, m.iconBlue, min: 3.0);
      expectContrast('white/iconOrange', m.onIconBlock, m.iconOrange, min: 3.0);
      expectContrast('white/iconGreen', m.onIconBlock, m.iconGreen, min: 3.0);
      expectContrast('white/iconPurple', m.onIconBlock, m.iconPurple, min: 3.0);
      expectContrast('white/iconRed', m.onIconBlock, m.iconRed, min: 3.0);
      expectContrast('white/iconSlate', m.onIconBlock, m.iconSlate, min: 3.0);
      expect(m.iconOrange, const Color(0xFFD97706));
    });

    test('暗色画布/纸面/卡内二级是三层显式色', () {
      final s = AppColors.colorScheme(Brightness.dark);
      expect(s.surface, AppColors.darkCanvas);
      expect(s.surfaceContainerLowest, AppColors.darkCard);
      expect(s.surfaceContainerLow, AppColors.darkCard2);
      expect(s.surfaceContainer, AppColors.darkSunken);
      expect(s.primary, AppColors.darkPrimary);
      expect(s.brightness, Brightness.dark);
      expect(m.canvas, const Color(0xFF000000));
      expect(m.card, const Color(0xFF1C1C1E));
      expect(m.card2, const Color(0xFF2C2C2E));
    });
  });

  group('动效令牌', () {
    test('三条 emil 曲线', () {
      expect(AppMotion.easeOut.transform(0.5),
          closeTo(const Cubic(0.23, 1, 0.32, 1).transform(0.5), 1e-9));
      expect(AppMotion.easeInOut.transform(0.5),
          closeTo(const Cubic(0.77, 0, 0.175, 1).transform(0.5), 1e-9));
      expect(AppMotion.easeDrawer.transform(0.5),
          closeTo(const Cubic(0.32, 0.72, 0, 1).transform(0.5), 1e-9));
      expect(AppMotion.easeOut.transform(0.2),
          greaterThan(0.5), reason: 'ease-out 起点要快');
    });

    test('时长档位：按压 100–150、UI 档递增、离开快于进入、弹层 ≤300', () {
      expect(AppMotion.press.inMilliseconds, inInclusiveRange(100, 150));
      expect(AppMotion.exit.inMilliseconds,
          lessThan(AppMotion.fast.inMilliseconds));
      expect(AppMotion.fast.inMilliseconds,
          lessThan(AppMotion.base.inMilliseconds));
      expect(AppMotion.base.inMilliseconds,
          lessThan(AppMotion.slow.inMilliseconds));
      expect(AppMotion.slow.inMilliseconds,
          lessThan(AppMotion.sheetDuration.inMilliseconds));
      expect(AppMotion.sheetDuration.inMilliseconds, lessThanOrEqualTo(300));
      expect(AppMotion.stagger.inMilliseconds, inInclusiveRange(30, 80));
    });

    test('按压 0.97、入场从 0.96 起步（禁止 scale(0)）', () {
      expect(AppMotion.pressScale, 0.97);
      expect(AppMotion.cardPressScale, inInclusiveRange(0.95, 1.0));
      expect(AppMotion.cardPressScale, greaterThan(AppMotion.pressScale));
      expect(AppMotion.enterScale, greaterThanOrEqualTo(0.95));
      expect(AppMotion.enterScale, lessThan(1.0));
    });
  });

  group('减弱动效（MediaQuery.disableAnimations）', () {
    testWidgets('位移/缩放归零，透明度保留短淡入', (tester) async {
      late bool reduced;
      late Duration motion;
      late Duration fade;
      late double movement;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Builder(
            builder: (context) {
              reduced = AppMotion.reduced(context);
              motion = AppMotion.motion(context, AppMotion.base);
              fade = AppMotion.fade(context, AppMotion.base);
              movement = AppMotion.movement(context, 12);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(reduced, isTrue);
      expect(motion, Duration.zero);
      expect(fade, AppMotion.reducedFade);
      expect(fade, isNot(Duration.zero));
      expect(movement, 0);
    });

    testWidgets('正常模式：原样返回动效参数', (tester) async {
      late bool reduced;
      late Duration motion;
      late Duration fade;
      late double movement;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(),
          child: Builder(
            builder: (context) {
              reduced = AppMotion.reduced(context);
              motion = AppMotion.motion(context, AppMotion.base);
              fade = AppMotion.fade(context, AppMotion.base);
              movement = AppMotion.movement(context, 12);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(reduced, isFalse);
      expect(motion, AppMotion.base);
      expect(fade, AppMotion.base);
      expect(movement, 12);
    });
  });

  group('AppSemanticColors ThemeExtension', () {
    test('lerp 与 copyWith 保持可插值', () {
      const a = AppSemanticColors.light;
      const b = AppSemanticColors.dark;
      final mid = a.lerp(b, 0.5);
      expect(mid.success, Color.lerp(a.success, b.success, 0.5));
      // Mochi 新增语义字段同样可插值/可拷贝。
      expect(mid.orangeInk, Color.lerp(a.orangeInk, b.orangeInk, 0.5));
      expect(mid.blueSoft, Color.lerp(a.blueSoft, b.blueSoft, 0.5));
      final copy = a.copyWith(danger: const Color(0xFF123456));
      expect(copy.danger, const Color(0xFF123456));
      expect(copy.success, a.success);
      expect(a.lerp(null, 0.5), a);
    });
  });
}
