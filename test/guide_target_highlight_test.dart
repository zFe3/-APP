import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/app_theme.dart';
import 'package:student_overview/app/design_tokens.dart';
import 'package:student_overview/app/shell_tab.dart';
import 'package:student_overview/app/widgets/app_motion.dart';
import 'package:student_overview/features/guide/guide_anchors.dart';
import 'package:student_overview/features/guide/guide_content.dart';
import 'package:student_overview/features/guide/quick_start_guide_overlay.dart';
import 'package:student_overview/features/home/home_page.dart';
import 'package:student_overview/features/timetable/timetable_page.dart';
import 'package:student_overview/features/todo/todo_page.dart';

import 'guide_test_support.dart';

/// R26 W2：引导高亮「画在目标本体上」验收（去 200ms 洞插值 + 本体主色高亮）。
///
/// 覆盖：
/// - 洞零延迟直切：首帧即新矩形、无中间态、终态=新锚点、结束/空闲不排帧；
/// - 减弱动效（洞直切、卡片无位移、保留短淡入）、步骤切换/进度/按压/key；
/// - 本体高亮语义：主色描边 + 洞内不压暗（极低透明度主色提亮）+ 轻外发光；
///   颜色只由 scheme/strokeColor 派生；像素探针实测 alpha/颜色；亮暗主题都成立；
/// - 全 App 集成：拖蒙层滚动时洞逐帧直取当前锚点（宿主测量至多滞后 1 帧并
///   在下一帧追上，无 200ms 插值）；停止/结束/空闲不排帧；第 3/4/5 步锚点。
GuideSpotlightPainter _spot(WidgetTester tester) {
  final custom = tester.widget<CustomPaint>(
    find.byKey(const Key('guide-spotlight')),
  );
  return custom.painter! as GuideSpotlightPainter;
}

/// 复用同一个 ThemeData 实例：MaterialApp 的 AnimatedTheme 用 ThemeData.== 判
/// 变化，而 AppThemeTokens/AppSemanticColors 未实现 ==（按对象身份比较）——每次
/// 重泵都 new 一个 AppTheme.light() 会被当成「换主题」并触发 200ms 主题过渡，
/// 干扰「洞直切不排帧」的断言。真实 App 不会像单测这样反复重泵主题。
final ThemeData _lightTheme = AppTheme.light();
final ThemeData _darkTheme = AppTheme.dark();

Future<void> _pumpOverlay(
  WidgetTester tester, {
  required List<Rect> holes,
  int stepIndex = 0,
  bool reduced = false,
  ThemeData? theme,
  VoidCallback? onNext,
  VoidCallback? onPrev,
  VoidCallback? onSkip,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? _lightTheme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
        child: child!,
      ),
      home: Scaffold(
        body: QuickStartGuideOverlay(
          stepIndex: stepIndex,
          holes: holes,
          onSkip: onSkip ?? () {},
          onPrev: onPrev ?? () {},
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

/// 整层入场淡入的 Opacity（在树里最外层：TweenAnimationBuilder 的 builder 产出）。
double _outerOpacity(WidgetTester tester) {
  final opacities = tester.widgetList<Opacity>(
    find.descendant(
      of: find.byKey(const Key('quick-start-guide')),
      matching: find.byType(Opacity),
    ),
  );
  return opacities.first.opacity;
}

/// 整层入场淡入时长（树里第一个 TweenAnimationBuilder 即外层的淡入）。
Duration _outerFadeDuration(WidgetTester tester) {
  final tweens = tester.widgetList<TweenAnimationBuilder<double>>(
    find.descendant(
      of: find.byKey(const Key('quick-start-guide')),
      matching: find.byType(TweenAnimationBuilder<double>),
    ),
  );
  return tweens.first.duration;
}

/// 稳定后空闲不应再排帧：注册 persistent frame 计数，pump 120ms 应 0 帧。
Future<void> _expectIdleNoFrames(WidgetTester tester, {String? reason}) async {
  expect(tester.binding.hasScheduledFrame, isFalse, reason: reason);
  var frames = 0;
  SchedulerBinding.instance.addPersistentFrameCallback((_) => frames++);
  await tester.pump(const Duration(milliseconds: 120));
  expect(frames, 0, reason: reason ?? '空闲不应排帧');
  expect(tester.binding.hasScheduledFrame, isFalse);
}

bool _sameRects(List<Rect> a, List<Rect> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// 逐帧记录：拖动蒙层后每帧的「洞」与「当前锚点」。
typedef _Frame = ({Rect anchor, List<Rect> holes});

// ---------------------------------------------------------------------------
// 像素探针：PictureRecorder + Canvas + painter.paint → rawRgba（预乘 alpha）。
// ---------------------------------------------------------------------------

class _Pixels {
  _Pixels(this.bytes, this.width);

  final ByteData bytes;
  final int width;

  /// 读像素 (x, y)，返回预乘 [r, g, b, a]（0–255）。
  List<int> at(int x, int y) {
    final o = (y * width + x) * 4;
    return <int>[
      bytes.getUint8(o),
      bytes.getUint8(o + 1),
      bytes.getUint8(o + 2),
      bytes.getUint8(o + 3),
    ];
  }
}

Future<_Pixels> _renderPainter(
  GuideSpotlightPainter painter,
  int width,
  int height,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  painter.paint(canvas, Size(width.toDouble(), height.toDouble()));
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  picture.dispose();
  expect(bytes, isNotNull, reason: '像素探针应能读回光栅结果');
  return _Pixels(bytes!, width);
}

void main() {
  group('R26 W2 洞零延迟直切（overlay 级）', () {
    testWidgets('同长洞首帧即新矩形（不是旧值/中间值）、无 200ms 插值、结束不排帧', (tester) async {
      const a = Rect.fromLTWH(20, 60, 280, 120);
      const b = Rect.fromLTWH(20, 140, 280, 160);
      await _pumpOverlay(tester, holes: const [a]);
      await tester.pumpAndSettle();
      expect(_spot(tester).holes, [a]);

      await _pumpOverlay(tester, holes: const [b]);
      // 首个 pump 后立刻就是 B：不是 A，也不是 A→B 的中间值。
      final first = _spot(tester).holes;
      expect(first, [b]);
      expect(first.single, isNot(a));
      expect(first.single.top, b.top);
      expect(first.single.height, b.height);
      expect(
        tester.binding.hasScheduledFrame,
        isFalse,
        reason: '洞直切不排帧（无插值动画）',
      );

      await tester.pump(const Duration(milliseconds: 120));
      expect(_spot(tester).holes, [b], reason: '120ms 后仍是新矩形（不插值）');
      expect(
        tester.binding.hasScheduledFrame,
        isFalse,
        reason: '空闲不排帧，可 pumpAndSettle',
      );
      await tester.pumpAndSettle();
      expect(_spot(tester).holes, [b]);
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('多洞/空列表/长度变化直切（R21 单帧断言保持）', (tester) async {
      const a = Rect.fromLTWH(20, 60, 280, 120);
      const b = Rect.fromLTWH(20, 220, 280, 60);
      await _pumpOverlay(tester, holes: const [a]);
      await tester.pumpAndSettle();

      await _pumpOverlay(tester, holes: const [a, b]);
      expect(_spot(tester).holes, [a, b]);
      expect(tester.binding.hasScheduledFrame, isFalse);
      await tester.pump(const Duration(milliseconds: 120));
      expect(_spot(tester).holes, [a, b]);

      await _pumpOverlay(tester, holes: const []);
      expect(_spot(tester).holes, isEmpty);
      expect(_spot(tester).holes, isNot(contains(a)));
      expect(tester.binding.hasScheduledFrame, isFalse);

      await _pumpOverlay(tester, holes: const [b, a]);
      expect(_spot(tester).holes, [b, a]);
      expect(tester.binding.hasScheduledFrame, isFalse);
      await tester.pumpAndSettle();
      expect(_spot(tester).holes, [b, a]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('连续多帧不同洞（模拟滚动）：每帧直取当前矩形；停止后终态=末帧且无调度帧', (tester) async {
      Rect rectAt(int i) => Rect.fromLTWH(20, 60 - i * 10.0, 280, 120);
      await _pumpOverlay(tester, holes: [rectAt(0)]);
      await tester.pumpAndSettle();
      expect(_spot(tester).holes, [rectAt(0)]);

      for (var i = 1; i <= 5; i++) {
        await _pumpOverlay(tester, holes: [rectAt(i)]);
        expect(_spot(tester).holes, [
          rectAt(i),
        ], reason: '第 $i 帧洞应直取当前矩形（不是上一帧、不是中间值）');
        expect(tester.binding.hasScheduledFrame, isFalse, reason: '洞更新不排帧');
        await tester.pump(const Duration(milliseconds: 16));
        expect(_spot(tester).holes, [rectAt(i)], reason: '16ms 后仍为当前矩形（无过渡）');
        expect(tester.binding.hasScheduledFrame, isFalse);
      }
      await tester.pumpAndSettle();
      expect(_spot(tester).holes, [rectAt(5)], reason: '终态=末帧新矩形');
      await _expectIdleNoFrames(tester, reason: '滚动停止后空闲不排帧');
      expect(tester.takeException(), isNull);
    });

    test('shouldRepaint：洞/遮罩/描边/圆角变化为 true，全部相同为 false', () {
      const a = Rect.fromLTWH(20, 60, 280, 120);
      const b = Rect.fromLTWH(20, 140, 280, 160);
      const barrier = Color(0x00000000);
      const stroke = Color(0xFF3C6CF5);
      GuideSpotlightPainter paint({
        List<Rect> holes = const [a],
        Color barrierColor = barrier,
        Color strokeColor = stroke,
        double holeRadius = AppRadius.lg,
      }) => GuideSpotlightPainter(
        holes: holes,
        barrierColor: barrierColor,
        strokeColor: strokeColor,
        holeRadius: holeRadius,
      );

      final base = paint();
      expect(base.shouldRepaint(paint()), isFalse, reason: '同样的洞/颜色/圆角不必重画');
      expect(
        base.shouldRepaint(paint(holes: const [b])),
        isTrue,
        reason: '洞变了要重画',
      );
      expect(
        base.shouldRepaint(paint(holes: const [a, b])),
        isTrue,
        reason: '洞数量变了要重画',
      );
      expect(
        base.shouldRepaint(paint(barrierColor: const Color(0x66000000))),
        isTrue,
        reason: '遮罩色变了要重画',
      );
      expect(
        base.shouldRepaint(paint(strokeColor: const Color(0xFF7EA2FF))),
        isTrue,
        reason: '描边色变了要重画',
      );
      expect(
        base.shouldRepaint(paint(holeRadius: 12)),
        isTrue,
        reason: '圆角变了要重画',
      );
    });
  });

  group('R26 W2 保留的动效/结构（overlay 级）', () {
    testWidgets('整层入场淡入保留：200ms（首帧 0 → 中途部分 → 200ms 到位）', (tester) async {
      const a = Rect.fromLTWH(20, 60, 280, 120);
      await _pumpOverlay(tester, holes: const [a]);
      expect(
        _outerFadeDuration(tester),
        AppMotion.base,
        reason: '整层淡入 200ms（AppMotion.base）',
      );
      expect(_outerOpacity(tester), lessThan(0.05), reason: '首帧从透明开始');
      await tester.pump(const Duration(milliseconds: 100));
      final mid = _outerOpacity(tester);
      expect(mid, greaterThan(0.0));
      expect(mid, lessThan(1.0));
      await tester.pump(const Duration(milliseconds: 100));
      expect(_outerOpacity(tester), 1.0);
      await tester.pumpAndSettle();
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('减弱动效：洞直切、卡片无位移只短淡入、整层淡入缩到 120ms；可 settle', (tester) async {
      const a = Rect.fromLTWH(20, 60, 280, 120);
      const b = Rect.fromLTWH(20, 140, 280, 160);
      await _pumpOverlay(tester, holes: const [a], reduced: true);
      expect(_outerFadeDuration(tester), AppMotion.reducedFade);
      expect(_outerOpacity(tester), lessThan(1.0), reason: '减弱动效保留短淡入');
      expect(_cardDy(tester, 0), 0.0, reason: '减弱动效：卡片无上移动画');
      expect(_opacityOfCard(tester, 0), lessThan(1.0), reason: '保留短淡入');
      await tester.pump(const Duration(milliseconds: 100));
      expect(_outerOpacity(tester), lessThan(1.0), reason: '未到 120ms 不应提前结束');
      await tester.pump(const Duration(milliseconds: 20));
      expect(_outerOpacity(tester), 1.0);
      await tester.pumpAndSettle();
      expect(_opacityOfCard(tester, 0), 1.0);

      await _pumpOverlay(tester, holes: const [b], reduced: true);
      expect(_spot(tester).holes, [b], reason: '减弱动效：洞直接到位（不插值）');
      expect(_cardDy(tester, 0), 0.0);
      expect(tester.binding.hasScheduledFrame, isFalse);
      await tester.pumpAndSettle();
      expect(_spot(tester).holes, [b]);
      expect(tester.binding.hasScheduledFrame, isFalse);

      // 减弱动效换步：新卡片只淡入、不上移。
      await _pumpOverlay(tester, holes: const [b], stepIndex: 1, reduced: true);
      expect(_cardDy(tester, 1), 0.0, reason: '减弱动效：换步也不上移');
      expect(_opacityOfCard(tester, 1), lessThan(1.0));
      await tester.pump(const Duration(milliseconds: 60));
      final mid = _opacityOfCard(tester, 1);
      expect(mid, greaterThan(0.0));
      expect(mid, lessThan(1.0));
      await tester.pumpAndSettle();
      expect(_opacityOfCard(tester, 1), 1.0);
      expect(_cardDy(tester, 1), 0.0);
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('步骤切换照旧：新内容淡入 + 轻微上移（200ms 级）、旧内容不残留、进度/正文/按钮 key 正常', (
      tester,
    ) async {
      const a = Rect.fromLTWH(20, 60, 280, 120);
      await _pumpOverlay(tester, holes: const [a], stepIndex: 0);
      await tester.pumpAndSettle();
      expect(find.text(kGuideSteps[0].title), findsOneWidget);
      expect(find.byKey(const Key('guide-title')), findsOneWidget);
      expect(find.byKey(const Key('guide-body')), findsOneWidget);
      expect(find.byKey(const Key('guide-progress')), findsOneWidget);

      await _pumpOverlay(tester, holes: const [a], stepIndex: 1);
      expect(find.text(kGuideSteps[1].title), findsOneWidget);
      expect(find.text(kGuideSteps[1].body), findsOneWidget);
      expect(
        find.text(kGuideSteps[0].title),
        findsNothing,
        reason: '不保留旧内容第二份',
      );
      expect(find.byKey(const ValueKey('guide-card-enter-1')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('guide-progress-enter-1')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('guide-card-enter-0')), findsNothing);
      // 新内容首帧：淡入 0、上移 4px（AppReveal；不能凭空出现）。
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
      expect(
        tester.widget<Text>(find.byKey(const Key('guide-progress'))).data,
        guideProgressLabel(1),
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('guide-title'))).data,
        kGuideSteps[1].title,
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('guide-body'))).data,
        kGuideSteps[1].body,
      );
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('5 步：标题/正文/进度/按钮按 kGuideSteps 动态对齐；末步「完成」、首步「上一步」禁用', (
      tester,
    ) async {
      const a = Rect.fromLTWH(20, 60, 280, 120);
      final last = kGuideSteps.length - 1;
      for (var i = 0; i <= last; i++) {
        final step = kGuideSteps[i];
        await _pumpOverlay(tester, holes: const [a], stepIndex: i);
        await tester.pumpAndSettle();
        expect(find.text(step.title), findsOneWidget, reason: '第 ${i + 1} 步标题');
        expect(find.text(step.body), findsOneWidget, reason: '第 ${i + 1} 步正文');
        expect(
          find.text(guideProgressLabel(i)),
          findsOneWidget,
          reason: '第 ${i + 1} 步进度',
        );
        expect(find.byKey(ValueKey('guide-card-enter-$i')), findsOneWidget);
        expect(find.byKey(ValueKey('guide-progress-enter-$i')), findsOneWidget);
        expect(find.byKey(const Key('guide-skip')), findsOneWidget);
        expect(find.byKey(const Key('guide-prev')), findsOneWidget);
        expect(find.byKey(const Key('guide-next')), findsOneWidget);
        expect(
          tester
              .widget<TextButton>(find.byKey(const Key('guide-prev')))
              .onPressed,
          i == 0 ? isNull : isNotNull,
          reason: '首步「上一步」禁用但仍显示；其余步可用',
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('guide-next')),
            matching: find.text(i == last ? '完成' : '下一步'),
          ),
          findsOneWidget,
          reason: '末步按钮为「完成」，其余为「下一步」',
        );
        expect(step.anchors, isNotEmpty, reason: '每步都应声明锚点（GuideAnchors id）');
        expect(find.byKey(const Key('guide-spotlight')), findsOneWidget);
        expect(tester.binding.hasScheduledFrame, isFalse);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('按钮按压反馈与回调照旧：PressScale 包住三个按钮、按下缩放 0.97、回调触发', (tester) async {
      var next = 0;
      var prev = 0;
      var skip = 0;
      await _pumpOverlay(
        tester,
        holes: const [],
        stepIndex: 1,
        onNext: () => next++,
        onPrev: () => prev++,
        onSkip: () => skip++,
      );
      await tester.pumpAndSettle();
      for (final key in const ['guide-skip', 'guide-prev', 'guide-next']) {
        final press = find.ancestor(
          of: find.byKey(Key(key)),
          matching: find.byType(PressScale),
        );
        expect(press, findsOneWidget, reason: '$key 应包在 PressScale 里');
      }

      final nextPress = find.ancestor(
        of: find.byKey(const Key('guide-next')),
        matching: find.byType(PressScale),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('guide-next'))),
      );
      await tester.pump();
      final animated = tester.widget<AnimatedScale>(
        find.descendant(of: nextPress, matching: find.byType(AnimatedScale)),
      );
      expect(animated.scale, AppMotion.pressScale, reason: '按下时缩放 0.97');
      await gesture.up();
      await tester.pumpAndSettle();
      expect(next, 1, reason: '按压反馈不拦点击：下一步回调照常');

      await tester.tap(find.byKey(const Key('guide-prev')));
      await tester.pumpAndSettle();
      expect(prev, 1);
      await tester.tap(find.byKey(const Key('guide-skip')));
      await tester.pump();
      expect(skip, 1);
      expect(tester.takeException(), isNull);
    });
  });

  group('R26 W2 本体高亮语义', () {
    testWidgets(
      '亮色：strokeColor=scheme.primary(#3C6CF5)、holeRadius=tokens.radii.lg=16、barrier=scrim@0.64，高亮只由主色派生',
      (tester) async {
        const a = Rect.fromLTWH(20, 60, 280, 120);
        await _pumpOverlay(tester, holes: const [a]);
        await tester.pumpAndSettle();
        final scheme = _lightTheme.colorScheme;
        final painter = _spot(tester);

        expect(scheme.primary, const Color(0xFF3C6CF5), reason: 'Mochi 亮色主色');
        expect(painter.holes, [a]);
        expect(
          painter.strokeColor,
          scheme.primary,
          reason: '本体描边色 = scheme.primary',
        );
        expect(painter.strokeColor, const Color(0xFF3C6CF5));
        expect(painter.holeRadius, AppRadii.mochi.lg);
        expect(painter.holeRadius, AppRadii.freshMorningTeal.lg);
        expect(painter.holeRadius, AppRadius.lg);
        expect(painter.holeRadius, 16, reason: '圆角沿用 tokens.radii.lg（Mochi 16）');
        expect(
          painter.barrierColor,
          scheme.scrim.withValues(alpha: 0.64),
          reason: '遮罩 = scheme.scrim 64%（视觉同原黑色 64%）',
        );
        expect(painter.barrierColor.a, closeTo(0.64, 1e-9));
        expect((painter.barrierColor.a * 255).round(), 163);

        // 默认 holeRadius 与 overlay 传入的 tokens.radii.lg 一致（未传时也是 16）。
        const defaults = GuideSpotlightPainter(
          holes: <Rect>[],
          barrierColor: Color(0xFF000000),
          strokeColor: Color(0xFF000000),
        );
        expect(defaults.holeRadius, AppRadius.lg);
        expect(defaults.holeRadius, AppRadii.mochi.lg);
        expect(defaults.holeRadius, AppRadii.freshMorningTeal.lg);
        expect(defaults.holeRadius, 16);

        // 外发光/提亮只由 strokeColor 派生（无硬编码色值），量级符合「轻」。
        expect(
          painter.glowColor,
          scheme.primary.withValues(alpha: GuideSpotlightPainter.glowAlpha),
        );
        expect(
          painter.innerTintColor,
          scheme.primary.withValues(
            alpha: GuideSpotlightPainter.innerTintAlpha,
          ),
        );
        expect(GuideSpotlightPainter.outlineWidth, inInclusiveRange(2.0, 2.5));
        expect(
          GuideSpotlightPainter.glowWidth,
          greaterThan(GuideSpotlightPainter.outlineWidth),
        );
        expect(GuideSpotlightPainter.glowBlurSigma, greaterThan(0));
        expect(GuideSpotlightPainter.glowAlpha, inInclusiveRange(0.2, 0.6));
        expect(
          GuideSpotlightPainter.innerTintAlpha,
          inInclusiveRange(0.05, 0.15),
        );
        expect(
          GuideSpotlightPainter.glowAlpha,
          greaterThan(GuideSpotlightPainter.innerTintAlpha),
        );

        // 卡片阴影也只从 scheme 派生（不再写死 Colors.black）。
        final card = tester.widget<Material>(
          find.byKey(const Key('guide-card')),
        );
        expect(card.shadowColor, scheme.shadow.withValues(alpha: 0.4));
        expect(card.elevation, 10);
      },
    );

    testWidgets('深色主题：strokeColor=暗色 primary、光晕/提亮随暗色主色、遮罩仍 64% scrim', (
      tester,
    ) async {
      const a = Rect.fromLTWH(20, 60, 280, 120);
      await _pumpOverlay(tester, holes: const [a], theme: _darkTheme);
      await tester.pumpAndSettle();
      final light = _lightTheme.colorScheme;
      final dark = _darkTheme.colorScheme;
      final painter = _spot(tester);

      expect(
        Theme.of(tester.element(find.byKey(const Key('quick-start-guide'))))
            .brightness,
        Brightness.dark,
      );
      expect(dark.primary, const Color(0xFF7EA2FF), reason: 'Mochi 暗色主色');
      expect(painter.strokeColor, dark.primary, reason: '深色主题描边 = 暗色 primary');
      expect(painter.strokeColor, isNot(light.primary), reason: '不是写死的亮色主色');
      expect(painter.holeRadius, AppRadius.lg);
      expect(painter.holeRadius, 16);
      expect(painter.barrierColor, dark.scrim.withValues(alpha: 0.64));
      expect(
        painter.glowColor,
        dark.primary.withValues(alpha: GuideSpotlightPainter.glowAlpha),
      );
      expect(
        painter.innerTintColor,
        dark.primary.withValues(alpha: GuideSpotlightPainter.innerTintAlpha),
      );
      final card = tester.widget<Material>(find.byKey(const Key('guide-card')));
      expect(card.shadowColor, dark.shadow.withValues(alpha: 0.4));
    });

    testWidgets(
      '无写死色值：自定义 scheme.primary/scrim/shadow 时描边/遮罩/阴影全部随 scheme 派生',
      (tester) async {
        final base = _lightTheme;
        const customPrimary = Color(0xFF123456);
        const customScrim = Color(0xFF102030);
        const customShadow = Color(0xFF203040);
        final theme = base.copyWith(
          colorScheme: base.colorScheme.copyWith(
            primary: customPrimary,
            scrim: customScrim,
            shadow: customShadow,
          ),
        );
        await _pumpOverlay(
          tester,
          holes: const [Rect.fromLTWH(20, 60, 280, 120)],
          theme: theme,
        );
        await tester.pumpAndSettle();
        final painter = _spot(tester);
        expect(painter.strokeColor, customPrimary);
        expect(painter.strokeColor, isNot(_lightTheme.colorScheme.primary));
        expect(painter.barrierColor, customScrim.withValues(alpha: 0.64));
        expect(
          painter.glowColor,
          customPrimary.withValues(alpha: GuideSpotlightPainter.glowAlpha),
        );
        expect(
          painter.innerTintColor,
          customPrimary.withValues(alpha: GuideSpotlightPainter.innerTintAlpha),
        );
        final card = tester.widget<Material>(
          find.byKey(const Key('guide-card')),
        );
        expect(card.shadowColor, customShadow.withValues(alpha: 0.4));
      },
    );

    testWidgets('像素探针（亮/暗）：洞内主色提亮不压暗、洞外 64% 静态压暗、洞边主色实线、外圈 Mochi 主色柔光、圆角生效', (
      tester,
    ) async {
      const size = Size(320, 240);
      const hole = Rect.fromLTWH(60, 60, 160, 100);
      final barrierAlpha = 0.64 * 255;

      for (final theme in <ThemeData>[_lightTheme, _darkTheme]) {
        final scheme = theme.colorScheme;
        final primary = scheme.primary;
        final pr = (primary.r * 255).round();
        final pg = (primary.g * 255).round();
        final pb = (primary.b * 255).round();
        final label = theme.brightness == Brightness.dark ? 'dark' : 'light';
        expect(
          primary,
          theme.brightness == Brightness.dark
              ? const Color(0xFF7EA2FF)
              : const Color(0xFF3C6CF5),
          reason: '$label：Mochi 主色（亮 #3C6CF5 / 暗 #7EA2FF）',
        );

        await _pumpOverlay(tester, holes: const [hole], theme: theme);
        await tester.pumpAndSettle();
        final painter = _spot(tester);
        final pixels = await tester.runAsync(
          () =>
              _renderPainter(painter, size.width.toInt(), size.height.toInt()),
        );
        expect(pixels, isNotNull, reason: '$label：像素探针应返回结果');
        final probe = pixels!;

        // 1) 洞内中心：不是 64% 黑；是极低透明度主色提亮（alpha≈innerTintAlpha）。
        final center = probe.at(140, 110);
        expect(
          center[3],
          closeTo(GuideSpotlightPainter.innerTintAlpha * 255, 3),
          reason: '$label：洞内仅叠 ${GuideSpotlightPainter.innerTintAlpha} 主色提亮',
        );
        expect(
          center[3],
          lessThan(barrierAlpha / 2),
          reason: '$label：洞内不得压暗成 64% 黑',
        );
        expect(
          center[0],
          closeTo(pr * GuideSpotlightPainter.innerTintAlpha, 3),
        );
        expect(
          center[1],
          closeTo(pg * GuideSpotlightPainter.innerTintAlpha, 3),
        );
        expect(
          center[2],
          closeTo(pb * GuideSpotlightPainter.innerTintAlpha, 3),
        );
        // 去掉预乘 alpha 后就是主题主色（带主色 tint，不是黑/灰）。
        final centerAlpha = center[3].toDouble();
        expect(
          center[0] / centerAlpha,
          closeTo(primary.r, 0.07),
          reason: '$label：洞内 R 偏主色',
        );
        expect(
          center[1] / centerAlpha,
          closeTo(primary.g, 0.07),
          reason: '$label：洞内 G 偏主色',
        );
        expect(
          center[2] / centerAlpha,
          closeTo(primary.b, 0.07),
          reason: '$label：洞内 B 偏主色',
        );

        // 2) 洞外：静态压暗 = barrierColor（scrim 64%），无主色。
        final outside = probe.at(10, 10);
        expect(
          outside[3],
          closeTo(barrierAlpha, 2),
          reason: '$label：洞外 64% 压暗',
        );
        expect(outside[0], lessThanOrEqualTo(2));
        expect(outside[1], lessThanOrEqualTo(2));
        expect(outside[2], lessThanOrEqualTo(2));

        // 3) 洞边：2.25 宽主色实线描边（像素 59/60 被实线完全覆盖）。
        for (final x in const [59, 60]) {
          final edge = probe.at(x, 110);
          expect(edge[3], greaterThanOrEqualTo(253), reason: '$label：描边不透明');
          expect(edge[0], closeTo(pr, 2), reason: '$label：描边=主色 R');
          expect(edge[1], closeTo(pg, 2), reason: '$label：描边=主色 G');
          expect(edge[2], closeTo(pb, 2), reason: '$label：描边=主色 B');
        }

        // 4) 外圈柔光：洞口外 3px 处被主色光晕提亮（alpha 高于纯遮罩、偏主色），
        //    再远（8px）衰减回接近遮罩 → 证明是 blur 外发光而非硬边/硬编码色。
        final nearHalo = probe.at(57, 110);
        final farHalo = probe.at(52, 110);
        expect(
          nearHalo[3],
          greaterThan(outside[3] + 8),
          reason: '$label：洞边外侧应有柔和主色光晕',
        );
        expect(nearHalo[3], greaterThan(farHalo[3]), reason: '$label：光晕向外衰减');
        expect(
          farHalo[3],
          greaterThanOrEqualTo(outside[3]),
          reason: '$label：远处回到遮罩基线',
        );
        // 光晕应是主色（亮 #3C6CF5 / 暗 #7EA2FF 的蓝通道明显高于红/绿），
        // 而不是灰/白（灰/白三通道接近）。
        expect(
          nearHalo[2],
          greaterThan(nearHalo[0] + 8),
          reason: '$label：光晕应偏主色（蓝 > 红）而非灰/白',
        );
        expect(
          nearHalo[2],
          greaterThan(nearHalo[1] + 8),
          reason: '$label：光晕应偏主色（蓝 > 绿）',
        );
        expect(nearHalo[1], greaterThan(nearHalo[0]), reason: '$label：光晕 G 也高于 R');

        // 5) 圆角半径生效：圆角外（61,61）仍压暗；圆角内（75,75）是洞内提亮。
        final cornerOutside = probe.at(61, 61);
        final cornerInside = probe.at(75, 75);
        expect(
          cornerOutside[3],
          greaterThan(140),
          reason: '$label：圆角外的洞角仍被压暗（holeRadius=16 生效）',
        );
        expect(
          cornerInside[3],
          closeTo(GuideSpotlightPainter.innerTintAlpha * 255, 3),
          reason: '$label：圆角内是洞内提亮',
        );

        // 6) 对照：holes 为空时同一点是整屏 64% 压暗；有洞时洞内 alpha 远低于遮罩。
        final blank = await tester.runAsync(
          () => _renderPainter(
            GuideSpotlightPainter(
              holes: const [],
              barrierColor: painter.barrierColor,
              strokeColor: painter.strokeColor,
              holeRadius: painter.holeRadius,
            ),
            size.width.toInt(),
            size.height.toInt(),
          ),
        );
        expect(blank, isNotNull);
        final blankCenter = blank!.at(140, 110);
        expect(
          blankCenter[3],
          closeTo(barrierAlpha, 2),
          reason: '$label：无洞时整屏 64% 压暗',
        );
        expect(
          blankCenter[3],
          greaterThan(center[3] + 100),
          reason: '$label：挖洞后洞内 alpha 应远低于整屏遮罩（洞内不压暗）',
        );
      }
      expect(tester.takeException(), isNull);
    });
  });

  group('R26 W2 全 App 集成', () {
    testWidgets('第 2 步拖蒙层滚动：洞逐帧直取当前锚点（至多滞后 1 帧测量）、停止后精确相等且空闲不排帧；跳过后无洞不排帧', (
      tester,
    ) async {
      final db = newGuideDb();
      addTearDown(db.close);
      await seedNewUser(db);
      await pumpGuideApp(tester, db: db, size: const Size(360, 800));

      await tapGuideNext(tester); // 第 2 步：穿搭卡
      expectGuideStep(tester, 1);
      final startAnchor = GuideAnchors.rectOf(GuideAnchorIds.homeOutfit)!;
      expect(_spot(tester).holes, [startAnchor], reason: '进入第 2 步即精确等于当前锚点');
      expect(tester.binding.hasScheduledFrame, isFalse);

      Rect anchorNow() => GuideAnchors.rectOf(GuideAnchorIds.homeOutfit)!;
      List<Rect> holesNow() => List<Rect>.of(_spot(tester).holes);
      final observed = <_Frame>[(anchor: anchorNow(), holes: holesNow())];

      // 拖蒙层滚动首页（手动分步 moveBy + pump，逐帧采样洞与锚点）。
      final gesture = await tester.startGesture(const Offset(180, 220));
      await gesture.moveBy(const Offset(0, -24)); // 越过 touch slop，蒙层把纵向拖动转给首页
      await tester.pump();
      observed.add((anchor: anchorNow(), holes: holesNow()));
      for (var i = 0; i < 6; i++) {
        await gesture.moveBy(const Offset(0, -10));
        await tester.pump();
        observed.add((anchor: anchorNow(), holes: holesNow()));
        await tester.pump(); // 宿主补帧：下一帧洞应追上当前锚点
        observed.add((anchor: anchorNow(), holes: holesNow()));
      }
      await gesture.up();
      await tester.pumpAndSettle();

      final endAnchor = anchorNow();
      expect(
        endAnchor.top,
        lessThan(startAnchor.top),
        reason: '蒙层上的竖直拖动应滚动首页、穿搭卡锚点上移',
      );

      // 逐帧语义：洞要么精确等于当前锚点（追平），要么精确等于上一帧锚点
      // （宿主在 drawFrame 之后测量，滚动中至多滞后 1 帧）；绝不出现插值/中间矩形。
      var lagFrames = 0;
      var anchorChanges = 0;
      for (var i = 1; i < observed.length; i++) {
        final cur = observed[i];
        final prev = observed[i - 1];
        if (cur.anchor != prev.anchor) anchorChanges++;
        final hitCurrent = _sameRects(cur.holes, [cur.anchor]);
        final hitPrev = _sameRects(cur.holes, [prev.anchor]);
        expect(
          hitCurrent || hitPrev,
          isTrue,
          reason:
              '第 $i 帧：洞 ${cur.holes} 必须精确等于当前锚点 ${cur.anchor} '
              '或上一帧锚点 ${prev.anchor}（不得插值/停在旧坐标）',
        );
        if (!hitCurrent) {
          lagFrames++;
          expect(hitPrev, isTrue, reason: '第 $i 帧滞后时必须恰好是上一帧锚点（1 帧测量时序）');
          // 滞后只允许 1 帧：若下一帧锚点未再变化，它必须已追平。
          if (i + 1 < observed.length && observed[i + 1].anchor == cur.anchor) {
            expect(
              _sameRects(observed[i + 1].holes, [cur.anchor]),
              isTrue,
              reason: '第 ${i + 1} 帧应追平当前锚点（滞后不超过 1 帧）',
            );
          }
        }
      }
      expect(anchorChanges, greaterThan(0), reason: '滚动过程中锚点应逐帧变化');
      expect(
        lagFrames,
        greaterThan(0),
        reason: '宿主在 drawFrame 之后测量：滚动中应观察到 1 帧测量时序（不是 200ms 插值）',
      );
      expect(
        lagFrames,
        lessThanOrEqualTo(anchorChanges),
        reason: '每个锚点变化至多滞后 1 帧',
      );
      expect(observed.map((f) => f.holes.length).toSet(), {
        1,
      }, reason: '滚动全程 1 个洞');

      // 停止后：终态精确等于当前锚点；无排帧、空闲不排帧（宿主补帧不持续排帧）。
      expect(_spot(tester).holes, [
        endAnchor,
      ], reason: '停止后洞必须精确等于当前锚点（最后稳定帧不再滞后）');
      expect(tester.binding.hasScheduledFrame, isFalse);
      await _expectIdleNoFrames(tester, reason: '滚动停止后空闲不排帧');
      expect(tester.takeException(), isNull);

      // 跳过结束：无引导层 / 无 guide-spotlight，之后空闲不排帧。
      await tapGuideSkip(tester);
      expect(find.byKey(const Key('quick-start-guide')), findsNothing);
      expect(find.byKey(const Key('guide-spotlight')), findsNothing);
      expect(tester.binding.hasScheduledFrame, isFalse);
      await _expectIdleNoFrames(tester, reason: '跳过结束空闲不排帧');
      expect((await readGuideProfile(db)).guideVersion, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      '步骤/锚点：第 3 步=导入+主体（课表 Tab）、第 4 步=待办+专注（待办 Tab）、末步=底栏；完成后回今天且空闲不排帧',
      (tester) async {
        final db = newGuideDb();
        addTearDown(db.close);
        await seedNewUser(db);
        await pumpGuideApp(tester, db: db, size: const Size(360, 800));

        await tapGuideNext(tester); // 第 2 步（今天）
        expectGuideStep(tester, 1);

        // 第 3 步：课表 Tab → 2 个洞 = 导入按钮 + 课表主体。
        await tapGuideNext(tester);
        expectGuideStep(tester, 2);
        expect(find.byType(TimetablePage), findsOneWidget);
        expect(find.byType(HomePage), findsNothing, reason: '第 3 步应离开今天 Tab');
        final timetableImport = GuideAnchors.rectOf(
          GuideAnchorIds.timetableImport,
        );
        final timetableBody = GuideAnchors.rectOf(GuideAnchorIds.timetableBody);
        expect(timetableImport, isNotNull);
        expect(timetableBody, isNotNull);
        expect(kGuideSteps[2].anchors, [
          GuideAnchorIds.timetableImport,
          GuideAnchorIds.timetableBody,
        ]);
        expect(_spot(tester).holes, [
          timetableImport,
          timetableBody,
        ], reason: '第 3 步 2 个洞 = 导入按钮 + 课表主体');
        expect(tester.binding.hasScheduledFrame, isFalse);

        // 第 4 步：切到待办 Tab → 2 个洞 = 专注小条 + 本周进度；切 Tab 后即精确。
        await tapGuideNext(tester);
        expectGuideStep(tester, 3);
        expect(find.byType(TodoPage), findsOneWidget, reason: '第 4 步应切到待办 Tab');
        expect(find.byType(TimetablePage), findsNothing, reason: '第 4 步应离开课表 Tab');
        expect(find.byType(HomePage), findsNothing, reason: '第 4 步应离开今天 Tab');
        final todoFocus = GuideAnchors.rectOf(GuideAnchorIds.todoFocusStrip);
        final todoProgress = GuideAnchors.rectOf(GuideAnchorIds.todoProgress);
        expect(todoFocus, isNotNull, reason: '待办页专注小条锚点应已挂载');
        expect(todoProgress, isNotNull, reason: '待办页本周进度锚点应已挂载');
        expect(kGuideSteps[3].anchors, [
          GuideAnchorIds.todoFocusStrip,
          GuideAnchorIds.todoProgress,
        ]);
        expect(_spot(tester).holes, [
          todoFocus,
          todoProgress,
        ], reason: '第 4 步 2 个洞 = 专注小条 + 本周进度；切 Tab 后即精确等于当前锚点');
        expect(tester.binding.hasScheduledFrame, isFalse);

        // 末步：回今天 Tab → 1 个洞 = 底栏（shellBottomNav；用 kGuideSteps 动态取锚点）。
        await tapGuideNext(tester);
        final last = kGuideSteps.length - 1;
        expectGuideStep(tester, last);
        expect(last, 4, reason: '当前口径 5 步：末步即第 5 步');
        expect(find.byType(HomePage), findsOneWidget, reason: '末步应回今天 Tab');
        expect(find.byType(TodoPage), findsNothing);
        expect(kGuideSteps[last].anchors, [GuideAnchorIds.shellBottomNav]);
        final lastAnchors = <Rect>[
          for (final id in kGuideSteps[last].anchors) GuideAnchors.rectOf(id)!,
        ];
        expect(lastAnchors, hasLength(1));
        expect(_spot(tester).holes, lastAnchors, reason: '末步 1 个洞 = 底栏');
        expect(tester.binding.hasScheduledFrame, isFalse);
        await _expectIdleNoFrames(tester, reason: '末步稳定后空闲不排帧');

        // 「完成」结束：引导层 / guide-spotlight 消失、回今天 Tab、写库、空闲不排帧。
        await tapGuideNext(tester); // 末步按钮为「完成」
        expect(find.byKey(const Key('quick-start-guide')), findsNothing);
        expect(find.byKey(const Key('guide-spotlight')), findsNothing);
        expect(find.byType(HomePage), findsOneWidget);
        expect(currentShellTab(tester), ShellTab.today);
        expect(tester.binding.hasScheduledFrame, isFalse);
        await _expectIdleNoFrames(tester, reason: '完成后空闲不排帧');
        expect((await readGuideProfile(db)).guideVersion, 1);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
