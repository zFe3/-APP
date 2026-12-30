import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// Flutter 自带同名 Feedback（触感反馈），这里说的是穿衣反馈，藏掉前者的。
import 'package:material_ui/material_ui.dart' hide Feedback;

import '../../../app/design_tokens.dart';
import '../../../app/icons/unipage_icons.dart';
import '../../../app/providers.dart';
import '../../../app/shell_tab.dart';
import '../../../app/widgets/app_widgets.dart';
import '../../../core/constants/enums.dart';
import '../../../data/repositories/outfit_repository.dart';
import '../../../domain/outfit_service.dart';
import '../../../domain/outfit_view.dart';
import '../../../domain/weather_condition.dart';
import '../../fitting/fitting_overview_page.dart';
import '../../wardrobe/wardrobe_page.dart';
import 'weather_now_row.dart';

/// 首页「今天穿什么」：Mochi 紧凑卡，只读展示当前套（锁定 > 手动 > 推荐首套）。
///
/// 不再有人体模型 / 锁定按钮 / 换一套 / 脏衣篓 / 调整衣柜；保留：
/// - 真实件名标题 + 其余件名/件数/保暖 clo + 冷热结论徽标 + 「手动」徽标；
/// - 锁定只读态（`outfit-lock-status` / `outfit-locked-hint`）；
/// - R26 反馈分段（有点冷 | 正好 | 有点热）、零写入的「正好」、反馈结果、
///   重置校准（带确认弹窗与「已重置校准」提示）、同日同城/同模式护栏；
/// - `outfit-weather-now` 当前天气行（与天气 hero 同一 now / 同一口径）；
/// - 底部「进入试衣间」（壳层内切 Tab；独立场景回退 push 概览页）。
class TodayOutfitSection extends ConsumerWidget {
  const TodayOutfitSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lockAsync = ref.watch(outfitLockProvider);
    final lockedView = lockAsync.value;
    if (lockedView != null) {
      return _CompactOutfitSection(
        view: lockedView,
        rec: null,
        manual: false,
        locked: true,
      );
    }
    if (lockAsync.isLoading && !lockAsync.hasValue) {
      return const _OutfitLoading();
    }
    if (lockAsync.hasError && !lockAsync.hasValue) {
      return _OutfitError(
        message: '穿搭加载失败',
        onRetry: () => ref.invalidate(outfitLockProvider),
      );
    }

    final manualAsync = ref.watch(manualOutfitProvider);
    final deckAsync = ref.watch(outfitDeckProvider);
    if (manualAsync.isLoading &&
        !manualAsync.hasValue &&
        !manualAsync.hasError) {
      return const _OutfitLoading();
    }
    final manual = manualAsync.value;
    if (manual != null) {
      return _CompactOutfitSection(
        view: manual,
        rec: null,
        manual: true,
        locked: false,
      );
    }

    if (deckAsync.isLoading && !deckAsync.hasValue) {
      return const _OutfitLoading();
    }
    if (deckAsync.hasError && !deckAsync.hasValue) {
      return _OutfitError(
        message: '穿搭计算失败',
        onRetry: () => ref.invalidate(outfitDeckProvider),
      );
    }
    final deck = deckAsync.value ?? const <OutfitRecommendation>[];
    if (deck.isEmpty) {
      return _OutfitEmpty(onAddWardrobe: () => _openWardrobe(context));
    }
    return _CompactOutfitSection(
      view: OutfitView.fromRecommendation(deck.first),
      rec: deck.first,
      manual: false,
      locked: false,
    );
  }
}

void _openWardrobe(BuildContext context) {
  Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const WardrobePage()));
}

/// 分区头：标题「今天穿什么」+ 右侧保暖值（有 rWear 才显示）。
class _OutfitSectionHeader extends StatelessWidget {
  const _OutfitSectionHeader({this.clo});

  final double? clo;

  @override
  Widget build(BuildContext context) {
    final mochi = AppThemeTokens.of(context).mochi;
    return SectionHeader(
      title: '今天穿什么',
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      trailing: clo == null
          ? null
          : Text(
              '保暖 ${clo!.toStringAsFixed(2)} clo',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: mochi.ink2),
            ),
    );
  }
}

class _OutfitLoading extends StatelessWidget {
  const _OutfitLoading();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _OutfitSectionHeader(),
        MochiGroupCard(
          padding: EdgeInsets.zero,
          child: const SizedBox(
            height: 140,
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
      ],
    );
  }
}

class _OutfitError extends StatelessWidget {
  const _OutfitError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _OutfitSectionHeader(),
        MochiGroupCard(
          padding: EdgeInsets.zero,
          child: MochiErrorState(
            title: message,
            message: '请稍后重试',
            icon: UnipageIcons.warning,
            compact: true,
            onRetry: onRetry,
          ),
        ),
      ],
    );
  }
}

/// 还算不出来时的引导卡（衣柜空 / 全在洗 / 缺天气）：提示去衣橱添加。
class _OutfitEmpty extends StatelessWidget {
  const _OutfitEmpty({required this.onAddWardrobe});

  final VoidCallback onAddWardrobe;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _OutfitSectionHeader(),
        MochiGroupCard(
          padding: EdgeInsets.zero,
          child: EmptyState(
            icon: UnipageIcons.hanger,
            title: '还不能给出搭配',
            message: '衣橱里至少要有一件上身、一件外层、一件下装。',
            compact: true,
            actions: [
              MochiSecondaryButton(
                label: '去衣橱添加',
                icon: UnipageIcons.wardrobe,
                onPressed: onAddWardrobe,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CompactOutfitSection extends ConsumerWidget {
  const _CompactOutfitSection({
    required this.view,
    required this.rec,
    required this.manual,
    required this.locked,
  });

  final OutfitView view;
  final OutfitRecommendation? rec;
  final bool manual;
  final bool locked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;

    final now = ref.watch(outfitClockProvider)();
    final todayKey = outfitDateKey(now);
    // 提示条只显示「同日同城」的反馈：跨天/换城市后旧数值不显示（R26 批复补充 2）。
    // defaultCityProvider 还在加载（或没有城市）时 `.value` 为 null。
    final cityId = ref.watch(defaultCityProvider).value?.id;
    final vote = ref.watch(outfitFeedbackProvider);
    final voteKey = manual
        ? outfitViewVoteKey(view)
        : (rec == null ? null : outfitVoteKey(rec!));
    // R26：冷/热反馈会立刻按新偏置重算，推荐套的 key 随之改变（可能换一套），
    // 但「已记下 + 数值」提示应持续显示最新一次校准结果（同日同城、同模式）；
    // 「正好」state=null 永不显示；手动/自动互不串（vote.manual 与当前模式
    // 一致才回退显示）；跨天/换城（vote.dayKey/cityId 与当前不一致）不显示；
    // 锁定视图没有 key，自动隐藏。
    final mine =
        vote != null &&
        voteKey != null &&
        vote.dayKey == todayKey &&
        vote.cityId == cityId &&
        (vote.key == voteKey ||
            (vote.calibration != null && vote.manual == manual));
    final selectedIndex = mine ? _feedbackIndex(vote.feedback) : 1;

    // 当前天气：与天气 hero 同一 now / 同一 weatherNowOf；无数据不显示。
    WeatherNow? weatherNow;
    final weatherResult = ref.watch(weatherProvider).value;
    if (weatherResult != null && weatherResult.hasData) {
      weatherNow = weatherNowOf(weatherResult.weather!.hours, now);
    }

    // 标题：主要上装（外 → 内，最多 3 件）真实名称；其余件名作副文。
    final titleParts = _mainParts(view);
    final titleIds = <String>{for (final p in titleParts) p.id};
    final remaining = <String>[
      for (final p in view.parts)
        if (!titleIds.contains(p.id)) p.name,
    ];
    final title = titleParts.isEmpty
        ? '今天穿什么'
        : titleParts.map((p) => p.name).join(' + ');
    final rWear = view.rWear;
    final subtitle = remaining.isNotEmpty
        ? remaining.join(' · ')
        : '共 ${view.parts.length} 件'
              '${rWear == null ? '' : ' · 保暖 ${rWear.toStringAsFixed(2)} clo'}';

    final fitLabel = view.fitLabel.trim();
    final showFitBadge = fitLabel.isNotEmpty;
    final showManualBadge = view.isManual;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _OutfitSectionHeader(clo: rWear),
        MochiGroupCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const MochiIconBlock(
                      icon: UnipageIcons.tshirt,
                      tone: MochiIconTone.orange,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: mochi.ink,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: mochi.ink2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (showFitBadge) ...[
                      const SizedBox(width: 8),
                      AppBadge(
                        key: const Key('outfit-fit-badge'),
                        label: fitLabel,
                        tone: _fitTone(fitLabel),
                        icon: _fitIcon(fitLabel),
                      ),
                    ],
                  ],
                ),
              ),
              if (showManualBadge || locked)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                  child: Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (showManualBadge)
                        const AppBadge(
                          key: Key('outfit-manual-badge'),
                          label: kManualBadgeLabel,
                          tone: AppBadgeTone.brand,
                        ),
                      if (locked)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              UnipageIcons.lock,
                              size: 14,
                              color: mochi.primary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '已锁定',
                              key: const Key('outfit-lock-status'),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: mochi.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              if (locked)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
                  child: Text(
                    '已锁定，去试衣间可解锁；解锁后才能反馈',
                    key: const Key('outfit-locked-hint'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: mochi.ink2,
                    ),
                  ),
                ),
              if (weatherNow != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                  child: WeatherNowRow(
                    key: const Key('outfit-weather-now'),
                    now: weatherNow,
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                child: MochiSegmented(
                  labels: const ['有点冷', '正好', '有点热'],
                  selectedIndex: selectedIndex,
                  enabled: !locked,
                  itemKeys: const [
                    Key('outfit-feedback-slightlyCold'),
                    Key('outfit-feedback-justRight'),
                    Key('outfit-feedback-slightlyHot'),
                  ],
                  onChanged: (index) => _submit(ref, index),
                ),
              ),
              if (locked)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
                  child: Text(
                    '已锁定，解锁后可反馈',
                    key: const Key('outfit-feedback-locked-hint'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: mochi.primary,
                    ),
                  ),
                ),
              if (mine)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
                  child: AppReveal(
                    child: Text(
                      _feedbackResultText(vote),
                      key: const Key('outfit-feedback-result'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: mochi.primary,
                      ),
                    ),
                  ),
                ),
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: TextButton.icon(
                    key: const Key('outfit-feedback-reset'),
                    onPressed: () => _confirmReset(context, ref),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      minimumSize: const Size(0, AppSizes.touchTarget),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      foregroundColor: mochi.ink2,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                    ),
                    icon: const Icon(UnipageIcons.reset, size: 16),
                    label: const Text('重置校准'),
                  ),
                ),
              ),
              if (view.manualHint != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                  child: AppReveal(
                    child: MochiNotice(
                      key: const Key('outfit-manual-hint'),
                      text: view.manualHint!,
                      icon: UnipageIcons.info,
                      tone: MochiNoticeTone.warning,
                    ),
                  ),
                ),
              Divider(height: 1, thickness: 1, color: mochi.divider),
              InkWell(
                key: const Key('home-enter-fitting'),
                onTap: () => _enterFitting(context),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppSizes.touchTarget,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        const MochiIconBlock(
                          icon: UnipageIcons.hanger,
                          tone: MochiIconTone.purple,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '进入试衣间',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontSize: 13,
                              color: mochi.primaryText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Icon(
                          UnipageIcons.chevronRight,
                          size: 16,
                          color: mochi.ink3,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _submit(WidgetRef ref, int index) async {
    if (locked) return;
    final feedback = switch (index) {
      0 => Feedback.slightlyCold,
      2 => Feedback.slightlyHot,
      _ => Feedback.justRight,
    };
    // 反馈分段：一次选择感轻震（每语义一次）。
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

  /// 「重置校准」确认：取消无副作用；确认清校准、清提示，并清掉今天的手动
  /// 搭配（回推荐首套）后按默认算法重算。
  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('重置校准？'),
        content: const Text(
          '把已累积的体感校准（全部温度段偏置与样本数）清零，之后推荐按默认算法；今天的手动搭配会清除，回到推荐首套',
        ),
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
    final now = ref.read(outfitClockProvider)();
    await ref.read(outfitRepositoryProvider).clearManual(now);
    ref.invalidate(manualOutfitProvider);
    if (!context.mounted) return;
    AppSnackBar.show(context, '已重置校准', replaceCurrent: true);
  }

  void _enterFitting(BuildContext context) {
    // 壳层内切到试衣间 Tab；独立场景（无壳层）回退到概览页。
    if (openShellTab(context, ShellTab.fitting)) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const FittingOverviewPage()),
    );
  }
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

String _feedbackLabel(Feedback f) => switch (f) {
  Feedback.veryCold => '很冷',
  Feedback.slightlyCold => '有点冷',
  Feedback.justRight => '正好',
  Feedback.slightlyHot => '有点热',
  Feedback.veryHot => '很热',
};

/// 反馈分段选中档：冷 → 0、正好 → 1、热 → 2。
int _feedbackIndex(Feedback feedback) => switch (feedback) {
  Feedback.veryCold || Feedback.slightlyCold => 0,
  Feedback.slightlyHot || Feedback.veryHot => 2,
  Feedback.justRight => 1,
};

/// 主标题件：上装按 外 → 内 取最多 3 件；没有上装时退回其它件。
List<OutfitPartView> _mainParts(OutfitView view) {
  final uppers = <OutfitPartView>[
    ...view.partsInSlot(OutfitPartSlot.upperShell),
    ...view.partsInSlot(OutfitPartSlot.upperOuter),
    ...view.partsInSlot(OutfitPartSlot.upperMid),
    ...view.partsInSlot(OutfitPartSlot.upperInner),
  ];
  final source = uppers.isNotEmpty ? uppers : view.parts;
  return source.take(3).toList(growable: false);
}

/// 适配度徽标语义色：手动=品牌；刚刚好/正好=成功；缺件=危险；偏冷/偏热/薄/厚=警告。
AppBadgeTone _fitTone(String label) {
  if (label == kManualFitLabel || label == kManualBadgeLabel) {
    return AppBadgeTone.brand;
  }
  if (label.contains('刚刚好') || label.contains('正好') || label.contains('合适')) {
    return AppBadgeTone.success;
  }
  if (label.contains('缺')) return AppBadgeTone.danger;
  if (label.contains('偏冷') ||
      label.contains('偏热') ||
      label.contains('薄') ||
      label.contains('厚')) {
    return AppBadgeTone.warning;
  }
  return AppBadgeTone.neutral;
}

IconData _fitIcon(String label) => switch (_fitTone(label)) {
  AppBadgeTone.success => UnipageIcons.checkCircle,
  AppBadgeTone.warning => UnipageIcons.warning,
  AppBadgeTone.danger => UnipageIcons.closeCircle,
  _ => UnipageIcons.info,
};
