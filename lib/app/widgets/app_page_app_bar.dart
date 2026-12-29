import 'package:material_ui/material_ui.dart';

import '../../features/help/help_content.dart';
import '../../features/help/help_sheet.dart';
import '../design_tokens.dart';
import '../icons/unipage_icons.dart';
import 'app_help_button.dart';

/// 有帮助入口页面的统一 AppBar（Mochi）：`?` 固定在左侧，操作仍在右侧。
///
/// - 根页 / 直接 pump 为 `home` 的页面（`ModalRoute.canPop != true`）：不画返回键，
///   `leading` 只放 [AppHelpButton]（`leadingWidth = 56`），`?` 在左上；
/// - 二级页（当前路由可 pop）：`leading` 放「返回键 + `?`」并排（`leadingWidth = 96`），
///   返回键在最左、`?` 紧随其右，两键各 48×48 热区；
/// - `actions` 原样放右侧，不再包含 `?`；Mochi 顶栏动作（胶囊/圆按钮）自带 48dp
///   热区，`actions` 之间由页面自行留 4–6dp 间距。
///
/// 返回键用 [IconButton] + `UnipageIcons.chevronLeft`（不用 Material `Icons.*`）；
/// tooltip 取 [MaterialLocalizations.backButtonTooltip]（测试英文环境 `Back`，
/// 正式中文 App「返回」），点击走 `Navigator.maybePop()`。
class AppPageAppBar extends StatelessWidget implements PreferredSizeWidget {
  const AppPageAppBar({
    super.key,
    required this.title,
    required this.helpPage,
    this.actions = const <Widget>[],
    this.actionsPadding = const EdgeInsets.only(right: 8),
  });

  /// AppBar 标题（通常为 `Text(...)`；根页为城市/品牌，二级页为页名）。
  final Widget title;

  /// 点 `?` 时打开的帮助页（`showPageHelp(context, helpPage)`）。
  final HelpPage helpPage;

  /// 右侧操作按钮（原样渲染；不再含 `?`）。
  final List<Widget> actions;

  /// 右侧动作区外边距（Mochi：右边 8dp 呼吸）。
  final EdgeInsetsGeometry actionsPadding;

  /// 单个 48×48 热区的边长。
  static const double _touchExtent = AppSizes.touchTarget;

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
            icon: const Icon(UnipageIcons.chevronLeft, size: 22),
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
      automaticallyImplyLeading: false,
      title: title,
      titleSpacing: 4,
      actions: actions.isEmpty
          ? const <Widget>[]
          : <Widget>[
              Padding(
                padding: actionsPadding,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < actions.length; i++) ...[
                      if (i > 0) const SizedBox(width: 4),
                      actions[i],
                    ],
                  ],
                ),
              ),
            ],
    );
  }
}
