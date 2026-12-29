import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/design_tokens.dart';
import '../../app/icons/unipage_icons.dart';
import '../../app/providers.dart';
import '../../app/widgets/app_widgets.dart';
import '../../core/constants/enums.dart';
import '../../data/db/app_database.dart';
import '../../domain/models.dart';

/// 衣物录入/编辑（Mochi 皮肤：返回键/保存胶囊/输入框/类别 chips/厚度滑杆/
/// 场合卡片全部走 token 与主题；业务、校验、落库与文案不变）。
///
/// 只让用户填「能感知到的属性」：类别、厚度、长短袖、防不防风、防不防水。
/// 热阻 clo 这类内部量不暴露——`warmth` 是 1–10 的档位，算法自己换算。
class ClothingFormPage extends ConsumerStatefulWidget {
  const ClothingFormPage({super.key, this.existing});

  /// 非空 = 编辑已有衣物；空 = 新增。
  final Clothing? existing;

  @override
  ConsumerState<ClothingFormPage> createState() => _ClothingFormPageState();
}

class _ClothingFormPageState extends ConsumerState<ClothingFormPage> {
  late final TextEditingController _name =
      TextEditingController(text: widget.existing?.name ?? '');
  late _Cat _cat = _catOf(widget.existing);
  late String _sub = _subOf(widget.existing);
  late LayerRole _coatType = _coatTypeOf(widget.existing);
  late bool _innerPants = widget.existing?.layerRole == LayerRole.bottomInner;
  late bool _warmAccessory = (widget.existing?.rValue ?? 1) != 0;
  late Sleeve _sleeve = widget.existing?.sleeve ?? Sleeve.long;
  late int _warmth = widget.existing?.warmth ?? 5;
  late double _wind = widget.existing?.windBlock ?? 0;
  late bool _waterproof = widget.existing?.waterproof ?? false;
  late final Set<String> _tags = widget.existing == null
      ? {'daily'}
      : _tagsOf(widget.existing!.activityTags);
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// 大类决定它怎么参与叠穿；子类决定它盖住哪些部位。
  LayerRole get _role => switch (_cat) {
        _Cat.upper => _sub == 'coat' ? _coatType : LayerRole.base,
        _Cat.lower => _innerPants ? LayerRole.bottomInner : LayerRole.bottom,
        _Cat.special => LayerRole.base,
        _Cat.accessory => LayerRole.accessory,
      };

  String get _category => switch (_cat) {
        _Cat.upper => _sub,
        _Cat.lower => _sub,
        _Cat.special => _sub,
        _Cat.accessory => _accessoryKindOf(_name.text),
      };

  bool get _hasSleeve => _cat == _Cat.upper || _cat == _Cat.special;

  bool get _isCoat => _cat == _Cat.upper && _sub == 'coat';

  bool get _hasWarmth => !(_cat == _Cat.accessory && !_warmAccessory);

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = '给它起个名字，比如「我那件灰色卫衣」');
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    final item = ClothingItem(
      id: widget.existing == null ? 'new' : 'c${widget.existing!.id}',
      name: name,
      role: _role,
      warmth: _hasWarmth ? _warmth : 5,
      sleeve: _hasSleeve ? _sleeve : Sleeve.long,
      windBlock: _isCoat ? _wind : 0,
      waterproof: _isCoat && _waterproof,
      category: _category,
      color: widget.existing?.color,
      activityTags: _tags.toList()..sort(),
      formality: widget.existing?.formality ?? 2,
      // 不参与保暖的配件用 rValue = 0 标记：热阻为 0，求解器不会推荐它，
      // 但它仍然躺在衣柜里，随时可以把开关拨回来。
      rOverride: !_hasWarmth
          ? 0
          : (widget.existing?.rValue == 0 ? null : widget.existing?.rValue),
    );
    final repo = ref.read(wardrobeRepositoryProvider);
    if (widget.existing == null) {
      await repo.addClothing(item);
    } else {
      await repo.updateClothing(widget.existing!.id, item);
    }
    ref.invalidate(wardrobeRowsProvider);
    ref.invalidate(outfitProvider);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const ValueKey('clothing-form-back'),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(UnipageIcons.chevronLeft, size: 22),
        ),
        title: Text(widget.existing == null ? '添加衣物' : '编辑衣物'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: MochiPillButton(
              key: const ValueKey('clothing-save-button'),
              label: '保存',
              icon: UnipageIcons.check,
              tone: MochiPillTone.primary,
              onPressed: _saving ? null : _save,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          TextField(
            key: const ValueKey('clothing-name-field'),
            controller: _name,
            textInputAction: TextInputAction.done,
            maxLength: 40,
            decoration: InputDecoration(
              labelText: '叫什么',
              hintText: '灰色卫衣',
              errorText: _error,
              counterText: '',
            ),
          ),
          const SizedBox(height: 12),
          const _Label('类别'),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final c in _Cat.values)
                ChoiceChip(
                  label: Text(_catName(c)),
                  selected: _cat == c,
                  onSelected: (_) => setState(() {
                    _cat = c;
                    _sub = _defaultSub(c);
                    if (!_hasSleeve) _sleeve = Sleeve.long;
                  }),
                ),
            ],
          ),
          if (_cat != _Cat.accessory) ...[
            const SizedBox(height: 16),
            _Label(_subLabel(_cat)),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final (value, label) in _subChoices(_cat))
                  ChoiceChip(
                    label: Text(label),
                    selected: _sub == value,
                    onSelected: (_) => setState(() => _sub = value),
                  ),
              ],
            ),
          ],
          if (_isCoat) ...[
            const SizedBox(height: 16),
            const _Label('外套类型'),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final (role, label) in const [
                  (LayerRole.outerLight, '薄外套 / 抓绒'),
                  (LayerRole.insulation, '羽绒 / 棉服'),
                  (LayerRole.shell, '冲锋衣 / 风衣'),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: _coatType == role,
                    onSelected: (_) => setState(() => _coatType = role),
                  ),
              ],
            ),
          ],
          if (_cat == _Cat.lower && _sub == 'pants')
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('这是贴身穿的秋裤'),
              subtitle: const Text('秋裤不单独穿出门，算法会让它压在外裤里面'),
              value: _innerPants,
              onChanged: (v) => setState(() => _innerPants = v),
            ),
          if (_cat == _Cat.accessory)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('参与保暖计算'),
              subtitle: Text(_warmAccessory
                  ? '会按厚度算进保暖；名字里带「帽 / 围巾 / 手套 / 袖套」的自动归到对应部位'
                  : '只记一笔，不影响任何推荐，也不用填厚度'),
              value: _warmAccessory,
              onChanged: (v) => setState(() => _warmAccessory = v),
            ),
          if (_hasSleeve) ...[
            const SizedBox(height: 16),
            const _Label('袖子'),
            Wrap(
              spacing: 8,
              children: [
                for (final s in const [Sleeve.short, Sleeve.long])
                  ChoiceChip(
                    label: Text(s == Sleeve.short ? '短袖' : '长袖'),
                    selected: _sleeve == s,
                    onSelected: (_) => setState(() => _sleeve = s),
                  ),
              ],
            ),
          ],
          if (_hasWarmth) ...[
            const SizedBox(height: 16),
            _Label('有多厚：$_warmth · ${_warmthHint(_warmth)}'),
            Slider(
              value: _warmth.toDouble(),
              min: 1,
              max: 10,
              divisions: 9,
              label: '$_warmth',
              onChanged: (v) => setState(() => _warmth = v.round()),
            ),
            Text(
              '1 背心 · 2 短袖 · 4 薄长袖 · 6 卫衣 · 8 抓绒/小羽绒 · 10 厚羽绒/加绒裤',
              style: theme.textTheme.bodySmall?.copyWith(color: mochi.ink2),
            ),
          ],
          if (_isCoat) ...[
            const SizedBox(height: 16),
            const _Label('防风吗'),
            Wrap(
              spacing: 8,
              children: [
                for (final (label, value) in const [
                  ('不防风', 0.0),
                  ('一般（薄外套）', 0.35),
                  ('很强（冲锋衣）', 0.75),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: (_wind - value).abs() < 0.01,
                    onSelected: (_) => setState(() => _wind = value),
                  ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('能挡雨'),
              subtitle: const Text('冲锋衣、雨衣这类；羽绒一般不挡雨'),
              value: _waterproof,
              onChanged: (v) => setState(() => _waterproof = v),
            ),
          ],
          const SizedBox(height: 8),
          _TagCard(
            children: [
              for (final (tag, label) in const [
                ('daily', '日常'),
                ('rain', '雨天'),
                ('sports', '运动'),
                ('formal', '正式'),
              ])
                FilterChip(
                  label: Text(label),
                  selected: _tags.contains(tag),
                  onSelected: (on) => setState(() {
                    on ? _tags.add(tag) : _tags.remove(tag);
                  }),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 鞋的录入/编辑。属性集与衣物不同：多了透气与防滑。
class ShoeFormPage extends ConsumerStatefulWidget {
  const ShoeFormPage({super.key, this.existing});

  final Shoe? existing;

  @override
  ConsumerState<ShoeFormPage> createState() => _ShoeFormPageState();
}

class _ShoeFormPageState extends ConsumerState<ShoeFormPage> {
  late final TextEditingController _name =
      TextEditingController(text: widget.existing?.name ?? '');
  late ShoeCategory _category = widget.existing?.category ?? ShoeCategory.sneaker;
  late int _warmth = widget.existing?.warmth ?? 4;
  late int _breath = widget.existing?.breathability ?? 3;
  late int _grip = widget.existing?.soleGrip ?? 3;
  late bool _waterproof = widget.existing?.waterproof ?? false;
  late final Set<String> _tags = widget.existing == null
      ? {'daily'}
      : _tagsOf(widget.existing!.activityTags);
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = '给它起个名字，比如「白色运动鞋」');
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    final item = ShoeItem(
      id: widget.existing == null ? 'new' : 's${widget.existing!.id}',
      name: name,
      category: _category,
      warmth: _warmth,
      breathability: _breath,
      waterproof: _waterproof,
      soleGrip: _grip,
      formality: widget.existing?.formality ?? 2,
      activityTags: _tags.toList()..sort(),
    );
    final repo = ref.read(wardrobeRepositoryProvider);
    if (widget.existing == null) {
      await repo.addShoe(item);
    } else {
      await repo.updateShoe(widget.existing!.id, item);
    }
    ref.invalidate(shoeRowsProvider);
    ref.invalidate(outfitProvider);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const ValueKey('shoe-form-back'),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(UnipageIcons.chevronLeft, size: 22),
        ),
        title: Text(widget.existing == null ? '添加鞋' : '编辑鞋'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: MochiPillButton(
              key: const ValueKey('shoe-save-button'),
              label: '保存',
              icon: UnipageIcons.check,
              tone: MochiPillTone.primary,
              onPressed: _saving ? null : _save,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          TextField(
            key: const ValueKey('shoe-name-field'),
            controller: _name,
            maxLength: 40,
            decoration: InputDecoration(
              labelText: '叫什么',
              hintText: '白色运动鞋',
              errorText: _error,
              counterText: '',
            ),
          ),
          const SizedBox(height: 12),
          const _Label('鞋型'),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final c in ShoeCategory.values)
                ChoiceChip(
                  label: Text(_shoeCategoryName(c)),
                  selected: _category == c,
                  onSelected: (_) => setState(() => _category = c),
                ),
            ],
          ),
          const SizedBox(height: 16),
          _Label('保暖：$_warmth'),
          Slider(
            value: _warmth.toDouble(),
            min: 1,
            max: 10,
            divisions: 9,
            label: '$_warmth',
            onChanged: (v) => setState(() => _warmth = v.round()),
          ),
          _Label('透气：$_breath'),
          Slider(
            value: _breath.toDouble(),
            min: 1,
            max: 5,
            divisions: 4,
            label: '$_breath',
            onChanged: (v) => setState(() => _breath = v.round()),
          ),
          _Label('防滑：$_grip'),
          Slider(
            value: _grip.toDouble(),
            min: 1,
            max: 5,
            divisions: 4,
            label: '$_grip',
            onChanged: (v) => setState(() => _grip = v.round()),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('防水'),
            subtitle: const Text('雨靴、防水短靴勾上；帆布鞋通常不勾'),
            value: _waterproof,
            onChanged: (v) => setState(() => _waterproof = v),
          ),
          const SizedBox(height: 8),
          _TagCard(
            children: [
              for (final (tag, label) in const [
                ('daily', '日常'),
                ('rain', '雨天'),
                ('sports', '运动'),
                ('formal', '正式'),
              ])
                FilterChip(
                  label: Text(label),
                  selected: _tags.contains(tag),
                  onSelected: (on) => setState(() {
                    on ? _tags.add(tag) : _tags.remove(tag);
                  }),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 表单分区标签：13.5/600 正文色。
class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
          color: mochi.ink,
        ),
      ),
    );
  }
}

/// 「什么场合穿」卡片：Mochi 分组卡 + FilterChip（主题 Mochi 软底）。
class _TagCard extends StatelessWidget {
  const _TagCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return MochiGroupCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md + 2,
        AppSpacing.md,
        AppSpacing.md + 2,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Label('什么场合穿'),
          Wrap(spacing: 8, runSpacing: 4, children: children),
        ],
      ),
    );
  }
}

/// 录入时的四大类。用户不需要理解"层"这个概念——大类 + 子类
/// 推出 `LayerRole`，算法那边照样能算。
enum _Cat { upper, lower, special, accessory }

String _catName(_Cat c) => switch (c) {
      _Cat.upper => '上身',
      _Cat.lower => '下身',
      _Cat.special => '特殊',
      _Cat.accessory => '配件',
    };

String _subLabel(_Cat c) => switch (c) {
      _Cat.upper => '上身是哪一类',
      _Cat.lower => '下身是哪一类',
      _Cat.special => '哪种连体衣物',
      _Cat.accessory => '配件',
    };

List<(String, String)> _subChoices(_Cat c) => switch (c) {
      _Cat.upper => const [('base', '内搭'), ('coat', '外套')],
      _Cat.lower => const [('pants', '裤子'), ('skirt', '裙子')],
      _Cat.special => const [('dress', '连衣裙'), ('qipao', '旗袍')],
      _Cat.accessory => const [],
    };

String _defaultSub(_Cat c) => switch (c) {
      _Cat.upper => 'base',
      _Cat.lower => 'pants',
      _Cat.special => 'dress',
      _Cat.accessory => 'accessory',
    };

_Cat _catOf(Clothing? c) {
  if (c == null) return _Cat.upper;
  if (c.layerRole == LayerRole.accessory) return _Cat.accessory;
  return switch (c.category) {
    'dress' || 'qipao' => _Cat.special,
    'skirt' => _Cat.lower,
    _ => switch (c.layerRole) {
        LayerRole.bottom || LayerRole.bottomInner => _Cat.lower,
        _ => _Cat.upper,
      },
  };
}

String _subOf(Clothing? c) {
  if (c == null) return 'base';
  return switch (c.category) {
    'dress' => 'dress',
    'qipao' => 'qipao',
    'skirt' => 'skirt',
    'pants' => 'pants',
    'coat' => 'coat',
    'top' => 'base',
    _ => switch (c.layerRole) {
        LayerRole.bottom || LayerRole.bottomInner => 'pants',
        LayerRole.base => 'base',
        _ => 'coat',
      },
  };
}

LayerRole _coatTypeOf(Clothing? c) {
  final role = c?.layerRole;
  if (role == LayerRole.outerLight ||
      role == LayerRole.insulation ||
      role == LayerRole.shell) {
    return role!;
  }
  return LayerRole.outerLight;
}

/// 配件按名字猜部位，用户不用再选一次子类；
/// 猜不出来就按"不参与保暖"之外的普通配件存着，不影响计算。
String _accessoryKindOf(String name) {
  if (name.contains('袖套')) return 'sleevelet';
  if (name.contains('手套')) return 'gloves';
  if (name.contains('围巾') || name.contains('脖')) return 'scarf';
  if (name.contains('帽')) return 'hat';
  if (name.contains('墨镜') || name.contains('太阳镜')) return 'sunglasses';
  return 'accessory';
}

String _shoeCategoryName(ShoeCategory c) => switch (c) {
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
    };

String _warmthHint(int w) => switch (w) {
      <= 2 => '很薄',
      3 || 4 => '薄',
      5 || 6 => '中等',
      7 || 8 => '厚',
      _ => '很厚',
    };

Set<String> _tagsOf(String raw) {
  // 数据库里是 JSON 字符串，这里只是回填表单项，脏数据按空处理。
  final trimmed = raw.replaceAll(RegExp(r'[\[\]"]'), '');
  if (trimmed.isEmpty) return {};
  return trimmed.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toSet();
}
