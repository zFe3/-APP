import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/city_providers.dart';
import '../../app/design_tokens.dart';
import '../../app/icons/unipage_icons.dart';
import '../../app/providers.dart';
import '../../app/widgets/app_widgets.dart';
import '../../data/datasources/weather/weather_clients.dart';
import '../../data/datasources/weather/weather_exception.dart';
import '../../data/db/app_database.dart';
import '../../data/location/location_service.dart';
import '../../data/reminders/reminder_platform.dart';
import '../../domain/reminder_settings.dart';
import '../../domain/reminder_time.dart';
import '../guide/guide_controller.dart';
import '../help/help_center_page.dart';
import '../help/help_content.dart';
import 'about_page.dart';
import 'city_location_flow.dart';
import 'city_search_dialog.dart';

/// 设置页：4 组 9 行（城市与定位 / 提醒与天气 / 使用贴士 · 帮助 / 关于）。
///
/// R28 2B 口径：
/// - 课表不再在设置（底栏课表 Tab；学期设置/导入/清空在课表顶栏）；
/// - 城市：当前城市行（`city-current-label` 值、整行 `city-search-open` 打开搜索）
///   + 使用当前位置行（`city-use-current-location`，定位中禁用并显示进度）；
/// - 提醒与天气：每日晨报提醒（行内时间 + 开关，点行改时间）、锁定换装提醒
///   （现网无业务/存储 → 明确禁用占位「暂未开放 · 后续版本接入」）、天气源、
///   和风天气 Key；凭据编辑在 `settings-credentials-sheet` 弹层，权限在
///   `settings-reminder-permissions` 弹层（组头「提醒权限」入口）；
/// - 使用贴士 · 帮助：重看新手引导、使用帮助中心；关于：关于 Unipage；
/// - 底部保存栏只保存/清空和风凭据；不写/不改城市/档案；不 pop 根 Tab。
///
/// 内容仍非懒构建（`SingleChildScrollView + Column`），首屏外文案/行也在树里。
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage>
    with WidgetsBindingObserver {
  final _hostCtrl = TextEditingController();
  final _keyCtrl = TextEditingController();

  /// 弹层内局部刷新（页面 setState 不会重建弹层 builder）：每次状态变化自增，
  /// `ValueListenableBuilder` 监听后重建弹层；弹层关闭后监听自动解除，不担心
  /// 已销毁的 State 被 setState。
  final _sheetTick = ValueNotifier<int>(0);

  City? _currentCity;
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
    _sheetTick.dispose();
    _hostCtrl.dispose();
    _keyCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 从系统通知/精确闹钟/电池设置页返回后刷新权限状态；授权变化时重排通知。
    if (state == AppLifecycleState.resumed && !_loading && !_reminderBusy) {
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
      _currentCity = city;
      _reminder = reminder;
      _reminderPermissions = permissions;
      _loading = false;
    });
  }

  /// 通知所有正在监听的设置弹层重建（凭据/提醒权限；同一时刻最多一个）。
  void _notifySheet() {
    if (!mounted) return;
    _sheetTick.value = _sheetTick.value + 1;
  }

  void _updateMessage({required bool ok, required String message}) {
    if (!mounted) return;
    setState(() {
      _messageOk = ok;
      _message = message;
    });
    _notifySheet();
  }

  Future<void> _test() async {
    if (_testing) return;
    // 先用已设城市判断：没有城市时连 Host/Key 都不必校验，直接提示去选城市。
    final city = _currentCity;
    if (city == null) {
      _updateMessage(ok: false, message: '请先设置城市（使用当前位置或搜索城市）');
      return;
    }
    final creds = WeatherCredentials(
      host: _hostCtrl.text.trim(),
      apiKey: _keyCtrl.text.trim(),
    );
    if (!creds.isComplete) {
      _updateMessage(ok: false, message: 'Host 和 Key 都要填才能测试');
      return;
    }
    setState(() {
      _testing = true;
      _message = null;
    });
    _notifySheet();
    try {
      final hours = await QWeatherClient(credentials: creds).fetchHourly(
        latitude: city.latitude,
        longitude: city.longitude,
        hours: 1,
      );
      if (!mounted) return;
      _updateMessage(
        ok: hours.isNotEmpty,
        message: hours.isEmpty
            ? '连接成功，但没有返回数据'
            : '连接成功：${city.name} ${hours.first.tempC.toStringAsFixed(1)}℃',
      );
    } on WeatherException catch (e) {
      if (!mounted) return;
      _updateMessage(ok: false, message: e.userMessage);
    } catch (_) {
      if (!mounted) return;
      _updateMessage(ok: false, message: '连接失败，请检查网络后重试');
    } finally {
      if (mounted) {
        setState(() => _testing = false);
        _notifySheet();
      }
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
    _notifySheet();
    await _refreshWeather();
  }

  void _snack(String message) {
    if (!mounted) return;
    AppSnackBar.show(context, message);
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
    _notifySheet();
    if (!_reminder.enabled) return;
    if (old.exactAlarmsAllowed == next.exactAlarmsAllowed) return;
    try {
      await ref
          .read(dailyReminderServiceProvider)
          .syncFromCache(forceWorkReschedule: false);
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
        final notificationGranted = await service
            .requestNotificationsPermission();
        final exactGranted = await service.requestExactAlarmsPermission();
        await service.syncFromCache(forceWorkReschedule: true);
        final permissions = await service.permissionState();
        if (!mounted) return;
        setState(() => _reminderPermissions = permissions);
        _notifySheet();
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
        _notifySheet();
        _snack('每日提醒已关闭');
      }
    } catch (e) {
      if (mounted) _snack('保存失败：$e');
    } finally {
      if (mounted) {
        setState(() => _reminderBusy = false);
        _notifySheet();
      }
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
      final next = _reminder.copyWith(hour: picked.hour, minute: picked.minute);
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
    final ok = await ref
        .read(dailyReminderServiceProvider)
        .openAutoStartSettings();
    if (!mounted) return;
    if (!ok) {
      _snack('没能打开自启动管理，请到系统设置里手动允许自启动');
    }
  }

  Future<void> _refreshWeather() async {
    final city = await ref.read(defaultCityProvider.future);
    if (city != null) {
      await ref
          .read(weatherRepositoryProvider)
          .invalidateCache(city.id, DateTime.now());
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
        });
        _snack(outcome.message);
        return;
      }
      await handleLocationFailure(
        context,
        ref,
        failure: outcome.failure,
        message: outcome.message,
        snack: _snack,
      );
    } catch (_) {
      if (mounted) _snack(LocationMessages.failed);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  /// 打开「搜索城市」对话框；选中后立即写库设默认并刷新。
  Future<void> _openCitySearch() async {
    if (_locating) return;
    final picked = await showCitySearchDialog(context);
    if (picked == null || !mounted) return;
    try {
      final city = await ref
          .read(cityServiceProvider)
          .selectSearchResult(picked);
      await _applySelectedCity(city);
      if (!mounted) return;
      setState(() {
        _currentCity = city;
      });
      _snack('已切换到：${city.name}');
    } catch (_) {
      if (mounted) _snack('保存城市失败，请重试');
    }
  }

  /// 保存/清空和风凭据。
  ///
  /// - 只写/清加密存储：城市由「当前城市」/「使用当前位置」即时选定并落库，
  ///   这里不写/不覆盖/不新建任何城市行，也不写 user_profiles；
  /// - 改 Key 后作废当前城市今日缓存并 invalidate 凭据/档案/城市/天气；
  /// - `closeSheet: true`（凭据弹层「保存凭据」）成功关闭弹层；底部保存栏
  ///   `closeSheet: false` 只提示「已保存」，不 pop 根 Tab。
  Future<void> _save({bool closeSheet = false}) async {
    if (_saving) return;
    final host = _hostCtrl.text.trim();
    final key = _keyCtrl.text.trim();
    if (host.isEmpty != key.isEmpty) {
      const message = 'Host 和 Key 要么都填，要么都清空';
      setState(() {
        _messageOk = false;
        _message = message;
      });
      _notifySheet();
      if (!closeSheet) _snack(message);
      return;
    }

    setState(() {
      _saving = true;
      _message = null;
    });
    _notifySheet();

    try {
      final store = ref.read(credentialStoreProvider);
      if (host.isEmpty) {
        await store.clear();
      } else {
        await store.save(WeatherCredentials(host: host, apiKey: key));
      }

      final city = _currentCity;
      if (city != null) {
        // 关键：改了 Key 必须让当前城市的今日缓存失效，否则 TTL 内还是旧数据；
        // 没有城市时没有缓存可作废，也不应造出一个城市来。
        try {
          await ref
              .read(weatherRepositoryProvider)
              .invalidateCache(city.id, DateTime.now());
        } catch (_) {
          // 缓存作废失败不阻塞保存；weatherProvider 仍会按新凭据重新取数。
        }
      }
      ref.invalidate(credentialsProvider);
      ref.invalidate(profileProvider);
      ref.invalidate(defaultCityProvider);
      ref.invalidate(weatherProvider);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _messageOk = false;
        _message = '保存失败：$e';
      });
      _notifySheet();
      if (!closeSheet) _snack('保存失败：$e');
      return;
    }

    if (!mounted) return;
    setState(() {
      _saving = false;
      _message = null;
      _messageOk = true;
    });
    _notifySheet();
    if (closeSheet) {
      Navigator.of(context).maybePop();
    }
    _snack('已保存');
  }

  /// 打开天气源凭据弹层（Host/Key/测试连接/清除/保存凭据）。
  Future<void> _openCredentialsSheet() async {
    if (!mounted) return;
    if (_message != null) {
      setState(() {
        _message = null;
        _messageOk = false;
      });
    }
    await showMochiSheet<void>(
      context,
      isScrollControlled: true,
      builder: (_) => ValueListenableBuilder<int>(
        valueListenable: _sheetTick,
        builder: (context, _, _) => _buildCredentialsSheet(context),
      ),
    );
  }

  /// 打开提醒权限弹层（通知权限/精确闹钟/电池优化/自启动）。
  Future<void> _openReminderPermissions() async {
    if (_reminderBusy) return;
    await showMochiSheet<void>(
      context,
      isScrollControlled: true,
      builder: (_) => ValueListenableBuilder<int>(
        valueListenable: _sheetTick,
        builder: (context, _, _) => _buildReminderPermissionsSheet(context),
      ),
    );
  }

  void _onCredentialChanged() {
    if (!mounted) return;
    // 页面状态（天气源/Key 行的真实状态）与弹层内徽标/提示一起刷新。
    setState(() {});
    _notifySheet();
  }

  /// 每日晨报提醒行副文：真实开关/时间 + 缺失权限的短提示（详细提示在组头）。
  String _reminderSubtitle() {
    final enabled = _reminder.enabled;
    final base = enabled
        ? '每天 ${_reminder.timeLabel} 一条今日总览'
        : '已关闭 · 打开后每天 ${_reminder.timeLabel} 一条今日总览';
    if (!enabled) return base;
    final perms = _reminderPermissions;
    final missing = <String>[];
    if (!perms.notificationsEnabled) missing.add('通知权限未授权');
    if (perms.requiresExactAlarmPermission && !perms.exactAlarmsAllowed) {
      missing.add('精确闹钟未授权');
    }
    if (missing.isEmpty) return base;
    return '$base · ${missing.join(' · ')}';
  }

  /// 「提醒与天气」组头副文：已开启且权限缺失时给出可操作提示（真实状态，不写死）。
  String? _reminderHeaderHint() {
    if (!_reminder.enabled) return null;
    final perms = _reminderPermissions;
    final hints = <String>[];
    if (!perms.notificationsEnabled) {
      hints.add('通知权限未授权，点「提醒权限」去开启');
    }
    if (perms.requiresExactAlarmPermission && !perms.exactAlarmsAllowed) {
      hints.add('精确闹钟未授权，可能晚几分钟');
    }
    return hints.isEmpty ? null : hints.join(' · ');
  }

  String _exactAlarmStatus(ReminderPermissionState perms) {
    if (!perms.requiresExactAlarmPermission) {
      return perms.androidSdkInt == 0
          ? '状态未知'
          : '无需额外授权（Android 10 及以下）';
    }
    if (perms.exactAlarmsAllowed) return '已授权';
    return '未授权精确闹钟，可能晚几分钟';
  }

  /// 凭据弹层：和风天气（可选）+ Host/Key + 测试连接/清除/保存凭据。
  Widget _buildCredentialsSheet(BuildContext context) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    final hasKey =
        _hostCtrl.text.trim().isNotEmpty && _keyCtrl.text.trim().isNotEmpty;
    return MochiSheet(
      key: const ValueKey('settings-credentials-sheet'),
      title: '天气源',
      subtitle: '和风天气 Key（可选）· 不填也能用 Open-Meteo',
      scrollable: true,
      trailing: MochiCircleIconButton(
        key: const ValueKey('settings-credentials-close'),
        icon: UnipageIcons.close,
        tooltip: '关闭',
        onPressed: () => Navigator.of(context).pop(),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '和风天气（可选）',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: mochi.ink,
                  ),
                ),
              ),
              AppBadge(
                label: hasKey ? '已配置 · 双源' : '未配置 · 单源',
                tone: hasKey ? AppBadgeTone.success : AppBadgeTone.neutral,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '不填也能用 Open-Meteo，但气温精度可能降低。',
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 11,
              color: mochi.ink2,
              height: 1.45,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            key: const ValueKey('weather-host-field'),
            controller: _hostCtrl,
            onChanged: (_) => _onCredentialChanged(),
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
            key: const ValueKey('weather-key-field'),
            controller: _keyCtrl,
            onChanged: (_) => _onCredentialChanged(),
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'API Key',
              helperText: '存在系统加密存储里，不会上传',
            ),
            autocorrect: false,
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                key: const ValueKey('weather-test-button'),
                onPressed: _testing ? null : _test,
                icon: _testing
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(UnipageIcons.sealCheck, size: 16),
                label: Text(_testing ? '测试中…' : '测试连接'),
              ),
              TextButton.icon(
                key: const ValueKey('weather-clear-button'),
                onPressed: _saving ? null : _clearCredentials,
                icon: const Icon(UnipageIcons.trash, size: 16),
                label: const Text('清除凭据'),
              ),
            ],
          ),
          if (_message != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              _message!,
              key: const ValueKey('settings-credentials-message'),
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11,
                color: _messageOk
                    ? theme.colorScheme.primary
                    : theme.colorScheme.error,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          MochiPrimaryButton(
            key: const ValueKey('weather-save-button'),
            label: '保存凭据',
            expand: true,
            onPressed: _saving ? null : () => _save(closeSheet: true),
          ),
        ],
      ),
    );
  }

  /// 提醒权限弹层：既有权限行/按钮的 Mochi 版，全部保留原 Key 与状态推导。
  Widget _buildReminderPermissionsSheet(BuildContext context) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    final perms = _reminderPermissions;
    final enabled = _reminder.enabled;
    final notificationGranted = perms.notificationsEnabled;
    final exactWarning =
        perms.requiresExactAlarmPermission && !perms.exactAlarmsAllowed;
    final exactStatus = _exactAlarmStatus(perms);
    return MochiSheet(
      key: const ValueKey('settings-reminder-permissions'),
      title: '提醒权限',
      subtitle: '到点提醒依赖通知权限；精确闹钟未授权可能晚几分钟',
      scrollable: true,
      trailing: MochiCircleIconButton(
        key: const ValueKey('settings-reminder-permissions-close'),
        icon: UnipageIcons.close,
        tooltip: '关闭',
        onPressed: () => Navigator.of(context).pop(),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PermissionRow(
            key: const ValueKey('reminder-permission-notification'),
            icon: UnipageIcons.bell,
            label: '通知权限',
            ok: notificationGranted,
            status: notificationGranted ? '已授权' : '未授权，去开启',
            action: notificationGranted
                ? null
                : TextButton(
                    key: const ValueKey('reminder-notification-settings'),
                    onPressed: _reminderBusy ? null : _openNotificationSettings,
                    child: const Text('去开启'),
                  ),
          ),
          const SizedBox(height: AppSpacing.md),
          _PermissionRow(
            key: const ValueKey('reminder-permission-exact'),
            icon: UnipageIcons.alarm,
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
            const SizedBox(height: AppSpacing.md),
            const MochiNotice(
              icon: UnipageIcons.warning,
              tone: MochiNoticeTone.danger,
              text: '提醒已开启，但通知权限未授权，系统不会弹出通知；请点上方「去开启」。',
            ),
          ],
          if (enabled && exactWarning) ...[
            const SizedBox(height: AppSpacing.md),
            const MochiNotice(
              icon: UnipageIcons.warning,
              tone: MochiNoticeTone.danger,
              text: '提醒已开启，但精确闹钟未授权，将降级为不精确（可能晚几分钟）。',
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(
            '每天 ${_reminder.timeLabel} 通知 · ${_reminder.prefetchLabel} 自动预取'
            '（提前 $kPrefetchLeadMinutes 分钟）',
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 11,
              color: mochi.ink2,
              height: 1.45,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '华为/荣耀手机请把本应用加入电池优化白名单并允许自启动，'
            '否则 ${_reminder.prefetchLabel} 的预取可能被系统跳过；通知本身已提前排好，'
            '仍会按上次结果准点发出，只是内容可能旧一点。',
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 11,
              color: mochi.ink2,
              height: 1.45,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              MochiSecondaryButton(
                key: const ValueKey('reminder-battery-optimization'),
                label: '电池优化白名单',
                icon: UnipageIcons.battery,
                onPressed: _reminderBusy ? null : _openBatteryOptimization,
                height: 44,
              ),
              MochiSecondaryButton(
                key: const ValueKey('reminder-autostart'),
                label: '自启动',
                icon: UnipageIcons.power,
                onPressed: _reminderBusy ? null : _openAutoStart,
                height: 44,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 城市与定位（2 行）：当前城市（整行打开搜索城市）+ 使用当前位置。
  Widget _buildCitySection() {
    final currentName = _currentCity?.name;
    return MochiListSection(
      key: const ValueKey('city-card'),
      children: [
        MochiListRow(
          key: const ValueKey('city-search-open'),
          leading: const MochiIconBlock(
            icon: UnipageIcons.mapPin,
            tone: MochiIconTone.blue,
          ),
          title: '当前城市',
          trailing: Text(
            currentName ?? '未选择',
            key: const ValueKey('city-current-label'),
          ),
          showChevron: true,
          onTap: _locating ? null : _openCitySearch,
          enabled: !_locating,
        ),
        MochiListRow(
          key: const ValueKey('city-use-current-location'),
          leading: const MochiIconBlock(
            icon: UnipageIcons.locate,
            tone: MochiIconTone.blue,
          ),
          title: '使用当前位置',
          subtitle: _locating ? '定位中…' : '按定位更新当前城市',
          trailing: _locating
              ? const SizedBox(
                  key: ValueKey('city-location-progress'),
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
          showChevron: !_locating,
          onTap: _locating ? null : _useCurrentLocation,
          enabled: !_locating,
          semanticLabel: '使用当前位置',
        ),
      ],
    );
  }

  /// 提醒与天气（4 行）：每日晨报提醒 / 锁定换装提醒（禁用占位）/ 天气源 / 和风天气 Key。
  Widget _buildReminderWeatherSection(
    BuildContext context, {
    required bool hasKey,
  }) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    return MochiListSection(
      children: [
        MochiListRow(
          key: const ValueKey('daily-reminder-card'),
          leading: const MochiIconBlock(
            icon: UnipageIcons.bell,
            tone: MochiIconTone.orange,
          ),
          title: '每日晨报提醒',
          subtitle: _reminderSubtitle(),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _reminder.timeLabel,
                key: const ValueKey('daily-reminder-time'),
              ),
              const SizedBox(width: 4),
              Switch(
                key: const ValueKey('daily-reminder-switch'),
                value: _reminder.enabled,
                onChanged: _reminderBusy ? null : _toggleReminder,
              ),
            ],
          ),
          onTap: _reminderBusy ? null : _pickReminderTime,
        ),
        MochiListRow(
          key: const ValueKey('locked-outfit-reminder-card'),
          leading: const MochiIconBlock(
            icon: UnipageIcons.lock,
            tone: MochiIconTone.purple,
          ),
          title: '锁定换装提醒',
          subtitle: '暂未开放 · 后续版本接入',
          trailing: const Switch(
            key: ValueKey('locked-outfit-reminder-switch'),
            value: false,
            onChanged: null,
          ),
          enabled: false,
          semanticLabel: '锁定换装提醒，暂未开放',
        ),
        MochiListRow(
          key: const ValueKey('weather-source-row'),
          leading: const MochiIconBlock(
            icon: UnipageIcons.cloudy,
            tone: MochiIconTone.blue,
          ),
          title: '天气源',
          trailing: Text(hasKey ? '和风天气' : 'Open-Meteo'),
          showChevron: true,
          onTap: _openCredentialsSheet,
        ),
        MochiListRow(
          key: const ValueKey('weather-key-row'),
          leading: const MochiIconBlock(
            icon: UnipageIcons.key,
            tone: MochiIconTone.orange,
          ),
          title: '和风天气 Key',
          trailing: Text(
            hasKey ? '已配置' : '未填写',
            key: const ValueKey('weather-key-status'),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: hasKey ? mochi.greenInk : mochi.orangeInk,
            ),
          ),
          showChevron: true,
          onTap: _openCredentialsSheet,
        ),
      ],
    );
  }

  /// 使用贴士 · 帮助（2 行）：重看新手引导 + 使用帮助中心。
  Widget _buildHelpSection() {
    return MochiListSection(
      children: [
        MochiListRow(
          key: const ValueKey('settings-guide-replay'),
          leading: const MochiIconBlock(
            icon: UnipageIcons.handTap,
            tone: MochiIconTone.purple,
          ),
          title: '重看新手引导',
          subtitle: '重新看一遍快速上手引导',
          showChevron: true,
          onTap: () => ref.read(guideControllerProvider.notifier).startReplay(),
        ),
        MochiListRow(
          key: const ValueKey('settings-help-center'),
          leading: const MochiIconBlock(
            icon: UnipageIcons.help,
            tone: MochiIconTone.blue,
          ),
          title: '使用帮助中心',
          subtitle: '功能目录与常见问题',
          showChevron: true,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const HelpCenterPage()),
          ),
        ),
      ],
    );
  }

  /// 关于（1 行）：关于 Unipage → 关于页（版本、隐私、自绘图标与开源说明）。
  Widget _buildAboutSection() {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    return MochiListSection(
      children: [
        MochiListRow(
          key: const ValueKey('settings-about-row'),
          leading: const MochiIconBlock(
            icon: UnipageIcons.info,
            tone: MochiIconTone.slate,
          ),
          title: '关于 Unipage',
          trailing: Text(
            'v$kAppVersionName',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: mochi.ink2,
            ),
          ),
          showChevron: true,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const AboutPage()),
          ),
        ),
      ],
    );
  }

  /// 设置分组：组标题（13.5/600 Mochi SectionHeader）上 20 / 下 8 + 分组卡。
  Widget _buildGroup({
    required String title,
    required Widget card,
    String? subtitle,
    Widget? trailing,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: title,
          subtitle: subtitle,
          trailing: trailing,
          padding: const EdgeInsets.only(
            top: AppSpacing.xl,
            bottom: AppSpacing.sm,
          ),
        ),
        card,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasKey =
        _hostCtrl.text.trim().isNotEmpty && _keyCtrl.text.trim().isNotEmpty;
    return Scaffold(
      appBar: AppPageAppBar(
        title: const Text('Unipage'),
        helpPage: HelpPage.settings,
      ),
      // 4 组内容全部非懒构建：首屏外的行/文案也必须在树里（测试直接 find），
      // 因此用 SingleChildScrollView + Column 而不是懒 ListView。
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : MochiLargeTitlePage(
              title: '设置',
              subtitle: '把一页调成你的 · v$kAppVersionName',
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  0,
                  AppSpacing.page,
                  AppSpacing.xxl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildGroup(
                      title: '城市与定位',
                      card: _buildCitySection(),
                    ),
                    _buildGroup(
                      title: '提醒与天气',
                      subtitle: _reminderHeaderHint(),
                      card: _buildReminderWeatherSection(
                        context,
                        hasKey: hasKey,
                      ),
                      trailing: TextButton(
                        key: const ValueKey('reminder-permissions-open'),
                        onPressed:
                            _reminderBusy ? null : _openReminderPermissions,
                        child: const Text('提醒权限'),
                      ),
                    ),
                    _buildGroup(
                      title: '使用贴士 · 帮助',
                      card: _buildHelpSection(),
                    ),
                    _buildGroup(title: '关于', card: _buildAboutSection()),
                  ],
                ),
              ),
            ),
      // 底部保存栏固定在 bottomNavigationBar：只保存天气源凭据；提醒/定位/
      // 搜索各自即时生效；不挪进滚动区、不在弹层里重复放保存。
      bottomNavigationBar: _loading
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: PressScale(
                child: FilledButton(
                  key: const ValueKey('settings-save-button'),
                  onPressed: _saving ? null : () => _save(),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: Text(_saving ? '保存中…' : '保存'),
                ),
              ),
            ),
    );
  }
}

/// 权限行：图标块 + 权限名/状态 + 动作（去开启/去授权）；Key 由调用方给。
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
    final mochi = AppThemeTokens.of(context).mochi;
    final sem = AppSemanticColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        MochiIconBlock(
          icon: icon,
          tone: ok ? MochiIconTone.greenSoft : MochiIconTone.orangeSoft,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: mochi.ink,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                status,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: ok ? mochi.ink2 : sem.danger,
                  fontWeight: ok ? FontWeight.w400 : FontWeight.w600,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        if (action != null) ...[const SizedBox(width: 8), action!],
      ],
    );
  }
}
