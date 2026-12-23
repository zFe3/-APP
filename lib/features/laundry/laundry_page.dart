import 'dart:async';
import '../../app/icons/phosphor_icons.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/design_tokens.dart';
import '../../app/providers.dart';
import '../../app/widgets/app_widgets.dart';
import '../../core/constants/enums.dart';
import '../../domain/laundry.dart';
import '../help/help_content.dart';
import '../help/help_sheet.dart';

/// 脏衣篓：两段「清洗中（待洗）」/「晾晒中」；一键洗衣服 + 每件单独操作。
class LaundryPage extends ConsumerStatefulWidget {
  const LaundryPage({super.key});

  @override
  ConsumerState<LaundryPage> createState() => _LaundryPageState();
}

class _LaundryPageState extends ConsumerState<LaundryPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_settleOnOpen());
    });
  }

  /// 打开脏衣篓时先结算到期项（按天）；同时刷新首页/衣柜缓存。
  Future<void> _settleOnOpen() async {
    try {
      await ref.read(laundryProvider.notifier).reload();
    } catch (e) {
      debugPrint('[R16] laundry settle on open failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(laundryProvider);
    final now = ref.watch(laundryClockProvider)();
    return Scaffold(
      appBar: AppBar(
        title: const Text('脏衣篓'),
        actions: [
          AppHelpButton(
            key: const ValueKey('app-help-button'),
            onPressed: () => showPageHelp(context, HelpPage.laundry),
          ),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('读取失败：${e.runtimeType}')),
        data: (items) => items.isEmpty
            ? const _EmptyBasketPage()
            : _BasketList(items: items, now: now, actions: _actions),
      ),
    );
  }

  _LaundryActions get _actions => _LaundryActions(
    washAll: _washAll,
    markDrying: _markDrying,
    markWashing: _markWashing,
    markAvailable: _markAvailable,
    setDryDays: _setDryDays,
  );

  Future<void> _run(Future<void> Function() action, {String? success}) async {
    try {
      await action();
      if (!mounted) return;
      if (success != null) {
        AppSnackBar.show(
          context,
          success,
          tone: AppSnackTone.success,
          replaceCurrent: true,
        );
      }
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.show(
        context,
        '操作没成功，请再试一次',
        tone: AppSnackTone.danger,
        replaceCurrent: true,
      );
    }
  }

  Future<void> _washAll() async {
    try {
      final count = await ref.read(laundryProvider.notifier).washAll();
      if (!mounted) return;
      AppSnackBar.show(
        context,
        count == 0 ? '没有要洗的衣服' : '已洗完 $count 件，开始晾晒（默认 2 天）',
        tone: count == 0 ? AppSnackTone.neutral : AppSnackTone.success,
        replaceCurrent: true,
      );
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.show(
        context,
        '操作没成功，请再试一次',
        tone: AppSnackTone.danger,
        replaceCurrent: true,
      );
    }
  }

  Future<void> _markDrying(LaundryItem item) => _run(
    () => ref.read(laundryProvider.notifier).markDrying(item.ref),
    success: '「${item.name}」已洗完，开始晾晒（默认 2 天）',
  );

  Future<void> _markWashing(LaundryItem item) => _run(
    () => ref.read(laundryProvider.notifier).markWashing(item.ref),
    success: '「${item.name}」改回清洗中',
  );

  Future<void> _markAvailable(LaundryItem item) => _run(
    () => ref.read(laundryProvider.notifier).markAvailable(item.ref),
    success: '「${item.name}」已可穿，放回衣柜',
  );

  Future<void> _setDryDays(LaundryItem item, int days) => _run(
    () => ref.read(laundryProvider.notifier).setDryDays(item.ref, days),
    success: '「${item.name}」晾干天数改为 $days 天',
  );
}

class _LaundryActions {
  const _LaundryActions({
    required this.washAll,
    required this.markDrying,
    required this.markWashing,
    required this.markAvailable,
    required this.setDryDays,
  });

  final Future<void> Function() washAll;
  final Future<void> Function(LaundryItem item) markDrying;
  final Future<void> Function(LaundryItem item) markWashing;
  final Future<void> Function(LaundryItem item) markAvailable;
  final Future<void> Function(LaundryItem item, int days) setDryDays;
}

class _BasketList extends StatelessWidget {
  const _BasketList({
    required this.items,
    required this.now,
    required this.actions,
  });

  final List<LaundryItem> items;
  final DateTime now;
  final _LaundryActions actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cleaning = items.where((i) => i.isCleaning).toList()
      ..sort((a, b) {
        final k = a.kind.index.compareTo(b.kind.index);
        return k != 0 ? k : a.id.compareTo(b.id);
      });
    final drying = items.where((i) => i.isDrying).toList()
      ..sort((a, b) {
        final r = a.remainingDays(now).compareTo(b.remainingDays(now));
        if (r != 0) return r;
        final d = a.dueDate!.compareTo(b.dueDate!);
        if (d != 0) return d;
        final k = a.kind.index.compareTo(b.kind.index);
        return k != 0 ? k : a.id.compareTo(b.id);
      });
    final dryingTitle = _dryingTitle(drying, now);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        _BasketSummary(
          cleaningCount: cleaning.length,
          dryingCount: drying.length,
          onWashAll: cleaning.isEmpty ? null : actions.washAll,
        ),
        const SizedBox(height: 6),
        Text(
          '「洗衣服」会把清洗中的全部标为已洗完，按默认 2 天晾晒；每件也可单独改天数或状态。',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SectionHeader(
          key: const Key('laundry-section-cleaning'),
          leading: Icon(
            PhosphorRegular.washingMachine,
            size: 18,
            color: theme.colorScheme.primary,
          ),
          title: '清洗中（待洗）',
          trailing: AppBadge(
            label: '${cleaning.length} 件',
            tone: AppBadgeTone.outline,
          ),
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        ),
        if (cleaning.isEmpty)
          _EmptySection(text: '没有待洗的衣服')
        else
          for (final item in cleaning)
            _LaundryTile(
              item: item,
              now: now,
              cleaning: true,
              actions: actions,
            ),
        const SizedBox(height: AppSpacing.md),
        SectionHeader(
          key: const Key('laundry-section-drying'),
          leading: Icon(
            PhosphorRegular.wind,
            size: 18,
            color: theme.colorScheme.primary,
          ),
          title: dryingTitle,
          trailing: AppBadge(
            label: '${drying.length} 件',
            tone: AppBadgeTone.outline,
          ),
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Text(
            '每件显示「还剩 N 天 / 今天可穿」，到期自动回到可穿。',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        if (drying.isEmpty)
          _EmptySection(text: '没有正在晾的衣服')
        else
          for (final item in drying)
            _LaundryTile(
              item: item,
              now: now,
              cleaning: false,
              actions: actions,
            ),
      ],
    );
  }

  /// 晾晒中若倒计时一致，标题直接写「还剩 N 天」；不一致时按件显示。
  static String _dryingTitle(List<LaundryItem> drying, DateTime now) {
    if (drying.isEmpty) return '晾晒中';
    final remaining = drying.map((i) => i.remainingDays(now)).toSet().toList();
    if (remaining.length != 1) return '晾晒中（按件倒计时）';
    final n = remaining.single;
    return n == 0 ? '晾晒中（今天可穿）' : '晾晒中（还剩 $n 天）';
  }
}

/// 顶部摘要行：清洗中/晾晒中件数 + 一键「洗衣服」（无待洗件时禁用）。
///
/// 列表态与空态共用同一行，保证 `laundry-wash-all` 始终存在且类型/位置稳定。
class _BasketSummary extends StatelessWidget {
  const _BasketSummary({
    required this.cleaningCount,
    required this.dryingCount,
    required this.onWashAll,
  });

  final int cleaningCount;
  final int dryingCount;
  final VoidCallback? onWashAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            '清洗中 $cleaningCount 件 · 晾晒中 $dryingCount 件',
            style: theme.textTheme.titleSmall,
          ),
        ),
        PressScale(
          child: FilledButton.icon(
            key: const Key('laundry-wash-all'),
            onPressed: onWashAll,
            icon: const Icon(PhosphorRegular.washingMachine, size: 18),
            label: const Text('洗衣服'),
          ),
        ),
      ],
    );
  }
}

/// 空脏衣篓：顶部摘要行保留（「洗衣服」禁用），下方整页空态居中。
class _EmptyBasketPage extends StatelessWidget {
  const _EmptyBasketPage();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.md,
            AppSpacing.page,
            0,
          ),
          child: const _BasketSummary(
            cleaningCount: 0,
            dryingCount: 0,
            onWashAll: null,
          ),
        ),
        const Expanded(child: _EmptyBasket()),
      ],
    );
  }
}

class _EmptySection extends StatelessWidget {
  const _EmptySection({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(
      text,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
  );
}

class _LaundryTile extends StatelessWidget {
  const _LaundryTile({
    required this.item,
    required this.now,
    required this.cleaning,
    required this.actions,
  });

  final LaundryItem item;
  final DateTime now;
  final bool cleaning;
  final _LaundryActions actions;

  String get _id => '${item.kind.name}-${item.id}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sem = AppSemanticColors.of(context);
    final type = _typeLabel(item);
    final countdown = cleaning ? '待洗' : item.countdownLabel(now);
    final due = item.dueDate;
    final detail = cleaning
        ? '$type · 待洗'
        : '$type · $countdown${due != null && item.remainingDays(now) > 0 ? "（预计 ${_monthDay(due)} 可穿）" : ""}';
    final (iconBg, iconFg) = cleaning
        ? (sem.dangerContainer, sem.onDangerContainer)
        : (scheme.primaryContainer, scheme.onPrimaryContainer);

    return AppCard(
      key: Key('laundry-item-$_id'),
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: AppThemeTokens.of(context).radii.mdAll,
                ),
                alignment: Alignment.center,
                child: Icon(
                  item.kind == LaundryKind.shoe
                      ? PhosphorRegular.sneaker
                      : PhosphorRegular.coatHanger,
                  size: 20,
                  color: iconFg,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: theme.textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      key: Key('laundry-detail-$_id'),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              if (cleaning)
                const AppBadge(
                  label: '待洗',
                  tone: AppBadgeTone.danger,
                  filled: true,
                )
              else
                AppBadge(
                  label: countdown,
                  tone: AppBadgeTone.brand,
                  labelKey: Key('laundry-countdown-$_id'),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: cleaning
                ? [
                    FilledButton.tonalIcon(
                      key: Key('laundry-wash-one-$_id'),
                      onPressed: () => actions.markDrying(item),
                      icon: const Icon(
                        PhosphorRegular.washingMachine,
                        size: 16,
                      ),
                      label: const Text('已洗完'),
                      style: _compactFilledStyle,
                    ),
                    TextButton(
                      key: Key('laundry-mark-available-$_id'),
                      onPressed: () => actions.markAvailable(item),
                      style: _compactButtonStyle,
                      child: const Text('已可穿'),
                    ),
                  ]
                : [
                    PopupMenuButton<int>(
                      key: Key('laundry-days-$_id'),
                      tooltip: '改晾干天数',
                      onSelected: (days) => actions.setDryDays(item, days),
                      itemBuilder: (_) => [
                        for (var d = kMinDryDays; d <= kMaxDryDays; d++)
                          PopupMenuItem<int>(
                            key: Key('laundry-days-option-$d'),
                            value: d,
                            child: Text(
                              d == effectiveDryDays(item.dryDays)
                                  ? '$d 天（当前）'
                                  : '$d 天',
                            ),
                          ),
                      ],
                      child: _ActionPill(
                        icon: PhosphorRegular.timer,
                        label: '晾 ${effectiveDryDays(item.dryDays)} 天',
                      ),
                    ),
                    TextButton(
                      key: Key('laundry-to-washing-$_id'),
                      onPressed: () => actions.markWashing(item),
                      style: _compactButtonStyle,
                      child: const Text('改回清洗中'),
                    ),
                    TextButton(
                      key: Key('laundry-mark-available-$_id'),
                      onPressed: () => actions.markAvailable(item),
                      style: _compactButtonStyle,
                      child: const Text('已可穿'),
                    ),
                  ],
          ),
        ],
      ),
    );
  }
}

final ButtonStyle _compactButtonStyle = TextButton.styleFrom(
  visualDensity: VisualDensity.compact,
  padding: const EdgeInsets.symmetric(horizontal: 8),
  minimumSize: const Size(0, 34),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
);

final ButtonStyle _compactFilledStyle = FilledButton.styleFrom(
  visualDensity: VisualDensity.compact,
  padding: const EdgeInsets.symmetric(horizontal: 10),
  minimumSize: const Size(0, 34),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
);

class _ActionPill extends StatelessWidget {
  const _ActionPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: AppThemeTokens.of(context).radii.smAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: theme.colorScheme.primary),
          const SizedBox(width: 4),
          Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
          Icon(
            PhosphorRegular.caretDown,
            size: 18,
            color: theme.colorScheme.primary,
          ),
        ],
      ),
    );
  }
}

class _EmptyBasket extends StatelessWidget {
  const _EmptyBasket();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: EmptyState(
        key: const Key('laundry-empty'),
        icon: PhosphorRegular.basket,
        title: '脏衣篓是空的',
        message: '在首页长按今天穿的衣服拖进篮子，或在衣柜的「更多」里点「放进脏衣篓」。',
        nextHint: '在首页长按今天穿的衣服，拖进脏衣篓；锁定后拖进去只标「待洗」。',
        actionLabel: '回首页搭配',
        actionIcon: PhosphorRegular.tShirt,
        onAction: () => Navigator.of(context).maybePop(),
      ),
    );
  }
}

String _typeLabel(LaundryItem item) {
  if (item.kind == LaundryKind.shoe) {
    return '鞋 · ${_shoeCategoryLabel(item.shoeCategory)}';
  }
  return _roleLabel(item.layerRole);
}

String _roleLabel(LayerRole? role) => switch (role) {
  LayerRole.base => '内搭 / 连体衣',
  LayerRole.insulation => '羽绒 / 棉服',
  LayerRole.shell => '冲锋衣 / 风衣',
  LayerRole.outerLight => '薄外套 / 抓绒',
  LayerRole.bottom => '裤子',
  LayerRole.bottomInner => '秋裤',
  LayerRole.accessory => '配件',
  null => '衣物',
};

String _shoeCategoryLabel(ShoeCategory? c) => switch (c) {
  ShoeCategory.sneaker => '运动鞋',
  ShoeCategory.running => '跑鞋',
  ShoeCategory.basketball => '篮球鞋',
  ShoeCategory.canvas => '帆布鞋',
  ShoeCategory.leather => '皮鞋',
  ShoeCategory.boot => '靴子',
  ShoeCategory.rainBoot => '雨靴',
  ShoeCategory.sandal => '凉鞋',
  ShoeCategory.slipper => '拖鞋',
  ShoeCategory.other => '其他',
  null => '鞋',
};

String _monthDay(DateTime d) =>
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
