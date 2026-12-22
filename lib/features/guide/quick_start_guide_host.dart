import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/constants/guide_versions.dart';
import '../../data/db/app_database.dart';
import '../timetable/timetable_page.dart';
import 'guide_anchors.dart';
import 'guide_content.dart';
import 'guide_controller.dart';
import 'quick_start_guide_overlay.dart';

/// 新手引导宿主：挂在 `MaterialApp.builder` 里、盖在 Navigator 之上。
///
/// 职责：
/// 1. **首启自动弹**：档案加载完成且 `guide_version < kCurrentGuideVersion`
///    时自动 `startFirstRun()`（本次运行只处理一次；加载中 / 无档案不处理，
///    等首启完成 invalidate `profileProvider` 后再触发）。
/// 2. **路由联动**：课表步（第 3 步）自动 push `TimetablePage`；离开课表步
///    或引导结束 / 从设置·帮助中心重放时 `popUntil(isFirst)` 回首页。
/// 3. **锚点测量**：按当前步骤的锚点 id 连续测量若干帧（容忍路由转场、滚动、
///    入场动画），矩形变化才 setState；有上限并会自己停下，不会拖死
///    `pumpAndSettle`。锚点缺失时只画整屏遮罩 + 卡片（优雅降级）。
///
/// 首页滚动由首页自己监听步骤（`scrollAnchor`）；本宿主不滚动页面。
/// 系统返回键在引导期间不强制拦截（已知边界，见 R21 报告）。
class QuickStartGuideHost extends ConsumerStatefulWidget {
  const QuickStartGuideHost({
    super.key,
    required this.navigatorKey,
    required this.child,
  });

  /// `MaterialApp.navigatorKey`：宿主通过它 push/pop 课表页与回首页。
  final GlobalKey<NavigatorState> navigatorKey;

  /// `MaterialApp.builder` 的 child（Navigator）。
  final Widget child;

  @override
  ConsumerState<QuickStartGuideHost> createState() =>
      _QuickStartGuideHostState();
}

class _QuickStartGuideHostState extends ConsumerState<QuickStartGuideHost> {
  /// 首启自动弹本次运行只处理一次。
  bool _autoHandled = false;

  /// 是否由引导宿主推入了课表页（离开课表步 / 引导结束时负责 pop 回首页）。
  bool _timetablePushed = false;

  /// 步骤/会话变化后的同步（路由 + 清理 + 测量）每帧只排一次。
  bool _syncScheduled = false;

  /// 上一次已同步的会话键（`stepIndex:replay`；null = 无引导）。
  String? _syncKey;

  /// 当前步骤量到的锚点矩形（id → 屏幕矩形）；未量到的不画洞。
  Map<String, Rect> _anchorRects = <String, Rect>{};

  /// 测量循环代数：步骤一变就 +1，让正在等下一帧的旧循环重新计数。
  int _measureToken = 0;
  bool _measureScheduled = false;

  // ---------------------------------------------------------------------------
  // 首启自动弹
  // ---------------------------------------------------------------------------

  void _maybeAutoStart(AsyncValue<UserProfile?> profile) {
    if (_autoHandled) return;
    // 加载中 / 出错 / 还没有档案：不动，等 onboarding 完成 invalidate 后再说。
    final data = profile.asData?.value;
    if (data == null) return;
    _autoHandled = true;
    if (data.guideVersion >= kCurrentGuideVersion) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final controller = ref.read(guideControllerProvider.notifier);
      // 期间若已通过设置/帮助中心打开重放（或已在引导中），不要顶掉它。
      if (!controller.isActive) controller.startFirstRun();
    });
  }

  // ---------------------------------------------------------------------------
  // 步骤变化 → 路由同步 + 锚点测量
  // ---------------------------------------------------------------------------

  void _scheduleSync() {
    if (_syncScheduled) return;
    _syncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncScheduled = false;
      if (!mounted) return;
      final session = ref.read(guideControllerProvider);
      final key = session == null
          ? null
          : '${session.stepIndex}:${session.replay}';
      if (key != _syncKey) {
        _syncKey = key;
        // 步骤切换：先清掉上一步的洞（避免旧位置残留），再重新测量。
        if (_anchorRects.isNotEmpty) {
          setState(() => _anchorRects = <String, Rect>{});
        }
      }
      _syncRoute();
      if (session != null) {
        _requestMeasure();
      } else {
        // 引导结束：让可能还在跑的测量循环下一帧自行退出。
        _measureToken++;
      }
    });
  }

  /// 让路由栈与当前引导步骤一致：课表步 push 课表；其余情况回首页。
  void _syncRoute() {
    final nav = widget.navigatorKey.currentState;
    if (nav == null) return;
    final session = ref.read(guideControllerProvider);
    if (session == null) {
      // 引导结束（完成/跳过）：回首页（例如在课表步结束，或重放时从设置/帮助页开始）。
      if (_timetablePushed || nav.canPop()) {
        nav.popUntil((route) => route.isFirst);
      }
      _timetablePushed = false;
      return;
    }
    final step = kGuideSteps[session.stepIndex.clamp(0, kGuideSteps.length - 1)];
    if (step.page == GuideStepPage.timetable) {
      if (!_timetablePushed) {
        _timetablePushed = true;
        unawaited(
          nav.push(
            MaterialPageRoute<void>(builder: (_) => const TimetablePage()),
          ),
        );
      }
      return;
    }
    // 首页步骤：从课表步回来、或从设置/帮助中心重放（路由栈里还有别的页）→ 回首页。
    if (_timetablePushed || nav.canPop()) {
      nav.popUntil((route) => route.isFirst);
    }
    _timetablePushed = false;
  }

  // ---------------------------------------------------------------------------
  // 锚点测量（容忍转场/滚动：逐帧量，连续稳定即停，有上限）
  // ---------------------------------------------------------------------------

  void _requestMeasure() {
    _measureToken++;
    if (_measureScheduled) return;
    _measureScheduled = true;
    SchedulerBinding.instance.scheduleFrame();
    SchedulerBinding.instance.addPostFrameCallback(
      (_) => _measureTick(1, null, 0, _measureToken),
    );
  }

  /// 量一帧。`frame` 从 1 起；`prev` 是上一帧各锚点的矩形（含 null）；
  /// `stable` 是连续与上一帧一致的次数；`token` 用来识别步骤是否又变了。
  void _measureTick(int frame, List<Rect?>? prev, int stable, int token) {
    if (!mounted) {
      _measureScheduled = false;
      return;
    }
    if (token != _measureToken) {
      // 测量途中步骤又变了：按最新步骤重新计数。
      token = _measureToken;
      prev = null;
      stable = 0;
    }
    final session = ref.read(guideControllerProvider);
    if (session == null) {
      _measureScheduled = false;
      return;
    }
    final step = kGuideSteps[session.stepIndex.clamp(0, kGuideSteps.length - 1)];
    final measured = <String, Rect>{};
    final ordered = <Rect?>[];
    for (final id in step.anchors) {
      final rect = GuideAnchors.rectOf(id);
      ordered.add(rect);
      if (rect != null) measured[id] = rect;
    }
    // 只保留当前步骤的锚点；矩形变了才 setState。
    if (!_sameRectMaps(_anchorRects, measured)) {
      setState(() => _anchorRects = measured);
    }

    final unchanged =
        prev != null && _sameNullableRects(prev, ordered);
    final nextStable = unchanged ? stable + 1 : 0;
    final allMissing = measured.isEmpty;

    // 连续 3 帧一致（stable >= 2）即停；最多 30 帧；
    // 锚点全缺失（未挂载/当前页没有）时最多量 6 帧就放弃，只画整屏遮罩。
    const maxFrames = 30;
    const maxMissingFrames = 6;
    const stableNeeded = 2;
    final done = frame >= maxFrames ||
        (unchanged && nextStable >= stableNeeded) ||
        (allMissing && frame >= maxMissingFrames);
    if (done) {
      _measureScheduled = false;
      return;
    }
    SchedulerBinding.instance.scheduleFrame();
    SchedulerBinding.instance.addPostFrameCallback(
      (_) => _measureTick(frame + 1, ordered, nextStable, token),
    );
  }

  // ---------------------------------------------------------------------------
  // build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    _maybeAutoStart(profile);

    // 状态机变化（开始/上一步/下一步/跳过/完成/重放）→ 路由与测量同步。
    ref.listen<GuideSession?>(guideControllerProvider, (prev, next) {
      if (prev == next) return;
      _scheduleSync();
    });

    final session = ref.watch(guideControllerProvider);
    final key =
        session == null ? null : '${session.stepIndex}:${session.replay}';
    if (key != _syncKey && !_syncScheduled) {
      // 宿主重建时若引导已在进行（例如宿主晚于会话挂载）：补一次同步。
      _scheduleSync();
    }

    final step = session == null
        ? null
        : kGuideSteps[session.stepIndex.clamp(0, kGuideSteps.length - 1)];
    final holes = <Rect>[
      if (step != null)
        for (final id in step.anchors)
          if (_anchorRects[id] != null) _anchorRects[id]!,
    ];

    return Stack(
      fit: StackFit.expand,
      children: [
        // 整个 Navigator 在引导层之下；引导期间遮罩阻断下层点击。
        // 锚点尺寸变化（内容异步加载/展开）时重跑一次有界测量，避免高亮洞停在旧尺寸。
        NotificationListener<SizeChangedLayoutNotification>(
          onNotification: (_) {
            if (ref.read(guideControllerProvider) != null) {
              _requestMeasure();
            }
            return false;
          },
          child: widget.child,
        ),
        if (session != null)
          QuickStartGuideOverlay(
            stepIndex: session.stepIndex,
            holes: holes,
            onSkip: () {
              unawaited(ref.read(guideControllerProvider.notifier).skip());
            },
            onPrev: () => ref.read(guideControllerProvider.notifier).prev(),
            onNext: () => ref.read(guideControllerProvider.notifier).next(),
          ),
      ],
    );
  }
}

bool _sameNullableRects(List<Rect?> a, List<Rect?> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _sameRectMaps(Map<String, Rect> a, Map<String, Rect> b) {
  if (a.length != b.length) return false;
  for (final entry in a.entries) {
    if (b[entry.key] != entry.value) return false;
  }
  return true;
}
