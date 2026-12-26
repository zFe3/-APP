import 'package:material_ui/material_ui.dart';
import '../icons/phosphor_icons.dart';

/// 页面左侧「?」帮助入口：点开当前页的用法说明（`showPageHelp`）。
///
/// R26 起由 `AppPageAppBar` 统一放进 AppBar 左侧：根页单独占 leading；二级页排在
/// 返回键右侧（返回键在最左）。`?` 移到左侧后，首页右侧仍恰 4 个、课表右侧仍恰
/// 2 个 `IconButton`——帮助入口仍不用 `IconButton`，既有 R20 壳层计数契约不变。
/// 仍保持 48×48 触控热区、Tooltip（「怎么用」）与读屏语义。
class AppHelpButton extends StatelessWidget {
  const AppHelpButton({
    super.key = const ValueKey('app-help-button'),
    required this.onPressed,
    this.tooltip = '怎么用',
  });

  final VoidCallback onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: InkResponse(
          onTap: onPressed,
          radius: 24,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(
              PhosphorRegular.question,
              size: 22,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
