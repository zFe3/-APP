import 'package:material_ui/material_ui.dart';

import '../design_tokens.dart';

/// 底栏一项的数据：标签 + 图标 + 稳定 Key。
class MochiNavDestination {
  const MochiNavDestination({
    required this.label,
    required this.icon,
    required this.key,
  });

  final String label;
  final IconData icon;

  /// 稳定 Key（`shell-tab-today` / `shell-tab-fitting` / `shell-tab-timetable` /
  /// `shell-tab-todo` / `shell-tab-settings`）。
  final Key key;
}

/// Mochi 底栏：全宽贴底、白色/暗卡底、32dp 上圆角、raised 双层柔影
/// （[MochiColors.navShadow]）；每项 20dp 图标 + 10.5dp 标签，选中态为
/// 58×32 的同心胶囊（主容器底 + 主色图标/文字），热区 = 整项（≥ 64×56）。
class MochiBottomNav extends StatelessWidget {
  const MochiBottomNav({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<MochiNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final mochi = tokens.mochi;
    final selectedFg = Theme.of(context).brightness == Brightness.dark
        ? mochi.primaryText
        : mochi.primary;
    return Container(
      decoration: BoxDecoration(
        color: mochi.navBg,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppSizes.navOuterRadius),
        ),
        boxShadow: mochi.navShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppSizes.navOuterRadius),
        ),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: AppSizes.navHeight,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(
                children: [
                  for (var i = 0; i < destinations.length; i++)
                    Expanded(
                      child: _MochiNavItem(
                        destination: destinations[i],
                        selected: i == selectedIndex,
                        selectedFg: selectedFg,
                        onTap: () => onSelected(i),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MochiNavItem extends StatelessWidget {
  const _MochiNavItem({
    required this.destination,
    required this.selected,
    required this.selectedFg,
    required this.onTap,
  });

  final MochiNavDestination destination;
  final bool selected;
  final Color selectedFg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    final fg = selected ? selectedFg : mochi.ink2;
    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      child: InkWell(
        key: destination.key,
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: AppMotion.fade(context, AppMotion.base),
              width: AppSizes.navCapsuleWidth,
              height: AppSizes.navCapsuleHeight,
              decoration: BoxDecoration(
                color: selected ? mochi.primaryContainer : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              alignment: Alignment.center,
              child: Icon(destination.icon, size: 20, color: fg),
            ),
            const SizedBox(height: 2),
            Text(
              destination.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: fg,
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
