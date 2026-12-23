import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/icons/phosphor_icons.dart';

import '../../app/city_providers.dart';
import '../../app/design_tokens.dart';
import '../../app/providers.dart';
import '../../app/widgets/app_widgets.dart';
import '../../data/city_service.dart';
import '../../data/datasources/geo/city_search_result.dart';
import '../../data/datasources/weather/weather_clients.dart';
import '../../data/datasources/weather/weather_exception.dart';
import '../../data/db/app_database.dart';
import '../../data/location/location_service.dart';
import '../settings/city_location_flow.dart';
import '../settings/city_search_dialog.dart';

/// 首启引导：选城市（定位/搜索）→ 可选填和风 Key → 完成。
///
/// 设计要点：**"跳过"是一个正常出口，不是降级**。不填 Key 也能进首页，
/// 只是标"精度可能降低"。所以按钮文案不写"跳过（不推荐）"这类暗示失败的说法。
///
/// R21：城市不再有内置预设；「使用当前位置」/「搜索城市」只记住 pending 候选，
/// **不写库**，用户点「开始使用」时才统一落城市 + 档案（`guide_version=0`，
/// 让首启引导在进首页后自动弹）。
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  ResolvedLocation? _pendingLocation;
  CitySearchResult? _pendingSearch;
  final _hostCtrl = TextEditingController();
  final _keyCtrl = TextEditingController();
  bool _locating = false;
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

  /// 已选待落库的城市名（定位候选或搜索结果；后一次选择覆盖前一次）。
  String? get _selectedName => _pendingSearch?.name ?? _pendingLocation?.name;

  /// 「使用当前位置」：只做定位 + 逆地理（≤4s，降级「当前位置」），记住 pending；
  /// 不写库、不设默认。失败走与设置页共享的中文处理（弹窗/提示）。
  Future<void> _useCurrentLocation() async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      final outcome = await ref
          .read(cityServiceProvider)
          .resolveCurrentLocation();
      if (!mounted) return;
      if (outcome.ok) {
        setState(() {
          _pendingSearch = null;
          _pendingLocation = outcome.resolved;
        });
        // 逆地理失败/超时降级「当前位置」：给一句中文说明（与设置页一致），
        // 城市名区域此时显示「已选城市：当前位置」+ 坐标。
        if (outcome.fallback && mounted) {
          AppSnackBar.show(context, outcome.message);
        }
        return;
      }
      await handleLocationFailure(
        context,
        ref,
        failure: outcome.failure,
        message: outcome.message,
      );
    } catch (_) {
      if (mounted) AppSnackBar.show(context, LocationMessages.failed);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  /// 「搜索城市」：选中后只记住 pending 搜索结果，不写库；点「开始使用」才落库。
  Future<void> _searchCity() async {
    if (_locating) return;
    final picked = await showCitySearchDialog(context);
    if (picked == null || !mounted) return;
    setState(() {
      _pendingLocation = null;
      _pendingSearch = picked;
    });
  }

  Future<void> _testConnection() async {
    final pendingLocation = _pendingLocation;
    final pendingSearch = _pendingSearch;
    if (pendingLocation == null && pendingSearch == null) {
      setState(() {
        _testOk = false;
        _testMessage = '请先选择城市（使用当前位置或搜索城市）';
      });
      return;
    }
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
      final name = pendingSearch?.name ?? pendingLocation!.name;
      final latitude = pendingSearch?.latitude ?? pendingLocation!.latitude;
      final longitude = pendingSearch?.longitude ?? pendingLocation!.longitude;
      final hours = await QWeatherClient(credentials: creds)
          .fetchHourly(latitude: latitude, longitude: longitude, hours: 1);
      if (!mounted) return;
      setState(() {
        _testOk = hours.isNotEmpty;
        _testMessage = hours.isEmpty
            ? '连接成功，但没有返回数据'
            : '连接成功：$name ${hours.first.tempC.toStringAsFixed(1)}℃';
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
    final pendingSearch = _pendingSearch;
    final pendingLocation = _pendingLocation;
    if (pendingSearch == null && pendingLocation == null) {
      // 没选城市：不写任何库（城市/档案/凭据都不动），只提示。
      AppSnackBar.show(context, '请先选择城市（使用当前位置或搜索城市）');
      return;
    }
    setState(() => _saving = true);
    try {
      final db = ref.read(dbProvider);
      final now = DateTime.now();

      // 1) 落城市并设默认：搜索 → selectSearchResult；定位 → commitResolvedLocation。
      final cityService = ref.read(cityServiceProvider);
      final city = pendingSearch != null
          ? await cityService.selectSearchResult(pendingSearch)
          : await cityService.commitResolvedLocation(pendingLocation!);

      // 2) 凭据：两个都填才保存，否则当作"跳过"（不清空已有的）。
      final host = _hostCtrl.text.trim();
      final key = _keyCtrl.text.trim();
      if (host.isNotEmpty && key.isNotEmpty) {
        await ref
            .read(credentialStoreProvider)
            .save(WeatherCredentials(host: host, apiKey: key));
      }

      // 3) 档案：defaultCityId + guideVersion=0（新用户首启引导会弹）+ 时间戳。
      await db
          .into(db.userProfiles)
          .insertOnConflictUpdate(
            UserProfilesCompanion.insert(
              id: const Value(1),
              defaultCityId: Value(city.id),
              guideVersion: const Value(0),
              createdAt: now,
              updatedAt: now,
            ),
          );

      if (!mounted) return;
      // 档案变化 → app 层切到首页（首启引导由 app 层宿主接管）。
      ref.invalidate(profileProvider);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      AppSnackBar.show(context, '保存失败，请重试');
    }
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
            icon: PhosphorRegular.buildings,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _selectedName == null ? '还没有选择城市' : '已选城市：$_selectedName',
                  key: const ValueKey('onboarding-city-selected'),
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text('先定位或搜索选一个城市，再点「开始使用」。', style: theme.textTheme.bodySmall),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    FilledButton.tonalIcon(
                      key: const ValueKey('onboarding-use-current-location'),
                      onPressed: _locating ? null : _useCurrentLocation,
                      icon: _locating
                          ? const SizedBox(
                              key: ValueKey('onboarding-location-progress'),
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(PhosphorRegular.crosshair, size: 18),
                      label: Text(_locating ? '定位中…' : '使用当前位置'),
                    ),
                    OutlinedButton.icon(
                      key: const ValueKey('onboarding-search-city'),
                      onPressed: _locating ? null : _searchCity,
                      icon: const Icon(PhosphorRegular.magnifyingGlass, size: 18),
                      label: const Text('搜索城市'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _SectionCard(
            title: '和风天气（可选）',
            subtitle: '填了会用两个数据源交叉校验；不填也能用，但气温精度可能降低。',
            icon: PhosphorRegular.cloud,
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
                        : const Icon(PhosphorRegular.plugsConnected, size: 18),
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
                '选好城市后点「开始使用」；不填 Key 也能用，之后可在设置里再补。',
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
                    borderRadius: AppThemeTokens.of(context).radii.smAll,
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
      decoration: BoxDecoration(color: bg, borderRadius: AppThemeTokens.of(context).radii.mdAll),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            ok
                ? PhosphorFill.checkCircle
                : PhosphorFill.xCircle,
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
