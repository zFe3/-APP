import 'package:material_ui/material_ui.dart';

/// 新手引导高亮锚点的 id 常量（页面与引导步骤共用，避免写错字符串）。
abstract final class GuideAnchorIds {
  // 首页
  static const homeWeather = 'home-weather';
  static const homeOutfit = 'home-outfit';
  static const homeTodo = 'home-todo';
  static const homeFocus = 'home-focus';
  static const homeAppBarWardrobe = 'home-appbar-wardrobe';
  static const homeAppBarSettings = 'home-appbar-settings';

  // 课表页
  static const timetableImport = 'timetable-import';
  static const timetableBody = 'timetable-body';
}

/// 引导高亮目标注册表：页面用 [GuideAnchor] 包住目标区域，引导层按 id 取屏幕矩形。
///
/// 用 GlobalKey 而不是测试 Finder：引导层是运行时组件，只能通过 RenderObject 量位置。
/// 同一 id 在任一时刻只应有一个挂载实例（首页/课表各自独占）。
class GuideAnchors {
  GuideAnchors._();

  static final Map<String, GlobalKey> _keys = <String, GlobalKey>{};

  static GlobalKey keyOf(String id) => _keys.putIfAbsent(
    id,
    () => GlobalKey(debugLabel: 'guide-anchor-$id'),
  );

  /// 取锚点在屏幕（逻辑像素）坐标系里的矩形；未挂载/未布局返回 null。
  static Rect? rectOf(String id) {
    final ctx = _keys[id]?.currentContext;
    if (ctx == null) return null;
    final ro = ctx.findRenderObject();
    if (ro is! RenderBox || !ro.attached || !ro.hasSize) return null;
    final topLeft = ro.localToGlobal(Offset.zero);
    return topLeft & ro.size;
  }
}

/// 给目标区域挂引导锚点：只加一个 GlobalKey 的 KeyedSubtree，不改布局与交互。
///
/// 外面再包一层 [SizeChangedLayoutNotifier]：内容异步加载导致锚点尺寸变化时
/// （如天气卡从加载态变成真实天气、穿搭卡出现），通知宿主重新测量高亮洞；
/// 宿主在引导期间监听该通知并重跑有界测量，洞不会停在旧尺寸。
class GuideAnchor extends StatelessWidget {
  const GuideAnchor({super.key, required this.id, required this.child});

  final String id;
  final Widget child;

  @override
  Widget build(BuildContext context) => KeyedSubtree(
    key: GuideAnchors.keyOf(id),
    child: SizeChangedLayoutNotifier(child: child),
  );
}
