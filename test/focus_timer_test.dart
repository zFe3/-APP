import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/domain/focus_timer.dart';

void main() {
  // 固定「现在」，不依赖真实时钟。
  final t0 = DateTime(2026, 12, 21, 9);
  DateTime after(Duration d) => t0.add(d);

  DateTime at(int minutes, [int seconds = 0, int millis = 0]) =>
      t0.add(Duration(minutes: minutes, seconds: seconds, milliseconds: millis));

  const focus25 = Duration(minutes: 25);
  const rest5 = Duration(minutes: 5);

  group('初始态与常量', () {
    test('默认 25/5、ready、专注阶段、剩余满格、可编辑时长', () {
      final s = FocusTimerState(at: t0);
      expect(s.phase, FocusPhase.focus);
      expect(s.status, FocusStatus.ready);
      expect(s.focusMinutes, 25);
      expect(s.restMinutes, 5);
      expect(s.focusMinutes, kDefaultFocusMinutes);
      expect(s.restMinutes, kDefaultRestMinutes);
      expect(s.endAt, isNull);
      expect(s.pausedRemaining, isNull);
      expect(s.sessionId, isNull);
      expect(s.notice, isNull);

      expect(s.focusDuration, focus25);
      expect(s.restDuration, rest5);
      expect(s.remaining, focus25);
      expect(s.totalPhaseMs, 25 * 60 * 1000);
      expect(s.statusLabel, '准备专注');
      expect(s.phaseLabel, '专注');
      expect(s.isActive, isFalse);
      expect(s.canEditDurations, isTrue);
      expect(formatFocusClock(s.remaining), '25:00');
    });

    test('常量与预设：15/25/45、专注 1..120、休息 1..60', () {
      expect(kDefaultFocusMinutes, 25);
      expect(kDefaultRestMinutes, 5);
      expect(kMinFocusMinutes, 1);
      expect(kMaxFocusMinutes, 120);
      expect(kMinRestMinutes, 1);
      expect(kMaxRestMinutes, 60);
      expect(kFocusPresets, [15, 25, 45]);
    });

    test('copyWith 清空字段：clearXxx 清空，传 null 保留原值', () {
      final base = FocusTimerState(
        at: t0,
        phase: FocusPhase.rest,
        status: FocusStatus.paused,
        focusMinutes: 45,
        restMinutes: 10,
        endAt: at(10),
        pausedRemaining: const Duration(seconds: 30),
        sessionId: 7,
        notice: '提示',
      );

      // 只改 at：可空字段全部保留。
      final keep = base.copyWith(at: at(1));
      expect(keep.at, at(1));
      expect(keep.endAt, at(10));
      expect(keep.pausedRemaining, const Duration(seconds: 30));
      expect(keep.sessionId, 7);
      expect(keep.notice, '提示');
      expect(keep.focusMinutes, 45);
      expect(keep.restMinutes, 10);
      expect(keep.phase, FocusPhase.rest);
      expect(keep.status, FocusStatus.paused);

      // 逐个清空；clear 优先于同时传入的值。
      final cleared = base.copyWith(
        clearEndAt: true,
        clearPausedRemaining: true,
        clearSessionId: true,
        clearNotice: true,
        endAt: at(99),
        pausedRemaining: Duration.zero,
        sessionId: 99,
        notice: '不应生效',
      );
      expect(cleared.endAt, isNull);
      expect(cleared.pausedRemaining, isNull);
      expect(cleared.sessionId, isNull);
      expect(cleared.notice, isNull);
      expect(cleared.at, t0);
    });

    test('状态文案：准备专注 / 专注中 / 休息中 / 已暂停 / 完成', () {
      final ready = FocusTimerState(at: t0);
      expect(ready.statusLabel, '准备专注');
      expect(ready.phaseLabel, '专注');

      final running = startFocus(ready, t0);
      expect(running.statusLabel, '专注中');
      expect(running.phaseLabel, '专注');

      final rest = advanceFocusTimer(running, at(25)).state;
      expect(rest.statusLabel, '休息中');
      expect(rest.phaseLabel, '休息');

      final pausedFocus = pauseFocusTimer(running, at(1));
      expect(pausedFocus.statusLabel, '已暂停');
      expect(pausedFocus.phaseLabel, '专注');

      final pausedRest = pauseFocusTimer(rest, at(26));
      expect(pausedRest.statusLabel, '已暂停');
      expect(pausedRest.phaseLabel, '休息');

      final done = advanceFocusTimer(rest, at(30)).state;
      expect(done.statusLabel, '完成');
      expect(done.phaseLabel, '专注');
    });
  });

  group('开始 / 暂停 / 继续 / 重置', () {
    test('startFocus：ready → running + 专注，endAt=now+25 分钟，清空旧字段', () {
      final ready = FocusTimerState(at: t0, sessionId: 9, notice: '旧提示');
      final s = startFocus(ready, at(2));
      expect(s.status, FocusStatus.running);
      expect(s.phase, FocusPhase.focus);
      expect(s.at, at(2));
      expect(s.endAt, at(2).add(focus25));
      expect(s.remaining, focus25);
      expect(s.sessionId, isNull);
      expect(s.pausedRemaining, isNull);
      expect(s.notice, isNull, reason: '新一轮开始不残留上一轮提示');
      expect(s.isActive, isTrue);
      expect(s.canEditDurations, isFalse);
      expect(s.focusMinutes, 25);
      expect(s.restMinutes, 5);
    });

    test('startFocus：done 也可重新开始；running / paused 原样返回只更新 at', () {
      final running = startFocus(FocusTimerState(at: t0), t0);
      final done = advanceFocusTimer(running, at(30)).state;
      expect(done.status, FocusStatus.done);

      // done → 新的一轮（不自动循环，只由用户显式开始）。
      final again = startFocus(done.copyWith(notice: '休息结束，准备专注'), at(40));
      expect(again.status, FocusStatus.running);
      expect(again.phase, FocusPhase.focus);
      expect(again.endAt, at(40).add(focus25));
      expect(again.notice, isNull);
      expect(again.sessionId, isNull);

      // running 时再 start：原样（只更新 at）。
      final stillRunning = startFocus(running, at(3));
      expect(stillRunning.status, FocusStatus.running);
      expect(stillRunning.endAt, running.endAt);
      expect(stillRunning.at, at(3));

      // paused 时 start：原样（pausedRemaining 不丢）。
      final paused = pauseFocusTimer(running, at(5));
      final stillPaused = startFocus(paused, at(6));
      expect(stillPaused.status, FocusStatus.paused);
      expect(stillPaused.pausedRemaining, paused.pausedRemaining);
      expect(stillPaused.endAt, isNull);
      expect(stillPaused.at, at(6));
    });

    test('pauseFocusTimer：running → paused，pausedRemaining=endAt-now，清 endAt', () {
      final running = startFocus(FocusTimerState(at: t0), t0);
      final paused = pauseFocusTimer(running, at(10));
      expect(paused.status, FocusStatus.paused);
      expect(paused.phase, FocusPhase.focus);
      expect(paused.pausedRemaining, const Duration(minutes: 15));
      expect(paused.remaining, const Duration(minutes: 15));
      expect(paused.endAt, isNull);
      expect(paused.at, at(10));
      expect(paused.sessionId, running.sessionId);
      expect(paused.isActive, isTrue);
      expect(paused.canEditDurations, isFalse);

      // pause 后继续流走时钟，remaining 不变（暂停不计时）。
      final later = advanceFocusTimer(paused, at(22));
      expect(later.state.status, FocusStatus.paused);
      expect(later.state.remaining, const Duration(minutes: 15));
      expect(later.state.at, at(22));
      expect(later.focusEndedAt, isNull);
      expect(later.restEndedAt, isNull);
      expect(formatFocusClock(later.state.remaining), '15:00');
    });

    test('pauseFocusTimer：非 running（ready / done / paused）原样只更新 at', () {
      final ready = FocusTimerState(at: t0);
      final pausedReady = pauseFocusTimer(ready, at(1));
      expect(pausedReady.status, FocusStatus.ready);
      expect(pausedReady.pausedRemaining, isNull);
      expect(pausedReady.at, at(1));

      final running = startFocus(ready, t0);
      final paused = pauseFocusTimer(running, at(5));
      final pausedAgain = pauseFocusTimer(paused, at(8));
      expect(pausedAgain.status, FocusStatus.paused);
      expect(pausedAgain.pausedRemaining, const Duration(minutes: 20));
      expect(pausedAgain.at, at(8));

      final done = advanceFocusTimer(startFocus(ready, t0), at(30)).state;
      final pausedDone = pauseFocusTimer(done, at(31));
      expect(pausedDone.status, FocusStatus.done);
      expect(pausedDone.at, at(31));
    });

    test('pause 在到点后：pausedRemaining 归零，不出现负剩余', () {
      final running = startFocus(FocusTimerState(at: t0), t0);
      final paused = pauseFocusTimer(running, at(40));
      expect(paused.status, FocusStatus.paused);
      expect(paused.pausedRemaining, Duration.zero);
      expect(paused.remaining, Duration.zero);
      expect(formatFocusClock(paused.remaining), '00:00');
    });

    test('resumeFocusTimer：paused → running，endAt=now+pausedRemaining，清 pausedRemaining', () {
      final running = startFocus(FocusTimerState(at: t0), t0);
      final paused = pauseFocusTimer(running, at(10));
      final resumed = resumeFocusTimer(paused, at(21));
      expect(resumed.status, FocusStatus.running);
      expect(resumed.phase, FocusPhase.focus);
      expect(resumed.at, at(21));
      expect(resumed.endAt, at(21).add(const Duration(minutes: 15)));
      expect(resumed.pausedRemaining, isNull);
      expect(resumed.remaining, const Duration(minutes: 15));

      // 继续后正常走时：又过 30 秒，剩余正好少 30 秒。
      final thirtyLater = advanceFocusTimer(resumed, at(21, 30)).state;
      expect(thirtyLater.remaining, const Duration(minutes: 14, seconds: 30));
      expect(thirtyLater.endAt, resumed.endAt);
      expect(formatFocusClock(thirtyLater.remaining), '14:30');
    });

    test('resumeFocusTimer：非 paused 原样只更新 at（running 不会被重置）', () {
      final running = startFocus(FocusTimerState(at: t0), t0);
      final again = resumeFocusTimer(running, at(6));
      expect(again.status, FocusStatus.running);
      expect(again.endAt, running.endAt);
      expect(again.at, at(6));

      final ready = resumeFocusTimer(FocusTimerState(at: t0), at(2));
      expect(ready.status, FocusStatus.ready);
      expect(ready.endAt, isNull);
      expect(ready.at, at(2));

      final done = advanceFocusTimer(running, at(30)).state;
      final stillDone = resumeFocusTimer(done, at(31));
      expect(stillDone.status, FocusStatus.done);
      expect(stillDone.at, at(31));
    });

    test('resetFocusTimer：任意状态 → ready，保留时长，清 endAt/paused/sessionId/notice', () {
      final running = startFocus(
        FocusTimerState(at: t0, focusMinutes: 45, restMinutes: 10),
        t0,
      ).copyWith(sessionId: 12);
      final paused = pauseFocusTimer(running, at(5));
      final rest = advanceFocusTimer(running, at(45)).state;
      final done = advanceFocusTimer(rest, at(55)).state;

      for (final input in <FocusTimerState>[
        running,
        paused,
        rest,
        done,
        FocusTimerState(at: t0, focusMinutes: 45, restMinutes: 10),
      ]) {
        final reset = resetFocusTimer(input, at(60));
        expect(reset.status, FocusStatus.ready);
        expect(reset.phase, FocusPhase.focus);
        expect(reset.at, at(60));
        expect(reset.focusMinutes, 45);
        expect(reset.restMinutes, 10);
        expect(reset.endAt, isNull);
        expect(reset.pausedRemaining, isNull);
        expect(reset.sessionId, isNull);
        expect(reset.notice, isNull);
        expect(reset.remaining, const Duration(minutes: 45));
        expect(reset.canEditDurations, isTrue);
        expect(reset.isActive, isFalse);
      }
    });
  });

  group('advanceFocusTimer：后台走时与阶段流转', () {
    test('切后台 30 秒回来：endAt 不变，剩余精确少 30 秒（不丢秒）', () {
      final started = startFocus(FocusTimerState(at: t0), t0).copyWith(
        sessionId: 3,
      );
      final result = advanceFocusTimer(started, after(const Duration(seconds: 30)));

      expect(result.focusEndedAt, isNull);
      expect(result.restEndedAt, isNull);
      expect(result.state.status, FocusStatus.running);
      expect(result.state.phase, FocusPhase.focus);
      expect(result.state.endAt, started.endAt, reason: '计时真相 endAt 不因 tick 改变');
      expect(result.state.sessionId, 3);
      expect(
        result.state.remaining,
        const Duration(minutes: 24, seconds: 30),
        reason: '24:30 整，不丢秒',
      );
      expect(result.state.remaining.inMilliseconds, 24 * 60 * 1000 + 30 * 1000);
      expect(formatFocusClock(result.state.remaining), '24:30');
      expect(result.state.at, after(const Duration(seconds: 30)));
    });

    test('切后台 10 分钟（表格内非整秒）回来：剩余 = endAt - now 精确到毫秒', () {
      final started = startFocus(FocusTimerState(at: t0), t0);
      final now = t0.add(const Duration(minutes: 10, milliseconds: 123));
      final state = advanceFocusTimer(started, now).state;
      expect(state.remaining, focus25 - const Duration(minutes: 10, milliseconds: 123));
      expect(formatFocusClock(state.remaining), '15:00', reason: '14:59.877 向上取整为 15:00');
      expect(state.at, now);
    });

    test('到点前 1ms 不跨阶段：仍专注、显示 00:01；到点那一拍才跨', () {
      final started = startFocus(FocusTimerState(at: t0), t0);
      final justBefore = advanceFocusTimer(
        started,
        at(25).subtract(const Duration(milliseconds: 1)),
      );
      expect(justBefore.focusEndedAt, isNull);
      expect(justBefore.restEndedAt, isNull);
      expect(justBefore.state.phase, FocusPhase.focus);
      expect(justBefore.state.status, FocusStatus.running);
      expect(justBefore.state.remaining, const Duration(milliseconds: 1));
      expect(formatFocusClock(justBefore.state.remaining), '00:01');

      final due = advanceFocusTimer(started, at(25));
      expect(due.focusEndedAt, at(25));
      expect(due.restEndedAt, isNull);
      expect(due.state.phase, FocusPhase.rest);
      expect(due.state.status, FocusStatus.running);
    });

    test('专注到点 → 自动进入休息：endAt=原专注 endAt+休息，sessionId 保留，剩余 05:00', () {
      final started = startFocus(FocusTimerState(at: t0), t0).copyWith(
        sessionId: 7,
      );
      final result = advanceFocusTimer(started, at(25));
      final rest = result.state;

      expect(result.focusEndedAt, at(25), reason: '写 completed 的 ended_at 用实际到点时间');
      expect(result.restEndedAt, isNull);
      expect(rest.phase, FocusPhase.rest);
      expect(rest.status, FocusStatus.running);
      expect(rest.endAt, at(30));
      expect(rest.at, at(25));
      expect(rest.remaining, rest5);
      expect(formatFocusClock(rest.remaining), '05:00');
      expect(rest.totalPhaseMs, 5 * 60 * 1000);
      expect(rest.sessionId, 7, reason: 'controller 写完完成记录后再清 sessionId');
      expect(rest.pausedRemaining, isNull);
      expect(rest.focusMinutes, 25);
      expect(rest.restMinutes, 5);
    });

    test('休息中途推进：未到点不转换，剩余精确减少', () {
      final started = startFocus(FocusTimerState(at: t0), t0);
      final rest = advanceFocusTimer(started, at(25)).state;
      final mid = advanceFocusTimer(rest, at(27, 30));
      expect(mid.focusEndedAt, isNull);
      expect(mid.restEndedAt, isNull);
      expect(mid.state.phase, FocusPhase.rest);
      expect(mid.state.status, FocusStatus.running);
      expect(mid.state.endAt, at(30));
      expect(mid.state.remaining, const Duration(minutes: 2, seconds: 30));
      expect(formatFocusClock(mid.state.remaining), '02:30');
    });

    test('休息到点 → done（专注阶段），清 endAt/sessionId，不自动开下一轮', () {
      final started = startFocus(FocusTimerState(at: t0), t0).copyWith(
        sessionId: 7,
      );
      final rest = advanceFocusTimer(started, at(25)).state;
      final result = advanceFocusTimer(rest, at(30));

      expect(result.focusEndedAt, isNull);
      expect(result.restEndedAt, at(30));
      final done = result.state;
      expect(done.status, FocusStatus.done);
      expect(done.phase, FocusPhase.focus);
      expect(done.endAt, isNull);
      expect(done.pausedRemaining, isNull);
      expect(done.sessionId, isNull);
      expect(done.remaining, Duration.zero);
      expect(done.at, at(30));
      expect(done.statusLabel, '完成');
      expect(done.canEditDurations, isTrue);
      expect(done.isActive, isFalse);

      // 之后无论过多久（哪怕再等 2 小时），都停在 done，不会自动开下一轮。
      final longAfter = advanceFocusTimer(done, at(120));
      expect(longAfter.focusEndedAt, isNull);
      expect(longAfter.restEndedAt, isNull);
      expect(longAfter.state.status, FocusStatus.done);
      expect(longAfter.state.phase, FocusPhase.focus);
      expect(longAfter.state.endAt, isNull);
      expect(longAfter.state.sessionId, isNull);
      expect(longAfter.state.remaining, Duration.zero);
      expect(longAfter.state.at, at(120));
    });

    test('同一拍同时跨过专注与休息：直接 done，focusEndedAt/restEndedAt 同为实际到点时间', () {
      final started = startFocus(FocusTimerState(at: t0), t0).copyWith(
        sessionId: 5,
      );

      // 恰好落在休息终点（now == endAt + restDuration）。
      final exact = advanceFocusTimer(started, at(30));
      expect(exact.focusEndedAt, at(25));
      expect(exact.restEndedAt, at(30));
      expect(exact.state.status, FocusStatus.done);
      expect(exact.state.phase, FocusPhase.focus);
      expect(exact.state.endAt, isNull);
      expect(exact.state.pausedRemaining, isNull);
      expect(exact.state.sessionId, isNull);
      expect(exact.state.remaining, Duration.zero);
      expect(exact.state.at, at(30));

      // 后台很久（2 小时后）才回来：同样直接 done，endedAt 仍是实际到点时间。
      final late = advanceFocusTimer(started, at(125));
      expect(late.focusEndedAt, at(25));
      expect(late.restEndedAt, at(30));
      expect(late.state.status, FocusStatus.done);
      expect(late.state.at, at(125));
      expect(late.state.remaining, Duration.zero);
    });

    test('同时跨过的前一毫秒：仍在休息阶段（restEndedAt 尚未到）', () {
      final started = startFocus(FocusTimerState(at: t0), t0);
      final result = advanceFocusTimer(
        started,
        at(30).subtract(const Duration(milliseconds: 1)),
      );
      expect(result.focusEndedAt, at(25));
      expect(result.restEndedAt, isNull);
      expect(result.state.phase, FocusPhase.rest);
      expect(result.state.status, FocusStatus.running);
      expect(result.state.endAt, at(30));
      expect(result.state.remaining, const Duration(milliseconds: 1));
    });

    test('自定义时长 120/60：边界值也能正确流转（120:00、休息 60 分钟）', () {
      final ready = FocusTimerState(
        at: t0,
        focusMinutes: kMaxFocusMinutes,
        restMinutes: kMaxRestMinutes,
      );
      expect(formatFocusClock(ready.remaining), '120:00');
      expect(ready.totalPhaseMs, 120 * 60 * 1000);

      final started = startFocus(ready, t0);
      expect(started.endAt, at(120));
      expect(started.remaining, const Duration(minutes: 120));
      expect(formatFocusClock(started.remaining), '120:00');

      final restResult = advanceFocusTimer(started, at(120));
      expect(restResult.focusEndedAt, at(120));
      expect(restResult.state.phase, FocusPhase.rest);
      expect(restResult.state.endAt, at(180));
      expect(restResult.state.remaining, const Duration(minutes: 60));
      expect(formatFocusClock(restResult.state.remaining), '60:00');
      expect(restResult.state.totalPhaseMs, 60 * 60 * 1000);

      final done = advanceFocusTimer(restResult.state, at(180));
      expect(done.restEndedAt, at(180));
      expect(done.state.status, FocusStatus.done);
    });

    test('最小时长 1/1：专注 1 分钟自动进 1 分钟休息，再 1 分钟完成', () {
      final started = startFocus(
        FocusTimerState(
          at: t0,
          focusMinutes: kMinFocusMinutes,
          restMinutes: kMinRestMinutes,
        ),
        t0,
      );
      expect(started.endAt, at(1));
      final rest = advanceFocusTimer(started, at(1));
      expect(rest.focusEndedAt, at(1));
      expect(rest.state.phase, FocusPhase.rest);
      expect(rest.state.endAt, at(2));
      expect(rest.state.remaining, const Duration(minutes: 1));
      final done = advanceFocusTimer(rest.state, at(2));
      expect(done.restEndedAt, at(2));
      expect(done.state.status, FocusStatus.done);
    });

    test('暂停的休息段：暂停期间不推进，继续后按剩余重算', () {
      final started = startFocus(FocusTimerState(at: t0), t0);
      final rest = advanceFocusTimer(started, at(25)).state;
      final paused = pauseFocusTimer(rest, at(26));
      expect(paused.phase, FocusPhase.rest);
      expect(paused.status, FocusStatus.paused);
      expect(paused.pausedRemaining, const Duration(minutes: 4));
      expect(paused.endAt, isNull);

      // 暂停 10 分钟后：仍停着，不因到点而转换。
      final frozen = advanceFocusTimer(paused, at(36));
      expect(frozen.focusEndedAt, isNull);
      expect(frozen.restEndedAt, isNull);
      expect(frozen.state.status, FocusStatus.paused);
      expect(frozen.state.remaining, const Duration(minutes: 4));

      final resumed = resumeFocusTimer(paused, at(36));
      expect(resumed.status, FocusStatus.running);
      expect(resumed.phase, FocusPhase.rest);
      expect(resumed.endAt, at(40));
      expect(resumed.remaining, const Duration(minutes: 4));

      final beforeEnd = advanceFocusTimer(resumed, at(39, 30));
      expect(beforeEnd.restEndedAt, isNull);
      expect(beforeEnd.state.remaining, const Duration(seconds: 30));
      final done = advanceFocusTimer(resumed, at(40));
      expect(done.restEndedAt, at(40));
      expect(done.state.status, FocusStatus.done);
    });

    test('非 running 状态（ready / paused / done）调 advance：状态不变，只更新 at', () {
      final ready = FocusTimerState(at: t0);
      final readyResult = advanceFocusTimer(ready, at(1));
      expect(readyResult.focusEndedAt, isNull);
      expect(readyResult.restEndedAt, isNull);
      expect(readyResult.state.status, FocusStatus.ready);
      expect(readyResult.state.remaining, focus25);
      expect(readyResult.state.at, at(1));

      final running = startFocus(ready, t0);
      final paused = pauseFocusTimer(running, at(5));
      final pausedResult = advanceFocusTimer(paused, at(40));
      expect(pausedResult.focusEndedAt, isNull);
      expect(pausedResult.restEndedAt, isNull);
      expect(pausedResult.state.status, FocusStatus.paused);
      expect(pausedResult.state.remaining, const Duration(minutes: 20));
      expect(pausedResult.state.at, at(40));

      final done = advanceFocusTimer(running, at(30)).state;
      final doneResult = advanceFocusTimer(done, at(100));
      expect(doneResult.focusEndedAt, isNull);
      expect(doneResult.restEndedAt, isNull);
      expect(doneResult.state.status, FocusStatus.done);
      expect(doneResult.state.at, at(100));
    });
  });

  group('跳过休息', () {
    test('休息中（running）跳过 → done + 专注阶段，清 endAt/pausedRemaining/sessionId', () {
      final started = startFocus(FocusTimerState(at: t0), t0).copyWith(
        sessionId: 7,
      );
      final rest = advanceFocusTimer(started, at(25)).state;
      expect(rest.phase, FocusPhase.rest);
      expect(rest.status, FocusStatus.running);

      final skipped = skipRestFocusTimer(rest, at(26));
      expect(skipped.phase, FocusPhase.focus);
      expect(skipped.status, FocusStatus.done);
      expect(skipped.at, at(26));
      expect(skipped.endAt, isNull);
      expect(skipped.pausedRemaining, isNull);
      expect(skipped.sessionId, isNull);
      expect(skipped.remaining, Duration.zero);
      expect(skipped.focusMinutes, 25);
      expect(skipped.restMinutes, 5);
      expect(skipped.canEditDurations, isTrue);
      // 状态机不写 notice，由 controller 设；原有 notice 原样保留。
      expect(skipped.notice, isNull);
      expect(
        skipped.copyWith(notice: '已跳过休息，准备专注').notice,
        '已跳过休息，准备专注',
      );
    });

    test('休息中（paused）跳过 → done；不再恢复计时', () {
      final started = startFocus(FocusTimerState(at: t0), t0);
      final rest = advanceFocusTimer(started, at(25)).state;
      final pausedRest = pauseFocusTimer(rest, at(26));
      expect(pausedRest.phase, FocusPhase.rest);
      expect(pausedRest.status, FocusStatus.paused);

      final skipped = skipRestFocusTimer(pausedRest, at(28));
      expect(skipped.phase, FocusPhase.focus);
      expect(skipped.status, FocusStatus.done);
      expect(skipped.endAt, isNull);
      expect(skipped.pausedRemaining, isNull);
      expect(skipped.sessionId, isNull);
      expect(skipped.remaining, Duration.zero);
      expect(skipped.at, at(28));

      // 跳过之后即使再推进时钟也停在 done。
      final later = advanceFocusTimer(skipped, at(60));
      expect(later.focusEndedAt, isNull);
      expect(later.restEndedAt, isNull);
      expect(later.state.status, FocusStatus.done);
    });

    test('非「休息中且 running/paused」调 skipRest：原样只更新 at', () {
      final ready = FocusTimerState(at: t0);
      final skippedReady = skipRestFocusTimer(ready, at(1));
      expect(skippedReady.status, FocusStatus.ready);
      expect(skippedReady.phase, FocusPhase.focus);
      expect(skippedReady.at, at(1));

      final running = startFocus(ready, t0);
      final skippedFocus = skipRestFocusTimer(running, at(2));
      expect(skippedFocus.status, FocusStatus.running);
      expect(skippedFocus.phase, FocusPhase.focus);
      expect(skippedFocus.endAt, running.endAt);
      expect(skippedFocus.at, at(2));

      final done = advanceFocusTimer(running, at(30)).state;
      final skippedDone = skipRestFocusTimer(done, at(31));
      expect(skippedDone.status, FocusStatus.done);
      expect(skippedDone.at, at(31));
      expect(skippedDone.notice, isNull);
    });
  });

  group('setFocusDurations：校验与生效范围', () {
    test('ready：同时改专注/休息，at=now，remaining 跟着 focusMinutes 变', () {
      final ready = FocusTimerState(at: t0);
      final changed = setFocusDurations(
        ready,
        focusMinutes: 45,
        restMinutes: 10,
        now: at(1),
      );
      expect(changed.status, FocusStatus.ready);
      expect(changed.focusMinutes, 45);
      expect(changed.restMinutes, 10);
      expect(changed.at, at(1));
      expect(changed.remaining, const Duration(minutes: 45));
      expect(formatFocusClock(changed.remaining), '45:00');
      expect(changed.totalPhaseMs, 45 * 60 * 1000);

      // 只改一个：另一个保持原值。
      final onlyRest = setFocusDurations(changed, restMinutes: 20, now: at(2));
      expect(onlyRest.focusMinutes, 45);
      expect(onlyRest.restMinutes, 20);
      expect(onlyRest.at, at(2));

      final onlyFocus = setFocusDurations(changed, focusMinutes: 15);
      expect(onlyFocus.focusMinutes, 15);
      expect(onlyFocus.restMinutes, 10);
      expect(onlyFocus.at, changed.at, reason: '不传 now 时保留原 at');
    });

    test('done：可改时长（生效），但 remaining 仍为 0；下次 start 用新时长', () {
      final running = startFocus(FocusTimerState(at: t0), t0);
      final done = advanceFocusTimer(running, at(30)).state;
      final changed = setFocusDurations(
        done,
        focusMinutes: 45,
        restMinutes: 10,
        now: at(31),
      );
      expect(changed.status, FocusStatus.done);
      expect(changed.phase, FocusPhase.focus);
      expect(changed.focusMinutes, 45);
      expect(changed.restMinutes, 10);
      expect(changed.remaining, Duration.zero);
      expect(changed.endAt, isNull);
      expect(changed.at, at(31));

      final restarted = startFocus(changed, at(32));
      expect(restarted.status, FocusStatus.running);
      expect(restarted.endAt, at(32).add(const Duration(minutes: 45)));
      expect(restarted.remaining, const Duration(minutes: 45));
    });

    test('running / paused：原样返回（不改时长、不动 endAt/pausedRemaining），只更新 at', () {
      final running = startFocus(FocusTimerState(at: t0), t0);
      final runningResult = setFocusDurations(
        running,
        focusMinutes: 45,
        restMinutes: 10,
        now: at(3),
      );
      expect(runningResult.focusMinutes, 25);
      expect(runningResult.restMinutes, 5);
      expect(runningResult.endAt, running.endAt);
      expect(runningResult.status, FocusStatus.running);
      expect(runningResult.at, at(3));

      final paused = pauseFocusTimer(running, at(5)).copyWith(sessionId: 8);
      final pausedResult = setFocusDurations(
        paused,
        focusMinutes: 45,
        now: at(6),
      );
      expect(pausedResult.focusMinutes, 25);
      expect(pausedResult.restMinutes, 5);
      expect(pausedResult.pausedRemaining, paused.pausedRemaining);
      expect(pausedResult.sessionId, 8);
      expect(pausedResult.status, FocusStatus.paused);
      expect(pausedResult.at, at(6));
    });

    test('边界值合法：专注 1 / 120、休息 1 / 60', () {
      final ready = FocusTimerState(at: t0);
      final low = setFocusDurations(ready, focusMinutes: 1, restMinutes: 1);
      expect(low.focusMinutes, 1);
      expect(low.restMinutes, 1);
      expect(low.remaining, const Duration(minutes: 1));
      expect(formatFocusClock(low.remaining), '01:00');

      final high = setFocusDurations(ready, focusMinutes: 120, restMinutes: 60);
      expect(high.focusMinutes, 120);
      expect(high.restMinutes, 60);
      expect(formatFocusClock(high.remaining), '120:00');
    });

    test('非法值抛 ArgumentError，且不改原状态；活动状态传非法值也抛', () {
      final ready = FocusTimerState(at: t0);

      for (final bad in <int>[-1, 0, 121, 999]) {
        expect(
          () => setFocusDurations(ready, focusMinutes: bad, now: at(1)),
          throwsArgumentError,
          reason: '专注 $bad 越界',
        );
      }
      for (final bad in <int>[-2, 0, 61, 120]) {
        expect(
          () => setFocusDurations(ready, restMinutes: bad, now: at(1)),
          throwsArgumentError,
          reason: '休息 $bad 越界',
        );
      }

      // 越界时状态不被改动。
      final unchanged = setFocusDurations(ready, restMinutes: 5, now: at(1));
      expect(unchanged.focusMinutes, 25);
      expect(unchanged.restMinutes, 5);

      // 活动状态传入非法值：仍先校验并抛错。
      final running = startFocus(ready, t0);
      expect(
        () => setFocusDurations(running, focusMinutes: 0, now: at(2)),
        throwsArgumentError,
      );
      expect(
        () => setFocusDurations(
          pauseFocusTimer(running, at(1)),
          restMinutes: 61,
          now: at(2),
        ),
        throwsArgumentError,
      );
    });
  });

  group('formatFocusClock：mm:ss、向上取整、120:00', () {
    test('常见值：25:00 / 05:00 / 00:59 / 01:05 / 120:00', () {
      expect(formatFocusClock(const Duration(minutes: 25)), '25:00');
      expect(formatFocusClock(const Duration(minutes: 5)), '05:00');
      expect(formatFocusClock(const Duration(minutes: 1)), '01:00');
      expect(formatFocusClock(const Duration(seconds: 59)), '00:59');
      expect(formatFocusClock(const Duration(minutes: 1, seconds: 5)), '01:05');
      expect(formatFocusClock(const Duration(minutes: 120)), '120:00');
      expect(formatFocusClock(const Duration(minutes: 45)), '45:00');
      expect(formatFocusClock(const Duration(seconds: 1)), '00:01');
    });

    test('向上取整到秒：不足 1 秒按 1 秒显示，整秒不多加', () {
      expect(formatFocusClock(const Duration(milliseconds: 1)), '00:01');
      expect(formatFocusClock(const Duration(milliseconds: 999)), '00:01');
      expect(formatFocusClock(const Duration(milliseconds: 1000)), '00:01');
      expect(formatFocusClock(const Duration(milliseconds: 1001)), '00:02');
      expect(formatFocusClock(const Duration(seconds: 59, milliseconds: 1)), '01:00');
      expect(formatFocusClock(const Duration(seconds: 59, milliseconds: 500)), '01:00');
      expect(
        formatFocusClock(const Duration(milliseconds: 1001)),
        '00:02',
      );
      // 24:59.999 → 25:00；24:59.000 → 24:59。
      expect(
        formatFocusClock(const Duration(minutes: 25) - const Duration(milliseconds: 1)),
        '25:00',
      );
      expect(
        formatFocusClock(const Duration(minutes: 25) - const Duration(seconds: 1)),
        '24:59',
      );
    });

    test('超过 99 分钟不截断：120 分钟 → 120:00；120 分钟多 1 ms → 120:01', () {
      expect(formatFocusClock(const Duration(minutes: 100)), '100:00');
      expect(
        formatFocusClock(const Duration(minutes: 120, milliseconds: 1)),
        '120:01',
      );
      expect(
        formatFocusClock(const Duration(minutes: 120, seconds: 59)),
        '120:59',
      );
    });

    test('零与负值：00:00', () {
      expect(formatFocusClock(Duration.zero), '00:00');
      expect(formatFocusClock(const Duration(seconds: -1)), '00:00');
      expect(formatFocusClock(const Duration(milliseconds: -500)), '00:00');
    });
  });

  group('完整流程串联（控制器会走的路径）', () {
    test('start → 后台 30s → 暂停 → 等一会儿 → 继续 → 专注到点 → 休息 → 完成', () {
      var s = FocusTimerState(at: t0);
      s = startFocus(s, t0);
      expect(formatFocusClock(s.remaining), '25:00');

      // 切后台 30 秒回来。
      s = advanceFocusTimer(s, after(const Duration(seconds: 30))).state;
      expect(s.remaining, const Duration(minutes: 24, seconds: 30));
      expect(formatFocusClock(s.remaining), '24:30');

      // 暂停：剩余冻结在 24:30。
      var now = after(const Duration(minutes: 10));
      s = advanceFocusTimer(s, now).state;
      final beforePause = s.remaining;
      expect(formatFocusClock(beforePause), '15:00');
      s = pauseFocusTimer(s, now);
      expect(formatFocusClock(s.remaining), '15:00');

      // 暂停 20 分钟后再继续：仍剩 15:00，新的结束时间 = 继续时刻 + 15 分钟。
      now = now.add(const Duration(minutes: 20));
      s = resumeFocusTimer(s, now);
      expect(formatFocusClock(s.remaining), '15:00');
      final resumedEnd = s.endAt!;
      expect(resumedEnd, now.add(const Duration(minutes: 15)));

      // 到点：自动进休息，剩余 05:00。
      final focusDone = advanceFocusTimer(s, resumedEnd);
      expect(focusDone.focusEndedAt, resumedEnd);
      s = focusDone.state;
      expect(s.phase, FocusPhase.rest);
      expect(s.status, FocusStatus.running);
      expect(formatFocusClock(s.remaining), '05:00');

      // 休息到点：完成，不再自动开始。
      final restDone = advanceFocusTimer(s, resumedEnd.add(rest5));
      expect(restDone.restEndedAt, resumedEnd.add(rest5));
      s = restDone.state;
      expect(s.status, FocusStatus.done);
      expect(s.phase, FocusPhase.focus);
      expect(s.remaining, Duration.zero);
      expect(formatFocusClock(s.remaining), '00:00');

      // 停住：再等很久也不会自动开下一轮。
      final idle = advanceFocusTimer(s, resumedEnd.add(const Duration(hours: 3)));
      expect(idle.state.status, FocusStatus.done);
      expect(idle.state.endAt, isNull);
      expect(idle.focusEndedAt, isNull);
      expect(idle.restEndedAt, isNull);
    });
  });
}
