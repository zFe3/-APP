import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/constants/enums.dart';
import '../../domain/laundry.dart';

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
      appBar: AppBar(title: const Text('脏衣篓')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('读取失败：${e.runtimeType}')),
        data: (items) => items.isEmpty
            ? const _EmptyBasket()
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
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      await action();
      if (!mounted) return;
      if (success != null) {
        messenger?.hideCurrentSnackBar();
        messenger?.showSnackBar(SnackBar(content: Text(success)));
      }
    } catch (_) {
      if (!mounted) return;
      messenger?.hideCurrentSnackBar();
      messenger?.showSnackBar(const SnackBar(content: Text('操作没成功，请再试一次')));
    }
  }

  Future<void> _washAll() async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final count = await ref.read(laundryProvider.notifier).washAll();
      if (!mounted) return;
      messenger?.hideCurrentSnackBar();
      messenger?.showSnackBar(
        SnackBar(
          content: Text(count == 0 ? '没有要洗的衣服' : '已洗完 $count 件，开始晾晒（默认 2 天）'),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      messenger?.hideCurrentSnackBar();
      messenger?.showSnackBar(const SnackBar(content: Text('操作没成功，请再试一次')));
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
        Row(
          children: [
            Expanded(
              child: Text(
                '清洗中 ${cleaning.length} 件 · 晾晒中 ${drying.length} 件',
                style: theme.textTheme.titleSmall,
              ),
            ),
            FilledButton.icon(
              key: const Key('laundry-wash-all'),
              onPressed: cleaning.isEmpty ? null : actions.washAll,
              icon: const Icon(Icons.local_laundry_service_outlined, size: 18),
              label: const Text('洗衣服'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          '「洗衣服」会把清洗中的全部标为已洗完，按默认 2 天晾晒；每件也可单独改天数或状态。',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        _SectionHeader(
          key: const Key('laundry-section-cleaning'),
          icon: Icons.local_laundry_service_outlined,
          title: '清洗中（待洗）',
          count: cleaning.length,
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
        const SizedBox(height: 12),
        _SectionHeader(
          key: const Key('laundry-section-drying'),
          icon: Icons.dry_outlined,
          title: dryingTitle,
          count: drying.length,
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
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

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    super.key,
    required this.icon,
    required this.title,
    required this.count,
  });

  final IconData icon;
  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.primary),
          const SizedBox(width: 6),
          Text(title, style: theme.textTheme.titleSmall),
          const SizedBox(width: 6),
          Text('$count 件', style: theme.textTheme.bodySmall),
        ],
      ),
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
    final type = _typeLabel(item);
    final countdown = cleaning ? '待洗' : item.countdownLabel(now);
    final due = item.dueDate;
    final detail = cleaning
        ? '$type · 待洗'
        : '$type · $countdown${due != null && item.remainingDays(now) > 0 ? "（预计 ${_monthDay(due)} 可穿）" : ""}';

    return Card(
      key: Key('laundry-item-$_id'),
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    item.kind == LaundryKind.shoe
                        ? Icons.do_not_step_outlined
                        : Icons.checkroom,
                    size: 22,
                    color: cleaning
                        ? theme.colorScheme.tertiary
                        : theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.name, style: theme.textTheme.titleSmall),
                      const SizedBox(height: 2),
                      Text(
                        detail,
                        key: Key('laundry-detail-$_id'),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (cleaning)
                  _StagePill(
                    label: '待洗',
                    color: theme.colorScheme.tertiaryContainer,
                    textColor: theme.colorScheme.onTertiaryContainer,
                  )
                else
                  _StagePill(
                    textKey: Key('laundry-countdown-$_id'),
                    label: countdown,
                    color: theme.colorScheme.primaryContainer,
                    textColor: theme.colorScheme.onPrimaryContainer,
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 4,
              runSpacing: 2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: cleaning
                  ? [
                      FilledButton.tonalIcon(
                        key: Key('laundry-wash-one-$_id'),
                        onPressed: () => actions.markDrying(item),
                        icon: const Icon(
                          Icons.local_laundry_service_outlined,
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
                          icon: Icons.timer_outlined,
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
        borderRadius: BorderRadius.circular(8),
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
            Icons.arrow_drop_down,
            size: 18,
            color: theme.colorScheme.primary,
          ),
        ],
      ),
    );
  }
}

class _StagePill extends StatelessWidget {
  const _StagePill({
    required this.label,
    required this.color,
    required this.textColor,
    this.textKey,
  });

  final String label;
  final Color color;
  final Color textColor;
  final Key? textKey;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      label,
      key: textKey,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: textColor,
      ),
    ),
  );
}

class _EmptyBasket extends StatelessWidget {
  const _EmptyBasket();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      key: const Key('laundry-empty'),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.shopping_basket_outlined,
              size: 48,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text('脏衣篓是空的', style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(
              '在首页长按今天穿的衣服拖进篮子，或在衣柜的「更多」里点「放进脏衣篓」。',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.checkroom),
              label: const Text('回首页搭配'),
            ),
          ],
        ),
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
