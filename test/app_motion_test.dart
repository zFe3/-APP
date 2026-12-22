import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/app_theme.dart';
import 'package:student_overview/app/design_tokens.dart';
import 'package:student_overview/app/widgets/app_motion.dart';

/// R20 W2：动效组装件（PressScale / AppReveal / AppStateChange / AppStagger）
/// 的缩放、位移、重新入场、Key 唯一性与减弱动效验收。
void main() {
  void usePhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(420, 950);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  /// 手机视口 + 亮色主题；`reduceMotion` 走 MaterialApp.builder 覆盖 MediaQuery，
  /// 保留真实尺寸，只把 `disableAnimations` 置真。
  Widget buildApp(Widget child, {bool reduceMotion = false}) {
    return MaterialApp(
      theme: AppTheme.light(),
      themeMode: ThemeMode.light,
      builder: reduceMotion
          ? (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child ?? const SizedBox.shrink(),
            )
          : null,
      home: Scaffold(body: Center(child: child)),
    );
  }

  Future<void> pumpMotion(
    WidgetTester tester,
    Widget child, {
    bool reduceMotion = false,
  }) async {
    usePhoneSize(tester);
    await tester.pumpWidget(buildApp(child, reduceMotion: reduceMotion));
  }

  /// AnimatedScale 的目标值（widget 属性，不是瞬时渲染值）。
  double pressTargetScale(WidgetTester tester) {
    return tester
        .widget<AnimatedScale>(
          find.descendant(
            of: find.byType(PressScale),
            matching: find.byType(AnimatedScale),
          ),
        )
        .scale;
  }

  /// 从 Transform 矩阵读当前渲染缩放（ScaleTransition 的 Transform）。
  ///
  /// 不能用 `getMaxScaleOnAxis()`：2D 缩放矩阵是 diag(s, s, 1)，Z 轴恒为 1，
  /// 取最大轴会永远得到 1.0；这里读 X 轴缩放。
  double renderedScale(WidgetTester tester, Finder scope) {
    final transform = tester.widget<Transform>(
      find.descendant(of: scope, matching: find.byType(Transform)).first,
    );
    return transform.transform.storage[0];
  }

  /// 从 Transform 矩阵读当前渲染的 Y 位移。
  double renderedTranslateY(WidgetTester tester, Finder scope) {
    final transform = tester.widget<Transform>(
      find.descendant(of: scope, matching: find.byType(Transform)).first,
    );
    return transform.transform.getTranslation().y;
  }

  double renderedOpacity(WidgetTester tester, Finder scope) {
    return tester
        .widget<Opacity>(
          find.descendant(of: scope, matching: find.byType(Opacity)).first,
        )
        .opacity;
  }

  group('PressScale', () {
    testWidgets('按下 120ms 内缩放到 0.97，抬起回到 1.0', (tester) async {
      await pumpMotion(
        tester,
        const PressScale(
          child: ColoredBox(
            key: Key('press-target'),
            color: AppColors.lightSunken,
            child: SizedBox(width: 120, height: 48),
          ),
        ),
      );
      expect(pressTargetScale(tester), 1.0);
      expect(
        renderedScale(tester, find.byType(PressScale)),
        closeTo(1.0, 0.001),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('press-target'))),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(pressTargetScale(tester), AppMotion.pressScale);
      expect(pressTargetScale(tester), 0.97);
      expect(
        renderedScale(tester, find.byType(PressScale)),
        closeTo(0.97, 0.001),
      );

      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(pressTargetScale(tester), 1.0);
      expect(
        renderedScale(tester, find.byType(PressScale)),
        closeTo(1.0, 0.001),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('enabled: false 时按下不缩放', (tester) async {
      await pumpMotion(
        tester,
        const PressScale(
          enabled: false,
          child: ColoredBox(
            key: Key('press-disabled'),
            color: AppColors.lightSunken,
            child: SizedBox(width: 120, height: 48),
          ),
        ),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('press-disabled'))),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(pressTargetScale(tester), 1.0);
      expect(
        renderedScale(tester, find.byType(PressScale)),
        closeTo(1.0, 0.001),
      );

      await gesture.up();
      await tester.pump();
      expect(pressTargetScale(tester), 1.0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('减弱动效下按下不缩放（仍为 1.0）', (tester) async {
      await pumpMotion(
        tester,
        const PressScale(
          child: ColoredBox(
            key: Key('press-reduced'),
            color: AppColors.lightSunken,
            child: SizedBox(width: 120, height: 48),
          ),
        ),
        reduceMotion: true,
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('press-reduced'))),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(pressTargetScale(tester), 1.0);
      expect(
        renderedScale(tester, find.byType(PressScale)),
        closeTo(1.0, 0.001),
      );

      await gesture.up();
      await tester.pump();
      expect(pressTargetScale(tester), 1.0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('不吞点击：包住 FilledButton 仍可点击，且 Key 仍在 FilledButton 上', (
      tester,
    ) async {
      var taps = 0;
      await pumpMotion(
        tester,
        PressScale(
          child: FilledButton(
            key: const Key('press-button'),
            onPressed: () => taps++,
            child: const Text('保存'),
          ),
        ),
      );

      expect(find.byKey(const Key('press-button')), findsOneWidget);
      final button = tester.widget<FilledButton>(
        find.byKey(const Key('press-button')),
      );
      expect(button.onPressed, isNotNull);
      expect(find.text('保存'), findsOneWidget);

      await tester.tap(find.byKey(const Key('press-button')));
      await tester.pump();
      expect(taps, 1);
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(pressTargetScale(tester), 1.0);
      expect(tester.takeException(), isNull);
    });
  });

  group('AppReveal', () {
    testWidgets('首帧透明且上移 4px；pumpAndSettle 后完全可见并归位', (tester) async {
      await pumpMotion(tester, const AppReveal(child: Text('已记下')));

      expect(find.text('已记下'), findsOneWidget);
      expect(renderedOpacity(tester, find.byType(AppReveal)), 0.0);
      expect(
        renderedTranslateY(tester, find.byType(AppReveal)),
        closeTo(AppSpacing.xs, 0.001),
      );

      await tester.pumpAndSettle();
      expect(renderedOpacity(tester, find.byType(AppReveal)), 1.0);
      expect(renderedTranslateY(tester, find.byType(AppReveal)), 0.0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('减弱动效：120ms 内完成淡入，且无位移', (tester) async {
      await pumpMotion(
        tester,
        const AppReveal(child: Text('已切换')),
        reduceMotion: true,
      );

      expect(renderedOpacity(tester, find.byType(AppReveal)), 0.0);
      expect(renderedTranslateY(tester, find.byType(AppReveal)), 0.0);

      await tester.pump(const Duration(milliseconds: 120));
      expect(renderedOpacity(tester, find.byType(AppReveal)), 1.0);
      expect(renderedTranslateY(tester, find.byType(AppReveal)), 0.0);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('AppStateChange', () {
    testWidgets('stateKey 变化后重新入场；带 Key 的 Text 始终唯一，settle 后完全可见', (
      tester,
    ) async {
      const textKey = Key('state-text');
      await pumpMotion(
        tester,
        const AppStateChange(
          stateKey: 'idle',
          child: Text('空闲', key: textKey),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(textKey), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(textKey)).data, '空闲');
      expect(renderedOpacity(tester, find.byType(AppStateChange)), 1.0);
      expect(
        renderedScale(tester, find.byType(AppStateChange)),
        closeTo(1.0, 0.001),
      );

      // 状态切换：同一 Key 的子树仍是唯一实例，且重新播一次入场。
      await pumpMotion(
        tester,
        const AppStateChange(
          stateKey: 'locked',
          child: Text('已锁定', key: textKey),
        ),
      );
      expect(find.byKey(textKey), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(textKey)).data, '已锁定');
      expect(renderedOpacity(tester, find.byType(AppStateChange)), 0.0);
      expect(
        renderedScale(tester, find.byType(AppStateChange)),
        closeTo(AppMotion.enterScale, 0.001),
      );

      await tester.pumpAndSettle();
      expect(find.byKey(textKey), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(textKey)).data, '已锁定');
      expect(renderedOpacity(tester, find.byType(AppStateChange)), 1.0);
      expect(
        renderedScale(tester, find.byType(AppStateChange)),
        closeTo(1.0, 0.001),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('减弱动效：只淡入不缩放（scale 恒为 1），切换状态仍重新淡入', (tester) async {
      const textKey = Key('reduced-state');
      await pumpMotion(
        tester,
        const AppStateChange(
          stateKey: 'idle',
          child: Text('空闲', key: textKey),
        ),
        reduceMotion: true,
      );

      expect(find.byKey(textKey), findsOneWidget);
      expect(renderedOpacity(tester, find.byType(AppStateChange)), 0.0);
      expect(
        renderedScale(tester, find.byType(AppStateChange)),
        closeTo(1.0, 0.001),
      );

      await tester.pump(const Duration(milliseconds: 120));
      expect(renderedOpacity(tester, find.byType(AppStateChange)), 1.0);
      expect(
        renderedScale(tester, find.byType(AppStateChange)),
        closeTo(1.0, 0.001),
      );

      await pumpMotion(
        tester,
        const AppStateChange(
          stateKey: 'locked',
          child: Text('已锁定', key: textKey),
        ),
        reduceMotion: true,
      );
      expect(find.byKey(textKey), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(textKey)).data, '已锁定');
      expect(renderedOpacity(tester, find.byType(AppStateChange)), 0.0);
      expect(
        renderedScale(tester, find.byType(AppStateChange)),
        closeTo(1.0, 0.001),
      );

      await tester.pump(const Duration(milliseconds: 120));
      expect(renderedOpacity(tester, find.byType(AppStateChange)), 1.0);
      expect(
        renderedScale(tester, find.byType(AppStateChange)),
        closeTo(1.0, 0.001),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('AppStagger', () {
    testWidgets('index 0..3 均可渲染，settle 后全部完全可见且归位', (tester) async {
      await pumpMotion(
        tester,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 4; i++)
              AppStagger(
                key: ValueKey('stagger-$i'),
                index: i,
                child: Text('分组 $i', key: ValueKey('stagger-text-$i')),
              ),
          ],
        ),
      );

      // 首帧：含延迟最长的 index=3 都从透明开始。
      for (var i = 0; i < 4; i++) {
        expect(
          renderedOpacity(tester, find.byKey(ValueKey('stagger-$i'))),
          0.0,
        );
      }

      await tester.pumpAndSettle();
      for (var i = 0; i < 4; i++) {
        expect(find.byKey(ValueKey('stagger-text-$i')), findsOneWidget);
        expect(find.text('分组 $i'), findsOneWidget);
        expect(
          renderedOpacity(tester, find.byKey(ValueKey('stagger-$i'))),
          1.0,
        );
        expect(
          renderedTranslateY(tester, find.byKey(ValueKey('stagger-$i'))),
          0.0,
        );
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      '减弱动效：直接返回 child，无 TweenAnimationBuilder / Opacity / Transform',
      (tester) async {
        await pumpMotion(
          tester,
          const AppStagger(
            index: 3,
            child: Text('直接显示', key: Key('stagger-reduced')),
          ),
          reduceMotion: true,
        );

        expect(find.byKey(const Key('stagger-reduced')), findsOneWidget);
        expect(find.text('直接显示'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AppStagger),
            matching: find.byWidgetPredicate(
              (widget) => widget is TweenAnimationBuilder<double>,
            ),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byType(AppStagger),
            matching: find.byType(Opacity),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byType(AppStagger),
            matching: find.byType(Transform),
          ),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
