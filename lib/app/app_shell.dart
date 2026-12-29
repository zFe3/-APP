import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/fitting/fitting_overview_page.dart';
import '../features/guide/guide_anchors.dart';
import '../features/guide/guide_controller.dart';
import '../features/home/home_page.dart';
import '../features/settings/settings_page.dart';
import '../features/timetable/timetable_page.dart';
import '../features/todo/todo_page.dart';
import 'icons/unipage_icons.dart';
import 'shell_tab.dart';
import 'widgets/app_widgets.dart';

/// R28 阶段二 2B：五 Tab 壳层（今天 / 试衣间 / 课表 / 待办 / 设置）。
///
/// - `IndexedStack` + 首次访问才构建（访问过的 Tab 保留滚动/输入/状态）；
/// - 底栏 = `MochiBottomNav`（32dp 外框 + 同心选中胶囊 + raised 双层柔影）；
/// - 根 Tab 返回键：非「今天」→ 回今天；「今天」→ 交系统（退出 App）；引导激活
///   期间吞掉返回（由 `QuickStartGuideHost.didPopRoute` 兜底）；
/// - 每个 Tab 页各自是带 `AppPageAppBar` 的 Scaffold（`?` 在左上）；
/// - 引导宿主通过 `shellTabProvider` 切 Tab（有壳层时不再 push 课表路由）。
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  /// 已访问过的 Tab（首次访问才构建，之后保活）。
  final Set<ShellTab> _visited = <ShellTab>{ShellTab.today};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(shellAttachedProvider.notifier).update(true);
    });
  }

  @override
  void dispose() {
    // 不在 dispose 里改 provider（Riverpod 可能已销毁容器）；只在挂载期维护。
    super.dispose();
  }

  Widget _pageFor(ShellTab tab) => switch (tab) {
    ShellTab.today => const HomePage(),
    ShellTab.fitting => const FittingOverviewPage(),
    ShellTab.timetable => const TimetablePage(),
    ShellTab.todo => const TodoPage(),
    ShellTab.settings => const SettingsPage(),
  };

  @override
  Widget build(BuildContext context) {
    final tab = ref.watch(shellTabProvider);
    final guideActive = ref.watch(guideControllerProvider) != null;
    _visited.add(tab);
    void onSelect(ShellTab next) {
      ref.read(shellTabProvider.notifier).select(next);
    }

    final nav = MochiBottomNav(
      destinations: const [
        MochiNavDestination(
          label: '今天',
          icon: UnipageIcons.home,
          key: ValueKey('shell-tab-today'),
        ),
        MochiNavDestination(
          label: '试衣间',
          icon: UnipageIcons.hanger,
          key: ValueKey('shell-tab-fitting'),
        ),
        MochiNavDestination(
          label: '课表',
          icon: UnipageIcons.calendar,
          key: ValueKey('shell-tab-timetable'),
        ),
        MochiNavDestination(
          label: '待办',
          icon: UnipageIcons.tasks,
          key: ValueKey('shell-tab-todo'),
        ),
        MochiNavDestination(
          label: '设置',
          icon: UnipageIcons.settings,
          key: ValueKey('shell-tab-settings'),
        ),
      ],
      selectedIndex: tab.index,
      onSelected: (i) => onSelect(ShellTab.values[i]),
    );

    return ShellScope(
      currentTab: tab,
      onSelect: onSelect,
      child: PopScope(
        canPop: tab == ShellTab.today && !guideActive,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          // 引导激活期间：吞掉返回，由引导宿主处理（不切 Tab）。
          if (ref.read(guideControllerProvider) != null) return;
          final current = ref.read(shellTabProvider);
          if (current != ShellTab.today) {
            ref.read(shellTabProvider.notifier).select(ShellTab.today);
          }
        },
        child: Scaffold(
          body: IndexedStack(
            index: tab.index,
            children: [
              for (final t in ShellTab.values)
                _visited.contains(t) ? _pageFor(t) : const SizedBox.shrink(),
            ],
          ),
          bottomNavigationBar: GuideAnchor(
            id: GuideAnchorIds.shellBottomNav,
            child: nav,
          ),
        ),
      ),
    );
  }
}
