import 'dart:math' as math;
import '../../../app/icons/unipage_icons.dart';

import 'package:material_ui/material_ui.dart';

import '../../../app/design_tokens.dart';
import '../../../domain/outfit_candidates.dart';
import '../../../domain/outfit_view.dart';
import '../../../domain/fitting.dart';

/// 人体模型上的一件衣物 / 配件画成什么样式。
///
/// 样式由「槽位 + 品类 + 名称 + 袖长」共同决定：同一分类共用一套简笔轮廓，
/// 颜色则优先取衣柜里记的 [OutfitPartView.color]。公开成纯函数便于单测。
enum MannequinStyle {
  shortSleeve,
  longSleeve,
  hoodie,
  coat,
  puffer,
  shell,
  shorts,
  pants,
  skirt,
  dress,
  hat,
  scarf,
  gloves,
  sleevelet,
  sunglasses,
  shoe,
  other,
}

/// 模型画布的逻辑尺寸；窄于它时整体等比缩小，不会溢出。
const double kMannequinWidth = 200;
const double kMannequinHeight = 260;

// ───────────────────────────── 样式判定 ─────────────────────────────

String _norm(String value) => value.trim().toLowerCase();

const List<String> _hoodieHints = ['hoodie', 'sweatshirt', '卫衣', '连帽'];
const List<String> _pufferHints = [
  'puffer',
  'down jacket',
  'down',
  'insulation',
  '羽绒',
  '棉服',
  '棉衣',
  '棉袄',
  '鸭绒',
  '鹅绒',
];
const List<String> _shellHints = [
  'shell',
  'windbreaker',
  '冲锋衣',
  '风衣',
  '防风衣',
  '雨衣',
  '硬壳',
];
const List<String> _shortSleeveHints = ['短袖', 't恤', 'tee', 'tank', '背心', '短t'];
const List<String> _shortsHints = ['shorts', '短裤', '热裤'];
const List<String> _skirtHints = ['skirt', '裙'];
const List<String> _dressHints = ['dress', '连衣裙', '旗袍', 'qipao', '连体衣'];
const List<String> _hatHints = ['hat', 'cap', 'beanie', '帽'];
const List<String> _sunglassesHints = [
  'sunglasses',
  'glasses',
  '墨镜',
  '太阳镜',
  '蛤蟆镜',
];
const List<String> _scarfHints = ['scarf', '围巾', '围脖', '脖套'];
const List<String> _glovesHints = ['gloves', 'glove', '手套'];
const List<String> _sleeveletHints = [
  'sleevelet',
  'arm sleeve',
  '袖套',
  '冰袖',
  '防晒袖',
];

/// 按部件信息推断简笔样式。
///
/// 优先看槽位（决定它穿在哪一层），再用品类 / 名称细分；兼容旧数据里
/// 所有外套都记成 `coat` 的情况（例如「厚羽绒服」按名称识别为羽绒）。
MannequinStyle mannequinStyleOf(OutfitPartView part) {
  final cat = _norm(part.category);
  final name = _norm(part.name);
  final text = '$cat $name';
  final sleeve = _norm(part.sleeve ?? '');
  bool hit(List<String> hints) => hints.any(text.contains);

  // 鞋：具体鞋型（运动 / 靴 / 凉鞋…）在绘制时按 category 区分。
  if (part.slot == OutfitPartSlot.shoe) return MannequinStyle.shoe;

  // 头饰 / 配件：帽、墨镜、围巾、手套、袖套。
  if (part.slot == OutfitPartSlot.head ||
      part.slot == OutfitPartSlot.accessory) {
    if (hit(_sleeveletHints)) return MannequinStyle.sleevelet;
    if (hit(_glovesHints)) return MannequinStyle.gloves;
    if (hit(_scarfHints)) return MannequinStyle.scarf;
    if (hit(_sunglassesHints)) return MannequinStyle.sunglasses;
    if (hit(_hatHints)) return MannequinStyle.hat;
    return part.slot == OutfitPartSlot.head
        ? MannequinStyle.hat
        : MannequinStyle.other;
  }

  // 连体衣：不论挂在哪个槽位，都画成一整件连衣裙。
  if (hit(_dressHints)) return MannequinStyle.dress;

  if (part.slot == OutfitPartSlot.lowerOuter ||
      part.slot == OutfitPartSlot.lowerInner) {
    if (hit(_shortsHints)) return MannequinStyle.shorts;
    if (hit(_skirtHints)) return MannequinStyle.skirt;
    return MannequinStyle.pants;
  }

  if (part.slot == OutfitPartSlot.upperOuter ||
      part.slot == OutfitPartSlot.upperShell) {
    if (hit(_pufferHints)) return MannequinStyle.puffer;
    // 外壳槽位本身就是冲锋衣（体育课洋葱式穿法）。
    if (part.slot == OutfitPartSlot.upperShell) return MannequinStyle.shell;
    if (hit(_shellHints)) return MannequinStyle.shell;
    if (hit(_hoodieHints)) return MannequinStyle.hoodie;
    return MannequinStyle.coat;
  }

  if (part.slot == OutfitPartSlot.upperMid) {
    return hit(_hoodieHints)
        ? MannequinStyle.hoodie
        : MannequinStyle.longSleeve;
  }

  if (part.slot == OutfitPartSlot.upperInner) {
    if (hit(_hoodieHints)) return MannequinStyle.hoodie;
    // 袖长字段是表单里最可靠的信息；没有时才用名称兜底。
    if (sleeve == 'short' || sleeve == 'none') {
      return MannequinStyle.shortSleeve;
    }
    if (sleeve == 'long') return MannequinStyle.longSleeve;
    if (hit(_shortSleeveHints)) return MannequinStyle.shortSleeve;
    return MannequinStyle.longSleeve;
  }

  // 兜底：未知槽位按名称猜。
  if (hit(_pufferHints)) return MannequinStyle.puffer;
  if (hit(_shellHints)) return MannequinStyle.shell;
  if (hit(_hoodieHints)) return MannequinStyle.hoodie;
  if (hit(_shortsHints)) return MannequinStyle.shorts;
  if (hit(_skirtHints)) return MannequinStyle.skirt;
  if (hit(_shortSleeveHints)) return MannequinStyle.shortSleeve;
  return MannequinStyle.other;
}

// ───────────────────────────── 颜色解析 ─────────────────────────────

/// 常见中英文色名。主色名用 Material 标准色，其余取自然的中性色。
const Map<String, Color> _namedColors = <String, Color>{
  // 中文
  '黑': Color(0xFF000000),
  '黑色': Color(0xFF000000),
  '纯黑': Color(0xFF000000),
  '白': Color(0xFFFFFFFF),
  '白色': Color(0xFFFFFFFF),
  '纯白': Color(0xFFFFFFFF),
  '灰': Color(0xFF9E9E9E),
  '灰色': Color(0xFF9E9E9E),
  '浅灰': Color(0xFFBDBDBD),
  '深灰': Color(0xFF616161),
  '红': Color(0xFFF44336),
  '红色': Color(0xFFF44336),
  '大红': Color(0xFFE53935),
  '深红': Color(0xFFB71C1C),
  '蓝': Color(0xFF2196F3),
  '蓝色': Color(0xFF2196F3),
  '深蓝': Color(0xFF1565C0),
  '浅蓝': Color(0xFF90CAF9),
  '天蓝': Color(0xFF4FC3F7),
  '绿': Color(0xFF4CAF50),
  '绿色': Color(0xFF4CAF50),
  '深绿': Color(0xFF2E7D32),
  '墨绿': Color(0xFF2E7D32),
  '军绿': Color(0xFF556B2F),
  '黄': Color(0xFFFFEB3B),
  '黄色': Color(0xFFFFEB3B),
  '棕': Color(0xFF795548),
  '棕色': Color(0xFF795548),
  '咖啡': Color(0xFF6D4C41),
  '咖啡色': Color(0xFF6D4C41),
  '卡其': Color(0xFFC3B091),
  '卡其色': Color(0xFFC3B091),
  '粉': Color(0xFFE91E63),
  '粉色': Color(0xFFE91E63),
  '粉红': Color(0xFFE91E63),
  '紫': Color(0xFF9C27B0),
  '紫色': Color(0xFF9C27B0),
  '橙': Color(0xFFFF9800),
  '橙色': Color(0xFFFF9800),
  '橘': Color(0xFFFF9800),
  '橘色': Color(0xFFFF9800),
  '米': Color(0xFFF5F0DC),
  '米色': Color(0xFFF5F0DC),
  '米白': Color(0xFFFAF6E8),
  '米白色': Color(0xFFFAF6E8),
  '奶白': Color(0xFFFFF8E1),
  '藏青': Color(0xFF1B2A4A),
  '藏青色': Color(0xFF1B2A4A),
  '藏蓝': Color(0xFF1B2A4A),
  '牛仔': Color(0xFF3B5B8C),
  '牛仔蓝': Color(0xFF3B5B8C),
  '牛仔色': Color(0xFF3B5B8C),
  '驼': Color(0xFFC19A6B),
  '驼色': Color(0xFFC19A6B),
  '酒红': Color(0xFF7B1E2B),
  '酒红色': Color(0xFF7B1E2B),
  '青': Color(0xFF009688),
  '青色': Color(0xFF009688),
  '银': Color(0xFFB0BEC5),
  '银色': Color(0xFFB0BEC5),
  '金': Color(0xFFFFC107),
  '金色': Color(0xFFFFC107),
  '灰蓝': Color(0xFF607D8B),
  '蓝灰': Color(0xFF607D8B),
  '玫红': Color(0xFFD81B60),
  '玫红色': Color(0xFFD81B60),
  '杏': Color(0xFFF2D3B3),
  '杏色': Color(0xFFF2D3B3),
  '肤色': Color(0xFFF1C27D),
  // 英文
  'black': Color(0xFF000000),
  'white': Color(0xFFFFFFFF),
  'grey': Color(0xFF9E9E9E),
  'gray': Color(0xFF9E9E9E),
  'red': Color(0xFFF44336),
  'blue': Color(0xFF2196F3),
  'green': Color(0xFF4CAF50),
  'yellow': Color(0xFFFFEB3B),
  'brown': Color(0xFF795548),
  'khaki': Color(0xFFC3B091),
  'pink': Color(0xFFE91E63),
  'purple': Color(0xFF9C27B0),
  'orange': Color(0xFFFF9800),
  'beige': Color(0xFFF5F0DC),
  'cream': Color(0xFFF5F0DC),
  'navy': Color(0xFF1B2A4A),
  'denim': Color(0xFF3B5B8C),
  'camel': Color(0xFFC19A6B),
  'wine': Color(0xFF7B1E2B),
  'burgundy': Color(0xFF7B1E2B),
  'maroon': Color(0xFF7B1E2B),
  'teal': Color(0xFF009688),
  'cyan': Color(0xFF009688),
  'silver': Color(0xFFB0BEC5),
  'gold': Color(0xFFFFC107),
  'olive': Color(0xFF556B2F),
  'charcoal': Color(0xFF37474F),
  'ivory': Color(0xFFFFF8E1),
  'coffee': Color(0xFF6D4C41),
};

/// 长词优先，保证「藏青」不被「青」、「酒红」不被「红」、「牛仔蓝」不被「蓝」抢走。
final List<MapEntry<String, Color>> _colorStems = _namedColors.entries.toList()
  ..sort((a, b) => b.key.length.compareTo(a.key.length));

final RegExp _hexDigits = RegExp(r'^[0-9a-fA-F]+$');

Color? _parseHexColor(String raw) {
  final hasHash = raw.startsWith('#');
  final body = hasHash ? raw.substring(1) : raw;
  if (body.isEmpty || !_hexDigits.hasMatch(body)) return null;
  if (body.length == 6) {
    return Color(0xFF000000 | int.parse(body, radix: 16));
  }
  // 8 位按 Flutter 的 #AARRGGBB 解释。
  if (body.length == 8) return Color(int.parse(body, radix: 16));
  if (hasHash && body.length == 3) {
    final r = body[0];
    final g = body[1];
    final b = body[2];
    return Color(int.parse('FF$r$r$g$g$b$b', radix: 16));
  }
  return null;
}

Color? _parseColorText(String? raw) {
  if (raw == null) return null;
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  final lower = trimmed.toLowerCase();
  final hex = _parseHexColor(trimmed);
  if (hex != null) return hex;
  final exact = _namedColors[lower];
  if (exact != null) return exact;
  for (final entry in _colorStems) {
    if (lower.contains(entry.key)) return entry.value;
  }
  return null;
}

Color _defaultColorFor(OutfitPartView part, MannequinStyle style) {
  // 鞋按鞋型给默认色，这样同一双鞋在模型上稳定可辨。
  if (style == MannequinStyle.shoe) {
    return switch (_norm(part.category)) {
      'sneaker' => const Color(0xFFECEFF1),
      'running' => const Color(0xFF1E88E5),
      'basketball' => const Color(0xFFE65100),
      'canvas' => const Color(0xFF5C6BC0),
      'leather' => const Color(0xFF5D4037),
      'boot' => const Color(0xFF4E342E),
      'rainboot' => const Color(0xFFFBC02D),
      'sandal' => const Color(0xFF8D6E63),
      'slipper' => const Color(0xFF78909C),
      _ => const Color(0xFF546E7A),
    };
  }
  return switch (style) {
    MannequinStyle.shortSleeve => const Color(0xFF7FB3D5),
    MannequinStyle.longSleeve => const Color(0xFF5B8DB8),
    MannequinStyle.hoodie => const Color(0xFF8E7CC3),
    MannequinStyle.coat => const Color(0xFFB08968),
    MannequinStyle.puffer => const Color(0xFF3F5F8A),
    MannequinStyle.shell => const Color(0xFFE07A5F),
    MannequinStyle.shorts => const Color(0xFF6FA8DC),
    MannequinStyle.pants => const Color(0xFF3B5B8C),
    MannequinStyle.skirt => const Color(0xFFD98BA6),
    MannequinStyle.dress => const Color(0xFF9B6BB5),
    MannequinStyle.hat => const Color(0xFFC0392B),
    MannequinStyle.scarf => const Color(0xFFD35400),
    MannequinStyle.gloves => const Color(0xFF8B5E3C),
    MannequinStyle.sleevelet => const Color(0xFFBFC9D9),
    MannequinStyle.sunglasses => const Color(0xFF263238),
    MannequinStyle.shoe => const Color(0xFF455A64),
    MannequinStyle.other => const Color(0xFF90A4AE),
  };
}

/// 模型上这件衣物实际使用的颜色：优先解析衣柜里记的颜色，否则按品类兜底。
///
/// 支持 `#RRGGBB`（也兼容 `#RGB` / `#AARRGGBB` 和不带 `#` 的 6 位写法）以及
/// 常见中英文色名（黑/白/灰/红/蓝/绿/黄/棕/卡其/粉/紫/橙/米/藏青/牛仔/驼/酒红等）。
Color mannequinColorOf(OutfitPartView part) {
  final parsed = _parseColorText(part.color);
  if (parsed != null) return parsed;
  return _defaultColorFor(part, mannequinStyleOf(part));
}

// ───────────────────────────── 部件热区 ─────────────────────────────

/// 每个部件一个不和别的部件重叠的命中区：既给长按，也给拖入备选。
///
/// 重叠的衣物（内层 / 中层 / 外层 / 外壳）不能共用躯干中心，所以按「领口 →
/// 胸口 → 腰腹 → 下摆」分层布置；配饰按帽 / 眼镜 / 围巾 / 手 / 前臂 / 挂件
/// 各自占一块。同类部件撞车时退到四周的备用热区。
const List<Rect> _fallbackZoneRects = <Rect>[
  Rect.fromLTWH(4, 4, 28, 18),
  Rect.fromLTWH(168, 4, 28, 18),
  Rect.fromLTWH(4, 36, 28, 18),
  Rect.fromLTWH(168, 36, 28, 18),
  Rect.fromLTWH(4, 70, 24, 24),
  Rect.fromLTWH(172, 70, 24, 24),
  Rect.fromLTWH(4, 100, 24, 28),
  Rect.fromLTWH(172, 100, 24, 28),
  Rect.fromLTWH(4, 136, 28, 20),
  Rect.fromLTWH(168, 136, 28, 20),
  Rect.fromLTWH(4, 168, 24, 24),
  Rect.fromLTWH(172, 168, 24, 24),
  Rect.fromLTWH(4, 198, 24, 20),
  Rect.fromLTWH(172, 198, 24, 20),
  Rect.fromLTWH(4, 240, 24, 16),
  Rect.fromLTWH(172, 240, 24, 16),
];

const List<String> _fallbackZoneIds = <String>[
  'fbLeftTop',
  'fbRightTop',
  'fbLeftMidTop',
  'fbRightMidTop',
  'fbLeftUpper',
  'fbRightUpper',
  'fbLeftMid',
  'fbRightMid',
  'fbLeftLower',
  'fbRightLower',
  'fbLeftLow',
  'fbRightLow',
  'fbLeftAnkle',
  'fbRightAnkle',
  'fbLeftBottom',
  'fbRightBottom',
];

Rect _zoneRect(String zone) {
  switch (zone) {
    case 'hat':
      return const Rect.fromLTWH(78, 8, 44, 24);
    case 'sunglasses':
      return const Rect.fromLTWH(78, 34, 44, 16);
    case 'scarf':
      return const Rect.fromLTWH(76, 54, 48, 12);
    case 'inner':
      return const Rect.fromLTWH(84, 68, 32, 16);
    case 'mid':
      return const Rect.fromLTWH(76, 86, 48, 16);
    case 'outer':
      return const Rect.fromLTWH(72, 104, 56, 22);
    case 'shell':
      return const Rect.fromLTWH(72, 128, 56, 18);
    case 'lowerOuter':
      return const Rect.fromLTWH(80, 156, 40, 28);
    case 'lowerInner':
      return const Rect.fromLTWH(84, 198, 32, 14);
    case 'shoe':
      return const Rect.fromLTWH(72, 218, 56, 22);
    case 'gloves':
      return const Rect.fromLTWH(128, 136, 24, 22);
    case 'sleevelet':
      return const Rect.fromLTWH(48, 104, 22, 30);
    case 'accOther':
      return const Rect.fromLTWH(130, 104, 22, 24);
    default:
      final index = _fallbackZoneIds.indexOf(zone);
      return _fallbackZoneRects[index < 0 ? 0 : index];
  }
}

String _zoneIdFor(OutfitPartView part, MannequinStyle style) {
  switch (part.slot) {
    case OutfitPartSlot.head:
      return switch (style) {
        MannequinStyle.sunglasses => 'sunglasses',
        MannequinStyle.scarf => 'scarf',
        MannequinStyle.gloves => 'gloves',
        MannequinStyle.sleevelet => 'sleevelet',
        _ => 'hat',
      };
    case OutfitPartSlot.accessory:
      return switch (style) {
        MannequinStyle.hat => 'hat',
        MannequinStyle.sunglasses => 'sunglasses',
        MannequinStyle.scarf => 'scarf',
        MannequinStyle.gloves => 'gloves',
        MannequinStyle.sleevelet => 'sleevelet',
        _ => 'accOther',
      };
    case OutfitPartSlot.upperInner:
      return 'inner';
    case OutfitPartSlot.upperMid:
      return 'mid';
    case OutfitPartSlot.upperOuter:
      return 'outer';
    case OutfitPartSlot.upperShell:
      return 'shell';
    case OutfitPartSlot.lowerOuter:
      return 'lowerOuter';
    case OutfitPartSlot.lowerInner:
      return 'lowerInner';
    case OutfitPartSlot.shoe:
      return 'shoe';
  }
}

class _PartHit {
  const _PartHit({
    required this.part,
    required this.style,
    required this.color,
    required this.zone,
    required this.rect,
  });

  final OutfitPartView part;
  final MannequinStyle style;
  final Color color;
  final String zone;
  final Rect rect;
}

List<_PartHit> _layoutHits(List<OutfitPartView> parts) {
  final used = <String>{};
  final result = <_PartHit>[];
  for (final part in parts) {
    final style = mannequinStyleOf(part);
    var zone = _zoneIdFor(part, style);
    if (used.contains(zone)) {
      zone = _fallbackZoneIds.firstWhere(
        (z) => !used.contains(z),
        orElse: () => zone,
      );
    }
    used.add(zone);
    result.add(
      _PartHit(
        part: part,
        style: style,
        color: mannequinColorOf(part),
        zone: zone,
        rect: _zoneRect(zone),
      ),
    );
  }
  return result;
}

// ───────────────────────────── 徽标布局 ─────────────────────────────

bool _badgeOnLeft(String zone, Rect rect) {
  switch (zone) {
    case 'hat':
    case 'scarf':
    case 'sleevelet':
    case 'lowerOuter':
      return true;
    case 'sunglasses':
    case 'inner':
    case 'mid':
    case 'outer':
    case 'shell':
    case 'gloves':
    case 'accOther':
    case 'lowerInner':
    case 'shoe':
      return false;
    default:
      return rect.center.dx < kMannequinWidth / 2;
  }
}

double _badgeHeight(String text) {
  var width = 0.0;
  for (final rune in text.runes) {
    width += rune <= 0x7F ? 5.0 : 9.2;
  }
  final lines = math.max(1, (width / 64.0).ceil());
  return lines * 11.0 + 6.0;
}

// ───────────────────────────── 组件 ─────────────────────────────

/// 今日穿搭的「人体模型」：不依赖照片，按衣物分类画简笔示意。
///
/// - 只负责展示、长按回调与接收备选拖拽；替换逻辑 / 备选面板由外层负责。
/// - 画布固定 200×260，居中并在窄容器里等比缩小，不溢出。
/// - 每件衣物都有独立的命中区（`mannequin-part-*` / `mannequin-target-*`），
///   所以叠穿时内层到外壳都能分别长按、分别接收备选。
class OutfitMannequin extends StatelessWidget {
  const OutfitMannequin({
    super.key,
    required this.view,
    this.badgeFor,
    this.onPartLongPress,
    this.onCandidateAccepted,
    this.highlightPartId,
    this.locked = false,
  });

  final OutfitView view;

  /// 同一徽标数据源：按部件 id 返回「待洗」/「晾晒中（剩 N 天）」等；null 不显示。
  final String? Function(String partId)? badgeFor;

  /// 长按模型上的某件时回调；锁定时仍回调，由外层给中文提示。
  final ValueChanged<OutfitPartView>? onPartLongPress;

  /// 把备选拖到可接收部位松手时回调（松手在别处不触发）。
  ///
  /// 非上身只认同一件；上身允许拖到同层任一部位，此时 [target] 是落点部件，
  /// 真正要替换的是 `candidate.targetPartId`（候选所属槽位）。
  final void Function(OutfitPartView target, OutfitCandidate candidate)?
  onCandidateAccepted;

  /// 当前备选面板对应的目标件 id：高亮该部件。
  final String? highlightPartId;

  final bool locked;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sem = AppSemanticColors.of(context);
    final painter = _MannequinPainter(scheme);
    final hits = _layoutHits(view.parts);

    // 按穿着顺序分层：下身内层 → 下装 → 鞋 → 连衣裙 → 上身内层 → 中层 →
    // 外层 → 外壳 → 头饰 → 其它配件。这样内层领口、中层胸口、外层前片、
    // 外壳与配饰能同时露出来。
    final lowerInner = <Widget>[];
    final lowerOuter = <Widget>[];
    final shoes = <Widget>[];
    final dresses = <Widget>[];
    final inner = <Widget>[];
    final mid = <Widget>[];
    final outer = <Widget>[];
    final shell = <Widget>[];
    final headAcc = <Widget>[];
    final otherAcc = <Widget>[];

    List<Widget> phaseOf(_PartHit hit) {
      if (hit.style == MannequinStyle.shoe) return shoes;
      if (hit.style == MannequinStyle.dress) return dresses;
      return switch (hit.part.slot) {
        OutfitPartSlot.lowerInner => lowerInner,
        OutfitPartSlot.lowerOuter => lowerOuter,
        OutfitPartSlot.upperInner => inner,
        OutfitPartSlot.upperMid => mid,
        OutfitPartSlot.upperOuter => outer,
        OutfitPartSlot.upperShell => shell,
        OutfitPartSlot.head => headAcc,
        OutfitPartSlot.accessory => otherAcc,
        OutfitPartSlot.shoe => shoes,
      };
    }

    for (final hit in hits) {
      phaseOf(hit).addAll(painter.garment(hit));
    }

    // 占位：空衣柜 / 缺某类时也保留人形并说明缺什么。
    final hasUpper = view.parts.any(
      (p) =>
          p.slot == OutfitPartSlot.upperInner ||
          p.slot == OutfitPartSlot.upperOuter ||
          p.slot == OutfitPartSlot.upperShell,
    );
    final hasDress = hits.any((h) => h.style == MannequinStyle.dress);
    final showUpperPlaceholder = !hasUpper;
    final showLowerPlaceholder = !view.hasLower && !hasDress;
    final showShoePlaceholder = view.shoe == null;

    final placeholderWidgets = <Widget>[];
    if (showUpperPlaceholder) {
      placeholderWidgets.add(
        Positioned(
          left: 66,
          top: 94,
          width: 68,
          child: IgnorePointer(
            child: Text(
              '未选上身',
              key: const Key('mannequin-placeholder-upperInner'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                height: 1.2,
                fontWeight: FontWeight.w500,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      );
    }
    if (showLowerPlaceholder) {
      placeholderWidgets.add(
        Positioned(
          left: 66,
          top: 164,
          width: 68,
          child: IgnorePointer(
            child: Text(
              '未选下装',
              key: const Key('mannequin-placeholder-lower'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                height: 1.2,
                fontWeight: FontWeight.w500,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      );
    }
    if (showShoePlaceholder) {
      placeholderWidgets.add(
        Positioned(
          left: 56,
          top: 242,
          width: 88,
          child: IgnorePointer(
            child: Text(
              '未选鞋',
              key: const Key('mannequin-placeholder-shoe'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 9.5,
                height: 1.2,
                fontWeight: FontWeight.w500,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      );
    }

    // 高亮当前备选面板对应的目标件。
    final highlightWidgets = <Widget>[];
    if (highlightPartId != null) {
      for (final hit in hits) {
        if (hit.part.id != highlightPartId) continue;
        final left = math.max(0.0, hit.rect.left - 2);
        final top = math.max(0.0, hit.rect.top - 2);
        final right = math.min(kMannequinWidth, hit.rect.right + 2);
        final bottom = math.min(kMannequinHeight, hit.rect.bottom + 2);
        highlightWidgets.add(
          Positioned(
            left: left,
            top: top,
            width: right - left,
            height: bottom - top,
            child: IgnorePointer(
              child: Container(
                key: const Key('mannequin-drop-highlight'),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: scheme.primary, width: 2.5),
                ),
              ),
            ),
          ),
        );
        break;
      }
    }

    // 长按 / 拖入热区。
    final hitWidgets = <Widget>[];
    for (final hit in hits) {
      hitWidgets.add(
        Positioned(
          left: hit.rect.left,
          top: hit.rect.top,
          width: hit.rect.width,
          height: hit.rect.height,
          child: _PartHitTarget(
            part: hit.part,
            scheme: scheme,
            locked: locked,
            onPartLongPress: onPartLongPress,
            onCandidateAccepted: onCandidateAccepted,
          ),
        ),
      );
    }

    // 徽标：与卡片共用 badgeFor；放在对应部位两侧，互不重叠。
    final badgeWidgets = <Widget>[];
    final badgeEntries = <(int, _PartHit, String)>[];
    for (var i = 0; i < hits.length; i++) {
      final text = badgeFor?.call(hits[i].part.id);
      if (text == null || text.trim().isEmpty) continue;
      badgeEntries.add((i, hits[i], text));
    }
    badgeEntries.sort((a, b) => a.$2.rect.top.compareTo(b.$2.rect.top));
    var leftCursor = 4.0;
    var rightCursor = 24.0; // 右上角留给锁标
    for (final entry in badgeEntries) {
      final hit = entry.$2;
      final text = entry.$3;
      final onLeft = _badgeOnLeft(hit.zone, hit.rect);
      final height = _badgeHeight(text);
      var y = math.max(hit.rect.top - 6, onLeft ? leftCursor : rightCursor);
      final maxY = kMannequinHeight - height - 2;
      if (y > maxY) y = math.max(2.0, maxY);
      if (onLeft) {
        leftCursor = y + height + 2;
      } else {
        rightCursor = y + height + 2;
      }
      // 待洗 = danger 实心（与卡片明细/篮子角标同语义，一眼可见）；晾晒 = brand 柔和底。
      final cleaning = text.startsWith('待洗');
      final drying = text.startsWith('晾晒');
      final badgeBg = cleaning
          ? sem.danger
          : drying
          ? scheme.primaryContainer
          : scheme.tertiaryContainer;
      final badgeFg = cleaning
          ? scheme.onError
          : drying
          ? scheme.onPrimaryContainer
          : scheme.onTertiaryContainer;
      final badgeBorder = cleaning
          ? sem.danger
          : drying
          ? scheme.primary
          : scheme.tertiary;
      final badge = IgnorePointer(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 76),
          child: Container(
            key: Key('mannequin-badge-${hit.part.id}'),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: badgeBorder.withValues(alpha: cleaning ? 1 : 0.45),
                width: 0.8,
              ),
            ),
            child: Text(
              text,
              style: TextStyle(
                fontSize: 9,
                height: 1.15,
                fontWeight: FontWeight.w600,
                color: badgeFg,
              ),
            ),
          ),
        ),
      );
      badgeWidgets.add(
        onLeft
            ? Positioned(left: 4, top: y, child: badge)
            : Positioned(right: 4, top: y, child: badge),
      );
    }

    // 锁标：只提示已锁定；长按仍由外层给中文提示，拖拽在热区里被拒绝。
    final lockWidgets = <Widget>[];
    if (locked) {
      lockWidgets.add(
        Positioned(
          right: 6,
          top: 4,
          child: IgnorePointer(
            child: Container(
              key: const Key('mannequin-lock-chip'),
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                // B 暖签名：人形「已锁定」锁标用 secondary 容器（红笔/锁定语义）。
                color: scheme.secondaryContainer,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: scheme.secondary.withValues(alpha: 0.45),
                  width: 0.8,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    UnipageIcons.lock,
                    size: 10,
                    color: scheme.onSecondaryContainer,
                  ),
                  const SizedBox(width: 2),
                  Text(
                    '已锁定',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final children = <Widget>[
      ...painter.body(),
      ...lowerInner,
      ...lowerOuter,
      ...shoes,
      ...dresses,
      ...inner,
      ...mid,
      ...outer,
      ...shell,
      ...headAcc,
      ...otherAcc,
      ...placeholderWidgets,
      ...highlightWidgets,
      ...hitWidgets,
      ...badgeWidgets,
      ...lockWidgets,
    ];

    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: kMannequinWidth,
          height: kMannequinHeight,
          child: Stack(children: children),
        ),
      ),
    );
  }
}

/// 一个部件上的长按 / 拖入热区：透明（拖到上方时略微高亮），但完整可命中。
///
/// 接收规则：未锁定时，备选拖到「它要替换的那一件」上，或者上身同层的
/// 任一部位上（内层候选 → 内层区、外层候选 → 外层区）都算接收；松手后由
/// 外层按候选所属槽位替换（同层内落点可以不是候选原来指向的那一件）。
/// 非上身部位仍只认 `targetPartId == part.id`；锁定一律不接受。
class _PartHitTarget extends StatelessWidget {
  const _PartHitTarget({
    required this.part,
    required this.scheme,
    required this.locked,
    this.onPartLongPress,
    this.onCandidateAccepted,
  });

  final OutfitPartView part;
  final ColorScheme scheme;
  final bool locked;
  final ValueChanged<OutfitPartView>? onPartLongPress;
  final void Function(OutfitPartView target, OutfitCandidate candidate)?
  onCandidateAccepted;

  @override
  Widget build(BuildContext context) {
    final label = '${outfitPartSlotLabel(part.slot)}：${part.name}';
    bool accepts(OutfitCandidate candidate) =>
        !locked &&
        (candidate.targetPartId == part.id ||
            sameUpperLayer(candidate.part.slot, part.slot));
    return DragTarget<OutfitCandidate>(
      key: Key('mannequin-target-${part.id}'),
      onWillAcceptWithDetails: (details) => accepts(details.data),
      onAcceptWithDetails: (details) {
        if (!accepts(details.data)) return;
        onCandidateAccepted?.call(part, details.data);
      },
      builder: (context, candidateData, rejectedData) {
        final hovering = !locked && candidateData.isNotEmpty;
        return Semantics(
          label: label,
          button: true,
          child: Tooltip(
            message: label,
            triggerMode: TooltipTriggerMode.manual,
            excludeFromSemantics: true,
            child: GestureDetector(
              key: Key('mannequin-part-${part.id}'),
              behavior: HitTestBehavior.opaque,
              onLongPress: () => onPartLongPress?.call(part),
              // 拖拽悬停只过渡底色/描边（120ms），不改尺寸与命中几何。
              child: AnimatedContainer(
                duration: AppMotion.press,
                curve: AppMotion.easeOut,
                decoration: BoxDecoration(
                  color: hovering
                      ? scheme.primary.withValues(alpha: 0.16)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: hovering ? scheme.primary : Colors.transparent,
                    width: 1.5,
                  ),
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ───────────────────────────── 绘制 ─────────────────────────────

typedef _UpperGeom = ({
  double left,
  double right,
  double top,
  double bottom,
  double sleeveLeft,
  double sleeveWidth,
  double sleeveRight,
  double sleeveTop,
  double shortEnd,
  double longEnd,
});

class _MannequinPainter {
  _MannequinPainter(this.scheme);

  final ColorScheme scheme;

  Color get bodyFill => scheme.outlineVariant;
  Color get bodyLine => scheme.outline.withValues(alpha: 0.55);
  Color get garmentLine => scheme.outline.withValues(alpha: 0.38);

  Color _shade(Color base, double amount) =>
      Color.lerp(base, Colors.black, amount)!;
  Color _tint(Color base, double amount) =>
      Color.lerp(base, Colors.white, amount)!;
  Color _detailColor(Color base) =>
      ThemeData.estimateBrightnessForColor(base) == Brightness.dark
      ? Colors.white.withValues(alpha: 0.6)
      : Colors.black.withValues(alpha: 0.22);

  BorderRadius _r(double v) => BorderRadius.circular(v);
  BorderRadius _rTB(double top, double bottom) => BorderRadius.vertical(
    top: Radius.circular(top),
    bottom: Radius.circular(bottom),
  );

  /// 一个绝对定位的色块。带 [key] 的就是测试可读色的主色块。
  Widget piece({
    Key? key,
    required double left,
    required double top,
    required double width,
    required double height,
    required Color color,
    BorderRadius? radius,
    BoxShape shape = BoxShape.rectangle,
    double borderWidth = 1,
  }) {
    return Positioned(
      left: left,
      top: top,
      width: width,
      height: height,
      child: IgnorePointer(
        child: Container(
          key: key,
          decoration: BoxDecoration(
            color: color,
            shape: shape,
            borderRadius: shape == BoxShape.circle ? null : (radius ?? _r(6)),
            border: Border.all(color: garmentLine, width: borderWidth),
          ),
        ),
      ),
    );
  }

  /// 人形本体 + 柔和底板（颜色全部走 colorScheme，自动适配明暗主题）。
  List<Widget> body() {
    final fill = bodyFill;
    return <Widget>[
      Positioned.fill(
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.6),
                width: 1,
              ),
            ),
          ),
        ),
      ),
      // 头、颈、躯干
      piece(
        left: 83,
        top: 17,
        width: 34,
        height: 34,
        color: fill,
        shape: BoxShape.circle,
        borderWidth: 1.4,
      ),
      piece(
        left: 93,
        top: 49,
        width: 14,
        height: 14,
        color: fill,
        radius: _r(4),
        borderWidth: 1.2,
      ),
      piece(
        left: 73,
        top: 60,
        width: 54,
        height: 88,
        color: fill,
        radius: _rTB(14, 10),
        borderWidth: 1.2,
      ),
      // 双臂
      piece(
        left: 57,
        top: 66,
        width: 16,
        height: 74,
        color: fill,
        radius: _r(8),
        borderWidth: 1.2,
      ),
      piece(
        left: 127,
        top: 66,
        width: 16,
        height: 74,
        color: fill,
        radius: _r(8),
        borderWidth: 1.2,
      ),
      // 双手
      piece(
        left: 56,
        top: 137,
        width: 18,
        height: 17,
        color: fill,
        shape: BoxShape.circle,
        borderWidth: 1.2,
      ),
      piece(
        left: 126,
        top: 137,
        width: 18,
        height: 17,
        color: fill,
        shape: BoxShape.circle,
        borderWidth: 1.2,
      ),
      // 双腿
      piece(
        left: 82,
        top: 146,
        width: 17,
        height: 76,
        color: fill,
        radius: _rTB(6, 4),
        borderWidth: 1.2,
      ),
      piece(
        left: 101,
        top: 146,
        width: 17,
        height: 76,
        color: fill,
        radius: _rTB(6, 4),
        borderWidth: 1.2,
      ),
      // 脚（没选鞋时人形也完整；凉鞋 / 拖鞋会露出脚背）
      piece(
        left: 77,
        top: 219,
        width: 23,
        height: 16,
        color: fill,
        radius: _rTB(6, 8),
        borderWidth: 1.2,
      ),
      piece(
        left: 100,
        top: 219,
        width: 23,
        height: 16,
        color: fill,
        radius: _rTB(6, 8),
        borderWidth: 1.2,
      ),
    ];
  }

  /// 按样式分发到具体画法。
  List<Widget> garment(_PartHit hit) {
    final part = hit.part;
    final color = hit.color;
    switch (hit.style) {
      case MannequinStyle.shoe:
        return _shoes(part, color);
      case MannequinStyle.dress:
        return _dress(part, color);
      case MannequinStyle.shorts:
        return _shorts(part, color);
      case MannequinStyle.pants:
        return part.slot == OutfitPartSlot.lowerInner
            ? _leggings(part, color)
            : _pants(part, color);
      case MannequinStyle.skirt:
        return _skirt(part, color);
      case MannequinStyle.hat:
        return _hat(part, color);
      case MannequinStyle.sunglasses:
        return _sunglasses(part, color);
      case MannequinStyle.scarf:
        return _scarf(part, color);
      case MannequinStyle.gloves:
        return _gloves(part, color);
      case MannequinStyle.sleevelet:
        return _sleevelet(part, color);
      case MannequinStyle.other:
        return _otherAccessory(part, color);
      case MannequinStyle.shortSleeve:
      case MannequinStyle.longSleeve:
      case MannequinStyle.hoodie:
      case MannequinStyle.coat:
      case MannequinStyle.puffer:
      case MannequinStyle.shell:
        return _upper(part, hit.style, color);
    }
  }

  // ── 上身 ──────────────────────────────────────────────────────────

  _UpperGeom _upperGeom(OutfitPartSlot slot) {
    switch (slot) {
      case OutfitPartSlot.upperInner:
        return (
          left: 78.0,
          right: 122.0,
          top: 64.0,
          bottom: 146.0,
          sleeveLeft: 58.0,
          sleeveWidth: 22.0,
          sleeveRight: 120.0,
          sleeveTop: 68.0,
          shortEnd: 95.0,
          longEnd: 132.0,
        );
      case OutfitPartSlot.upperMid:
        return (
          left: 74.0,
          right: 126.0,
          top: 76.0,
          bottom: 152.0,
          sleeveLeft: 54.0,
          sleeveWidth: 24.0,
          sleeveRight: 122.0,
          sleeveTop: 70.0,
          shortEnd: 98.0,
          longEnd: 138.0,
        );
      case OutfitPartSlot.upperOuter:
        return (
          left: 70.0,
          right: 130.0,
          top: 72.0,
          bottom: 160.0,
          sleeveLeft: 50.0,
          sleeveWidth: 24.0,
          sleeveRight: 126.0,
          sleeveTop: 74.0,
          shortEnd: 100.0,
          longEnd: 142.0,
        );
      case OutfitPartSlot.upperShell:
        return (
          left: 68.0,
          right: 132.0,
          top: 68.0,
          bottom: 156.0,
          sleeveLeft: 48.0,
          sleeveWidth: 24.0,
          sleeveRight: 128.0,
          sleeveTop: 68.0,
          shortEnd: 98.0,
          longEnd: 138.0,
        );
      default:
        return (
          left: 74.0,
          right: 126.0,
          top: 66.0,
          bottom: 150.0,
          sleeveLeft: 54.0,
          sleeveWidth: 24.0,
          sleeveRight: 122.0,
          sleeveTop: 70.0,
          shortEnd: 96.0,
          longEnd: 136.0,
        );
    }
  }

  List<Widget> _upper(OutfitPartView part, MannequinStyle style, Color color) {
    switch (style) {
      case MannequinStyle.hoodie:
        return _hoodie(part, color);
      case MannequinStyle.coat:
        return _coat(part, color);
      case MannequinStyle.puffer:
        return _puffer(part, color);
      case MannequinStyle.shell:
        return _shell(part, color);
      default:
        return _top(part, color, short: style == MannequinStyle.shortSleeve);
    }
  }

  /// 短袖 / 长袖 T 恤与薄长袖。袖长与下摆会随槽位（内 / 中 / 外）变化。
  List<Widget> _top(OutfitPartView part, Color color, {required bool short}) {
    final slot = part.slot;
    final g = _upperGeom(slot);
    final key = Key('mannequin-shape-${part.id}');
    final shade = _shade(color, 0.18);
    final sleeveBottom = short ? g.shortEnd : g.longEnd;
    final sleeveHeight = sleeveBottom - g.sleeveTop;
    final cuffRadius = BorderRadius.vertical(bottom: Radius.circular(4));
    final leftSleeve = piece(
      left: g.sleeveLeft,
      top: g.sleeveTop,
      width: g.sleeveWidth,
      height: sleeveHeight,
      color: color,
      radius: _rTB(7, 4),
    );
    final rightSleeve = piece(
      left: g.sleeveRight,
      top: g.sleeveTop,
      width: g.sleeveWidth,
      height: sleeveHeight,
      color: color,
      radius: _rTB(7, 4),
    );
    final out = <Widget>[
      leftSleeve,
      rightSleeve,
      piece(
        key: key,
        left: g.left,
        top: g.top,
        width: g.right - g.left,
        height: g.bottom - g.top,
        color: color,
        radius: _rTB(12, 8),
      ),
      if (slot == OutfitPartSlot.upperInner)
        piece(
          left: 91,
          top: g.top,
          width: 18,
          height: 9,
          color: bodyFill,
          radius: _rTB(2, 9),
        ),
      // 袖口
      piece(
        left: g.sleeveLeft,
        top: sleeveBottom - 5,
        width: g.sleeveWidth,
        height: 5,
        color: shade,
        radius: cuffRadius,
      ),
      piece(
        left: g.sleeveRight,
        top: sleeveBottom - 5,
        width: g.sleeveWidth,
        height: 5,
        color: shade,
        radius: cuffRadius,
      ),
      // 下摆
      piece(
        left: g.left + 2,
        top: g.bottom - 6,
        width: g.right - g.left - 4,
        height: 4,
        color: _shade(color, 0.14),
        radius: _r(2),
      ),
    ];
    return out;
  }

  /// 卫衣：兜帽在颈后两侧、长袖、袋鼠兜和抽绳。内层领口留出来给内搭。
  List<Widget> _hoodie(OutfitPartView part, Color color) {
    final slot = part.slot;
    final g = _upperGeom(slot);
    final key = Key('mannequin-shape-${part.id}');
    final cx = (g.left + g.right) / 2;
    final shade = _shade(color, 0.18);
    final detail = _detailColor(color);
    final sleeveHeight = g.longEnd - g.sleeveTop;
    final out = <Widget>[
      // 兜帽（在躯干后，脖子两侧露出来）
      piece(
        left: cx - 22,
        top: g.top - 12,
        width: 16,
        height: 20,
        color: _shade(color, 0.08),
        radius: _rTB(10, 8),
      ),
      piece(
        left: cx + 6,
        top: g.top - 12,
        width: 16,
        height: 20,
        color: _shade(color, 0.08),
        radius: _rTB(10, 8),
      ),
      // 长袖
      piece(
        left: g.sleeveLeft,
        top: g.sleeveTop,
        width: g.sleeveWidth,
        height: sleeveHeight,
        color: color,
        radius: _rTB(8, 5),
      ),
      piece(
        left: g.sleeveRight,
        top: g.sleeveTop,
        width: g.sleeveWidth,
        height: sleeveHeight,
        color: color,
        radius: _rTB(8, 5),
      ),
      // 躯干（主色块）
      piece(
        key: key,
        left: g.left,
        top: g.top,
        width: g.right - g.left,
        height: g.bottom - g.top,
        color: color,
        radius: _rTB(14, 10),
      ),
      if (slot == OutfitPartSlot.upperInner)
        piece(
          left: cx - 9,
          top: g.top,
          width: 18,
          height: 9,
          color: bodyFill,
          radius: _rTB(2, 9),
        ),
      // 抽绳
      piece(
        left: cx - 6,
        top: g.top + 8,
        width: 2,
        height: 16,
        color: detail,
        radius: _r(1),
      ),
      piece(
        left: cx + 4,
        top: g.top + 8,
        width: 2,
        height: 16,
        color: detail,
        radius: _r(1),
      ),
      // 袋鼠兜
      piece(
        left: cx - 13,
        top: g.bottom - 27,
        width: 26,
        height: 16,
        color: _shade(color, 0.16),
        radius: _rTB(6, 8),
      ),
      // 袖口 / 下摆
      piece(
        left: g.sleeveLeft,
        top: g.longEnd - 5,
        width: g.sleeveWidth,
        height: 5,
        color: shade,
        radius: BorderRadius.vertical(bottom: Radius.circular(4)),
      ),
      piece(
        left: g.sleeveRight,
        top: g.longEnd - 5,
        width: g.sleeveWidth,
        height: 5,
        color: shade,
        radius: BorderRadius.vertical(bottom: Radius.circular(4)),
      ),
      piece(
        left: g.left + 2,
        top: g.bottom - 6,
        width: g.right - g.left - 4,
        height: 5,
        color: shade,
        radius: _r(2),
      ),
    ];
    return out;
  }

  /// 薄外套：前襟敞开（中间露出中层 / 内层），有翻领、扣子和袖口。
  List<Widget> _coat(OutfitPartView part, Color color) {
    final key = Key('mannequin-shape-${part.id}');
    final shade = _shade(color, 0.16);
    final detail = _detailColor(color);
    return <Widget>[
      piece(
        left: 50,
        top: 76,
        width: 24,
        height: 66,
        color: color,
        radius: _rTB(8, 5),
      ),
      piece(
        left: 126,
        top: 76,
        width: 24,
        height: 66,
        color: color,
        radius: _rTB(8, 5),
      ),
      piece(
        key: key,
        left: 68,
        top: 74,
        width: 24,
        height: 88,
        color: color,
        radius: _rTB(12, 8),
      ),
      piece(
        left: 108,
        top: 74,
        width: 24,
        height: 88,
        color: color,
        radius: _rTB(12, 8),
      ),
      // 翻领
      piece(
        left: 86,
        top: 70,
        width: 12,
        height: 12,
        color: shade,
        radius: _rTB(6, 3),
      ),
      piece(
        left: 102,
        top: 70,
        width: 12,
        height: 12,
        color: shade,
        radius: _rTB(6, 3),
      ),
      // 扣子
      for (final top in const [100.0, 114.0, 128.0])
        piece(
          left: 89,
          top: top,
          width: 4,
          height: 4,
          color: detail,
          shape: BoxShape.circle,
        ),
      // 袖口
      piece(
        left: 50,
        top: 137,
        width: 24,
        height: 5,
        color: shade,
        radius: BorderRadius.vertical(bottom: Radius.circular(4)),
      ),
      piece(
        left: 126,
        top: 137,
        width: 24,
        height: 5,
        color: shade,
        radius: BorderRadius.vertical(bottom: Radius.circular(4)),
      ),
    ];
  }

  /// 羽绒服：蓬松的宽前片、圆鼓鼓的袖子、绗缝线和领口绒边。
  List<Widget> _puffer(OutfitPartView part, Color color) {
    final key = Key('mannequin-shape-${part.id}');
    final shade = _shade(color, 0.16);
    final light = _tint(color, 0.35);
    final out = <Widget>[
      // 袖子
      piece(
        left: 44,
        top: 70,
        width: 26,
        height: 72,
        color: color,
        radius: _r(13),
      ),
      piece(
        left: 130,
        top: 70,
        width: 26,
        height: 72,
        color: color,
        radius: _r(13),
      ),
      // 领口绒边
      piece(
        left: 76,
        top: 56,
        width: 18,
        height: 16,
        color: light,
        radius: _r(9),
      ),
      piece(
        left: 106,
        top: 56,
        width: 18,
        height: 16,
        color: light,
        radius: _r(9),
      ),
      // 左右前片
      piece(
        key: key,
        left: 64,
        top: 68,
        width: 26,
        height: 94,
        color: color,
        radius: _rTB(14, 10),
      ),
      piece(
        left: 110,
        top: 68,
        width: 26,
        height: 94,
        color: color,
        radius: _rTB(14, 10),
      ),
      // 绗缝线
      for (final y in const [88.0, 106.0, 124.0, 142.0]) ...[
        piece(
          left: 67,
          top: y,
          width: 20,
          height: 2,
          color: shade,
          radius: _r(1),
        ),
        piece(
          left: 113,
          top: y,
          width: 20,
          height: 2,
          color: shade,
          radius: _r(1),
        ),
      ],
      for (final y in const [90.0, 112.0, 130.0]) ...[
        piece(
          left: 47,
          top: y,
          width: 20,
          height: 2,
          color: shade,
          radius: _r(1),
        ),
        piece(
          left: 133,
          top: y,
          width: 20,
          height: 2,
          color: shade,
          radius: _r(1),
        ),
      ],
      // 袖口
      piece(
        left: 45,
        top: 137,
        width: 24,
        height: 5,
        color: shade,
        radius: _r(2.5),
      ),
      piece(
        left: 131,
        top: 137,
        width: 24,
        height: 5,
        color: shade,
        radius: _r(2.5),
      ),
    ];
    return out;
  }

  /// 冲锋衣：硬挺前片 + 兜帽 + 拉链边 + 反光条，前襟比薄外套窄一些。
  List<Widget> _shell(OutfitPartView part, Color color) {
    final key = Key('mannequin-shape-${part.id}');
    final shade = _shade(color, 0.22);
    final light = _tint(color, 0.45);
    return <Widget>[
      // 兜帽
      piece(
        left: 78,
        top: 52,
        width: 18,
        height: 20,
        color: shade,
        radius: _rTB(10, 8),
      ),
      piece(
        left: 104,
        top: 52,
        width: 18,
        height: 20,
        color: shade,
        radius: _rTB(10, 8),
      ),
      // 袖子
      piece(
        left: 46,
        top: 66,
        width: 22,
        height: 70,
        color: color,
        radius: _rTB(8, 5),
      ),
      piece(
        left: 130,
        top: 66,
        width: 22,
        height: 70,
        color: color,
        radius: _rTB(8, 5),
      ),
      // 前片
      piece(
        key: key,
        left: 66,
        top: 64,
        width: 22,
        height: 90,
        color: color,
        radius: _rTB(10, 8),
      ),
      piece(
        left: 112,
        top: 64,
        width: 22,
        height: 90,
        color: color,
        radius: _rTB(10, 8),
      ),
      // 拉链边
      piece(
        left: 86,
        top: 66,
        width: 3,
        height: 86,
        color: shade,
        radius: _r(1.5),
      ),
      piece(
        left: 111,
        top: 66,
        width: 3,
        height: 86,
        color: shade,
        radius: _r(1.5),
      ),
      // 反光条
      piece(
        left: 69,
        top: 100,
        width: 16,
        height: 4,
        color: light,
        radius: _r(2),
      ),
      piece(
        left: 115,
        top: 100,
        width: 16,
        height: 4,
        color: light,
        radius: _r(2),
      ),
      // 袖口
      piece(
        left: 46,
        top: 131,
        width: 22,
        height: 5,
        color: shade,
        radius: BorderRadius.vertical(bottom: Radius.circular(4)),
      ),
      piece(
        left: 130,
        top: 131,
        width: 22,
        height: 5,
        color: shade,
        radius: BorderRadius.vertical(bottom: Radius.circular(4)),
      ),
    ];
  }

  /// 连衣裙 / 旗袍：上身 + 裙摆，袖子按袖长字段。
  List<Widget> _dress(OutfitPartView part, Color color) {
    final key = Key('mannequin-shape-${part.id}');
    final sleeve = _norm(part.sleeve ?? '');
    final longSleeve = sleeve == 'long';
    final shade = _shade(color, 0.16);
    final out = <Widget>[];
    if (longSleeve) {
      out.add(
        piece(
          left: 58,
          top: 68,
          width: 22,
          height: 64,
          color: color,
          radius: _rTB(7, 4),
        ),
      );
      out.add(
        piece(
          left: 120,
          top: 68,
          width: 22,
          height: 64,
          color: color,
          radius: _rTB(7, 4),
        ),
      );
      out.add(
        piece(
          left: 58,
          top: 127,
          width: 22,
          height: 5,
          color: shade,
          radius: BorderRadius.vertical(bottom: Radius.circular(4)),
        ),
      );
      out.add(
        piece(
          left: 120,
          top: 127,
          width: 22,
          height: 5,
          color: shade,
          radius: BorderRadius.vertical(bottom: Radius.circular(4)),
        ),
      );
    } else {
      out.add(
        piece(
          left: 58,
          top: 68,
          width: 24,
          height: 27,
          color: color,
          radius: _rTB(7, 4),
        ),
      );
      out.add(
        piece(
          left: 118,
          top: 68,
          width: 24,
          height: 27,
          color: color,
          radius: _rTB(7, 4),
        ),
      );
    }
    // 裙摆
    out.add(
      piece(
        left: 68,
        top: 142,
        width: 64,
        height: 56,
        color: color,
        radius: _rTB(6, 24),
      ),
    );
    // 上身（主色块）
    out.add(
      piece(
        key: key,
        left: 78,
        top: 64,
        width: 44,
        height: 84,
        color: color,
        radius: _rTB(12, 8),
      ),
    );
    // 腰线 + 领口
    out.add(
      piece(
        left: 76,
        top: 144,
        width: 48,
        height: 6,
        color: shade,
        radius: _r(3),
      ),
    );
    out.add(
      piece(
        left: 91,
        top: 64,
        width: 18,
        height: 9,
        color: bodyFill,
        radius: _rTB(2, 9),
      ),
    );
    return out;
  }

  // ── 下身 ──────────────────────────────────────────────────────────

  List<Widget> _pants(OutfitPartView part, Color color) {
    final key = Key('mannequin-shape-${part.id}');
    final shade = _shade(color, 0.16);
    return <Widget>[
      piece(
        left: 80,
        top: 162,
        width: 18,
        height: 48,
        color: color,
        radius: _rTB(4, 5),
      ),
      piece(
        left: 102,
        top: 162,
        width: 18,
        height: 48,
        color: color,
        radius: _rTB(4, 5),
      ),
      piece(
        key: key,
        left: 80,
        top: 148,
        width: 40,
        height: 18,
        color: color,
        radius: _rTB(9, 4),
      ),
      // 门襟
      piece(
        left: 99,
        top: 154,
        width: 2,
        height: 12,
        color: shade,
        radius: _r(1),
      ),
      // 裤脚
      piece(
        left: 80,
        top: 205,
        width: 18,
        height: 5,
        color: shade,
        radius: BorderRadius.vertical(bottom: Radius.circular(4)),
      ),
      piece(
        left: 102,
        top: 205,
        width: 18,
        height: 5,
        color: shade,
        radius: BorderRadius.vertical(bottom: Radius.circular(4)),
      ),
    ];
  }

  List<Widget> _shorts(OutfitPartView part, Color color) {
    final key = Key('mannequin-shape-${part.id}');
    final shade = _shade(color, 0.16);
    return <Widget>[
      piece(
        left: 80,
        top: 162,
        width: 18,
        height: 22,
        color: color,
        radius: _rTB(4, 6),
      ),
      piece(
        left: 102,
        top: 162,
        width: 18,
        height: 22,
        color: color,
        radius: _rTB(4, 6),
      ),
      piece(
        key: key,
        left: 80,
        top: 148,
        width: 40,
        height: 18,
        color: color,
        radius: _rTB(9, 4),
      ),
      piece(
        left: 99,
        top: 154,
        width: 2,
        height: 10,
        color: shade,
        radius: _r(1),
      ),
      piece(
        left: 80,
        top: 179,
        width: 18,
        height: 5,
        color: shade,
        radius: BorderRadius.vertical(bottom: Radius.circular(4)),
      ),
      piece(
        left: 102,
        top: 179,
        width: 18,
        height: 5,
        color: shade,
        radius: BorderRadius.vertical(bottom: Radius.circular(4)),
      ),
    ];
  }

  List<Widget> _skirt(OutfitPartView part, Color color) {
    final key = Key('mannequin-shape-${part.id}');
    final shade = _shade(color, 0.16);
    return <Widget>[
      // 裙摆（主色块）
      piece(
        key: key,
        left: 70,
        top: 158,
        width: 60,
        height: 40,
        color: color,
        radius: _rTB(6, 22),
      ),
      // 腰头
      piece(
        left: 80,
        top: 148,
        width: 40,
        height: 13,
        color: color,
        radius: _rTB(6, 4),
      ),
      // 腰线 / 下摆
      piece(
        left: 76,
        top: 160,
        width: 48,
        height: 4,
        color: shade,
        radius: _r(2),
      ),
      piece(
        left: 74,
        top: 193,
        width: 52,
        height: 4,
        color: shade,
        radius: _r(2),
      ),
    ];
  }

  /// 下装内层（秋裤）：窄一截，被外裤盖住后只在脚踝露出来。
  List<Widget> _leggings(OutfitPartView part, Color color) {
    final key = Key('mannequin-shape-${part.id}');
    final shade = _shade(color, 0.16);
    return <Widget>[
      piece(
        left: 84,
        top: 154,
        width: 12,
        height: 68,
        color: color,
        radius: _rTB(3, 4),
      ),
      piece(
        left: 104,
        top: 154,
        width: 12,
        height: 68,
        color: color,
        radius: _rTB(3, 4),
      ),
      piece(
        key: key,
        left: 84,
        top: 148,
        width: 32,
        height: 12,
        color: color,
        radius: _rTB(6, 3),
      ),
      piece(
        left: 84,
        top: 217,
        width: 12,
        height: 5,
        color: shade,
        radius: BorderRadius.vertical(bottom: Radius.circular(3)),
      ),
      piece(
        left: 104,
        top: 217,
        width: 12,
        height: 5,
        color: shade,
        radius: BorderRadius.vertical(bottom: Radius.circular(3)),
      ),
    ];
  }

  // ── 鞋 ────────────────────────────────────────────────────────────

  /// 按 [ShoeCategory] 画不同鞋型：运动鞋 / 跑鞋 / 高帮篮球鞋 / 帆布鞋 /
  /// 皮鞋 / 靴子 / 雨靴 / 凉鞋 / 拖鞋 / 其他。左鞋的主色块带测试 key。
  List<Widget> _shoes(OutfitPartView part, Color color) {
    final key = Key('mannequin-shape-${part.id}');
    final cat = _norm(part.category);
    final sole = _tint(color, 0.55);
    final darkSole = _shade(color, 0.35);
    final detail = _detailColor(color);
    final out = <Widget>[];
    var primaryUsed = false;

    void add(
      double left,
      double top,
      double width,
      double height, {
      BorderRadius? radius,
      Color? c,
      BoxShape shape = BoxShape.rectangle,
    }) {
      out.add(
        piece(
          key: primaryUsed ? null : key,
          left: left,
          top: top,
          width: width,
          height: height,
          color: c ?? color,
          radius: radius,
          shape: shape,
        ),
      );
      primaryUsed = true;
    }

    for (final x in const [76.0, 100.0]) {
      switch (cat) {
        case 'running':
          add(x + 1, 223, 22, 14, radius: _rTB(10, 5));
          add(x, 235, 24, 5, radius: _r(3), c: sole);
          add(x + 5, 227, 10, 2, radius: _r(1), c: detail);
          add(x + 17, 221, 6, 7, radius: _r(4), c: _shade(color, 0.12));
          break;
        case 'basketball':
          add(x + 3, 214, 16, 14, radius: _rTB(6, 3));
          add(x + 1, 223, 22, 14, radius: _rTB(9, 4));
          add(x, 235, 24, 5, radius: _r(3), c: sole);
          add(x + 5, 228, 10, 2, radius: _r(1), c: detail);
          break;
        case 'canvas':
          add(x + 2, 228, 20, 9, radius: _rTB(7, 3));
          add(x, 234, 24, 6, radius: _r(3), c: sole);
          add(x + 2, 231, 6, 5, radius: _r(3), c: _tint(color, 0.35));
          break;
        case 'leather':
          add(x + 3, 226, 18, 12, radius: _rTB(8, 4));
          add(x, 236, 24, 4, radius: _r(2), c: darkSole);
          add(x + 1, 232, 6, 8, radius: _r(2), c: darkSole);
          break;
        case 'boot':
          add(x + 4, 212, 16, 18, radius: _rTB(5, 2));
          add(x + 1, 226, 22, 10, radius: _rTB(8, 4));
          add(x, 235, 24, 5, radius: _r(3), c: darkSole);
          add(x + 4, 210, 16, 5, radius: _r(3), c: detail);
          break;
        case 'rainboot':
          add(x + 4, 208, 16, 22, radius: _rTB(5, 2));
          add(x + 1, 226, 22, 10, radius: _rTB(8, 4));
          add(x, 235, 24, 5, radius: _r(3), c: darkSole);
          add(x + 4, 206, 16, 5, radius: _r(3), c: _tint(color, 0.5));
          add(x + 5, 218, 14, 3, radius: _r(1.5), c: _tint(color, 0.5));
          break;
        case 'sandal':
          add(x, 234, 24, 6, radius: _r(3));
          add(x + 3, 225, 18, 4, radius: _r(2));
          add(x + 5, 230, 14, 4, radius: _r(2));
          break;
        case 'slipper':
          add(x + 2, 222, 20, 10, radius: _rTB(7, 4));
          add(x, 233, 24, 6, radius: _r(3), c: _shade(color, 0.2));
          break;
        case 'sneaker':
          add(x + 2, 222, 20, 16, radius: _rTB(9, 4));
          add(x, 236, 24, 5, radius: _r(3), c: sole);
          add(x + 5, 226, 10, 2, radius: _r(1), c: detail);
          break;
        default:
          add(x + 2, 223, 20, 13, radius: _rTB(9, 4));
          add(x, 235, 24, 5, radius: _r(3), c: sole);
          break;
      }
    }
    return out;
  }

  // ── 头饰 / 配件 ───────────────────────────────────────────────────

  List<Widget> _hat(OutfitPartView part, Color color) {
    final key = Key('mannequin-shape-${part.id}');
    final name = _norm(part.name);
    final capLike =
        name.contains('棒球') ||
        name.contains('鸭舌') ||
        name.contains('cap') ||
        name.contains('渔夫') ||
        name.contains('遮阳');
    final out = <Widget>[
      // 帽冠（主色块）
      piece(
        key: key,
        left: 80,
        top: 10,
        width: 40,
        height: 24,
        color: color,
        radius: _rTB(20, 8),
      ),
      // 帽檐 / 帽边
      piece(
        left: 78,
        top: 28,
        width: 44,
        height: 9,
        color: _shade(color, 0.14),
        radius: _r(4),
      ),
    ];
    if (capLike) {
      out.add(
        piece(
          left: 102,
          top: 30,
          width: 26,
          height: 7,
          color: _shade(color, 0.2),
          radius: _rTB(2, 5),
        ),
      );
    } else {
      out.add(
        piece(
          left: 96,
          top: 4,
          width: 9,
          height: 9,
          color: _tint(color, 0.4),
          shape: BoxShape.circle,
        ),
      );
    }
    return out;
  }

  List<Widget> _sunglasses(OutfitPartView part, Color color) {
    final key = Key('mannequin-shape-${part.id}');
    final shade = _shade(color, 0.2);
    final glint = _tint(color, 0.65);
    return <Widget>[
      // 左镜片（主色块）
      piece(
        key: key,
        left: 84,
        top: 35,
        width: 14,
        height: 11,
        color: color,
        radius: _rTB(7, 6),
      ),
      piece(
        left: 102,
        top: 35,
        width: 14,
        height: 11,
        color: color,
        radius: _rTB(7, 6),
      ),
      piece(
        left: 97,
        top: 38,
        width: 6,
        height: 3,
        color: shade,
        radius: _r(1.5),
      ),
      piece(
        left: 81,
        top: 37,
        width: 4,
        height: 3,
        color: shade,
        radius: _r(1.5),
      ),
      piece(
        left: 115,
        top: 37,
        width: 4,
        height: 3,
        color: shade,
        radius: _r(1.5),
      ),
      piece(
        left: 87,
        top: 38,
        width: 4,
        height: 2,
        color: glint,
        radius: _r(1),
      ),
      piece(
        left: 105,
        top: 38,
        width: 4,
        height: 2,
        color: glint,
        radius: _r(1),
      ),
    ];
  }

  List<Widget> _scarf(OutfitPartView part, Color color) {
    final key = Key('mannequin-shape-${part.id}');
    final shade = _shade(color, 0.16);
    return <Widget>[
      // 围脖（主色块）
      piece(
        key: key,
        left: 80,
        top: 52,
        width: 40,
        height: 14,
        color: color,
        radius: _r(7),
      ),
      piece(
        left: 102,
        top: 61,
        width: 12,
        height: 32,
        color: color,
        radius: _rTB(4, 6),
      ),
      piece(
        left: 86,
        top: 61,
        width: 10,
        height: 22,
        color: shade,
        radius: _rTB(4, 5),
      ),
      // 流苏
      piece(
        left: 103,
        top: 91,
        width: 2,
        height: 6,
        color: shade,
        radius: _r(1),
      ),
      piece(
        left: 108,
        top: 91,
        width: 2,
        height: 6,
        color: shade,
        radius: _r(1),
      ),
      piece(
        left: 112,
        top: 91,
        width: 2,
        height: 6,
        color: shade,
        radius: _r(1),
      ),
    ];
  }

  List<Widget> _gloves(OutfitPartView part, Color color) {
    final key = Key('mannequin-shape-${part.id}');
    final shade = _shade(color, 0.16);
    return <Widget>[
      // 袖口
      piece(
        left: 59,
        top: 132,
        width: 14,
        height: 9,
        color: shade,
        radius: _r(3),
      ),
      piece(
        left: 127,
        top: 132,
        width: 14,
        height: 9,
        color: shade,
        radius: _r(3),
      ),
      // 左、右手套（左为主色块）
      piece(
        key: key,
        left: 55,
        top: 138,
        width: 20,
        height: 18,
        color: color,
        radius: _rTB(8, 9),
      ),
      piece(
        left: 125,
        top: 138,
        width: 20,
        height: 18,
        color: color,
        radius: _rTB(8, 9),
      ),
      // 拇指
      piece(
        left: 55,
        top: 144,
        width: 6,
        height: 9,
        color: color,
        radius: _r(3),
      ),
      piece(
        left: 139,
        top: 144,
        width: 6,
        height: 9,
        color: color,
        radius: _r(3),
      ),
    ];
  }

  List<Widget> _sleevelet(OutfitPartView part, Color color) {
    final key = Key('mannequin-shape-${part.id}');
    final shade = _shade(color, 0.16);
    return <Widget>[
      // 左前臂袖套（主色块）
      piece(
        key: key,
        left: 56,
        top: 104,
        width: 18,
        height: 28,
        color: color,
        radius: _r(7),
      ),
      piece(
        left: 126,
        top: 104,
        width: 18,
        height: 28,
        color: color,
        radius: _r(7),
      ),
      // 罗口
      piece(
        left: 56,
        top: 104,
        width: 18,
        height: 5,
        color: shade,
        radius: _rTB(7, 2),
      ),
      piece(
        left: 126,
        top: 104,
        width: 18,
        height: 5,
        color: shade,
        radius: _rTB(7, 2),
      ),
      piece(
        left: 56,
        top: 126,
        width: 18,
        height: 6,
        color: shade,
        radius: _rTB(2, 6),
      ),
      piece(
        left: 126,
        top: 126,
        width: 18,
        height: 6,
        color: shade,
        radius: _rTB(2, 6),
      ),
    ];
  }

  /// 兜底配件（如钥匙扣、挂件）：挂在右腰侧的小包。
  List<Widget> _otherAccessory(OutfitPartView part, Color color) {
    final key = Key('mannequin-shape-${part.id}');
    final shade = _shade(color, 0.18);
    return <Widget>[
      piece(
        left: 135,
        top: 100,
        width: 8,
        height: 12,
        color: shade,
        radius: _r(3),
      ),
      piece(
        key: key,
        left: 130,
        top: 108,
        width: 18,
        height: 20,
        color: color,
        radius: _rTB(7, 8),
      ),
      piece(
        left: 130,
        top: 108,
        width: 18,
        height: 7,
        color: shade,
        radius: _rTB(7, 3),
      ),
      piece(
        left: 137,
        top: 115,
        width: 4,
        height: 4,
        color: _detailColor(color),
        shape: BoxShape.circle,
      ),
    ];
  }
}

// ───────────────────────────── R22 试衣间模型 ─────────────────────────────

/// 把衣柜里记的颜色文本解析成色块颜色；认不出返回 null（卡片可省略色块）。
///
/// 与 [mannequinColorOf] 共用同一套解析（hex / 常见中英文色名）；只供试衣间
/// 右栏卡片画色块用，不改既有模型行为。
Color? mannequinColorFromText(String? raw) => _parseColorText(raw);

/// 试衣间落点大区在 200×260 画布上的矩形。
///
/// 头 / 上身 / 下装 / 脚自上而下切分；「配件」区以整张画布兜底（拖配件到模型
/// 任意处都落在配件区，帽/墨镜由角色规则自动进头部）。四块具体区互不重叠，
/// 保证同一次落点只命中一个区。
Rect _fittingZoneRect(FittingZone zone) => switch (zone) {
  FittingZone.head => const Rect.fromLTWH(60, 0, 80, 60),
  FittingZone.upper => const Rect.fromLTWH(60, 60, 80, 96),
  FittingZone.lower => const Rect.fromLTWH(60, 156, 80, 62),
  FittingZone.feet => const Rect.fromLTWH(60, 218, 80, 42),
  FittingZone.accessory => const Rect.fromLTWH(
    0,
    0,
    kMannequinWidth,
    kMannequinHeight,
  ),
};

/// 空槽虚线占位的位置（沿用部件命中区的自然落位）。
Rect _fittingEmptySlotRect(OutfitPartSlot slot) => switch (slot) {
  OutfitPartSlot.head => _zoneRect('hat'),
  OutfitPartSlot.upperInner => _zoneRect('inner'),
  OutfitPartSlot.upperMid => _zoneRect('mid'),
  OutfitPartSlot.upperOuter => _zoneRect('outer'),
  OutfitPartSlot.upperShell => _zoneRect('shell'),
  OutfitPartSlot.lowerOuter => _zoneRect('lowerOuter'),
  OutfitPartSlot.lowerInner => _zoneRect('lowerInner'),
  OutfitPartSlot.accessory => const Rect.fromLTWH(130, 100, 32, 30),
  OutfitPartSlot.shoe => _zoneRect('shoe'),
};

String _fittingEmptySlotLabel(OutfitPartSlot slot) => switch (slot) {
  OutfitPartSlot.head => '+头饰',
  OutfitPartSlot.upperInner => '+内层',
  OutfitPartSlot.upperMid => '+中层',
  OutfitPartSlot.upperOuter => '+外层',
  OutfitPartSlot.upperShell => '+外壳',
  OutfitPartSlot.lowerOuter => '+下装',
  OutfitPartSlot.lowerInner => '+秋裤',
  OutfitPartSlot.accessory => '+配件',
  OutfitPartSlot.shoe => '+鞋',
};

/// 空槽占位描边/标签的层语义色：内层＝primary、外层＝tertiary、配件＝secondary
/// （与左栏图例一致）；下装/鞋/头饰用中性 outlineVariant。
Color _fittingEmptySlotColor(OutfitPartSlot slot, ColorScheme scheme) =>
    switch (slot) {
      OutfitPartSlot.upperInner ||
      OutfitPartSlot.upperMid => scheme.primary,
      OutfitPartSlot.upperOuter ||
      OutfitPartSlot.upperShell => scheme.tertiary,
      OutfitPartSlot.head || OutfitPartSlot.accessory => scheme.secondary,
      OutfitPartSlot.lowerOuter ||
      OutfitPartSlot.lowerInner ||
      OutfitPartSlot.shoe => scheme.outlineVariant,
    };

BoxDecoration _fittingHighlightDecoration(Color color, {double radius = 10}) =>
    BoxDecoration(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: color, width: 2),
    );

/// 试衣间左栏的人体模型：在 [OutfitMannequin] 同一套绘制上增加「三栏换装」语义。
///
/// 复用：`_MannequinPainter` / `_layoutHits` / `_zoneRect` / `mannequinColorOf`，
/// 分层顺序与既有模型一致（下装内层 → 下装 → 鞋 → 连体 → 内层 → 中层 → 外层 →
/// 外壳 → 头饰 → 其他配件），不修改既有 [OutfitMannequin] 的长按/拖入行为。
///
/// R27 起：
/// - **模型件不再包拖拽**（旧「拖模型件脱下」退役；脱下统一走中列已穿件行 →
///   右列衣柜）；模型只做「接收衣柜件」的落点与拎起高亮；
/// - 5 个落点大区：`fitting-zone-head/upper/lower/feet/accessory`；配件区＝整张
///   画布兜底（帽/墨镜按角色自动进头部，其余配件进配件槽），其余四区按身体切分；
/// - 空槽虚线占位：`fitting-empty-<slot.name>`（有件占用的槽不渲染占位）；主槽
///   （头/内层/外层/下装/鞋）画在衣物之上，空槽一眼可见；可选层（中层/外壳/
///   秋裤/配件）画在衣物之下，被挡住时仍在树里、空出来可见；描边/标签按层
///   取色（内层＝primary、外层＝tertiary、配件＝secondary），与图例同语义；
/// - **拎起**：[liftPartId] 指定的那件整件上移 13px + 放大 1.05 + 主色描边/光晕
///   （`fitting-lifted-<partId>`）；其余件保持原状；动画 200ms、减弱动效直切；
/// - 拖拽/定位高亮只改颜色与描边、不改任何几何：拖右栏件时兼容落点显示
///   `fitting-highlight-<zone.name>`；入口定位显示 `fitting-focus-highlight`；
/// - 锁定：不包任何 `DragTarget`（`fitting-zone-*` 仍以普通容器存在），只保留
///   拎起/定位高亮与浏览。
class FittingMannequin extends StatelessWidget {
  const FittingMannequin({
    super.key,
    required this.view,
    this.draggingItem,
    this.focusZone,
    this.locked = false,
    this.liftPartId,
    this.onDropItem,
    this.zoneKeys = const <FittingZone, GlobalKey>{},
  });

  /// 当前模型上这套（含空槽）。
  final OutfitView view;

  /// 正从右栏拖着的衣柜件：只给与它位置兼容的落点亮高亮。
  final FittingItem? draggingItem;

  /// 入口定位的大区；非空时在该区画 `fitting-focus-highlight`。
  final FittingZone? focusZone;

  /// 锁定时禁拖：不包任何 DragTarget、不显示拖拽高亮。
  final bool locked;

  /// 选中/拎起的部件 id；非空且该件在 [view.parts] 中时整件上移 + 放大 + 高亮。
  final String? liftPartId;

  /// 落点接收回调（调用方负责再判兼容、规划、评估、持久化）。
  final void Function(FittingItem item, FittingZone zone)? onDropItem;

  /// 页面持有的落点 GlobalKey（拒绝时按指针位置反查落在哪个区）。
  final Map<FittingZone, GlobalKey> zoneKeys;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final painter = _MannequinPainter(scheme);
    final hits = _layoutHits(view.parts);

    // 与 OutfitMannequin 完全一致的分层绘制顺序。
    final buckets = <List<Widget>>[for (var i = 0; i < 10; i++) <Widget>[]];
    int bucketOf(_PartHit hit) {
      if (hit.style == MannequinStyle.shoe) return 2;
      if (hit.style == MannequinStyle.dress) return 3;
      return switch (hit.part.slot) {
        OutfitPartSlot.lowerInner => 0,
        OutfitPartSlot.lowerOuter => 1,
        OutfitPartSlot.upperInner => 4,
        OutfitPartSlot.upperMid => 5,
        OutfitPartSlot.upperOuter => 6,
        OutfitPartSlot.upperShell => 7,
        OutfitPartSlot.head => 8,
        OutfitPartSlot.accessory => 9,
        OutfitPartSlot.shoe => 2,
      };
    }

    // 被拎起的那件从原层序里拿出来，单独叠在最上层（整件位移/缩放/描边）。
    final lifted = <Widget>[];
    for (final hit in hits) {
      if (liftPartId != null && hit.part.id == liftPartId) {
        lifted.add(_liftedGarment(context, scheme, painter, hit));
      } else {
        buckets[bucketOf(hit)].addAll(painter.garment(hit));
      }
    }

    // 空槽虚线占位：只给「这一槽现在没件」的槽位画；有件的不画。
    // 主槽画在衣物之上（空槽一眼可见）；可选层画在衣物之下（被外层衣物挡住时
    // 仍在树里，空出来可见），避免把「可选层未穿」堆在整套衣服上太乱。
    final placeholdersUnder = <Widget>[];
    final placeholdersOver = <Widget>[];
    for (final slot in const [
      OutfitPartSlot.head,
      OutfitPartSlot.upperInner,
      OutfitPartSlot.upperMid,
      OutfitPartSlot.upperOuter,
      OutfitPartSlot.upperShell,
      OutfitPartSlot.lowerOuter,
      OutfitPartSlot.lowerInner,
      OutfitPartSlot.accessory,
      OutfitPartSlot.shoe,
    ]) {
      if (view.partsInSlot(slot).isNotEmpty) continue;
      final rect = _fittingEmptySlotRect(slot);
      final primary = switch (slot) {
        OutfitPartSlot.head ||
        OutfitPartSlot.upperInner ||
        OutfitPartSlot.upperOuter ||
        OutfitPartSlot.lowerOuter ||
        OutfitPartSlot.shoe => true,
        _ => false,
      };
      (primary ? placeholdersOver : placeholdersUnder).add(
        Positioned(
          key: Key('fitting-empty-${slot.name}'),
          left: rect.left,
          top: rect.top,
          width: rect.width,
          height: rect.height,
          child: IgnorePointer(
            child: _FittingDashedBox(
              label: _fittingEmptySlotLabel(slot),
              color: _fittingEmptySlotColor(slot, scheme),
            ),
          ),
        ),
      );
    }

    // 人形 + 空槽虚线 + 衣物（按层序）+ 拎起件；整层不拦指针。
    final artwork = Positioned.fill(
      child: IgnorePointer(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            ...painter.body(),
            ...placeholdersUnder,
            for (final bucket in buckets) ...bucket,
            ...placeholdersOver,
            ...lifted,
          ],
        ),
      ),
    );

    // 整张画布（200×260）。锁定时不包任何 DragTarget（只读浏览/拎起），
    // 未锁定时：配件区兜底 DragTarget 是根，四块具体区在 Stack 里叠在画布之上。
    final canvas = SizedBox(
      key: const Key('fitting-zone-accessory'),
      width: kMannequinWidth,
      height: kMannequinHeight,
      child: locked ? _lockedCanvas(scheme, artwork) : _dragCanvas(scheme, artwork),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedWidth || !constraints.hasBoundedHeight) {
          return canvas;
        }
        return Center(
          child: FittedBox(fit: BoxFit.contain, child: canvas),
        );
      },
    );
  }

  /// 锁定只读：`fitting-zone-*` / `fitting-focus-highlight` 仍可定位，但不包任何
  /// DragTarget（拖不进来、也没有拖拽高亮）。
  Widget _lockedCanvas(ColorScheme scheme, Widget artwork) => Stack(
    clipBehavior: Clip.none,
    children: [
      artwork,
      for (final zone in kFittingZoneOrder)
        if (zone != FittingZone.accessory)
          Positioned.fromRect(
            key: Key('fitting-zone-${zone.name}'),
            rect: _fittingZoneRect(zone),
            child: focusZone == zone
                ? IgnorePointer(
                    child: Container(
                      key: const Key('fitting-focus-highlight'),
                      decoration: _fittingHighlightDecoration(scheme.tertiary),
                    ),
                  )
                : const SizedBox.expand(),
          ),
      if (focusZone == FittingZone.accessory)
        Positioned.fill(
          child: IgnorePointer(
            child: Container(
              key: const Key('fitting-focus-highlight'),
              decoration: _fittingHighlightDecoration(
                scheme.tertiary,
                radius: 18,
              ),
            ),
          ),
        ),
    ],
  );

  /// 未锁定：配件区兜底 DragTarget 是根，四个具体区叠在画布之上（透明；接收拖入
  /// 与兼容高亮）。
  Widget _dragCanvas(ColorScheme scheme, Widget artwork) => DragTarget<FittingItem>(
    key: zoneKeys[FittingZone.accessory],
    onWillAcceptWithDetails: (details) =>
        fittingItemFitsZone(details.data, FittingZone.accessory),
    onAcceptWithDetails: (details) {
      if (fittingItemFitsZone(details.data, FittingZone.accessory)) {
        onDropItem?.call(details.data, FittingZone.accessory);
      }
    },
    builder: (context, candidateData, rejectedData) {
      final accessoryHighlight =
          draggingItem != null &&
          fittingItemFitsZone(draggingItem!, FittingZone.accessory);
      return Stack(
        clipBehavior: Clip.none,
        children: [
          artwork,
          for (final zone in kFittingZoneOrder)
            if (zone != FittingZone.accessory)
              Positioned.fromRect(
                key: Key('fitting-zone-${zone.name}'),
                rect: _fittingZoneRect(zone),
                child: _FittingZoneTarget(
                  key: zoneKeys[zone],
                  zone: zone,
                  locked: false,
                  draggingItem: draggingItem,
                  focused: focusZone == zone,
                  onDropItem: onDropItem,
                ),
              ),
          // 配件区（整张画布）拖拽高亮 / 定位高亮；只变色，不改几何。
          if (accessoryHighlight)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  key: const Key('fitting-highlight-accessory'),
                  decoration: _fittingHighlightDecoration(
                    scheme.primary,
                    radius: 18,
                  ),
                ),
              ),
            ),
          if (focusZone == FittingZone.accessory)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  key: const Key('fitting-focus-highlight'),
                  decoration: _fittingHighlightDecoration(
                    scheme.tertiary,
                    radius: 18,
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );

  /// 拎起的一件：整件上移 13px + 放大 1.05 + 主色描边/光晕 + `fitting-lifted-<id>`。
  ///
  /// 缩放围绕该件**实际绘制外接框**的中心（由各色块位置求并集；比槽位矩形更贴合
  /// 整件衣服），因此不同部位的整件位移一致、不会把靠边的件甩出画布；描边/光晕
  /// 框同样取外接框（inflate 4），`fitting-lifted-<id>` 挂在它上面，跟随同一
  /// 变换，便于测试量存在与几何位移。
  Widget _liftedGarment(
    BuildContext context,
    ColorScheme scheme,
    _MannequinPainter painter,
    _PartHit hit,
  ) {
    final pieces = painter.garment(hit);
    // 外接框：以槽位矩形兜底，再并上该件所有色块的绘制矩形。
    var bounds = hit.rect;
    for (final piece in pieces) {
      if (piece is! Positioned) continue;
      final l = piece.left, t = piece.top, w = piece.width, h = piece.height;
      if (l != null && t != null && w != null && h != null && w > 0 && h > 0) {
        bounds = bounds.expandToInclude(Rect.fromLTWH(l, t, w, h));
      }
    }
    final center = bounds.center;
    final ax =
        ((center.dx - kMannequinWidth / 2) / (kMannequinWidth / 2))
            .clamp(-1.0, 1.0)
            .toDouble();
    final ay =
        ((center.dy - kMannequinHeight / 2) / (kMannequinHeight / 2))
            .clamp(-1.0, 1.0)
            .toDouble();
    final content = Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fromRect(
          rect: bounds.inflate(4),
          child: IgnorePointer(
            child: Container(
              key: Key('fitting-lifted-${hit.part.id}'),
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: scheme.primary, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: scheme.primary.withValues(alpha: 0.38),
                    blurRadius: 10,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
          ),
        ),
        ...pieces,
      ],
    );
    return Positioned.fill(
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: 1),
          duration: AppMotion.motion(context, AppMotion.base),
          curve: AppMotion.easeOut,
          builder: (context, t, child) => Transform.translate(
            offset: Offset(0, -13 * t),
            child: Transform.scale(
              scale: 1 + 0.05 * t,
              alignment: Alignment(ax, ay),
              child: child,
            ),
          ),
          child: content,
        ),
      ),
    );
  }
}

/// 试衣间的一个具体落点区（head / upper / lower / feet）。
///
/// 透明接收拖入：`DragTarget` 默认 `HitTestBehavior.translucent`，闲置时不给
/// 子节点画任何有色块，所以不会挡住下面穿着件上的长按拖出；拖衣柜件时只给
/// 位置兼容的区画一层高亮（`Positioned.fill` 覆盖，不改变区矩形与命中几何）。
class _FittingZoneTarget extends StatelessWidget {
  const _FittingZoneTarget({
    super.key,
    required this.zone,
    required this.locked,
    required this.draggingItem,
    required this.focused,
    required this.onDropItem,
  });

  final FittingZone zone;
  final bool locked;
  final FittingItem? draggingItem;
  final bool focused;
  final void Function(FittingItem item, FittingZone zone)? onDropItem;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final highlight =
        !locked &&
        draggingItem != null &&
        fittingItemFitsZone(draggingItem!, zone);
    return DragTarget<FittingItem>(
      onWillAcceptWithDetails: (details) =>
          !locked && fittingItemFitsZone(details.data, zone),
      onAcceptWithDetails: (details) {
        if (!locked && fittingItemFitsZone(details.data, zone)) {
          onDropItem?.call(details.data, zone);
        }
      },
      builder: (context, candidateData, rejectedData) {
        if (!highlight && !focused) return const SizedBox.expand();
        return Stack(
          children: [
            if (focused)
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    key: const Key('fitting-focus-highlight'),
                    decoration: _fittingHighlightDecoration(scheme.tertiary),
                  ),
                ),
              ),
            if (highlight)
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    key: Key('fitting-highlight-${zone.name}'),
                    decoration: _fittingHighlightDecoration(scheme.primary),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// 空槽虚线占位框：圆角虚线描边 + 很小的槽位标签。
class _FittingDashedBox extends StatelessWidget {
  const _FittingDashedBox({this.label, required this.color});

  final String? label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CustomPaint(
      painter: _DashedRRectPainter(
        color: color.withValues(alpha: 0.95),
        radius: 5,
      ),
      child: Center(
        child: Text(
          label ?? '',
          maxLines: 1,
          overflow: TextOverflow.clip,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 7,
            height: 1.05,
            fontWeight: FontWeight.w600,
            color:
                Color.lerp(color, scheme.onSurface, 0.25) ??
                scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round
      ..color = color;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        final end = math.min(d + 3.2, metric.length);
        canvas.drawPath(metric.extractPath(d, end), paint);
        d += 5.6;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

/// 试衣间拖拽时跟随手指的提示（拖衣柜件 / 拖身上件 / 拖回衣柜共用）。
class FittingDragFeedback extends StatelessWidget {
  const FittingDragFeedback({
    super.key,
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 240),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: scheme.primary,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: scheme.onPrimary),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: scheme.onPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
