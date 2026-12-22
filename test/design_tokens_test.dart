import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/design_tokens.dart';

/// R20 W1：设计令牌的硬约束（亮/暗对比度、动效曲线/时长、间距/圆角标尺）。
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
    test('品牌色沿用 #D2503C，标尺为固定档位', () {
      expect(AppColors.brand, const Color(0xFFD2503C));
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
      expect(AppSpacing.cardPadding, const EdgeInsets.all(16));
      expect(AppSpacing.cardPaddingWide, const EdgeInsets.all(20));
      expect(AppSpacing.section, 24);
    });
  });

  group('亮色对比度 ≥ 4.5:1', () {
    final s = AppColors.colorScheme(Brightness.light);
    final sem = AppSemanticColors.light;

    test('正文 / 次要文字 / 主色文字', () {
      expectContrast('onSurface/card', s.onSurface, s.surfaceContainerLowest);
      expectContrast('onSurface/canvas', s.onSurface, s.surface);
      expectContrast('onSurface/sunken', s.onSurface, AppColors.lightSunken);
      expectContrast(
        'onSurfaceVariant/card',
        s.onSurfaceVariant,
        s.surfaceContainerLowest,
      );
      expectContrast('onSurfaceVariant/canvas', s.onSurfaceVariant, s.surface);
      expectContrast(
        'onSurfaceVariant/sunken',
        s.onSurfaceVariant,
        AppColors.lightSunken,
      );
      expectContrast('primary/card', s.primary, s.surfaceContainerLowest);
      expectContrast('primary/canvas', s.primary, s.surface);
      expectContrast('onPrimary/primary', s.onPrimary, s.primary);
      expectContrast(
        'onPrimaryContainer/primaryContainer',
        s.onPrimaryContainer,
        s.primaryContainer,
      );
    });

    test('语义状态色', () {
      expectContrast('success/card', sem.success, s.surfaceContainerLowest);
      expectContrast(
        'onSuccessContainer/successContainer',
        sem.onSuccessContainer,
        sem.successContainer,
      );
      expectContrast('warning/card', sem.warning, s.surfaceContainerLowest);
      expectContrast(
        'onWarningContainer/warningContainer',
        sem.onWarningContainer,
        sem.warningContainer,
      );
      expectContrast('danger/card', sem.danger, s.surfaceContainerLowest);
      expectContrast(
        'onDangerContainer/dangerContainer',
        sem.onDangerContainer,
        sem.dangerContainer,
      );
      expectContrast('info/card', sem.info, s.surfaceContainerLowest);
      expectContrast(
        'onInfoContainer/infoContainer',
        sem.onInfoContainer,
        sem.infoContainer,
      );
    });

    test('亮色画布/纸面/太阳底是三层显式色，不是动态染色', () {
      expect(s.surface, AppColors.lightCanvas);
      expect(s.surfaceContainerLowest, AppColors.lightCard);
      expect(s.surfaceContainer, AppColors.lightSunken);
      expect(s.primary, AppColors.lightPrimary);
      expect(s.brightness, Brightness.light);
    });
  });

  group('暗色对比度 ≥ 4.5:1', () {
    final s = AppColors.colorScheme(Brightness.dark);
    final sem = AppSemanticColors.dark;

    test('正文 / 次要文字 / 主色文字', () {
      expectContrast('onSurface/card', s.onSurface, s.surfaceContainerLowest);
      expectContrast('onSurface/canvas', s.onSurface, s.surface);
      expectContrast('onSurface/sunken', s.onSurface, AppColors.darkSunken);
      expectContrast(
        'onSurfaceVariant/card',
        s.onSurfaceVariant,
        s.surfaceContainerLowest,
      );
      expectContrast('onSurfaceVariant/canvas', s.onSurfaceVariant, s.surface);
      expectContrast(
        'onSurfaceVariant/sunken',
        s.onSurfaceVariant,
        AppColors.darkSunken,
      );
      expectContrast('primary/card', s.primary, s.surfaceContainerLowest);
      expectContrast('primary/canvas', s.primary, s.surface);
      expectContrast('onPrimary/primary', s.onPrimary, s.primary);
      expectContrast(
        'onPrimaryContainer/primaryContainer',
        s.onPrimaryContainer,
        s.primaryContainer,
      );
    });

    test('语义状态色', () {
      expectContrast('success/card', sem.success, s.surfaceContainerLowest);
      expectContrast(
        'onSuccessContainer/successContainer',
        sem.onSuccessContainer,
        sem.successContainer,
      );
      expectContrast('warning/card', sem.warning, s.surfaceContainerLowest);
      expectContrast(
        'onWarningContainer/warningContainer',
        sem.onWarningContainer,
        sem.warningContainer,
      );
      expectContrast('danger/card', sem.danger, s.surfaceContainerLowest);
      expectContrast(
        'onDangerContainer/dangerContainer',
        sem.onDangerContainer,
        sem.dangerContainer,
      );
      expectContrast('info/card', sem.info, s.surfaceContainerLowest);
      expectContrast(
        'onInfoContainer/infoContainer',
        sem.onInfoContainer,
        sem.infoContainer,
      );
    });

    test('暗色画布/纸面/太阳底是三层显式色', () {
      expect(s.surface, AppColors.darkCanvas);
      expect(s.surfaceContainerLowest, AppColors.darkCard);
      expect(s.surfaceContainer, AppColors.darkSunken);
      expect(s.primary, AppColors.darkPrimary);
      expect(s.brightness, Brightness.dark);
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
      final copy = a.copyWith(danger: const Color(0xFF123456));
      expect(copy.danger, const Color(0xFF123456));
      expect(copy.success, a.success);
      expect(a.lerp(null, 0.5), a);
    });
  });
}
