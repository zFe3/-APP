import 'package:material_ui/material_ui.dart';
import '../../../app/icons/phosphor_icons.dart';

import '../../../app/design_tokens.dart';
import '../../../app/widgets/app_widgets.dart';
import '../../../core/constants/enums.dart';
import '../../../domain/laundry.dart';
import '../../../domain/outfit_view.dart';
import '../../laundry/laundry_basket_button.dart';
import 'outfit_mannequin.dart';
import 'weather_now_row.dart';

/// 今日穿搭卡：标题行（适配度 + 锁定）+ 脏衣篓入口 + 人体模型 + 明细/提示 + 操作行。
///
/// 展示数据统一来自 [OutfitView]：算法推荐转成它、锁定快照保存它、手动替换
/// 也在它上面改。因此锁定时“锁住的就是当前看到的这套”。
class OutfitCard extends StatelessWidget {
  const OutfitCard({
    super.key,
    required this.view,
    this.locked = false,
    this.busy = false,
    this.onToggleLock,
    this.onAdjust,
    this.onShuffle,
    this.shuffleHint,
    this.shuffleEnabled = true,
    this.badgeFor,
    this.onPartLongPress,
    this.onOpenFitting,
    this.notice,
    this.showLaundryHint = true,
  });

  final OutfitView view;
  final bool locked;
  final bool busy;
  final VoidCallback? onToggleLock;

  /// 「换一套」：按罚分顺序换到下一套**衣服不一样**的搭配；锁定时禁用。
  final VoidCallback? onShuffle;

  /// 当前是第几套（如 "2/5"），只有一套时不显示按钮
  final String? shuffleHint;
  final bool shuffleEnabled;
  final VoidCallback? onAdjust;

  /// 待洗/晾晒徽标数据源；与人体模型共用同一个回调。
  final String? Function(String partId)? badgeFor;

  /// 长按模型部位：R22 起打开试衣间并带入定位该部位/层。
  final ValueChanged<OutfitPartView>? onPartLongPress;

  /// 「换装」按钮：打开试衣间（双栏拖拽换装）。锁定时传 null（按钮禁用）。
  final VoidCallback? onOpenFitting;

  /// 「换一套已覆盖手动调整」这类非阻塞提示。
  final String? notice;

  /// 是否显示「长按衣服拖进脏衣篓」提示（有可拖的穿搭时才提示；篮子入口始终保留）。
  final bool showLaundryHint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final upperParts = [
      ...view.partsInSlot(OutfitPartSlot.upperInner),
      ...view.partsInSlot(OutfitPartSlot.upperMid),
    ];
    final outerParts = [
      ...view.partsInSlot(OutfitPartSlot.upperOuter),
      ...view.partsInSlot(OutfitPartSlot.upperShell),
    ];
    final lowerParts = [
      ...view.partsInSlot(OutfitPartSlot.lowerInner),
      ...view.partsInSlot(OutfitPartSlot.lowerOuter),
    ];
    final accessoryParts = [
      for (final p in view.parts)
        if ((p.slot == OutfitPartSlot.accessory ||
                p.slot == OutfitPartSlot.head) &&
            !p.isOptional)
          p,
    ];
    final optionalParts = [
      for (final p in view.parts)
        if ((p.slot == OutfitPartSlot.accessory ||
                p.slot == OutfitPartSlot.head) &&
            p.isOptional)
          p,
    ];
    final shoe = view.shoe;
    final shuffleActive = !locked && shuffleEnabled && !busy;
    final fittingActive = !locked && !busy && onOpenFitting != null;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            leading: Icon(
              PhosphorRegular.tShirt,
              size: 20,
              // B 暖签名：穿搭卡头用 secondary（陶土红/暖橘），与主色青绿分工。
              color: scheme.secondary,
            ),
            title: '今天穿什么',
            padding: EdgeInsets.zero,
            trailing: onToggleLock == null
                ? null
                : PressScale(
                    enabled: !busy,
                    child: TextButton.icon(
                      key: const Key('outfit-lock-button'),
                      onPressed: busy ? null : onToggleLock,
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: AppSpacing.xs,
                        ),
                        // 触控目标 ≥ 44（图标 18 + 文案），视觉仍是紧凑文本按钮。
                        minimumSize: const Size(0, AppSizes.touchTarget),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        // 锁定时用暖签名容器底 + 深色字，一眼看出锁定态；解锁恢复文本按钮。
                        // B：锁定/解锁用 secondary（红笔/暖签名），不抢主操作青绿。
                        backgroundColor: locked
                            ? scheme.secondaryContainer
                            : null,
                        foregroundColor: locked
                            ? scheme.onSecondaryContainer
                            : scheme.secondary,
                      ),
                      icon: Icon(
                        locked ? PhosphorFill.lock : PhosphorRegular.lockOpen,
                        size: 18,
                      ),
                      label: AppStateChange(
                        stateKey: locked,
                        child: Text(
                          locked ? '已锁定' : '锁定',
                          key: const Key('outfit-lock-status'),
                        ),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: AppSpacing.sm),
          // 脏衣篓入口紧贴卡头：提示在左、篮子按钮在右；窄屏也放得下。
          Row(
            children: [
              if (showLaundryHint)
                Expanded(
                  child: Text(
                    '长按衣服拖进脏衣篓',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                const Spacer(),
              const LaundryBasketButton(),
            ],
          ),
          if (locked) ...[
            const SizedBox(height: AppSpacing.sm),
            AppReveal(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer.withValues(alpha: 0.7),
                  borderRadius: AppThemeTokens.of(context).radii.smAll,
                ),
                // 锁定态只保留两处锁标记：卡头「已锁定」按钮 + 人形上的锁徽标；
                // 这条提示只留文字和浅底，不再重复锁图标（用户 12-22 小修）。
                child: Text(
                  '已锁定：解锁后可换一套、反馈和换装',
                  key: const Key('outfit-locked-hint'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
          if (view.weatherNow != null || view.fitLabel.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            // 天气行 + 适配徽标同排：窄屏放不下时徽标自动换到下一行（Wrap），
            // 不挤占标题「今天穿什么」的宽度；徽标文案可能是「上身偏薄，建议加一件」。
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (view.weatherNow != null)
                  WeatherNowRow(
                    key: const Key('outfit-weather-now'),
                    now: view.weatherNow!,
                  ),
                if (view.fitLabel.trim().isNotEmpty)
                  AppStateChange(
                    stateKey: view.fitLabel,
                    child: AppBadge(
                      key: const Key('outfit-fit-badge'),
                      label: view.fitLabel,
                      tone: _fitTone(view.fitLabel),
                    ),
                  ),
                // R22：手动方案不再只显示固定「手动搭配」——冷热结论徽标 +
                // 「手动」徽标并排；锁定时快照里 isManual 仍为 true。
                if (view.isManual)
                  AppBadge(
                    key: const Key('outfit-manual-badge'),
                    label: kManualBadgeLabel,
                    tone: AppBadgeTone.brand,
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.xs),
          Center(
            child: OutfitMannequin(
              view: view,
              badgeFor: badgeFor,
              onPartLongPress: onPartLongPress,
              locked: locked,
            ),
          ),
          if (view.manualHint != null) ...[
            const SizedBox(height: AppSpacing.md),
            AppReveal(
              child: _Banner(
                key: const Key('outfit-manual-hint'),
                lines: [view.manualHint!],
                icon: PhosphorRegular.info,
                tone: _BannerTone.warning,
              ),
            ),
          ],
          if (notice != null) ...[
            const SizedBox(height: AppSpacing.sm),
            AppReveal(
              child: _Banner(
                key: const Key('outfit-notice'),
                lines: [notice!],
                icon: PhosphorRegular.arrowsLeftRight,
                tone: _BannerTone.info,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Divider(height: 1, color: scheme.outlineVariant),
          const SizedBox(height: AppSpacing.xs),
          _Line(
            label: '上身',
            value: _WornParts(parts: upperParts, badgeFor: badgeFor),
            icon: PhosphorRegular.tShirt,
          ),
          if (outerParts.isNotEmpty)
            _Line(
              label: '外层',
              value: _WornParts(parts: outerParts, badgeFor: badgeFor),
              icon: PhosphorRegular.coatHanger,
            ),
          // 连体衣自带下摆，没有下装那一行
          if (lowerParts.isNotEmpty)
            _Line(
              label: '下装',
              value: _WornParts(parts: lowerParts, badgeFor: badgeFor),
              icon: PhosphorRegular.pants,
            ),
          _Line(
            label: '鞋',
            value: shoe == null
                ? Text('—', style: theme.textTheme.bodyMedium)
                : _WornParts(parts: [shoe], badgeFor: badgeFor),
            icon: PhosphorRegular.sneaker,
          ),
          if (accessoryParts.isNotEmpty)
            _Line(
              label: '配件',
              value: _WornParts(
                parts: accessoryParts,
                badgeFor: badgeFor,
                note: '（参与保暖计算）',
              ),
              icon: PhosphorRegular.watch,
            ),
          if (optionalParts.isNotEmpty)
            _Line(
              label: '可选',
              value: _WornParts(
                parts: optionalParts,
                badgeFor: badgeFor,
                note: '（不影响保暖，按需自取）',
              ),
              icon: PhosphorRegular.lightbulb,
            ),
          if (view.zoneLine != null || view.hasWeather) ...[
            const SizedBox(height: AppSpacing.sm),
            _MetaBlock(view: view),
          ],
          if (view.timeline.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Icon(PhosphorRegular.clock, size: 16, color: scheme.primary),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  view.isPe ? '体育课穿脱' : '一天里的穿脱',
                  style: theme.textTheme.labelLarge,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final p in view.timeline) _PhaseLine(phase: p),
          ],
          if (view.warnings.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            AppReveal(
              child: _Banner(
                lines: view.warnings,
                icon: PhosphorRegular.info,
                tone: _BannerTone.warning,
              ),
            ),
          ],
          if (view.gaps.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            AppReveal(
              child: _Banner(
                lines: view.gaps,
                icon: PhosphorRegular.tray,
                tone: _BannerTone.neutral,
              ),
            ),
          ],
          if (onShuffle != null || onAdjust != null || onOpenFitting != null) ...[
            const SizedBox(height: AppSpacing.sm),
            // 320 宽下「换一套 + 换装 + 调整衣柜」放不下一行：用 Wrap 换行，
            // 不挤压也不 overflow（R22）。
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                if (onShuffle != null)
                  PressScale(
                    enabled: shuffleActive,
                    child: TextButton.icon(
                      key: const Key('outfit-shuffle-button'),
                      onPressed: shuffleActive ? onShuffle : null,
                      icon: const Icon(PhosphorRegular.arrowsClockwise, size: 18),
                      label: Text(
                        shuffleHint == null ? '换一套' : '换一套 $shuffleHint',
                      ),
                    ),
                  ),
                PressScale(
                  enabled: fittingActive,
                  child: TextButton.icon(
                    key: const Key('outfit-fitting-button'),
                    onPressed: fittingActive ? onOpenFitting : null,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: AppSpacing.xs,
                      ),
                      minimumSize: const Size(0, AppSizes.touchTarget),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(PhosphorRegular.tShirt, size: 18),
                    label: const Text('换装'),
                  ),
                ),
                if (onAdjust != null)
                  PressScale(
                    child: TextButton(
                      key: const Key('outfit-adjust-button'),
                      onPressed: onAdjust,
                      child: const Text('调整衣柜'),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// 适配度徽标语义色：手动=品牌；刚刚好=成功；偏薄/偏厚=警告；其余中性。
AppBadgeTone _fitTone(String label) {
  if (label == kManualFitLabel || label == kManualBadgeLabel) {
    return AppBadgeTone.brand;
  }
  if (label.contains('刚刚好')) return AppBadgeTone.success;
  if (label == '正好') return AppBadgeTone.success;
  if (label.contains('偏冷') ||
      label.contains('偏热') ||
      label.contains('薄') ||
      label.contains('厚')) {
    return AppBadgeTone.warning;
  }
  return AppBadgeTone.neutral;
}

/// 还算不出来时的引导卡（衣柜空 / 天气缺 / 加载失败）。
///
/// 即使穿搭为空，也保留卡头与脏衣篓入口：衣柜为空或全在洗时仍进得去洗衣页。
class OutfitEmptyCard extends StatelessWidget {
  const OutfitEmptyCard({super.key, this.onSetUp, this.reason});

  final VoidCallback? onSetUp;
  final String? reason;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            leading: Icon(
              PhosphorRegular.tShirt,
              size: 20,
              color: scheme.primary,
            ),
            title: '今天穿什么',
            padding: EdgeInsets.zero,
            trailing: const LaundryBasketButton(),
          ),
          EmptyState(
            icon: PhosphorRegular.coatHanger,
            title: '还不能给出搭配',
            message: reason ?? '衣柜里至少要有一件上身、一件外层、一件下装。',
            compact: true,
            padding: const EdgeInsets.only(
              top: AppSpacing.sm,
              bottom: AppSpacing.xs,
            ),
            actions: onSetUp == null
                ? null
                : [
                    PressScale(
                      child: FilledButton.tonal(
                        onPressed: onSetUp,
                        child: const Text('去衣柜添加'),
                      ),
                    ),
                  ],
          ),
        ],
      ),
    );
  }
}

class _MetaBlock extends StatelessWidget {
  const _MetaBlock({required this.view});

  final OutfitView view;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lines = <String>[
      if (view.zoneLine != null) view.zoneLine!,
      if (view.hasWeather)
        '风级 ${view.windScale} · 降水 ${view.precipProb.toStringAsFixed(0)}%'
            '${view.isPe ? " · 体育课（${view.peVenue == PeVenue.indoor.name ? "馆内" : "室外"}）" : ""}',
      if (view.hasWeather && view.showFeels)
        '早上 ${view.morningFeels?.toStringAsFixed(0) ?? "—"}℃'
            ' · 中午 ${view.middayFeels?.toStringAsFixed(0) ?? "—"}℃'
            ' · 傍晚 ${view.eveningFeels?.toStringAsFixed(0) ?? "—"}℃',
    ];
    if (lines.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.sunkenOf(context),
        borderRadius: AppThemeTokens.of(context).radii.smAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < lines.length; i++)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 2),
              child: Text(lines[i], style: theme.textTheme.bodySmall),
            ),
        ],
      ),
    );
  }
}

class _PhaseLine extends StatelessWidget {
  const _PhaseLine({required this.phase});

  final OutfitTimelineView phase;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              PhosphorRegular.listDashes,
              size: 14,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${phase.label}：${phase.garments}',
                  style: theme.textTheme.bodySmall,
                ),
                if (phase.action.isNotEmpty)
                  Text(
                    phase.action,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value, required this.icon});

  final String label;
  final Widget value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              icon,
              size: 16,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          SizedBox(
            width: 36,
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          Expanded(child: value),
        ],
      ),
    );
  }
}

/// 一行里的部件：落库的衣/鞋可长按拖到脏衣篓；内置配件（无数据库行）只展示；
/// 已进脏衣篓的件（带徽标）不再可拖。
class _WornParts extends StatelessWidget {
  const _WornParts({required this.parts, this.badgeFor, this.note});

  final List<OutfitPartView> parts;
  final String? Function(String partId)? badgeFor;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (var i = 0; i < parts.length; i++) ...[
          if (i > 0)
            Text(
              '+',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          _DraggableWornPart(part: parts[i], badgeFor: badgeFor),
        ],
        if (note != null) Text(note!, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

class _DraggableWornPart extends StatelessWidget {
  const _DraggableWornPart({required this.part, this.badgeFor});

  final OutfitPartView part;
  final String? Function(String partId)? badgeFor;

  @override
  Widget build(BuildContext context) {
    final ref = laundryRefFromWornId(part.id, part.name);
    final badge = badgeFor?.call(part.id);
    // 已进篓的件仍留在原位（锁定时），但不再可拖。
    final chip = _PartChip(
      partId: part.id,
      name: part.name,
      draggable: ref != null && badge == null,
      badge: badge,
    );
    if (ref == null || badge != null) return chip;
    return LongPressDraggable<LaundryRef>(
      key: Key('outfit-drag-${ref.kind.name}-${ref.id}'),
      data: ref,
      rootOverlay: true,
      feedback: _DragFeedback(name: part.name),
      childWhenDragging: Opacity(opacity: 0.35, child: chip),
      child: chip,
    );
  }
}

class _PartChip extends StatelessWidget {
  const _PartChip({
    required this.partId,
    required this.name,
    required this.draggable,
    this.badge,
  });

  final String partId;
  final String name;
  final bool draggable;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cleaning = badge == '待洗';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: draggable ? AppColors.sunkenOf(context) : null,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (draggable) ...[
            Icon(
              PhosphorRegular.dotsSixVertical,
              size: 12,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 2),
          ],
          Flexible(
            child: Text(
              name,
              style: theme.textTheme.bodyMedium,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (badge != null) ...[
            const SizedBox(width: AppSpacing.xs),
            AppStateChange(
              stateKey: badge!,
              child: AppBadge(
                key: Key('outfit-badge-$partId'),
                label: badge!,
                tone: cleaning ? AppBadgeTone.danger : AppBadgeTone.brand,
                filled: cleaning,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 拖拽时跟随手指的提示：告诉用户松手会放进脏衣篓。
class _DragFeedback extends StatelessWidget {
  const _DragFeedback({required this.name});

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
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              PhosphorRegular.basket,
              size: 16,
              color: theme.colorScheme.onPrimary,
            ),
            const SizedBox(width: 6),
            Text(
              '$name → 脏衣篓',
              style: TextStyle(
                color: theme.colorScheme.onPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _BannerTone { neutral, info, warning }

class _Banner extends StatelessWidget {
  const _Banner({
    super.key,
    required this.lines,
    required this.icon,
    this.tone = _BannerTone.neutral,
  });

  final List<String> lines;
  final IconData icon;
  final _BannerTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sem = AppSemanticColors.of(context);
    final (bg, fg, border) = switch (tone) {
      _BannerTone.warning => (
        sem.warningContainer,
        sem.onWarningContainer,
        sem.warning.withValues(alpha: 0.35),
      ),
      _BannerTone.info => (
        sem.infoContainer,
        sem.onInfoContainer,
        sem.info.withValues(alpha: 0.35),
      ),
      _BannerTone.neutral => (
        AppColors.sunkenOf(context),
        scheme.onSurfaceVariant,
        scheme.outlineVariant,
      ),
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppThemeTokens.of(context).radii.smAll,
        border: Border.all(color: border, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final l in lines)
                  Text(
                    l,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: fg,
                      height: 1.45,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
