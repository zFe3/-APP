import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/design_tokens.dart';
import '../../app/icons/unipage_icons.dart';
import '../../app/providers.dart';
import '../../app/widgets/app_widgets.dart';
import '../../core/constants/enums.dart';
import '../../data/db/app_database.dart';
import '../../domain/demo_wardrobe.dart';
import '../../domain/laundry.dart';
import '../../domain/models.dart';
import '../help/help_content.dart';
import 'item_form.dart';

/// 衣橱管理页：自己录入 / 从常用清单批量添加 / 编辑 / 移除 / 放进脏衣篓。
///
/// R28 2B（Mochi）：分组标题 `SectionHeader`（28dp 图标块 + 件数）+ 分类卡
/// `MochiListSection` / `MochiListRow`（上装蓝 / 下装紫 / 鞋绿 / 头部橙 / 其它配件灰）；
/// 空态、错误态、添加弹层、常用清单弹层统一 Mochi 皮肤；业务/Key/交互不变。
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

  /// 打开衣橱时先结算到期晾晒；到期的回到可穿，同时刷新推荐/脏衣篓入口。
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
      appBar: AppPageAppBar(
        title: const Text('衣橱'),
        helpPage: HelpPage.wardrobe,
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('wardrobe-add-fab'),
        onPressed: () => _openAdd(context, ref),
        icon: const Icon(UnipageIcons.plus),
        label: const Text('添加'),
      ),
      body: rows.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: SingleChildScrollView(
            child: MochiErrorState(
              key: const Key('wardrobe-error'),
              title: '衣橱读取失败',
              message: '读取失败：${e.runtimeType}',
              onRetry: () {
                ref.invalidate(wardrobeRowsProvider);
                ref.invalidate(shoeRowsProvider);
              },
            ),
          ),
        ),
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
                _groupHeader(
                  context,
                  title: '鞋柜',
                  count: shoeList.length,
                  icon: UnipageIcons.sneaker,
                  tone: MochiIconTone.green,
                ),
                MochiListSection(
                  margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                  children: [for (final s in shoeList) _shoeRow(context, s)],
                ),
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
      final (icon, tone) = _roleVisual(role);
      widgets.add(
        _groupHeader(
          context,
          title: _roleLabel(role),
          count: list.length,
          icon: icon,
          tone: tone,
        ),
      );
      widgets.add(
        MochiListSection(
          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
          children: [for (final c in list) _clothingRow(context, c)],
        ),
      );
    }
    return widgets;
  }

  /// 分组标题：`SectionHeader`（28dp 分类图标块 + 角色标签 + 件数徽标）。
  Widget _groupHeader(
    BuildContext context, {
    required String title,
    required int count,
    required IconData icon,
    required MochiIconTone tone,
  }) {
    return SectionHeader(
      title: title,
      leading: MochiIconBlock(icon: icon, tone: tone),
      trailing: AppBadge(label: '$count 件', tone: AppBadgeTone.outline),
      padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.sm),
    );
  }

  Widget _clothingRow(BuildContext context, Clothing c) {
    final (icon, tone) = _clothingVisual(c);
    return MochiListRow(
      key: Key('wardrobe-row-clothing-${c.id}'),
      leading: MochiIconBlock(icon: icon, tone: tone),
      title: c.name,
      subtitle: _clothingMeta(c),
      onTap: () => _openEdit(context, c),
      trailing: _rowMenu(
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

  Widget _shoeRow(BuildContext context, Shoe s) {
    return MochiListRow(
      key: Key('wardrobe-row-shoe-${s.id}'),
      leading: const MochiIconBlock(
        icon: UnipageIcons.sneaker,
        tone: MochiIconTone.green,
      ),
      title: s.name,
      subtitle: _shoeMeta(s),
      onTap: () => _openEditShoe(context, s),
      trailing: _rowMenu(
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

  /// 行尾「更多」菜单：放进脏衣篓 / 移除（PopupMenuButton 自带 48dp 热区，
  /// 点它只开菜单、不触发整行 `onTap`）。
  Widget _rowMenu(
    BuildContext context, {
    required Key key,
    required VoidCallback onLaundry,
    required VoidCallback onArchive,
  }) {
    final mochi = AppThemeTokens.of(context).mochi;
    return PopupMenuButton<String>(
      key: key,
      tooltip: '更多',
      icon: Icon(UnipageIcons.more, size: 18, color: mochi.ink2),
      onSelected: (action) {
        if (action == 'laundry') {
          onLaundry();
        } else if (action == 'archive') {
          onArchive();
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          value: 'laundry',
          child: Row(
            children: [
              Icon(UnipageIcons.laundryBasket, size: 18, color: mochi.ink2),
              const SizedBox(width: 8),
              const Text('放进脏衣篓'),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'archive',
          child: Row(
            children: [
              Icon(UnipageIcons.minusCircle, size: 18, color: mochi.ink2),
              const SizedBox(width: 8),
              const Text('移除'),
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
        changed == 0 ? '${item.name} 已经不在可穿衣橱里' : '${item.name} 已放进脏衣篓（清洗中）',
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
    final choice = await showMochiSheet<String>(
      context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => MochiSheet(
        title: '添加衣物或鞋',
        subtitle: '自己录入，或从常用清单勾选',
        child: MochiListSection(
          children: [
            MochiListRow(
              key: const Key('wardrobe-add-clothing'),
              leading: const MochiIconBlock(
                icon: UnipageIcons.hanger,
                tone: MochiIconTone.blue,
              ),
              title: '自己录入一件衣物',
              subtitle: '填名称、类别、厚度，之后可随时修改',
              onTap: () => Navigator.of(ctx).pop('clothing'),
              showChevron: true,
            ),
            MochiListRow(
              key: const Key('wardrobe-add-shoe'),
              leading: const MochiIconBlock(
                icon: UnipageIcons.sneaker,
                tone: MochiIconTone.green,
              ),
              title: '自己录入一双鞋',
              subtitle: '鞋型、保暖、透气、防滑',
              onTap: () => Navigator.of(ctx).pop('shoe'),
              showChevron: true,
            ),
            MochiListRow(
              key: const Key('wardrobe-add-preset'),
              leading: const MochiIconBlock(
                icon: UnipageIcons.tasks,
                tone: MochiIconTone.purple,
              ),
              title: '从常用清单添加',
              subtitle: '从示例里勾选你已经有的',
              onTap: () => Navigator.of(ctx).pop('preset'),
              showChevron: true,
            ),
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

/// 分组标题的角色 → 图标/色块（上装蓝 / 下装紫 / 配件橙）。
(IconData, MochiIconTone) _roleVisual(LayerRole role) => switch (role) {
  LayerRole.base => (UnipageIcons.tshirt, MochiIconTone.blue),
  LayerRole.insulation => (UnipageIcons.snow, MochiIconTone.blue),
  LayerRole.shell => (UnipageIcons.wind, MochiIconTone.blue),
  LayerRole.outerLight => (UnipageIcons.hoodie, MochiIconTone.blue),
  LayerRole.bottom => (UnipageIcons.pants, MochiIconTone.purple),
  LayerRole.bottomInner => (UnipageIcons.thermometer, MochiIconTone.purple),
  LayerRole.accessory => (UnipageIcons.accessories, MochiIconTone.orange),
};

/// 行内图标块：按真实类别取（头部橙 / 包袋橙 / 其它配件灰；上装蓝 / 下装紫）。
(IconData, MochiIconTone) _clothingVisual(Clothing c) {
  if (c.layerRole == LayerRole.accessory) {
    return switch (c.category) {
      'hat' => (UnipageIcons.hat, MochiIconTone.orange),
      'bag' => (UnipageIcons.bag, MochiIconTone.orange),
      _ => (UnipageIcons.accessories, MochiIconTone.slate),
    };
  }
  // 内搭里的衬衫（旧数据/后续导入可能带 category=shirt）单列衬衫图标；
  // 其余上装仍走 T 恤。
  if (c.layerRole == LayerRole.base && c.category == 'shirt') {
    return (UnipageIcons.shirt, MochiIconTone.blue);
  }
  return _roleVisual(c.layerRole);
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

/// 衣橱卡片的属性行（与旧 ListTile subtitle 逐字一致，不重复衣物名）。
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
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 96),
        child: EmptyState(
          key: const Key('wardrobe-empty'),
          icon: UnipageIcons.wardrobe,
          title: '衣橱是空的',
          message: '至少需要一件上身、一件外层、一件下装，才能算出搭配。',
          nextHint: '添加几件常穿的衣服；以后从「试衣间」顶栏点「衣橱」就能回来管理。',
          actions: [
            MochiPrimaryButton(
              key: const Key('wardrobe-empty-custom'),
              label: '录入我自己的衣服',
              icon: UnipageIcons.edit,
              onPressed: onCustom,
            ),
            MochiSecondaryButton(
              key: const Key('wardrobe-empty-preset'),
              label: '从常用清单挑几件',
              icon: UnipageIcons.tasks,
              onPressed: onPreset,
            ),
          ],
        ),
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
    final mochi = AppThemeTokens.of(context).mochi;
    final total = _pickedC.length + _pickedS.length;
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.xl,
        right: AppSpacing.xl,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const MochiIconBlock(
                icon: UnipageIcons.tasks,
                tone: MochiIconTone.purple,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '从常用清单添加',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: mochi.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '勾选你实际有的。之后可以再单独改保暖档。',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        color: mochi.ink2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                _presetGroup(
                  context,
                  title: '衣物',
                  children: [
                    for (final c in demoWardrobe)
                      CheckboxListTile(
                        key: Key('preset-clothing-${c.id}'),
                        dense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        value: _pickedC.contains(c.id),
                        title: Text('${c.name}（${_roleLabel(c.role)}）'),
                        subtitle: Text(
                          '保暖 ${c.warmth}'
                          '${c.windBlock >= 0.6 ? " · 防风" : ""}'
                          '${c.waterproof ? " · 防水" : ""}',
                        ),
                        onChanged: (v) => setState(() {
                          v == true
                              ? _pickedC.add(c.id)
                              : _pickedC.remove(c.id);
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                _presetGroup(
                  context,
                  title: '鞋',
                  children: [
                    for (final s in demoShoes)
                      CheckboxListTile(
                        key: Key('preset-shoe-${s.id}'),
                        dense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        value: _pickedS.contains(s.id),
                        title: Text(s.name),
                        subtitle: Text(
                          '保暖 ${s.warmth} · 透气 ${s.breathability}'
                          '${s.waterproof ? " · 防水" : ""}',
                        ),
                        onChanged: (v) => setState(() {
                          v == true
                              ? _pickedS.add(s.id)
                              : _pickedS.remove(s.id);
                        }),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          MochiPrimaryButton(
            key: const Key('preset-add-button'),
            label: '添加 $total 件',
            icon: UnipageIcons.plus,
            expand: true,
            onPressed: total == 0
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
          ),
        ],
      ),
    );
  }

  Widget _presetGroup(
    BuildContext context, {
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: title,
          padding: const EdgeInsets.only(left: AppSpacing.xs, bottom: 2),
        ),
        MochiGroupCard(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Column(mainAxisSize: MainAxisSize.min, children: children),
        ),
      ],
    );
  }
}
