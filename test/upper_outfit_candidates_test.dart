import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/models.dart';
import 'package:student_overview/domain/outfit_candidates.dart';
import 'package:student_overview/domain/outfit_service.dart';
import 'package:student_overview/domain/outfit_view.dart';
import 'package:student_overview/domain/weather_digest.dart';

/// R18 W4：上身内外层分组候选（`upperLayerCandidates`）领域测试。
///
/// 外层 = upperOuter + upperShell，内层 = upperInner + upperMid；同槽位换件、
/// 按占用槽位分组、只列传入的可穿集合、排除当前已穿、不增删层。
void main() {
  OutfitView coldView() {
    final rec = const OutfitService().recommend(
      digest: const WeatherDigest(feels: -10, windScale: 3, precipProb: 20),
      wardrobe: demoWardrobe,
      shoes: demoShoes,
    )!;
    return OutfitView.fromRecommendation(rec);
  }

  OutfitView viewOf(List<OutfitPartView> parts) => OutfitView(
    parts: parts,
    fitLabel: '刚刚好',
    windScale: 3,
    precipProb: 20,
    isPe: false,
    feels: -10,
    showFeels: false,
  );

  OutfitPartView partOf(ClothingItem item, OutfitPartSlot slot) =>
      outfitPartFromClothing(item, slot);

  ClothingItem demo(String id) => demoWardrobe.firstWhere((c) => c.id == id);

  /// 所有候选都来自传入的 wardrobe，且排除当前套已穿件。
  void expectOnlyAvailableAndNotWorn({
    required List<UpperSlotCandidates> groups,
    required OutfitView current,
    required List<ClothingItem> wardrobe,
  }) {
    final wardrobeIds = wardrobe.map((c) => c.id).toSet();
    final wornIds = current.parts.map((p) => p.id).toSet();
    for (final group in groups) {
      expect(
        group.candidates.every((c) => wardrobeIds.contains(c.part.id)),
        isTrue,
        reason: '候选只能来自传入的可穿 wardrobe',
      );
      expect(
        group.candidates.every((c) => !wornIds.contains(c.part.id)),
        isTrue,
        reason: '当前套已穿件不能作为候选',
      );
      expect(
        group.candidates.any((c) => c.part.id == group.target.id),
        isFalse,
        reason: '当前件不能替换自己',
      );
      expect(
        group.candidates.map((c) => c.part.id).toSet().length,
        group.candidates.length,
        reason: '同一槽位内候选不重复',
      );
      expect(
        group.candidates.every((c) => c.targetPartId == group.target.id),
        isTrue,
        reason: '候选必须指向该槽位当前件',
      );
      expect(
        group.candidates.every((c) => c.part.slot == group.target.slot),
        isTrue,
        reason: '同槽位换件：候选槽位与目标槽位一致',
      );
    }
  }

  group('上身层与槽位分组', () {
    test('isUpperLayerSlot 只认上身四层；upperLayerOf/upperLayerSlots 按内层与外层分组', () {
      for (final slot in const [
        OutfitPartSlot.upperInner,
        OutfitPartSlot.upperMid,
        OutfitPartSlot.upperOuter,
        OutfitPartSlot.upperShell,
      ]) {
        expect(isUpperLayerSlot(slot), isTrue, reason: '${slot.name} 是上身层');
        expect(upperLayerOf(slot), isNotNull);
      }
      for (final slot in const [
        OutfitPartSlot.lowerOuter,
        OutfitPartSlot.lowerInner,
        OutfitPartSlot.head,
        OutfitPartSlot.accessory,
        OutfitPartSlot.shoe,
      ]) {
        expect(isUpperLayerSlot(slot), isFalse, reason: '${slot.name} 不是上身层');
        expect(upperLayerOf(slot), isNull);
      }

      expect(upperLayerOf(OutfitPartSlot.upperInner), OutfitUpperLayer.inner);
      expect(upperLayerOf(OutfitPartSlot.upperMid), OutfitUpperLayer.inner);
      expect(upperLayerOf(OutfitPartSlot.upperOuter), OutfitUpperLayer.outer);
      expect(upperLayerOf(OutfitPartSlot.upperShell), OutfitUpperLayer.outer);

      expect(upperLayerSlots(OutfitUpperLayer.inner), [
        OutfitPartSlot.upperInner,
        OutfitPartSlot.upperMid,
      ]);
      expect(upperLayerSlots(OutfitUpperLayer.outer), [
        OutfitPartSlot.upperOuter,
        OutfitPartSlot.upperShell,
      ]);
    });

    test('sameUpperLayer：内层两槽位同层、外层两槽位同层；跨层与下身/鞋/配件都不同层', () {
      // 内层组内
      expect(
        sameUpperLayer(OutfitPartSlot.upperInner, OutfitPartSlot.upperInner),
        isTrue,
      );
      expect(
        sameUpperLayer(OutfitPartSlot.upperInner, OutfitPartSlot.upperMid),
        isTrue,
      );
      expect(
        sameUpperLayer(OutfitPartSlot.upperMid, OutfitPartSlot.upperInner),
        isTrue,
      );
      expect(
        sameUpperLayer(OutfitPartSlot.upperMid, OutfitPartSlot.upperMid),
        isTrue,
      );
      // 外层组内
      expect(
        sameUpperLayer(OutfitPartSlot.upperOuter, OutfitPartSlot.upperOuter),
        isTrue,
      );
      expect(
        sameUpperLayer(OutfitPartSlot.upperOuter, OutfitPartSlot.upperShell),
        isTrue,
      );
      expect(
        sameUpperLayer(OutfitPartSlot.upperShell, OutfitPartSlot.upperOuter),
        isTrue,
      );
      expect(
        sameUpperLayer(OutfitPartSlot.upperShell, OutfitPartSlot.upperShell),
        isTrue,
      );
      // 跨层
      expect(
        sameUpperLayer(OutfitPartSlot.upperInner, OutfitPartSlot.upperOuter),
        isFalse,
      );
      expect(
        sameUpperLayer(OutfitPartSlot.upperInner, OutfitPartSlot.upperShell),
        isFalse,
      );
      expect(
        sameUpperLayer(OutfitPartSlot.upperMid, OutfitPartSlot.upperOuter),
        isFalse,
      );
      expect(
        sameUpperLayer(OutfitPartSlot.upperMid, OutfitPartSlot.upperShell),
        isFalse,
      );
      // 非上身：即使槽位相同也不算同层（仍只认同一件）
      expect(
        sameUpperLayer(OutfitPartSlot.lowerOuter, OutfitPartSlot.lowerOuter),
        isFalse,
      );
      expect(
        sameUpperLayer(OutfitPartSlot.lowerOuter, OutfitPartSlot.lowerInner),
        isFalse,
      );
      expect(
        sameUpperLayer(OutfitPartSlot.accessory, OutfitPartSlot.accessory),
        isFalse,
      );
      expect(sameUpperLayer(OutfitPartSlot.shoe, OutfitPartSlot.shoe), isFalse);
      expect(
        sameUpperLayer(OutfitPartSlot.head, OutfitPartSlot.accessory),
        isFalse,
      );
      expect(
        sameUpperLayer(OutfitPartSlot.upperOuter, OutfitPartSlot.lowerOuter),
        isFalse,
      );
    });
  });

  group('外层候选（upperOuter + upperShell）', () {
    test('两个占用槽位按顺序分组：upperOuter → upperShell，各自列同槽位候选', () {
      final view = viewOf([
        partOf(demo('out-down-s'), OutfitPartSlot.upperOuter),
        partOf(demo('out-shell'), OutfitPartSlot.upperShell),
        partOf(demo('bot-winter'), OutfitPartSlot.lowerOuter),
      ]);
      const shell2 = ClothingItem(
        id: 'out-shell-2',
        name: '备用防风壳',
        role: LayerRole.shell,
        warmth: 6,
        category: 'coat',
      );
      final wardrobe = [...demoWardrobe, shell2];

      final groups = upperLayerCandidates(
        current: view,
        wardrobe: wardrobe,
        outer: true,
      );

      expect(groups.map((g) => g.target.slot), [
        OutfitPartSlot.upperOuter,
        OutfitPartSlot.upperShell,
      ]);
      expect(groups.map((g) => g.target.id), ['out-down-s', 'out-shell']);
      expect(groups.map((g) => g.target.name), ['小羽绒外套', '冲锋衣']);

      // upperOuter：外层薄外套/羽绒，排除当前小羽绒服；冲锋衣属于 shell 不混入。
      expect(groups[0].candidates.map((c) => c.part.id), [
        'out-light',
        'out-coat',
        'out-down-l',
      ]);
      expect(groups[0].candidates.map((c) => c.part.name), [
        '薄外套',
        '厚外套（抓绒）',
        '厚羽绒服',
      ]);
      expect(
        groups[0].candidates.every(
          (c) => c.part.slot == OutfitPartSlot.upperOuter,
        ),
        isTrue,
      );
      expect(
        groups[0].candidates.every((c) => c.targetPartId == 'out-down-s'),
        isTrue,
      );

      // upperShell：只列未穿的 shell（当前冲锋衣已穿）。
      expect(groups[1].candidates.map((c) => c.part.id), ['out-shell-2']);
      expect(groups[1].candidates.single.part.slot, OutfitPartSlot.upperShell);
      expect(groups[1].candidates.single.targetPartId, 'out-shell');

      expectOnlyAvailableAndNotWorn(
        groups: groups,
        current: view,
        wardrobe: wardrobe,
      );
    });

    test('只列从可穿 wardrobe 传入的件：清洗中/晾晒中（未传入）不出现；当前件与其它槽位已穿件都排除', () {
      final view = coldView();
      final worn = view.parts.map((p) => p.id).toSet();
      // 基线：清冷天推荐里外层是 out-down-s，中层 out-coat（也是 outerLight）。
      expect(view.firstInSlot(OutfitPartSlot.upperOuter)!.id, 'out-down-s');
      expect(view.firstInSlot(OutfitPartSlot.upperMid)!.id, 'out-coat');

      final all = upperLayerCandidates(
        current: view,
        wardrobe: demoWardrobe,
        outer: true,
      );
      expect(all, hasLength(1), reason: '当前没有穿外壳，不产生外壳分组（不增删层）');
      expect(all.single.target.slot, OutfitPartSlot.upperOuter);
      expect(all.single.candidates.map((c) => c.part.id), [
        'out-light',
        'out-down-l',
      ]);
      // 已穿的外层、中层（out-coat）、内层、下装都不作为外层候选。
      for (final id in [
        'out-down-s',
        'out-coat',
        'top-longtee',
        'bot-winter',
      ]) {
        expect(
          all.single.candidates.any((c) => c.part.id == id),
          isFalse,
          reason: '$id 当前已穿，不能出现在外层候选',
        );
      }
      expect(
        all.single.candidates.any((c) => worn.contains(c.part.id)),
        isFalse,
      );
      expect(worn.contains('out-light'), isFalse);

      // 传入「清洗中已排除」的可穿集合：out-light 被送洗，不应再出现。
      final afterWash = demoWardrobe.where((c) => c.id != 'out-light').toList();
      final availableOnly = upperLayerCandidates(
        current: view,
        wardrobe: afterWash,
        outer: true,
      );
      expect(availableOnly.single.candidates.map((c) => c.part.id), [
        'out-down-l',
      ]);
      expect(
        availableOnly.single.candidates.any((c) => c.part.id == 'out-light'),
        isFalse,
        reason: '未传入（清洗中/晾晒中）的件不列出',
      );
      expectOnlyAvailableAndNotWorn(
        groups: availableOnly,
        current: view,
        wardrobe: afterWash,
      );
    });

    test('候选顺序跟随 wardrobe 传入顺序；同槽位多件全列不重复', () {
      final view = viewOf([
        partOf(demo('out-down-s'), OutfitPartSlot.upperOuter),
      ]);
      // 故意打乱顺序：先厚羽绒（insulation），再薄外套、厚外套。
      final wardrobe = [
        demo('out-down-l'),
        demo('out-light'),
        demo('out-coat'),
      ];
      final groups = upperLayerCandidates(
        current: view,
        wardrobe: wardrobe,
        outer: true,
      );
      expect(groups, hasLength(1));
      expect(groups.single.candidates.map((c) => c.part.id), [
        'out-down-l',
        'out-light',
        'out-coat',
      ]);
      expect(
        groups.single.candidates.map((c) => c.part.id).toSet().length,
        groups.single.candidates.length,
      );
    });

    test('只有外层没有内层：外层有分组、内层为空；候选不增删层', () {
      final view = viewOf([
        partOf(demo('out-down-s'), OutfitPartSlot.upperOuter),
        partOf(demo('bot-winter'), OutfitPartSlot.lowerOuter),
      ]);
      final outer = upperLayerCandidates(
        current: view,
        wardrobe: demoWardrobe,
        outer: true,
      );
      final inner = upperLayerCandidates(
        current: view,
        wardrobe: demoWardrobe,
        outer: false,
      );
      expect(outer, hasLength(1));
      expect(outer.single.target.id, 'out-down-s');
      expect(outer.single.candidates.map((c) => c.part.id), [
        'out-light',
        'out-coat',
        'out-down-l',
      ]);
      expect(inner, isEmpty, reason: '没有内层占用槽位 → 内层组为空（不增删层）');
    });
  });

  group('内层候选（upperInner + upperMid）', () {
    test('两个占用槽位按顺序分组：upperInner → upperMid，各自列同槽位候选', () {
      final view = coldView();
      expect(view.firstInSlot(OutfitPartSlot.upperInner)!.id, 'top-longtee');
      expect(view.firstInSlot(OutfitPartSlot.upperMid)!.id, 'out-coat');

      final groups = upperLayerCandidates(
        current: view,
        wardrobe: demoWardrobe,
        outer: false,
      );

      expect(groups.map((g) => g.target.slot), [
        OutfitPartSlot.upperInner,
        OutfitPartSlot.upperMid,
      ]);
      expect(groups.map((g) => g.target.id), ['top-longtee', 'out-coat']);
      expect(groups.map((g) => g.target.name), ['薄长袖', '厚外套（抓绒）']);

      // 内层：base 且非连衣裙/旗袍，排除当前薄长袖；短袖可作内层候选。
      expect(groups[0].candidates.map((c) => c.part.id), [
        'top-tee',
        'top-thermal',
        'top-hoodie',
      ]);
      expect(
        groups[0].candidates.every(
          (c) => c.part.slot == OutfitPartSlot.upperInner,
        ),
        isTrue,
      );
      expect(
        groups[0].candidates.every((c) => c.targetPartId == 'top-longtee'),
        isTrue,
      );

      // 中层：长袖 base/outerLight，排除当前 mid（out-coat）与当前内搭薄长袖。
      expect(groups[1].candidates.map((c) => c.part.id), [
        'top-thermal',
        'top-hoodie',
        'out-light',
      ]);
      expect(
        groups[1].candidates.every(
          (c) => c.part.slot == OutfitPartSlot.upperMid,
        ),
        isTrue,
      );
      expect(
        groups[1].candidates.every((c) => c.targetPartId == 'out-coat'),
        isTrue,
      );

      expectOnlyAvailableAndNotWorn(
        groups: groups,
        current: view,
        wardrobe: demoWardrobe,
      );
    });

    test('同一长袖可同时是 upperInner 与 upperMid 候选，但 targetPartId 不同、槽位各自对应', () {
      final view = coldView();
      final innerGroups = upperLayerCandidates(
        current: view,
        wardrobe: demoWardrobe,
        outer: false,
      );
      final outerGroups = upperLayerCandidates(
        current: view,
        wardrobe: demoWardrobe,
        outer: true,
      );
      final innerGroup = innerGroups.firstWhere(
        (g) => g.target.slot == OutfitPartSlot.upperInner,
      );
      final midGroup = innerGroups.firstWhere(
        (g) => g.target.slot == OutfitPartSlot.upperMid,
      );
      final outerGroup = outerGroups.single;

      // 卫衣（长袖 base）同时是两个槽位的候选：一个换内层，一个换中层。
      final hoodieAsInner = innerGroup.candidates.firstWhere(
        (c) => c.part.id == 'top-hoodie',
      );
      final hoodieAsMid = midGroup.candidates.firstWhere(
        (c) => c.part.id == 'top-hoodie',
      );
      expect(hoodieAsInner.part.slot, OutfitPartSlot.upperInner);
      expect(hoodieAsInner.targetPartId, 'top-longtee');
      expect(hoodieAsMid.part.slot, OutfitPartSlot.upperMid);
      expect(hoodieAsMid.targetPartId, 'out-coat');
      expect(hoodieAsInner.targetPartId, isNot(hoodieAsMid.targetPartId));
      expect(hoodieAsInner.part.name, hoodieAsMid.part.name);

      // 薄外套（长袖 outerLight）既可作为中层候选，也可作为外层候选。
      final lightAsMid = midGroup.candidates.firstWhere(
        (c) => c.part.id == 'out-light',
      );
      final lightAsOuter = outerGroup.candidates.firstWhere(
        (c) => c.part.id == 'out-light',
      );
      expect(lightAsMid.part.slot, OutfitPartSlot.upperMid);
      expect(lightAsMid.targetPartId, 'out-coat');
      expect(lightAsOuter.part.slot, OutfitPartSlot.upperOuter);
      expect(lightAsOuter.targetPartId, 'out-down-s');

      // 同一长袖（保暖秋衣）也同时是两个内层槽位候选。
      for (final id in ['top-thermal', 'top-hoodie']) {
        expect(innerGroup.candidates.any((c) => c.part.id == id), isTrue);
        expect(midGroup.candidates.any((c) => c.part.id == id), isTrue);
      }
    });

    test('连衣裙只换连衣裙/旗袍：普通内搭不混入；没有第二件连衣裙时候选为空', () {
      const dress = ClothingItem(
        id: 'dress-1',
        name: '碎花连衣裙',
        role: LayerRole.base,
        warmth: 4,
        sleeve: Sleeve.short,
        category: 'dress',
      );
      const dress2 = ClothingItem(
        id: 'dress-2',
        name: '针织连衣裙',
        role: LayerRole.base,
        warmth: 5,
        sleeve: Sleeve.long,
        category: 'dress',
      );
      const qipao = ClothingItem(
        id: 'qipao-1',
        name: '红旗袍',
        role: LayerRole.base,
        warmth: 4,
        sleeve: Sleeve.short,
        category: 'qipao',
      );
      final dressView = viewOf([
        partOf(dress, OutfitPartSlot.upperInner),
        partOf(demo('bot-winter'), OutfitPartSlot.lowerOuter),
      ]);
      final wardrobe = [...demoWardrobe, dress2, qipao];

      final dressGroups = upperLayerCandidates(
        current: dressView,
        wardrobe: wardrobe,
        outer: false,
      );
      expect(dressGroups, hasLength(1), reason: '连衣裙没有中层槽位');
      expect(dressGroups.single.target.id, 'dress-1');
      expect(dressGroups.single.target.category, 'dress');
      expect(dressGroups.single.candidates.map((c) => c.part.id), [
        'dress-2',
        'qipao-1',
      ]);
      expect(
        dressGroups.single.candidates.every(
          (c) => c.part.category == 'dress' || c.part.category == 'qipao',
        ),
        isTrue,
      );
      expect(
        dressGroups.single.candidates.any((c) => c.part.category == 'top'),
        isFalse,
        reason: '普通上衣不能把连衣裙换没',
      );

      // 衣柜里只剩当前这件连衣裙：没有可换的，候选为空（不拿普通上衣凑）。
      final noSecondDress = upperLayerCandidates(
        current: dressView,
        wardrobe: demoWardrobe,
        outer: false,
      );
      expect(noSecondDress.single.candidates, isEmpty);

      // 普通内搭（当前不是连衣裙）：连衣裙/旗袍不能混进内层候选。
      final normalView = coldView();
      final normalGroups = upperLayerCandidates(
        current: normalView,
        wardrobe: wardrobe,
        outer: false,
      );
      final normalInner = normalGroups.firstWhere(
        (g) => g.target.slot == OutfitPartSlot.upperInner,
      );
      expect(
        normalInner.candidates.any(
          (c) => c.part.category == 'dress' || c.part.category == 'qipao',
        ),
        isFalse,
      );
      expect(
        normalInner.candidates.any((c) => c.part.category == 'top'),
        isTrue,
      );
    });

    test('只有内层没有外层：内层有分组、外层为空；没有上身占用时两层都为空', () {
      final innerOnly = viewOf([
        partOf(demo('top-longtee'), OutfitPartSlot.upperInner),
        partOf(demo('out-coat'), OutfitPartSlot.upperMid),
        partOf(demo('bot-winter'), OutfitPartSlot.lowerOuter),
      ]);
      expect(
        upperLayerCandidates(
          current: innerOnly,
          wardrobe: demoWardrobe,
          outer: false,
        ).map((g) => g.target.slot),
        [OutfitPartSlot.upperInner, OutfitPartSlot.upperMid],
      );
      expect(
        upperLayerCandidates(
          current: innerOnly,
          wardrobe: demoWardrobe,
          outer: true,
        ),
        isEmpty,
        reason: '没有外层占用槽位 → 外层组为空（不增删层）',
      );

      // 只有下装/鞋/头/配件：两层都没有占用槽位。
      final lowerOnly = viewOf([
        partOf(demo('bot-winter'), OutfitPartSlot.lowerOuter),
        const OutfitPartView(
          id: 'acc-beanie',
          name: '棉帽',
          slot: OutfitPartSlot.head,
          category: 'hat',
        ),
        const OutfitPartView(
          id: 'acc-scarf',
          name: '围巾',
          slot: OutfitPartSlot.accessory,
          category: 'scarf',
        ),
        outfitPartFromShoe(demoShoes.first),
      ]);
      expect(
        upperLayerCandidates(
          current: lowerOnly,
          wardrobe: demoWardrobe,
          outer: true,
        ),
        isEmpty,
      );
      expect(
        upperLayerCandidates(
          current: lowerOnly,
          wardrobe: demoWardrobe,
          outer: false,
        ),
        isEmpty,
      );
    });
  });

  group('分组边界', () {
    test('同一槽位有多个当前件时逐个 target 分组，候选 targetPartId 各自指向自己', () {
      // 数据模型里同一槽位最多一件；这里验证即使出现多件也不会漏列/错指。
      final view = viewOf([
        partOf(demo('top-tee'), OutfitPartSlot.upperInner),
        partOf(demo('top-thermal'), OutfitPartSlot.upperInner),
      ]);
      final groups = upperLayerCandidates(
        current: view,
        wardrobe: demoWardrobe,
        outer: false,
      );
      expect(groups, hasLength(2));
      expect(groups.map((g) => g.target.id), ['top-tee', 'top-thermal']);
      for (final group in groups) {
        expect(group.candidates.map((c) => c.part.id), [
          'top-longtee',
          'top-hoodie',
        ], reason: '两件当前内搭都已穿，候选一样但不包含它们自己');
        expect(
          group.candidates.every((c) => c.targetPartId == group.target.id),
          isTrue,
        );
        expect(group.candidates.any((c) => c.part.id == 'top-tee'), isFalse);
        expect(
          group.candidates.any((c) => c.part.id == 'top-thermal'),
          isFalse,
        );
      }
      // 同一件候选出现在两个分组里，但 targetPartId 不同。
      final asFirst = groups[0].candidates.firstWhere(
        (c) => c.part.id == 'top-hoodie',
      );
      final asSecond = groups[1].candidates.firstWhere(
        (c) => c.part.id == 'top-hoodie',
      );
      expect(asFirst.targetPartId, 'top-tee');
      expect(asSecond.targetPartId, 'top-thermal');
    });

    test('传入空衣柜：分组仍按占用槽位列出，但候选为空', () {
      final view = coldView();
      final outer = upperLayerCandidates(
        current: view,
        wardrobe: const [],
        outer: true,
      );
      final inner = upperLayerCandidates(
        current: view,
        wardrobe: const [],
        outer: false,
      );
      expect(outer, hasLength(1));
      expect(outer.single.candidates, isEmpty);
      expect(inner, hasLength(2));
      expect(inner.every((g) => g.candidates.isEmpty), isTrue);
    });
  });
}
