import 'package:material_ui/material_ui.dart';

import '../../../core/constants/enums.dart';
import '../../../domain/models.dart';
import '../../../domain/outfit_service.dart';

/// 分部位供给/需求，一行说清"哪块最吃紧"。
/// v1 只有一个全身 R 总和，于是"厚羽绒 + 薄裤子"在卡片上看起来也很正常。
String _zoneLine(ZoneReport z) {
  String one(BodyZone zone) {
    final f = z.byZone(zone);
    if (f == null) return '';
    return '${f.kindLabel} ${f.actual.toStringAsFixed(2)}/${f.needLo.toStringAsFixed(2)}';
  }

  return [BodyZone.torso, BodyZone.arms, BodyZone.legs]
      .map(one)
      .where((s) => s.isNotEmpty)
      .join(' · ');
}

/// 今日穿搭卡。同样是纯展示组件，五种数据状态由上层决定要不要渲染它。
class OutfitCard extends StatelessWidget {
  const OutfitCard({
    super.key,
    required this.rec,
    this.onAdjust,
    this.onShuffle,
    this.shuffleHint,
  });

  final OutfitRecommendation rec;
  final VoidCallback? onAdjust;

  /// 「换一套」：按罚分顺序换到下一套**衣服不一样**的搭配
  final VoidCallback? onShuffle;

  /// 当前是第几套（如 "2/5"），只有一套时不显示按钮
  final String? shuffleHint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = rec.solution;
    final outerLayers = [
      if (s.outer != null) s.outer!.name,
      if (s.shell != null) s.shell!.name,
    ];
    final accessories = s.accessories.map((a) => a.name).toList();
    final optional = s.optionalAccessories.map((a) => a.name).toList();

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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    rec.fitLabel,
                    style: TextStyle(
                      fontSize: 11,
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _Line(
              label: '上身',
              value: [s.base.name, if (s.mid != null) s.mid!.name].join(' + '),
              icon: Icons.checkroom,
            ),
            if (outerLayers.isNotEmpty)
              _Line(
                label: '外层',
                value: outerLayers.join(' + '),
                icon: Icons.ac_unit,
              ),
            // 连体衣自带下摆，没有下装那一行
            if (s.bottom != null || s.bottomInner != null)
              _Line(
                label: '下装',
                value: [
                  if (s.bottomInner != null) s.bottomInner!.name,
                  if (s.bottom != null) s.bottom!.name,
                ].join(' + '),
                icon: Icons.accessibility_new,
              ),
            _Line(
              label: '鞋',
              value: rec.shoes.shoe?.name ?? '—',
              icon: Icons.do_not_step_outlined,
            ),
            if (accessories.isNotEmpty)
              _Line(
                label: '配件',
                value: '${accessories.join(" · ")}（参与保暖计算）',
                icon: Icons.watch,
              ),
            if (optional.isNotEmpty)
              _Line(
                label: '可选',
                value: '${optional.join(" · ")}（不影响保暖，按需自取）',
                icon: Icons.lightbulb_outline,
              ),
            const SizedBox(height: 12),
            if (s.zones != null)
              Text(
                _zoneLine(s.zones!),
                style: theme.textTheme.bodySmall,
              ),
            Text(
              '风级 ${rec.digest.windScale} · 降水 ${rec.digest.precipProb.toStringAsFixed(0)}%'
              '${s.isPe ? " · 体育课（${s.peVenue == PeVenue.indoor ? "馆内" : "室外"}）" : ""}',
              style: theme.textTheme.bodySmall,
            ),
            if (rec.digest.swing >= 2) ...[
              const SizedBox(height: 4),
              Text(
                '早上 ${rec.digest.morningFeels?.toStringAsFixed(0) ?? "—"}℃'
                ' · 中午 ${rec.digest.middayFeels?.toStringAsFixed(0) ?? "—"}℃'
                ' · 傍晚 ${rec.digest.eveningFeels?.toStringAsFixed(0) ?? "—"}℃',
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (rec.timeline.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                s.isPe ? '体育课穿脱' : '一天里的穿脱',
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: 4),
              for (final p in rec.timeline) _PhaseLine(phase: p),
            ],
            if (rec.warnings.isNotEmpty) ...[
              const SizedBox(height: 10),
              _Banner(
                lines: rec.warnings,
                icon: Icons.info_outline,
                emphasize: true,
              ),
            ],
            if (rec.gaps.isNotEmpty) ...[
              const SizedBox(height: 8),
              _Banner(
                lines: rec.gaps,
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
                      onPressed: onShuffle,
                      icon: const Icon(Icons.autorenew, size: 18),
                      label: Text(
                        shuffleHint == null ? '换一套' : '换一套 $shuffleHint',
                      ),
                    ),
                  const Spacer(),
                  if (onAdjust != null)
                    TextButton(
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
            Icon(Icons.checkroom,
                size: 32, color: theme.colorScheme.onSurfaceVariant),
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

  final OutfitPhase phase;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.timeline, size: 14, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${phase.label}：${phase.garmentNames}',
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
  final String value;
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
          Expanded(
            child: Text(value, style: theme.textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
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
