import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'data/reminders/reminder_runtime.dart';
import 'data/repositories/weather_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 时区 + 通知渠道 + WorkManager 回调。5 秒兜底：初始化失败不能拦着 App 启动。
  try {
    await ReminderRuntime.initialize().timeout(const Duration(seconds: 5));
  } catch (e, st) {
    debugPrint('[R11] reminder runtime init failed: $e\n$st');
  }

  final container = ProviderContainer();
  await _prewarmCachedMorning(container);
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const StudentOverviewApp(),
    ),
  );
}

/// 当天已有「预取好且仍在 TTL 内」的天气缓存时，先把首页依赖的
/// 天气与穿搭算完再 runApp：打开 App 首帧直接是数据，不再转圈。
///
/// 缓存旧了/没有缓存时不在这里联网（避免把启动拖到网络超时）；首页会
/// 正常加载并触发重排，通知本身仍按旧内容准点发。
Future<void> _prewarmCachedMorning(ProviderContainer container) async {
  try {
    final profile = await container.read(profileProvider.future);
    if (profile == null) return;
    final city = await container.read(defaultCityProvider.future);
    if (city == null) return;
    final cached =
        await container.read(weatherRepositoryProvider).readLatestCached(city);
    if (cached == null ||
        cached.result.status != WeatherLoadStatus.cachedFresh) {
      return;
    }
    await container.read(weatherProvider.future);
    await container.read(outfitDeckProvider.future);
  } catch (e, st) {
    debugPrint('[R11] morning prewarm skipped: $e\n$st');
  }
}
