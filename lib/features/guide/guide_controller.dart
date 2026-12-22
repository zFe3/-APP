import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/constants/guide_versions.dart';
import '../../data/db/app_database.dart';
import 'guide_content.dart';

/// 一次引导会话：从第几步开始、是首启自动弹还是用户主动重看。
class GuideSession {
  const GuideSession({required this.stepIndex, required this.replay});

  final int stepIndex;

  /// true = 从设置/帮助中心「重看引导」打开：不写库、不改已看状态。
  final bool replay;

  GuideSession copyWith({int? stepIndex}) =>
      GuideSession(stepIndex: stepIndex ?? this.stepIndex, replay: replay);
}

/// 引导状态机：开始/上一步/下一步/跳过/完成。
///
/// 持久化只在**首启模式**的跳过/完成时发生：把 `user_profiles.guide_version`
/// 置为 [kCurrentGuideVersion]（只改这一列 + updated_at），重启后不再自动弹。
/// 重放模式（设置「新手引导」/帮助中心「重看引导」）结束不写库。
class GuideController extends Notifier<GuideSession?> {
  @override
  GuideSession? build() => null;

  bool get isActive => state != null;

  int get stepIndex => state?.stepIndex ?? 0;

  GuideStep? get currentStep {
    final s = state;
    if (s == null) return null;
    return kGuideSteps[s.stepIndex.clamp(0, kGuideSteps.length - 1)];
  }

  /// 首启自动弹：只在还没看过当前版本时由宿主调用；重复调用不重开。
  void startFirstRun() {
    if (state != null) return;
    state = const GuideSession(stepIndex: 0, replay: false);
  }

  /// 设置/帮助中心「重看引导」：任何时候都可重复打开，不写库。
  void startReplay() {
    state = const GuideSession(stepIndex: 0, replay: true);
  }

  void next() {
    final s = state;
    if (s == null) return;
    if (s.stepIndex >= kGuideSteps.length - 1) {
      unawaited(finish());
      return;
    }
    state = s.copyWith(stepIndex: s.stepIndex + 1);
  }

  void prev() {
    final s = state;
    if (s == null || s.stepIndex <= 0) return;
    state = s.copyWith(stepIndex: s.stepIndex - 1);
  }

  /// 跳过：首启模式下也视为已看（写当前版本）；重放模式不写库。
  Future<void> skip() => _close();

  /// 走完最后一步：同跳过，首启模式写当前版本；重放模式不写库。
  Future<void> finish() => _close();

  Future<void> _close() async {
    final s = state;
    if (s == null) return;
    // 先关引导，界面立刻恢复可操作；写库失败也不把用户困在引导里。
    state = null;
    if (s.replay) return;
    try {
      final db = ref.read(dbProvider);
      await (db.update(db.userProfiles)..where((t) => t.id.equals(1))).write(
        UserProfilesCompanion(
          guideVersion: Value(kCurrentGuideVersion),
          updatedAt: Value(DateTime.now()),
        ),
      );
    } catch (_) {
      // 忽略：写库失败时下次启动会再弹一次；用户仍可再跳过。
    }
  }
}

final guideControllerProvider =
    NotifierProvider<GuideController, GuideSession?>(GuideController.new);
