import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/weather_repository.dart';
import '../../../domain/weather_condition.dart';
import '../../../domain/weather_digest.dart';
import 'weather_now_row.dart';

/// 天气卡片。**纯展示组件**：只吃一个 [WeatherLoadResult]，
/// 不碰 IO、不碰 Provider，所以五种状态都能用 widget test 直接验。
class WeatherCard extends StatelessWidget {
  const WeatherCard({
    super.key,
    required this.result,
    required this.cityName,
    this.onRetry,
    this.now,
  });

  final WeatherLoadResult result;
  final String cityName;
  final VoidCallback? onRetry;

  /// "当前"时钟（测试可注入；默认本机时间）。只影响当前天气现象行。
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (!result.hasData) {
      return _EmptyState(result: result, onRetry: onRetry);
    }

    final weather = result.weather!;
    // 与穿搭算法共用同一份聚合，避免"卡片写 6 级风、推荐却说无风"
    final digest = WeatherDigest.ofHours(weather.feelsUsed, weather.hours);
    final tempLow = digest.tempLow;
    final tempHigh = digest.tempHigh;
    final peakWind = weather.hours.isEmpty ? null : digest.windScale;
    final peakPop = weather.hours.isEmpty ? null : digest.precipProb;
    // R18：当前整点天气现象 + 当前气温/体感（与穿搭卡同一口径、同一组件）。
    final nowWeather = weatherNowOf(weather.hours, now ?? DateTime.now());

    // 刚取到的缓存（分钟级）不值得提示，否则每次冷启动都跳一条黄条
    final showBadge = result.status != WeatherLoadStatus.fresh &&
        (result.age?.inMinutes ?? 99) >= 2;
    final alerting = result.status == WeatherLoadStatus.cachedStale ||
        result.status == WeatherLoadStatus.quotaExhausted ||
        result.status == WeatherLoadStatus.failed ||
        result.accuracyReduced;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    cityName,
                    style: theme.textTheme.titleMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (showBadge)
                  _Badge(text: result.badge, tone: _Tone.neutral),
              ],
            ),
            if (nowWeather != null) ...[
              const SizedBox(height: 10),
              WeatherNowRow(
                key: const Key('weather-now'),
                now: nowWeather,
              ),
            ],
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  weather.feelsUsed.toStringAsFixed(1),
                  style: theme.textTheme.displayMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6, left: 2),
                  child: Text('℃ 体感', style: theme.textTheme.titleSmall),
                ),
                const Spacer(),
                if (tempLow != null && tempHigh != null)
                  Text(
                    '气温 ${tempLow.toStringAsFixed(0)} ~ ${tempHigh.toStringAsFixed(0)} ℃',
                    style: theme.textTheme.bodyMedium,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (peakWind != null)
                  _Chip(icon: Icons.air, text: '$peakWind 级风'),
                if (peakPop != null)
                  _Chip(
                    icon: Icons.water_drop_outlined,
                    text: '降水 ${peakPop.toStringAsFixed(0)}%',
                  ),
                _Chip(
                  icon: weather.isDualSource
                      ? Icons.verified_outlined
                      : Icons.info_outline,
                  text: weather.isDualSource ? '双源校验' : '单源',
                ),
              ],
            ),
            if (result.userMessage != null) ...[
              const SizedBox(height: 14),
              _Notice(
                text: result.userMessage!,
                tone: alerting ? _Tone.warning : _Tone.neutral,
              ),
            ],
            if (onRetry != null &&
                result.status != WeatherLoadStatus.fresh) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('刷新'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.result, this.onRetry});

  final WeatherLoadResult result;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (icon, title) = switch (result.status) {
      WeatherLoadStatus.quotaExhausted => (Icons.hourglass_disabled, '今日查询次数已用完'),
      WeatherLoadStatus.failed => (Icons.cloud_off, '天气获取失败'),
      _ => (Icons.help_outline, '暂无天气数据'),
    };

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(icon, size: 36, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(title, style: theme.textTheme.titleSmall),
            if (result.userMessage != null) ...[
              const SizedBox(height: 6),
              Text(
                result.userMessage!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onRetry, child: const Text('重试')),
            ],
          ],
        ),
      ),
    );
  }
}

enum _Tone { neutral, warning }

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.tone});

  final String text;
  final _Tone tone;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = tone == _Tone.warning
        ? scheme.tertiaryContainer
        : scheme.surfaceContainerHighest;
    final fg = tone == _Tone.warning
        ? scheme.onTertiaryContainer
        : scheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(text, style: TextStyle(fontSize: 11, color: fg)),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(text, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text, required this.tone});

  final String text;
  final _Tone tone;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = tone == _Tone.warning
        ? scheme.tertiaryContainer.withValues(alpha: 0.6)
        : scheme.surfaceContainerHighest;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: Theme.of(context).textTheme.bodySmall),
    );
  }
}
