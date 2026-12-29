import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 五 Tab 壳层的 Tab 顺序（底栏从左到右，也是 IndexedStack 的下标）：
/// 今天 / 试衣间 / 课表 / 待办 / 设置。
enum ShellTab { today, fitting, timetable, todo, settings }

/// 当前 Tab 的稳定 Key（`shell-tab-*`）。
String shellTabKeyName(ShellTab tab) => switch (tab) {
  ShellTab.today => 'shell-tab-today',
  ShellTab.fitting => 'shell-tab-fitting',
  ShellTab.timetable => 'shell-tab-timetable',
  ShellTab.todo => 'shell-tab-todo',
  ShellTab.settings => 'shell-tab-settings',
};

/// 壳层当前 Tab 控制器（`AppShell` 监听；页面/引导宿主用它切 Tab）。
class ShellTabController extends Notifier<ShellTab> {
  @override
  ShellTab build() => ShellTab.today;

  void select(ShellTab tab) => state = tab;

  void selectIndex(int index) {
    if (index < 0 || index >= ShellTab.values.length) return;
    state = ShellTab.values[index];
  }
}

final shellTabProvider =
    NotifierProvider<ShellTabController, ShellTab>(ShellTabController.new);

/// 壳层是否已挂载（`AppShell.initState/dispose` 维护）。
///
/// 引导宿主 / 页面在「有壳层」时切 Tab；在单独 pump 页面/旧测试场景（无壳层）
/// 时回退到 push 独立页面，避免旧行为直接失效。
class ShellPresence extends Notifier<bool> {
  @override
  bool build() => false;

  void update(bool value) => state = value;
}

final shellAttachedProvider =
    NotifierProvider<ShellPresence, bool>(ShellPresence.new);

/// 壳层作用域：把当前 Tab 与切换回调提供给子树（页面里的 `openXxx` 入口用）。
///
/// 不依赖 Riverpod 的 BuildContext 注入顺序：`openShellTab` 直接拿到回调；
/// 无壳层时返回 false，由调用方回退到 push 页面。
class ShellScope extends InheritedWidget {
  const ShellScope({
    super.key,
    required this.currentTab,
    required this.onSelect,
    required super.child,
  });

  final ShellTab currentTab;
  final ValueChanged<ShellTab> onSelect;

  /// 在 build 中读取（会随 Tab 变化重建）；回调里用 [read]。
  static ShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellScope>();

  /// 在事件回调里读取（不建立依赖）。
  static ShellScope? read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ShellScope>();

  @override
  bool updateShouldNotify(ShellScope oldWidget) =>
      currentTab != oldWidget.currentTab;
}

/// 切到壳层某个 Tab；当前不在壳层里时返回 false（调用方回退 push）。
bool openShellTab(BuildContext context, ShellTab tab) {
  final scope = ShellScope.read(context);
  if (scope == null) return false;
  if (scope.currentTab == tab) return true;
  scope.onSelect(tab);
  return true;
}
