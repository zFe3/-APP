import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/design_tokens.dart';
import '../../app/icons/unipage_icons.dart';
import '../../app/providers.dart';
import '../../app/widgets/app_widgets.dart';
import '../../domain/laundry.dart';
import 'laundry_page.dart';

/// 穿搭推荐旁的脏衣篓入口（Mochi 皮肤）：点击进脏衣篓，也可把今日穿搭里的
/// 部件拖进来（拖拽/落库/角标/提示行为原样保留）。
///
/// 视觉：暖橙软胶囊 + 28dp 橙色图标块（`UnipageIcons.laundryBasket`）+ 文案；
/// 拖拽经过时只换底色/图标块色调（不改几何，落点中心稳定）；待洗件数用
/// danger 实心角标，数字变化走 `AppStateChange` 轻量淡入缩放。
class LaundryBasketButton extends ConsumerWidget {
  const LaundryBasketButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(laundryProvider).value ?? const <LaundryItem>[];
    final count = items.length;
    final theme = Theme.of(context);
    final tokens = AppThemeTokens.of(context);
    final mochi = tokens.mochi;
    final scheme = theme.colorScheme;
    final sem = tokens.semantic;
    final isDark = theme.brightness == Brightness.dark;

    return DragTarget<LaundryRef>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (details) {
        _acceptDrop(context, ref, details.data);
      },
      builder: (context, candidates, rejected) {
        final active = candidates.isNotEmpty;
        // 暖橙软胶囊 = 脏衣篓入口；拖入高亮换主容器底 + 蓝块。
        final fg = active
            ? (isDark ? mochi.primaryText : mochi.primary2)
            : mochi.orangeInk;
        final bg = active ? mochi.primaryContainer : mochi.orangeSoft;
        return Tooltip(
          message: count == 0 ? '脏衣篓' : '脏衣篓（$count 件）',
          child: SizedBox(
            height: AppSizes.touchTarget,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                key: const Key('laundry-basket-button'),
                onTap: () => _openPage(context),
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: Center(
                  widthFactor: 1,
                  child: AnimatedContainer(
                    duration: AppMotion.press,
                    curve: AppMotion.easeOut,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: AppSizes.iconBlock,
                          height: AppSizes.iconBlock,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              MochiIconBlock(
                                icon: UnipageIcons.laundryBasket,
                                tone: active
                                    ? MochiIconTone.blue
                                    : MochiIconTone.orange,
                              ),
                              if (count > 0)
                                Positioned(
                                  right: -4,
                                  top: -4,
                                  child: AppStateChange(
                                    stateKey: count,
                                    child: Container(
                                      key: const Key('laundry-basket-count'),
                                      constraints: const BoxConstraints(
                                        minWidth: 18,
                                        minHeight: 18,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: sem.danger,
                                        borderRadius: BorderRadius.circular(9),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        count > 99 ? '99+' : '$count',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          height: 1.1,
                                          color: scheme.onError,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          active ? '松手放进脏衣篓' : '脏衣篓',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: fg,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _openPage(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const LaundryPage()));
  }

  Future<void> _acceptDrop(
    BuildContext context,
    WidgetRef ref,
    LaundryRef item,
  ) async {
    try {
      final changed = await ref
          .read(laundryProvider.notifier)
          .sendToLaundry(item);
      if (!context.mounted) return;
      // 真的丢进脏衣篓才给一次中震；已在篓里/已不可穿时只提示不震。
      if (changed > 0) HapticFeedback.mediumImpact();
      AppSnackBar.show(
        context,
        changed == 0 ? '${item.name} 已经不在可穿衣柜里' : '${item.name} 已放进脏衣篓（清洗中）',
      );
    } catch (_) {
      if (!context.mounted) return;
      AppSnackBar.show(context, '放进脏衣篓失败，请再试一次', tone: AppSnackTone.danger);
    }
  }
}
