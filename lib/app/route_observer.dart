import 'package:material_ui/material_ui.dart';

/// 全局路由观察者：页面被盖住/返回时，首页的临时输入状态需要跟着收起来。
final RouteObserver<ModalRoute<dynamic>> appRouteObserver =
    RouteObserver<ModalRoute<dynamic>>();
