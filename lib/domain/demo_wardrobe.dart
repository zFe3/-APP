import '../core/constants/enums.dart';
import 'models.dart';

/// 首次打开时「常用清单」的数据源（用户可以直接勾选，不用从零录入）。
///
/// ⚠️ `warmth` 是**占位标定值**：只保证"卫衣比秋衣暖 1–2 档、比短袖暖 4–5 档"
/// 这层相对关系，绝对值等真实反馈回归后再定。用于验证算法结构，不用于上线。
const demoWardrobe = <ClothingItem>[
  ClothingItem(
      id: 'top-tee',
      name: '薄短袖',
      role: LayerRole.base,
      warmth: 2,
      sleeve: Sleeve.short,
      category: 'top'),
  // 15–19℃ 这一段原来只有「短袖」和「保暖秋衣」两个选择，算法只能在
  // 两者里挑一个，于是 16℃ 会推荐秋衣单穿——像把秋衣当 T 恤穿。
  // 缺的其实是中间那档：薄长袖。
  ClothingItem(
      id: 'top-longtee',
      name: '薄长袖',
      role: LayerRole.base,
      warmth: 4,
      category: 'top'),
  ClothingItem(
      id: 'top-thermal',
      name: '保暖秋衣',
      role: LayerRole.base,
      warmth: 5,
      category: 'top'),
  ClothingItem(
      id: 'top-hoodie',
      name: '卫衣',
      role: LayerRole.base,
      warmth: 6,
      category: 'top'),
  ClothingItem(
      id: 'out-light',
      name: '薄外套',
      role: LayerRole.outerLight,
      warmth: 5,
      windBlock: 0.35,
      category: 'coat'),
  // 冬天真正缺的一件：抓绒/厚针织，穿在秋衣或卫衣外、羽绒内。
  // 北方 -10℃ 上下靠"秋衣 + 厚外套 + 厚羽绒"才够，只靠两件的话
  // 要么羽绒里空荡荡，要么被迫把冲锋衣也套上。
  ClothingItem(
      id: 'out-coat',
      name: '厚外套（抓绒）',
      role: LayerRole.outerLight,
      warmth: 8,
      windBlock: 0.30,
      category: 'coat'),
  ClothingItem(
      id: 'out-shell',
      name: '冲锋衣',
      role: LayerRole.shell,
      warmth: 6,
      windBlock: 0.9,
      waterproof: true,
      activityTags: ['sports'],
      category: 'coat'),
  ClothingItem(
      id: 'out-down-s',
      name: '小羽绒外套',
      role: LayerRole.insulation,
      warmth: 8,
      windBlock: 0.25,
      category: 'coat'),
  ClothingItem(
      id: 'out-down-l',
      name: '厚羽绒服',
      role: LayerRole.insulation,
      warmth: 10,
      windBlock: 0.30,
      category: 'coat'),
  ClothingItem(
      id: 'bot-thin',
      name: '薄裤子',
      role: LayerRole.bottom,
      warmth: 3,
      category: 'pants'),
  // 20℃ 上下的主力：牛仔/工装这类"正常裤子"。没有它，模型只能在
  // 「薄裤」和「厚裤」之间选，于是 20℃ 给出厚裤子，体感是夏天穿冬裤。
  ClothingItem(
      id: 'bot-jeans',
      name: '牛仔裤',
      role: LayerRole.bottom,
      warmth: 5,
      category: 'pants'),
  ClothingItem(
      id: 'bot-thick',
      name: '厚裤子',
      role: LayerRole.bottom,
      warmth: 7,
      category: 'pants'),
  // 冬天真正管用的下装：秋裤贴身穿，外面再压一条加绒冬裤。
  // 以前只有"薄裤/厚裤"两个单件，10℃ 以下只能二选一，于是 10℃ 会给出
  // 薄裤子、−10℃ 也只是厚裤子——腿的保暖被系统性低估。
  ClothingItem(
      id: 'bot-thermal',
      name: '保暖秋裤',
      role: LayerRole.bottomInner,
      warmth: 5,
      category: 'pants'),
  ClothingItem(
      id: 'bot-winter',
      name: '加绒冬裤',
      role: LayerRole.bottom,
      warmth: 10,
      category: 'pants'),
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
  // 干冷天真正需要的不是"防水的鞋"，而是"厚一点的鞋"。防水短靴的保暖只有 7，
  // 在 −5℃ 会被选出来只因为它是衣柜里最厚的那双——补一双棉靴，让"干冷"和
  // "雨雪"走两条不同的路。
  ShoeItem(
      id: 'shoe-cotton-boot',
      name: '棉靴',
      category: ShoeCategory.boot,
      warmth: 9,
      breathability: 2,
      soleGrip: 4,
      activityTags: ['daily']),
  // 南方暴雨 / 北方化雪：地面积水，鞋湿了要晾一整天。雨靴不是"更防水的鞋"，
  // 是另一类装备，所以单独列出来而不是靠 waterproof 打分了事。
  ShoeItem(
      id: 'shoe-rainboot',
      name: '雨靴',
      category: ShoeCategory.rainBoot,
      warmth: 5,
      breathability: 1,
      waterproof: true,
      soleGrip: 5,
      activityTags: ['daily', 'rain']),
];
