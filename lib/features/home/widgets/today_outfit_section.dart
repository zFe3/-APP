import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// Flutter 自带同名 Feedback（触感反馈），这里说的是穿衣反馈，藏掉前者的。
import 'package:material_ui/material_ui.dart' hide Feedback;

import '../../../app/design_tokens.dart';
import '../../../app/providers.dart';
import '../../../app/widgets/app_widgets.dart';
import '../../../core/constants/enums.dart';
import '../../../data/repositories/wardrobe_repository.dart';
import '../../../domain/laundry.dart';
import '../../../domain/outfit_candidates.dart';
import '../../../domain/outfit_service.dart';
import '../../../domain/outfit_view.dart';
import '../../wardrobe/wardrobe_page.dart';
import 'outfit_card.dart';
import 'upper_outfit_candidates.dart';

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
  String? _candidateTargetId;
  bool _candidateLoading = false;
  List<OutfitCandidate> _candidates = const [];
  // 上身换装面板：长按上身任一部件时，同时列出外层/内层两组候选。
  bool _upperPanel = false;
  List<UpperSlotCandidates> _upperOuterGroups = const [];
  List<UpperSlotCandidates> _upperInnerGroups = const [];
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
          badgeFor: badgeFor,
          onPartLongPress: (_) => _showLockedHint(),
          highlightPartId: null,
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
    final editor = _buildEditor(view);
    final targetExists =
        _candidateTargetId != null &&
        view.partById(_candidateTargetId!) != null;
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
          onPartLongPress: (part) => _openCandidates(part, view),
          onCandidateAccepted: _onCandidateAccepted,
          highlightPartId: targetExists ? _candidateTargetId : null,
          editor: targetExists ? editor : null,
          notice: _notice,
          showLaundryHint: deck.isNotEmpty,
        ),
        const SizedBox(height: 10),
        _OutfitFeedbackBar(view: view, rec: rec, manual: manual, locked: false),
      ],
    );
  }

  Widget? _buildEditor(OutfitView view) {
    final id = _candidateTargetId;
    if (id == null) return null;
    final target = view.partById(id);
    if (target == null) return null;
    if (_upperPanel) {
      return UpperCandidateTray(
        current: view,
        outerGroups: _upperOuterGroups,
        innerGroups: _upperInnerGroups,
        loading: _candidateLoading,
        highlightPartId: id,
        onClose: _closeCandidates,
      );
    }
    return _CandidateTray(
      target: target,
      candidates: _candidates,
      loading: _candidateLoading,
      onClose: _closeCandidates,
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
      _resetCandidates();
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
      _resetCandidates();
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
        _resetCandidates();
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
      _resetCandidates();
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

  Future<void> _openCandidates(
    OutfitPartView target,
    OutfitView current,
  ) async {
    if (_busy) return;
    if (ref.read(outfitLockProvider).value != null) {
      _showLockedHint();
      return;
    }
    final upper = isUpperLayerSlot(target.slot);
    setState(() {
      _candidateTargetId = target.id;
      _candidateLoading = true;
      _candidates = const [];
      _upperPanel = upper;
      _upperOuterGroups = const [];
      _upperInnerGroups = const [];
      _notice = null;
    });
    try {
      if (upper) {
        // 上身换装：长按外层或内层任一部件，都同时列出外层、内层两组。
        // 备选只来自「可穿」列表：清洗中/晾晒中已在 rows() 中排除。
        final rows = await ref.read(wardrobeRowsProvider.future);
        if (!mounted || _candidateTargetId != target.id || !_upperPanel) {
          return;
        }
        if (ref.read(outfitLockProvider).value != null) {
          setState(_resetCandidates);
          return;
        }
        final wardrobe = rows.map(clothingToDomain).toList();
        final outer = upperLayerCandidates(
          current: current,
          wardrobe: wardrobe,
          outer: true,
        );
        final inner = upperLayerCandidates(
          current: current,
          wardrobe: wardrobe,
          outer: false,
        );
        if (!mounted || _candidateTargetId != target.id || !_upperPanel) {
          return;
        }
        setState(() {
          _candidateLoading = false;
          _upperOuterGroups = outer;
          _upperInnerGroups = inner;
        });
        return;
      }

      final rows = await ref.read(wardrobeRowsProvider.future);
      final shoes = await ref.read(shoeRowsProvider.future);
      if (!mounted || _candidateTargetId != target.id) return;
      if (ref.read(outfitLockProvider).value != null) {
        setState(() {
          _candidateTargetId = null;
          _candidateLoading = false;
        });
        return;
      }
      // 备选只来自「可穿」列表：清洗中/晾晒中已在 rows()/shoeRows() 中排除。
      final list = candidatesForPart(
        target: target,
        current: current,
        wardrobe: rows.map(clothingToDomain).toList(),
        shoes: shoes.map(shoeToDomain).toList(),
      );
      if (!mounted || _candidateTargetId != target.id) return;
      setState(() {
        _candidateLoading = false;
        _candidates = list;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _candidateLoading = false;
          _candidates = const [];
          // 上身面板加载失败时直接收起，避免把「没加载出来」误显示成「没有可换的」。
          if (_upperPanel) _resetCandidates();
        });
        _snack('备选加载失败，请再试一次', tone: AppSnackTone.danger);
      }
    }
  }

  /// 收起备选面板并清掉候选状态（锁定/换一套/替换成功时也走这里）。
  void _resetCandidates() {
    _candidateTargetId = null;
    _candidates = const [];
    _candidateLoading = false;
    _upperPanel = false;
    _upperOuterGroups = const [];
    _upperInnerGroups = const [];
  }

  void _closeCandidates() {
    setState(_resetCandidates);
  }

  Future<void> _onCandidateAccepted(
    OutfitPartView target,
    OutfitCandidate candidate,
  ) async {
    if (_busy) return;
    if (ref.read(outfitLockProvider).value != null) {
      _showLockedHint();
      return;
    }
    final current = _displayedView();
    if (current == null) return;
    // 落点与候选所属件都必须在当前这套里；否则是过期界面，忽略。
    if (current.partById(target.id) == null) return;
    final candidateTarget = current.partById(candidate.targetPartId);
    if (candidateTarget == null) return;
    // 替换件必须与候选所属槽位一致，否则 replaceTarget 也不会生效。
    if (candidateTarget.slot != candidate.part.slot) return;
    // 非上身只认同一件；上身允许拖到同层任一部位，替换候选所属槽位
    // （candidate.targetPartId），而不是落点槽位。
    if (candidate.targetPartId != target.id &&
        !sameUpperLayer(target.slot, candidate.part.slot)) {
      return;
    }
    final next = current.replaceTarget(
      targetPartId: candidate.targetPartId,
      replacement: candidate.part,
    );
    if (identical(next, current)) return;

    setState(() {
      _busy = true;
      _resetCandidates();
      _notice = null;
    });
    try {
      final now = ref.read(outfitClockProvider)();
      final city = await ref.read(defaultCityProvider.future);
      await ref
          .read(outfitRepositoryProvider)
          .saveManualOutfit(
            view: next,
            day: now,
            cityName: city?.name ?? '',
            cityId: city?.id,
          );
      _manualBaseIndex = _index;
      // 重读后再展示，避免旧推荐闪一下。
      final _ = await ref.refresh(manualOutfitProvider.future);
      ref.invalidate(todayOutfitProvider);
      // 拖拽替换成功：一次中震（每语义一次）。
      HapticFeedback.mediumImpact();
    } catch (_) {
      if (mounted) _snack('替换没成功，请再试一次', tone: AppSnackTone.danger);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showLockedHint() {
    _snack('已锁定，解锁后才能换一套、反馈或替换');
  }

  void _snack(String message, {AppSnackTone tone = AppSnackTone.neutral}) {
    AppSnackBar.show(context, message, tone: tone, replaceCurrent: true);
  }

  void _openWardrobe() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const WardrobePage()));
  }
}

class _CandidateTray extends StatelessWidget {
  const _CandidateTray({
    required this.target,
    required this.candidates,
    required this.loading,
    required this.onClose,
  });

  final OutfitPartView target;
  final List<OutfitCandidate> candidates;
  final bool loading;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      key: const Key('outfit-candidate-tray'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '替换${outfitPartSlotLabel(target.slot)}：${target.name}',
                  style: theme.textTheme.labelLarge,
                ),
              ),
              IconButton(
                key: const Key('outfit-candidate-close'),
                tooltip: '收起备选',
                visualDensity: VisualDensity.compact,
                onPressed: onClose,
                icon: const Icon(Icons.close, size: 18),
              ),
            ],
          ),
          if (loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else if (candidates.isEmpty)
            Text(
              '衣柜里没有其他可穿的${outfitPartSlotLabel(target.slot)}备选'
              '（清洗中、晾晒中的不列出）',
              key: const Key('outfit-candidates-empty'),
              style: theme.textTheme.bodySmall,
            )
          else ...[
            Text('按住备选拖到模型对应部位；松手在别处不变', style: theme.textTheme.bodySmall),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final c in candidates)
                  Draggable<OutfitCandidate>(
                    key: Key('outfit-candidate-${c.part.id}'),
                    data: c,
                    feedback: _CandidateDragFeedback(name: c.part.name),
                    childWhenDragging: Opacity(
                      opacity: 0.35,
                      child: _CandidateChip(part: c.part),
                    ),
                    child: _CandidateChip(part: c.part),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CandidateChip extends StatelessWidget {
  const _CandidateChip({required this.part});

  final OutfitPartView part;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.drag_indicator,
            size: 14,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 4),
          Text(part.name, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _CandidateDragFeedback extends StatelessWidget {
  const _CandidateDragFeedback({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: theme.colorScheme.primary,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          '$name → 拖到模型对应部位',
          style: TextStyle(
            color: theme.colorScheme.onPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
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
    final vote = ref.watch(outfitFeedbackProvider);
    final key = manual
        ? outfitViewVoteKey(view)
        : (rec == null ? null : outfitVoteKey(rec!));
    final mine = vote != null && key != null && vote.key == key;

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
                manual
                    ? '已记下：${_feedbackLabel(vote.feedback)}，会用于之后推荐校准'
                    : '已记下：${_feedbackLabel(vote.feedback)}，按这个重新算了一版',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ),
      ],
    );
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
