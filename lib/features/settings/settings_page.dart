import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/constants/city_presets.dart';
import '../../data/datasources/weather/weather_clients.dart';
import '../../data/datasources/weather/weather_exception.dart';
import '../../data/db/app_database.dart';
import '../timetable/semester_settings_dialog.dart';
import '../timetable/timetable_page.dart';

/// 设置页：补/改/清和风 Key，切换城市。
///
/// 存在的理由：首启时选了"跳过"的用户必须有回头路，否则等于
/// 一次性决策——这是用户实测后提的第一个问题。
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  final _hostCtrl = TextEditingController();
  final _keyCtrl = TextEditingController();
  int _cityIndex = 0;
  bool _loading = true;
  bool _saving = false;
  bool _testing = false;
  String? _message;
  bool _messageOk = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _hostCtrl.dispose();
    _keyCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final creds = await ref.read(credentialStoreProvider).read();
    final city = await ref.read(defaultCityProvider.future);
    if (!mounted) return;
    setState(() {
      _hostCtrl.text = creds?.host ?? '';
      _keyCtrl.text = creds?.apiKey ?? '';
      final idx = kCityPresets.indexWhere((p) => p.name == city?.name);
      _cityIndex = idx >= 0 ? idx : 0;
      _loading = false;
    });
  }

  CityPreset get _preset => kCityPresets[_cityIndex];

  Future<void> _test() async {
    final creds = WeatherCredentials(
      host: _hostCtrl.text.trim(),
      apiKey: _keyCtrl.text.trim(),
    );
    if (!creds.isComplete) {
      setState(() {
        _messageOk = false;
        _message = 'Host 和 Key 都要填才能测试';
      });
      return;
    }
    setState(() {
      _testing = true;
      _message = null;
    });
    try {
      final hours = await QWeatherClient(credentials: creds).fetchHourly(
        latitude: _preset.latitude,
        longitude: _preset.longitude,
        hours: 1,
      );
      if (!mounted) return;
      setState(() {
        _messageOk = hours.isNotEmpty;
        _message = hours.isEmpty
            ? '连接成功，但没有返回数据'
            : '连接成功：${_preset.name} ${hours.first.tempC.toStringAsFixed(1)}℃';
      });
    } on WeatherException catch (e) {
      if (!mounted) return;
      setState(() {
        _messageOk = false;
        _message = e.userMessage;
      });
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _clearCredentials() async {
    await ref.read(credentialStoreProvider).clear();
    if (!mounted) return;
    setState(() {
      _hostCtrl.clear();
      _keyCtrl.clear();
      _messageOk = true;
      _message = '已清除，之后使用单源（精度可能降低）';
    });
    await _refreshWeather();
  }

  /// 学期设置：改开学日/最大周；保存后周次与首页体育课判断都按新设置走。
  Future<void> _openSemesterSettings() async {
    final sem = await ref.read(scheduleSemesterProvider.future);
    if (!mounted) return;
    final result = await showSemesterSettingsDialog(
      context,
      initialStart: sem.start,
      initialMaxWeek: sem.maxWeek,
    );
    if (result == null || !mounted) return;
    await ref.read(scheduleRepositoryProvider).saveSemester(
          start: result.start,
          maxWeek: result.maxWeek,
        );
    ref.invalidate(scheduleSemesterProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('学期设置已保存')),
    );
  }

  Future<void> _refreshWeather() async {
    final city = await ref.read(defaultCityProvider.future);
    if (city != null) {
      await ref.read(weatherRepositoryProvider).invalidateCache(
            city.id,
            DateTime.now(),
          );
    }
    ref.invalidate(credentialsProvider);
    ref.invalidate(weatherProvider);
  }

  Future<void> _save() async {
    final host = _hostCtrl.text.trim();
    final key = _keyCtrl.text.trim();
    if (host.isEmpty != key.isEmpty) {
      setState(() {
        _messageOk = false;
        _message = 'Host 和 Key 要么都填，要么都清空';
      });
      return;
    }

    setState(() {
      _saving = true;
      _message = null;
    });

    final store = ref.read(credentialStoreProvider);
    if (host.isEmpty) {
      await store.clear();
    } else {
      await store.save(WeatherCredentials(host: host, apiKey: key));
    }

    final db = ref.read(dbProvider);
    final now = DateTime.now();
    final existing = await (db.select(db.cities)
          ..where((t) => t.name.equals(_preset.name)))
        .getSingleOrNull();
    final cityId = existing?.id ??
        await db.into(db.cities).insert(CitiesCompanion.insert(
              name: _preset.name,
              admArea: Value(_preset.admArea),
              latitude: _preset.latitude,
              longitude: _preset.longitude,
              createdAt: now,
            ));

    final profile = await db.select(db.userProfiles).getSingleOrNull();
    if (profile == null) {
      await db.into(db.userProfiles).insert(UserProfilesCompanion.insert(
            id: const Value(1),
            defaultCityId: Value(cityId),
            createdAt: now,
            updatedAt: now,
          ));
    } else {
      await (db.update(db.userProfiles)..where((t) => t.id.equals(1))).write(
        UserProfilesCompanion(
          defaultCityId: Value(cityId),
          updatedAt: Value(now),
        ),
      );
    }

    // 关键：改了 Key/城市必须让今天的缓存失效，否则 TTL 内还是旧数据
    await ref.read(weatherRepositoryProvider).invalidateCache(cityId, now);
    ref.invalidate(credentialsProvider);
    ref.invalidate(profileProvider);
    ref.invalidate(defaultCityProvider);
    ref.invalidate(weatherProvider);

    if (!mounted) return;
    Navigator.of(context).maybePop();
  }

  String _semesterSubtitle(AsyncValue<({String? start, int? maxWeek})> sem) {
    final value = sem.value;
    if (value == null) return '开学日、最大周与重新导入说明';
    if (value.start == null) return '还没设开学日 · 最大第 ${value.maxWeek ?? 18} 周';
    return '开学日 ${value.start} · 最大第 ${value.maxWeek ?? 18} 周';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semester = ref.watch(scheduleSemesterProvider);
    final hasKey = _hostCtrl.text.trim().isNotEmpty &&
        _keyCtrl.text.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: const Icon(Icons.calendar_month_outlined),
                    title: const Text('我的课表'),
                    subtitle: const Text('导入课表截图，自动判断今天有没有体育课'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const TimetablePage()),
                    ),
                  ),
                ),
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    key: const ValueKey('semester-settings-entry'),
                    leading: const Icon(Icons.edit_calendar_outlined),
                    title: const Text('学期设置'),
                    subtitle: Text(_semesterSubtitle(semester)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _openSemesterSettings,
                  ),
                ),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text('和风天气（可选）',
                                  style: theme.textTheme.titleSmall),
                            ),
                            Chip(
                              visualDensity: VisualDensity.compact,
                              label: Text(hasKey ? '已配置 · 双源' : '未配置 · 单源'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '不填也能用 Open-Meteo，但气温精度可能降低。',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _hostCtrl,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'API Host',
                            hintText: 'xxxxxx.qweatherapi.com',
                            helperText: '控制台「设置」页可查，不带 https://',
                            border: OutlineInputBorder(),
                          ),
                          autocorrect: false,
                          keyboardType: TextInputType.url,
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _keyCtrl,
                          onChanged: (_) => setState(() {}),
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'API Key',
                            helperText: '存在系统加密存储里，不会上传',
                            border: OutlineInputBorder(),
                          ),
                          autocorrect: false,
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _testing ? null : _test,
                              icon: _testing
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    )
                                  : const Icon(Icons.wifi_tethering, size: 18),
                              label: Text(_testing ? '测试中…' : '测试连接'),
                            ),
                            TextButton.icon(
                              onPressed: _clearCredentials,
                              icon: const Icon(Icons.delete_outline, size: 18),
                              label: const Text('清除凭据'),
                            ),
                          ],
                        ),
                        if (_message != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _message!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: _messageOk
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.error,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('所在城市', style: theme.textTheme.titleSmall),
                        const SizedBox(height: 4),
                        Text(
                          '切城市会重新取数，缓存同时作废。',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            for (var i = 0; i < kCityPresets.length; i++)
                              ChoiceChip(
                                label: Text(kCityPresets[i].name),
                                selected: i == _cityIndex,
                                onSelected: (_) =>
                                    setState(() => _cityIndex = i),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
      bottomNavigationBar: _loading
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: Text(_saving ? '保存中…' : '保存'),
              ),
            ),
    );
  }
}
