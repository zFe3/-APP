import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../domain/laundry.dart';
import 'laundry_page.dart';

/// 首页穿搭推荐旁的脏衣篓入口：点击进脏衣篓，也可把今日穿搭里的部件拖进来。
class LaundryBasketButton extends ConsumerWidget {
  const LaundryBasketButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(laundryProvider).value ?? const <LaundryItem>[];
    final count = items.length;
    final theme = Theme.of(context);

    return DragTarget<LaundryRef>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (details) {
        _acceptDrop(context, ref, details.data);
      },
      builder: (context, candidates, rejected) {
        final active = candidates.isNotEmpty;
        final fg = active
            ? theme.colorScheme.onPrimaryContainer
            : theme.colorScheme.onSurfaceVariant;
        return Tooltip(
          message: count == 0 ? '脏衣篓' : '脏衣篓（$count 件）',
          child: Material(
            color: active
                ? theme.colorScheme.primaryContainer
                : theme.colorScheme.surfaceContainerHighest,
            shape: StadiumBorder(
              side: BorderSide(
                color: active
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outlineVariant,
                width: active ? 2 : 1,
              ),
            ),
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
                              Icons.shopping_basket_outlined,
                              size: 22,
                              color: fg,
                            ),
                          ),
                          if (count > 0)
                            Positioned(
                              right: 0,
                              top: 0,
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
                                  color: theme.colorScheme.error,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  count > 99 ? '99+' : '$count',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    height: 1.1,
                                    color: theme.colorScheme.onError,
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
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final changed = await ref
          .read(laundryProvider.notifier)
          .sendToLaundry(item);
      messenger?.showSnackBar(
        SnackBar(
          content: Text(
            changed == 0
                ? '${item.name} 已经不在可穿衣柜里'
                : '${item.name} 已放进脏衣篓（清洗中）',
          ),
        ),
      );
    } catch (_) {
      messenger?.showSnackBar(const SnackBar(content: Text('放进脏衣篓失败，请再试一次')));
    }
  }
}
