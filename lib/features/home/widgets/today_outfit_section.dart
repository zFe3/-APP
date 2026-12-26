import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// Flutter 自带同名 Feedback（触感反馈），这里说的是穿衣反馈，藏掉前者的。
import 'package:material_ui/material_ui.dart' hide Feedback;

import '../../../app/design_tokens.dart';
import '../../../app/icons/phosphor_icons.dart';
import '../../../app/providers.dart';
import '../../../app/widgets/app_widgets.dart';
import '../../../core/constants/enums.dart';
import '../../../data/repositories/outfit_repository.dart';
import '../../../domain/laundry.dart';
import '../../../domain/outfit_service.dart';
import '../../../domain/outfit_view.dart';
import '../../fitting/fitting_room_page.dart';
import '../../wardrobe/wardrobe_page.dart';
import 'outfit_card.dart';

/// 首页今日穿搭区：锁定 / 手动方案 / 推荐队列三态，共用一张卡和一个人体模型。
///
/// 状态来源：
/// - 锁定：`outfitLockProvider` 的快照（重算入口全部绕开）；
/// - 手动：`manualOutfitProvider`（落库 `outfits.is_manual=1`，重启仍在）；
/// - 推荐：`outfitDeckProvider` 的当前一套。
class TodayOutfitSection extends ConsumerStatefulWidget {
  const TodayOutfitSection({super.key});

  @override
  ConsumerState<TodayOutfitSection> createState() => _TodayOutfitSectionState();
}

class _TodayOutfitSectionState extends ConsumerState<TodayOutfitSection> {
  int _index = 0;
  int _manualBaseIndex = 0;
  String? _notice;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    // 推荐首套变了（换城市/体育课/衣柜变更）回到第一套，沿用 0.3.5 行为。
    ref.listen<AsyncValue<List<OutfitRecommendation>>>(outfitDeckProvider, (
      prev,
      next,
    ) {
      final before = prev?.value;
      final now = next.value;
      if (before == null ||
          before.isEmpty ||
          now == null ||
          now.isEmpty ||
          _busy) {
        return;
      }
      if (before.first.solution.garmentSignature !=
          now.first.solution.garmentSignature) {
        if (mounted) setState(() => _index = 0);
      }
    });

    final now = ref.watch(laundryClockProvider)();
    final laundryItems =
        ref.watch(laundryProvider).value ?? const <LaundryItem>[];
    final badgeMap = <String, String>{
      for (final item in laundryItems)
        _partIdOfLaundry(item): _badgeLabel(item, now),
    };
    String? badgeFor(String partId) => badgeMap[partId];

    final lockAsync = ref.watch(outfitLockProvider);
    final lockedView = lockAsync.value;
    if (lockedView != null) {
      return _buildLocked(lockedView, badgeFor);
    }
    if (lockAsync.isLoading && !lockAsync.hasValue) {
      return const _LoadingCard(height: 240);
    }
    if (lockAsync.hasError && !lockAsync.hasValue) {
      return OutfitEmptyCard(
        reason: '穿搭加载失败：${lockAsync.error.runtimeType}',
        onSetUp: _openWardrobe,
      );
    }

    final manualAsync = ref.watch(manualOutfitProvider);
    final deckAsync = ref.watch(outfitDeckProvider);
    if (manualAsync.isLoading &&
        !manualAsync.hasValue &&
        !manualAsync.hasError) {
      return const _LoadingCard(height: 240);
    }
    final manual = manualAsync.value;
    if (manual != null) {
      final deck = deckAsync.value ?? const <OutfitRecommendation>[];
      return _buildUnlocked(
        view: manual,
        rec: null,
        manual: true,
        deck: deck,
        badgeFor: badgeFor,
      );
    }

    if (deckAsync.isLoading && !deckAsync.hasValue) {
      return const _LoadingCard(height: 240);
    }
    if (deckAsync.hasError && !deckAsync.hasValue) {
      return OutfitEmptyCard(
        reason: '穿搭计算失败：${deckAsync.error.runtimeType}',
        onSetUp: _openWardrobe,
      );
    }
    final deck = deckAsync.value ?? const <OutfitRecommendation>[];
    if (deck.isEmpty) {
      return OutfitEmptyCard(onSetUp: _openWardrobe);
    }
    final i = _index.clamp(0, deck.length - 1);
    final rec = deck[i];
    return _buildUnlocked(
      view: OutfitView.fromRecommendation(rec),
      rec: rec,
      manual: false,
      deck: deck,
      badgeFor: badgeFor,
    );
  }

  Widget _buildLocked(
    OutfitView view,
    String? Function(String partId) badgeFor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutfitCard(
          view: view,
          locked: true,
          busy: _busy,
          onToggleLock: _toggleLock,
          // 保留按钮但禁用；解锁后才恢复。
          onShuffle: () {},
          shuffleEnabled: false,
          onAdjust: _openWardrobe,
          // 锁定时「换装」按钮禁用；长按模型只给中文提示（不开试衣间）。
          onOpenFitting: null,
          badgeFor: badgeFor,
          onPartLongPress: (_) => _showLockedHint(),
        ),
        const SizedBox(height: 10),
        _OutfitFeedbackBar(view: view, locked: true),
      ],
    );
  }

  Widget _buildUnlocked({
    required OutfitView view,
    required OutfitRecommendation? rec,
    required bool manual,
    required List<OutfitRecommendation> deck,
    required String? Function(String partId) badgeFor,
  }) {
    final canShuffle = manual ? deck.isNotEmpty : deck.length > 1;
    final hint = deck.length > 1
        ? '${(_index.clamp(0, deck.length - 1)) + 1}/${deck.length}'
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutfitCard(
          view: view,
          locked: false,
          busy: _busy,
          onToggleLock: _toggleLock,
          onAdjust: _openWardrobe,
          onShuffle: canShuffle ? _shuffle : null,
          shuffleHint: manual ? null : hint,
          shuffleEnabled: !_busy,
          badgeFor: badgeFor,
          onPartLongPress: (part) => _openFittingRoom(focusPart: part),
          onOpenFitting: _busy ? null : _openFittingRoom,
          notice: _notice,
          showLaundryHint: deck.isNotEmpty,
        ),
        const SizedBox(height: 10),
        _OutfitFeedbackBar(view: view, rec: rec, manual: manual, locked: false),
      ],
    );
  }

  String _partIdOfLaundry(LaundryItem item) =>
      item.kind == LaundryKind.clothing ? 'c${item.id}' : 's${item.id}';

  String _badgeLabel(LaundryItem item, DateTime now) {
    if (item.isCleaning) return '待洗';
    return '晾晒中（剩 ${item.remainingDays(now)} 天）';
  }

  OutfitView? _displayedView() {
    final lock = ref.read(outfitLockProvider).value;
    if (lock != null) return lock;
    final manual = ref.read(manualOutfitProvider).value;
    if (manual != null) return manual;
    final deck = ref.read(outfitDeckProvider).value;
    if (deck == null || deck.isEmpty) return null;
    final i = _index.clamp(0, deck.length - 1);
    return OutfitView.fromRecommendation(deck[i]);
  }

  Future<void> _toggleLock() async {
    if (_busy) return;
    final locked = ref.read(outfitLockProvider).value;
    if (locked != null) {
      await _unlock();
    } else {
      await _lock();
    }
  }

  Future<void> _lock() async {
    if (_busy) return;
    final view = _displayedView();
    if (view == null) return;
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      final now = ref.read(outfitClockProvider)();
      await ref.read(outfitRepositoryProvider).saveLock(day: now, view: view);
      final _ = await ref.refresh(outfitLockProvider.future);
      ref.invalidate(outfitDeckProvider);
      ref.invalidate(outfitProvider);
      ref.invalidate(todayOutfitProvider);
      // 锁定成功：一次轻震（与状态切换同帧；失败不震）。
      HapticFeedback.lightImpact();
    } catch (_) {
      if (mounted) _snack('锁定没成功，请再试一次', tone: AppSnackTone.danger);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _unlock() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      final now = ref.read(outfitClockProvider)();
      final repo = ref.read(outfitRepositoryProvider);
      await repo.clearLock(now);
      // 解锁回到与未锁定完全相同的 recompute 入口：推荐覆盖手动、第 1 套。
      await repo.clearManual(now);
      final _ = await ref.refresh(outfitLockProvider.future);
      ref.invalidate(manualOutfitProvider);
      ref.invalidate(outfitProvider);
      final _ = await ref.refresh(outfitDeckProvider.future);
      ref.invalidate(todayOutfitProvider);
      // 解锁成功：一次轻震（与状态切换同帧；失败不震）。
      HapticFeedback.lightImpact();
      if (mounted) {
        setState(() {
          _index = 0;
          _manualBaseIndex = 0;
        });
      }
    } catch (_) {
      if (mounted) _snack('解锁没成功，请再试一次', tone: AppSnackTone.danger);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shuffle() async {
    if (_busy) return;
    final locked = ref.read(outfitLockProvider).value;
    if (locked != null) {
      _showLockedHint();
      return;
    }
    final deck =
        ref.read(outfitDeckProvider).value ?? const <OutfitRecommendation>[];
    final manual = ref.read(manualOutfitProvider).value;

    // 手动方案下按「换一套」= 明确覆盖手动结果，回到推荐并提示。
    if (manual != null) {
      if (deck.isEmpty) return;
      final nextIndex = _nextDeckIndexForManual(manual, deck);
      final rec = deck[nextIndex];
      setState(() {
        _busy = true;
        _notice = null;
      });
      try {
        final now = ref.read(outfitClockProvider)();
        final city = await ref.read(defaultCityProvider.future);
        await ref
            .read(outfitRepositoryProvider)
            .saveToday(
              rec: rec,
              day: now,
              cityName: city?.name ?? '',
              cityId: city?.id,
            );
        final _ = await ref.refresh(manualOutfitProvider.future);
        ref.invalidate(todayOutfitProvider);
        if (mounted) {
          setState(() {
            _index = nextIndex;
            _notice = '已换回推荐搭配，手动调整已覆盖';
          });
        }
      } catch (_) {
        if (mounted) _snack('换一套没成功，请再试一次', tone: AppSnackTone.danger);
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      return;
    }

    if (deck.length < 2) return;
    setState(() {
      _index = (_index + 1) % deck.length;
      _notice = null;
    });
  }

  /// 手动那套之后按「换一套」：优先跳到与手动件不同的下一套推荐。
  int _nextDeckIndexForManual(
    OutfitView manual,
    List<OutfitRecommendation> deck,
  ) {
    final manualIds = manual.parts
        .where(
          (p) =>
              p.slot != OutfitPartSlot.shoe &&
              p.slot != OutfitPartSlot.head &&
              p.slot != OutfitPartSlot.accessory,
        )
        .map((p) => p.id)
        .toSet();
    for (var step = 1; step <= deck.length; step++) {
      final idx = (_manualBaseIndex + step) % deck.length;
      final ids = deck[idx].solution.garments.map((g) => g.id).toSet();
      if (ids.length != manualIds.length || !ids.containsAll(manualIds)) {
        return idx;
      }
    }
    return (_manualBaseIndex + 1) % deck.length;
  }

  /// R22：打开试衣间（双栏拖拽换装）。
  ///
  /// 入口一：穿搭卡「换装」按钮（不带定位）；入口二：长按模型任一部位
  /// （[focusPart] 带入定位到该部位/层）。试衣间内部自己保存手动方案并
  /// invalidate `manualOutfitProvider` / `todayOutfitProvider`，返回后首页
  /// 直接读最新手动套。
  Future<void> _openFittingRoom({OutfitPartView? focusPart}) async {
    if (_busy) return;
    if (ref.read(outfitLockProvider).value != null) {
      _showLockedHint();
      return;
    }
    final view = _displayedView();
    if (view == null) return;
    final wasManual = ref.read(manualOutfitProvider).value != null;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FittingRoomPage(
          initialView: view,
          focusPart: focusPart,
          focusSlot: focusPart?.slot,
        ),
      ),
    );
    if (!mounted) return;
    if (!wasManual) {
      // 从推荐套进试衣间、换装后成了手动套：记住基准套，「换一套」从它往后翻。
      final nowManual = ref.read(manualOutfitProvider).value != null;
      if (nowManual) _manualBaseIndex = _index;
    }
    setState(() => _notice = null);
  }

  void _showLockedHint() {
    _snack('已锁定，解锁后才能换一套、反馈或换装');
  }

  void _snack(String message, {AppSnackTone tone = AppSnackTone.neutral}) {
    AppSnackBar.show(context, message, tone: tone, replaceCurrent: true);
  }

  void _openWardrobe() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const WardrobePage()));
  }
}

class _OutfitFeedbackBar extends ConsumerWidget {
  const _OutfitFeedbackBar({
    required this.view,
    this.rec,
    this.manual = false,
    required this.locked,
  });

  final OutfitView view;
  final OutfitRecommendation? rec;
  final bool manual;
  final bool locked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final now = ref.watch(outfitClockProvider)();
    final todayKey = outfitDateKey(now);
    // 提示条只显示「同日同城」的反馈：跨天/换城市后旧数值不显示（R26 批复补充 2）。
    // defaultCityProvider 还在加载（或没有城市）时 `.value` 为 null。
    final cityId = ref.watch(defaultCityProvider).value?.id;
    final vote = ref.watch(outfitFeedbackProvider);
    final key = manual
        ? outfitViewVoteKey(view)
        : (rec == null ? null : outfitVoteKey(rec!));
    // R26：冷/热反馈会立刻按新偏置重算，推荐套的 key 随之改变（可能换一套），
    // 但「已记下 + 数值」提示应持续显示最新一次校准结果（同日同城、同模式）；
    // 「正好」state=null 永不显示；手动/自动互不串（vote.manual 与当前模式
    // 一致才回退显示）；跨天/换城（vote.dayKey/cityId 与当前不一致）不显示；
    // 锁定视图没有 key，自动隐藏。
    final mine =
        vote != null &&
        key != null &&
        vote.dayKey == todayKey &&
        vote.cityId == cityId &&
        (vote.key == key ||
            (vote.calibration != null && vote.manual == manual));

    return Column(
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('这身怎么样？', style: theme.textTheme.bodySmall),
            for (final f in const [
              Feedback.slightlyCold,
              Feedback.justRight,
              Feedback.slightlyHot,
            ])
              ActionChip(
                key: Key('outfit-feedback-${f.name}'),
                label: Text(_feedbackLabel(f)),
                labelStyle: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: locked
                      ? theme.colorScheme.onSurfaceVariant
                      : theme.colorScheme.onSurface,
                ),
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                labelPadding: const EdgeInsets.symmetric(horizontal: 2),
                onPressed: locked ? null : () => _submit(ref, f),
              ),
            TextButton.icon(
              key: const Key('outfit-feedback-reset'),
              onPressed: () => _confirmReset(context, ref),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                minimumSize: const Size(0, AppSizes.touchTarget),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                foregroundColor: theme.colorScheme.onSurfaceVariant,
              ),
              icon: const Icon(PhosphorRegular.arrowCounterClockwise, size: 16),
              label: const Text('重置校准'),
            ),
          ],
        ),
        if (locked)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: AppReveal(
              child: Text(
                '已锁定，解锁后可反馈',
                key: const Key('outfit-feedback-locked-hint'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ),
        if (mine)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: AppReveal(
              child: Text(
                _feedbackResultText(vote),
                key: const Key('outfit-feedback-result'),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// 带符号两位小数（clo）：正/零用 `+`，负用 `-`；避免 `-0.00`。
  String _signedClo(double v) {
    final fixed = v.toStringAsFixed(2);
    if (fixed == '-0.00' || fixed == '0.00') return '+0.00';
    return v < 0 ? fixed : '+$fixed';
  }

  /// 反馈结果提示：本次实际生效增量 + 该温度段累计偏置（到上限时标注）。
  ///
  /// 自动套：`已记下：有点冷 · 需求偏置 +0.03 clo（本温度段累计 +0.06 clo），已按新偏置重算`
  /// 手动套：`已记下：有点冷 · 需求偏置 +0.03 clo（本温度段累计 +0.06 clo），不改当前手动搭配，会用于之后推荐校准`
  String _feedbackResultText(FeedbackVote vote) {
    final label = _feedbackLabel(vote.feedback);
    final cal = vote.calibration;
    final detail = cal == null
        ? ''
        : ' · 需求偏置 ${_signedClo(cal.delta)} clo'
            '（本温度段累计 ${_signedClo(cal.after)} clo'
            '${cal.after.abs() >= OutfitRepository.maxBias - 1e-9 ? '，已达上限' : ''}）';
    return vote.manual
        ? '已记下：$label$detail，不改当前手动搭配，会用于之后推荐校准'
        : '已记下：$label$detail，已按新偏置重算';
  }

  /// 「重置校准」确认：取消无副作用；确认清库、清提示并按默认算法重算推荐。
  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('重置校准？'),
        content: const Text('把已累积的体感校准（全部温度段偏置与样本数）清零，之后推荐按默认算法'),
        actions: [
          TextButton(
            key: const Key('outfit-feedback-reset-cancel'),
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            key: const Key('outfit-feedback-reset-confirm'),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('重置'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await ref.read(outfitFeedbackProvider.notifier).resetCalibration();
    if (!context.mounted) return;
    AppSnackBar.show(context, '已重置校准', replaceCurrent: true);
  }

  Future<void> _submit(WidgetRef ref, Feedback feedback) async {
    if (locked) return;
    // 反馈 chip：一次选择感轻震（每语义一次）。
    HapticFeedback.selectionClick();
    if (manual) {
      await ref
          .read(outfitFeedbackProvider.notifier)
          .submitManual(view: view, feedback: feedback);
    } else if (rec != null) {
      await ref
          .read(outfitFeedbackProvider.notifier)
          .submit(rec: rec!, feedback: feedback);
    }
  }

  String _feedbackLabel(Feedback f) => switch (f) {
    Feedback.veryCold => '很冷',
    Feedback.slightlyCold => '有点冷',
    Feedback.justRight => '正好',
    Feedback.slightlyHot => '有点热',
    Feedback.veryHot => '很热',
  };
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard({this.height = 180});

  final double height;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: EdgeInsets.zero,
    child: SizedBox(
      height: height,
      child: const Center(child: CircularProgressIndicator()),
    ),
  );
}
