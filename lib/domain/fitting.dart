import '../core/constants/enums.dart';
import 'models.dart';
import 'outfit_engine.dart';
import 'outfit_view.dart';
import 'thermal_model.dart';
import 'weather_context.dart';

/// R22 试衣间（双栏拖拽换装）的纯规则与评估。
///
/// 这里只做三件事，全部是纯函数/纯数据，方便单测：
/// 1. 衣柜件 → 分组、可放槽位、自动落位（沿用 R18 `candidatesForPart` 的角色规则）；
/// 2. 穿 / 换 / 卸（[planFittingDrop] / [planFittingRemove]）与「位置兼容」判定；
/// 3. 按现有保暖模型重算这一套（[evaluateFitting]）：只调用
///    `OutfitEngine.inspect` + `thermal_model` 的供给/需求公式，**不改任何公式**。
///
/// 关键约定（与 R22 计划一致）：
/// - 落点是身体大区（头/上身/下装/脚/配件）；层与槽位由角色/品类自动判定；
/// - 空槽 → 穿上；已占 → 同槽替换（被换下回衣柜）；配件按「同品类」替换，
///   不同品类可同时佩戴（帽 + 墨镜、围巾 + 手套）；
/// - 长袖 base 可进内层或中层：内层空 → 内层；否则中层空 → 中层；都满 → 替换内层；
/// - 长袖 outerLight（薄外套）可进外层或中层：外层空 → 外层；外层是羽绒且中层空
///   → 中层（薄外套当中层）；其余 → 替换外层；
/// - 位置不兼容 → [fittingRejectionMessage]（中文拒绝句）；位置兼容但穿法越规则
///   → 仍然放行，由 [FittingEvaluation.ruleViolations] 给非阻塞提示。

// ───────────────────────────── 分组 / 区域 / 结论 ─────────────────────────────

/// 右侧衣柜列表的分组（固定顺序见 [kFittingGroupOrder]）。
enum FittingGroup { upperInner, upperOuter, lower, shoe, head, accessory }

const List<FittingGroup> kFittingGroupOrder = [
  FittingGroup.upperInner,
  FittingGroup.upperOuter,
  FittingGroup.lower,
  FittingGroup.shoe,
  FittingGroup.head,
  FittingGroup.accessory,
];

String fittingGroupLabel(FittingGroup group) => switch (group) {
  FittingGroup.upperInner => '上身内层',
  FittingGroup.upperOuter => '上身外层',
  FittingGroup.lower => '下装',
  FittingGroup.shoe => '鞋',
  FittingGroup.head => '头部（帽·墨镜）',
  FittingGroup.accessory => '配件',
};

/// 模型上的落点大区。层/槽位由 [fittingAutoSlot] 自动判定。
enum FittingZone { head, upper, lower, feet, accessory }

const List<FittingZone> kFittingZoneOrder = [
  FittingZone.head,
  FittingZone.upper,
  FittingZone.lower,
  FittingZone.feet,
  FittingZone.accessory,
];

String fittingZoneLabel(FittingZone zone) => switch (zone) {
  FittingZone.head => '头部',
  FittingZone.upper => '上身',
  FittingZone.lower => '下装',
  FittingZone.feet => '脚',
  FittingZone.accessory => '配件',
};

/// 冷热结论（三档）。
enum FittingConclusion { cold, right, hot }

String fittingConclusionLabel(FittingConclusion conclusion) => switch (conclusion) {
  FittingConclusion.cold => '可能偏冷',
  FittingConclusion.right => '正好',
  FittingConclusion.hot => '可能偏热',
};

/// 槽位 → 模型落点大区。
FittingZone fittingZoneOfSlot(OutfitPartSlot slot) => switch (slot) {
  OutfitPartSlot.head => FittingZone.head,
  OutfitPartSlot.upperInner ||
  OutfitPartSlot.upperMid ||
  OutfitPartSlot.upperOuter ||
  OutfitPartSlot.upperShell => FittingZone.upper,
  OutfitPartSlot.lowerOuter || OutfitPartSlot.lowerInner => FittingZone.lower,
  OutfitPartSlot.shoe => FittingZone.feet,
  OutfitPartSlot.accessory => FittingZone.accessory,
};

/// 槽位 → 右侧衣柜分组（点开定位时滚到对应分组）。
FittingGroup fittingGroupOfSlot(OutfitPartSlot slot) => switch (slot) {
  OutfitPartSlot.upperInner || OutfitPartSlot.upperMid => FittingGroup.upperInner,
  OutfitPartSlot.upperOuter || OutfitPartSlot.upperShell => FittingGroup.upperOuter,
  OutfitPartSlot.lowerOuter || OutfitPartSlot.lowerInner => FittingGroup.lower,
  OutfitPartSlot.shoe => FittingGroup.shoe,
  OutfitPartSlot.head => FittingGroup.head,
  OutfitPartSlot.accessory => FittingGroup.accessory,
};

/// 配件品类归一：`other` / `accessory` 视为同一类「其它配件」。
String fittingAccessoryKind(String category) =>
    (category == 'other' || category == 'accessory') ? 'other' : category;

// ───────────────────────────── 衣柜件（衣物 / 鞋） ─────────────────────────────

/// 试衣间右侧的一件可拖衣柜件：包住领域对象，附带分组/层标签等展示信息。
class FittingItem {
  const FittingItem._({this.clothing, this.shoe});

  factory FittingItem.clothing(ClothingItem item) =>
      FittingItem._(clothing: item);

  factory FittingItem.shoe(ShoeItem item) => FittingItem._(shoe: item);

  final ClothingItem? clothing;
  final ShoeItem? shoe;

  bool get isShoe => shoe != null;
  String get id => clothing?.id ?? shoe!.id;
  String get name => clothing?.name ?? shoe!.name;
  int get warmth => clothing?.warmth ?? shoe!.warmth;
  String? get color => clothing?.color;

  LayerRole? get role => clothing?.role;
  bool get isAccessory => role == LayerRole.accessory;

  /// 「不参与保暖」的真实配件（录入时关掉保暖开关：`rValue == 0`）。
  bool get isOptionalAccessory => isAccessory && clothing!.rOverride == 0;

  /// 归一后的品类：配件走 `normalizedAccessoryCategory`，鞋走鞋型名。
  String get category {
    final c = clothing;
    if (c == null) return shoe!.category.name;
    if (c.role == LayerRole.accessory) {
      return normalizedAccessoryCategory(id, c.category);
    }
    return c.category;
  }

  /// 配件「同品类」替换键（`hat` / `sunglasses` / `scarf` / `gloves` /
  /// `sleevelet` / `other`）；非配件为 null。
  String? get accessoryKind =>
      isAccessory ? fittingAccessoryKind(category) : null;

  FittingGroup get group {
    if (isShoe) return FittingGroup.shoe;
    switch (role!) {
      case LayerRole.base:
        return FittingGroup.upperInner;
      case LayerRole.outerLight:
      case LayerRole.insulation:
      case LayerRole.shell:
        return FittingGroup.upperOuter;
      case LayerRole.bottom:
      case LayerRole.bottomInner:
        return FittingGroup.lower;
      case LayerRole.accessory:
        return (accessoryKind == 'hat' || accessoryKind == 'sunglasses')
            ? FittingGroup.head
            : FittingGroup.accessory;
    }
  }

  /// 卡片上的「层」标签（凸显内层/外层/配件；可叠中层的长袖标出「/中层」）。
  String get layerTag {
    if (isShoe) return '鞋';
    final c = clothing!;
    switch (c.role) {
      case LayerRole.base:
        if (c.category == 'dress' || c.category == 'qipao') return '内层·连体';
        return c.sleeve == Sleeve.long ? '内层/中层' : '内层';
      case LayerRole.outerLight:
        return c.sleeve == Sleeve.long ? '外层/中层' : '外层';
      case LayerRole.insulation:
        return '外层';
      case LayerRole.shell:
        return '外层壳';
      case LayerRole.bottom:
        return '下装';
      case LayerRole.bottomInner:
        return '下装内层';
      case LayerRole.accessory:
        return (accessoryKind == 'hat' || accessoryKind == 'sunglasses')
            ? '头部'
            : '配件';
    }
  }

  /// 卡片上的「槽位」标签（按自然落位）。
  String get slotTag => outfitPartSlotLabel(allowedSlots.first);

  /// 全部允许槽位（沿用 R18 `candidatesForPart` 规则）。
  ///
  /// - base：连体 → 内层；长袖 → 内层/中层；短袖 → 内层；
  /// - outerLight：长袖（薄外套）→ 外层/中层；否则只外层；
  /// - insulation → 外层；shell → 外壳；
  /// - bottom → 下装；bottomInner → 下装内层；
  /// - accessory：帽/墨镜 → 头部；其余 → 配件；鞋 → 鞋。
  List<OutfitPartSlot> get allowedSlots {
    if (isShoe) return const [OutfitPartSlot.shoe];
    final c = clothing!;
    switch (c.role) {
      case LayerRole.base:
        if (c.category == 'dress' || c.category == 'qipao') {
          return const [OutfitPartSlot.upperInner];
        }
        if (c.sleeve == Sleeve.long) {
          return const [OutfitPartSlot.upperInner, OutfitPartSlot.upperMid];
        }
        return const [OutfitPartSlot.upperInner];
      case LayerRole.outerLight:
        if (c.sleeve == Sleeve.long) {
          return const [OutfitPartSlot.upperOuter, OutfitPartSlot.upperMid];
        }
        return const [OutfitPartSlot.upperOuter];
      case LayerRole.insulation:
        return const [OutfitPartSlot.upperOuter];
      case LayerRole.shell:
        return const [OutfitPartSlot.upperShell];
      case LayerRole.bottom:
        return const [OutfitPartSlot.lowerOuter];
      case LayerRole.bottomInner:
        return const [OutfitPartSlot.lowerInner];
      case LayerRole.accessory:
        return isHeadAccessory(id: c.id, category: category)
            ? const [OutfitPartSlot.head]
            : const [OutfitPartSlot.accessory];
    }
  }
}

List<FittingItem> fittingItemsOf({
  required List<ClothingItem> wardrobe,
  required List<ShoeItem> shoes,
}) => [
  for (final c in wardrobe) FittingItem.clothing(c),
  for (final s in shoes) FittingItem.shoe(s),
];

// ───────────────────────────── 上下文 ─────────────────────────────

/// 试衣间一次会话的衣柜快照 + 部件解析（角色/袖长/风阻等原始属性）。
///
/// `OutfitPartView` 是展示/快照模型，不带 `role` / `windBlock` 等评估输入；
/// 评估时按部件 id 回查这里的原始衣物；查不到时（如旧数据/纯展示 id）用
/// 槽位+品类兜底。内置展示配件 `acc-*` 没有 DB 行，单独走配件映射。
class FittingContext {
  FittingContext({
    required List<ClothingItem> wardrobe,
    required List<ShoeItem> shoes,
  }) : wardrobe = List.unmodifiable(wardrobe),
       shoes = List.unmodifiable(shoes),
       _clothing = {for (final c in wardrobe) c.id: c},
       _shoes = {for (final s in shoes) s.id: s};

  final List<ClothingItem> wardrobe;
  final List<ShoeItem> shoes;
  final Map<String, ClothingItem> _clothing;
  final Map<String, ShoeItem> _shoes;

  ClothingItem? clothingOf(String id) => _clothing[id];
  ShoeItem? shoeOf(String id) => _shoes[id];

  /// 是否是衣柜/鞋柜里真实存在的件（内置 `acc-*` 返回 false，拖脱走
  /// [fittingPartCanUnequip]）。
  bool isRealId(String id) => _clothing.containsKey(id) || _shoes.containsKey(id);

  List<FittingItem> get items =>
      fittingItemsOf(wardrobe: wardrobe, shoes: shoes);

  /// 部件所属角色；查不到原始衣物时按槽位/品类兜底。
  LayerRole roleOfPart(OutfitPartView part) {
    final c = _clothing[part.id];
    if (c != null) return c.role;
    if (part.slot == OutfitPartSlot.shoe) return LayerRole.bottom;
    if (part.slot == OutfitPartSlot.head ||
        part.slot == OutfitPartSlot.accessory ||
        part.id.startsWith('acc-')) {
      return LayerRole.accessory;
    }
    return switch (part.slot) {
      OutfitPartSlot.upperInner => LayerRole.base,
      OutfitPartSlot.upperMid =>
        part.category == 'coat' ? LayerRole.outerLight : LayerRole.base,
      OutfitPartSlot.upperOuter => LayerRole.outerLight,
      OutfitPartSlot.upperShell => LayerRole.shell,
      OutfitPartSlot.lowerOuter => LayerRole.bottom,
      OutfitPartSlot.lowerInner => LayerRole.bottomInner,
      OutfitPartSlot.shoe => LayerRole.bottom,
      OutfitPartSlot.head || OutfitPartSlot.accessory => LayerRole.accessory,
    };
  }

  /// 把模型上的衣物部件还原成评估用 [ClothingItem]：
  /// 角色/风阻/防水取原始衣物，保暖档/热阻用部件快照（名字、颜色同快照）。
  ClothingItem? garmentItemOf(OutfitPartView part) {
    if (part.slot == OutfitPartSlot.shoe) return null;
    if (part.slot == OutfitPartSlot.head ||
        part.slot == OutfitPartSlot.accessory) {
      return null;
    }
    final row = _clothing[part.id];
    if (row != null) {
      return ClothingItem(
        id: part.id,
        name: part.name,
        role: row.role,
        warmth: part.warmth,
        sleeve: _sleeveOf(part, row.sleeve),
        windBlock: row.windBlock,
        waterproof: row.waterproof,
        activityTags: row.activityTags,
        formality: row.formality,
        rOverride: part.rValue ?? row.rOverride,
        category: row.category,
        color: part.color ?? row.color,
      );
    }
    final role = roleOfPart(part);
    return ClothingItem(
      id: part.id,
      name: part.name,
      role: role,
      warmth: part.warmth,
      sleeve: _sleeveOf(part, Sleeve.long),
      category: part.category.isEmpty ? 'other' : part.category,
      rOverride: part.rValue,
      color: part.color,
    );
  }

  /// 把模型上的配件还原成评估用 [ClothingItem]（`accessoryCoverOf` 认 id 或品类）。
  ClothingItem? accessoryItemOf(OutfitPartView part) {
    if (part.slot != OutfitPartSlot.head &&
        part.slot != OutfitPartSlot.accessory &&
        !part.id.startsWith('acc-')) {
      return null;
    }
    final row = _clothing[part.id];
    final kind = fittingAccessoryKind(
      normalizedAccessoryCategory(part.id, part.category),
    );
    return ClothingItem(
      id: part.id,
      name: part.name,
      role: LayerRole.accessory,
      warmth: part.warmth,
      sleeve: Sleeve.none,
      category: kind,
      rOverride: part.rValue ?? row?.rOverride,
      color: part.color ?? row?.color,
    );
  }
}

Sleeve _sleeveOf(OutfitPartView part, Sleeve fallback) => switch (part.sleeve) {
  'short' => Sleeve.short,
  'long' => Sleeve.long,
  'none' => Sleeve.none,
  _ => fallback,
};

// ───────────────────────────── 落点 / 自动判定 ─────────────────────────────

/// 一件衣柜件和落点区域是否兼容（位置维度，不看保暖规则）。
bool fittingItemFitsZone(FittingItem item, FittingZone zone) {
  if (item.isShoe) return zone == FittingZone.feet;
  switch (item.role!) {
    case LayerRole.base:
    case LayerRole.outerLight:
    case LayerRole.insulation:
    case LayerRole.shell:
      return zone == FittingZone.upper;
    case LayerRole.bottom:
    case LayerRole.bottomInner:
      return zone == FittingZone.lower;
    case LayerRole.accessory:
      // 真实配件可拖到「头部」或「配件」区；帽/墨镜自动进头部，其余进配件。
      return zone == FittingZone.head || zone == FittingZone.accessory;
  }
}

/// 位置不兼容时的中文拒绝句，例如「这双鞋不能放到上身」。
String fittingRejectionMessage(FittingItem item, FittingZone zone) {
  final where = fittingZoneLabel(zone);
  if (item.isShoe) return '这双鞋不能放到$where';
  final role = item.role!;
  final noun = switch (role) {
    LayerRole.base =>
      (item.clothing!.category == 'dress' || item.clothing!.category == 'qipao')
          ? '这件连体衣'
          : '这件上衣',
    LayerRole.outerLight ||
    LayerRole.insulation ||
    LayerRole.shell => '这件外套',
    LayerRole.bottom => '这条下装',
    LayerRole.bottomInner => '这条秋裤',
    LayerRole.accessory => '这个配件',
  };
  return '$noun不能放到$where';
}

/// 自动落位槽位：空槽→穿上；已占→同槽替换（长袖 base / 长袖薄外套的歧义见文件头）。
OutfitPartSlot fittingAutoSlot({
  required FittingItem item,
  required OutfitView current,
  required FittingContext context,
}) {
  final allowed = item.allowedSlots;
  if (allowed.length == 1) return allowed.first;
  if (item.role == LayerRole.base) {
    // 长袖内搭：内层优先；内层已占且中层空 → 中层；都满 → 替换内层。
    if (current.partsInSlot(OutfitPartSlot.upperInner).isEmpty) {
      return OutfitPartSlot.upperInner;
    }
    if (current.partsInSlot(OutfitPartSlot.upperMid).isEmpty) {
      return OutfitPartSlot.upperMid;
    }
    return OutfitPartSlot.upperInner;
  }
  if (item.role == LayerRole.outerLight) {
    // 长袖薄外套：外层优先；外层是羽绒且中层空 → 当中层；其余 → 替换外层。
    final outer = current.firstInSlot(OutfitPartSlot.upperOuter);
    if (outer == null) return OutfitPartSlot.upperOuter;
    if (current.partsInSlot(OutfitPartSlot.upperMid).isEmpty &&
        context.roleOfPart(outer) == LayerRole.insulation) {
      return OutfitPartSlot.upperMid;
    }
    return OutfitPartSlot.upperOuter;
  }
  return allowed.first;
}

/// 一件件被换上时的目标槽位 + 配件同品类键。
class FittingTarget {
  const FittingTarget({required this.slot, this.accessoryKind});

  final OutfitPartSlot slot;
  final String? accessoryKind;
}

FittingTarget fittingTargetOf(FittingItem item, OutfitPartSlot slot) =>
    FittingTarget(
      slot: slot,
      accessoryKind: item.isAccessory ? item.accessoryKind : null,
    );

List<OutfitPartView> _matchingTargets(OutfitView current, FittingTarget target) {
  final sameSlot = current.partsInSlot(target.slot);
  final kind = target.accessoryKind;
  if (kind == null) return sameSlot;
  return sameSlot
      .where(
        (p) => fittingAccessoryKind(
              normalizedAccessoryCategory(p.id, p.category),
            ) ==
            kind,
      )
      .toList();
}

OutfitPartView _partForItem(FittingItem item, OutfitPartSlot slot) {
  if (item.isShoe) return outfitPartFromShoe(item.shoe!);
  final c = item.clothing!;
  if (c.role == LayerRole.accessory) {
    return outfitPartFromClothing(
      c,
      slot,
      accessory: true,
      optional: c.rOverride == 0,
    );
  }
  return outfitPartFromClothing(c, slot);
}

/// 一次穿/换/卸的结果：新部件列表 + 被换下/卸下的件（回衣柜）。
class FittingEdit {
  const FittingEdit({
    required this.parts,
    this.removed = const [],
    this.added,
    this.slot,
  });

  /// 变化后的部件列表（顺序：替换原位；新穿追加到末尾）。
  final List<OutfitPartView> parts;

  /// 被换下或卸下的件。
  final List<OutfitPartView> removed;

  /// 新穿上的件（卸下时为 null）。
  final OutfitPartView? added;

  /// 新穿上的目标槽位（卸下时为 null）。
  final OutfitPartSlot? slot;

  bool get changed => added != null || removed.isNotEmpty;
}

/// 把一件衣柜件穿到当前这套上（自动判定槽位；配件按同品类替换）。
///
/// 返回 null 表示这件已经在身上（不重复穿）。位置是否兼容由调用方先查
/// [fittingItemFitsZone]；这里不拦保暖规则（越规则只提示、不拒绝）。
FittingEdit? planFittingDrop({
  required OutfitView current,
  required FittingItem item,
  required FittingContext context,
}) {
  if (current.parts.any((p) => p.id == item.id)) return null;
  final slot = fittingAutoSlot(item: item, current: current, context: context);
  final target = fittingTargetOf(item, slot);
  final matches = _matchingTargets(current, target);
  final newPart = _partForItem(item, slot);
  final next = List<OutfitPartView>.from(current.parts);
  if (matches.isEmpty) {
    next.add(newPart);
  } else {
    final firstIndex = next.indexWhere((p) => p.id == matches.first.id);
    final ids = matches.map((m) => m.id).toSet();
    next.removeWhere((p) => ids.contains(p.id));
    final at = firstIndex < 0 ? next.length : firstIndex.clamp(0, next.length);
    next.insert(at, newPart);
  }
  return FittingEdit(
    parts: next,
    removed: matches,
    added: newPart,
    slot: slot,
  );
}

/// 把模型上的一件卸下（回衣柜；空槽保留）。
FittingEdit planFittingRemove(OutfitView current, String partId) {
  final part = current.partById(partId);
  if (part == null) return FittingEdit(parts: current.parts);
  return FittingEdit(
    parts: current.parts.where((p) => p.id != partId).toList(),
    removed: [part],
  );
}

/// 这一件能不能按「真实衣柜件」拖回衣柜：只有真实衣柜/鞋柜件（有 DB 行）可以。
///
/// R28 起内置配件 `acc-*` 也可拖脱，但走 [fittingPartCanUnequip]；本函数旧语义
/// 保持不变（`fitting_rules_test` 的旧断言按原样保留）。
bool fittingPartCanRemove(OutfitPartView part, FittingContext context) =>
    context.isRealId(part.id);

/// 当前这套里可以按「真实衣柜件」拖回衣柜的件（不含内置配件；顺序不变）。
List<OutfitPartView> fittingRemovableParts(
  OutfitView view,
  FittingContext context,
) => [
  for (final p in view.parts)
    if (fittingPartCanRemove(p, context)) p,
];

/// 内置配件候选里「不参与保暖」的 id（与推荐可选配件一致：`rOverride == 0`）。
const Set<String> kFittingOptionalBuiltinAccessoryIds = {
  'acc-cap',
  'acc-sunglasses',
};

/// 把 `OutfitEngine.accessoryPool` 的一件内置配件包成试衣间可拖的 [FittingItem]。
///
/// - `acc-cap` / `acc-sunglasses`：`rOverride = 0` → `isOptionalAccessory == true`，
///   卡片显示「不参与保暖」，评估不计入配件保暖；
/// - 其余内置配件保留 `accessoryPool` 的 warmth 正常计暖；
/// - `allowedSlots` / `category` / `slotTag` / `layerTag` 全走既有 [FittingItem]。
FittingItem fittingBuiltinAccessoryItem(ClothingItem item) {
  if (!kFittingOptionalBuiltinAccessoryIds.contains(item.id)) {
    return FittingItem.clothing(item);
  }
  return FittingItem.clothing(
    ClothingItem(
      id: item.id,
      name: item.name,
      role: item.role,
      warmth: item.warmth,
      sleeve: item.sleeve,
      windBlock: item.windBlock,
      waterproof: item.waterproof,
      activityTags: item.activityTags,
      formality: item.formality,
      rOverride: 0,
      category: item.category,
      color: item.color,
    ),
  );
}

/// 子衣柜某组的内置配件候选（R28 阶段一）。
///
/// 同时满足才列出：
/// - 属于 [group]（按 [FittingItem.group]：帽/墨镜 → 头部，其余 → 配件）；
/// - 未穿（`id` 不在 [wornIds]）；
/// - 同品类 [FittingItem.accessoryKind] 在 [FittingContext.wardrobe] 里没有
///   **参与保暖**（`thermalR(c) > 0`，与 `OutfitEngine._own` 一致）的真实可穿件；
///   真实可选件（`rOverride == 0`）不压制内置件；
/// - 可选内置件通过 [fittingBuiltinAccessoryItem] 构造，`isOptionalAccessory` 为真。
///
/// 只读、无副作用；`real` 件在前、内置候选在后的拼接由 UI 负责。
List<FittingItem> fittingBuiltinAccessoryCandidates({
  required FittingGroup group,
  required Set<String> wornIds,
  required FittingContext context,
}) {
  final realKinds = <String>{
    for (final c in context.wardrobe)
      if (c.role == LayerRole.accessory &&
          thermalR(c, const ThermalParams()) > 0)
        fittingAccessoryKind(normalizedAccessoryCategory(c.id, c.category)),
  };
  final out = <FittingItem>[];
  for (final base in OutfitEngine.accessoryPool) {
    if (wornIds.contains(base.id)) continue;
    final item = fittingBuiltinAccessoryItem(base);
    if (item.group != group) continue;
    final kind = item.accessoryKind;
    if (kind != null && realKinds.contains(kind)) continue;
    out.add(item);
  }
  return out;
}

/// 这一件能不能从模型拖回右列衣柜：真实衣柜/鞋柜件（旧语义）+ 内置配件
/// `acc-*`（head/accessory 槽；无 DB 行，走 `planFittingRemove` + 名称快照恢复）。
///
/// 旧 [fittingPartCanRemove] / [fittingRemovableParts] 保持原样，UI 与本函数用
/// 「可拖脱」判定；锁定与拖放落点规则仍由页面负责。
bool fittingPartCanUnequip(OutfitPartView part, FittingContext context) {
  if (fittingPartCanRemove(part, context)) return true;
  return part.id.startsWith('acc-') &&
      (part.slot == OutfitPartSlot.head ||
          part.slot == OutfitPartSlot.accessory);
}

// ───────────────────────────── 评估 ─────────────────────────────

/// 换装后的冷热重算结果（W3）。
///
/// 保暖值/需求与结论完全来自现有评估：
/// - [rWear]/[rNeed] = `OutfitEngine.inspect` 的 `binding.actual/needLo`；
/// - [detailLabel] 与 `OutfitRecommendation.fitLabel` 同一套判定（逐字一致）；
/// - [conclusion]/[suggestion] 是面向试衣间/卡片的三档结论与建议句；
/// - [missing] 是空槽/缺层缺件提示；
/// - [accessoryLines] 是头颈/手部的配件保暖评估（非可选配件才计入）；
/// - [ruleViolations] 是「保暖/穿法越规则」的非阻塞提示（不拦放行）。
class FittingEvaluation {
  const FittingEvaluation({
    required this.rNeed,
    required this.rWear,
    required this.conclusion,
    required this.detailLabel,
    required this.suggestion,
    required this.missing,
    required this.accessoryLines,
    required this.ruleViolations,
  });

  final double rNeed;
  final double rWear;
  final FittingConclusion conclusion;

  /// 与 `OutfitRecommendation.fitLabel` 逐字一致的细粒度评价。
  final String detailLabel;

  /// 建议句（冷/热/正好；缺核心件时给缺件建议）。
  final String suggestion;

  /// 缺件/缺层提示，如「缺上衣」「缺下装」「缺鞋」。
  final List<String> missing;

  /// 配件保暖行，如「头颈偏薄，建议戴帽子或围巾」「手已保暖」。
  final List<String> accessoryLines;

  /// 穿法/保暖越规则提示（放行但不拦；非空时给 kManualOutfitHint 非阻塞提示）。
  final List<String> ruleViolations;

  String get conclusionLabel => fittingConclusionLabel(conclusion);

  /// 摘要条主行，如「保暖 0.62 / 需要 0.58 clo」。
  String get warmthLine =>
      '保暖 ${rWear.toStringAsFixed(2)} / 需要 ${rNeed.toStringAsFixed(2)} clo';

  bool get isRuleBroken => ruleViolations.isNotEmpty;
}

/// 用现有保暖模型评估「当前这套（含空槽）」。
///
/// 只调用 `OutfitEngine.inspect` 与 `thermal_model` 的供给/需求函数；不复制、
/// 不修改任何公式。`rBias` / `activity` / `peVenue` 由调用方按首页同一口径传入，
/// 这样同一套衣服在试衣间与推荐卡上算出的 rWear/rNeed/fitLabel 一致。
FittingEvaluation evaluateFitting({
  required OutfitView view,
  required FittingContext context,
  required WeatherInput weather,
  double rBias = 0,
  ThermalParams params = const ThermalParams(),
}) {
  final wctx = WeatherContext.of(weather);
  final garments = <ClothingItem>[];
  final scale = <String, double>{};
  final accessories = <ClothingItem>[];
  for (final part in view.parts) {
    if (part.slot == OutfitPartSlot.shoe) continue;
    if (part.slot == OutfitPartSlot.head ||
        part.slot == OutfitPartSlot.accessory) {
      if (part.isOptional) continue;
      final acc = context.accessoryItemOf(part);
      if (acc != null) accessories.add(acc);
      continue;
    }
    final item = context.garmentItemOf(part);
    if (item == null) continue;
    garments.add(item);
    if (part.slot == OutfitPartSlot.upperMid) {
      scale[item.id] = midLayerScale;
    }
    if (part.slot == OutfitPartSlot.lowerInner) {
      scale[item.id] = innerBottomScale;
    }
  }

  final engine = OutfitEngine(params, rBias: rBias);
  final report = engine.inspect(garments: garments, weather: weather, scale: scale);
  final binding = report.binding;
  final detail = _fitLabelOf(report, view);

  final hasUpper = view.parts.any(
    (p) =>
        p.slot == OutfitPartSlot.upperInner ||
        p.slot == OutfitPartSlot.upperMid ||
        p.slot == OutfitPartSlot.upperOuter ||
        p.slot == OutfitPartSlot.upperShell,
  );
  final hasInner = view.partsInSlot(OutfitPartSlot.upperInner).isNotEmpty;
  final hasOuter =
      view.partsInSlot(OutfitPartSlot.upperOuter).isNotEmpty ||
      view.partsInSlot(OutfitPartSlot.upperShell).isNotEmpty;
  final hasLower = view.hasLower;
  final missingCore = !hasUpper || !hasLower;

  // 「缺外层」只看上身（躯干/胳膊）是否真的不够暖：没穿下装时最吃紧的
  // 往往是腿，不能把「缺下装」误报成「缺外层」；暖天单穿内层也不该报。
  final upperShortfall = <double>[
    report.byZone(BodyZone.torso)?.shortfall ?? 0,
    report.byZone(BodyZone.arms)?.shortfall ?? 0,
  ].any((s) => s > 0.005);

  final missing = <String>[
    if (!hasUpper) '缺上衣',
    if (hasUpper && !hasInner) '缺内层',
    if (hasUpper && !hasOuter && upperShortfall) '缺外层',
    if (!hasLower) '缺下装',
    if (view.shoe == null) '缺鞋',
  ];

  final conclusion = missingCore
      ? FittingConclusion.cold
      : _conclusionOf(detail);
  final suggestion = _suggestionOf(
    detail: detail,
    conclusion: conclusion,
    missingCore: missingCore,
    missing: missing,
  );

  // 配件：非可选配件按现有 accessoryCover 计算头颈/手供给；可选配件不计入。
  final accessoryLines = <String>[];
  final accSupply = accessorySupplyOf(accessories, params);
  final headNeed = params.needLo(BodyZone.head, wctx.tempC, wctx.windStress);
  final handsNeed = params.needLo(BodyZone.hands, wctx.tempC, wctx.windStress);
  final headActual = accSupply[BodyZone.head] ?? 0;
  final handsActual = accSupply[BodyZone.hands] ?? 0;
  if (headNeed >= params.headAccessoryTrigger) {
    accessoryLines.add(
      headActual + 0.005 >= headNeed ? '头颈已保暖' : '头颈偏薄，建议戴帽子或围巾',
    );
  }
  if (handsNeed >= params.gloveTrigger) {
    accessoryLines.add(
      handsActual + 0.005 >= handsNeed ? '手已保暖' : '手偏冷，建议戴手套',
    );
  }

  return FittingEvaluation(
    rNeed: binding.needLo,
    rWear: binding.actual,
    conclusion: conclusion,
    detailLabel: detail,
    suggestion: suggestion,
    missing: missing,
    accessoryLines: accessoryLines,
    ruleViolations: _ruleViolations(view, context, wctx, params),
  );
}

/// 与 `OutfitRecommendation.fitLabel` 完全相同的判定（逐字对齐）。
///
/// 公式本体仍只在 `outfit_service.dart`；这里只是把「已经算好的 ZoneReport」
/// 翻译成人话，供任意手动套复用。`outfit_service.dart` 一字未改。
String _fitLabelOf(ZoneReport report, OutfitView view) {
  final b = report.binding;
  if (b.shortfall >= 0.04) return '${b.kindLabel}偏薄，建议加一件';
  if (b.shortfall > 0.005) return '${b.kindLabel}略薄';
  final fixable = report.zones
      .where((z) => z.excess > 0.005)
      .where((z) => z.zone == BodyZone.torso || z.zone == BodyZone.legs)
      .toList();
  if (fixable.isEmpty) return '刚刚好';
  final t = fixable.reduce((a, b) => a.excess >= b.excess ? a : b);
  if (t.excess >= 0.06) {
    return _canPeel(t.zone, view)
        ? '${t.kindLabel}偏厚，可以减一件'
        : '${t.kindLabel}偏厚';
  }
  if (t.excess >= 0.02) return '${t.kindLabel}略厚';
  return '刚刚好';
}

bool _canPeel(BodyZone zone, OutfitView view) {
  if (zone == BodyZone.legs) {
    return view.partsInSlot(OutfitPartSlot.lowerOuter).isNotEmpty &&
        view.partsInSlot(OutfitPartSlot.lowerInner).isNotEmpty;
  }
  final layers = [
    OutfitPartSlot.upperInner,
    OutfitPartSlot.upperMid,
    OutfitPartSlot.upperOuter,
    OutfitPartSlot.upperShell,
  ].fold<int>(0, (n, slot) => n + view.partsInSlot(slot).length);
  return layers > 1;
}

FittingConclusion _conclusionOf(String detail) {
  if (detail.contains('偏薄') || detail.contains('略薄')) {
    return FittingConclusion.cold;
  }
  if (detail.contains('偏厚') || detail.contains('略厚')) {
    return FittingConclusion.hot;
  }
  return FittingConclusion.right;
}

String _suggestionOf({
  required String detail,
  required FittingConclusion conclusion,
  required bool missingCore,
  required List<String> missing,
}) {
  if (missingCore) {
    final core = <String>[
      if (missing.contains('缺上衣')) '缺上衣',
      if (missing.contains('缺下装')) '缺下装',
    ];
    if (core.isEmpty) return '先穿好上衣和下装再看冷热';
    return '${core.join('、')}，先穿上再判断冷热';
  }
  return switch (conclusion) {
    FittingConclusion.cold =>
      detail.endsWith('略薄') ? '$detail，建议加一件' : detail,
    FittingConclusion.hot =>
      detail.endsWith('略厚') ? '$detail，可减一件' : detail,
    FittingConclusion.right => '刚刚好，按当前天气不用调整',
  };
}

/// 位置兼容但「穿法/保暖越规则」的提示（放行 + 非阻塞提示用）。
///
/// 规则与 `outfit_engine` 的硬约束同源（短袖搭配、薄外套当中层、连体衣配下装、
/// 温度上限、中层/秋裤季节上限）；只用于提示，不参与任何打分或拦截。
List<String> _ruleViolations(
  OutfitView view,
  FittingContext context,
  WeatherContext wctx,
  ThermalParams p,
) {
  final out = <String>[];
  void add(String s) {
    if (!out.contains(s)) out.add(s);
  }

  final base = view.firstInSlot(OutfitPartSlot.upperInner);
  final mid = view.firstInSlot(OutfitPartSlot.upperMid);
  final outer = view.firstInSlot(OutfitPartSlot.upperOuter);
  final shell = view.firstInSlot(OutfitPartSlot.upperShell);
  final bottomOuter = view.firstInSlot(OutfitPartSlot.lowerOuter);
  final bottomInner = view.firstInSlot(OutfitPartSlot.lowerInner);
  final midRole = mid == null ? null : context.roleOfPart(mid);
  final outerRole = outer == null ? null : context.roleOfPart(outer);
  final t = wctx.tempC;
  final isShortBase = base != null && base.sleeve == 'short';

  if (isShortBase) {
    // 与 `OutfitEngine._shortSleeveOk` 同源：短袖外面不叠长袖中层、不配
    // 羽绒/壳/厚外套，且 14℃ 以下短袖本身就太冷。
    if (mid != null) add('短袖外面套不了长袖中层');
    if (outer != null && outerRole == LayerRole.insulation) {
      add('短袖配羽绒，胳膊会冻着');
    }
    // 壳既可能当外层（recommendation 的 upperOuter），也可能叠在
    // upperShell；两种位置都要拦。
    if ((outer != null && outerRole == LayerRole.shell) || shell != null) {
      add('冲锋衣罩在光胳膊上不挡冷');
    }
    if (outer != null &&
        outerRole == LayerRole.outerLight &&
        outer.warmth > 6) {
      add('短袖配厚外套，胳膊会冷');
    }
    if (t < 14) add('14℃ 以下短袖太冷');
  }

  if (mid != null && midRole == LayerRole.outerLight) {
    if ((outer != null && outerRole == LayerRole.shell) ||
        (outer == null && shell != null)) {
      add('冲锋衣罩在薄外套外面不挡风');
    } else if (outer == null || outerRole == LayerRole.outerLight) {
      add('薄外套当中层时，外面要再穿一件厚外层');
    }
  }

  if (view.hasOnePiece && bottomOuter != null) add('连体衣不用再配下装');

  if (outer != null) {
    if (t >= p.outerForbiddenAbove) {
      add('${p.outerForbiddenAbove.round()}℃ 以上不需要外套');
    } else if (outerRole == LayerRole.insulation &&
        t >= p.insulationForbiddenAbove) {
      add('${p.insulationForbiddenAbove.round()}℃ 以上不用穿羽绒');
    } else if (outerRole == LayerRole.shell &&
        t >= p.shellForbiddenAbove) {
      add('${p.shellForbiddenAbove.round()}℃ 以上不用穿冲锋衣');
    } else if (outerRole == LayerRole.outerLight && t <= 0) {
      add('零下薄外套挡不住风');
    }
  }
  if (shell != null && t >= p.shellForbiddenAbove) {
    add('${p.shellForbiddenAbove.round()}℃ 以上不用穿冲锋衣');
  }
  if (mid != null && t > p.midLayerMaxTemp) {
    add('${p.midLayerMaxTemp.round()}℃ 以上不用叠中层');
  }
  if (bottomInner != null && t > p.bottomInnerMaxTemp) {
    add('${p.bottomInnerMaxTemp.round()}℃ 以上不用穿秋裤');
  }
  return out;
}

// ───────────────────────────── 手动方案视图 ─────────────────────────────

/// 用变化后的部件 + 评估结果拼出「今日手动方案」视图。
///
/// - `isManual=true`、`manualHint=kManualOutfitHint`（保留 R17 的非阻塞提示口径）；
/// - `fitLabel` = 三档冷热结论（无天气/无评估时留空，卡片只显示「手动」徽标）；
/// - `rNeed/rWear` 优先用评估值；天气/体感字段沿用当前这套（快照口径）。
OutfitView buildFittingManualView({
  required OutfitView source,
  required List<OutfitPartView> parts,
  FittingEvaluation? evaluation,
}) => OutfitView(
  parts: parts,
  fitLabel: evaluation?.conclusionLabel ?? '',
  zoneLine: null,
  windScale: source.windScale,
  precipProb: source.precipProb,
  hasWeather: source.hasWeather,
  isPe: source.isPe,
  peVenue: source.peVenue,
  feels: source.feels,
  showFeels: source.showFeels,
  morningFeels: source.morningFeels,
  middayFeels: source.middayFeels,
  eveningFeels: source.eveningFeels,
  timeline: const [],
  warnings: const [],
  gaps: const [],
  isManual: true,
  manualHint: kManualOutfitHint,
  rNeed: evaluation?.rNeed ?? source.rNeed,
  rWear: evaluation?.rWear ?? source.rWear,
  score: source.score,
  weatherLabel: source.weatherLabel,
  currentTempC: source.currentTempC,
  currentFeelsC: source.currentFeelsC,
);

/// 首页当前天气 + 体育课 → 与推荐同一口径的评估输入。
///
/// UI 侧用来把 `WeatherDigest` 变成 `WeatherInput`；`rBias` 由调用方另取。
WeatherInput fittingWeatherInput({
  required double commuteFeels,
  required int windScale,
  required double precipProbPct,
  Activity activity = Activity.lesson,
  PeVenue? peVenue,
}) => WeatherInput(
  feelsC: commuteFeels,
  windScale: windScale,
  precipProb: precipProbPct / 100,
  activity: activity,
  peVenue: peVenue,
);
