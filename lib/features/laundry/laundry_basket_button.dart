import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../app/icons/phosphor_icons.dart';

import '../../app/design_tokens.dart';
import '../../app/providers.dart';
import '../../app/widgets/app_widgets.dart';
import '../../domain/laundry.dart';
import 'laundry_page.dart';

/// 首页穿搭推荐旁的脏衣篓入口：点击进脏衣篓，也可把今日穿搭里的部件拖进来。
///
/// 拖拽经过时只做 120ms 颜色/描边过渡（不改几何位置，拖拽落点中心保持稳定）；
/// 待洗件数用 danger 实心角标，数字变化走 `AppStateChange` 轻量淡入缩放。
class LaundryBasketButton extends ConsumerWidget {
  const LaundryBasketButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(laundryProvider).value ?? const <LaundryItem>[];
    final count = items.length;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sem = AppSemanticColors.of(context);

    return DragTarget<LaundryRef>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (details) {
        _acceptDrop(context, ref, details.data);
      },
      builder: (context, candidates, rejected) {
        final active = candidates.isNotEmpty;
        // B 暖签名：脏衣篓是暖色入口（默认 secondaryContainer；拖入高亮用 secondary 实底）。
        final fg = active ? scheme.onSecondary : scheme.onSecondaryContainer;
        final bg = active
            ? scheme.secondary
            : scheme.secondaryContainer;
        final borderColor =
            active ? scheme.secondary : scheme.outlineVariant;
        return Tooltip(
          message: count == 0 ? '脏衣篓' : '脏衣篓（$count 件）',
          child: AnimatedContainer(
            duration: AppMotion.press,
            curve: AppMotion.easeOut,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: AppThemeTokens.of(context).radii.pillAll,
              // 描边宽度固定为 1：高亮只变色，不改外框几何（拖拽落点中心不漂移）。
              border: Border.all(color: borderColor, width: 1),
            ),
            child: Material(
              color: Colors.transparent,
              shape: const StadiumBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: const Key('laundry-basket-button'),
                onTap: () => _openPage(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 32,
                        height: 28,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned(
                              left: 0,
                              bottom: 2,
                              child: Icon(
                                PhosphorRegular.basket,
                                size: 22,
                                color: fg,
                              ),
                            ),
                            if (count > 0)
                              Positioned(
                                right: 0,
                                top: 0,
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
                      const SizedBox(width: 8),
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
