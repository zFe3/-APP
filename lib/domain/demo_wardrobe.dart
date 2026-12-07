import '../core/constants/enums.dart';
import 'models.dart';

/// 来自已部署晨报的 15 件封闭清单（6 件配件由求解器内置池提供）。
///
/// ⚠️ `warmth` 是**占位标定值**：只保证"卫衣比秋衣暖 1–2 档、比短袖暖 4–5 档"
/// 这层相对关系，绝对值等真实反馈回归后再定。用于验证算法结构，不用于上线。
const demoWardrobe = <ClothingItem>[
  ClothingItem(
      id: 'top-tee',
      name: '薄短袖',
      role: LayerRole.base,
      warmth: 2,
      sleeve: Sleeve.short),
  // 15–19℃ 这一段原来只有「短袖」和「保暖秋衣」两个选择，算法只能在
  // 两者里挑一个，于是 16℃ 会推荐秋衣单穿——像把秋衣当 T 恤穿。
  // 缺的其实是中间那档：薄长袖。
  ClothingItem(id: 'top-longtee', name: '薄长袖', role: LayerRole.base, warmth: 4),
  ClothingItem(id: 'top-thermal', name: '保暖秋衣', role: LayerRole.base, warmth: 5),
  ClothingItem(id: 'top-hoodie', name: '卫衣', role: LayerRole.base, warmth: 6),
  ClothingItem(
      id: 'out-light',
      name: '薄外套',
      role: LayerRole.outerLight,
      warmth: 5,
      windBlock: 0.35),
  ClothingItem(
      id: 'out-shell',
      name: '冲锋衣',
      role: LayerRole.shell,
      warmth: 6,
      windBlock: 0.9,
      waterproof: true,
      activityTags: ['sports']),
  ClothingItem(
      id: 'out-down-s',
      name: '小羽绒外套',
      role: LayerRole.insulation,
      warmth: 8,
      windBlock: 0.25),
  ClothingItem(
      id: 'out-down-l',
      name: '厚羽绒服',
      role: LayerRole.insulation,
      warmth: 10,
      windBlock: 0.30),
  ClothingItem(id: 'bot-thin', name: '薄裤子', role: LayerRole.bottom, warmth: 3),
  ClothingItem(id: 'bot-thick', name: '厚裤子', role: LayerRole.bottom, warmth: 7),
];

/// 鞋柜示例。实际由用户录入，这里用于验证"体育课 → 运动鞋"这类硬约束。
const demoShoes = <ShoeItem>[
  ShoeItem(
      id: 'shoe-run',
      name: '运动鞋',
      category: ShoeCategory.running,
      warmth: 4,
      breathability: 4,
      activityTags: ['daily', 'sports']),
  ShoeItem(
      id: 'shoe-canvas',
      name: '帆布鞋',
      category: ShoeCategory.canvas,
      warmth: 3,
      breathability: 4),
  ShoeItem(
      id: 'shoe-boot',
      name: '防水短靴',
      category: ShoeCategory.boot,
      warmth: 7,
      breathability: 2,
      waterproof: true,
      soleGrip: 4,
      activityTags: ['daily', 'rain']),
  ShoeItem(
      id: 'shoe-leather',
      name: '皮鞋',
      category: ShoeCategory.leather,
      warmth: 4,
      breathability: 2,
      formality: 3,
      activityTags: ['formal']),
];
