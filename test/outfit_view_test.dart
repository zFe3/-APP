import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/models.dart';
import 'package:student_overview/domain/outfit_candidates.dart';
import 'package:student_overview/domain/outfit_service.dart';
import 'package:student_overview/domain/outfit_view.dart';
import 'package:student_overview/domain/weather_digest.dart';

OutfitRecommendation _recAt(
  double feels, {
  List<ClothingItem> wardrobe = demoWardrobe,
  List<ShoeItem> shoes = demoShoes,
}) {
  return const OutfitService().recommend(
    digest: WeatherDigest(feels: feels, windScale: 3, precipProb: 20),
    wardrobe: wardrobe,
    shoes: shoes,
  )!;
}

void main() {
  group('OutfitView 从推荐映射', () {
    test('把算法推荐映射成部件、天气、时间线、提示与体感', () {
      final rec = _recAt(-10);
      final view = OutfitView.fromRecommendation(rec);

      expect(view.fitLabel, rec.fitLabel);
      expect(view.zoneLine, outfitZoneLine(rec.solution.zones!));
      expect(view.windScale, 3);
      expect(view.precipProb, 20);
      expect(view.feels, rec.digest.commuteFeels);
      expect(view.isPe, rec.solution.isPe);
      expect(view.warnings, rec.warnings);
      expect(view.gaps, rec.gaps);
      expect(
        view.timeline.map((t) => t.label),
        rec.timeline.map((p) => p.label),
      );

      expect(
        view.firstInSlot(OutfitPartSlot.upperInner)!.id,
        rec.solution.base.id,
      );
      expect(view.shoe!.id, rec.shoes.shoe!.id);
      expect(
        view.firstInSlot(OutfitPartSlot.upperOuter)?.id,
        rec.solution.outer?.id,
      );
      expect(
        view.parts.any((p) => p.slot == OutfitPartSlot.upperOuter),
        isTrue,
      );
      expect(view.hasOnePiece, rec.solution.bottom == null);
    });

    test('配件按头部/配件分层，可选配件带 isOptional 且仍保留名称', () {
      final rec = _recAt(-10);
      final view = OutfitView.fromRecommendation(rec);
      final accessories = rec.solution.accessories;
      expect(accessories, isNotEmpty);
      for (final a in accessories) {
        final p = view.partById(a.id);
        expect(p, isNotNull);
        expect(p!.isOptional, isFalse);
        expect(p.name, a.name);
      }
      final optional = rec.solution.optionalAccessories;
      for (final a in optional) {
        final p = view.partById(a.id);
        if (p != null) expect(p.isOptional, isTrue);
      }
    });
  });

  group('手动替换', () {
    test('换掉外层：标记手动、更新 fitLabel 并给非阻塞提示，旧时间线清空', () {
      final rec = _recAt(-10);
      final view = OutfitView.fromRecommendation(rec);
      final target = view.firstInSlot(OutfitPartSlot.upperOuter)!;
      final replacement = outfitPartFromClothing(
        demoWardrobe.firstWhere((c) => c.id == 'out-light'),
        OutfitPartSlot.upperOuter,
      );

      final next = view.replaceTarget(
        targetPartId: target.id,
        replacement: replacement,
      );

      expect(next, isNot(same(view)));
      expect(next.firstInSlot(OutfitPartSlot.upperOuter)!.name, '薄外套');
      expect(next.isManual, isTrue);
      expect(next.fitLabel, kManualFitLabel);
      expect(next.manualHint, kManualOutfitHint);
      expect(next.zoneLine, isNull);
      expect(next.timeline, isEmpty);
      expect(next.warnings, isEmpty);
      expect(next.gaps, isEmpty);
      expect(next.windScale, view.windScale, reason: '天气上下文保留');
    });

    test('换配件只替换目标件，其它层原样保留；槽位不符不生效', () {
      final rec = _recAt(-10);
      final view = OutfitView.fromRecommendation(rec);
      final target = view.parts.firstWhere(
        (p) =>
            (p.slot == OutfitPartSlot.accessory ||
                p.slot == OutfitPartSlot.head) &&
            !p.isOptional,
      );
      final replacement = target.copyWith(id: 'c99', name: '新围巾');
      final next = view.replaceTarget(
        targetPartId: target.id,
        replacement: replacement,
      );
      expect(next.partById('c99')?.name, '新围巾');
      expect(next.partById(target.id), isNull);
      expect(next.parts.length, view.parts.length);
      expect(
        next.parts.where((p) => p.id != 'c99').map((p) => p.name),
        view.parts.where((p) => p.id != target.id).map((p) => p.name),
      );

      final wrongSlot = replacement.copyWith(slot: OutfitPartSlot.shoe);
      final unchanged = view.replaceTarget(
        targetPartId: target.id,
        replacement: wrongSlot,
      );
      expect(unchanged, same(view));
    });

    test('换鞋：鞋仍在 parts 末尾且 id/品类更新', () {
      final rec = _recAt(-10);
      final view = OutfitView.fromRecommendation(rec);
      final target = view.shoe!;
      final replacement = outfitPartFromShoe(
        demoShoes.firstWhere((s) => s.id == 'shoe-rainboot'),
      );
      final next = view.replaceTarget(
        targetPartId: target.id,
        replacement: replacement,
      );
      expect(next.shoe!.name, '雨靴');
      expect(next.shoe!.category, ShoeCategory.rainBoot.name);
      expect(next.isManual, isTrue);
    });
  });

  group('锁定快照 JSON', () {
    test('toJson/fromJson 往返保留部件、时间线、提示、体感、手动标记', () {
      final rec = _recAt(-10);
      final view = OutfitView.fromRecommendation(rec);
      final manual = view.replaceTarget(
        targetPartId: view.firstInSlot(OutfitPartSlot.upperInner)!.id,
        replacement: outfitPartFromClothing(
          demoWardrobe.firstWhere((c) => c.id == 'top-hoodie'),
          OutfitPartSlot.upperInner,
        ),
      );
      final restored = OutfitView.fromJson(manual.toJson());

      expect(restored.parts.length, manual.parts.length);
      expect(restored.parts.map((p) => p.id), manual.parts.map((p) => p.id));
      expect(
        restored.parts.map((p) => p.name),
        manual.parts.map((p) => p.name),
      );
      expect(restored.parts.first.category, manual.parts.first.category);
      expect(restored.fitLabel, kManualFitLabel);
      expect(restored.manualHint, kManualOutfitHint);
      expect(restored.isManual, isTrue);
      expect(restored.zoneLine, isNull);
      expect(restored.windScale, view.windScale);
      expect(restored.precipProb, view.precipProb);
      expect(restored.feels, view.feels);
      expect(restored.timeline, isEmpty);
      expect(restored.warnings, isEmpty);
      expect(restored.rNeed, view.rNeed);
    });

    test('快照缺字段时降级不抛异常（旧/损坏快照不拦首页）', () {
      final restored = OutfitView.fromJson({
        'parts': [
          {'id': 'c1', 'name': '旧外套', 'slot': 'no-such-slot'},
          'not-a-map',
        ],
        'fitLabel': '刚刚好',
      });
      expect(restored.parts, hasLength(1));
      expect(restored.parts.single.name, '旧外套');
      expect(restored.parts.single.slot, OutfitPartSlot.accessory);
      expect(restored.windScale, 0);
      expect(restored.precipProb, 0);
      expect(restored.timeline, isEmpty);
      expect(restored.warnings, isEmpty);
      expect(restored.isManual, isFalse);
    });
  });

  group('手动备选', () {
    test('外层的备选只列外层衣、排除当前与已穿件、按可穿列表给', () {
      final rec = _recAt(-10);
      final view = OutfitView.fromRecommendation(rec);
      final target = view.firstInSlot(OutfitPartSlot.upperOuter)!;
      final available = demoWardrobe
          .where((c) => !view.parts.any((p) => p.id == c.id))
          .toList();
      final candidates = candidatesForPart(
        target: target,
        current: view,
        wardrobe: available,
        shoes: demoShoes,
      );
      expect(candidates, isNotEmpty);
      expect(
        candidates.every((c) => c.part.slot == OutfitPartSlot.upperOuter),
        isTrue,
      );
      expect(candidates.every((c) => c.targetPartId == target.id), isTrue);
      expect(
        candidates.every((c) => available.any((a) => a.id == c.part.id)),
        isTrue,
      );
      expect(candidates.any((c) => c.part.id == target.id), isFalse);
      expect(
        candidates.any(
          (c) => c.part.id == view.firstInSlot(OutfitPartSlot.upperInner)!.id,
        ),
        isFalse,
      );
    });

    test('内层备选：普通内搭不混入连衣裙；连衣裙只换连衣裙', () {
      final rec = _recAt(-10);
      final view = OutfitView.fromRecommendation(rec);
      final target = view.firstInSlot(OutfitPartSlot.upperInner)!;
      final wardrobe = [
        ...demoWardrobe,
        const ClothingItem(
          id: 'dress-1',
          name: '碎花连衣裙',
          role: LayerRole.base,
          warmth: 4,
          sleeve: Sleeve.short,
          category: 'dress',
        ),
      ];
      final normal = candidatesForPart(
        target: target,
        current: view,
        wardrobe: wardrobe,
        shoes: demoShoes,
      );
      expect(normal.any((c) => c.part.category == 'dress'), isFalse);
      expect(normal.any((c) => c.part.category == 'top'), isTrue);

      // 当前是连衣裙时，只给连衣裙/旗袍，不拿普通上衣把下身换没。
      final dressView = OutfitView(
        parts: [
          outfitPartFromClothing(wardrobe.last, OutfitPartSlot.upperInner),
        ],
        fitLabel: '刚刚好',
        windScale: 2,
        precipProb: 0,
        feels: 10,
        showFeels: false,
        isPe: false,
      );
      final dressTarget = dressView.firstInSlot(OutfitPartSlot.upperInner)!;
      final onlyDress = candidatesForPart(
        target: dressTarget,
        current: dressView,
        wardrobe: wardrobe,
        shoes: demoShoes,
      );
      expect(onlyDress, isEmpty, reason: '衣柜里没有第二件连衣裙');
    });

    test('鞋的备选只列未穿的鞋；头部/配件按同品类给', () {
      final rec = _recAt(-10);
      final view = OutfitView.fromRecommendation(rec);
      final shoeTarget = view.shoe!;
      final shoes = [
        ShoeItem(
          id: shoeTarget.id,
          name: shoeTarget.name,
          category: ShoeCategory.values.byName(shoeTarget.category),
        ),
        const ShoeItem(
          id: 'shoe-new',
          name: '新跑鞋',
          category: ShoeCategory.running,
        ),
      ];
      final shoeCandidates = candidatesForPart(
        target: shoeTarget,
        current: view,
        wardrobe: demoWardrobe,
        shoes: shoes,
      );
      expect(shoeCandidates.map((c) => c.part.id), ['shoe-new']);
      expect(shoeCandidates.single.part.slot, OutfitPartSlot.shoe);

      final accessories = [
        ...demoWardrobe,
        const ClothingItem(
          id: 'c-scarf',
          name: '红围巾',
          role: LayerRole.accessory,
          warmth: 6,
          category: 'scarf',
        ),
        const ClothingItem(
          id: 'c-hat',
          name: '毛线帽',
          role: LayerRole.accessory,
          warmth: 6,
          category: 'hat',
        ),
        const ClothingItem(
          id: 'c-glove',
          name: '皮手套',
          role: LayerRole.accessory,
          warmth: 5,
          category: 'gloves',
        ),
      ];
      final scarfTarget = const OutfitPartView(
        id: 'acc-scarf',
        name: '围巾',
        slot: OutfitPartSlot.accessory,
        category: 'scarf',
      );
      final scarfCandidates = candidatesForPart(
        target: scarfTarget,
        current: view,
        wardrobe: accessories,
        shoes: demoShoes,
      );
      expect(scarfCandidates.map((c) => c.part.name), ['红围巾']);
      expect(scarfCandidates.single.part.slot, OutfitPartSlot.accessory);

      final hatTarget = const OutfitPartView(
        id: 'acc-beanie',
        name: '棉帽',
        slot: OutfitPartSlot.head,
        category: 'hat',
      );
      final hatCandidates = candidatesForPart(
        target: hatTarget,
        current: view,
        wardrobe: accessories,
        shoes: demoShoes,
      );
      expect(hatCandidates.map((c) => c.part.name), ['毛线帽']);
      expect(hatCandidates.single.part.slot, OutfitPartSlot.head);
    });

    test('中层备选只列长袖内搭/薄外套，不列短袖与裤子', () {
      final rec = _recAt(-10);
      final view = OutfitView.fromRecommendation(rec);
      final target =
          view.firstInSlot(OutfitPartSlot.upperMid) ??
          const OutfitPartView(
            id: 'c-mid',
            name: '中层',
            slot: OutfitPartSlot.upperMid,
            category: 'top',
          );
      final candidates = candidatesForPart(
        target: target,
        current: view,
        wardrobe: demoWardrobe,
        shoes: demoShoes,
      );
      expect(candidates, isNotEmpty);
      expect(
        candidates.every(
          (c) =>
              c.part.sleeve == Sleeve.long.name &&
              (c.part.category == 'top' || c.part.category == 'coat'),
        ),
        isTrue,
      );
      expect(candidates.any((c) => c.part.name == '薄短袖'), isFalse);
      expect(candidates.any((c) => c.part.name == '厚裤子'), isFalse);
    });
  });

  test('手动方案的投票键随部件与体感变化', () {
    final rec = _recAt(-10);
    final view = OutfitView.fromRecommendation(rec);
    final target = view.firstInSlot(OutfitPartSlot.upperOuter)!;
    final next = view.replaceTarget(
      targetPartId: target.id,
      replacement: outfitPartFromClothing(
        demoWardrobe.firstWhere((c) => c.id == 'out-light'),
        OutfitPartSlot.upperOuter,
      ),
    );
    expect(outfitViewVoteKey(view), isNot(outfitViewVoteKey(next)));
    final otherFeels = OutfitView(
      parts: view.parts,
      fitLabel: view.fitLabel,
      windScale: view.windScale,
      precipProb: view.precipProb,
      feels: view.feels + 3,
      showFeels: view.showFeels,
      isPe: view.isPe,
    );
    expect(outfitViewVoteKey(view), isNot(outfitViewVoteKey(otherFeels)));
  });
}
