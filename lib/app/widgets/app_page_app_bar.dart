import 'package:material_ui/material_ui.dart';

import '../../features/help/help_content.dart';
import '../../features/help/help_sheet.dart';
import '../design_tokens.dart';
import '../icons/phosphor_icons.dart';
import 'app_help_button.dart';

/// 7 个有帮助入口页面的统一 AppBar（R26 W3）：`?` 固定在左侧，操作仍在右侧。
///
/// - 根页 / 直接 pump 为 `home` 的页面（`ModalRoute.canPop != true`）：不画返回键，
///   `leading` 只放 [AppHelpButton]（`leadingWidth = 56`），因此既有「首页 4 个、
///   课表 2 个 `IconButton`」的计数契约不变；
/// - 二级页（当前路由可 pop）：`leading` 放「返回键 + `?`」并排（`leadingWidth = 96`），
///   返回键在最左、`?` 紧随其右，两键各 48×48 热区；返回键与 `?` 都在 AppBar 左侧；
/// - `actions` 原样放右侧，不再包含 `?`。
///
/// 返回键用 [IconButton] + [PhosphorRegular.arrowLeft]（刻意不用 `BackButton`，
/// 避免引入 Material `Icons.*`）；tooltip 取 [MaterialLocalizations.backButtonTooltip]：
/// 默认英文测试环境是 `Back`（`tester.pageBack()` 仍可用），正式中文 App 是「返回」。
/// 点击走 `Navigator.maybePop()`，与系统返回 / 默认返回键行为一致。
class AppPageAppBar extends StatelessWidget implements PreferredSizeWidget {
  const AppPageAppBar({
    super.key,
    required this.title,
    required this.helpPage,
    this.actions = const <Widget>[],
  });

  /// AppBar 标题（通常为 `Text(...)`）。
  final Widget title;

  /// 点 `?` 时打开的帮助页（`showPageHelp(context, helpPage)`）。
  final HelpPage helpPage;

  /// 右侧操作按钮（原样渲染；不再含 `?`）。
  final List<Widget> actions;

  /// 单个 48×48 热区的边长。
  static const double _touchExtent = 48;

  /// 根页只有 `?`：沿用 AppBar 默认 leading 宽度 56。
  static const double _rootLeadingWidth = 56;

  /// 二级页 = 返回键 + `?`：48 + 48。
  static const double _nestedLeadingWidth = _touchExtent * 2;

  @override
  Size get preferredSize => const Size.fromHeight(AppSizes.appBarHeight);

  @override
  Widget build(BuildContext context) {
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    final helpButton = AppHelpButton(
      onPressed: () => showPageHelp(context, helpPage),
    );

    final Widget leading;
    final double leadingWidth;
    if (canPop) {
      leading = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: const ValueKey('app-page-back'),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(PhosphorRegular.arrowLeft),
          ),
          helpButton,
        ],
      );
      leadingWidth = _nestedLeadingWidth;
    } else {
      leading = helpButton;
      leadingWidth = _rootLeadingWidth;
    }

    return AppBar(
      leading: leading,
      leadingWidth: leadingWidth,
      // 已显式给 leading（根页也要放 `?`），关掉自动返回键推断。
      automaticallyImplyLeading: false,
      title: title,
      actions: actions,
    );
  }
}
