/// 专注钟的纯状态机：不依赖 Flutter / 数据库，任何时刻都能用注入的「现在」重算。
///
/// 计时真相是**当前阶段的结束时间戳** [FocusTimerState.endAt]，不是「每秒累加」；
/// [FocusTimerState.at] 只是最近一次从注入时钟取到的「现在」，用于渲染剩余。
/// 所以切后台、锁屏、掉帧回来后，只要用真实 `now` 调 [advanceFocusTimer]，
/// 剩余时间就自然准确（不丢秒）。
///
/// 阶段流转：
/// - `ready` --[startFocus]--> `running`（专注）；
/// - 专注到点 --[advanceFocusTimer]--> `running`（休息，自动进入，可跳过）；
/// - 休息到点 --[advanceFocusTimer]--> `done`（不自动开下一轮）；
/// - `running` --[pauseFocusTimer]--> `paused` --[resumeFocusTimer]--> `running`；
/// - 任意状态 --[resetFocusTimer]--> `ready`（保留时长设置）；
/// - 休息中 --[skipRestFocusTimer]--> `done`。
library;

/// 专注钟所处阶段：专注 / 休息。
enum FocusPhase { focus, rest }

/// 专注钟状态：准备 / 进行中 / 已暂停 / 完成。
enum FocusStatus { ready, running, paused, done }

/// 默认专注 25 分钟。
const int kDefaultFocusMinutes = 25;

/// 默认休息 5 分钟。
const int kDefaultRestMinutes = 5;

/// 专注时长下限（分钟）。
const int kMinFocusMinutes = 1;

/// 专注时长上限（分钟）。
const int kMaxFocusMinutes = 120;

/// 休息时长下限（分钟）。
const int kMinRestMinutes = 1;

/// 休息时长上限（分钟）。
const int kMaxRestMinutes = 60;

/// 专注页的预设时长（分钟）。
const List<int> kFocusPresets = <int>[15, 25, 45];

/// 专注钟的完整内存状态。
///
/// 不可变；所有转换函数都返回新对象，不修改入参。
class FocusTimerState {
  const FocusTimerState({
    required this.at,
    this.phase = FocusPhase.focus,
    this.status = FocusStatus.ready,
    this.focusMinutes = kDefaultFocusMinutes,
    this.restMinutes = kDefaultRestMinutes,
    this.endAt,
    this.pausedRemaining,
    this.sessionId,
    this.notice,
  });

  /// 最近一次从注入时钟取到的「现在」，仅用于渲染剩余（不是计时真相）。
  final DateTime at;

  /// 当前阶段：专注 / 休息。`ready` 与 `done` 时恒为专注。
  final FocusPhase phase;

  /// 当前状态：准备 / 进行中 / 已暂停 / 完成。
  final FocusStatus status;

  /// 专注时长（分钟），1..120。
  final int focusMinutes;

  /// 休息时长（分钟），1..60。
  final int restMinutes;

  /// `running` 时 = 当前阶段结束时间戳（计时真相）；其余状态为 null。
  final DateTime? endAt;

  /// `paused` 时 = 暂停那一刻剩余的时长；其余状态为 null。
  final Duration? pausedRemaining;

  /// 本次专注在 `focus_sessions` 里的行 id；`ready` 时为 null。
  final int? sessionId;

  /// 前台页内提示文案（到点/跳过休息时由控制器设置）；没有提示时为 null。
  final String? notice;

  /// 一次专注的总时长。
  Duration get focusDuration => Duration(minutes: focusMinutes);

  /// 一次休息的总时长。
  Duration get restDuration => Duration(minutes: restMinutes);

  /// 当前应显示的剩余时间：
  /// - `ready` → 专注总时长（未开始，显示满格）；
  /// - `running` → 结束时间戳减「现在」，最小 0；
  /// - `paused` → 暂停时冻结的剩余；
  /// - `done` → 0。
  Duration get remaining {
    switch (status) {
      case FocusStatus.ready:
        return focusDuration;
      case FocusStatus.running:
        final end = endAt;
        if (end == null) return Duration.zero;
        final left = end.difference(at);
        return left.isNegative ? Duration.zero : left;
      case FocusStatus.paused:
        final paused = pausedRemaining;
        if (paused == null || paused.isNegative) return Duration.zero;
        return paused;
      case FocusStatus.done:
        return Duration.zero;
    }
  }

  /// 当前阶段的总毫秒数（专注段 = 专注时长，休息段 = 休息时长），供进度环使用。
  int get totalPhaseMs =>
      (phase == FocusPhase.focus ? focusDuration : restDuration).inMilliseconds;

  /// 状态文案：准备专注 / 专注中 / 休息中 / 已暂停 / 完成。
  String get statusLabel => switch (status) {
    FocusStatus.ready => '准备专注',
    FocusStatus.running => phase == FocusPhase.focus ? '专注中' : '休息中',
    FocusStatus.paused => '已暂停',
    FocusStatus.done => '完成',
  };

  /// 阶段文案：专注 / 休息。
  String get phaseLabel => phase == FocusPhase.focus ? '专注' : '休息';

  /// 是否处于活动状态（running 或 paused）：此时不可编辑时长、不可再次开始。
  bool get isActive =>
      status == FocusStatus.running || status == FocusStatus.paused;

  /// 是否可以编辑专注/休息时长（只有 ready / done 可以）。
  bool get canEditDurations =>
      status == FocusStatus.ready || status == FocusStatus.done;

  /// 复制并修改字段。
  ///
  /// 可空字段（[endAt]、[pausedRemaining]、[sessionId]、[notice]）传 null 表示
  /// **保留原值**；要清空请显式传对应的 `clearXxx: true`（clear 优先于同时传入的值）。
  /// 这样控制器在「保留当前 notice/sessionId 的前提下改别的字段」时不用先读旧值。
  FocusTimerState copyWith({
    DateTime? at,
    FocusPhase? phase,
    FocusStatus? status,
    int? focusMinutes,
    int? restMinutes,
    DateTime? endAt,
    Duration? pausedRemaining,
    int? sessionId,
    String? notice,
    bool clearEndAt = false,
    bool clearPausedRemaining = false,
    bool clearSessionId = false,
    bool clearNotice = false,
  }) {
    return FocusTimerState(
      at: at ?? this.at,
      phase: phase ?? this.phase,
      status: status ?? this.status,
      focusMinutes: focusMinutes ?? this.focusMinutes,
      restMinutes: restMinutes ?? this.restMinutes,
      endAt: clearEndAt ? null : (endAt ?? this.endAt),
      pausedRemaining: clearPausedRemaining
          ? null
          : (pausedRemaining ?? this.pausedRemaining),
      sessionId: clearSessionId ? null : (sessionId ?? this.sessionId),
      notice: clearNotice ? null : (notice ?? this.notice),
    );
  }

  @override
  String toString() =>
      'FocusTimerState(at: $at, phase: $phase, status: $status, '
      'focusMinutes: $focusMinutes, restMinutes: $restMinutes, endAt: $endAt, '
      'pausedRemaining: $pausedRemaining, sessionId: $sessionId, '
      'notice: $notice)';
}

/// [advanceFocusTimer] 的结果。
///
/// [FocusTickResult.focusEndedAt] / [FocusTickResult.restEndedAt] 只在「本次推进
/// 真的跨过对应终点」时非空，供控制器落库与到点提示使用（不是「当前是否已过点」）。
class FocusTickResult {
  const FocusTickResult({
    required this.state,
    this.focusEndedAt,
    this.restEndedAt,
  });

  /// 推进后的新状态。
  final FocusTimerState state;

  /// 本次推进跨过专注终点时 = 专注**实际到点时间**（即原 endAt，写 completed 的 ended_at）。
  final DateTime? focusEndedAt;

  /// 本次推进跨过休息终点时 = 休息**实际到点时间**（即原休息 endAt）。
  final DateTime? restEndedAt;
}

/// 开始一段专注：仅 `ready` / `done` 可开始。
///
/// 进入 `running` + 专注阶段，`endAt = now + focusDuration`；清空 `sessionId`、
/// `pausedRemaining`、`notice` 与旧的 `endAt`。其它状态原样返回（只把 `at` 更新为 now）。
FocusTimerState startFocus(FocusTimerState s, DateTime now) {
  if (s.status != FocusStatus.ready && s.status != FocusStatus.done) {
    return s.copyWith(at: now);
  }
  return FocusTimerState(
    at: now,
    phase: FocusPhase.focus,
    status: FocusStatus.running,
    focusMinutes: s.focusMinutes,
    restMinutes: s.restMinutes,
    endAt: now.add(s.focusDuration),
  );
}

/// 暂停：仅 `running` 可暂停。
///
/// `pausedRemaining = max(0, endAt - now)`，清空 `endAt`；其它状态原样返回（`at=now`）。
FocusTimerState pauseFocusTimer(FocusTimerState s, DateTime now) {
  if (s.status != FocusStatus.running) return s.copyWith(at: now);
  final end = s.endAt;
  var left = end == null ? Duration.zero : end.difference(now);
  if (left.isNegative) left = Duration.zero;
  return s.copyWith(
    at: now,
    status: FocusStatus.paused,
    pausedRemaining: left,
    clearEndAt: true,
  );
}

/// 继续：仅 `paused` 可继续。
///
/// `endAt = now + pausedRemaining`，清空 `pausedRemaining`；其它状态原样返回（`at=now`）。
FocusTimerState resumeFocusTimer(FocusTimerState s, DateTime now) {
  if (s.status != FocusStatus.paused) return s.copyWith(at: now);
  final paused = s.pausedRemaining;
  var left = paused ?? Duration.zero;
  if (left.isNegative) left = Duration.zero;
  return s.copyWith(
    at: now,
    status: FocusStatus.running,
    endAt: now.add(left),
    clearPausedRemaining: true,
  );
}

/// 重置：任意状态 → `ready`（专注阶段，保留时长设置，清空 endAt / pausedRemaining /
/// sessionId / notice），`at=now`。
FocusTimerState resetFocusTimer(FocusTimerState s, DateTime now) {
  return FocusTimerState(
    at: now,
    phase: FocusPhase.focus,
    status: FocusStatus.ready,
    focusMinutes: s.focusMinutes,
    restMinutes: s.restMinutes,
  );
}

/// 跳过休息：仅「休息阶段且 running / paused」→ `done`（专注阶段，清空 endAt /
/// pausedRemaining / sessionId；notice 由控制器设置）。其它状态原样返回（`at=now`）。
FocusTimerState skipRestFocusTimer(FocusTimerState s, DateTime now) {
  if (s.phase != FocusPhase.rest || !s.isActive) return s.copyWith(at: now);
  return s.copyWith(
    at: now,
    phase: FocusPhase.focus,
    status: FocusStatus.done,
    clearEndAt: true,
    clearPausedRemaining: true,
    clearSessionId: true,
  );
}

/// 修改专注/休息时长。
///
/// - 先校验：专注必须 1..120、休息必须 1..60，越界抛 [ArgumentError]（无论当前状态）；
/// - 仅 `canEditDurations`（ready / done）生效；活动状态原样返回（只把 `at` 更新为 now）；
/// - `ready` 时 `remaining` 自动跟随 `focusMinutes`（剩余直接取专注总时长）；
/// - [now] 为空时保留原 `at`。
FocusTimerState setFocusDurations(
  FocusTimerState s, {
  int? focusMinutes,
  int? restMinutes,
  DateTime? now,
}) {
  if (focusMinutes != null) _checkFocusMinutes(focusMinutes);
  if (restMinutes != null) _checkRestMinutes(restMinutes);
  final at = now ?? s.at;
  if (!s.canEditDurations) return s.copyWith(at: at);
  return s.copyWith(
    at: at,
    focusMinutes: focusMinutes ?? s.focusMinutes,
    restMinutes: restMinutes ?? s.restMinutes,
  );
}

/// 按注入的「现在」推进计时（纯函数，是切后台/回前台/每 tick 共用的唯一真相）。
///
/// 只有 `running` 且已过当前阶段终点才会发生转换：
/// - 专注到点：`focusEndedAt = 原专注 endAt`。
///   - 若 `now >= 原专注 endAt + 休息时长`：一次性跨过专注与休息 → `done`（专注阶段，
///     清空 endAt / pausedRemaining / sessionId），`restEndedAt = 原专注 endAt + 休息时长`；
///   - 否则 → 自动进入休息：`phase=rest, status=running, endAt=原专注 endAt + 休息时长`，
///     `sessionId` 保留（由控制器写完完成记录后再清）。
/// - 休息到点：`restEndedAt = 原休息 endAt`，→ `done`（专注阶段，清空 endAt /
///   pausedRemaining / sessionId）。**不自动开始下一轮**。
/// - 未到点 / 非 running：状态不变，只把 `at` 更新为 now，两个 endedAt 均为 null。
///
/// 注意：`remaining` 直接从 `endAt - now` 计算，所以隔 30 秒再调用不会丢秒。
FocusTickResult advanceFocusTimer(FocusTimerState s, DateTime now) {
  if (s.status != FocusStatus.running) {
    return FocusTickResult(state: s.copyWith(at: now));
  }
  final endAt = s.endAt;
  if (endAt == null) return FocusTickResult(state: s.copyWith(at: now));
  if (s.phase == FocusPhase.focus) {
    if (now.isBefore(endAt)) {
      return FocusTickResult(state: s.copyWith(at: now));
    }
    final restEnd = endAt.add(s.restDuration);
    if (!now.isBefore(restEnd)) {
      // 同一拍里同时跨过专注与休息：直接完成，不再停在休息阶段。
      return FocusTickResult(
        state: s.copyWith(
          at: now,
          phase: FocusPhase.focus,
          status: FocusStatus.done,
          clearEndAt: true,
          clearPausedRemaining: true,
          clearSessionId: true,
        ),
        focusEndedAt: endAt,
        restEndedAt: restEnd,
      );
    }
    // 专注到点，自动进入休息；sessionId 先留着，控制器写完 completed 再清。
    return FocusTickResult(
      state: s.copyWith(
        at: now,
        phase: FocusPhase.rest,
        status: FocusStatus.running,
        endAt: restEnd,
      ),
      focusEndedAt: endAt,
    );
  }
  // 休息阶段。
  if (now.isBefore(endAt)) {
    return FocusTickResult(state: s.copyWith(at: now));
  }
  return FocusTickResult(
    state: s.copyWith(
      at: now,
      phase: FocusPhase.focus,
      status: FocusStatus.done,
      clearEndAt: true,
      clearPausedRemaining: true,
      clearSessionId: true,
    ),
    restEndedAt: endAt,
  );
}

/// 把剩余时长格式化成 `mm:ss` 的倒计时文案。
///
/// - 向上取整到秒（剩 0.2 秒仍显示 `00:01`，到 0 才显示 `00:00`）；
/// - 超过 99 分钟不截断：120 分钟显示 `120:00`；
/// - 负值按 `00:00` 处理。
String formatFocusClock(Duration d) {
  final ms = d.inMilliseconds;
  if (ms <= 0) return '00:00';
  final totalSeconds = (ms + 999) ~/ 1000;
  final minutes = totalSeconds ~/ 60;
  final seconds = totalSeconds % 60;
  final mm = minutes.toString().padLeft(2, '0');
  final ss = seconds.toString().padLeft(2, '0');
  return '$mm:$ss';
}

void _checkFocusMinutes(int minutes) {
  if (minutes < kMinFocusMinutes || minutes > kMaxFocusMinutes) {
    throw ArgumentError.value(
      minutes,
      'focusMinutes',
      '专注时长只能是 $kMinFocusMinutes–$kMaxFocusMinutes 分钟',
    );
  }
}

void _checkRestMinutes(int minutes) {
  if (minutes < kMinRestMinutes || minutes > kMaxRestMinutes) {
    throw ArgumentError.value(
      minutes,
      'restMinutes',
      '休息时长只能是 $kMinRestMinutes–$kMaxRestMinutes 分钟',
    );
  }
}
