/// 全局枚举。这些 `.name` 会直接落库，**重命名等于数据迁移**。
library;

/// 衣物在穿搭中的角色。算法用它做层级约束，而不是靠分类字符串猜。
enum LayerRole {
  /// 内层（短袖 / 卫衣 / 保暖秋衣），全组合恰 1 件
  base,

  /// 保暖外层（小羽绒 / 厚羽绒）
  insulation,

  /// 防风壳（冲锋衣）。**不再默认罩在羽绒外面**：羽绒自己就防风，
  /// 罩上去进屋只能脱一层、越穿越热。只有体育课的洋葱式热身允许叠。
  shell,

  /// 薄外层（薄外套）
  outerLight,

  /// 下装（外裤）
  bottom,

  /// 下装内层（秋裤 / 保暖裤）。贴身穿，一条外裤压在外面，只有冷天才出现。
  bottomInner,

  /// 配件（帽 / 围巾 / 手套 / 墨镜 / 袖套），不占内外层名额
  accessory,
}

/// 袖长。短袖内层外不允许再叠任何 base（长袖套不进短袖）。
enum Sleeve { none, short, long }

/// 组合槽位。鞋不进这里（鞋有独立表与独立决策）。
enum ClothingSlot { upper, lower, outer, foot, accessory }

/// 鞋型。影响夏季透气硬约束与场景匹配。
enum ShoeCategory {
  sneaker,
  running,
  basketball,
  canvas,
  leather,
  boot,
  rainBoot,
  sandal,
  slipper,
  other,
}

/// 可用状态。laundry 与 archived 不进入候选集。
enum WearStatus { available, laundry, archived }

/// 当天活动。pe 会同时约束服装候选集与鞋候选集。
enum Activity { lesson, pe, lab, exam, assembly, free }

/// 反馈档位。四档而非三档，因为「很冷」需要一次跨两档才追得上。
enum Feedback { veryCold, slightlyCold, justRight, slightlyHot, veryHot }

/// 天气数据置信度。两源分歧过大时降级，UI 需据此提示。
enum Confidence { high, medium, low }

/// 天气数据来源。merged 表示双源取均值已生效。
enum WeatherSource { openMeteo, qweather, merged, manual }

/// 实际使用的数据源组合。UI 据此决定是否提示"精度可能降低"。
///
/// 和风是**可选增强**：没配 Key 时只用 Open-Meteo（无需 Key），
/// 配置了的用户才有双源交叉校验。
enum WeatherSourceMode { dual, singleOpenMeteo, singleQWeather }

/// 校准分箱粒度。粗粒度 3 箱冷启动，样本够了再细分。
enum CalibrationLevel { coarse, fine }

/// 人体分区。穿搭的"暖不暖"从来不是一个数：腿冷和胳膊冷是两件互不
/// 相干的事，用一件厚羽绒去"补"薄裤子在物理上不成立。
///
/// v1 把全身压成一个热阻总和，于是"下装够不够"不是它要满足的约束，
/// 只是上身之后剩下的余数——这就是「厚羽绒 + 薄裤子」的结构成因。
enum BodyZone {
  /// 躯干（内层 + 外层 + 外壳的主体）
  torso,

  /// 上肢（袖长决定覆盖度：短袖只盖肩和上臂）
  arms,

  /// 下肢（下装）
  legs,

  /// 头颈（围巾 / 棉帽 / 棒球帽）
  head,

  /// 手（手套）
  hands,

  /// 脚（由 ShoeSelector 独立决策，这里只留位置）
  feet,
}

/// 体育课场地。零下一般不会有室外体育课，室内有供暖，两者的需求
/// 完全不同，所以必须由用户/课表给出，而不是猜。
enum PeVenue { indoor, outdoor }
