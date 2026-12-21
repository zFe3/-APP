import '../core/constants/enums.dart';
import 'models.dart';
import 'outfit_view.dart';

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
