import 'package:material_ui/material_ui.dart';

import '../design_tokens.dart';
import '../icons/unipage_icons.dart';

/// 页面左侧「?」帮助入口：点开当前页的用法说明（`showPageHelp`）。
///
/// R26 起由 `AppPageAppBar` 统一放进 AppBar 左侧：根页单独占 leading；二级页
/// 排在返回键右侧（返回键在最左）。`?` 移到左侧后，首页/课表右侧动作计数
/// 契约由 Mochi 顶栏重排（见 2B 授权清单 D 组）。
///
/// Mochi 视觉：36dp 圆形卡底按钮 + `?` 图标；**48×48 热区**、Tooltip（「怎么用」）
/// 与读屏语义；默认 Key 仍为 `app-help-button`。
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
    final mochi = AppThemeTokens.of(context).mochi;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: InkResponse(
          onTap: onPressed,
          radius: 24,
          child: SizedBox(
            width: AppSizes.touchTarget,
            height: AppSizes.touchTarget,
            child: Center(
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: mochi.card,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  UnipageIcons.help,
                  size: 20,
                  color: mochi.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
