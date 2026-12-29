import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/design_tokens.dart';
import '../../app/icons/unipage_icons.dart';
import '../../app/providers.dart';
import '../../app/widgets/app_widgets.dart';
import '../../data/focus/focus_alert.dart';
import '../../domain/focus_summary.dart';
import '../../domain/focus_timer.dart';
import '../help/help_content.dart';
import 'focus_controller.dart';

/// 打开专注页（待办页专注小条入口）。退出即结束当前专注，不弹确认框。
Future<void> openFocusPage(BuildContext context) {
  return Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const FocusPage()));
}

/// 专注钟页：专注（默认 25 分钟）→ 到点自动进入休息（默认 5 分钟）→ 停在「完成」。
///
/// 计时真相是控制器里的结束时间戳 `endAt`，本页只负责渲染 `state.remaining`；
/// 不显示底部导航，AppBar 自动带返回箭头。
///
/// R28 2B：只换 Mochi 皮肤（26dp 分组卡 / 28dp 彩色图标块 / 胶囊与主次按钮 /
/// 软色告警条 / `UnipageIcons`）；计时、通知、告警、自定义时长的行为、状态机与
/// 文案口径全部不动（Key 全保留）。
class FocusPage extends ConsumerStatefulWidget {
  const FocusPage({super.key});

  @override
  ConsumerState<FocusPage> createState() => _FocusPageState();
}

class _FocusPageState extends ConsumerState<FocusPage>
    with WidgetsBindingObserver {
  late final FocusController _controller;

  @override
  void initState() {
    super.initState();
    // 捕获 controller：dispose 时不能再碰 ref。
    _controller = ref.read(focusControllerProvider.notifier);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // 退出页面 = 结束当前专注（未完成记 completed=false）；leave() 幂等。
    unawaited(_controller.leave());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 切后台回来：按结束时间戳重算剩余（不靠每秒累加），并刷新通知诊断
    // （用户可能刚在系统设置中改过通知权限/渠道静音）。
    if (state == AppLifecycleState.resumed) {
      unawaited(_controller.onAppResumed());
    }
  }

  /// 调控制器动作；失败只弹 SnackBar，不让页面崩。
  /// 连点由控制器自己的重入保护兜底（start 的 `_starting`、_reconcile 的 guard），
  /// 页面不额外挡住后续点击——否则 start() 等通知权限期间点「暂停」会被吞掉。
  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (!mounted) return;
      AppSnackBar.show(context, '操作失败：$e', tone: AppSnackTone.danger);
    }
  }

  /// 通知权限未开时的「去开启」：先申请；若申请完还是没开（系统不再弹窗 /
  /// 用户拒绝），再带用户去系统通知设置，避免卡在告警上。
  Future<void> _enableNotifications() async {
    try {
      await _controller.requestNotificationsPermission();
      if (!mounted) return;
      final diag = await ref.read(focusAlertDiagnosticsProvider.future);
      if (!mounted) return;
      if (!diag.notificationsEnabled) {
        await _controller.openNotificationSettings();
      }
    } catch (_) {
      // 平台能力异常不崩：告警仍留在页面上，页内提示与震动照常。
    }
  }

  Future<void> _openNotificationSettings() async {
    try {
      await _controller.openNotificationSettings();
    } catch (_) {
      // 打不开系统设置不崩：告警仍留在页面上。
    }
  }

  Future<void> _openCustomDialog(FocusTimerState state) async {
    final result = await showDialog<({int focusMinutes, int restMinutes})>(
      context: context,
      builder: (_) => _CustomDurationDialog(
        focusMinutes: state.focusMinutes,
        restMinutes: state.restMinutes,
      ),
    );
    if (result == null || !mounted) return;
    await _run(
      () => _controller.applyDurations(
        focusMinutes: result.focusMinutes,
        restMinutes: result.restMinutes,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    final state = ref.watch(focusControllerProvider);
    final summaryAsync = ref.watch(focusTodaySummaryProvider);
    final alertAsync = ref.watch(focusAlertDiagnosticsProvider);

    return Scaffold(
      key: const Key('focus-page'),
      appBar: AppPageAppBar(
        title: const Text('专注'),
        helpPage: HelpPage.focus,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.xxl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const MochiLargeTitle(
                title: '专注钟',
                subtitle: '一段不被打扰的时间 · 到点提醒你休息',
                padding: EdgeInsets.fromLTRB(4, 0, 0, 12),
              ),
              _TimerCard(state: state),
              const SizedBox(height: AppSpacing.md),
              _buildActions(state),
              const SizedBox(height: AppSpacing.md),
              _AlertSection(
                diagnostics: alertAsync,
                onEnableNotifications: () => unawaited(_enableNotifications()),
                onOpenSettings: () => unawaited(_openNotificationSettings()),
              ),
              _buildTodayStats(summaryAsync, theme),
              const SizedBox(height: AppSpacing.md),
              _buildDurationCard(state, theme),
              const SizedBox(height: AppSpacing.lg),
              Text(
                '到点提醒需要系统通知权限 +「专注计时」通知渠道（高优先级、带声音与震动）；'
                '退出本页会结束当前专注并记为未完成。',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: mochi.ink2,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 按状态出现的操作按钮：ready/done 只有开始；running/paused 可重置，
  /// 休息阶段还可跳过休息。Mochi 主/次按钮；Key 保留在按钮外层。
  Widget _buildActions(FocusTimerState state) {
    final actions = <Widget>[];
    switch (state.status) {
      case FocusStatus.ready:
      case FocusStatus.done:
        actions.add(
          MochiPrimaryButton(
            key: const Key('focus-start-button'),
            icon: UnipageIcons.play,
            label: '开始专注',
            onPressed: () => unawaited(_run(_controller.start)),
          ),
        );
      case FocusStatus.running:
        actions.add(
          MochiPrimaryButton(
            key: const Key('focus-pause-button'),
            icon: UnipageIcons.pause,
            label: '暂停',
            onPressed: () => unawaited(_run(_controller.pause)),
          ),
        );
        actions.add(
          MochiSecondaryButton(
            key: const Key('focus-reset-button'),
            icon: UnipageIcons.reset,
            label: '重置',
            onPressed: () => unawaited(_run(_controller.reset)),
          ),
        );
        if (state.phase == FocusPhase.rest) {
          actions.add(
            MochiSecondaryButton(
              key: const Key('focus-skip-rest-button'),
              icon: UnipageIcons.skip,
              label: '跳过休息',
              onPressed: () => unawaited(_run(_controller.skipRest)),
            ),
          );
        }
      case FocusStatus.paused:
        actions.add(
          MochiPrimaryButton(
            key: const Key('focus-resume-button'),
            icon: UnipageIcons.play,
            label: '继续',
            onPressed: () => unawaited(_run(_controller.resume)),
          ),
        );
        actions.add(
          MochiSecondaryButton(
            key: const Key('focus-reset-button'),
            icon: UnipageIcons.reset,
            label: '重置',
            onPressed: () => unawaited(_run(_controller.reset)),
          ),
        );
        if (state.phase == FocusPhase.rest) {
          actions.add(
            MochiSecondaryButton(
              key: const Key('focus-skip-rest-button'),
              icon: UnipageIcons.skip,
              label: '跳过休息',
              onPressed: () => unawaited(_run(_controller.skipRest)),
            ),
          );
        }
    }
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.sm,
      children: actions,
    );
  }

  /// 今日统计（`focus-today-stats` Key 挂在文案 Text 上，旧测试按 Text 读）。
  Widget _buildTodayStats(
    AsyncValue<FocusTodaySummary> summaryAsync,
    ThemeData theme,
  ) {
    final sem = AppSemanticColors.of(context);
    final label = summaryAsync.when(
      data: (summary) => summary.pageLabel,
      loading: () => '今天：加载中…',
      error: (_, _) => '今日统计暂不可用',
    );
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: sem.infoContainer,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        children: [
          Icon(UnipageIcons.flame, size: 16, color: sem.info),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              label,
              key: const Key('focus-today-stats'),
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: sem.onInfoContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 时长设置卡：Mochi 26dp 卡 + 28dp 图标块；预设仍为 ChoiceChip（Key 不变），
  /// 自定义仍是 OutlinedButton（Key `focus-custom-button`，测试按类型断言）。
  Widget _buildDurationCard(FocusTimerState state, ThemeData theme) {
    final canEdit = state.canEditDurations;
    final mochi = AppThemeTokens.of(context).mochi;
    return MochiGroupCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const MochiIconBlock(
                icon: UnipageIcons.sliders,
                tone: MochiIconTone.blue,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '时长设置',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: mochi.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '专注 ${state.focusMinutes} 分钟 · 休息 ${state.restMinutes} 分钟',
            key: const Key('focus-duration-summary'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: mochi.ink,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final preset in kFocusPresets)
                ChoiceChip(
                  key: Key('focus-preset-$preset'),
                  label: Text('$preset 分钟'),
                  selected: state.focusMinutes == preset,
                  onSelected: canEdit
                      ? (_) => unawaited(
                          _run(
                            () => _controller.applyDurations(
                              focusMinutes: preset,
                              restMinutes: state.restMinutes,
                            ),
                          ),
                        )
                      : null,
                ),
              OutlinedButton(
                key: const Key('focus-custom-button'),
                onPressed: canEdit ? () => _openCustomDialog(state) : null,
                child: const Text('自定义时长'),
              ),
            ],
          ),
          if (!canEdit)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text(
                '专注/休息进行中不可改时长，重置或完成后再调。',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: mochi.ink2,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 大号倒计时卡片：状态文案 + mm:ss + 当前阶段说明 + 进度条 + 页内提示条。
/// Mochi：26dp 卡、28dp 状态图标块、72/700 等宽数字、主色/track 进度、软色提示。
class _TimerCard extends StatelessWidget {
  const _TimerCard({required this.state});

  final FocusTimerState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppThemeTokens.of(context);
    final mochi = tokens.mochi;
    final sem = tokens.semantic;
    final isRest = state.phase == FocusPhase.rest;
    final totalMs = state.totalPhaseMs;
    final elapsedRatio = totalMs <= 0
        ? 0.0
        : 1 - state.remaining.inMilliseconds / totalMs;
    final progress = elapsedRatio.clamp(0.0, 1.0).toDouble();
    final phaseMinutes = isRest ? state.restMinutes : state.focusMinutes;
    final accent = isRest
        ? sem.purpleInk
        : (theme.brightness == Brightness.dark
              ? mochi.primaryText
              : mochi.primary2);
    final barColor = isRest ? mochi.purple : mochi.primary;
    final statusIcon = switch (state.status) {
      FocusStatus.ready => UnipageIcons.timer,
      FocusStatus.running =>
        isRest ? UnipageIcons.coffee : UnipageIcons.target,
      FocusStatus.paused => UnipageIcons.pause,
      FocusStatus.done => UnipageIcons.checkCircle,
    };
    final statusTone = state.status == FocusStatus.done
        ? MochiIconTone.green
        : (isRest ? MochiIconTone.purple : MochiIconTone.blue);
    final timerColor = switch (state.status) {
      FocusStatus.paused => mochi.ink2,
      FocusStatus.done => accent,
      _ => mochi.ink,
    };

    return MochiGroupCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              MochiIconBlock(icon: statusIcon, tone: statusTone),
              const SizedBox(width: 10),
              Text(
                state.statusLabel,
                key: const Key('focus-status'),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          // 字号 72（≥64）；120:00 这种长文本用 FittedBox 兜底缩放，避免小屏溢出。
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              formatFocusClock(state.remaining),
              key: const Key('focus-timer'),
              style: theme.textTheme.displayLarge?.copyWith(
                fontSize: 72,
                height: 1.15,
                fontWeight: FontWeight.w700,
                color: timerColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${state.phaseLabel} · $phaseMinutes 分钟',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 11,
              color: mochi.ink2,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: tokens.radii.pillAll,
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: mochi.track,
              color: barColor,
            ),
          ),
          if (state.notice != null) ...[
            const SizedBox(height: AppSpacing.md),
            MochiNotice(
              key: const Key('focus-notice'),
              text: state.notice!,
              icon: UnipageIcons.bell,
              tone: MochiNoticeTone.info,
            ),
          ],
        ],
      ),
    );
  }
}

/// 通知诊断告警区：只展示当前确实有问题的项；加载中/加载失败什么都不显示、不崩。
class _AlertSection extends StatelessWidget {
  const _AlertSection({
    required this.diagnostics,
    required this.onEnableNotifications,
    required this.onOpenSettings,
  });

  final AsyncValue<FocusAlertDiagnostics> diagnostics;
  final VoidCallback onEnableNotifications;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return diagnostics.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (d) {
        final banners = <Widget>[];
        if (!d.notificationsEnabled) {
          banners.add(
            _AlertBanner(
              key: const Key('focus-alert-warning'),
              tone: _AlertTone.warning,
              icon: UnipageIcons.bellOff,
              text: '通知权限未开：到点只有页内提示与震动',
              actions: [
                MochiPillButton(
                  key: const Key('focus-enable-notifications'),
                  label: '去开启',
                  tone: MochiPillTone.primary,
                  onPressed: onEnableNotifications,
                ),
              ],
            ),
          );
        }
        if (d.channelAvailable && d.channelMuted) {
          banners.add(
            _AlertBanner(
              key: const Key('focus-channel-warning'),
              tone: _AlertTone.danger,
              icon: UnipageIcons.mute,
              text: '「专注计时」通知渠道被静音/关闭：到点可能没有声音与通知',
              actions: [
                MochiPillButton(
                  key: const Key('focus-open-notification-settings'),
                  label: '去设置',
                  tone: MochiPillTone.plain,
                  onPressed: onOpenSettings,
                ),
              ],
            ),
          );
        }
        if (!d.exactAlarmAllowed) {
          banners.add(const _ExactAlarmHint());
        }
        if (banners.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < banners.length; i++) ...[
                if (i > 0) const SizedBox(height: AppSpacing.sm),
                banners[i],
              ],
            ],
          ),
        );
      },
    );
  }
}

/// 告警语义：权限未开用 warning；通知渠道被静音/关闭更严重，用 danger。
enum _AlertTone { warning, danger }

class _AlertBanner extends StatelessWidget {
  const _AlertBanner({
    super.key,
    required this.icon,
    required this.text,
    required this.actions,
    this.tone = _AlertTone.warning,
  });

  final IconData icon;
  final String text;
  final List<Widget> actions;
  final _AlertTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sem = AppSemanticColors.of(context);
    final (bg, fg, iconColor) = switch (tone) {
      _AlertTone.warning => (
        sem.warningContainer,
        sem.onWarningContainer,
        sem.orangeInk,
      ),
      _AlertTone.danger => (
        sem.dangerContainer,
        sem.onDangerContainer,
        sem.redInk,
      ),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(icon, size: 16, color: iconColor),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  text,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11.5,
                    height: 1.45,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
          if (actions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: AppSpacing.xs,
                children: actions,
              ),
            ),
        ],
      ),
    );
  }
}

class _ExactAlarmHint extends StatelessWidget {
  const _ExactAlarmHint();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sem = AppSemanticColors.of(context);
    return Container(
      key: const Key('focus-exact-warning'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: sem.warningContainer,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        children: [
          Icon(UnipageIcons.warning, size: 16, color: sem.orangeInk),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              '未授予精确闹钟：后台到点可能延迟（前台仍准）',
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11.5,
                height: 1.45,
                color: sem.onWarningContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 自定义时长对话框：预填当前值，校验专注 1–120 / 休息 1–60，错误显示在对话框内。
/// 保存返回 `(focusMinutes, restMinutes)`，由页面调用 `applyDurations` 落库。
class _CustomDurationDialog extends StatefulWidget {
  const _CustomDurationDialog({
    required this.focusMinutes,
    required this.restMinutes,
  });

  final int focusMinutes;
  final int restMinutes;

  @override
  State<_CustomDurationDialog> createState() => _CustomDurationDialogState();
}

class _CustomDurationDialogState extends State<_CustomDurationDialog> {
  late final TextEditingController _focus = TextEditingController(
    text: '${widget.focusMinutes}',
  );
  late final TextEditingController _rest = TextEditingController(
    text: '${widget.restMinutes}',
  );
  String? _focusError;
  String? _restError;

  @override
  void dispose() {
    _focus.dispose();
    _rest.dispose();
    super.dispose();
  }

  void _submit() {
    final focus = int.tryParse(_focus.text.trim());
    final rest = int.tryParse(_rest.text.trim());
    final focusError =
        (focus == null || focus < kMinFocusMinutes || focus > kMaxFocusMinutes)
        ? '专注时长要填 $kMinFocusMinutes–$kMaxFocusMinutes 之间的整数。'
        : null;
    final restError =
        (rest == null || rest < kMinRestMinutes || rest > kMaxRestMinutes)
        ? '休息时长要填 $kMinRestMinutes–$kMaxRestMinutes 之间的整数。'
        : null;
    if (focusError != null || restError != null) {
      setState(() {
        _focusError = focusError;
        _restError = restError;
      });
      return;
    }
    Navigator.of(context).pop((focusMinutes: focus!, restMinutes: rest!));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    return AlertDialog(
      title: const Text('自定义时长'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: mochi.card2,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Text(
                '当前：专注 ${widget.focusMinutes} 分钟 · 休息 ${widget.restMinutes} 分钟',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: mochi.ink2,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const Key('focus-custom-focus-field'),
              controller: _focus,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: '专注时长（分钟）',
                helperText: '$kMinFocusMinutes–$kMaxFocusMinutes 分钟',
                errorText: _focusError,
              ),
              onChanged: (_) => setState(() => _focusError = null),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const Key('focus-custom-rest-field'),
              controller: _rest,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: '休息时长（分钟）',
                helperText: '$kMinRestMinutes–$kMaxRestMinutes 分钟',
                errorText: _restError,
              ),
              onChanged: (_) => setState(() => _restError = null),
              onSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const Key('focus-custom-cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(
          key: const Key('focus-custom-save'),
          onPressed: _submit,
          child: const Text('保存'),
        ),
      ],
    );
  }
}
