import 'dart:async';
import '../../app/icons/phosphor_icons.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/design_tokens.dart';
import '../../app/providers.dart';
import '../../app/widgets/app_widgets.dart';
import '../../core/constants/enums.dart';
import '../../data/db/app_database.dart';
import '../../domain/demo_wardrobe.dart';
import '../../domain/laundry.dart';
import '../../domain/models.dart';
import '../help/help_content.dart';
import '../help/help_sheet.dart';
import 'item_form.dart';

/// 衣柜页：自己录入 / 从常用清单批量添加 / 编辑 / 归档。
class WardrobePage extends ConsumerStatefulWidget {
  const WardrobePage({super.key});

  @override
  ConsumerState<WardrobePage> createState() => _WardrobePageState();
}

class _WardrobePageState extends ConsumerState<WardrobePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_settleOnOpen());
    });
  }

  /// 打开衣柜时先结算到期晾晒；到期的回到可穿，同时刷新推荐/脏衣篓入口。
  Future<void> _settleOnOpen() async {
    try {
      await ref.read(laundryProvider.notifier).reload();
    } catch (e) {
      debugPrint('[R16] wardrobe settlement failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = ref.watch(wardrobeRowsProvider);
    final shoes = ref.watch(shoeRowsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('衣柜'),
        actions: [
          AppHelpButton(
            key: const ValueKey('app-help-button'),
            onPressed: () => showPageHelp(context, HelpPage.wardrobe),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAdd(context, ref),
        icon: const Icon(PhosphorFill.plus),
        label: const Text('添加'),
      ),
      body: rows.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('读取失败：${e.runtimeType}')),
        data: (items) {
          final shoeList = shoes.value ?? const <Shoe>[];
          if (items.isEmpty && shoeList.isEmpty) {
            return _EmptyState(
              onCustom: () => Navigator.of(context).push<bool>(
                MaterialPageRoute(builder: (_) => const ClothingFormPage()),
              ),
              onPreset: () => _openPreset(context, ref),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.md,
              AppSpacing.page,
              96,
            ),
            children: [
              ..._clothingSections(context, ref, items),
              if (shoeList.isNotEmpty) ...[
                _groupHeader(context, title: '鞋柜', count: shoeList.length),
                for (final s in shoeList) _shoeCard(context, s),
              ],
            ],
          );
        },
      ),
    );
  }

  List<Widget> _clothingSections(
    BuildContext context,
    WidgetRef ref,
    List<Clothing> items,
  ) {
    final byRole = <LayerRole, List<Clothing>>{};
    for (final c in items) {
      byRole.putIfAbsent(c.layerRole, () => []).add(c);
    }
    const order = [
      LayerRole.base,
      LayerRole.insulation,
      LayerRole.shell,
      LayerRole.outerLight,
      LayerRole.bottom,
      LayerRole.bottomInner,
      LayerRole.accessory,
    ];
    final widgets = <Widget>[];
    for (final role in order) {
      final list = byRole[role];
      if (list == null || list.isEmpty) continue;
      widgets.add(
        _groupHeader(context, title: _roleLabel(role), count: list.length),
      );
      for (final c in list) {
        widgets.add(_clothingCard(context, c));
      }
    }
    return widgets;
  }

  /// 分组标题：`SectionHeader` + 件数徽标（角色标签/鞋柜文案保持原样）。
  Widget _groupHeader(
    BuildContext context, {
    required String title,
    required int count,
  }) {
    return SectionHeader(
      title: title,
      trailing: AppBadge(label: '$count 件', tone: AppBadgeTone.outline),
      padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.sm),
    );
  }

  Widget _clothingCard(BuildContext context, Clothing c) {
    final scheme = Theme.of(context).colorScheme;
    return _itemCard(
      context,
      icon: _roleIcon(c.layerRole),
      iconBackground: scheme.primaryContainer,
      iconForeground: scheme.onPrimaryContainer,
      name: c.name,
      meta: _clothingMeta(c),
      onTap: () => _openEdit(context, c),
      menu: _rowMenu(
        context,
        key: Key('wardrobe-menu-clothing-${c.id}'),
        onLaundry: () => _moveToLaundry(
          context,
          LaundryRef(kind: LaundryKind.clothing, id: c.id, name: c.name),
        ),
        onArchive: () => _archiveClothing(c.id),
      ),
    );
  }

  Widget _shoeCard(BuildContext context, Shoe s) {
    final scheme = Theme.of(context).colorScheme;
    return _itemCard(
      context,
      icon: PhosphorRegular.sneaker,
      iconBackground: scheme.surfaceContainer,
      iconForeground: scheme.onSurfaceVariant,
      name: s.name,
      meta: _shoeMeta(s),
      onTap: () => _openEditShoe(context, s),
      menu: _rowMenu(
        context,
        key: Key('wardrobe-menu-shoe-${s.id}'),
        onLaundry: () => _moveToLaundry(
          context,
          LaundryRef(kind: LaundryKind.shoe, id: s.id, name: s.name),
        ),
        onArchive: () => _archiveShoe(s.id),
      ),
    );
  }

  /// 行卡模板：`[软底图标块 36] + [名称 + 属性行] + [更多菜单]`；整卡可点编辑。
  ///
  /// 菜单 `PopupMenuButton` 自带点击热区，点它只开菜单、不会触发整卡 `onTap`。
  Widget _itemCard(
    BuildContext context, {
    required IconData icon,
    required Color iconBackground,
    required Color iconForeground,
    required String name,
    required String meta,
    required VoidCallback onTap,
    required Widget menu,
  }) {
    final theme = Theme.of(context);
    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: AppThemeTokens.of(context).radii.mdAll,
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 20, color: iconForeground),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: theme.textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(meta, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          menu,
        ],
      ),
    );
  }

  Widget _rowMenu(
    BuildContext context, {
    required Key key,
    required VoidCallback onLaundry,
    required VoidCallback onArchive,
  }) {
    return PopupMenuButton<String>(
      key: key,
      tooltip: '更多',
      onSelected: (action) {
        if (action == 'laundry') {
          onLaundry();
        } else if (action == 'archive') {
          onArchive();
        }
      },
      itemBuilder: (_) => const [
        PopupMenuItem<String>(
          value: 'laundry',
          child: Row(
            children: [
              Icon(PhosphorRegular.basket, size: 20),
              SizedBox(width: 8),
              Text('放进脏衣篓'),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'archive',
          child: Row(
            children: [
              Icon(PhosphorRegular.minusCircle, size: 20),
              SizedBox(width: 8),
              Text('移除'),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _moveToLaundry(BuildContext context, LaundryRef item) async {
    try {
      final changed = await ref
          .read(laundryProvider.notifier)
          .sendToLaundry(item);
      if (!context.mounted) return;
      AppSnackBar.show(
        context,
        changed == 0 ? '${item.name} 已经不在可穿衣柜里' : '${item.name} 已放进脏衣篓（清洗中）',
        tone: changed == 0 ? AppSnackTone.neutral : AppSnackTone.success,
      );
    } catch (_) {
      if (!context.mounted) return;
      AppSnackBar.show(context, '放进脏衣篓失败，请再试一次', tone: AppSnackTone.danger);
    }
  }

  Future<void> _archiveClothing(int id) async {
    await ref.read(wardrobeRepositoryProvider).archiveClothing(id);
    ref.invalidate(wardrobeRowsProvider);
    ref.invalidate(outfitProvider);
  }

  Future<void> _archiveShoe(int id) async {
    await ref.read(wardrobeRepositoryProvider).archiveShoe(id);
    ref.invalidate(shoeRowsProvider);
    ref.invalidate(outfitProvider);
  }

  Future<void> _openAdd(BuildContext context, WidgetRef ref) async {
    final choice = await showAppBottomSheet<String>(
      context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(PhosphorRegular.coatHanger),
              title: const Text('自己录入一件衣物'),
              subtitle: const Text('填名称、类别、厚度，之后可随时修改'),
              onTap: () => Navigator.of(ctx).pop('clothing'),
            ),
            ListTile(
              leading: const Icon(PhosphorRegular.sneaker),
              title: const Text('自己录入一双鞋'),
              subtitle: const Text('鞋型、保暖、透气、防滑'),
              onTap: () => Navigator.of(ctx).pop('shoe'),
            ),
            ListTile(
              leading: const Icon(PhosphorRegular.listPlus),
              title: const Text('从常用清单添加'),
              subtitle: const Text('从示例里勾选你已经有的'),
              onTap: () => Navigator.of(ctx).pop('preset'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!context.mounted || choice == null) return;
    switch (choice) {
      case 'clothing':
        await Navigator.of(context).push<bool>(
          MaterialPageRoute(builder: (_) => const ClothingFormPage()),
        );
      case 'shoe':
        await Navigator.of(
          context,
        ).push<bool>(MaterialPageRoute(builder: (_) => const ShoeFormPage()));
      case 'preset':
        await _openPreset(context, ref);
    }
  }

  Future<void> _openPreset(BuildContext context, WidgetRef ref) async {
    final picked = await showAppBottomSheet<_Picked>(
      context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _PresetSheet(),
    );
    if (picked == null) return;
    final repo = ref.read(wardrobeRepositoryProvider);
    for (final c in picked.clothing) {
      await repo.addClothing(c);
    }
    for (final s in picked.shoes) {
      await repo.addShoe(s);
    }
    ref.invalidate(wardrobeRowsProvider);
    ref.invalidate(shoeRowsProvider);
    ref.invalidate(outfitProvider);
  }

  Future<void> _openEdit(BuildContext context, Clothing row) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ClothingFormPage(existing: row)),
    );
  }

  Future<void> _openEditShoe(BuildContext context, Shoe row) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ShoeFormPage(existing: row)),
    );
  }
}

String _roleLabel(LayerRole role) => switch (role) {
  LayerRole.base => '内搭 / 连体衣',
  LayerRole.insulation => '羽绒 / 棉服',
  LayerRole.shell => '冲锋衣 / 风衣',
  LayerRole.outerLight => '薄外套 / 抓绒',
  LayerRole.bottom => '裤子',
  LayerRole.bottomInner => '秋裤',
  LayerRole.accessory => '配件',
};

IconData _roleIcon(LayerRole role) => switch (role) {
  LayerRole.base => PhosphorRegular.tShirt,
  LayerRole.insulation => PhosphorRegular.snowflake,
  LayerRole.shell => PhosphorRegular.wind,
  LayerRole.outerLight => PhosphorRegular.hoodie,
  LayerRole.bottom => PhosphorRegular.pants,
  LayerRole.bottomInner => PhosphorRegular.thermometerCold,
  LayerRole.accessory => PhosphorRegular.watch,
};

/// 衣柜卡片的属性行（与旧 ListTile subtitle 逐字一致，不重复衣物名）。
String _clothingMeta(Clothing c) => [
  '保暖 ${c.warmth}',
  if (c.category == 'skirt') '裙子',
  if (c.category == 'dress' || c.category == 'qipao') '连体衣',
  if (c.sleeve == Sleeve.short) '短袖',
  if (c.windBlock >= 0.6) '防风',
  if (c.waterproof) '防水',
].join(' · ');

String _shoeMeta(Shoe s) =>
    '保暖 ${s.warmth} · 透气 ${s.breathability}'
    '${s.waterproof ? " · 防水" : ""}';

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onCustom, required this.onPreset});

  final VoidCallback onCustom;
  final VoidCallback onPreset;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: EmptyState(
        key: const Key('wardrobe-empty'),
        icon: PhosphorRegular.coatHanger,
        title: '衣柜是空的',
        message: '至少需要一件上身、一件外层、一件下装，才能算出搭配。',
        nextHint: '添加几件常穿的衣服，回到首页就能看到「今天穿什么」。',
        actions: [
          PressScale(
            child: FilledButton.icon(
              onPressed: onCustom,
              icon: const Icon(PhosphorRegular.pencilSimple),
              label: const Text('录入我自己的衣服'),
            ),
          ),
          OutlinedButton.icon(
            onPressed: onPreset,
            icon: const Icon(PhosphorRegular.listPlus),
            label: const Text('从常用清单挑几件'),
          ),
        ],
      ),
    );
  }
}

class _Picked {
  const _Picked({required this.clothing, required this.shoes});
  final List<ClothingItem> clothing;
  final List<ShoeItem> shoes;
}

/// 常用清单：勾选后一次写入。清单来自 domain/demo_wardrobe.dart，
/// 与求解器测试用的是同一份数据，避免"演示能穿、真机穿不了"。
class _PresetSheet extends StatefulWidget {
  const _PresetSheet();

  @override
  State<_PresetSheet> createState() => _PresetSheetState();
}

class _PresetSheetState extends State<_PresetSheet> {
  final _pickedC = <String>{};
  final _pickedS = <String>{};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('从常用清单添加', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text('勾选你实际有的。之后可以再单独改保暖档。', style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final c in demoWardrobe)
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: _pickedC.contains(c.id),
                    title: Text('${c.name}（${_roleLabel(c.role)}）'),
                    subtitle: Text(
                      '保暖 ${c.warmth}'
                      '${c.windBlock >= 0.6 ? " · 防风" : ""}'
                      '${c.waterproof ? " · 防水" : ""}',
                    ),
                    onChanged: (v) => setState(() {
                      v == true ? _pickedC.add(c.id) : _pickedC.remove(c.id);
                    }),
                  ),
                const Divider(),
                for (final s in demoShoes)
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: _pickedS.contains(s.id),
                    title: Text(s.name),
                    subtitle: Text(
                      '保暖 ${s.warmth} · 透气 ${s.breathability}'
                      '${s.waterproof ? " · 防水" : ""}',
                    ),
                    onChanged: (v) => setState(() {
                      v == true ? _pickedS.add(s.id) : _pickedS.remove(s.id);
                    }),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _pickedC.isEmpty && _pickedS.isEmpty
                ? null
                : () => Navigator.of(context).pop(
                    _Picked(
                      clothing: demoWardrobe
                          .where((c) => _pickedC.contains(c.id))
                          .toList(),
                      shoes: demoShoes
                          .where((s) => _pickedS.contains(s.id))
                          .toList(),
                    ),
                  ),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            child: Text('添加 ${_pickedC.length + _pickedS.length} 件'),
          ),
        ],
      ),
    );
  }
}
