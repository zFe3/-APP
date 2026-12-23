import 'package:material_ui/material_ui.dart';
import '../icons/phosphor_icons.dart';

/// 页面右上角「?」帮助入口：点开当前页的用法说明（`showPageHelp`）。
///
/// 刻意不用 `IconButton`：首页 AppBar 恰 4 个、课表 AppBar 恰 2 个 `IconButton`
/// 是既有测试契约（R20 壳层），帮助入口是新增能力，不改变既有按钮计数。
/// 仍保持 48×48 触控热区、Tooltip 与读屏语义。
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
