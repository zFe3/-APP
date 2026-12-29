import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/design_tokens.dart';
import '../../app/icons/unipage_icons.dart';
import '../../app/providers.dart';
import '../../app/widgets/app_widgets.dart';
import '../../core/constants/enums.dart';
import '../../domain/laundry.dart';
import '../help/help_content.dart';

/// 脏衣篓：两段「清洗中（待洗）」/「晾晒中」；一键洗衣服 + 每件单独操作。
///
/// R28 2B（Mochi）：顶部摘要卡 + 两段 `SectionHeader`（28dp 图标块）+ 分组卡
/// `MochiListSection` 行（图标块 + 名称/明细 + 徽标 + 胶囊动作）；空态/错误态
/// 走 Mochi；状态机/落库/文案口径/全部 Key 不变。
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
      appBar: AppPageAppBar(
        title: const Text('脏衣篓'),
        helpPage: HelpPage.laundry,
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: SingleChildScrollView(
            child: MochiErrorState(
              key: const Key('laundry-error'),
              title: '脏衣篓读取失败',
              message: '读取失败：${e.runtimeType}',
              onRetry: () => ref.invalidate(laundryProvider),
            ),
          ),
        ),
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
    final mochi = AppThemeTokens.of(context).mochi;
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
    final hintStyle = theme.textTheme.bodySmall?.copyWith(
      color: mochi.ink2,
      height: 1.45,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.md,
        AppSpacing.page,
        32,
      ),
      children: [
        _BasketSummary(
          cleaningCount: cleaning.length,
          dryingCount: drying.length,
          onWashAll: cleaning.isEmpty ? null : actions.washAll,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          '「洗衣服」会把清洗中的全部标为已洗完，按默认 2 天晾晒；每件也可单独改天数或状态。',
          style: hintStyle,
        ),
        const SizedBox(height: AppSpacing.lg),
        SectionHeader(
          key: const Key('laundry-section-cleaning'),
          leading: const MochiIconBlock(
            icon: UnipageIcons.washingMachine,
            tone: MochiIconTone.redSoft,
          ),
          title: '清洗中（待洗）',
          trailing: AppBadge(
            label: '${cleaning.length} 件',
            tone: AppBadgeTone.outline,
          ),
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        ),
        if (cleaning.isEmpty)
          const _EmptySection(text: '没有待洗的衣服')
        else
          MochiListSection(
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            children: [
              for (final item in cleaning)
                _LaundryTile(
                  item: item,
                  now: now,
                  cleaning: true,
                  actions: actions,
                ),
            ],
          ),
        const SizedBox(height: AppSpacing.md),
        SectionHeader(
          key: const Key('laundry-section-drying'),
          leading: const MochiIconBlock(
            icon: UnipageIcons.wind,
            tone: MochiIconTone.blueSoft,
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
            style: hintStyle,
          ),
        ),
        if (drying.isEmpty)
          const _EmptySection(text: '没有正在晾的衣服')
        else
          MochiListSection(
            children: [
              for (final item in drying)
                _LaundryTile(
                  item: item,
                  now: now,
                  cleaning: false,
                  actions: actions,
                ),
            ],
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

/// 顶部摘要卡：清洗中/晾晒中件数 + 一键「洗衣服」（无待洗件时禁用）。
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
    final mochi = AppThemeTokens.of(context).mochi;
    return MochiGroupCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md + 2,
        AppSpacing.sm,
        AppSpacing.sm + 2,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '清洗中 $cleaningCount 件 · 晾晒中 $dryingCount 件',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: mochi.ink,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          PressScale(
            child: FilledButton.icon(
              key: const Key('laundry-wash-all'),
              onPressed: onWashAll,
              icon: const Icon(UnipageIcons.washingMachine, size: 16),
              label: const Text('洗衣服'),
            ),
          ),
        ],
      ),
    );
  }
}

/// 空脏衣篓：顶部摘要卡保留（「洗衣服」禁用），下方整页空态居中。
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
  Widget build(BuildContext context) => MochiNotice(
    text: text,
    tone: MochiNoticeTone.neutral,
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
    final mochi = AppThemeTokens.of(context).mochi;
    final type = _typeLabel(item);
    final countdown = cleaning ? '待洗' : item.countdownLabel(now);
    final due = item.dueDate;
    final detail = cleaning
        ? '$type · 待洗'
        : '$type · $countdown${due != null && item.remainingDays(now) > 0 ? "（预计 ${_monthDay(due)} 可穿）" : ""}';

    return Padding(
      key: Key('laundry-item-$_id'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md + 2,
        AppSpacing.sm + 2,
        AppSpacing.md + 2,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MochiIconBlock(
                icon: cleaning
                    ? UnipageIcons.washingMachine
                    : UnipageIcons.wind,
                tone: cleaning
                    ? MochiIconTone.redSoft
                    : MochiIconTone.blueSoft,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: mochi.ink,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      key: Key('laundry-detail-$_id'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: mochi.ink2,
                      ),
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
          const SizedBox(height: 2),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: 0,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: cleaning
                ? [
                    MochiPillButton(
                      key: Key('laundry-wash-one-$_id'),
                      label: '已洗完',
                      icon: UnipageIcons.washingMachine,
                      tone: MochiPillTone.soft,
                      onPressed: () => actions.markDrying(item),
                    ),
                    MochiPillButton(
                      key: Key('laundry-mark-available-$_id'),
                      label: '已可穿',
                      tone: MochiPillTone.plain,
                      onPressed: () => actions.markAvailable(item),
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
                      child: SizedBox(
                        height: AppSizes.touchTarget,
                        child: Center(
                          child: _ActionPill(
                            icon: UnipageIcons.timer,
                            label: '晾 ${effectiveDryDays(item.dryDays)} 天',
                          ),
                        ),
                      ),
                    ),
                    MochiPillButton(
                      key: Key('laundry-to-washing-$_id'),
                      label: '改回清洗中',
                      tone: MochiPillTone.plain,
                      onPressed: () => actions.markWashing(item),
                    ),
                    MochiPillButton(
                      key: Key('laundry-mark-available-$_id'),
                      label: '已可穿',
                      tone: MochiPillTone.plain,
                      onPressed: () => actions.markAvailable(item),
                    ),
                  ],
          ),
        ],
      ),
    );
  }
}

/// 晾干天数胶囊（`PopupMenuButton` 的触发视觉）：主容器底 + 主色字 + 时钟/下拉。
///
/// 视觉 32dp，外层 `SizedBox(height: 48)` 提供触控热区；菜单本身仍是
/// `PopupMenuButton`，`laundry-days-*` / `laundry-days-option-*` 原样保留。
class _ActionPill extends StatelessWidget {
  const _ActionPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    final fg = theme.brightness == Brightness.dark
        ? mochi.primaryText
        : mochi.primary2;
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: mochi.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
          const SizedBox(width: 2),
          Icon(UnipageIcons.chevronDown, size: 14, color: fg),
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
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
        child: EmptyState(
          key: const Key('laundry-empty'),
          icon: UnipageIcons.laundryBasket,
          title: '脏衣篓是空的',
          message: '在衣橱里点衣服或鞋右侧的「更多」→「放进脏衣篓」；'
              '或在试衣间概览点「脏衣篓」查看洗护。',
          nextHint: '在衣橱的「更多」里点「放进脏衣篓」，衣服标「待洗」；锁定后也能放，解锁后才会重新搭配。',
          actionLabel: '回试衣间',
          actionIcon: UnipageIcons.hanger,
          onAction: () => Navigator.of(context).maybePop(),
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
