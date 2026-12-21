import 'package:material_ui/material_ui.dart';

import '../../../domain/outfit_candidates.dart';
import '../../../domain/outfit_view.dart';

/// 「上身换装」面板：长按模型上身任一部件后弹出。
///
/// 分「外层」「内层」两组，按当前占用槽位全列同槽位可穿备选：
/// - 外层：`upperOuter` → `upperShell`；
/// - 内层：`upperInner` → `upperMid`；
/// - 没有占用的层给中文空提示，不增删层。
///
/// 面板只负责展示 + 拖出 [OutfitCandidate]：候选拖到模型上由
/// `OutfitMannequin` 的同层热区接收，再交给外层状态按候选所属槽位替换。
///
/// 候选 key 约定（R17 既有测试依赖外层 key）：
/// - 外层候选：`outfit-candidate-${part.id}`（外层两槽位角色互斥，不会重复）；
/// - 内层候选：`outfit-candidate-inner-${part.id}`（`upperInner`）、
///   `outfit-candidate-mid-${part.id}`（`upperMid`）；同一件长袖可能同时是
///   两个槽位的候选，必须按槽位区分 key。
class UpperCandidateTray extends StatelessWidget {
  const UpperCandidateTray({
    super.key,
    required this.current,
    required this.outerGroups,
    required this.innerGroups,
    required this.loading,
    required this.onClose,
    this.highlightPartId,
  });

  /// 当前展示的这套：用来判断某层是否真的没有占用槽位。
  final OutfitView current;

  /// 外层（`upperOuter`、`upperShell`）按占用槽位分组的候选。
  final List<UpperSlotCandidates> outerGroups;

  /// 内层（`upperInner`、`upperMid`）按占用槽位分组的候选。
  final List<UpperSlotCandidates> innerGroups;

  final bool loading;

  /// 关闭面板（恢复普通卡）。
  final VoidCallback onClose;

  /// 长按打开面板的那件：高亮它所在的行。
  final String? highlightPartId;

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
                  '上身换装',
                  key: const Key('outfit-candidate-title'),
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
          Text('按住备选拖到模型对应层；松手别处不变', style: theme.textTheme.bodySmall),
          Text('内层候选拖到内层区、外层候选拖到外层区', style: theme.textTheme.bodySmall),
          Text('长按模型上身任一部件的同一面板', style: theme.textTheme.bodySmall),
          const SizedBox(height: 6),
          if (loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else ...[
            _layerSection(
              context,
              outer: true,
              label: '外层',
              groupKey: const Key('outfit-candidate-group-outer'),
              emptyKey: const Key('outfit-candidates-empty-outer'),
              groups: outerGroups,
            ),
            const SizedBox(height: 6),
            _layerSection(
              context,
              outer: false,
              label: '内层',
              groupKey: const Key('outfit-candidate-group-inner'),
              emptyKey: const Key('outfit-candidates-empty-inner'),
              groups: innerGroups,
            ),
          ],
        ],
      ),
    );
  }

  /// 一层：组标题 + 该层每个占用槽位一行（或整层空提示）。
  Widget _layerSection(
    BuildContext context, {
    required bool outer,
    required String label,
    required Key groupKey,
    required Key emptyKey,
    required List<UpperSlotCandidates> groups,
  }) {
    final theme = Theme.of(context);
    final occupied = upperLayerSlots(
      outer ? OutfitUpperLayer.outer : OutfitUpperLayer.inner,
    ).any((slot) => current.partsInSlot(slot).isNotEmpty);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          key: groupKey,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 4),
        if (!occupied)
          Text(
            outer ? '当前没有穿外层（不增删层）' : '当前没有穿内层（不增删层）',
            key: emptyKey,
            style: theme.textTheme.bodySmall,
          )
        else if (groups.isEmpty)
          Text(
            '没有可换的$label备选（清洗中、晾晒中的不列出）',
            key: emptyKey,
            style: theme.textTheme.bodySmall,
          )
        else
          for (final group in groups) _slotRow(context, group),
      ],
    );
  }

  /// 一个占用槽位：精确文本「替换{槽位}：{当前件}」+ 该槽位候选 Wrap。
  Widget _slotRow(BuildContext context, UpperSlotCandidates group) {
    final theme = Theme.of(context);
    final target = group.target;
    final highlighted = target.id == highlightPartId;
    return Padding(
      key: Key('outfit-candidate-row-${target.id}'),
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '替换${outfitPartSlotLabel(target.slot)}：${target.name}',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: highlighted ? FontWeight.w700 : FontWeight.w500,
              color: highlighted ? theme.colorScheme.primary : null,
            ),
          ),
          const SizedBox(height: 4),
          if (group.candidates.isEmpty)
            Text(
              '没有可换的${outfitPartSlotLabel(target.slot)}备选'
              '（清洗中、晾晒中的不列出）',
              key: Key('outfit-candidates-empty-${target.slot.name}'),
              style: theme.textTheme.bodySmall,
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final c in group.candidates)
                  Draggable<OutfitCandidate>(
                    key: _candidateKey(c),
                    data: c,
                    feedback: _UpperCandidateDragFeedback(part: c.part),
                    childWhenDragging: Opacity(
                      opacity: 0.35,
                      child: _UpperCandidateChip(part: c.part),
                    ),
                    child: _UpperCandidateChip(part: c.part),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// 候选 key：外层沿用 R17 的 `outfit-candidate-${id}`；内层按槽位区分。
Key _candidateKey(OutfitCandidate c) => switch (c.part.slot) {
  OutfitPartSlot.upperInner => Key('outfit-candidate-inner-${c.part.id}'),
  OutfitPartSlot.upperMid => Key('outfit-candidate-mid-${c.part.id}'),
  _ => Key('outfit-candidate-${c.part.id}'),
};

class _UpperCandidateChip extends StatelessWidget {
  const _UpperCandidateChip({required this.part});

  final OutfitPartView part;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final slotLabel = outfitPartSlotLabel(part.slot);
    return Semantics(
      label: '$slotLabel备选：${part.name}',
      button: true,
      child: Container(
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
            const SizedBox(width: 4),
            Text(
              slotLabel,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpperCandidateDragFeedback extends StatelessWidget {
  const _UpperCandidateDragFeedback({required this.part});

  final OutfitPartView part;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final layer = upperLayerOf(part.slot);
    final layerLabel = layer == OutfitUpperLayer.inner ? '内层' : '外层';
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: theme.colorScheme.primary,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          '${part.name} → 拖到模型$layerLabel区对应部位',
          style: TextStyle(
            color: theme.colorScheme.onPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
