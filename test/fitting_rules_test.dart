import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/wardrobe_repository.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/fitting.dart';
import 'package:student_overview/domain/models.dart';
import 'package:student_overview/domain/outfit_service.dart';
import 'package:student_overview/domain/outfit_view.dart';
import 'package:student_overview/domain/thermal_model.dart';
import 'package:student_overview/domain/weather_digest.dart';

/// R22 试衣间域规则 + 评估口径单测。
///
/// 覆盖：衣柜件分组/标签/槽位、位置兼容与拒绝句、自动落位、穿/换/卸、
/// 与推荐同口径的评估（rNeed/rWear/detailLabel/结论）、缺件提示、配件保暖、
/// 越规则提示，以及手动方案视图。
void main() {
  const service = OutfitService();

  // ── 夹具与助手 ─────────────────────────────────────────────────────────

  WeatherDigest digest(double feels, {int wind = 3, double pop = 20}) =>
      WeatherDigest(feels: feels, windScale: wind, precipProb: pop);

  OutfitRecommendation recAt(
    double feels, {
    int wind = 3,
    double pop = 20,
    List<ClothingItem> wardrobe = demoWardrobe,
    List<ShoeItem> shoes = demoShoes,
    double rBias = 0,
    Activity activity = Activity.lesson,
    PeVenue? peVenue,
  }) =>
      service.recommend(
        digest: digest(feels, wind: wind, pop: pop),
        wardrobe: wardrobe,
        shoes: shoes,
        rBias: rBias,
        activity: activity,
        peVenue: peVenue,
      )!;

  /// 与 `OutfitService._input` 同口径：体感取 `commuteFeels`，降水百分数 / 100。
  WeatherInput weatherOf(
    WeatherDigest d, {
    Activity activity = Activity.lesson,
    PeVenue? peVenue,
  }) =>
      fittingWeatherInput(
        commuteFeels: d.commuteFeels,
        windScale: d.windScale,
        precipProbPct: d.precipProb,
        activity: activity,
        peVenue: peVenue,
      );

  FittingContext contextOf({
    List<ClothingItem> wardrobe = demoWardrobe,
    List<ShoeItem> shoes = demoShoes,
  }) =>
      FittingContext(wardrobe: wardrobe, shoes: shoes);

  ClothingItem clothing(String id) =>
      demoWardrobe.firstWhere((c) => c.id == id);

  OutfitPartView part(String id, OutfitPartSlot slot) =>
      outfitPartFromClothing(clothing(id), slot);

  OutfitPartView shoePart([int index = 0]) =>
      outfitPartFromShoe(demoShoes[index]);

  OutfitView viewOf(List<OutfitPartView> parts) => OutfitView(
        parts: parts,
        fitLabel: '',
        windScale: 2,
        precipProb: 0,
        feels: 0,
        showFeels: false,
        isPe: false,
      );

  FittingEvaluation evaluate(
    OutfitView view, {
    double feels = 10,
    int wind = 2,
    double pop = 0,
    double rBias = 0,
    FittingContext? context,
    Activity activity = Activity.lesson,
    PeVenue? peVenue,
  }) =>
      evaluateFitting(
        view: view,
        context: context ?? contextOf(),
        weather: WeatherInput(
          feelsC: feels,
          windScale: wind,
          precipProb: pop,
          activity: activity,
          peVenue: peVenue,
        ),
        rBias: rBias,
      );

  FittingConclusion conclusionOfLabel(String label) {
    if (label.contains('偏薄') || label.contains('略薄')) {
      return FittingConclusion.cold;
    }
    if (label.contains('偏厚') || label.contains('略厚')) {
      return FittingConclusion.hot;
    }
    return FittingConclusion.right;
  }

  // ── 1. 衣柜件：分组 / 层标签 / 槽位标签 / 允许槽位 ─────────────────────

  group('FittingItem 分组与标签', () {
    test('上装：base 短/长/连体、薄外套长/短、羽绒、壳的分组/层标签/槽位标签/允许槽位', () {
      final tee = FittingItem.clothing(clothing('top-tee'));
      expect(tee.isShoe, isFalse);
      expect(tee.isAccessory, isFalse);
      expect(tee.group, FittingGroup.upperInner);
      expect(tee.layerTag, '内层');
      expect(tee.slotTag, '上身内层');
      expect(tee.allowedSlots, [OutfitPartSlot.upperInner]);
      expect(tee.accessoryKind, isNull);
      expect(tee.isOptionalAccessory, isFalse);

      final longTee = FittingItem.clothing(clothing('top-longtee'));
      expect(longTee.group, FittingGroup.upperInner);
      expect(longTee.layerTag, '内层/中层');
      expect(longTee.slotTag, '上身内层');
      expect(
        longTee.allowedSlots,
        [OutfitPartSlot.upperInner, OutfitPartSlot.upperMid],
      );

      const dress = ClothingItem(
        id: 'c-dress',
        name: '碎花连衣裙',
        role: LayerRole.base,
        warmth: 5,
        sleeve: Sleeve.short,
        category: 'dress',
      );
      const qipao = ClothingItem(
        id: 'c-qipao',
        name: '旗袍',
        role: LayerRole.base,
        warmth: 5,
        sleeve: Sleeve.long,
        category: 'qipao',
      );
      for (final c in [dress, qipao]) {
        final it = FittingItem.clothing(c);
        expect(it.group, FittingGroup.upperInner);
        expect(it.layerTag, '内层·连体');
        expect(it.slotTag, '上身内层');
        expect(
          it.allowedSlots,
          [OutfitPartSlot.upperInner],
          reason: '连体衣只进内层，不能叠中层',
        );
      }

      final lightLong = FittingItem.clothing(clothing('out-light'));
      expect(lightLong.group, FittingGroup.upperOuter);
      expect(lightLong.layerTag, '外层/中层');
      expect(lightLong.slotTag, '上身外层');
      expect(
        lightLong.allowedSlots,
        [OutfitPartSlot.upperOuter, OutfitPartSlot.upperMid],
      );

      const shortCoat = ClothingItem(
        id: 'c-shortcoat',
        name: '短袖薄外套',
        role: LayerRole.outerLight,
        warmth: 4,
        sleeve: Sleeve.short,
        category: 'coat',
      );
      final lightShort = FittingItem.clothing(shortCoat);
      expect(lightShort.group, FittingGroup.upperOuter);
      expect(lightShort.layerTag, '外层');
      expect(lightShort.slotTag, '上身外层');
      expect(lightShort.allowedSlots, [OutfitPartSlot.upperOuter]);

      final down = FittingItem.clothing(clothing('out-down-s'));
      expect(down.group, FittingGroup.upperOuter);
      expect(down.layerTag, '外层');
      expect(down.slotTag, '上身外层');
      expect(down.allowedSlots, [OutfitPartSlot.upperOuter]);

      final shell = FittingItem.clothing(clothing('out-shell'));
      expect(shell.group, FittingGroup.upperOuter);
      expect(shell.layerTag, '外层壳');
      expect(shell.slotTag, '上身外壳');
      expect(shell.allowedSlots, [OutfitPartSlot.upperShell]);
    });

    test('下装/鞋/配件：分组/层标签/槽位标签/允许槽位、配件品类归一与可选配件', () {
      final bottom = FittingItem.clothing(clothing('bot-thick'));
      expect(bottom.group, FittingGroup.lower);
      expect(bottom.layerTag, '下装');
      expect(bottom.slotTag, '下装');
      expect(bottom.allowedSlots, [OutfitPartSlot.lowerOuter]);

      final bottomInner = FittingItem.clothing(clothing('bot-thermal'));
      expect(bottomInner.group, FittingGroup.lower);
      expect(bottomInner.layerTag, '下装内层');
      expect(bottomInner.slotTag, '下装内层');
      expect(bottomInner.allowedSlots, [OutfitPartSlot.lowerInner]);

      final shoe = FittingItem.shoe(demoShoes.first);
      expect(shoe.isShoe, isTrue);
      expect(shoe.isAccessory, isFalse);
      expect(shoe.group, FittingGroup.shoe);
      expect(shoe.layerTag, '鞋');
      expect(shoe.slotTag, '鞋');
      expect(shoe.allowedSlots, [OutfitPartSlot.shoe]);
      expect(shoe.accessoryKind, isNull);
      expect(shoe.isOptionalAccessory, isFalse);
      expect(shoe.color, isNull);
      expect(shoe.category, ShoeCategory.running.name);
      expect(shoe.warmth, 4);

      const hat = ClothingItem(
        id: 'c-hat',
        name: '毛线帽',
        role: LayerRole.accessory,
        warmth: 6,
        category: 'hat',
      );
      const glasses = ClothingItem(
        id: 'c-glasses',
        name: '墨镜',
        role: LayerRole.accessory,
        warmth: 1,
        category: 'sunglasses',
      );
      const scarf = ClothingItem(
        id: 'c-scarf',
        name: '红围巾',
        role: LayerRole.accessory,
        warmth: 6,
        category: 'scarf',
      );
      const gloves = ClothingItem(
        id: 'c-gloves',
        name: '皮手套',
        role: LayerRole.accessory,
        warmth: 5,
        category: 'gloves',
      );
      const sleevelet = ClothingItem(
        id: 'c-sleevelet',
        name: '袖套',
        role: LayerRole.accessory,
        warmth: 3,
        category: 'sleevelet',
      );
      const other = ClothingItem(
        id: 'c-other',
        name: '随身小包',
        role: LayerRole.accessory,
        warmth: 2,
        category: 'other',
      );
      const misc = ClothingItem(
        id: 'c-misc',
        name: '护身符',
        role: LayerRole.accessory,
        warmth: 1,
        category: 'accessory',
      );

      final hatItem = FittingItem.clothing(hat);
      expect(hatItem.group, FittingGroup.head);
      expect(hatItem.layerTag, '头部');
      expect(hatItem.slotTag, '帽子/墨镜');
      expect(hatItem.allowedSlots, [OutfitPartSlot.head]);
      expect(hatItem.accessoryKind, 'hat');
      expect(hatItem.isOptionalAccessory, isFalse);

      final glassesItem = FittingItem.clothing(glasses);
      expect(glassesItem.group, FittingGroup.head);
      expect(glassesItem.layerTag, '头部');
      expect(glassesItem.slotTag, '帽子/墨镜');
      expect(glassesItem.allowedSlots, [OutfitPartSlot.head]);
      expect(glassesItem.accessoryKind, 'sunglasses');

      final scarfItem = FittingItem.clothing(scarf);
      expect(scarfItem.group, FittingGroup.accessory);
      expect(scarfItem.layerTag, '配件');
      expect(scarfItem.slotTag, '配件');
      expect(scarfItem.allowedSlots, [OutfitPartSlot.accessory]);
      expect(scarfItem.accessoryKind, 'scarf');

      expect(FittingItem.clothing(gloves).accessoryKind, 'gloves');
      expect(FittingItem.clothing(gloves).group, FittingGroup.accessory);
      expect(FittingItem.clothing(sleevelet).accessoryKind, 'sleevelet');
      expect(FittingItem.clothing(sleevelet).group, FittingGroup.accessory);

      // other 与 accessory 归一成同一类「其它配件」，可互相替换
      final otherItem = FittingItem.clothing(other);
      final miscItem = FittingItem.clothing(misc);
      expect(otherItem.accessoryKind, 'other');
      expect(miscItem.accessoryKind, 'other');
      expect(otherItem.group, FittingGroup.accessory);
      expect(miscItem.group, FittingGroup.accessory);
      expect(otherItem.allowedSlots, [OutfitPartSlot.accessory]);

      // 可选配件：只有配件 + rOverride == 0 才算
      const optHat = ClothingItem(
        id: 'c-opt-hat',
        name: '装饰帽',
        role: LayerRole.accessory,
        warmth: 2,
        category: 'hat',
        rOverride: 0,
      );
      const zeroGarment = ClothingItem(
        id: 'c-zero-garment',
        name: '零热阻内搭',
        role: LayerRole.base,
        warmth: 5,
        sleeve: Sleeve.short,
        rOverride: 0,
      );
      expect(FittingItem.clothing(optHat).isOptionalAccessory, isTrue);
      expect(FittingItem.clothing(hat).isOptionalAccessory, isFalse);
      expect(FittingItem.clothing(zeroGarment).isOptionalAccessory, isFalse);
      expect(FittingItem.clothing(zeroGarment).allowedSlots,
          [OutfitPartSlot.upperInner]);

      // 分组/区域顺序与文案（右侧分组头、拒绝句都用它）
      expect(kFittingGroupOrder, [
        FittingGroup.upperInner,
        FittingGroup.upperOuter,
        FittingGroup.lower,
        FittingGroup.shoe,
        FittingGroup.head,
        FittingGroup.accessory,
      ]);
      expect(
        [for (final g in kFittingGroupOrder) fittingGroupLabel(g)],
        ['上身内层', '上身外层', '下装', '鞋', '头部（帽·墨镜）', '配件'],
      );
      expect(
        [for (final z in kFittingZoneOrder) fittingZoneLabel(z)],
        ['头部', '上身', '下装', '脚', '配件'],
      );
    });
  });

  // ── 2. 位置兼容与拒绝句 ────────────────────────────────────────────────

  group('位置兼容与拒绝句', () {
    test('位置兼容矩阵：上装→上身、下装→下装、鞋→脚、配件→头部或配件', () {
      final upperItems = [
        for (final id in [
          'top-tee',
          'top-longtee',
          'out-light',
          'out-coat',
          'out-down-s',
          'out-shell',
        ])
          FittingItem.clothing(clothing(id)),
      ];
      for (final item in upperItems) {
        expect(fittingItemFitsZone(item, FittingZone.upper), isTrue,
            reason: '${item.name} 应能放到上身');
        for (final zone in [
          FittingZone.head,
          FittingZone.lower,
          FittingZone.feet,
          FittingZone.accessory,
        ]) {
          expect(fittingItemFitsZone(item, zone), isFalse,
              reason: '${item.name} 不应能放到 ${fittingZoneLabel(zone)}');
        }
      }

      for (final id in ['bot-thick', 'bot-thermal']) {
        final item = FittingItem.clothing(clothing(id));
        expect(fittingItemFitsZone(item, FittingZone.lower), isTrue);
        for (final zone in [
          FittingZone.head,
          FittingZone.upper,
          FittingZone.feet,
          FittingZone.accessory,
        ]) {
          expect(fittingItemFitsZone(item, zone), isFalse,
              reason: '${item.name} 不应能放到 ${fittingZoneLabel(zone)}');
        }
      }

      final shoe = FittingItem.shoe(demoShoes.first);
      expect(fittingItemFitsZone(shoe, FittingZone.feet), isTrue);
      for (final zone in [
        FittingZone.head,
        FittingZone.upper,
        FittingZone.lower,
        FittingZone.accessory,
      ]) {
        expect(fittingItemFitsZone(shoe, zone), isFalse);
      }

      // 配件：头部与配件区都兼容（帽/墨镜落头部，其余落配件）
      final accessories = [
        FittingItem.clothing(const ClothingItem(
          id: 'c-hat',
          name: '毛线帽',
          role: LayerRole.accessory,
          warmth: 6,
          category: 'hat',
        )),
        FittingItem.clothing(const ClothingItem(
          id: 'c-scarf',
          name: '围巾',
          role: LayerRole.accessory,
          warmth: 6,
          category: 'scarf',
        )),
      ];
      for (final item in accessories) {
        expect(fittingItemFitsZone(item, FittingZone.head), isTrue);
        expect(fittingItemFitsZone(item, FittingZone.accessory), isTrue);
        expect(fittingItemFitsZone(item, FittingZone.upper), isFalse);
        expect(fittingItemFitsZone(item, FittingZone.lower), isFalse);
        expect(fittingItemFitsZone(item, FittingZone.feet), isFalse);
      }
    });

    test('位置不兼容的中文拒绝句（鞋→上身、外层→脚、下装→上身…）', () {
      final shoe = FittingItem.shoe(demoShoes.first);
      expect(fittingRejectionMessage(shoe, FittingZone.upper), '这双鞋不能放到上身');
      expect(fittingRejectionMessage(shoe, FittingZone.lower), '这双鞋不能放到下装');
      expect(fittingRejectionMessage(shoe, FittingZone.head), '这双鞋不能放到头部');
      expect(fittingRejectionMessage(shoe, FittingZone.accessory), '这双鞋不能放到配件');

      final outerItems = [
        FittingItem.clothing(clothing('out-light')),
        FittingItem.clothing(clothing('out-down-s')),
        FittingItem.clothing(clothing('out-shell')),
      ];
      for (final item in outerItems) {
        expect(fittingRejectionMessage(item, FittingZone.feet), '这件外套不能放到脚');
        expect(fittingRejectionMessage(item, FittingZone.lower), '这件外套不能放到下装');
        expect(fittingRejectionMessage(item, FittingZone.head), '这件外套不能放到头部');
      }

      final bottom = FittingItem.clothing(clothing('bot-thick'));
      expect(fittingRejectionMessage(bottom, FittingZone.upper), '这条下装不能放到上身');
      expect(fittingRejectionMessage(bottom, FittingZone.feet), '这条下装不能放到脚');
      expect(fittingRejectionMessage(bottom, FittingZone.head), '这条下装不能放到头部');

      final bottomInner = FittingItem.clothing(clothing('bot-thermal'));
      expect(
        fittingRejectionMessage(bottomInner, FittingZone.upper),
        '这条秋裤不能放到上身',
      );

      final top = FittingItem.clothing(clothing('top-longtee'));
      expect(fittingRejectionMessage(top, FittingZone.lower), '这件上衣不能放到下装');
      expect(fittingRejectionMessage(top, FittingZone.feet), '这件上衣不能放到脚');
      expect(fittingRejectionMessage(top, FittingZone.head), '这件上衣不能放到头部');

      const dress = ClothingItem(
        id: 'c-dress',
        name: '背带裙',
        role: LayerRole.base,
        warmth: 5,
        sleeve: Sleeve.short,
        category: 'dress',
      );
      expect(
        fittingRejectionMessage(FittingItem.clothing(dress), FittingZone.lower),
        '这件连体衣不能放到下装',
      );

      final scarf = FittingItem.clothing(const ClothingItem(
        id: 'c-scarf',
        name: '围巾',
        role: LayerRole.accessory,
        warmth: 6,
        category: 'scarf',
      ));
      expect(fittingRejectionMessage(scarf, FittingZone.upper), '这个配件不能放到上身');
      expect(fittingRejectionMessage(scarf, FittingZone.lower), '这个配件不能放到下装');
      expect(fittingRejectionMessage(scarf, FittingZone.feet), '这个配件不能放到脚');
    });
  });

  // ── 3. 自动落位 ────────────────────────────────────────────────────────

  group('自动落位', () {
    test('base：短袖/长袖/连体衣→内层；长袖占内层后→中层；内层+中层都占→替换内层', () {
      final ctx = contextOf();
      final empty = viewOf(const []);
      final tee = FittingItem.clothing(clothing('top-tee'));
      final longTee = FittingItem.clothing(clothing('top-longtee'));
      final thermal = FittingItem.clothing(clothing('top-thermal'));
      final hoodie = FittingItem.clothing(clothing('top-hoodie'));
      const dress = ClothingItem(
        id: 'c-dress',
        name: '连衣裙',
        role: LayerRole.base,
        warmth: 5,
        sleeve: Sleeve.long,
        category: 'dress',
      );
      final dressItem = FittingItem.clothing(dress);

      expect(fittingAutoSlot(item: tee, current: empty, context: ctx),
          OutfitPartSlot.upperInner);
      expect(fittingAutoSlot(item: longTee, current: empty, context: ctx),
          OutfitPartSlot.upperInner);
      expect(fittingAutoSlot(item: dressItem, current: empty, context: ctx),
          OutfitPartSlot.upperInner);

      // 长袖：内层已占、中层空 → 中层
      final innerOnly = viewOf([
        part('top-longtee', OutfitPartSlot.upperInner),
        part('bot-thick', OutfitPartSlot.lowerOuter),
      ]);
      expect(fittingAutoSlot(item: hoodie, current: innerOnly, context: ctx),
          OutfitPartSlot.upperMid);
      expect(fittingAutoSlot(item: thermal, current: innerOnly, context: ctx),
          OutfitPartSlot.upperMid);

      // 短袖 / 连体衣只进内层（已占则替换内层）
      expect(fittingAutoSlot(item: tee, current: innerOnly, context: ctx),
          OutfitPartSlot.upperInner);
      expect(fittingAutoSlot(item: dressItem, current: innerOnly, context: ctx),
          OutfitPartSlot.upperInner);

      // 长袖：内层与中层都占 → 替换内层
      final both = viewOf([
        ...innerOnly.parts,
        part('top-hoodie', OutfitPartSlot.upperMid),
      ]);
      expect(fittingAutoSlot(item: thermal, current: both, context: ctx),
          OutfitPartSlot.upperInner);

      // 异常态：内层空、中层已被占 → 长袖仍优先内层
      final midOnly = viewOf([part('top-hoodie', OutfitPartSlot.upperMid)]);
      expect(fittingAutoSlot(item: longTee, current: midOnly, context: ctx),
          OutfitPartSlot.upperInner);
    });

    test('长袖薄外套：外层空→外层；外层为羽绒且中层空→中层；外层薄外套/壳→外层；都占→外层', () {
      final ctx = contextOf();
      final empty = viewOf(const []);
      final light = FittingItem.clothing(clothing('out-light'));
      final coat = FittingItem.clothing(clothing('out-coat'));
      const shortCoat = ClothingItem(
        id: 'c-shortcoat',
        name: '短袖薄外套',
        role: LayerRole.outerLight,
        warmth: 4,
        sleeve: Sleeve.short,
        category: 'coat',
      );
      final shortCoatItem = FittingItem.clothing(shortCoat);
      final base = part('top-longtee', OutfitPartSlot.upperInner);
      final bottom = part('bot-thick', OutfitPartSlot.lowerOuter);

      expect(fittingAutoSlot(item: light, current: empty, context: ctx),
          OutfitPartSlot.upperOuter);
      expect(fittingAutoSlot(item: coat, current: empty, context: ctx),
          OutfitPartSlot.upperOuter);
      expect(fittingAutoSlot(item: shortCoatItem, current: empty, context: ctx),
          OutfitPartSlot.upperOuter);

      // 外层是羽绒、中层空 → 薄外套当中间层（叠在羽绒下面）
      final downOuter = viewOf([
        base,
        part('out-down-s', OutfitPartSlot.upperOuter),
        bottom,
      ]);
      expect(fittingAutoSlot(item: light, current: downOuter, context: ctx),
          OutfitPartSlot.upperMid);
      expect(fittingAutoSlot(item: coat, current: downOuter, context: ctx),
          OutfitPartSlot.upperMid);
      expect(
        fittingAutoSlot(item: shortCoatItem, current: downOuter, context: ctx),
        OutfitPartSlot.upperOuter,
        reason: '短袖薄外套不能当中间层',
      );

      // 外层是羽绒但中层已占 → 替换外层
      final downOuterMidFull = viewOf([
        base,
        part('top-hoodie', OutfitPartSlot.upperMid),
        part('out-down-s', OutfitPartSlot.upperOuter),
        bottom,
      ]);
      expect(
        fittingAutoSlot(item: light, current: downOuterMidFull, context: ctx),
        OutfitPartSlot.upperOuter,
      );

      // 外层是薄外套 / 厚抓绒 → 替换外层
      final lightOuter = viewOf([
        base,
        part('out-light', OutfitPartSlot.upperOuter),
        bottom,
      ]);
      expect(fittingAutoSlot(item: coat, current: lightOuter, context: ctx),
          OutfitPartSlot.upperOuter);
      final coatOuter = viewOf([
        base,
        part('out-coat', OutfitPartSlot.upperOuter),
        bottom,
      ]);
      expect(fittingAutoSlot(item: light, current: coatOuter, context: ctx),
          OutfitPartSlot.upperOuter);

      // 外层是壳（冲锋衣当外层）→ 替换外层；壳叠在 upperShell 时也不当中间层
      final shellOuter = viewOf([
        base,
        part('out-shell', OutfitPartSlot.upperOuter),
        bottom,
      ]);
      expect(fittingAutoSlot(item: light, current: shellOuter, context: ctx),
          OutfitPartSlot.upperOuter);
      final shellLayer = viewOf([
        base,
        part('out-shell', OutfitPartSlot.upperShell),
        bottom,
      ]);
      expect(fittingAutoSlot(item: light, current: shellLayer, context: ctx),
          OutfitPartSlot.upperOuter);
    });

    test('其余件：羽绒/壳/下装/秋裤/鞋/帽/墨镜/其它配件 → 各自槽位', () {
      final ctx = contextOf();
      final empty = viewOf(const []);
      final occupied = viewOf([
        part('top-longtee', OutfitPartSlot.upperInner),
        part('bot-thick', OutfitPartSlot.lowerOuter),
      ]);
      final down = FittingItem.clothing(clothing('out-down-s'));
      final shell = FittingItem.clothing(clothing('out-shell'));
      final bottom = FittingItem.clothing(clothing('bot-thick'));
      final bottomInner = FittingItem.clothing(clothing('bot-thermal'));
      final shoe = FittingItem.shoe(demoShoes[1]);
      for (final current in [empty, occupied]) {
        expect(fittingAutoSlot(item: down, current: current, context: ctx),
            OutfitPartSlot.upperOuter);
        expect(fittingAutoSlot(item: shell, current: current, context: ctx),
            OutfitPartSlot.upperShell);
        expect(fittingAutoSlot(item: bottom, current: current, context: ctx),
            OutfitPartSlot.lowerOuter);
        expect(
            fittingAutoSlot(item: bottomInner, current: current, context: ctx),
            OutfitPartSlot.lowerInner);
        expect(fittingAutoSlot(item: shoe, current: current, context: ctx),
            OutfitPartSlot.shoe);
      }

      final hat = FittingItem.clothing(const ClothingItem(
        id: 'c-hat',
        name: '毛线帽',
        role: LayerRole.accessory,
        warmth: 6,
        category: 'hat',
      ));
      final glasses = FittingItem.clothing(const ClothingItem(
        id: 'c-glasses',
        name: '墨镜',
        role: LayerRole.accessory,
        warmth: 1,
        category: 'sunglasses',
      ));
      final scarf = FittingItem.clothing(const ClothingItem(
        id: 'c-scarf',
        name: '围巾',
        role: LayerRole.accessory,
        warmth: 6,
        category: 'scarf',
      ));
      final gloves = FittingItem.clothing(const ClothingItem(
        id: 'c-gloves',
        name: '手套',
        role: LayerRole.accessory,
        warmth: 5,
        category: 'gloves',
      ));
      final other = FittingItem.clothing(const ClothingItem(
        id: 'c-other',
        name: '小包',
        role: LayerRole.accessory,
        warmth: 2,
        category: 'other',
      ));
      final full = viewOf([
        part('top-longtee', OutfitPartSlot.upperInner),
        part('out-down-s', OutfitPartSlot.upperOuter),
        part('out-shell', OutfitPartSlot.upperShell),
        part('bot-thick', OutfitPartSlot.lowerOuter),
      ]);
      expect(fittingAutoSlot(item: hat, current: full, context: ctx),
          OutfitPartSlot.head);
      expect(fittingAutoSlot(item: glasses, current: full, context: ctx),
          OutfitPartSlot.head);
      expect(fittingAutoSlot(item: scarf, current: full, context: ctx),
          OutfitPartSlot.accessory);
      expect(fittingAutoSlot(item: gloves, current: full, context: ctx),
          OutfitPartSlot.accessory);
      expect(fittingAutoSlot(item: other, current: full, context: ctx),
          OutfitPartSlot.accessory);
    });
  });

  // ── 4. 穿 / 换 / 卸 ────────────────────────────────────────────────────

  group('planFittingDrop / planFittingRemove', () {
    test('空槽追加：部件属性（name/warmth/color/rValue/sleeve/optional）与 added/slot 正确；已穿件再 drop 返回 null', () {
      final ctx = contextOf();
      final empty = viewOf(const []);

      // 长袖 base 空槽 → 内层
      final longTee = FittingItem.clothing(clothing('top-longtee'));
      final first = planFittingDrop(current: empty, item: longTee, context: ctx)!;
      expect(first.changed, isTrue);
      expect(first.removed, isEmpty);
      expect(first.slot, OutfitPartSlot.upperInner);
      expect(first.parts, hasLength(1));
      final added = first.added!;
      expect(first.parts.single, same(added));
      expect(added.id, 'top-longtee');
      expect(added.name, '薄长袖');
      expect(added.slot, OutfitPartSlot.upperInner);
      expect(added.category, 'top');
      expect(added.color, isNull);
      expect(added.warmth, 4);
      expect(added.rValue, closeTo(0.159, 1e-12));
      expect(added.sleeve, 'long');
      expect(added.isOptional, isFalse);

      // 追加到已有部件末尾（不覆盖别的槽位）
      final withBottom = viewOf([part('bot-thick', OutfitPartSlot.lowerOuter)]);
      final appended = planFittingDrop(
        current: withBottom,
        item: FittingItem.clothing(clothing('top-thermal')),
        context: ctx,
      )!;
      expect(appended.slot, OutfitPartSlot.upperInner);
      expect(appended.removed, isEmpty);
      expect(appended.parts.map((p) => p.id), ['bot-thick', 'top-thermal']);
      expect(appended.added!.slot, OutfitPartSlot.upperInner);

      // 有颜色/自定义 id 的衣物：快照属性原样带出
      const colored = ClothingItem(
        id: 'c-colored',
        name: '雾蓝衬衫',
        role: LayerRole.base,
        warmth: 5,
        color: '雾蓝',
        category: 'top',
      );
      final coloredCtx = contextOf(wardrobe: [...demoWardrobe, colored]);
      final coloredEdit = planFittingDrop(
        current: empty,
        item: FittingItem.clothing(colored),
        context: coloredCtx,
      )!;
      expect(coloredEdit.added!.id, 'c-colored');
      expect(coloredEdit.added!.name, '雾蓝衬衫');
      expect(coloredEdit.added!.color, '雾蓝');
      expect(coloredEdit.added!.warmth, 5);
      expect(coloredEdit.added!.rValue, closeTo(0.192, 1e-12));

      // 鞋：追加到末尾，category/sleeve/rValue 正确
      final shoeEdit = planFittingDrop(
        current: empty,
        item: FittingItem.shoe(demoShoes.first),
        context: ctx,
      )!;
      expect(shoeEdit.slot, OutfitPartSlot.shoe);
      expect(shoeEdit.removed, isEmpty);
      expect(shoeEdit.added!.id, 'shoe-run');
      expect(shoeEdit.added!.name, '运动鞋');
      expect(shoeEdit.added!.slot, OutfitPartSlot.shoe);
      expect(shoeEdit.added!.category, 'running');
      expect(shoeEdit.added!.warmth, 4);
      expect(shoeEdit.added!.rValue, isNull);
      expect(shoeEdit.added!.sleeve, 'none');
      expect(shoeEdit.added!.color, isNull);
      expect(shoeEdit.added!.isOptional, isFalse);

      // 已穿件：无论在哪个槽，再 drop 都返回 null
      final worn = viewOf([
        part('top-longtee', OutfitPartSlot.upperInner),
        part('out-down-s', OutfitPartSlot.upperOuter),
        part('bot-thick', OutfitPartSlot.lowerOuter),
        shoePart(0),
      ]);
      for (final id in ['top-longtee', 'out-down-s', 'bot-thick']) {
        expect(
          planFittingDrop(
            current: worn,
            item: FittingItem.clothing(clothing(id)),
            context: ctx,
          ),
          isNull,
          reason: '$id 已在身上',
        );
      }
      expect(
        planFittingDrop(
          current: worn,
          item: FittingItem.shoe(demoShoes.first),
          context: ctx,
        ),
        isNull,
      );
    });

    test('同槽替换：外层/内层/鞋替换，removed 正确、位置与数量不变', () {
      final ctx = contextOf();
      final current = viewOf([
        part('top-longtee', OutfitPartSlot.upperInner),
        part('top-hoodie', OutfitPartSlot.upperMid),
        part('out-down-s', OutfitPartSlot.upperOuter),
        part('bot-thick', OutfitPartSlot.lowerOuter),
        shoePart(0),
      ]);

      // 外层：中层已占 → 薄外套落外层，替换小羽绒
      final outerEdit = planFittingDrop(
        current: current,
        item: FittingItem.clothing(clothing('out-light')),
        context: ctx,
      )!;
      expect(outerEdit.slot, OutfitPartSlot.upperOuter);
      expect(outerEdit.parts, hasLength(current.parts.length));
      expect(
        outerEdit.parts.map((p) => p.id),
        ['top-longtee', 'top-hoodie', 'out-light', 'bot-thick', 'shoe-run'],
      );
      expect(outerEdit.removed.map((p) => p.id), ['out-down-s']);
      expect(outerEdit.removed.single.name, '小羽绒外套');
      expect(outerEdit.added!.id, 'out-light');
      expect(outerEdit.added!.slot, OutfitPartSlot.upperOuter);
      expect(outerEdit.added!.name, '薄外套');
      expect(outerEdit.added!.warmth, 5);
      expect(outerEdit.added!.sleeve, 'long');
      expect(outerEdit.added!.rValue, closeTo(0.192, 1e-12));

      // 内层：其余部件原样、位置保持
      final innerEdit = planFittingDrop(
        current: current,
        item: FittingItem.clothing(clothing('top-tee')),
        context: ctx,
      )!;
      expect(innerEdit.slot, OutfitPartSlot.upperInner);
      expect(innerEdit.parts, hasLength(current.parts.length));
      expect(innerEdit.removed.map((p) => p.id), ['top-longtee']);
      expect(
        innerEdit.parts.map((p) => p.id),
        ['top-tee', 'top-hoodie', 'out-down-s', 'bot-thick', 'shoe-run'],
      );
      expect(innerEdit.added!.sleeve, 'short');
      expect(innerEdit.added!.name, '薄短袖');

      // 鞋替换：留原位（末尾）
      final shoeEdit = planFittingDrop(
        current: current,
        item: FittingItem.shoe(demoShoes[1]),
        context: ctx,
      )!;
      expect(shoeEdit.slot, OutfitPartSlot.shoe);
      expect(shoeEdit.parts, hasLength(current.parts.length));
      expect(shoeEdit.parts.last.id, 'shoe-canvas');
      expect(shoeEdit.removed.map((p) => p.id), ['shoe-run']);
    });

    test('长袖 base 二次穿上→中层；内层+中层都占→替换内层（中层保留）', () {
      final ctx = contextOf();
      final empty = viewOf(const []);

      final first = planFittingDrop(
        current: empty,
        item: FittingItem.clothing(clothing('top-longtee')),
        context: ctx,
      )!;
      expect(first.slot, OutfitPartSlot.upperInner);
      expect(first.removed, isEmpty);

      final second = planFittingDrop(
        current: viewOf(first.parts),
        item: FittingItem.clothing(clothing('top-thermal')),
        context: ctx,
      )!;
      expect(second.slot, OutfitPartSlot.upperMid);
      expect(second.removed, isEmpty);
      expect(second.parts.map((p) => p.id), ['top-longtee', 'top-thermal']);
      expect(second.added!.slot, OutfitPartSlot.upperMid);
      expect(second.added!.name, '保暖秋衣');
      expect(second.parts.last.slot, OutfitPartSlot.upperMid);

      final third = planFittingDrop(
        current: viewOf(second.parts),
        item: FittingItem.clothing(clothing('top-hoodie')),
        context: ctx,
      )!;
      expect(third.slot, OutfitPartSlot.upperInner);
      expect(third.parts, hasLength(2));
      expect(third.removed.map((p) => p.id), ['top-longtee']);
      expect(
        third.parts.map((p) => p.id),
        ['top-hoodie', 'top-thermal'],
        reason: '替换内层，中层保留',
      );
      expect(third.parts.first.slot, OutfitPartSlot.upperInner);
      expect(third.parts.last.slot, OutfitPartSlot.upperMid);
    });

    test('长袖薄外套：外层为羽绒且中层空→中层追加；中层已占/外层薄外套/壳→替换外层', () {
      final ctx = contextOf();
      final base = part('top-longtee', OutfitPartSlot.upperInner);
      final bottom = part('bot-thick', OutfitPartSlot.lowerOuter);
      final shoe = shoePart(0);
      final downOuter = viewOf([
        base,
        part('out-down-s', OutfitPartSlot.upperOuter),
        bottom,
        shoe,
      ]);

      final toMid = planFittingDrop(
        current: downOuter,
        item: FittingItem.clothing(clothing('out-light')),
        context: ctx,
      )!;
      expect(toMid.slot, OutfitPartSlot.upperMid);
      expect(toMid.removed, isEmpty);
      expect(toMid.parts, hasLength(downOuter.parts.length + 1));
      expect(
        toMid.parts.map((p) => p.id),
        ['top-longtee', 'out-down-s', 'bot-thick', 'shoe-run', 'out-light'],
      );
      expect(toMid.parts.last.slot, OutfitPartSlot.upperMid);
      expect(toMid.added!.name, '薄外套');

      // 中层已占 → 替换外层羽绒
      final full = viewOf([
        base,
        part('top-hoodie', OutfitPartSlot.upperMid),
        part('out-down-s', OutfitPartSlot.upperOuter),
        bottom,
        shoe,
      ]);
      final replaceOuter = planFittingDrop(
        current: full,
        item: FittingItem.clothing(clothing('out-light')),
        context: ctx,
      )!;
      expect(replaceOuter.slot, OutfitPartSlot.upperOuter);
      expect(replaceOuter.removed.map((p) => p.id), ['out-down-s']);
      expect(
        replaceOuter.parts.map((p) => p.id),
        ['top-longtee', 'top-hoodie', 'out-light', 'bot-thick', 'shoe-run'],
      );
      expect(replaceOuter.parts[2].slot, OutfitPartSlot.upperOuter);

      // 外层是薄外套 → 厚抓绒替换外层
      final thinOuter = viewOf([
        base,
        part('out-light', OutfitPartSlot.upperOuter),
        bottom,
        shoe,
      ]);
      final coatEdit = planFittingDrop(
        current: thinOuter,
        item: FittingItem.clothing(clothing('out-coat')),
        context: ctx,
      )!;
      expect(coatEdit.slot, OutfitPartSlot.upperOuter);
      expect(coatEdit.removed.map((p) => p.id), ['out-light']);
      expect(coatEdit.added!.name, '厚外套（抓绒）');

      // 外层是壳 → 替换外层
      final shellOuter = viewOf([
        base,
        part('out-shell', OutfitPartSlot.upperOuter),
        bottom,
        shoe,
      ]);
      final shellEdit = planFittingDrop(
        current: shellOuter,
        item: FittingItem.clothing(clothing('out-coat')),
        context: ctx,
      )!;
      expect(shellEdit.slot, OutfitPartSlot.upperOuter);
      expect(shellEdit.removed.map((p) => p.id), ['out-shell']);

      // 外层空 → 追加外层
      final noOuter = viewOf([base, bottom, shoe]);
      final appended = planFittingDrop(
        current: noOuter,
        item: FittingItem.clothing(clothing('out-coat')),
        context: ctx,
      )!;
      expect(appended.slot, OutfitPartSlot.upperOuter);
      expect(appended.removed, isEmpty);
      expect(appended.parts.last.id, 'out-coat');
    });

    test('配件：同品类替换、不同品类共存（帽+墨镜、围巾+手套）；其它配件同归一类', () {
      const wardrobe = [
        ...demoWardrobe,
        ClothingItem(
          id: 'c-hat-1',
          name: '毛线帽',
          role: LayerRole.accessory,
          warmth: 6,
          category: 'hat',
        ),
        ClothingItem(
          id: 'c-hat-2',
          name: '棒球帽',
          role: LayerRole.accessory,
          warmth: 2,
          category: 'hat',
        ),
        ClothingItem(
          id: 'c-glasses',
          name: '墨镜',
          role: LayerRole.accessory,
          warmth: 1,
          category: 'sunglasses',
        ),
        ClothingItem(
          id: 'c-scarf-1',
          name: '红围巾',
          role: LayerRole.accessory,
          warmth: 6,
          category: 'scarf',
        ),
        ClothingItem(
          id: 'c-scarf-2',
          name: '灰围巾',
          role: LayerRole.accessory,
          warmth: 5,
          category: 'scarf',
        ),
        ClothingItem(
          id: 'c-gloves-1',
          name: '皮手套',
          role: LayerRole.accessory,
          warmth: 5,
          category: 'gloves',
        ),
        ClothingItem(
          id: 'c-gloves-2',
          name: '毛线手套',
          role: LayerRole.accessory,
          warmth: 6,
          category: 'gloves',
        ),
        ClothingItem(
          id: 'c-other-1',
          name: '小包',
          role: LayerRole.accessory,
          warmth: 2,
          category: 'other',
        ),
        ClothingItem(
          id: 'c-other-2',
          name: '挂件',
          role: LayerRole.accessory,
          warmth: 1,
          category: 'accessory',
        ),
      ];
      final ctx = contextOf(wardrobe: wardrobe);
      FittingItem item(String id) =>
          FittingItem.clothing(wardrobe.firstWhere((c) => c.id == id));

      var view = viewOf([part('top-longtee', OutfitPartSlot.upperInner)]);

      // 帽进头部
      final hat1 = planFittingDrop(
        current: view,
        item: item('c-hat-1'),
        context: ctx,
      )!;
      expect(hat1.slot, OutfitPartSlot.head);
      expect(hat1.removed, isEmpty);
      expect(hat1.added!.name, '毛线帽');
      expect(hat1.added!.category, 'hat');
      expect(hat1.added!.isOptional, isFalse);
      view = viewOf(hat1.parts);

      // 墨镜与帽不同品类 → 头部共存（追加）
      final glasses = planFittingDrop(
        current: view,
        item: item('c-glasses'),
        context: ctx,
      )!;
      expect(glasses.slot, OutfitPartSlot.head);
      expect(glasses.removed, isEmpty);
      expect(glasses.parts.map((p) => p.id),
          ['top-longtee', 'c-hat-1', 'c-glasses']);
      expect(glasses.added!.slot, OutfitPartSlot.head);
      view = viewOf(glasses.parts);

      // 帽换帽：只替换同品类（帽），墨镜保留，位置不变
      final hat2 = planFittingDrop(
        current: view,
        item: item('c-hat-2'),
        context: ctx,
      )!;
      expect(hat2.slot, OutfitPartSlot.head);
      expect(hat2.removed.map((p) => p.id), ['c-hat-1']);
      expect(hat2.parts.map((p) => p.id),
          ['top-longtee', 'c-hat-2', 'c-glasses']);
      view = viewOf(hat2.parts);

      // 围巾进配件
      final scarf1 = planFittingDrop(
        current: view,
        item: item('c-scarf-1'),
        context: ctx,
      )!;
      expect(scarf1.slot, OutfitPartSlot.accessory);
      expect(scarf1.removed, isEmpty);
      expect(scarf1.parts.map((p) => p.id),
          ['top-longtee', 'c-hat-2', 'c-glasses', 'c-scarf-1']);
      view = viewOf(scarf1.parts);

      // 手套与围巾不同品类 → 共存
      final gloves1 = planFittingDrop(
        current: view,
        item: item('c-gloves-1'),
        context: ctx,
      )!;
      expect(gloves1.slot, OutfitPartSlot.accessory);
      expect(gloves1.removed, isEmpty);
      expect(gloves1.parts.map((p) => p.id),
          ['top-longtee', 'c-hat-2', 'c-glasses', 'c-scarf-1', 'c-gloves-1']);
      view = viewOf(gloves1.parts);

      // 围巾换围巾：只替换围巾，手套/帽/墨镜保留
      final scarf2 = planFittingDrop(
        current: view,
        item: item('c-scarf-2'),
        context: ctx,
      )!;
      expect(scarf2.slot, OutfitPartSlot.accessory);
      expect(scarf2.removed.map((p) => p.id), ['c-scarf-1']);
      expect(scarf2.parts.map((p) => p.id), [
        'top-longtee',
        'c-hat-2',
        'c-glasses',
        'c-scarf-2',
        'c-gloves-1',
      ]);
      view = viewOf(scarf2.parts);

      // 其它配件：other 与 accessory 归一，互相替换而不是共存
      final other1 = planFittingDrop(
        current: view,
        item: item('c-other-1'),
        context: ctx,
      )!;
      expect(other1.slot, OutfitPartSlot.accessory);
      expect(other1.removed, isEmpty);
      view = viewOf(other1.parts);

      final other2 = planFittingDrop(
        current: view,
        item: item('c-other-2'),
        context: ctx,
      )!;
      expect(other2.slot, OutfitPartSlot.accessory);
      expect(other2.removed.map((p) => p.id), ['c-other-1']);
      expect(other2.parts.length, view.parts.length);
      expect(other2.parts.last.id, 'c-other-2');
      expect(
        fittingAccessoryKind(
          normalizedAccessoryCategory(
            other2.parts.last.id,
            other2.parts.last.category,
          ),
        ),
        'other',
      );
    });
  });

  // ── 5. 评估与推荐对齐 ──────────────────────────────────────────────────

  group('evaluateFitting 与推荐对齐', () {
    test('六个温度（-10/0/10/16/22/28℃）rNeed/rWear/detailLabel/结论/规则逐项对齐', () {
      final ctx = contextOf();
      for (final t in [-10.0, 0.0, 10.0, 16.0, 22.0, 28.0]) {
        final d = digest(t);
        final rec = recAt(t);
        final ev = evaluateFitting(
          view: OutfitView.fromRecommendation(rec),
          context: ctx,
          weather: weatherOf(d),
        );
        expect(ev.rNeed, closeTo(rec.solution.rNeed, 1e-9), reason: '$t℃ rNeed');
        expect(ev.rWear, closeTo(rec.solution.rWear, 1e-9), reason: '$t℃ rWear');
        expect(ev.detailLabel, rec.fitLabel, reason: '$t℃ detailLabel 应逐字一致');
        expect(ev.conclusion, conclusionOfLabel(rec.fitLabel),
            reason: '$t℃ 结论与 fitLabel 语义一致');
        expect(ev.conclusionLabel, fittingConclusionLabel(ev.conclusion));
        expect(ev.ruleViolations, isEmpty, reason: '$t℃ 推荐套不应误报越规则');
        expect(ev.missing, isEmpty, reason: '$t℃ 推荐套不应缺件');
      }
    });

    test('推荐套不误报：换一套备选、雨天、体育课室外/室内均与推荐对齐且 ruleViolations 为空', () {
      final ctx = contextOf();

      // 换一套：8℃ 的全部备选
      final d8 = digest(8, wind: 2, pop: 0);
      final all = service.recommendAll(
        digest: d8,
        wardrobe: demoWardrobe,
        shoes: demoShoes,
      );
      expect(all.length, greaterThan(1));
      for (final rec in all) {
        final ev = evaluateFitting(
          view: OutfitView.fromRecommendation(rec),
          context: ctx,
          weather: weatherOf(d8),
        );
        expect(ev.rNeed, closeTo(rec.solution.rNeed, 1e-9));
        expect(ev.rWear, closeTo(rec.solution.rWear, 1e-9));
        expect(ev.detailLabel, rec.fitLabel);
        expect(ev.ruleViolations, isEmpty);
      }

      // 雨天：5℃、4 级风、80% 降水 → 推荐冲锋衣当外层
      final dRain = digest(5, wind: 4, pop: 80);
      final rRain = recAt(5, wind: 4, pop: 80);
      expect(rRain.solution.outer?.role, LayerRole.shell);
      final eRain = evaluateFitting(
        view: OutfitView.fromRecommendation(rRain),
        context: ctx,
        weather: weatherOf(dRain),
      );
      expect(eRain.rNeed, closeTo(rRain.solution.rNeed, 1e-9));
      expect(eRain.rWear, closeTo(rRain.solution.rWear, 1e-9));
      expect(eRain.detailLabel, rRain.fitLabel);
      expect(eRain.ruleViolations, isEmpty);

      // 体育课：室外 0℃ 是「壳罩羽绒」的洋葱式，室内另算；都不得误报
      for (final venue in PeVenue.values) {
        final d = digest(0);
        final rec = recAt(0, activity: Activity.pe, peVenue: venue);
        final ev = evaluateFitting(
          view: OutfitView.fromRecommendation(rec),
          context: ctx,
          weather: weatherOf(d, activity: Activity.pe, peVenue: venue),
        );
        expect(rec.solution.peVenue, venue);
        expect(ev.rNeed, closeTo(rec.solution.rNeed, 1e-9), reason: '$venue');
        expect(ev.rWear, closeTo(rec.solution.rWear, 1e-9), reason: '$venue');
        expect(ev.detailLabel, rec.fitLabel, reason: '$venue');
        expect(ev.ruleViolations, isEmpty, reason: '$venue 体育课推荐套不应误报');
      }
    });

    test('rBias：正偏置抬高 rNeed、负偏置降低；只作用需求不改供给；非零偏置与推荐同口径', () {
      final ctx = contextOf();
      // 同一套（薄长袖 + 厚裤子，无外层）在 10℃：binding 是躯干
      final view = viewOf([
        part('top-longtee', OutfitPartSlot.upperInner),
        part('bot-thick', OutfitPartSlot.lowerOuter),
      ]);
      const weather = WeatherInput(feelsC: 10, windScale: 2);
      final plain = evaluateFitting(view: view, context: ctx, weather: weather);
      final raised =
          evaluateFitting(view: view, context: ctx, weather: weather, rBias: 0.1);
      final lowered = evaluateFitting(
        view: view,
        context: ctx,
        weather: weather,
        rBias: -0.05,
      );
      // R27 −0.06：10℃ 无风 torso 0.42 − 0.06 = 0.36；rBias 在 offset 之后再叠加。
      expect(plain.rNeed, closeTo(0.36, 1e-9));
      expect(raised.rNeed, closeTo(0.46, 1e-9));
      expect(lowered.rNeed, closeTo(0.31, 1e-9));
      expect(plain.rWear, closeTo(0.159, 1e-9));
      expect(raised.rWear, closeTo(plain.rWear, 1e-12), reason: '偏置不改供给');
      expect(lowered.rWear, closeTo(plain.rWear, 1e-12));
      expect(raised.conclusion, FittingConclusion.cold);

      // 带同一个 rBias 的推荐：rNeed/rWear/detailLabel 仍逐项对齐
      final d = digest(5);
      final rec = recAt(5, rBias: 0.08);
      final ev = evaluateFitting(
        view: OutfitView.fromRecommendation(rec),
        context: ctx,
        weather: weatherOf(d),
        rBias: 0.08,
      );
      expect(ev.rNeed, closeTo(rec.solution.rNeed, 1e-9));
      expect(ev.rWear, closeTo(rec.solution.rWear, 1e-9));
      expect(ev.detailLabel, rec.fitLabel);
      expect(ev.ruleViolations, isEmpty);
    });
  });

  // ── 6. 三档结论、建议句与保暖行 ────────────────────────────────────────

  group('冷热结论与建议句', () {
    test('偏冷：-10℃ 推荐套去掉中层外套 → 可能偏冷、上身偏薄、建议加一件；warmthLine 格式', () {
      final ctx = contextOf();
      final d = digest(-10);
      final rec = recAt(-10);
      final view = OutfitView.fromRecommendation(rec);
      final mid = view.firstInSlot(OutfitPartSlot.upperMid)!;
      expect(mid.id, 'out-light', reason: '-10℃ 推荐套的中层是薄外套');

      final edit = planFittingRemove(view, mid.id);
      final ev = evaluateFitting(
        view: viewOf(edit.parts),
        context: ctx,
        weather: weatherOf(d),
      );
      // R27 −0.06：整推荐套 binding 是腿（0.28），卸掉中层后 binding 变躯干；
      // 躯干需求 = torsoThermal(−10) + 0.04×0.15625 − 0.06 = 0.56625。
      expect(ev.rNeed, closeTo(0.56625, 1e-9));
      expect(
        ev.rNeed,
        closeTo(const ThermalParams().needLo(BodyZone.torso, -10, 0.15625), 1e-9),
        reason: '需求只由天气/偏置决定（此刻 binding 是躯干）',
      );
      expect(ev.rWear, lessThan(ev.rNeed));
      expect(ev.rWear, closeTo(0.45851, 1e-4));
      expect(ev.detailLabel, '上身偏薄，建议加一件');
      expect(ev.conclusion, FittingConclusion.cold);
      expect(ev.conclusionLabel, '可能偏冷');
      expect(ev.suggestion, '上身偏薄，建议加一件');
      expect(ev.suggestion, contains('建议加一件'));
      expect(ev.warmthLine, '保暖 0.46 / 需要 0.57 clo');
      expect(
        ev.warmthLine,
        '保暖 ${ev.rWear.toStringAsFixed(2)} / 需要 ${ev.rNeed.toStringAsFixed(2)} clo',
      );
      expect(
        RegExp(r'^保暖 \d+\.\d{2} / 需要 \d+\.\d{2} clo$').hasMatch(ev.warmthLine),
        isTrue,
      );
      expect(ev.missing, isEmpty, reason: '外层还在，只是卸下了中层');
      expect(ev.ruleViolations, isEmpty);
    });

    test('正好：10℃ 推荐套 → 正好、刚刚好，建议「按当前天气不用调整」', () {
      final ctx = contextOf();
      final d = digest(10);
      final rec = recAt(10);
      final ev = evaluateFitting(
        view: OutfitView.fromRecommendation(rec),
        context: ctx,
        weather: weatherOf(d),
      );
      expect(ev.detailLabel, '刚刚好');
      expect(ev.conclusion, FittingConclusion.right);
      expect(ev.conclusionLabel, '正好');
      expect(ev.suggestion, '刚刚好，按当前天气不用调整');
      expect(ev.isRuleBroken, isFalse);
      expect(ev.missing, isEmpty);
      expect(ev.accessoryLines, isEmpty, reason: '10℃ 头颈/手需求低于触发阈值');
      expect(ev.ruleViolations, isEmpty);
      expect(ev.rNeed, closeTo(rec.solution.rNeed, 1e-9));
      expect(ev.rWear, closeTo(rec.solution.rWear, 1e-9));
      expect(ev.warmthLine, '保暖 0.36 / 需要 0.09 clo');
    });

    test('偏热：20℃ 推荐套加厚羽绒外层 → 可能偏热、上身偏厚，可以减一件', () {
      final ctx = contextOf();
      final d = digest(20);
      final rec = recAt(20);
      final view = OutfitView.fromRecommendation(rec);
      final edit = planFittingDrop(
        current: view,
        item: FittingItem.clothing(clothing('out-down-l')),
        context: ctx,
      )!;
      expect(edit.slot, OutfitPartSlot.upperOuter);
      expect(edit.removed, isEmpty);

      final ev = evaluateFitting(
        view: viewOf(edit.parts),
        context: ctx,
        weather: weatherOf(d),
      );
      expect(ev.rNeed, closeTo(rec.solution.rNeed, 1e-9));
      expect(ev.rNeed, closeTo(0.10625, 1e-9));
      expect(ev.rWear, closeTo(0.48891, 1e-4));
      expect(ev.rWear, greaterThan(ev.rNeed));
      expect(ev.detailLabel, '上身偏厚，可以减一件');
      expect(ev.conclusion, FittingConclusion.hot);
      expect(ev.conclusionLabel, '可能偏热');
      expect(ev.suggestion, '上身偏厚，可以减一件');
      expect(ev.isRuleBroken, isTrue);
      expect(ev.ruleViolations, ['20℃ 以上不用穿羽绒']);
      expect(ev.missing, isEmpty);
    });

    test('suggestion 与 detailLabel 五档对齐：偏薄/略薄/偏厚/略厚/正好', () {
      final ctx = contextOf();
      final shoe = shoePart(0);

      // 偏薄（-）：0℃ 薄长袖 + 厚裤 + 鞋
      final thin = evaluate(
        viewOf([
          part('top-longtee', OutfitPartSlot.upperInner),
          part('bot-thick', OutfitPartSlot.lowerOuter),
          shoe,
        ]),
        feels: 0,
      );
      expect(thin.detailLabel, '上身偏薄，建议加一件');
      expect(thin.suggestion, '上身偏薄，建议加一件');
      expect(thin.suggestion, contains('建议加一件'));
      expect(thin.conclusion, FittingConclusion.cold);

      // R27 −0.06：18℃ 保暖秋衣 + 厚裤 已不薄（0.16 < 0.192）；改用 17℃ 薄长袖 +
      // 厚裤 → 躯干缺 0.035 clo（0.005 < 缺 < 0.04）→ 保留「略薄」档。
      final slightlyThin = evaluate(
        viewOf([
          part('top-longtee', OutfitPartSlot.upperInner),
          part('bot-thick', OutfitPartSlot.lowerOuter),
          shoe,
        ]),
        feels: 17,
      );
      expect(slightlyThin.detailLabel, '上身略薄');
      expect(slightlyThin.suggestion, '上身略薄，建议加一件');
      expect(slightlyThin.conclusion, FittingConclusion.cold);

      // 偏厚：20℃ 推荐套 + 厚羽绒
      final view20 = OutfitView.fromRecommendation(recAt(20));
      final thickEdit = planFittingDrop(
        current: view20,
        item: FittingItem.clothing(clothing('out-down-l')),
        context: ctx,
      )!;
      final thick = evaluate(
        viewOf(thickEdit.parts),
        feels: 20,
        wind: 3,
        pop: 0.2,
      );
      expect(thick.detailLabel, '上身偏厚，可以减一件');
      expect(thick.suggestion, '上身偏厚，可以减一件');
      expect(thick.conclusion, FittingConclusion.hot);

      // 略厚：25℃ 薄长袖 + 薄裤 + 鞋 → 超出 0.039 clo
      final slightlyHot = evaluate(
        viewOf([
          part('top-longtee', OutfitPartSlot.upperInner),
          part('bot-thin', OutfitPartSlot.lowerOuter),
          shoe,
        ]),
        feels: 25,
      );
      expect(slightlyHot.detailLabel, '上身略厚');
      expect(slightlyHot.suggestion, '上身略厚，可减一件');
      expect(slightlyHot.conclusion, FittingConclusion.hot);

      // 正好：10℃ 推荐套
      final right = evaluate(
        OutfitView.fromRecommendation(recAt(10)),
        feels: 10,
        wind: 3,
        pop: 0.2,
      );
      expect(right.detailLabel, '刚刚好');
      expect(right.suggestion, '刚刚好，按当前天气不用调整');
      expect(right.conclusion, FittingConclusion.right);

      // 只有一层且偏厚：只说偏厚，不提「减一件」（沿用 fitLabel 的 canPeel 规则）
      const thickBase = ClothingItem(
        id: 'c-thick-base',
        name: '厚打底',
        role: LayerRole.base,
        warmth: 10,
        sleeve: Sleeve.long,
        category: 'top',
      );
      final oneLayer = evaluate(
        viewOf([
          outfitPartFromClothing(thickBase, OutfitPartSlot.upperInner),
          part('bot-thick', OutfitPartSlot.lowerOuter),
          shoe,
        ]),
        feels: 20,
        context: contextOf(wardrobe: [...demoWardrobe, thickBase]),
      );
      expect(oneLayer.detailLabel, '上身偏厚');
      expect(oneLayer.suggestion, '上身偏厚');
      expect(oneLayer.suggestion, isNot(contains('减一件')));
      expect(oneLayer.conclusion, FittingConclusion.hot);
    });
  });

  // ── 7. 空槽 / 缺层缺件 ─────────────────────────────────────────────────

  group('缺件与空槽提示', () {
    test('全空→缺上衣+缺下装+缺鞋、结论偏冷、建议提缺件；只有下装→缺上衣；只有鞋→不报缺鞋', () {
      final empty = evaluate(viewOf(const []), feels: 10);
      expect(empty.rWear, 0);
      expect(empty.rNeed, closeTo(0.36, 1e-9));
      expect(empty.missing, ['缺上衣', '缺下装', '缺鞋']);
      expect(empty.conclusion, FittingConclusion.cold);
      expect(empty.conclusionLabel, '可能偏冷');
      expect(empty.suggestion, '缺上衣、缺下装，先穿上再判断冷热');
      expect(empty.suggestion, contains('缺上衣'));
      expect(empty.suggestion, contains('缺下装'));
      expect(empty.ruleViolations, isEmpty);
      expect(empty.accessoryLines, isEmpty);
      expect(empty.warmthLine, '保暖 0.00 / 需要 0.36 clo');

      // 只有下装：缺上衣 + 缺鞋，不报缺下装 / 缺外层
      final bottomOnly = evaluate(
        viewOf([part('bot-thick', OutfitPartSlot.lowerOuter)]),
        feels: 10,
      );
      expect(bottomOnly.missing, ['缺上衣', '缺鞋']);
      expect(bottomOnly.conclusion, FittingConclusion.cold);
      expect(bottomOnly.suggestion, '缺上衣，先穿上再判断冷热');
      expect(bottomOnly.rWear, 0);

      // 只有鞋：缺上衣 + 缺下装，不报缺鞋；鞋不计入保暖
      final shoeOnly = evaluate(viewOf([shoePart(0)]), feels: 10);
      expect(shoeOnly.rWear, 0);
      expect(shoeOnly.missing, ['缺上衣', '缺下装']);
      expect(shoeOnly.conclusion, FittingConclusion.cold);
      expect(shoeOnly.suggestion, contains('缺上衣'));
      expect(shoeOnly.ruleViolations, isEmpty);
    });

    test('只有上身内层：冷天报缺外层，暖天不报缺外层', () {
      final innerOnly = [part('top-longtee', OutfitPartSlot.upperInner)];

      final cold = evaluate(viewOf(innerOnly), feels: 0);
      expect(cold.missing, ['缺外层', '缺下装', '缺鞋']);
      expect(cold.detailLabel, '上身偏薄，建议加一件');
      expect(cold.conclusion, FittingConclusion.cold);

      final warm = evaluate(viewOf(innerOnly), feels: 25);
      expect(
        warm.missing,
        ['缺下装', '缺鞋'],
        reason: '暖天单穿长袖不应把「缺下装」误报成缺外层',
      );
      // R27 −0.06：25℃ 躯干/腿需求都夹到 0 → binding 退化为中性 fit（取首区实际
      // 供给 0.159），躯干超带沿 0.159−0.12=0.039 → 穿得略厚。
      expect(warm.detailLabel, '上身略厚');
      expect(warm.conclusion, FittingConclusion.cold, reason: '缺下装 → 按缺核心件处理');

      // 冷天穿上长裤和鞋、上身仍只有内层：只缺外层
      final withLower = [
        ...innerOnly,
        part('bot-thick', OutfitPartSlot.lowerOuter),
        shoePart(0),
      ];
      final coldWithLower = evaluate(viewOf(withLower), feels: 0);
      expect(coldWithLower.missing, ['缺外层']);
      expect(coldWithLower.detailLabel, '上身偏薄，建议加一件');
      expect(coldWithLower.suggestion, contains('建议加一件'));

      // 暖天同样搭配（长袖 + 厚裤 + 鞋）不报缺外层、不缺件
      final warmWithLower = evaluate(viewOf(withLower), feels: 25);
      expect(warmWithLower.missing, isEmpty);
    });

    test('只有外层→缺内层；缺鞋单独提示不改评估；重复/未知 id 兜底不崩', () {
      final ctx = contextOf();
      final down = part('out-down-l', OutfitPartSlot.upperOuter);
      final bottom = part('bot-thick', OutfitPartSlot.lowerOuter);
      final shoe = shoePart(0);

      final outerOnly = evaluate(viewOf([down]), feels: 0);
      expect(outerOnly.missing, ['缺内层', '缺下装', '缺鞋']);
      expect(outerOnly.missing, isNot(contains('缺外层')));
      expect(outerOnly.conclusion, FittingConclusion.cold);

      final outerWithLower = evaluate(viewOf([down, bottom, shoe]), feels: 0);
      expect(outerWithLower.missing, ['缺内层']);
      expect(outerWithLower.detailLabel, '上身偏薄，建议加一件');
      expect(outerWithLower.rWear, lessThan(outerWithLower.rNeed));

      // 缺鞋：只多一条「缺鞋」，rNeed/rWear/结论/detail 都不变
      final d10 = digest(10);
      final rec = recAt(10);
      final source = OutfitView.fromRecommendation(rec);
      final withShoe = evaluateFitting(
        view: source,
        context: ctx,
        weather: weatherOf(d10),
      );
      final noShoeEdit = planFittingRemove(source, rec.shoes.shoe!.id);
      expect(noShoeEdit.removed.map((p) => p.id), [rec.shoes.shoe!.id]);
      final withoutShoe = evaluateFitting(
        view: viewOf(noShoeEdit.parts),
        context: ctx,
        weather: weatherOf(d10),
      );
      expect(withShoe.missing, isEmpty);
      expect(withoutShoe.missing, ['缺鞋']);
      expect(withoutShoe.rWear, closeTo(withShoe.rWear, 1e-12));
      expect(withoutShoe.rNeed, closeTo(withShoe.rNeed, 1e-12));
      expect(withoutShoe.detailLabel, withShoe.detailLabel);
      expect(withoutShoe.conclusion, withShoe.conclusion);
      expect(withoutShoe.ruleViolations, isEmpty);

      // 未知 id：按槽位/品类兜底，不崩
      final ghost = evaluate(
        viewOf(const [
          OutfitPartView(
            id: 'ghost-inner',
            name: '幽灵内搭',
            slot: OutfitPartSlot.upperInner,
            category: 'top',
            warmth: 5,
            rValue: 0.2,
            sleeve: 'long',
          ),
          OutfitPartView(
            id: 'ghost-outer',
            name: '幽灵外套',
            slot: OutfitPartSlot.upperOuter,
            category: 'coat',
            warmth: 8,
            rValue: 0.3,
            sleeve: 'long',
          ),
          OutfitPartView(
            id: 'ghost-bottom',
            name: '幽灵裤',
            slot: OutfitPartSlot.lowerOuter,
            category: 'pants',
            warmth: 7,
            rValue: 0.25,
          ),
          OutfitPartView(
            id: 'ghost-shoe',
            name: '幽灵鞋',
            slot: OutfitPartSlot.shoe,
            category: 'sneaker',
            warmth: 4,
          ),
        ]),
        feels: 10,
        wind: 3,
      );
      expect(ghost.missing, isEmpty);
      // rNeed 取最吃紧部位：10℃ 时 binding = 胳膊（armsThermal 0.154 − 0.06 = 0.094）
      expect(ghost.rNeed, closeTo(0.094, 1e-9));
      expect(ghost.rWear, greaterThan(0));
      expect(ghost.detailLabel, isNotEmpty);
      expect(ghost.ruleViolations, isEmpty, reason: '幽灵外层按 outerLight 兜底，10℃ 不触发规则');
      expect(
        ghost.warmthLine,
        matches(RegExp(r'^保暖 \d+\.\d{2} / 需要 \d+\.\d{2} clo$')),
      );

      // 重复 id：不崩，按两件计入供给
      final dup = evaluate(
        viewOf([
          const OutfitPartView(
            id: 'ghost-dup',
            name: '重复件',
            slot: OutfitPartSlot.upperInner,
            category: 'top',
            warmth: 5,
            rValue: 0.2,
            sleeve: 'long',
          ),
          const OutfitPartView(
            id: 'ghost-dup',
            name: '重复件',
            slot: OutfitPartSlot.upperOuter,
            category: 'coat',
            warmth: 8,
            rValue: 0.3,
            sleeve: 'long',
          ),
          bottom,
        ]),
        feels: 10,
      );
      expect(dup.rNeed, closeTo(0.094, 1e-9));
      expect(dup.rWear, greaterThan(0));
      expect(dup.detailLabel, isNotEmpty);
      expect(dup.ruleViolations, isEmpty);
    });

    test('连体衣不报缺下装；配下装才报「连体衣不用再配下装」', () {
      const dress = ClothingItem(
        id: 'c-dress',
        name: '碎花连衣裙',
        role: LayerRole.base,
        warmth: 6,
        sleeve: Sleeve.short,
        category: 'dress',
      );
      final ctx = contextOf(wardrobe: [...demoWardrobe, dress]);
      final dressView = viewOf([
        outfitPartFromClothing(dress, OutfitPartSlot.upperInner),
        shoePart(0),
      ]);

      final ev = evaluate(dressView, feels: 25, context: ctx);
      expect(ev.missing, isEmpty, reason: '连体衣自带下摆，不算缺下装，也不报缺外层');
      expect(ev.ruleViolations, isEmpty);
      expect(ev.detailLabel, '上身偏厚');
      expect(ev.conclusion, FittingConclusion.hot);

      final edit = planFittingDrop(
        current: dressView,
        item: FittingItem.clothing(clothing('bot-thick')),
        context: ctx,
      )!;
      expect(edit.slot, OutfitPartSlot.lowerOuter);
      expect(edit.removed, isEmpty);
      final withPants = evaluate(viewOf(edit.parts), feels: 25, context: ctx);
      expect(withPants.missing, isEmpty);
      expect(withPants.ruleViolations, ['连体衣不用再配下装']);
    });
  });

  // ── 8. 配件保暖评估（真实 DB 配件） ────────────────────────────────────

  group('真实 DB 夹具（c*/s* 与内置 acc-*）', () {
    late AppDatabase db;
    late List<ClothingItem> rows;
    late List<ShoeItem> shoes;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      final repo = WardrobeRepository(db, clock: () => DateTime(2026, 12, 23));
      for (final item in demoWardrobe) {
        await repo.addClothing(item);
      }
      for (final shoe in demoShoes) {
        await repo.addShoe(shoe);
      }
      // 真实衣柜配件：保暖的帽/围巾/手套（rValue 空）与不参与保暖的帽/手套（rValue 0）。
      await repo.addClothing(const ClothingItem(
        id: '',
        name: '毛线帽',
        role: LayerRole.accessory,
        warmth: 10,
        category: 'hat',
      ));
      await repo.addClothing(const ClothingItem(
        id: '',
        name: '羊毛围巾',
        role: LayerRole.accessory,
        warmth: 10,
        category: 'scarf',
      ));
      await repo.addClothing(const ClothingItem(
        id: '',
        name: '皮手套',
        role: LayerRole.accessory,
        warmth: 10,
        category: 'gloves',
      ));
      await repo.addClothing(const ClothingItem(
        id: '',
        name: '装饰帽',
        role: LayerRole.accessory,
        warmth: 2,
        category: 'hat',
        rOverride: 0,
      ));
      await repo.addClothing(const ClothingItem(
        id: '',
        name: '装饰手套',
        role: LayerRole.accessory,
        warmth: 2,
        category: 'gloves',
        rOverride: 0,
      ));
      rows = (await repo.rows()).map(clothingToDomain).toList();
      shoes = (await repo.shoeRows()).map(shoeToDomain).toList();
    });

    tearDown(() => db.close());

    ClothingItem byName(String name) =>
        rows.firstWhere((c) => c.name == name);

    OutfitPartView dbPart(String name, OutfitPartSlot slot) =>
        outfitPartFromClothing(byName(name), slot);

    test('planFittingRemove 卸下/空槽/未知 id；真实 c*/s* 可拖回、内置 acc-* 不可拖', () {
      final ctx = FittingContext(wardrobe: rows, shoes: shoes);
      final rec = recAt(-10, wardrobe: rows, shoes: shoes);
      final view = OutfitView.fromRecommendation(rec);

      // DB 件 id 是 c*/s*；内置配件 acc-* 没有 DB 行
      // R27 −0.06：−10℃ 外层由 c9 厚羽绒服变为 c8 小羽绒外套（其余 c2/c4/c14/配件/鞋不变）。
      expect(view.parts.map((p) => p.id), containsAll(['c2', 'c4', 'c8', 'c14', 'c15', 'c17', 'c16']));
      expect(view.shoe!.id, startsWith('s'));
      expect(ctx.isRealId('c1'), isTrue);
      expect(ctx.isRealId('s1'), isTrue);
      expect(ctx.isRealId('acc-scarf'), isFalse);
      expect(ctx.isRealId('acc-beanie'), isFalse);
      expect(ctx.isRealId('ghost'), isFalse);

      // 内置 acc-* 不可拖回衣柜；真实衣物/鞋/配件可拖回
      const builtInScarf = OutfitPartView(
        id: 'acc-scarf',
        name: '围巾',
        slot: OutfitPartSlot.accessory,
        category: 'scarf',
        warmth: 6,
        rValue: 0.225,
        sleeve: 'none',
      );
      expect(fittingPartCanRemove(builtInScarf, ctx), isFalse);
      expect(
        fittingPartCanRemove(
          const OutfitPartView(
            id: 'acc-beanie',
            name: '棉帽',
            slot: OutfitPartSlot.head,
            category: 'hat',
            warmth: 6,
          ),
          ctx,
        ),
        isFalse,
      );
      final warmHat = view.partById('c15')!;
      expect(warmHat.name, '毛线帽');
      expect(fittingPartCanRemove(warmHat, ctx), isTrue);
      expect(fittingPartCanRemove(view.shoe!, ctx), isTrue);

      // 可拖件 = 真实件；内置 acc-* 被过滤掉（顺序不变）
      final viewWithBuiltIn = viewOf([...view.parts, builtInScarf]);
      final removable = fittingRemovableParts(viewWithBuiltIn, ctx);
      expect(removable.map((p) => p.id), view.parts.map((p) => p.id));
      expect(removable.every((p) => ctx.isRealId(p.id)), isTrue);
      expect(removable.any((p) => p.id.startsWith('acc-')), isFalse);

      // 卸下真实外层：parts 去掉、removed 正确、位置变空
      final outer = view.firstInSlot(OutfitPartSlot.upperOuter)!;
      expect(outer.id, 'c8');
      final edit = planFittingRemove(view, outer.id);
      expect(edit.changed, isTrue);
      expect(edit.slot, isNull);
      expect(edit.added, isNull);
      expect(edit.removed.map((p) => p.id), ['c8']);
      expect(
        edit.parts.map((p) => p.id),
        view.parts.where((p) => p.id != 'c8').map((p) => p.id),
      );
      expect(edit.parts.any((p) => p.slot == OutfitPartSlot.upperOuter), isFalse);

      // 卸下后件仍在衣柜里，可以再拖回来
      final redrop = planFittingDrop(
        current: viewOf(edit.parts),
        item: FittingItem.clothing(byName('厚羽绒服')),
        context: ctx,
      );
      expect(redrop, isNotNull);
      expect(redrop!.added!.id, 'c9');
      expect(redrop.slot, OutfitPartSlot.upperOuter);

      // 空槽允许：只剩一件也能卸空；未知 id 不变
      final single = viewOf([shoePart(0)]);
      final emptied = planFittingRemove(single, 'shoe-run');
      expect(emptied.changed, isTrue);
      expect(emptied.parts, isEmpty);
      expect(emptied.removed.map((p) => p.id), ['shoe-run']);
      final unknown = planFittingRemove(view, 'ghost');
      expect(unknown.changed, isFalse);
      expect(unknown.removed, isEmpty);
      expect(unknown.parts.map((p) => p.id), view.parts.map((p) => p.id));
    });

    test('真实 DB 配件 rValue==0 → 可选：isOptionalAccessory 为真，穿上后 part.isOptional 为真', () {
      final ctx = FittingContext(wardrobe: rows, shoes: shoes);
      final optHat = byName('装饰帽');
      final optGloves = byName('装饰手套');
      final warmHat = byName('毛线帽');
      final warmGloves = byName('皮手套');

      expect(optHat.rOverride, 0, reason: 'DB 里关掉保暖开关 → rValue 0');
      expect(optGloves.rOverride, 0);
      expect(optHat.id, startsWith('c'));
      expect(FittingItem.clothing(optHat).isOptionalAccessory, isTrue);
      expect(FittingItem.clothing(optGloves).isOptionalAccessory, isTrue);
      expect(FittingItem.clothing(warmHat).isOptionalAccessory, isFalse);
      expect(FittingItem.clothing(warmGloves).isOptionalAccessory, isFalse);
      // 非配件即便 rOverride==0 也不算可选配件
      expect(
        FittingItem.clothing(const ClothingItem(
          id: 'c-zero',
          name: '零热阻内搭',
          role: LayerRole.base,
          warmth: 5,
          rOverride: 0,
        )).isOptionalAccessory,
        isFalse,
      );

      final baseView = viewOf([
        dbPart('薄长袖', OutfitPartSlot.upperInner),
        dbPart('加绒冬裤', OutfitPartSlot.lowerOuter),
        outfitPartFromShoe(shoes.first),
      ]);

      // 可选帽：穿上后快照标 isOptional、rValue 0
      final hatEdit = planFittingDrop(
        current: baseView,
        item: FittingItem.clothing(optHat),
        context: ctx,
      )!;
      expect(hatEdit.slot, OutfitPartSlot.head);
      expect(hatEdit.removed, isEmpty);
      expect(hatEdit.added!.id, optHat.id);
      expect(hatEdit.added!.isOptional, isTrue);
      expect(hatEdit.added!.rValue, 0);

      // 可选手套：配件槽；不同品类与帽共存
      final gloveEdit = planFittingDrop(
        current: viewOf(hatEdit.parts),
        item: FittingItem.clothing(optGloves),
        context: ctx,
      )!;
      expect(gloveEdit.slot, OutfitPartSlot.accessory);
      expect(gloveEdit.removed, isEmpty);
      expect(gloveEdit.added!.isOptional, isTrue);
      expect(gloveEdit.added!.rValue, 0);

      // 正常保暖配件：可选标记为假、rValue 为 warmth 换算值（warmth 10 → 0.357）
      final warmEdit = planFittingDrop(
        current: baseView,
        item: FittingItem.clothing(warmHat),
        context: ctx,
      )!;
      expect(warmEdit.slot, OutfitPartSlot.head);
      expect(warmEdit.added!.id, warmHat.id);
      expect(warmEdit.added!.isOptional, isFalse);
      expect(warmEdit.added!.rValue, closeTo(0.357, 1e-12));
    });

    test('非可选配件（DB 真实帽/围巾/手套）让头颈/手从偏薄变已保暖，且不改三区 rNeed/rWear', () {
      final ctx = FittingContext(wardrobe: rows, shoes: shoes);
      final baseView = viewOf([
        dbPart('薄长袖', OutfitPartSlot.upperInner),
        dbPart('加绒冬裤', OutfitPartSlot.lowerOuter),
        outfitPartFromShoe(shoes.first),
      ]);
      const weather = WeatherInput(feelsC: -5, windScale: 2);

      final before = evaluateFitting(view: baseView, context: ctx, weather: weather);
      expect(before.accessoryLines, ['头颈偏薄，建议戴帽子或围巾', '手偏冷，建议戴手套']);
      expect(before.missing, ['缺外层']);
      expect(before.rNeed, closeTo(0.47, 1e-9));
      expect(before.rWear, closeTo(0.159, 1e-9));

      // 只戴毛线帽：头颈已保暖、手仍偏冷
      final hatEdit = planFittingDrop(
        current: baseView,
        item: FittingItem.clothing(byName('毛线帽')),
        context: ctx,
      )!;
      final hatOnly = evaluateFitting(
        view: viewOf(hatEdit.parts),
        context: ctx,
        weather: weather,
      );
      expect(hatOnly.accessoryLines, ['头颈已保暖', '手偏冷，建议戴手套']);

      // 只围羊毛围巾：同样够头颈（覆盖 0.60 × 0.357 ≥ 0.204）
      final scarfEdit = planFittingDrop(
        current: baseView,
        item: FittingItem.clothing(byName('羊毛围巾')),
        context: ctx,
      )!;
      expect(scarfEdit.slot, OutfitPartSlot.accessory);
      final scarfOnly = evaluateFitting(
        view: viewOf(scarfEdit.parts),
        context: ctx,
        weather: weather,
      );
      expect(scarfOnly.accessoryLines, ['头颈已保暖', '手偏冷，建议戴手套']);

      // 帽 + 手套：头颈、手都已保暖
      final glovesEdit = planFittingDrop(
        current: viewOf(hatEdit.parts),
        item: FittingItem.clothing(byName('皮手套')),
        context: ctx,
      )!;
      expect(glovesEdit.slot, OutfitPartSlot.accessory);
      final both = evaluateFitting(
        view: viewOf(glovesEdit.parts),
        context: ctx,
        weather: weather,
      );
      expect(both.accessoryLines, ['头颈已保暖', '手已保暖']);

      // 配件不进三区报告：rNeed/rWear/detail 与不戴时完全一致
      expect(both.rNeed, closeTo(before.rNeed, 1e-12));
      expect(both.rWear, closeTo(before.rWear, 1e-12));
      expect(both.detailLabel, before.detailLabel);
      expect(both.conclusion, before.conclusion);
      expect(both.missing, before.missing);
      expect(both.ruleViolations, isEmpty);
    });
  });

  // ── 9. 配件可选规则与暖天 ──────────────────────────────────────────────

  group('配件：可选配件不参与保暖', () {
    test('可选配件不计入、混穿只算非可选；墨镜/棒球帽不供能；暖天 accessoryLines 为空', () {
      const wardrobe = [
        ...demoWardrobe,
        ClothingItem(
          id: 'c-warm-hat',
          name: '毛线帽',
          role: LayerRole.accessory,
          warmth: 10,
          category: 'hat',
        ),
        ClothingItem(
          id: 'c-warm-gloves',
          name: '皮手套',
          role: LayerRole.accessory,
          warmth: 10,
          category: 'gloves',
        ),
        ClothingItem(
          id: 'c-opt-hat',
          name: '装饰帽',
          role: LayerRole.accessory,
          warmth: 2,
          category: 'hat',
          rOverride: 0,
        ),
        ClothingItem(
          id: 'c-opt-gloves',
          name: '装饰手套',
          role: LayerRole.accessory,
          warmth: 2,
          category: 'gloves',
          rOverride: 0,
        ),
        ClothingItem(
          id: 'c-glasses-warm',
          name: '墨镜',
          role: LayerRole.accessory,
          warmth: 10,
          category: 'sunglasses',
        ),
      ];
      final ctx = contextOf(wardrobe: wardrobe);
      FittingItem item(String id) =>
          FittingItem.clothing(wardrobe.firstWhere((c) => c.id == id));

      final base = viewOf([
        part('top-longtee', OutfitPartSlot.upperInner),
        part('bot-winter', OutfitPartSlot.lowerOuter),
        shoePart(0),
      ]);
      const weather = WeatherInput(feelsC: -5, windScale: 2);
      final none = evaluateFitting(view: base, context: ctx, weather: weather);
      expect(none.accessoryLines, ['头颈偏薄，建议戴帽子或围巾', '手偏冷，建议戴手套']);

      // 可选帽 + 可选手套：穿着但不计入，结果与不戴完全一致
      final optHatEdit = planFittingDrop(
        current: base,
        item: item('c-opt-hat'),
        context: ctx,
      )!;
      expect(optHatEdit.added!.isOptional, isTrue);
      expect(optHatEdit.slot, OutfitPartSlot.head);
      final optGlovesEdit = planFittingDrop(
        current: viewOf(optHatEdit.parts),
        item: item('c-opt-gloves'),
        context: ctx,
      )!;
      expect(optGlovesEdit.added!.isOptional, isTrue);
      final opt = evaluateFitting(
        view: viewOf(optGlovesEdit.parts),
        context: ctx,
        weather: weather,
      );
      expect(opt.accessoryLines, none.accessoryLines);
      expect(opt.rNeed, closeTo(none.rNeed, 1e-12));
      expect(opt.rWear, closeTo(none.rWear, 1e-12));
      expect(opt.detailLabel, none.detailLabel);

      // 非可选帽 + 可选手套：只算非可选（头暖、手仍冷）
      final mix1a = planFittingDrop(
        current: base,
        item: item('c-warm-hat'),
        context: ctx,
      )!;
      final mix1b = planFittingDrop(
        current: viewOf(mix1a.parts),
        item: item('c-opt-gloves'),
        context: ctx,
      )!;
      final mix1 = evaluateFitting(
        view: viewOf(mix1b.parts),
        context: ctx,
        weather: weather,
      );
      expect(mix1.accessoryLines, ['头颈已保暖', '手偏冷，建议戴手套']);

      // 可选帽 + 非可选手套：只算非可选（头仍冷、手暖）
      final mix2a = planFittingDrop(
        current: base,
        item: item('c-opt-hat'),
        context: ctx,
      )!;
      final mix2b = planFittingDrop(
        current: viewOf(mix2a.parts),
        item: item('c-warm-gloves'),
        context: ctx,
      )!;
      final mix2 = evaluateFitting(
        view: viewOf(mix2b.parts),
        context: ctx,
        weather: weather,
      );
      expect(mix2.accessoryLines, ['头颈偏薄，建议戴帽子或围巾', '手已保暖']);

      // 非可选墨镜（有热阻但覆盖为空）：不供头颈/手，结果同不戴
      final glassesEdit = planFittingDrop(
        current: base,
        item: item('c-glasses-warm'),
        context: ctx,
      )!;
      expect(glassesEdit.added!.slot, OutfitPartSlot.head);
      expect(glassesEdit.added!.isOptional, isFalse);
      expect(glassesEdit.added!.category, 'sunglasses');
      final glasses = evaluateFitting(
        view: viewOf(glassesEdit.parts),
        context: ctx,
        weather: weather,
      );
      expect(glasses.accessoryLines, none.accessoryLines);

      // 内置棒球帽/墨镜（可选）不供能
      final withBuiltIn = viewOf([
        ...base.parts,
        const OutfitPartView(
          id: 'acc-cap',
          name: '棒球帽',
          slot: OutfitPartSlot.head,
          category: 'hat',
          warmth: 1,
          rValue: 0.06,
          sleeve: 'none',
          isOptional: true,
        ),
        const OutfitPartView(
          id: 'acc-sunglasses',
          name: '墨镜',
          slot: OutfitPartSlot.head,
          category: 'sunglasses',
          warmth: 1,
          rValue: 0.06,
          sleeve: 'none',
          isOptional: true,
        ),
      ]);
      expect(
        evaluateFitting(view: withBuiltIn, context: ctx, weather: weather)
            .accessoryLines,
        none.accessoryLines,
      );

      // 暖天：16℃ 推荐套自带可选棒球帽/墨镜，头颈/手需求低 → accessoryLines 为空
      final d16 = digest(16);
      final rec16 = recAt(16);
      expect(
        rec16.solution.optionalAccessories.map((a) => a.id),
        containsAll(['acc-cap', 'acc-sunglasses']),
      );
      final view16 = OutfitView.fromRecommendation(rec16);
      expect(view16.partById('acc-cap')!.isOptional, isTrue);
      expect(view16.partById('acc-sunglasses')!.isOptional, isTrue);
      final ev16 = evaluateFitting(
        view: view16,
        context: contextOf(),
        weather: weatherOf(d16),
      );
      expect(ev16.accessoryLines, isEmpty);

      // 把这套暖天部件搬到 -5℃ 评估：棒球帽/墨镜仍不计入，头颈/手偏薄
      final cold16 = evaluateFitting(
        view: view16,
        context: contextOf(),
        weather: const WeatherInput(feelsC: -5, windScale: 2),
      );
      expect(cold16.accessoryLines, ['头颈偏薄，建议戴帽子或围巾', '手偏冷，建议戴手套']);
    });
  });

  // ── 10. 叠穿折减 ───────────────────────────────────────────────────────

  group('叠穿折减', () {
    test('中层 0.8、秋裤 0.6：等价 view 对比供给，确认折减真的生效', () {
      const base = ClothingItem(
        id: 'c-scale-base',
        name: '内搭',
        role: LayerRole.base,
        warmth: 4,
        sleeve: Sleeve.long,
        category: 'top',
      );
      const midItem = ClothingItem(
        id: 'c-scale-mid',
        name: '中层',
        role: LayerRole.base,
        warmth: 5,
        sleeve: Sleeve.long,
        category: 'top',
      );
      const innerItem = ClothingItem(
        id: 'c-scale-inner',
        name: '第二件内搭',
        role: LayerRole.base,
        warmth: 5,
        sleeve: Sleeve.long,
        category: 'top',
      );
      const bottom = ClothingItem(
        id: 'c-scale-bottom',
        name: '厚裤',
        role: LayerRole.bottom,
        warmth: 7,
        category: 'pants',
      );
      final ctx = contextOf(wardrobe: [base, midItem, innerItem, bottom]);

      // 20℃：躯干是 binding；中层(0.8) vs 同一件放内层(1.0)
      final midView = viewOf([
        outfitPartFromClothing(base, OutfitPartSlot.upperInner),
        outfitPartFromClothing(midItem, OutfitPartSlot.upperMid),
        outfitPartFromClothing(bottom, OutfitPartSlot.lowerOuter),
      ]);
      final innerView = viewOf([
        outfitPartFromClothing(base, OutfitPartSlot.upperInner),
        outfitPartFromClothing(innerItem, OutfitPartSlot.upperInner),
        outfitPartFromClothing(bottom, OutfitPartSlot.lowerOuter),
      ]);
      final midEv = evaluate(midView, feels: 20, context: ctx);
      final innerEv = evaluate(innerView, feels: 20, context: ctx);
      final rBase = const ThermalParams().warmR(4);
      final rMid = const ThermalParams().warmR(5);
      expect(midEv.rNeed, closeTo(0.1, 1e-9));
      expect(
        midEv.rWear,
        closeTo(rBase + rMid * midLayerScale, 1e-9),
        reason: '中层按 0.8 折减',
      );
      expect(innerEv.rWear, closeTo(rBase + rMid, 1e-9), reason: '放内层不折减');
      expect(
        innerEv.rWear - midEv.rWear,
        closeTo(rMid * (1 - midLayerScale), 1e-9),
      );
      expect(midEv.rWear, lessThan(innerEv.rWear));

      // R27 −0.06：25℃ 三区需求都夹到 0，evaluateFitting 没有 binding 区，
      // 改用 23.5℃：躯干需求 0.008（≤0.02 不参与 binding）、腿 0.029 是唯一 binding；
      // 秋裤(0.6) vs 不穿。
      final pants = viewOf([part('bot-thick', OutfitPartSlot.lowerOuter)]);
      final pantsInner = viewOf([
        part('bot-thick', OutfitPartSlot.lowerOuter),
        part('bot-thermal', OutfitPartSlot.lowerInner),
      ]);
      final pantsEv = evaluate(pants, feels: 23.5, context: ctx);
      final pantsInnerEv = evaluate(pantsInner, feels: 23.5, context: ctx);
      final rThick = const ThermalParams().warmR(7);
      final rThermal = const ThermalParams().warmR(5);
      expect(pantsEv.rNeed, closeTo(0.0288671875, 1e-9));
      expect(pantsEv.rWear, closeTo(rThick, 1e-9), reason: '腿是 binding → rWear = 腿实际供给');
      expect(
        pantsInnerEv.rWear,
        closeTo(rThick + rThermal * innerBottomScale, 1e-9),
        reason: '秋裤按 0.6 折减',
      );
      expect(
        pantsInnerEv.rWear,
        lessThan(rThick + rThermal),
        reason: '不折减会高估 0.4 × r',
      );
      expect(pantsInnerEv.ruleViolations, contains('6℃ 以上不用穿秋裤'));
    });
  });

  // ── 11. 越规则提示 ─────────────────────────────────────────────────────

  group('越规则：放行但提示', () {
    test('短袖：羽绒/壳/厚薄外套/中层/单穿 <14℃；结论仍按公式', () {
      // 短袖 + 厚羽绒（-5℃）：含「短袖配羽绒，胳膊会冻着」，结论仍按公式
      final shortDown = evaluate(
        viewOf([
          part('top-tee', OutfitPartSlot.upperInner),
          part('out-down-l', OutfitPartSlot.upperOuter),
          part('bot-thick', OutfitPartSlot.lowerOuter),
          shoePart(0),
        ]),
        feels: -5,
      );
      expect(shortDown.ruleViolations, contains('短袖配羽绒，胳膊会冻着'));
      expect(shortDown.ruleViolations, contains('14℃ 以下短袖太冷'));
      expect(shortDown.detailLabel, '胳膊偏薄，建议加一件');
      expect(shortDown.conclusion, FittingConclusion.cold);
      expect(shortDown.conclusionLabel, '可能偏冷');
      expect(shortDown.suggestion, '胳膊偏薄，建议加一件');
      expect(shortDown.rNeed, closeTo(0.304, 1e-9));
      expect(shortDown.rWear, closeTo(0.25995, 1e-9));

      // 短袖 + 壳叠在 upperShell（推荐里「壳罩羽绒」的位置）
      final shortShellLayer = evaluate(
        viewOf([
          part('top-tee', OutfitPartSlot.upperInner),
          part('out-shell', OutfitPartSlot.upperShell),
        ]),
        feels: 20,
      );
      expect(shortShellLayer.ruleViolations, ['冲锋衣罩在光胳膊上不挡冷']);
      // 短袖 + 壳当外层
      final shortShellOuter = evaluate(
        viewOf([
          part('top-tee', OutfitPartSlot.upperInner),
          part('out-shell', OutfitPartSlot.upperOuter),
        ]),
        feels: 20,
      );
      expect(shortShellOuter.ruleViolations, ['冲锋衣罩在光胳膊上不挡冷']);

      // 短袖 + 厚 outerLight(warmth 8)：含「短袖配厚外套，胳膊会冷」
      final shortThick = evaluate(
        viewOf([
          part('top-tee', OutfitPartSlot.upperInner),
          part('out-coat', OutfitPartSlot.upperOuter),
          part('bot-thick', OutfitPartSlot.lowerOuter),
          shoePart(0),
        ]),
        feels: 20,
      );
      expect(shortThick.ruleViolations, ['短袖配厚外套，胳膊会冷']);

      // 短袖 + 薄外套( warmth 5 )：20℃ 合法不报；10℃ 报「14℃ 以下短袖太冷」
      final shortThin = evaluate(
        viewOf([
          part('top-tee', OutfitPartSlot.upperInner),
          part('out-light', OutfitPartSlot.upperOuter),
          part('bot-thick', OutfitPartSlot.lowerOuter),
          shoePart(0),
        ]),
        feels: 20,
      );
      expect(shortThin.ruleViolations, isEmpty, reason: '14℃ 以上短袖 + 薄外套是合法穿法');
      final shortThinCold = evaluate(
        viewOf([
          part('top-tee', OutfitPartSlot.upperInner),
          part('out-light', OutfitPartSlot.upperOuter),
          part('bot-thick', OutfitPartSlot.lowerOuter),
          shoePart(0),
        ]),
        feels: 10,
      );
      expect(shortThinCold.ruleViolations, ['14℃ 以下短袖太冷']);

      // 短袖 + 长袖中层（18℃，不触发叠中层温度上限）：只报中层
      final shortMid = evaluate(
        viewOf([
          part('top-tee', OutfitPartSlot.upperInner),
          part('top-longtee', OutfitPartSlot.upperMid),
          part('bot-thick', OutfitPartSlot.lowerOuter),
          shoePart(0),
        ]),
        feels: 18,
      );
      expect(shortMid.ruleViolations, ['短袖外面套不了长袖中层']);

      // 短袖单穿：10℃ 报 <14℃；15℃ 不报（但公式上仍偏薄 → 放行不拦）
      final shortAlone10 = evaluate(
        viewOf([
          part('top-tee', OutfitPartSlot.upperInner),
          part('bot-thick', OutfitPartSlot.lowerOuter),
          shoePart(0),
        ]),
        feels: 10,
      );
      expect(shortAlone10.ruleViolations, ['14℃ 以下短袖太冷']);
      final shortAlone15 = evaluate(
        viewOf([
          part('top-tee', OutfitPartSlot.upperInner),
          part('bot-thick', OutfitPartSlot.lowerOuter),
          shoePart(0),
        ]),
        feels: 15,
      );
      expect(shortAlone15.ruleViolations, isEmpty);
      expect(shortAlone15.detailLabel, '上身偏薄，建议加一件');
      expect(shortAlone15.conclusion, FittingConclusion.cold);
    });

    test('薄外套当中层：外层空/薄外套/壳 三种越规则；外层羽绒合法', () {
      final base = part('top-longtee', OutfitPartSlot.upperInner);
      final bottom = part('bot-thick', OutfitPartSlot.lowerOuter);
      final shoe = shoePart(0);
      const generic = '薄外套当中层时，外面要再穿一件厚外层';
      const shellMsg = '冲锋衣罩在薄外套外面不挡风';

      // 外层空
      final noOuter = evaluate(
        viewOf([base, part('out-light', OutfitPartSlot.upperMid), bottom, shoe]),
        feels: 10,
      );
      expect(noOuter.ruleViolations, [generic]);
      expect(noOuter.conclusion, FittingConclusion.cold);

      // 外层是薄外套（抓绒 / 薄外套）
      final thinOuter = evaluate(
        viewOf([
          base,
          part('out-light', OutfitPartSlot.upperMid),
          part('out-coat', OutfitPartSlot.upperOuter),
          bottom,
          shoe,
        ]),
        feels: 5,
      );
      expect(thinOuter.ruleViolations, [generic]);

      // 外层是壳：壳在 upperShell（拖入落点）或 upperOuter 都报壳专句
      final shellLayer = evaluate(
        viewOf([
          base,
          part('out-light', OutfitPartSlot.upperMid),
          part('out-shell', OutfitPartSlot.upperShell),
          bottom,
          shoe,
        ]),
        feels: 5,
      );
      expect(shellLayer.ruleViolations, [shellMsg]);
      final shellOuter = evaluate(
        viewOf([
          base,
          part('out-light', OutfitPartSlot.upperMid),
          part('out-shell', OutfitPartSlot.upperOuter),
          bottom,
          shoe,
        ]),
        feels: 5,
      );
      expect(shellOuter.ruleViolations, [shellMsg]);

      // 外层是羽绒：合法（薄外套当中层 + 羽绒外层）
      final downOuter = evaluate(
        viewOf([
          base,
          part('out-light', OutfitPartSlot.upperMid),
          part('out-down-l', OutfitPartSlot.upperOuter),
          bottom,
          shoe,
        ]),
        feels: 0,
      );
      expect(downOuter.ruleViolations, isEmpty);
    });

    test('暖天温度上限：外套≥27℃、羽绒≥20℃、壳≥24℃、叠中层>18℃、秋裤>6℃、零下薄外套', () {
      final base = part('top-longtee', OutfitPartSlot.upperInner);
      final bottom = part('bot-thin', OutfitPartSlot.lowerOuter);
      final shoe = shoePart(0);

      // 外套：27℃ 及以上
      final outer27 = evaluate(
        viewOf([base, part('out-light', OutfitPartSlot.upperOuter), bottom, shoe]),
        feels: 27,
      );
      expect(outer27.ruleViolations, contains('27℃ 以上不需要外套'));
      final outer26 = evaluate(
        viewOf([base, part('out-light', OutfitPartSlot.upperOuter), bottom, shoe]),
        feels: 26,
      );
      expect(outer26.ruleViolations, isEmpty);

      // 羽绒：20℃ 及以上
      final down20 = evaluate(
        viewOf([base, part('out-down-s', OutfitPartSlot.upperOuter), bottom, shoe]),
        feels: 20,
      );
      expect(down20.ruleViolations, ['20℃ 以上不用穿羽绒']);
      final down19 = evaluate(
        viewOf([base, part('out-down-s', OutfitPartSlot.upperOuter), bottom, shoe]),
        feels: 19,
      );
      expect(down19.ruleViolations, isEmpty);

      // 壳：24℃ 及以上（壳当外层、壳叠在 upperShell 都算）
      final shellOuter24 = evaluate(
        viewOf([base, part('out-shell', OutfitPartSlot.upperOuter), bottom, shoe]),
        feels: 24,
      );
      expect(shellOuter24.ruleViolations, ['24℃ 以上不用穿冲锋衣']);
      final shellLayer24 = evaluate(
        viewOf([base, part('out-shell', OutfitPartSlot.upperShell), bottom, shoe]),
        feels: 24,
      );
      expect(shellLayer24.ruleViolations, ['24℃ 以上不用穿冲锋衣']);
      final shellLayer23 = evaluate(
        viewOf([base, part('out-shell', OutfitPartSlot.upperShell), bottom, shoe]),
        feels: 23,
      );
      expect(shellLayer23.ruleViolations, isEmpty);

      // 中层：18℃ 以上
      final mid19 = evaluate(
        viewOf([base, part('top-thermal', OutfitPartSlot.upperMid), bottom, shoe]),
        feels: 19,
      );
      expect(mid19.ruleViolations, ['18℃ 以上不用叠中层']);
      final mid18 = evaluate(
        viewOf([base, part('top-thermal', OutfitPartSlot.upperMid), bottom, shoe]),
        feels: 18,
      );
      expect(mid18.ruleViolations, isEmpty);

      // 秋裤：6℃ 以上
      final thermal7 = evaluate(
        viewOf([
          base,
          part('bot-thick', OutfitPartSlot.lowerOuter),
          part('bot-thermal', OutfitPartSlot.lowerInner),
          shoe,
        ]),
        feels: 7,
      );
      expect(thermal7.ruleViolations, ['6℃ 以上不用穿秋裤']);
      final thermal6 = evaluate(
        viewOf([
          base,
          part('bot-thick', OutfitPartSlot.lowerOuter),
          part('bot-thermal', OutfitPartSlot.lowerInner),
          shoe,
        ]),
        feels: 6,
      );
      expect(thermal6.ruleViolations, isEmpty);

      // 零下薄外套挡不住风：0℃ 及以下
      final light0 = evaluate(
        viewOf([base, part('out-light', OutfitPartSlot.upperOuter), bottom, shoe]),
        feels: 0,
      );
      expect(light0.ruleViolations, contains('零下薄外套挡不住风'));
      final light1 = evaluate(
        viewOf([base, part('out-light', OutfitPartSlot.upperOuter), bottom, shoe]),
        feels: 1,
      );
      expect(light1.ruleViolations, isEmpty);
    });
  });

  // ── 12. 手动方案视图 ───────────────────────────────────────────────────

  group('buildFittingManualView', () {
    test('isManual/fitLabel=结论/manualHint/天气字段；无评估回退；清空 zoneLine/timeline/warnings/gaps；保留 isPe/score；fittingWeatherInput 同口径', () {
      final ctx = contextOf();
      final d = digest(20);
      final rec = recAt(20);
      final base = OutfitView.fromRecommendation(rec);
      final edit = planFittingDrop(
        current: base,
        item: FittingItem.clothing(clothing('out-down-l')),
        context: ctx,
      )!;
      final ev = evaluateFitting(
        view: viewOf(edit.parts),
        context: ctx,
        weather: weatherOf(d),
      );
      expect(ev.conclusionLabel, '可能偏热');
      expect(ev.detailLabel, '上身偏厚，可以减一件');

      // source 带旧 fitLabel、分区行、时间线、告警、缺口、体育课与评分
      final source = OutfitView(
        parts: base.parts,
        fitLabel: '刚刚好',
        zoneLine: base.zoneLine,
        windScale: 4,
        precipProb: 0.35,
        hasWeather: true,
        isPe: true,
        peVenue: 'outdoor',
        feels: 6.5,
        showFeels: true,
        morningFeels: 4,
        middayFeels: 12,
        eveningFeels: 6,
        timeline: const [
          OutfitTimelineView(label: '中午 12℃', garments: '薄外套', action: '脱掉薄外套'),
        ],
        warnings: const ['旧告警'],
        gaps: const ['旧缺口'],
        isManual: false,
        rNeed: 0.9,
        rWear: 0.8,
        score: 88.5,
        weatherLabel: '晴',
        currentTempC: 8,
        currentFeelsC: 6.5,
      );
      expect(source.zoneLine, isNotNull);
      expect(source.timeline, isNotEmpty);

      final manual = buildFittingManualView(
        source: source,
        parts: edit.parts,
        evaluation: ev,
      );
      expect(manual.isManual, isTrue);
      expect(manual.manualHint, kManualOutfitHint);
      expect(manual.manualHint, '这套和推荐不太一样，可能不够暖，注意看体感');
      expect(manual.fitLabel, ev.conclusionLabel);
      expect(manual.fitLabel, '可能偏热');
      expect(manual.rNeed, ev.rNeed);
      expect(manual.rWear, ev.rWear);
      expect(manual.rNeed, isNot(source.rNeed));
      expect(manual.rWear, isNot(source.rWear));
      expect(manual.parts, same(edit.parts));

      // 手动方案不带旧套的时间线/分区行/告警/缺口
      expect(manual.zoneLine, isNull);
      expect(manual.timeline, isEmpty);
      expect(manual.warnings, isEmpty);
      expect(manual.gaps, isEmpty);

      // 天气、体感、体育课、评分沿用 source
      expect(manual.windScale, 4);
      expect(manual.precipProb, 0.35);
      expect(manual.hasWeather, isTrue);
      expect(manual.isPe, isTrue);
      expect(manual.peVenue, 'outdoor');
      expect(manual.feels, 6.5);
      expect(manual.showFeels, isTrue);
      expect(manual.morningFeels, 4);
      expect(manual.middayFeels, 12);
      expect(manual.eveningFeels, 6);
      expect(manual.weatherLabel, '晴');
      expect(manual.currentTempC, 8);
      expect(manual.currentFeelsC, 6.5);
      expect(manual.score, 88.5);

      // 无评估：fitLabel 留空（卡片只显示「手动」徽标），rNeed/rWear 沿用 source
      final source2 = OutfitView(
        parts: [part('top-longtee', OutfitPartSlot.upperInner)],
        fitLabel: '刚刚好',
        zoneLine: '上身 0.16/0.42',
        windScale: 3,
        precipProb: 20,
        hasWeather: false,
        isPe: false,
        feels: 12,
        showFeels: false,
        timeline: const [
          OutfitTimelineView(label: '中午', garments: '薄外套', action: '脱掉'),
        ],
        warnings: const ['旧告警'],
        gaps: const ['旧缺口'],
        rNeed: 0.5,
        rWear: 0.4,
        score: 77,
      );
      final manual2 =
          buildFittingManualView(source: source2, parts: source2.parts);
      expect(manual2.isManual, isTrue);
      expect(manual2.manualHint, kManualOutfitHint);
      expect(manual2.fitLabel, '', reason: '无评估时留空，卡片只显示「手动」徽标');
      expect(manual2.rNeed, 0.5);
      expect(manual2.rWear, 0.4);
      expect(manual2.score, 77);
      expect(manual2.hasWeather, isFalse);
      expect(manual2.zoneLine, isNull);
      expect(manual2.timeline, isEmpty);
      expect(manual2.warnings, isEmpty);
      expect(manual2.gaps, isEmpty);

      // WeatherDigest → WeatherInput：降水百分数 / 100，活动/场地透传
      final dWeather = digest(-5, wind: 4, pop: 80);
      final w = fittingWeatherInput(
        commuteFeels: dWeather.commuteFeels,
        windScale: dWeather.windScale,
        precipProbPct: dWeather.precipProb,
      );
      expect(w.feelsC, -5);
      expect(w.windScale, 4);
      expect(w.precipProb, closeTo(0.8, 1e-12));
      expect(w.activity, Activity.lesson);
      expect(w.peVenue, isNull);

      final wPe = fittingWeatherInput(
        commuteFeels: dWeather.commuteFeels,
        windScale: dWeather.windScale,
        precipProbPct: dWeather.precipProb,
        activity: Activity.pe,
        peVenue: PeVenue.outdoor,
      );
      expect(wPe.activity, Activity.pe);
      expect(wPe.peVenue, PeVenue.outdoor);

      // 用到评估里：雨天 80% 降水与推荐同口径
      final recRain = recAt(5, wind: 4, pop: 80);
      final dRain = digest(5, wind: 4, pop: 80);
      final evRain = evaluateFitting(
        view: OutfitView.fromRecommendation(recRain),
        context: contextOf(),
        weather: weatherOf(dRain),
      );
      expect(evRain.rNeed, closeTo(recRain.solution.rNeed, 1e-9));
      expect(evRain.rWear, closeTo(recRain.solution.rWear, 1e-9));
      expect(evRain.detailLabel, recRain.fitLabel);
    });
  });
}
