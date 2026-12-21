import 'package:material_ui/material_ui.dart';

import '../../../core/constants/enums.dart';
import '../../../domain/laundry.dart';
import '../../../domain/outfit_view.dart';
import 'outfit_mannequin.dart';
import 'weather_now_row.dart';

/// 今日穿搭卡：标题行（含锁定按钮）+ 人体模型 + 明细/提示 + 操作行。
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
    this.onCandidateAccepted,
    this.highlightPartId,
    this.editor,
    this.notice,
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
  final ValueChanged<OutfitPartView>? onPartLongPress;
  final void Function(OutfitPartView target, OutfitCandidate candidate)?
  onCandidateAccepted;
  final String? highlightPartId;

  /// 长按部位后出现的备选面板（由外层构建，放在模型下方）。
  final Widget? editor;

  /// 「换一套已覆盖手动调整」这类非阻塞提示。
  final String? notice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('今天穿什么', style: theme.textTheme.titleMedium),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    view.fitLabel,
                    style: TextStyle(
                      fontSize: 11,
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
                if (onToggleLock != null) ...[
                  const SizedBox(width: 4),
                  TextButton.icon(
                    key: const Key('outfit-lock-button'),
                    onPressed: busy ? null : onToggleLock,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: Icon(locked ? Icons.lock : Icons.lock_open, size: 18),
                    label: Text(
                      locked ? '已锁定' : '锁定',
                      key: const Key('outfit-lock-status'),
                    ),
                  ),
                ],
              ],
            ),
            if (locked)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lock_outline,
                      size: 14,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '已锁定：解锁后可换一套、反馈和替换',
                        key: const Key('outfit-locked-hint'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            if (view.weatherNow != null) ...[
              WeatherNowRow(
                key: const Key('outfit-weather-now'),
                now: view.weatherNow!,
              ),
              const SizedBox(height: 8),
            ],
            Center(
              child: OutfitMannequin(
                view: view,
                badgeFor: badgeFor,
                onPartLongPress: onPartLongPress,
                onCandidateAccepted: onCandidateAccepted,
                highlightPartId: highlightPartId,
                locked: locked,
              ),
            ),
            if (editor != null) ...[const SizedBox(height: 6), editor!],
            if (view.manualHint != null) ...[
              const SizedBox(height: 10),
              _Banner(
                key: const Key('outfit-manual-hint'),
                lines: [view.manualHint!],
                icon: Icons.info_outline,
                emphasize: false,
              ),
            ],
            if (notice != null) ...[
              const SizedBox(height: 8),
              _Banner(
                key: const Key('outfit-notice'),
                lines: [notice!],
                icon: Icons.swap_horiz,
                emphasize: false,
              ),
            ],
            const SizedBox(height: 10),
            _Line(
              label: '上身',
              value: _WornParts(parts: upperParts, badgeFor: badgeFor),
              icon: Icons.checkroom,
            ),
            if (outerParts.isNotEmpty)
              _Line(
                label: '外层',
                value: _WornParts(parts: outerParts, badgeFor: badgeFor),
                icon: Icons.ac_unit,
              ),
            // 连体衣自带下摆，没有下装那一行
            if (lowerParts.isNotEmpty)
              _Line(
                label: '下装',
                value: _WornParts(parts: lowerParts, badgeFor: badgeFor),
                icon: Icons.accessibility_new,
              ),
            _Line(
              label: '鞋',
              value: shoe == null
                  ? Text('—', style: theme.textTheme.bodyMedium)
                  : _WornParts(parts: [shoe], badgeFor: badgeFor),
              icon: Icons.do_not_step_outlined,
            ),
            if (accessoryParts.isNotEmpty)
              _Line(
                label: '配件',
                value: _WornParts(
                  parts: accessoryParts,
                  badgeFor: badgeFor,
                  note: '（参与保暖计算）',
                ),
                icon: Icons.watch,
              ),
            if (optionalParts.isNotEmpty)
              _Line(
                label: '可选',
                value: _WornParts(
                  parts: optionalParts,
                  badgeFor: badgeFor,
                  note: '（不影响保暖，按需自取）',
                ),
                icon: Icons.lightbulb_outline,
              ),
            const SizedBox(height: 12),
            if (view.zoneLine != null)
              Text(view.zoneLine!, style: theme.textTheme.bodySmall),
            if (view.hasWeather)
              Text(
                '风级 ${view.windScale} · 降水 ${view.precipProb.toStringAsFixed(0)}%'
                '${view.isPe ? " · 体育课（${view.peVenue == PeVenue.indoor.name ? "馆内" : "室外"}）" : ""}',
                style: theme.textTheme.bodySmall,
              ),
            if (view.hasWeather && view.showFeels) ...[
              const SizedBox(height: 4),
              Text(
                '早上 ${view.morningFeels?.toStringAsFixed(0) ?? "—"}℃'
                ' · 中午 ${view.middayFeels?.toStringAsFixed(0) ?? "—"}℃'
                ' · 傍晚 ${view.eveningFeels?.toStringAsFixed(0) ?? "—"}℃',
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (view.timeline.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                view.isPe ? '体育课穿脱' : '一天里的穿脱',
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: 4),
              for (final p in view.timeline) _PhaseLine(phase: p),
            ],
            if (view.warnings.isNotEmpty) ...[
              const SizedBox(height: 10),
              _Banner(
                lines: view.warnings,
                icon: Icons.info_outline,
                emphasize: true,
              ),
            ],
            if (view.gaps.isNotEmpty) ...[
              const SizedBox(height: 8),
              _Banner(
                lines: view.gaps,
                icon: Icons.inventory_2_outlined,
                emphasize: false,
              ),
            ],
            if (onShuffle != null || onAdjust != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  if (onShuffle != null)
                    TextButton.icon(
                      key: const Key('outfit-shuffle-button'),
                      onPressed: (locked || !shuffleEnabled || busy)
                          ? null
                          : onShuffle,
                      icon: const Icon(Icons.autorenew, size: 18),
                      label: Text(
                        shuffleHint == null ? '换一套' : '换一套 $shuffleHint',
                      ),
                    ),
                  const Spacer(),
                  if (onAdjust != null)
                    TextButton(
                      key: const Key('outfit-adjust-button'),
                      onPressed: onAdjust,
                      child: const Text('调整衣柜'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 还算不出来时的引导卡（衣柜空 / 天气缺）
class OutfitEmptyCard extends StatelessWidget {
  const OutfitEmptyCard({super.key, this.onSetUp, this.reason});

  final VoidCallback? onSetUp;
  final String? reason;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.checkroom,
              size: 32,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 10),
            Text('还不能给出搭配', style: theme.textTheme.titleSmall),
            const SizedBox(height: 6),
            Text(
              reason ?? '衣柜里至少要有一件上身、一件外层、一件下装。',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            if (onSetUp != null) ...[
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: onSetUp,
                child: const Text('去衣柜添加'),
              ),
            ],
          ],
        ),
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
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.timeline,
            size: 14,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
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
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 8),
          SizedBox(
            width: 40,
            child: Text(label, style: theme.textTheme.bodySmall),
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
      spacing: 4,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (var i = 0; i < parts.length; i++) ...[
          if (i > 0) Text('+', style: theme.textTheme.bodySmall),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: draggable ? theme.colorScheme.surfaceContainerHighest : null,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (draggable) ...[
            Icon(
              Icons.drag_indicator,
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
            const SizedBox(width: 4),
            Container(
              key: Key('outfit-badge-$partId'),
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: theme.colorScheme.tertiaryContainer,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                badge!,
                style: TextStyle(
                  fontSize: 10,
                  color: theme.colorScheme.onTertiaryContainer,
                ),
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
              Icons.shopping_basket_outlined,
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

class _Banner extends StatelessWidget {
  const _Banner({
    super.key,
    required this.lines,
    required this.icon,
    required this.emphasize,
  });

  final List<String> lines;
  final IconData icon;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: emphasize
            ? scheme.tertiaryContainer.withValues(alpha: 0.6)
            : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14, color: scheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final l in lines)
                  Text(l, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
