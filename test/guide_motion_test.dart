import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:student_overview/app/app_theme.dart';
import 'package:student_overview/app/widgets/app_motion.dart';
import 'package:student_overview/features/guide/guide_content.dart';
import 'package:student_overview/features/guide/quick_start_guide_overlay.dart';

/// R23 W4：新手引导动效（只加动效；5 步内容/文案/顺序/锚点与 R21 行为不变）。
///
/// 验收点：
/// - 高亮洞同长（滚动/换锚点）~200ms 矩形插值；终态 = 新锚点；结束不排帧；
/// - 多洞/空/长度变化/减弱动效 → 直切（保持 R21 单帧断言与手感）；
/// - 步骤切换：新内容淡入 + 轻微上移（有限、不重复旧内容/旧 Key）；进度过渡；
/// - 按钮按压轻反馈（PressScale）；减弱动效只留淡入、无位移/缩放；
/// - 动画有限、可 pumpAndSettle、空闲不排帧。
GuideSpotlightPainter _spot(WidgetTester tester) {
  final custom = tester.widget<CustomPaint>(
    find.byKey(const Key('guide-spotlight')),
  );
  return custom.painter! as GuideSpotlightPainter;
}

Future<void> _pumpOverlay(
  WidgetTester tester, {
  required List<Rect> holes,
  int stepIndex = 0,
  bool reduced = false,
  VoidCallback? onNext,
  VoidCallback? onSkip,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
        child: child!,
      ),
      home: Scaffold(
        body: QuickStartGuideOverlay(
          stepIndex: stepIndex,
          holes: holes,
          onSkip: onSkip ?? () {},
          onPrev: () {},
          onNext: onNext ?? () {},
        ),
      ),
    ),
  );
  await tester.pump();
}

double _opacityOfCard(WidgetTester tester, int step) {
  final enter = find.byKey(ValueKey('guide-card-enter-$step'));
  expect(enter, findsOneWidget);
  final opacity = tester.widget<Opacity>(
    find.descendant(of: enter, matching: find.byType(Opacity)).first,
  );
  return opacity.opacity;
}

double _cardDy(WidgetTester tester, int step) {
  final enter = find.byKey(ValueKey('guide-card-enter-$step'));
  final transforms = tester.widgetList<Transform>(
    find.descendant(of: enter, matching: find.byType(Transform)),
  );
  return transforms.first.transform.getTranslation().y;
}

void main() {
  group('R23 W4 引导动效（B 换肤下）', () {
    testWidgets('高亮洞同长过渡：~200ms 矩形插值、终态=新锚点、结束不排帧', (tester) async {
      const a = Rect.fromLTWH(20, 60, 280, 120);
      const b = Rect.fromLTWH(20, 140, 280, 160);
      await _pumpOverlay(tester, holes: const [a]);
      await tester.pumpAndSettle();
      expect(_spot(tester).holes, [a]);

      await _pumpOverlay(tester, holes: const [b]);
      // 首帧仍是旧洞（动画起点；不跳变）。
      expect(_spot(tester).holes.single.top, closeTo(a.top, 0.01));
      await tester.pump(const Duration(milliseconds: 100));
      final mid = _spot(tester).holes.single;
      expect(mid.top, greaterThan(a.top));
      expect(mid.top, lessThan(b.top));
      expect(mid.height, greaterThan(a.height));
      expect(mid.height, lessThan(b.height));
      await tester.pumpAndSettle();
      expect(_spot(tester).holes, [b], reason: '过渡终态必须精确等于新锚点矩形');
      expect(tester.binding.hasScheduledFrame, isFalse);
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.binding.hasScheduledFrame, isFalse, reason: '动画结束后空闲不排帧');
      expect(tester.takeException(), isNull);
    });

    testWidgets('多洞/空列表/长度变化：直切（R21 单帧断言保持）', (tester) async {
      const a = Rect.fromLTWH(20, 60, 280, 120);
      const b = Rect.fromLTWH(20, 220, 280, 60);
      await _pumpOverlay(tester, holes: const [a]);
      await tester.pumpAndSettle();

      await _pumpOverlay(tester, holes: const [a, b]);
      // 长度 1→2：不插值，直接到位。
      expect(_spot(tester).holes, [a, b]);
      await tester.pump(const Duration(milliseconds: 100));
      expect(_spot(tester).holes, [a, b]);

      await _pumpOverlay(tester, holes: const []);
      expect(_spot(tester).holes, isEmpty);
      await tester.pumpAndSettle();
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('减弱动效：洞直切；卡片只淡入无位移、无缩放反馈；可 settle', (tester) async {
      const a = Rect.fromLTWH(20, 60, 280, 120);
      const b = Rect.fromLTWH(20, 140, 280, 160);
      await _pumpOverlay(tester, holes: const [a], reduced: true);
      expect(_cardDy(tester, 0), 0.0, reason: '减弱动效：卡片无上移动画');
      expect(_opacityOfCard(tester, 0), lessThan(1.0), reason: '保留短淡入');
      await tester.pumpAndSettle();
      expect(_opacityOfCard(tester, 0), 1.0);

      await _pumpOverlay(tester, holes: const [b], reduced: true);
      expect(_spot(tester).holes, [b], reason: '减弱动效：洞直接到位（不插值）');
      expect(_cardDy(tester, 0), 0.0);
      await tester.pumpAndSettle();
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('步骤切换：新内容淡入 + 轻微上移（200ms 级），旧内容不残留/不重复 Key', (tester) async {
      const a = Rect.fromLTWH(20, 60, 280, 120);
      await _pumpOverlay(tester, holes: const [a], stepIndex: 0);
      await tester.pumpAndSettle();
      expect(find.text(kGuideSteps[0].title), findsOneWidget);

      await _pumpOverlay(tester, holes: const [a], stepIndex: 1);
      expect(find.text(kGuideSteps[1].title), findsOneWidget);
      expect(find.text(kGuideSteps[0].title), findsNothing, reason: '不保留旧内容第二份');
      expect(find.byKey(const ValueKey('guide-card-enter-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('guide-progress-enter-1')), findsOneWidget);
      // 新内容：首帧淡入 0、上移 4px（AppReveal；emil 规则：不能凭空出现）。
      expect(_opacityOfCard(tester, 1), lessThan(0.05));
      expect(_cardDy(tester, 1), greaterThan(0.0));
      await tester.pump(const Duration(milliseconds: 100));
      final opMid = _opacityOfCard(tester, 1);
      expect(opMid, greaterThan(0.0));
      expect(opMid, lessThan(1.0));
      expect(_cardDy(tester, 1), lessThan(4.0));
      await tester.pumpAndSettle();
      expect(_opacityOfCard(tester, 1), 1.0);
      expect(_cardDy(tester, 1), 0.0);
      // 进度文案跟随步骤。
      expect(
        tester.widget<Text>(find.byKey(const Key('guide-progress'))).data,
        guideProgressLabel(1),
      );
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('按钮按压轻反馈（PressScale）且不拦点击；完成/跳过回调照常', (tester) async {
      var next = 0;
      var skip = 0;
      await _pumpOverlay(
        tester,
        holes: const [],
        stepIndex: 0,
        onNext: () => next++,
        onSkip: () => skip++,
      );
      await tester.pumpAndSettle();
      expect(
        find.ancestor(
          of: find.byKey(const Key('guide-next')),
          matching: find.byType(PressScale),
        ),
        findsOneWidget,
      );
      expect(
        find.ancestor(
          of: find.byKey(const Key('guide-skip')),
          matching: find.byType(PressScale),
        ),
        findsOneWidget,
      );
      expect(
        find.ancestor(
          of: find.byKey(const Key('guide-prev')),
          matching: find.byType(PressScale),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('guide-next')));
      await tester.pump();
      expect(next, 1);
      await tester.tap(find.byKey(const Key('guide-skip')));
      await tester.pump();
      expect(skip, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('连续滚动式更新：洞跟随新矩形，停止后 200ms 内收敛；空闲不排帧', (tester) async {
      Rect rectAt(int i) => Rect.fromLTWH(20, 60 - i * 10.0, 280, 120);
      await _pumpOverlay(tester, holes: [rectAt(0)]);
      await tester.pumpAndSettle();
      for (var i = 1; i <= 5; i++) {
        await _pumpOverlay(tester, holes: [rectAt(i)]);
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpAndSettle();
      expect(_spot(tester).holes, [rectAt(5)]);
      expect(tester.binding.hasScheduledFrame, isFalse);
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(tester.takeException(), isNull);
    });
  });
}
