import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/city_providers.dart';
import '../../app/providers.dart';
import '../../core/constants/city_presets.dart';
import '../../data/datasources/weather/weather_clients.dart';
import '../../data/datasources/weather/weather_exception.dart';
import '../../data/db/app_database.dart';
import '../../data/location/location_service.dart';
import '../../data/reminders/reminder_platform.dart';
import '../../domain/reminder_settings.dart';
import '../../domain/reminder_time.dart';
import '../timetable/semester_settings_dialog.dart';
import '../timetable/timetable_page.dart';
import 'city_search_dialog.dart';

/// 设置页：补/改/清和风 Key，切换城市。
///
/// 存在的理由：首启时选了"跳过"的用户必须有回头路，否则等于
/// 一次性决策——这是用户实测后提的第一个问题。
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage>
    with WidgetsBindingObserver {
  final _hostCtrl = TextEditingController();
  final _keyCtrl = TextEditingController();
  int? _cityIndex = 0;
  City? _currentCity;
  bool _presetDirty = false;
  bool _locating = false;
  bool _loading = true;
  bool _saving = false;
  bool _testing = false;
  String? _message;
  bool _messageOk = false;
  ReminderSettings _reminder = const ReminderSettings();
  ReminderPermissionState _reminderPermissions =
      const ReminderPermissionState.unknown();
  bool _reminderBusy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _hostCtrl.dispose();
    _keyCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 从系统通知/精确闹钟/电池设置页返回后刷新权限状态；授权变化时重排通知。
    if (state == AppLifecycleState.resumed &&
        !_loading &&
        !_reminderBusy) {
      unawaited(_refreshReminderPermissions());
    }
  }

  Future<void> _load() async {
    final creds = await ref.read(credentialStoreProvider).read();
    final city = await ref.read(defaultCityProvider.future);
    var reminder = const ReminderSettings();
    var permissions = const ReminderPermissionState.unknown();
    try {
      final service = ref.read(dailyReminderServiceProvider);
      reminder = await service.readSettings();
      permissions = await service.permissionState();
    } catch (_) {
      // 平台能力异常不能让设置页打不开；页内仍可显示已有设置并重试权限。
    }
    if (!mounted) return;
    setState(() {
      _hostCtrl.text = creds?.host ?? '';
      _keyCtrl.text = creds?.apiKey ?? '';
      final idx = kCityPresets.indexWhere((p) => p.name == city?.name);
      // 有默认城市但不在预设里（GPS/搜索选定）时不高亮任何预设 chip；
      // 还没有城市时默认选第 0 个（保持首启「保存即写大连·凌水」的旧语义）。
      _cityIndex = idx >= 0 ? idx : (city == null ? 0 : null);
      _currentCity = city;
      _presetDirty = false;
      _reminder = reminder;
      _reminderPermissions = permissions;
      _loading = false;
    });
  }

  /// 「测试连接」用的坐标：优先当前选中的预设；没有预设时用当前城市，
  /// 再没有就退回第 0 个预设。
  ({String name, double latitude, double longitude}) _testTarget() {
    final idx = _cityIndex;
    if (idx != null) {
      final preset = kCityPresets[idx];
      return (
        name: preset.name,
        latitude: preset.latitude,
        longitude: preset.longitude,
      );
    }
    final city = _currentCity;
    if (city != null) {
      return (
        name: city.name,
        latitude: city.latitude,
        longitude: city.longitude,
      );
    }
    final preset = kCityPresets.first;
    return (
      name: preset.name,
      latitude: preset.latitude,
      longitude: preset.longitude,
    );
  }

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
      final target = _testTarget();
      final hours = await QWeatherClient(credentials: creds).fetchHourly(
        latitude: target.latitude,
        longitude: target.longitude,
        hours: 1,
      );
      if (!mounted) return;
      setState(() {
        _messageOk = hours.isNotEmpty;
        _message = hours.isEmpty
            ? '连接成功，但没有返回数据'
            : '连接成功：${target.name} ${hours.first.tempC.toStringAsFixed(1)}℃';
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

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  /// 刷新通知/精确闹钟权限；从系统设置页回来后若精确闹钟刚被授权/撤销，
  /// 用当前缓存把通知重排一次，保证已排的是对应的精确/不精确模式。
  Future<void> _refreshReminderPermissions() async {
    ReminderPermissionState next;
    try {
      next = await ref.read(dailyReminderServiceProvider).permissionState();
    } catch (_) {
      return;
    }
    if (!mounted) return;
    final old = _reminderPermissions;
    setState(() => _reminderPermissions = next);
    if (!_reminder.enabled) return;
    if (old.exactAlarmsAllowed == next.exactAlarmsAllowed) return;
    try {
      await ref.read(dailyReminderServiceProvider).syncFromCache(
            forceWorkReschedule: false,
          );
    } catch (e) {
      if (mounted) _snack('权限已更新，但通知重排失败：$e');
    }
  }

  Future<void> _toggleReminder(bool value) async {
    if (_reminderBusy) return;
    setState(() => _reminderBusy = true);
    final service = ref.read(dailyReminderServiceProvider);
    try {
      final next = _reminder.copyWith(enabled: value);
      await service.saveSettings(next);
      if (!mounted) return;
      setState(() => _reminder = next);

      if (value) {
        // 先申请通知权限（Android 13+ 弹系统框），再申请精确闹钟（Android 12+
        // 跳系统授权页）；被拒也不崩，syncFromCache 内部自动降级为不精确。
        final notificationGranted =
            await service.requestNotificationsPermission();
        final exactGranted = await service.requestExactAlarmsPermission();
        await service.syncFromCache(forceWorkReschedule: true);
        final permissions = await service.permissionState();
        if (!mounted) return;
        setState(() => _reminderPermissions = permissions);
        if (!notificationGranted) {
          _snack('已开启，但通知权限未授权：请点「去开启」');
        } else if (permissions.requiresExactAlarmPermission &&
            (!exactGranted || !permissions.exactAlarmsAllowed)) {
          _snack('已开启，但精确闹钟未授权：可能晚几分钟');
        } else {
          _snack('每日提醒已开启：每天 ${next.timeLabel} 一条总览');
        }
      } else {
        await service.disable();
        final permissions = await service.permissionState();
        if (!mounted) return;
        setState(() => _reminderPermissions = permissions);
        _snack('每日提醒已关闭');
      }
    } catch (e) {
      if (mounted) _snack('保存失败：$e');
    } finally {
      if (mounted) setState(() => _reminderBusy = false);
    }
  }

  Future<void> _pickReminderTime() async {
    if (_reminderBusy) return;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _reminder.hour, minute: _reminder.minute),
      // 直接进入输入模式：改到任意分钟不用拖表盘；24 小时制，文案中文。
      initialEntryMode: TimePickerEntryMode.input,
      helpText: '选择通知时间',
      cancelText: '取消',
      confirmText: '确定',
      hourLabelText: '时',
      minuteLabelText: '分',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _reminderBusy = true);
    final service = ref.read(dailyReminderServiceProvider);
    try {
      final next = _reminder.copyWith(
        hour: picked.hour,
        minute: picked.minute,
      );
      await service.saveSettings(next);
      if (!mounted) return;
      setState(() => _reminder = next);
      if (next.enabled) {
        await service.syncFromCache(forceWorkReschedule: true);
        if (!mounted) return;
        _snack('提醒时间已改为 ${next.timeLabel}，通知与预取已重排');
      } else {
        if (!mounted) return;
        _snack('提醒时间已改为 ${next.timeLabel}（开启后生效）');
      }
    } catch (e) {
      if (mounted) _snack('保存提醒时间失败：$e');
    } finally {
      if (mounted) setState(() => _reminderBusy = false);
    }
  }

  Future<void> _openNotificationSettings() async {
    final ok = await ref
        .read(dailyReminderServiceProvider)
        .openNotificationSettings();
    if (!ok) {
      if (mounted) _snack('没能打开通知设置，请到系统设置里手动开启');
    }
    await _refreshReminderPermissions();
  }

  Future<void> _requestExactAlarm() async {
    final service = ref.read(dailyReminderServiceProvider);
    final granted = await service.requestExactAlarmsPermission();
    await _refreshReminderPermissions();
    if (!mounted) return;
    if (granted) {
      _snack('精确闹钟已授权');
    } else {
      _snack('未授权精确闹钟，已降级为不精确（可能晚几分钟）');
    }
  }

  Future<void> _openBatteryOptimization() async {
    final ok = await ref
        .read(dailyReminderServiceProvider)
        .openBatteryOptimizationSettings();
    if (!mounted) return;
    if (!ok) {
      _snack('没能打开电池优化设置，请到系统设置里手动把本应用设为不限制');
    }
  }

  Future<void> _openAutoStart() async {
    final ok =
        await ref.read(dailyReminderServiceProvider).openAutoStartSettings();
    if (!mounted) return;
    if (!ok) {
      _snack('没能打开自启动管理，请到系统设置里手动允许自启动');
    }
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

  /// GPS/搜索选定城市后的统一收尾：作废当天天气缓存、刷新城市/天气/穿搭
  /// providers，并重排每日通知。通知排程失败不影响选城市本身。
  Future<void> _applySelectedCity(City city) async {
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      await ref
          .read(weatherRepositoryProvider)
          .invalidateCache(city.id, DateTime.now());
    } catch (_) {
      // 缓存作废失败不阻塞选城市；weatherProvider 仍会按新城市重新取数。
    }
    container.invalidate(profileProvider);
    container.invalidate(defaultCityProvider);
    container.invalidate(weatherProvider);
    // 穿搭系（outfitDeck/outfit/todayOutfit/manual）依赖 weatherProvider，
    // 随上面的 invalidate 自动重算；每日通知用最新缓存内容重排一次。
    try {
      await container
          .read(dailyReminderServiceProvider)
          .syncFromCache(forceWorkReschedule: false);
    } catch (_) {
      // 通知排程失败不阻塞选城市。
    }
  }

  /// 使用当前位置：权限/定位/逆地理 → 写库设默认 → 刷新 → 提示。
  Future<void> _useCurrentLocation() async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      final outcome = await ref.read(cityServiceProvider).useCurrentLocation();
      if (!mounted) return;
      final city = outcome.city;
      if (outcome.ok && city != null) {
        await _applySelectedCity(city);
        if (!mounted) return;
        setState(() {
          _currentCity = city;
          _presetDirty = false;
          final idx = kCityPresets.indexWhere((p) => p.name == city.name);
          _cityIndex = idx >= 0 ? idx : null;
        });
        _snack(outcome.message);
        return;
      }
      switch (outcome.failure) {
        case LocationFailureKind.denied:
        case LocationFailureKind.deniedForever:
          await _showLocationPermissionDialog(outcome.message);
        case LocationFailureKind.serviceDisabled:
          await _showLocationSettingsDialog(outcome.message);
        default:
          _snack(
            outcome.message.isEmpty ? LocationMessages.failed : outcome.message,
          );
      }
    } catch (_) {
      if (mounted) _snack(LocationMessages.failed);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  /// 权限被拒/永久拒绝：中文说明 + 引导去系统设置开定位权限。
  Future<void> _showLocationPermissionDialog(String message) async {
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const ValueKey('city-location-denied-dialog'),
        title: const Text('无法使用当前位置'),
        content: Text(message.isEmpty ? LocationMessages.denied : message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            key: const ValueKey('city-open-app-settings'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('去设置'),
          ),
        ],
      ),
    );
    if (go != true || !mounted) return;
    final ok = await ref.read(locationServiceProvider).openAppSettings();
    if (!mounted) return;
    if (!ok) _snack('没能打开系统设置，请到系统设置里手动开启定位权限');
  }

  /// 定位服务关闭：中文说明 + 引导去打开系统定位。
  Future<void> _showLocationSettingsDialog(String message) async {
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const ValueKey('city-location-settings-off-dialog'),
        title: const Text('定位服务未开启'),
        content: Text(
          message.isEmpty ? LocationMessages.serviceDisabled : message,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            key: const ValueKey('city-open-location-settings'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('去开启'),
          ),
        ],
      ),
    );
    if (go != true || !mounted) return;
    final ok = await ref.read(locationServiceProvider).openLocationSettings();
    if (!mounted) return;
    if (!ok) _snack('没能打开定位设置，请到系统设置里手动打开定位');
  }

  /// 打开「搜索城市」对话框；选中后立即写库设默认并刷新。
  Future<void> _openCitySearch() async {
    if (_locating) return;
    final picked = await showCitySearchDialog(context);
    if (picked == null || !mounted) return;
    try {
      final city =
          await ref.read(cityServiceProvider).selectSearchResult(picked);
      await _applySelectedCity(city);
      if (!mounted) return;
      setState(() {
        _currentCity = city;
        _presetDirty = false;
        final idx = kCityPresets.indexWhere((p) => p.name == city.name);
        _cityIndex = idx >= 0 ? idx : null;
      });
      _snack('已切换到：${city.name}');
    } catch (_) {
      if (mounted) _snack('保存城市失败，请重试');
    }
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

    final repo = ref.read(cityRepositoryProvider);
    final existing = await repo.defaultCity();
    // 预设 chip 是「待保存」的：只有用户重新点了预设，或当前根本没有默认
    // 城市（首启/老流程）时，保存才写预设城市。GPS/搜索选定立即生效，之后
    // 按「保存」不得把它覆盖回预设。
    final writePreset = _presetDirty || existing == null;
    City? targetCity;
    var wrotePreset = false;
    if (writePreset) {
      final preset = kCityPresets[_cityIndex ?? 0];
      targetCity = await ref.read(cityServiceProvider).selectPreset(preset);
      wrotePreset = true;
    } else {
      targetCity = existing;
    }
    final city = targetCity;

    // 关键：改了 Key/城市必须让今天的缓存失效，否则 TTL 内还是旧数据
    await ref.read(weatherRepositoryProvider).invalidateCache(
          city.id,
          DateTime.now(),
        );
    ref.invalidate(credentialsProvider);
    ref.invalidate(profileProvider);
    ref.invalidate(defaultCityProvider);
    ref.invalidate(weatherProvider);

    if (!mounted) return;
    if (wrotePreset) {
      setState(() {
        _currentCity = city;
        _presetDirty = false;
      });
    }
    Navigator.of(context).maybePop();
  }

  String _semesterSubtitle(AsyncValue<({String? start, int? maxWeek})> sem) {
    final value = sem.value;
    if (value == null) return '开学日、最大周与重新导入说明';
    if (value.start == null) return '还没设开学日 · 最大第 ${value.maxWeek ?? 18} 周';
    return '开学日 ${value.start} · 最大第 ${value.maxWeek ?? 18} 周';
  }

  Widget _buildReminderCard(ThemeData theme) {
    final perms = _reminderPermissions;
    final enabled = _reminder.enabled;
    final notificationGranted = perms.notificationsEnabled;
    final exactWarning = perms.requiresExactAlarmPermission &&
        !perms.exactAlarmsAllowed;
    final String exactStatus;
    if (!perms.requiresExactAlarmPermission) {
      exactStatus = perms.androidSdkInt == 0
          ? '状态未知'
          : '无需额外授权（Android 10 及以下）';
    } else if (perms.exactAlarmsAllowed) {
      exactStatus = '已授权';
    } else {
      exactStatus = '未授权精确闹钟，可能晚几分钟';
    }

    return Card(
      key: const ValueKey('daily-reminder-card'),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.notifications_active_outlined, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('每日提醒', style: theme.textTheme.titleSmall),
                ),
                Switch(
                  key: const ValueKey('daily-reminder-switch'),
                  value: enabled,
                  onChanged: _reminderBusy ? null : _toggleReminder,
                ),
              ],
            ),
            Text(
              enabled
                  ? '每天 ${_reminder.timeLabel} 一条今日总览，低打扰渠道'
                  : '已关闭 · 打开后每天 ${_reminder.timeLabel} 一条今日总览',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 2),
            ListTile(
              key: const ValueKey('daily-reminder-time'),
              contentPadding: EdgeInsets.zero,
              dense: true,
              enabled: !_reminderBusy,
              leading: const Icon(Icons.schedule_outlined),
              title: const Text('通知时间'),
              subtitle: Text(
                '每天 ${_reminder.timeLabel} 通知 · '
                '${_reminder.prefetchLabel} 自动预取（提前 $kPrefetchLeadMinutes 分钟）',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_reminder.timeLabel, style: theme.textTheme.titleMedium),
                  const SizedBox(width: 2),
                  const Icon(Icons.chevron_right),
                ],
              ),
              onTap: _reminderBusy ? null : _pickReminderTime,
            ),
            const Divider(height: 1),
            const SizedBox(height: 6),
            _PermissionRow(
              key: const ValueKey('reminder-permission-notification'),
              icon: Icons.notifications_outlined,
              label: '通知权限',
              ok: notificationGranted,
              status: notificationGranted ? '已授权' : '未授权，去开启',
              action: notificationGranted
                  ? null
                  : TextButton(
                      key: const ValueKey('reminder-notification-settings'),
                      onPressed:
                          _reminderBusy ? null : _openNotificationSettings,
                      child: const Text('去开启'),
                    ),
            ),
            _PermissionRow(
              key: const ValueKey('reminder-permission-exact'),
              icon: Icons.alarm_on_outlined,
              label: '精确闹钟',
              ok: perms.exactReady,
              status: exactStatus,
              action: exactWarning
                  ? TextButton(
                      key: const ValueKey('reminder-exact-alarm-settings'),
                      onPressed: _reminderBusy ? null : _requestExactAlarm,
                      child: const Text('去授权'),
                    )
                  : null,
            ),
            if (enabled && !notificationGranted) ...[
              const SizedBox(height: 4),
              Text(
                '提醒已开启，但通知权限未授权，系统不会弹出通知；请点上方「去开启」。',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.error),
              ),
            ],
            if (enabled && exactWarning) ...[
              const SizedBox(height: 4),
              Text(
                '提醒已开启，但精确闹钟未授权，将降级为不精确（可能晚几分钟）。',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              '华为/荣耀手机请把本应用加入电池优化白名单并允许自启动，'
              '否则 06:40 的预取可能被系统跳过；通知本身已提前排好，'
              '仍会按上次结果准点发出，只是内容可能旧一点。',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                OutlinedButton.icon(
                  key: const ValueKey('reminder-battery-optimization'),
                  onPressed: _reminderBusy ? null : _openBatteryOptimization,
                  icon: const Icon(Icons.battery_saver_outlined, size: 18),
                  label: const Text('电池优化白名单'),
                ),
                OutlinedButton.icon(
                  key: const ValueKey('reminder-autostart'),
                  onPressed: _reminderBusy ? null : _openAutoStart,
                  icon: const Icon(Icons.play_circle_outline, size: 18),
                  label: const Text('自启动'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 「所在城市」卡片：当前城市 + 使用当前位置 + 8 预设 + 搜索城市入口。
  ///
  /// 预设 chip 仍是「待保存」（点底部保存才写库）；「使用当前位置」与
  /// 「搜索城市」选定后立即写库并设默认，之后按保存不会覆盖回预设。
  Widget _buildCityCard(ThemeData theme) {
    final currentName = _currentCity?.name;
    return Card(
      key: const ValueKey('city-card'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('所在城市', style: theme.textTheme.titleSmall),
                ),
                Icon(
                  Icons.location_on_outlined,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              currentName == null ? '当前城市：未选择' : '当前城市：$currentName',
              key: const ValueKey('city-current-label'),
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 4),
            Text(
              '切城市会重新取数，缓存同时作废。',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  key: const ValueKey('city-use-current-location'),
                  onPressed: _locating ? null : _useCurrentLocation,
                  icon: _locating
                      ? const SizedBox(
                          key: ValueKey('city-location-progress'),
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location, size: 18),
                  label: Text(_locating ? '定位中…' : '使用当前位置'),
                ),
              ],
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
                    onSelected: _locating
                        ? null
                        : (_) => setState(() {
                              _cityIndex = i;
                              _presetDirty = true;
                            }),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  key: const ValueKey('city-search-open'),
                  onPressed: _locating ? null : _openCitySearch,
                  icon: const Icon(Icons.search, size: 18),
                  label: const Text('搜索城市'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '预设城市点「保存」生效；定位或搜索选城市会立即生效。'
              '搜索只输入城市名（中文或拼音）。',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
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
                _buildReminderCard(theme),
                _buildCityCard(theme),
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

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    super.key,
    required this.icon,
    required this.label,
    required this.ok,
    required this.status,
    this.action,
  });

  final IconData icon;
  final String label;
  final bool ok;
  final String status;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(
          icon,
          size: 18,
          color: ok
              ? theme.colorScheme.primary
              : theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.bodySmall),
              Text(
                status,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: ok
                      ? theme.colorScheme.onSurfaceVariant
                      : theme.colorScheme.error,
                  fontWeight: ok ? FontWeight.normal : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        ?action,
      ],
    );
  }
}
