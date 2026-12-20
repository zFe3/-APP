import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/focus/focus_alert.dart';
import '../../data/focus/focus_channels.dart';
import '../../domain/focus_timer.dart';

/// 通知/震动平台能力。单测与 Widget 测试用 fake 覆盖；真机走本地通知插件。
final focusAlertPlatformProvider = Provider<FocusAlertPlatform>(
  (ref) => PluginFocusAlertPlatform(),
);

/// 通知诊断（权限、渠道是否可用/被静音、精确闹钟是否放行）。
///
/// 每次读取先 [FocusAlertPlatform.ensureReady]（幂等：初始化插件 + 建专注渠道），
/// 再取诊断。页面在回前台、申请权限、打开设置后由控制器 invalidate 重算。
final focusAlertDiagnosticsProvider = FutureProvider<FocusAlertDiagnostics>((
  ref,
) async {
  final alert = ref.watch(focusAlertPlatformProvider);
  await alert.ensureReady();
  return alert.diagnostics();
});

/// 专注钟状态（单一真相，UI 只读）。跨页面/跨 Widget 共享同一份运行态。
final focusControllerProvider =
    NotifierProvider<FocusController, FocusTimerState>(FocusController.new);

/// 专注钟控制器：把纯状态机 [focus_timer.dart] 与数据库、本地通知、ticker 接起来。
///
/// 职责边界：
/// - **计时真相**是 [FocusTimerState.endAt]；每 250ms tick 只用注入时钟重算，
///   不累加秒数，所以切后台/锁屏回来仍准；
/// - ticker 只在 `running` 时存在；只有「显示秒数 / 阶段 / 状态 / notice」变化时
///   才发新 state（避免每 250ms 触发一次无意义重建）；
/// - 专注到点写 `completed=true`（`ended_at` 用实际到点时间）并刷新今日统计；
///   休息段不入表；重置/离开把未完成专注记为 `completed=false + ended_at`；
/// - 到点通知：预约 4201（专注结束）/ 4202（休息结束）。前台到点且预约尚未触发时
///   取消预约并立即弹出（避免重复），同时震动 + 页内提示；后台到点（原生已触发）
///   回前台时不重复弹，只补写记录与页内提示；后台很久才回来则只清掉残留预约。
class FocusController extends Notifier<FocusTimerState> {
  static const Duration _tickInterval = Duration(milliseconds: 250);

  /// 「刚跨过」的判定窗口：回前台/下一拍距到点不到 5 秒仍算刚跨过（补弹前台提示）。
  static const Duration _justCrossedWindow = Duration(seconds: 5);

  Timer? _ticker;

  /// 控制器已随 Provider 销毁：之后不得再写 state / 用 ref。
  bool _disposed = false;

  /// 正在 `start()` 落库/预约：防止连点两次开始开出两条记录。
  bool _starting = false;

  /// 正在 `_reconcile`：ticker 与 `onAppResumed` 共用，防重入。
  bool _reconciling = false;

  /// 用户是否已经「开始过」或亲手改过时长（只有这两处置位）。
  /// 异步读偏好回来时若用户已操作，就不再用旧偏好覆盖当前状态；
  /// 仅「还没开始就退出页面（leave）」不置位：偏好迟到完成时仍应套用到 ready，
  /// 这样重进页面能看到上次保存的时长。
  bool _userActed = false;

  DateTime _clock() => ref.read(focusClockProvider)();

  FocusAlertPlatform _alert() => ref.read(focusAlertPlatformProvider);

  @override
  FocusTimerState build() {
    _disposed = false;
    _starting = false;
    _reconciling = false;
    _userActed = false;
    _ticker?.cancel();
    _ticker = null;
    ref.onDispose(_handleDispose);
    final now = _clock();
    // 异步套用持久化的时长偏好（默认 25/5）；不阻塞首帧。
    unawaited(_loadPrefs());
    return FocusTimerState(at: now);
  }

  void _handleDispose() {
    _disposed = true;
    _stopTicker();
  }

  // ---------------------------------------------------------------------------
  // ticker
  // ---------------------------------------------------------------------------

  void _startTicker() {
    _stopTicker();
    if (_disposed) return;
    _ticker = Timer.periodic(_tickInterval, (_) {
      unawaited(_tick());
    });
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  /// 每 250ms 的节拍：只在 running 时有效，用注入时钟重算并收口到点。
  Future<void> _tick() async {
    if (_disposed) return;
    if (state.status != FocusStatus.running) {
      _stopTicker();
      return;
    }
    await _reconcile(_clock(), resumed: false);
  }

  // ---------------------------------------------------------------------------
  // 公开操作
  // ---------------------------------------------------------------------------

  /// 开始一段专注：`ready` / `done` → 落库 `startSession` → running → 启 ticker
  /// → 预约 4201/4202 → 尝试申请通知权限（不阻塞开始）。
  Future<void> start() async {
    if (_disposed || _starting) return;
    final before = state;
    if (before.status != FocusStatus.ready && before.status != FocusStatus.done) {
      return;
    }
    _userActed = true;
    _starting = true;
    final now = _clock();
    final repo = ref.read(focusRepositoryProvider);
    final alert = _alert();
    try {
      final int sessionId;
      try {
        sessionId = await repo.startSession(
          startedAt: now,
          plannedMinutes: before.focusMinutes,
        );
      } catch (_) {
        // 落库失败就不开始：避免出现「计时结束却无记录/无法记未完成」的悬空态。
        return;
      }

      // 落库期间页面被离开/重置（或控制器销毁）：把刚插入的行收口为未完成。
      if (_disposed || !identical(state, before)) {
        try {
          await repo.abandonSession(sessionId, endedAt: now);
        } catch (_) {
          // 收口失败不崩：遗留 open 行下次 startSession 会按新开始时间收口。
        }
        return;
      }

      final started = startFocus(before, now).copyWith(sessionId: sessionId);
      state = started;
      final focusEnd = started.endAt!;
      final restEnd = focusEnd.add(started.restDuration);
      _startTicker();

      // 预约两个到点通知；各自 try/catch，失败不影响计时。
      await _scheduleAlarm(
        alert,
        kFocusEndNotificationId,
        focusEnd,
        focusEndTitle(),
        focusEndBody(started.restMinutes),
      );
      await _scheduleAlarm(
        alert,
        kRestEndNotificationId,
        restEnd,
        kRestEndTitle,
        kRestEndBody,
      );

      // 预约期间被暂停/重置/离开：撤掉刚排的预约，避免残留到点通知。
      if (_disposed || state.status != FocusStatus.running) {
        await _cancelAll(alert);
        return;
      }

      await _ensureNotificationPermission();
    } finally {
      _starting = false;
    }
  }

  /// 暂停：取消 4201/4202 预约、停 ticker、冻结剩余时间。
  Future<void> pause() async {
    if (_disposed) return;
    // 只有 running 才可能走到这里，而 running 必然由 start() 进入（用户已操作）。
    if (state.status != FocusStatus.running) return;
    final alert = _alert();
    _stopTicker();
    await _cancelAll(alert);
    if (_disposed) return;
    final current = state;
    if (current.status != FocusStatus.running) return;
    state = pauseFocusTimer(current, _clock());
  }

  /// 继续：按暂停时冻结的剩余重新设置 endAt，启 ticker，并按当前阶段重排预约
  /// （专注阶段：4201 新 endAt + 4202 = 新 endAt + 休息；休息阶段：只排 4202）。
  Future<void> resume() async {
    if (_disposed) return;
    final before = state;
    if (before.status != FocusStatus.paused) return;
    final now = _clock();
    final resumed = resumeFocusTimer(before, now);
    final endAt = resumed.endAt;
    if (resumed.status != FocusStatus.running || endAt == null) return;
    final alert = _alert();
    final scheduledPhase = resumed.phase;
    state = resumed;
    _startTicker();

    if (scheduledPhase == FocusPhase.focus) {
      await _scheduleAlarm(
        alert,
        kFocusEndNotificationId,
        endAt,
        focusEndTitle(),
        focusEndBody(resumed.restMinutes),
      );
      await _scheduleAlarm(
        alert,
        kRestEndNotificationId,
        endAt.add(resumed.restDuration),
        kRestEndTitle,
        kRestEndBody,
      );
    } else {
      await _scheduleAlarm(
        alert,
        kRestEndNotificationId,
        endAt,
        kRestEndTitle,
        kRestEndBody,
      );
    }

    // 剩余极短时，预约期间计时可能已经推进/被暂停或离开：清掉过期预约。
    if (_disposed || state.status != FocusStatus.running) {
      await _cancelAll(alert);
      return;
    }
    final after = state;
    if (after.phase != scheduledPhase || after.endAt != endAt) {
      if (scheduledPhase == FocusPhase.focus &&
          after.phase == FocusPhase.rest) {
        // 已自动进入休息：4202 仍对准休息终点，只需撤掉过期的 4201。
        await _safeCancel(alert, kFocusEndNotificationId);
      } else {
        await _cancelAll(alert);
      }
    }
  }

  /// 重置：取消预约、停 ticker；未完成的专注记为未完成；回到 `ready`（保留时长）。
  /// 不刷新今日统计（未完成不计数）。
  Future<void> reset() async {
    if (_disposed) return;
    final before = state;
    final alert = _alert();
    final repo = ref.read(focusRepositoryProvider);
    final now = _clock();
    _stopTicker();
    await _cancelAll(alert);
    final sessionId = before.sessionId;
    if (sessionId != null) {
      try {
        await repo.abandonSession(sessionId, endedAt: now);
      } catch (_) {
        // 落库失败不崩：今日统计只认 completed=true，不会被未完成记录污染。
      }
    }
    if (_disposed) return;
    state = resetFocusTimer(state, now);
  }

  /// 跳过休息：仅休息阶段（running / paused）有效。取消 4202、停 ticker、进入 `done`
  /// 并给出页内提示；不自动开始下一轮专注。
  Future<void> skipRest() async {
    if (_disposed) return;
    final before = state;
    if (before.phase != FocusPhase.rest || !before.isActive) return;
    final alert = _alert();
    _stopTicker();
    await _safeCancel(alert, kRestEndNotificationId);
    if (_disposed) return;
    final current = state;
    if (current.phase != FocusPhase.rest || !current.isActive) return;
    state = skipRestFocusTimer(
      current,
      _clock(),
    ).copyWith(notice: _skipRestNotice);
  }

  /// 离开专注页：停 ticker；未完成专注记为未完成；取消 4201/4202 预约；
  /// 回到 `ready`（保留时长），清除 notice。
  ///
  /// 幂等：可被页面 dispose 与测试/调用方重复调用；第二次时已无 sessionId 可收口，
  /// 重复取消预约也无副作用。
  Future<void> leave() async {
    if (_disposed) return;
    // 注意：这里不置 _userActed。若用户还没开始就退出页面，偏好读取稍后完成时
    // 仍应套用到 ready 上（重进页面才能看到上次保存的时长）；一旦开始过，
    // start() 已置位，偏好的迟到结果不会覆盖。
    final before = state;
    final alert = _alert();
    final repo = ref.read(focusRepositoryProvider);
    final now = _clock();
    _stopTicker();
    await _cancelAll(alert);
    final sessionId = before.sessionId;
    if (sessionId != null) {
      try {
        await repo.abandonSession(sessionId, endedAt: now);
      } catch (_) {
        // 落库失败不崩；open 行会在下次 startSession 时被收口。
      }
    }
    if (_disposed) return;
    state = resetFocusTimer(state, now);
  }

  /// 修改并持久化专注/休息时长（仅 `ready` / `done` 生效）。
  ///
  /// 越界抛 [ArgumentError]（先校验再判断能否编辑）；活动状态不写库、不改状态。
  Future<void> applyDurations({
    required int focusMinutes,
    required int restMinutes,
  }) async {
    if (_disposed) return;
    if (focusMinutes < kMinFocusMinutes || focusMinutes > kMaxFocusMinutes) {
      throw ArgumentError.value(
        focusMinutes,
        'focusMinutes',
        '专注时长只能是 $kMinFocusMinutes–$kMaxFocusMinutes 分钟',
      );
    }
    if (restMinutes < kMinRestMinutes || restMinutes > kMaxRestMinutes) {
      throw ArgumentError.value(
        restMinutes,
        'restMinutes',
        '休息时长只能是 $kMinRestMinutes–$kMaxRestMinutes 分钟',
      );
    }
    if (!state.canEditDurations) return;
    // 用户亲手改了时长：之后迟到的偏好读取不得再覆盖（以本次写入为准）。
    _userActed = true;
    final repo = ref.read(focusRepositoryProvider);
    try {
      await repo.writePrefs(
        focusMinutes: focusMinutes,
        restMinutes: restMinutes,
      );
    } catch (_) {
      // 写偏好失败不崩：本次仍套用到内存状态，只是重启后可能回到旧值。
    }
    if (_disposed || !state.canEditDurations) return;
    state = setFocusDurations(
      state,
      focusMinutes: focusMinutes,
      restMinutes: restMinutes,
      now: _clock(),
    );
  }

  /// 回前台：按真实时间重算（补写完成记录、补到点提示/清残留预约），并刷新通知诊断。
  Future<void> onAppResumed() async {
    if (_disposed) return;
    try {
      await _reconcile(_clock(), resumed: true);
    } finally {
      if (!_disposed) {
        try {
          ref.invalidate(focusAlertDiagnosticsProvider);
        } catch (_) {
          // 诊断刷新失败不崩：页面下次读取会重试。
        }
      }
    }
  }

  /// 申请系统通知权限（供页面「去开启」按钮调用），完成后刷新诊断。
  Future<void> requestNotificationsPermission() async {
    if (_disposed) return;
    final alert = _alert();
    try {
      await alert.requestNotificationsPermission();
    } catch (_) {
      // 申请失败不崩：仍可专注，靠页内提示与震动兜底。
    }
    if (_disposed) return;
    try {
      ref.invalidate(focusAlertDiagnosticsProvider);
    } catch (_) {
      // 忽略：诊断刷新失败不影响计时。
    }
  }

  /// 打开系统本应用通知设置页（供页面「系统设置 / 去设置」按钮调用），完成后刷新诊断。
  Future<void> openNotificationSettings() async {
    if (_disposed) return;
    final alert = _alert();
    try {
      await alert.openNotificationSettings();
    } catch (_) {
      // 打不开设置不崩。
    }
    if (_disposed) return;
    try {
      ref.invalidate(focusAlertDiagnosticsProvider);
    } catch (_) {
      // 忽略。
    }
  }

  // ---------------------------------------------------------------------------
  // 内部：偏好 / 到点收口 / 通知
  // ---------------------------------------------------------------------------

  static const String _skipRestNotice = '已跳过休息，准备专注';
  static const String _restEndNotice = '休息结束，准备专注';

  String _focusEndNotice(int restMinutes) => '专注完成，休息 $restMinutes 分钟';

  /// 读取持久化的时长偏好；只有用户尚未操作且仍是初始 ready 时才套用。
  Future<void> _loadPrefs() async {
    try {
      final repo = ref.read(focusRepositoryProvider);
      final prefs = await repo.readPrefs();
      if (_disposed || _userActed) return;
      final current = state;
      if (current.status != FocusStatus.ready ||
          current.phase != FocusPhase.focus) {
        return;
      }
      // 偏好与当前一致（例如从没存过、就是默认 25/5）：不重复发 state。
      if (prefs.focusMinutes == current.focusMinutes &&
          prefs.restMinutes == current.restMinutes) {
        return;
      }
      state = current.copyWith(
        focusMinutes: prefs.focusMinutes,
        restMinutes: prefs.restMinutes,
        at: _clock(),
      );
    } catch (_) {
      // 读偏好失败保留默认 25/5，照常可用。
    }
  }

  /// 到点收口的唯一入口：ticker 与 `onAppResumed` 共用。
  ///
  /// 流程：用 [advanceFocusTimer] 按 `now` 重算 → 专注结束写 completed 记录并刷新
  /// 今日统计 → 按「是否刚跨过（<5s）」决定前台立即弹/后台只清残留 → 带 notice
  /// 写回 state（只有显示变化才写）→ 新状态非 running 时停 ticker。
  ///
  /// [resumed] 表示来源是回前台（而不是 250ms 节拍）：仅用于「非 running 时不要
  /// 动 ticker」这类来源判断；到点判定本身只看时间差，前台/后台同一套口径。
  Future<void> _reconcile(DateTime now, {required bool resumed}) async {
    if (_disposed || _reconciling) return;
    final before = state;
    if (before.status != FocusStatus.running) {
      if (!resumed) _stopTicker();
      return;
    }
    _reconciling = true;
    try {
      final result = advanceFocusTimer(before, now);
      final focusEndedAt = result.focusEndedAt;
      final restEndedAt = result.restEndedAt;
      final sessionId = before.sessionId;
      final restMinutes = before.restMinutes;
      var next = result.state;

      // 1) 专注到点：写完成记录（ended_at = 实际到点时间），刷新今日统计。
      if (focusEndedAt != null) {
        if (sessionId != null) {
          try {
            await ref
                .read(focusRepositoryProvider)
                .completeSession(sessionId, endedAt: focusEndedAt);
          } catch (_) {
            // 落库失败不崩：计时仍继续进入休息/完成。
          }
          if (_disposed) return;
          try {
            ref.invalidate(focusTodaySummaryProvider);
          } catch (_) {
            // 今日统计刷新失败不影响计时；下次读取会重新查库。
          }
        }
        // 不论记录是否写成，都不能再把这条专注当「未完成」去 abandon。
        next = next.copyWith(clearSessionId: true);
      }

      if (!identical(state, before)) {
        // 落库期间已被 leave/reset/pause 等操作抢占：不再覆盖用户/页面动作。
        // 注意此时可能已经写了完成记录（到点与操作几乎同时），不回滚。
        return;
      }

      // 2) 到点提示（仅当本次推进真的跨过终点）。
      if (focusEndedAt != null || restEndedAt != null) {
        final alert = _alert();
        final lastEnd = restEndedAt ?? focusEndedAt!;
        final justCrossed = now.difference(lastEnd) < _justCrossedWindow;
        if (justCrossed) {
          // 同时跨过专注与休息：只为 4202 提示一次；4201 若还挂着预约就顺手取消，
          // 免得稍后才弹出过期的「专注完成」。
          if (restEndedAt != null &&
              focusEndedAt != null &&
              await _safeIsPending(alert, kFocusEndNotificationId)) {
            await _safeCancel(alert, kFocusEndNotificationId);
          }
          final id = restEndedAt != null
              ? kRestEndNotificationId
              : kFocusEndNotificationId;
          final title = restEndedAt != null ? kRestEndTitle : focusEndTitle();
          final body = restEndedAt != null
              ? kRestEndBody
              : focusEndBody(restMinutes);
          // 预约还在 → 说明原生闹钟尚未触发：取消预约并立即弹，避免双重通知。
          // 预约已不在 → 原生已弹过（后台/锁屏到点）：不重复弹。
          if (await _safeIsPending(alert, id)) {
            await _safeCancel(alert, id);
            await _safeShowNow(alert, id, title, body);
          }
          await _safeVibrate(alert);
        } else {
          // 后台很久才回前台：原生已经弹过或已错过；只清理尚未触发的预约，
          // 不再 showNow、不再震动，避免重复打扰。
          if (focusEndedAt != null &&
              await _safeIsPending(alert, kFocusEndNotificationId)) {
            await _safeCancel(alert, kFocusEndNotificationId);
          }
          if (restEndedAt != null &&
              await _safeIsPending(alert, kRestEndNotificationId)) {
            await _safeCancel(alert, kRestEndNotificationId);
          }
        }

        // 页内提示以「最后跨过的阶段」为准；同时跨过时用休息结束文案。
        final notice = restEndedAt != null
            ? _restEndNotice
            : _focusEndNotice(restMinutes);
        next = next.copyWith(notice: notice);

        if (_disposed || !identical(state, before)) return;
      }

      // 3) 写回 state：显示没变就不发新 state（避免每 250ms 重建一次）。
      // 跨阶段/跨状态/notice 变化时下面严格为 true，不会被吞掉。
      if (!_displayChanged(before, next)) return;
      state = next;
      if (next.status != FocusStatus.running) _stopTicker();
    } finally {
      _reconciling = false;
    }
  }

  /// 前后两份状态在界面上的可见差异：阶段、状态、notice、mm:ss 显示秒数。
  bool _displayChanged(FocusTimerState a, FocusTimerState b) {
    if (a.phase != b.phase || a.status != b.status || a.notice != b.notice) {
      return true;
    }
    return formatFocusClock(a.remaining) != formatFocusClock(b.remaining);
  }

  /// 申请通知权限：若当前系统通知未开启，静默申请一次并刷新诊断；不阻塞开始、
  /// 失败吞掉。诊断本身失败（如平台通道异常）也吞掉，由页面横幅兜底。
  Future<void> _ensureNotificationPermission() async {
    try {
      final diag = await ref.read(focusAlertDiagnosticsProvider.future);
      if (_disposed) return;
      if (!diag.notificationsEnabled) {
        await requestNotificationsPermission();
      }
    } catch (_) {
      // 诊断/申请失败不阻塞开始。
    }
  }

  Future<void> _scheduleAlarm(
    FocusAlertPlatform alert,
    int id,
    DateTime at,
    String title,
    String body,
  ) async {
    try {
      await alert.scheduleAlarm(id: id, at: at, title: title, body: body);
    } catch (_) {
      // 预约失败不崩：后台到点仍有系统通知兜底失败时的页内提示/震动，前台仍准。
    }
  }

  Future<void> _cancelAll(FocusAlertPlatform alert) async {
    await _safeCancel(alert, kFocusEndNotificationId);
    await _safeCancel(alert, kRestEndNotificationId);
  }

  Future<void> _safeCancel(FocusAlertPlatform alert, int id) async {
    try {
      await alert.cancelPending(id: id);
    } catch (_) {
      // 取消失败不崩。
    }
  }

  Future<bool> _safeIsPending(FocusAlertPlatform alert, int id) async {
    try {
      return await alert.isPending(id: id);
    } catch (_) {
      // 查不到就当作「没有待发预约」：不主动 showNow，避免重复通知。
      return false;
    }
  }

  Future<void> _safeShowNow(
    FocusAlertPlatform alert,
    int id,
    String title,
    String body,
  ) async {
    try {
      await alert.showNow(id: id, title: title, body: body);
    } catch (_) {
      // 弹通知失败不崩：仍有震动与页内提示。
    }
  }

  Future<void> _safeVibrate(FocusAlertPlatform alert) async {
    try {
      await alert.cueVibration();
    } catch (_) {
      // 震动失败不崩。
    }
  }
}
