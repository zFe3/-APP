import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/constants/enums.dart';
import '../../data/db/app_database.dart';
import '../../domain/models.dart';

/// 衣物录入/编辑。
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
  late LayerRole _role = widget.existing?.layerRole ?? LayerRole.base;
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

  bool get _hasSleeve => switch (_role) {
        LayerRole.base ||
        LayerRole.outerLight ||
        LayerRole.insulation ||
        LayerRole.shell =>
          true,
        LayerRole.bottom || LayerRole.bottomInner || LayerRole.accessory => false,
      };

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
      warmth: _warmth,
      sleeve: _hasSleeve ? _sleeve : Sleeve.long,
      windBlock: _wind,
      waterproof: _waterproof,
      activityTags: _tags.toList()..sort(),
      formality: widget.existing?.formality ?? 2,
      rOverride: widget.existing?.rValue,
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
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? '添加衣物' : '编辑衣物'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: const Text('保存'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          TextField(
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
          const _Label('属于哪一类'),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final role in _roleChoices)
                ChoiceChip(
                  label: Text(_roleName(role)),
                  selected: _role == role,
                  onSelected: (_) => setState(() {
                    _role = role;
                    if (!_hasSleeve) _sleeve = Sleeve.long;
                  }),
                ),
            ],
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
            style: theme.textTheme.bodySmall,
          ),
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
          const SizedBox(height: 8),
          const _Label('什么场合穿'),
          Wrap(
            spacing: 8,
            runSpacing: 4,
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
        title: Text(widget.existing == null ? '添加鞋' : '编辑鞋'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: const Text('保存'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          TextField(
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
          const _Label('什么场合穿'),
          Wrap(
            spacing: 8,
            runSpacing: 4,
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

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall),
      );
}

const _roleChoices = [
  LayerRole.base,
  LayerRole.outerLight,
  LayerRole.insulation,
  LayerRole.shell,
  LayerRole.bottom,
  LayerRole.bottomInner,
  LayerRole.accessory,
];

String _roleName(LayerRole role) => switch (role) {
      LayerRole.base => '内搭',
      LayerRole.outerLight => '薄外套/抓绒',
      LayerRole.insulation => '羽绒/棉服',
      LayerRole.shell => '冲锋衣/风衣',
      LayerRole.bottom => '长裤',
      LayerRole.bottomInner => '秋裤',
      LayerRole.accessory => '配件',
    };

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
