import '../core/constants/enums.dart';
import 'models.dart';
import 'outfit_view.dart';

/// 上身四层归成两组：内层（内搭/连衣裙 + 中层）、外层（薄外套/羽绒 + 外壳）。
///
/// 「上身换装」面板按这两组列出候选：长按上身任一部件，同时看到外层与内层
/// 当前占用槽位的全部可穿备选；拖到同层任一部位就替换候选所属槽位。
enum OutfitUpperLayer {
  /// 内层：`upperInner`（内搭/连衣裙/旗袍）+ `upperMid`（卫衣/薄抓绒）
  inner,

  /// 外层：`upperOuter`（薄外套/羽绒/棉服）+ `upperShell`（冲锋衣）
  outer,
}

const List<OutfitPartSlot> _kUpperInnerSlots = [
  OutfitPartSlot.upperInner,
  OutfitPartSlot.upperMid,
];

const List<OutfitPartSlot> _kUpperOuterSlots = [
  OutfitPartSlot.upperOuter,
  OutfitPartSlot.upperShell,
];

/// 这个槽位是不是「上身」四层之一。
///
/// 长按上身任一部件都会弹「上身换装」面板；下装/鞋/头/配件不在此列，仍按
/// 单槽位备选处理。
bool isUpperLayerSlot(OutfitPartSlot slot) =>
    slot == OutfitPartSlot.upperInner ||
    slot == OutfitPartSlot.upperMid ||
    slot == OutfitPartSlot.upperOuter ||
    slot == OutfitPartSlot.upperShell;

/// 上身槽位属于内层还是外层；非上身槽位返回 null。
OutfitUpperLayer? upperLayerOf(OutfitPartSlot slot) => switch (slot) {
  OutfitPartSlot.upperInner ||
  OutfitPartSlot.upperMid => OutfitUpperLayer.inner,
  OutfitPartSlot.upperOuter ||
  OutfitPartSlot.upperShell => OutfitUpperLayer.outer,
  _ => null,
};

/// 某一层包含的槽位（按叠穿顺序：内层 [内层, 中层]，外层 [外层, 外壳]）。
List<OutfitPartSlot> upperLayerSlots(OutfitUpperLayer layer) => switch (layer) {
  OutfitUpperLayer.inner => _kUpperInnerSlots,
  OutfitUpperLayer.outer => _kUpperOuterSlots,
};

/// 两个槽位是否属于同一上身层：内层 ↔ 内层、外层 ↔ 外层。
///
/// 用于「内层候选拖到内层区任一部位、外层候选拖到外层区任一部位」的接收
/// 判断。非上身槽位（下装/鞋/头/配件）永远不算同层，仍只认同一件。
bool sameUpperLayer(OutfitPartSlot a, OutfitPartSlot b) {
  final layer = upperLayerOf(a);
  return layer != null && layer == upperLayerOf(b);
}

/// 上身某层里「一个已占用槽位」的当前件 + 该槽位的全部可穿备选。
///
/// 同一层可能有多个占用槽位（如内层的 `upperInner` 与 `upperMid`）；每个
/// 槽位各自一行、各自列同槽位可换的件。拖拽替换时替换的是候选所属槽位
/// （[OutfitCandidate.targetPartId] == [target].id），不是落点槽位。
class UpperSlotCandidates {
  const UpperSlotCandidates({required this.target, required this.candidates});

  /// 该槽位当前穿着的件（也是这一组备选的 `targetPartId`）。
  final OutfitPartView target;

  /// 同槽位可换的备选；已排除当前套已穿件，同一槽位内不重复。
  final List<OutfitCandidate> candidates;
}

/// 上身某一层的全部候选：按槽位顺序，对每个占用槽位逐个列出当前件与备选。
///
/// - [outer] 为 true：外层，槽位顺序 `upperOuter` → `upperShell`；
/// - [outer] 为 false：内层，槽位顺序 `upperInner` → `upperMid`；
/// - 没有占用的槽位不产生分组（不增删层）；该层没有占用槽位时返回空列表。
///
/// [wardrobe] 必须是「可穿」集合（`wardrobeRowsProvider` 已排除清洗中、
/// 晾晒中的件）：这里不再查洗衣状态，只从传入的可穿件里按槽位挑候选。
/// 候选排除当前套已穿件；同一槽位内按衣柜顺序列出、不重复。上身不涉及鞋，
/// 所以传给 [candidatesForPart] 的 `shoes` 恒为空列表。
List<UpperSlotCandidates> upperLayerCandidates({
  required OutfitView current,
  required List<ClothingItem> wardrobe,
  required bool outer,
}) {
  final layer = outer ? OutfitUpperLayer.outer : OutfitUpperLayer.inner;
  final groups = <UpperSlotCandidates>[];
  for (final slot in upperLayerSlots(layer)) {
    for (final target in current.partsInSlot(slot)) {
      final seen = <String>{};
      final candidates = <OutfitCandidate>[];
      for (final candidate in candidatesForPart(
        target: target,
        current: current,
        wardrobe: wardrobe,
        shoes: const [],
      )) {
        if (!seen.add(candidate.part.id)) continue;
        candidates.add(candidate);
      }
      groups.add(UpperSlotCandidates(target: target, candidates: candidates));
    }
  }
  return groups;
}

/// 某个部位可以换上的备选（只含衣柜/鞋柜里当前 `available` 的件）。
///
/// 调用方传入的 [wardrobe]、[shoes] 应来自 `wardrobeRowsProvider` /
/// `shoeRowsProvider`：它们已经按洗衣状态过滤并结算到期项，所以清洗中、
/// 晾晒中的件不会出现在这里。允许打破算法规则，不做保暖打分与硬约束过滤。
List<OutfitCandidate> candidatesForPart({
  required OutfitPartView target,
  required OutfitView current,
  required List<ClothingItem> wardrobe,
  required List<ShoeItem> shoes,
}) {
  final used = current.parts.map((p) => p.id).toSet();

  if (target.slot == OutfitPartSlot.shoe) {
    return [
      for (final s in shoes)
        if (!used.contains(s.id))
          OutfitCandidate(targetPartId: target.id, part: outfitPartFromShoe(s)),
    ];
  }

  final candidates = <OutfitCandidate>[];
  final targetCategory = normalizedAccessoryCategory(
    target.id,
    target.category,
  );
  final onePiece = target.category == 'dress' || target.category == 'qipao';

  for (final item in wardrobe) {
    if (used.contains(item.id)) continue;
    final category = normalizedAccessoryCategory(item.id, item.category);

    final matches = switch (target.slot) {
      OutfitPartSlot.upperInner =>
        item.role == LayerRole.base &&
            (onePiece
                ? (category == 'dress' || category == 'qipao')
                : !(category == 'dress' || category == 'qipao')),
      OutfitPartSlot.upperMid =>
        item.sleeve == Sleeve.long &&
            (item.role == LayerRole.base ||
                item.role == LayerRole.outerLight) &&
            category != 'dress' &&
            category != 'qipao',
      OutfitPartSlot.upperOuter =>
        item.role == LayerRole.outerLight || item.role == LayerRole.insulation,
      OutfitPartSlot.upperShell => item.role == LayerRole.shell,
      OutfitPartSlot.lowerOuter => item.role == LayerRole.bottom,
      OutfitPartSlot.lowerInner => item.role == LayerRole.bottomInner,
      OutfitPartSlot.head =>
        item.role == LayerRole.accessory &&
            (category == 'hat' || category == 'sunglasses'),
      OutfitPartSlot.accessory =>
        item.role == LayerRole.accessory &&
            (category == targetCategory ||
                (targetCategory == 'other' && category == 'accessory')),
      OutfitPartSlot.shoe => false,
    };
    if (!matches) continue;

    final accessory =
        target.slot == OutfitPartSlot.head ||
        target.slot == OutfitPartSlot.accessory;
    final optional = accessory && item.rOverride == 0;
    candidates.add(
      OutfitCandidate(
        targetPartId: target.id,
        part: outfitPartFromClothing(
          item,
          target.slot,
          optional: optional,
          accessory: accessory,
        ),
      ),
    );
  }
  return candidates;
}
