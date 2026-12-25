import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/weather_repository.dart';
import 'providers.dart';

/// 冷启动预热的兜底时限：超时就先 `runApp`，首页按常规加载路径继续。
///
/// 正常的 cachedFresh 路径应在几百毫秒内完成；这里只防「某个 Future 卡住
/// 导致永远停在系统 splash」。
const Duration kStartupPrewarmTimeout = Duration(milliseconds: 1800);

/// 预热日志出口；测试可注入，默认 `debugPrint`。
typedef PrewarmLog = void Function(String message);

/// 当天已有「预取好且仍在 TTL 内」的天气缓存时，先把首页依赖的天气与穿搭
/// 算完再 `runApp`：打开 App 首帧直接是数据，不再转圈。
///
/// 缓存旧了/没有缓存时不在这里联网（避免把启动拖到网络超时）；首页会正常
/// 加载并触发重排，通知本身仍按旧内容准点发。
///
/// R19 补丁（冷启动挂起）：`container.read(provider.future)` 只挂一个临时
/// 监听，读到时立即关闭，于是 Riverpod 3 里这个 provider 变成「无活跃监听」
/// （paused）。`outfitDeckProvider` 的 body 在 await 之后才
/// `ref.watch(todayPeProvider)`，而 `todayPeProvider` 依赖的课表/学期查询
/// 会在 body 运行期间完成并让它变化 → `outfitDeckProvider` 被 invalidate；
/// paused 时 Riverpod 只标记「待重算」并取消当前 future 的结果投递，不调度
/// 重建 → `await ...future` 永远不返回、`runApp` 永远不执行，首帧停在系统
/// splash。所以预热期间对用到的 provider 各持一个临时监听，让依赖变化能触发
/// 重建并让同一个 future 完成；预热结束（含超时/异常）后统一关闭。
///
/// 兜底：无论根因如何，[timeout] 内必定放行——超时只打日志、不抛；任何异常
/// 也只打日志，不拦启动。
Future<void> prewarmCachedMorning(
  ProviderContainer container, {
  Duration timeout = kStartupPrewarmTimeout,
  PrewarmLog? log,
}) async {
  final logLine = log ?? debugPrint;
  final keepAlive = _PrewarmKeepAlive(container);
  final stopwatch = Stopwatch()..start();
  try {
    final warmed = await _prewarmCachedMorning(container, keepAlive).timeout(
      timeout,
      onTimeout: () {
        logLine(
          '[R11] morning prewarm timed out after ${timeout.inMilliseconds}ms; '
          'continue startup',
        );
        return false;
      },
    );
    if (warmed) {
      logLine(
        '[R11] morning prewarm done in ${stopwatch.elapsedMilliseconds}ms',
      );
    }
  } catch (e, st) {
    logLine('[R11] morning prewarm skipped: $e\n$st');
  } finally {
    keepAlive.closeAll();
  }
}

/// 返回是否真的做了预热（走了 cachedFresh 的天气 + 穿搭）；早退返回 false。
Future<bool> _prewarmCachedMorning(
  ProviderContainer container,
  _PrewarmKeepAlive keepAlive,
) async {
  final profile = await keepAlive.awaitFuture(profileProvider);
  if (profile == null) return false;
  final city = await keepAlive.awaitFuture(defaultCityProvider);
  if (city == null) return false;
  final cached = await container
      .read(weatherRepositoryProvider)
      .readLatestCached(city);
  if (cached == null || cached.result.status != WeatherLoadStatus.cachedFresh) {
    return false;
  }
  await keepAlive.awaitFuture(weatherProvider);
  await keepAlive.awaitFuture(outfitDeckProvider);
  return true;
}

/// 预热期间维持 provider 活跃的临时监听集合。
///
/// 只在 `container.read(provider.future)` 之前挂空监听，不改变 provider 的
/// 计算内容；预热整体结束（正常/超时/异常）时在 [closeAll] 统一关闭。
class _PrewarmKeepAlive {
  _PrewarmKeepAlive(this._container);

  final ProviderContainer _container;
  final List<ProviderSubscription<Object?>> _subscriptions = [];
  var _closed = false;

  /// 挂着临时监听等 [provider] 的 `.future` 完成。
  Future<T> awaitFuture<T>(FutureProvider<T> provider) {
    // 外层已超时放行并 closeAll 之后，后台仍在跑的预热链可能继续走到这里：
    // 不再新增监听，避免留下永不关闭的订阅。
    if (_closed) return _container.read(provider.future);
    _subscriptions.add(
      _container.listen<AsyncValue<T>>(
        provider,
        (_, _) {},
        fireImmediately: true,
      ),
    );
    return _container.read(provider.future);
  }

  void closeAll() {
    _closed = true;
    for (final subscription in _subscriptions) {
      subscription.close();
    }
    _subscriptions.clear();
  }
}
