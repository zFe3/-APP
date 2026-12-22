import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/design_tokens.dart';
import '../../app/providers.dart';
import '../../app/widgets/app_widgets.dart';
import '../../core/constants/city_presets.dart';
import '../../data/datasources/weather/weather_clients.dart';
import '../../data/datasources/weather/weather_exception.dart';
import '../../data/db/app_database.dart';

/// 首启引导：选城市 → 可选填和风 Key → 完成。
///
/// 设计要点：**"跳过"是一个正常出口，不是降级**。不填 Key 也能进首页，
/// 只是标"精度可能降低"。所以按钮文案不写"跳过（不推荐）"这类暗示失败的说法。
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  int _cityIndex = 0;
  final _hostCtrl = TextEditingController();
  final _keyCtrl = TextEditingController();
  bool _testing = false;
  bool _saving = false;
  String? _testMessage;
  bool _testOk = false;

  @override
  void dispose() {
    _hostCtrl.dispose();
    _keyCtrl.dispose();
    super.dispose();
  }

  CityPreset get _preset => kCityPresets[_cityIndex];

  Future<void> _testConnection() async {
    final creds = WeatherCredentials(
      host: _hostCtrl.text.trim(),
      apiKey: _keyCtrl.text.trim(),
    );
    if (!creds.isComplete) {
      setState(() {
        _testOk = false;
        _testMessage = 'Host 和 Key 都要填才能测试';
      });
      return;
    }
    setState(() {
      _testing = true;
      _testMessage = null;
    });
    try {
      final hours = await QWeatherClient(credentials: creds).fetchHourly(
        latitude: _preset.latitude,
        longitude: _preset.longitude,
        hours: 1,
      );
      if (!mounted) return;
      setState(() {
        _testOk = hours.isNotEmpty;
        _testMessage = hours.isEmpty
            ? '连接成功，但没有返回数据'
            : '连接成功：${_preset.name} ${hours.first.tempC.toStringAsFixed(1)}℃';
      });
    } on WeatherException catch (e) {
      if (!mounted) return;
      setState(() {
        _testOk = false;
        _testMessage = e.userMessage;
      });
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _finish() async {
    setState(() => _saving = true);
    final db = ref.read(dbProvider);
    final now = DateTime.now();

    // 城市：同名视为同一条，避免重复插入
    final existing = await (db.select(
      db.cities,
    )..where((t) => t.name.equals(_preset.name))).getSingleOrNull();
    final cityId =
        existing?.id ??
        await db
            .into(db.cities)
            .insert(
              CitiesCompanion.insert(
                name: _preset.name,
                admArea: Value(_preset.admArea),
                latitude: _preset.latitude,
                longitude: _preset.longitude,
                createdAt: now,
              ),
            );

    // 凭据：两个都填才保存，否则当作"跳过"
    final host = _hostCtrl.text.trim();
    final key = _keyCtrl.text.trim();
    if (host.isNotEmpty && key.isNotEmpty) {
      await ref
          .read(credentialStoreProvider)
          .save(WeatherCredentials(host: host, apiKey: key));
    }

    await db
        .into(db.userProfiles)
        .insertOnConflictUpdate(
          UserProfilesCompanion.insert(
            id: const Value(1),
            defaultCityId: Value(cityId),
            createdAt: now,
            updatedAt: now,
          ),
        );

    if (!mounted) return;
    // 档案变化 → app 层切到首页
    ref.invalidate(profileProvider);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('开始使用')),
      body: ListView(
        padding: AppSpacing.pagePadding,
        children: [
          Text(
            '每天早晨一页：今天穿什么。',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '先选一个城市。天气数据由 Open-Meteo 提供，不需要任何账号。',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.xl),
          _SectionCard(
            title: '所在城市',
            icon: Icons.location_city_outlined,
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                for (var i = 0; i < kCityPresets.length; i++)
                  ChoiceChip(
                    label: Text(kCityPresets[i].name),
                    selected: i == _cityIndex,
                    onSelected: (_) => setState(() => _cityIndex = i),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _SectionCard(
            title: '和风天气（可选）',
            subtitle: '填了会用两个数据源交叉校验；不填也能用，但气温精度可能降低。',
            icon: Icons.cloud_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _hostCtrl,
                  decoration: const InputDecoration(
                    labelText: 'API Host',
                    hintText: 'xxxxxx.qweatherapi.com',
                    helperText: '控制台「设置」页可查，不带 https://',
                  ),
                  autocorrect: false,
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _keyCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'API Key',
                    helperText: '存在系统加密存储里，不会上传',
                  ),
                  autocorrect: false,
                ),
                const SizedBox(height: AppSpacing.md),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: _testing ? null : _testConnection,
                    icon: _testing
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.wifi_tethering, size: 18),
                    label: Text(_testing ? '测试中…' : '测试连接'),
                  ),
                ),
                if (_testMessage != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  _TestMessage(message: _testMessage!, ok: _testOk),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
      // 主按钮固定到底部：首启页内容在小屏上会高过窗口，如果把它放在 ListView
      // 末尾，冷启动时只露出 18px（真机 dump 实测 bounds [48,2277]-[1032,2295]），
      // 点视觉中心也点不动。固定到底部后任何屏高都能完整看到、直接点。
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border(
            top: BorderSide(
              color: theme.colorScheme.outlineVariant,
              width: AppSizes.border,
            ),
          ),
        ),
        child: SafeArea(
          minimum: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _finish,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: Text(_saving ? '保存中…' : '开始使用'),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                '不填 Key 直接点「开始使用」即可跳过。之后可以在设置里再补。',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    this.subtitle,
    this.icon,
    required this.child,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AppCard(
      margin: EdgeInsets.zero,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: AppRadius.smAll,
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, size: 18, color: scheme.onPrimaryContainer),
                ),
                const SizedBox(width: AppSpacing.md),
              ],
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(subtitle!, style: theme.textTheme.bodySmall),
          ],
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

/// 测试连接结果行：成功（success）/失败（danger）统一语义容器 + 图标。
class _TestMessage extends StatelessWidget {
  const _TestMessage({required this.message, required this.ok});

  final String message;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sem = AppSemanticColors.of(context);
    final bg = ok ? sem.successContainer : sem.dangerContainer;
    final fg = ok ? sem.onSuccessContainer : sem.onDangerContainer;
    final accent = ok ? sem.success : sem.danger;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(color: bg, borderRadius: AppRadius.mdAll),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            ok
                ? Icons.check_circle_outline_rounded
                : Icons.error_outline_rounded,
            size: AppSizes.iconSm,
            color: accent,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(color: fg),
            ),
          ),
        ],
      ),
    );
  }
}
