import '../core/constants/enums.dart';
import 'models.dart';
import 'outfit_service.dart';
import 'weather_condition.dart';

/// 手动替换后的固定提示：不拦用户，只提醒这套已经偏离算法推荐。
const String kManualOutfitHint = '这套和推荐不太一样，可能不够暖，注意看体感';

/// 手动搭配在卡上显示的标签（不再声称是算法算出的「刚刚好」）。
const String kManualFitLabel = '手动搭配';

/// R22：手动方案卡片上的「手动」徽标（与冷热结论徽标并排显示）。
const String kManualBadgeLabel = '手动';

/// 当天日期键：`YYYY-MM-DD`（本地日期）。
String outfitDateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// 人体模型上的部位 / 可替换槽位。
///
/// 与 `ClothingSlot` 不同：这里的粒度是「穿在身体的哪一层」，既给模型分层，
/// 也给替换备选划定槽位；落库时再映射回 `ClothingSlot + layer`。
enum OutfitPartSlot {
  /// 帽 / 墨镜（头部配件）
  head,

  /// 上身内层（内搭 / 连衣裙 / 旗袍）
  upperInner,

  /// 上身中层（卫衣 / 薄抓绒）
  upperMid,

  /// 上身外层（薄外套 / 羽绒 / 棉服）
  upperOuter,

  /// 上身外壳（冲锋衣，体育课洋葱式穿法）
  upperShell,

  /// 下装（裤 / 裙）
  lowerOuter,

  /// 下装内层（秋裤）
  lowerInner,

  /// 配件（围巾 / 手套 / 袖套等）
  accessory,

  /// 鞋
  shoe,
}

String outfitPartSlotLabel(OutfitPartSlot slot) => switch (slot) {
  OutfitPartSlot.head => '帽子/墨镜',
  OutfitPartSlot.upperInner => '上身内层',
  OutfitPartSlot.upperMid => '上身中层',
  OutfitPartSlot.upperOuter => '上身外层',
  OutfitPartSlot.upperShell => '上身外壳',
  OutfitPartSlot.lowerOuter => '下装',
  OutfitPartSlot.lowerInner => '下装内层',
  OutfitPartSlot.accessory => '配件',
  OutfitPartSlot.shoe => '鞋',
};

/// 把内置配件的 id 归成跟衣柜配件一致的品类名。
String normalizedAccessoryCategory(String id, String category) {
  if (category.isNotEmpty && category != 'other' && category != 'accessory') {
    return category;
  }
  return switch (id) {
    'acc-beanie' || 'acc-cap' => 'hat',
    'acc-sunglasses' => 'sunglasses',
    'acc-scarf' => 'scarf',
    'acc-gloves' => 'gloves',
    'acc-sleevelet' => 'sleevelet',
    _ => category.isEmpty ? 'other' : category,
  };
}

/// 内置配件（没有数据库行）的稳定 id；落库后重建时按名字找回。
const Map<String, String> _builtInAccessoryByName = {
  '手套': 'acc-gloves',
  '围巾': 'acc-scarf',
  '棉帽': 'acc-beanie',
  '棒球帽': 'acc-cap',
  '袖套': 'acc-sleevelet',
  '墨镜': 'acc-sunglasses',
};

String? builtInAccessoryIdForName(String name) => _builtInAccessoryByName[name];

bool isHeadAccessory({required String id, required String category}) =>
    category == 'hat' ||
    category == 'sunglasses' ||
    id == 'acc-beanie' ||
    id == 'acc-cap' ||
    id == 'acc-sunglasses';

/// 一件穿在身上的部件（衣物 / 配件 / 鞋）。既是模型渲染输入，也是锁定快照单元。
class OutfitPartView {
  const OutfitPartView({
    required this.id,
    required this.name,
    required this.slot,
    required this.category,
    this.color,
    this.warmth = 0,
    this.rValue,
    this.sleeve,
    this.isOptional = false,
  });

  final String id;
  final String name;
  final OutfitPartSlot slot;

  /// 细分品类：`top` / `coat` / `pants` / `skirt` / `dress` / `hat` / `scarf` /
  /// `gloves` / `sunglasses`，或鞋型 `sneaker` / `boot` …。
  final String category;

  /// 衣柜里记的颜色（可空；模型会按品类用默认色兜底）。
  final String? color;

  final int warmth;

  /// 落库用的热阻快照；空时按 warmth 重新换算。
  final double? rValue;

  /// `short` / `long` / `none`；用于模型区分短袖和长袖。
  final String? sleeve;

  /// 是否为「可选配件」（不参与保暖计算，只提示按需自取）。
  final bool isOptional;

  bool get isShoe => slot == OutfitPartSlot.shoe;

  OutfitPartView copyWith({
    String? id,
    String? name,
    OutfitPartSlot? slot,
    String? category,
    String? color,
    int? warmth,
    double? rValue,
    String? sleeve,
    bool? isOptional,
  }) => OutfitPartView(
    id: id ?? this.id,
    name: name ?? this.name,
    slot: slot ?? this.slot,
    category: category ?? this.category,
    color: color ?? this.color,
    warmth: warmth ?? this.warmth,
    rValue: rValue ?? this.rValue,
    sleeve: sleeve ?? this.sleeve,
    isOptional: isOptional ?? this.isOptional,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'slot': slot.name,
    'category': category,
    if (color != null) 'color': color,
    'warmth': warmth,
    if (rValue != null) 'r': rValue,
    if (sleeve != null) 'sleeve': sleeve,
    'optional': isOptional,
  };

  static OutfitPartView fromJson(Map<String, dynamic> json) {
    final slotName = json['slot'] as String? ?? '';
    final slot = OutfitPartSlot.values.firstWhere(
      (s) => s.name == slotName,
      orElse: () => OutfitPartSlot.accessory,
    );
    final rawWarmth = json['warmth'];
    final rawR = json['r'];
    return OutfitPartView(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      slot: slot,
      category: json['category'] as String? ?? 'other',
      color: json['color'] as String?,
      warmth: rawWarmth is num ? rawWarmth.toInt() : 0,
      rValue: rawR is num ? rawR.toDouble() : null,
      sleeve: json['sleeve'] as String?,
      isOptional: json['optional'] as bool? ?? false,
    );
  }
}

/// 一天里的穿脱阶段（来自算法 timeline，或手动搭配时为空）。
class OutfitTimelineView {
  const OutfitTimelineView({
    required this.label,
    required this.garments,
    required this.action,
  });

  final String label;
  final String garments;
  final String action;

  Map<String, dynamic> toJson() => {
    'label': label,
    'garments': garments,
    'action': action,
  };

  static OutfitTimelineView fromJson(Map<String, dynamic> json) =>
      OutfitTimelineView(
        label: json['label'] as String? ?? '',
        garments: json['garments'] as String? ?? '',
        action: json['action'] as String? ?? '',
      );
}

/// 卡片 + 人体模型共用的展示视图。
///
/// 锁定快照保存的就是它；手动替换也是在这上面替换部件，因此「锁定的就是
/// 当前看到的那套」不需要再和算法结果对账。
class OutfitView {
  const OutfitView({
    required this.parts,
    required this.fitLabel,
    this.zoneLine,
    required this.windScale,
    required this.precipProb,
    this.hasWeather = true,
    required this.isPe,
    this.peVenue,
    required this.feels,
    required this.showFeels,
    this.morningFeels,
    this.middayFeels,
    this.eveningFeels,
    this.timeline = const [],
    this.warnings = const [],
    this.gaps = const [],
    this.isManual = false,
    this.manualHint,
    this.rNeed,
    this.rWear,
    this.score,
    this.weatherLabel,
    this.currentTempC,
    this.currentFeelsC,
  });

  final List<OutfitPartView> parts;
  final String fitLabel;

  /// 「上身 1.20/1.15 · 腿 1.00/1.05」这类分区体检行；手动搭配后留空。
  final String? zoneLine;
  final int windScale;
  final double precipProb;

  /// 是否有可展示的天气数据；手动搭配离线恢复时可能没有。
  final bool hasWeather;
  final bool isPe;
  final String? peVenue;
  final double feels;
  final bool showFeels;
  final double? morningFeels;
  final double? middayFeels;
  final double? eveningFeels;
  final List<OutfitTimelineView> timeline;
  final List<String> warnings;
  final List<String> gaps;
  final bool isManual;
  final String? manualHint;
  final double? rNeed;
  final double? rWear;
  final double? score;

  /// R18：当前天气现象（晴 / 多云 / 阴 / …）；空 = 没有天气现象数据，不显示。
  final String? weatherLabel;

  /// R18：当前整点气温 / 体感（℃）；随锁定快照一起保存，锁定时不随刷新变。
  final double? currentTempC;
  final double? currentFeelsC;

  /// 天气行展示数据；没有天气现象时不显示（不硬编"未知"占位）。
  WeatherNow? get weatherNow => weatherLabel == null
      ? null
      : WeatherNow(
          phenomenon: weatherLabel!,
          tempC: currentTempC,
          feelsC: currentFeelsC,
        );

  OutfitPartView? partById(String id) {
    for (final p in parts) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<OutfitPartView> partsInSlot(OutfitPartSlot slot) =>
      parts.where((p) => p.slot == slot).toList();

  OutfitPartView? firstInSlot(OutfitPartSlot slot) {
    for (final p in parts) {
      if (p.slot == slot) return p;
    }
    return null;
  }

  OutfitPartView? get shoe => firstInSlot(OutfitPartSlot.shoe);

  /// 上身的全部层（含内层、中层、外层、外壳），供手动替换时检查重复。
  List<OutfitPartView> get upperParts => [
    ...partsInSlot(OutfitPartSlot.upperInner),
    ...partsInSlot(OutfitPartSlot.upperMid),
    ...partsInSlot(OutfitPartSlot.upperOuter),
    ...partsInSlot(OutfitPartSlot.upperShell),
  ];

  bool get hasOnePiece {
    final base = firstInSlot(OutfitPartSlot.upperInner);
    return base != null &&
        (base.category == 'dress' || base.category == 'qipao');
  }

  bool get hasLower =>
      partsInSlot(OutfitPartSlot.lowerOuter).isNotEmpty ||
      partsInSlot(OutfitPartSlot.lowerInner).isNotEmpty ||
      hasOnePiece;

  /// 把 [targetPartId] 换成 [replacement]（备选件）。
  OutfitView replaceTarget({
    required String targetPartId,
    required OutfitPartView replacement,
  }) {
    final targetIndex = parts.indexWhere((p) => p.id == targetPartId);
    if (targetIndex < 0) return this;
    final target = parts[targetIndex];
    if (target.slot != replacement.slot) return this;
    return _replaceAt(targetIndex, replacement);
  }

  OutfitView _replaceAt(int index, OutfitPartView replacement) {
    final next = List<OutfitPartView>.from(parts);
    next[index] = replacement;
    return OutfitView(
      parts: next,
      fitLabel: kManualFitLabel,
      zoneLine: null,
      windScale: windScale,
      precipProb: precipProb,
      hasWeather: hasWeather,
      isPe: isPe,
      peVenue: peVenue,
      feels: feels,
      showFeels: showFeels,
      morningFeels: morningFeels,
      middayFeels: middayFeels,
      eveningFeels: eveningFeels,
      timeline: const [],
      warnings: const [],
      gaps: const [],
      isManual: true,
      manualHint: kManualOutfitHint,
      rNeed: rNeed,
      rWear: rWear,
      score: score,
      weatherLabel: weatherLabel,
      currentTempC: currentTempC,
      currentFeelsC: currentFeelsC,
    );
  }

  /// 从算法推荐转成展示视图。
  factory OutfitView.fromRecommendation(
    OutfitRecommendation rec, {
    bool isManual = false,
    String? manualHint,
    String fitLabel = '',
  }) {
    final s = rec.solution;
    final parts = <OutfitPartView>[];

    void addClothing(
      ClothingItem item,
      OutfitPartSlot slot, {
      bool optional = false,
      bool accessory = false,
    }) {
      final category = accessory
          ? normalizedAccessoryCategory(item.id, item.category)
          : item.category;
      parts.add(
        OutfitPartView(
          id: item.id,
          name: item.name,
          slot: accessory
              ? (isHeadAccessory(id: item.id, category: category)
                    ? OutfitPartSlot.head
                    : OutfitPartSlot.accessory)
              : slot,
          category: category,
          color: item.color,
          warmth: item.warmth,
          rValue: _rOf(item),
          sleeve: item.sleeve.name,
          isOptional: optional,
        ),
      );
    }

    addClothing(s.base, OutfitPartSlot.upperInner);
    if (s.mid != null) addClothing(s.mid!, OutfitPartSlot.upperMid);
    if (s.outer != null) addClothing(s.outer!, OutfitPartSlot.upperOuter);
    if (s.shell != null) addClothing(s.shell!, OutfitPartSlot.upperShell);
    if (s.bottom != null) addClothing(s.bottom!, OutfitPartSlot.lowerOuter);
    if (s.bottomInner != null) {
      addClothing(s.bottomInner!, OutfitPartSlot.lowerInner);
    }
    for (final a in s.accessories) {
      addClothing(a, OutfitPartSlot.accessory, accessory: true);
    }
    for (final a in s.optionalAccessories) {
      addClothing(a, OutfitPartSlot.accessory, accessory: true, optional: true);
    }
    final shoe = rec.shoes.shoe;
    if (shoe != null) {
      parts.add(outfitPartFromShoe(shoe));
    }
    final weatherNow = rec.weatherNow;

    return OutfitView(
      parts: parts,
      fitLabel: fitLabel.isEmpty ? rec.fitLabel : fitLabel,
      zoneLine: s.zones == null ? null : outfitZoneLine(s.zones!),
      windScale: rec.digest.windScale,
      precipProb: rec.digest.precipProb,
      hasWeather: true,
      isPe: s.isPe,
      peVenue: s.peVenue?.name,
      feels: rec.digest.commuteFeels,
      showFeels: rec.digest.swing >= 2,
      morningFeels: rec.digest.morningFeels,
      middayFeels: rec.digest.middayFeels,
      eveningFeels: rec.digest.eveningFeels,
      timeline: [
        for (final p in rec.timeline)
          OutfitTimelineView(
            label: p.label,
            garments: p.garmentNames,
            action: p.action,
          ),
      ],
      warnings: rec.warnings,
      gaps: rec.gaps,
      isManual: isManual,
      manualHint: manualHint,
      rNeed: s.rNeed,
      rWear: s.rWear,
      score: s.score,
      weatherLabel: weatherNow?.phenomenon,
      currentTempC: weatherNow?.tempC,
      currentFeelsC: weatherNow?.feelsC,
    );
  }

  Map<String, dynamic> toJson() => {
    'version': 1,
    'parts': [for (final p in parts) p.toJson()],
    'fitLabel': fitLabel,
    if (zoneLine != null) 'zoneLine': zoneLine,
    'windScale': windScale,
    'precipProb': precipProb,
    'hasWeather': hasWeather,
    'isPe': isPe,
    if (peVenue != null) 'peVenue': peVenue,
    'feels': feels,
    'showFeels': showFeels,
    if (morningFeels != null) 'morningFeels': morningFeels,
    if (middayFeels != null) 'middayFeels': middayFeels,
    if (eveningFeels != null) 'eveningFeels': eveningFeels,
    'timeline': [for (final t in timeline) t.toJson()],
    'warnings': warnings,
    'gaps': gaps,
    'isManual': isManual,
    if (manualHint != null) 'manualHint': manualHint,
    if (rNeed != null) 'rNeed': rNeed,
    if (rWear != null) 'rWear': rWear,
    if (score != null) 'score': score,
    if (weatherLabel != null) 'weatherLabel': weatherLabel,
    if (currentTempC != null) 'currentTempC': currentTempC,
    if (currentFeelsC != null) 'currentFeelsC': currentFeelsC,
  };

  /// 宽松解析：缺字段降级为空/默认值，不抛异常；整体损坏由调用方吞掉。
  static OutfitView fromJson(Map<String, dynamic> json) {
    double? d(Object? v) => v is num ? v.toDouble() : null;
    int i(Object? v, [int fallback = 0]) => v is num ? v.toInt() : fallback;
    final rawParts = json['parts'];
    final parts = <OutfitPartView>[];
    if (rawParts is List) {
      for (final raw in rawParts) {
        if (raw is Map) {
          parts.add(OutfitPartView.fromJson(Map<String, dynamic>.from(raw)));
        }
      }
    }
    final rawTimeline = json['timeline'];
    final timeline = <OutfitTimelineView>[];
    if (rawTimeline is List) {
      for (final raw in rawTimeline) {
        if (raw is Map) {
          timeline.add(
            OutfitTimelineView.fromJson(Map<String, dynamic>.from(raw)),
          );
        }
      }
    }
    List<String> strings(Object? raw) =>
        raw is List ? raw.whereType<String>().toList() : const [];
    return OutfitView(
      parts: parts,
      fitLabel: json['fitLabel'] as String? ?? '',
      zoneLine: json['zoneLine'] as String?,
      windScale: i(json['windScale']),
      precipProb: d(json['precipProb']) ?? 0,
      hasWeather: json['hasWeather'] as bool? ?? true,
      isPe: json['isPe'] as bool? ?? false,
      peVenue: json['peVenue'] as String?,
      feels: d(json['feels']) ?? 0,
      showFeels: json['showFeels'] as bool? ?? false,
      morningFeels: d(json['morningFeels']),
      middayFeels: d(json['middayFeels']),
      eveningFeels: d(json['eveningFeels']),
      timeline: timeline,
      warnings: strings(json['warnings']),
      gaps: strings(json['gaps']),
      isManual: json['isManual'] as bool? ?? false,
      manualHint: json['manualHint'] as String?,
      rNeed: d(json['rNeed']),
      rWear: d(json['rWear']),
      score: d(json['score']),
      weatherLabel: json['weatherLabel'] as String?,
      currentTempC: d(json['currentTempC']),
      currentFeelsC: d(json['currentFeelsC']),
    );
  }
}

/// 手动替换的候选：选中的部件 + 要替换掉的目标件 id。
class OutfitCandidate {
  const OutfitCandidate({required this.part, required this.targetPartId});

  final OutfitPartView part;
  final String targetPartId;
}

OutfitPartView outfitPartFromClothing(
  ClothingItem item,
  OutfitPartSlot slot, {
  bool optional = false,
  bool accessory = false,
}) {
  final category = accessory
      ? normalizedAccessoryCategory(item.id, item.category)
      : item.category;
  return OutfitPartView(
    id: item.id,
    name: item.name,
    slot: accessory
        ? (isHeadAccessory(id: item.id, category: category)
              ? OutfitPartSlot.head
              : OutfitPartSlot.accessory)
        : slot,
    category: category,
    color: item.color,
    warmth: item.warmth,
    rValue: _rOf(item),
    sleeve: item.sleeve.name,
    isOptional: optional,
  );
}

OutfitPartView outfitPartFromShoe(ShoeItem shoe) => OutfitPartView(
  id: shoe.id,
  name: shoe.name,
  slot: OutfitPartSlot.shoe,
  category: shoe.category.name,
  warmth: shoe.warmth,
  rValue: null,
  sleeve: 'none',
);

double _rOf(ClothingItem item) =>
    item.rOverride ?? 0.06 + 0.033 * (item.warmth - 1);

/// 分部位供需行（与卡片原有格式逐字一致）。
String outfitZoneLine(ZoneReport z) {
  String one(BodyZone zone) {
    final f = z.byZone(zone);
    if (f == null) return '';
    return '${f.kindLabel} ${f.actual.toStringAsFixed(2)}/${f.needLo.toStringAsFixed(2)}';
  }

  return [
    BodyZone.torso,
    BodyZone.arms,
    BodyZone.legs,
  ].map(one).where((s) => s.isNotEmpty).join(' · ');
}

/// 手动方案的校验键：与算法推荐一样，衣物 id + 体感半度。
String outfitViewVoteKey(OutfitView view) {
  final ids = view.parts.map((p) => p.id).toList()..sort();
  final half = (view.feels * 2).round();
  return '${ids.join('+')}@$half';
}
