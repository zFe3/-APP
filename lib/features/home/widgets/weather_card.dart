import 'package:material_ui/material_ui.dart';
import '../../../app/icons/phosphor_icons.dart';

import '../../../app/design_tokens.dart';
import '../../../app/widgets/app_widgets.dart';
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
    final showBadge =
        result.status != WeatherLoadStatus.fresh &&
        (result.age?.inMinutes ?? 99) >= 2;
    final alerting =
        result.status == WeatherLoadStatus.cachedStale ||
        result.status == WeatherLoadStatus.quotaExhausted ||
        result.status == WeatherLoadStatus.failed ||
        result.accuracyReduced;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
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
              if (showBadge) ...[
                const SizedBox(width: AppSpacing.sm),
                AppBadge(
                  label: result.badge,
                  tone: alerting ? AppBadgeTone.warning : AppBadgeTone.neutral,
                  icon: PhosphorRegular.clock,
                ),
              ],
            ],
          ),
          if (nowWeather != null) ...[
            const SizedBox(height: AppSpacing.sm),
            WeatherNowRow(key: const Key('weather-now'), now: nowWeather),
          ],
          const SizedBox(height: AppSpacing.md),
          // 体感大数字 + 「℃ 体感」：窄屏（420/Ahem 测试字体）整体等比缩小，
          // 高低温另起一行，不再和「气温 x ~ y ℃」挤在同一个不可折行的 Row 里。
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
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
              ],
            ),
          ),
          if (tempLow != null && tempHigh != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Icon(
                  PhosphorRegular.thermometer,
                  size: 14,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Text(
                    '气温 ${tempLow.toStringAsFixed(0)} ~ ${tempHigh.toStringAsFixed(0)} ℃',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (peakWind != null)
                AppBadge(
                  label: '$peakWind 级风',
                  icon: PhosphorRegular.wind,
                  tone: AppBadgeTone.neutral,
                ),
              if (peakPop != null)
                AppBadge(
                  label: '降水 ${peakPop.toStringAsFixed(0)}%',
                  icon: PhosphorRegular.drop,
                  tone: AppBadgeTone.neutral,
                ),
              AppBadge(
                label: weather.isDualSource ? '双源校验' : '单源',
                icon: weather.isDualSource
                    ? PhosphorFill.sealCheck
                    : PhosphorRegular.info,
                // 单源是常态（没填和风 Key 也能用），不做警告色；双源才用成功色。
                tone: weather.isDualSource
                    ? AppBadgeTone.success
                    : AppBadgeTone.neutral,
              ),
            ],
          ),
          if (result.userMessage != null) ...[
            const SizedBox(height: AppSpacing.md),
            AppReveal(
              child: _Notice(text: result.userMessage!, warning: alerting),
            ),
          ],
          if (onRetry != null && result.status != WeatherLoadStatus.fresh) ...[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerRight,
              child: PressScale(
                child: TextButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(PhosphorRegular.arrowsClockwise, size: 18),
                  label: const Text('刷新'),
                ),
              ),
            ),
          ],
        ],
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
    final (icon, title) = switch (result.status) {
      WeatherLoadStatus.quotaExhausted => (
        PhosphorRegular.hourglassLow,
        '今日查询次数已用完',
      ),
      WeatherLoadStatus.failed => (PhosphorRegular.cloudX, '天气获取失败'),
      _ => (PhosphorRegular.question, '暂无天气数据'),
    };

    return AppCard(
      padding: EdgeInsets.zero,
      child: EmptyState(
        icon: icon,
        title: title,
        message: result.userMessage,
        compact: true,
        padding: const EdgeInsets.all(AppSpacing.xxl),
        actions: onRetry == null
            ? null
            : [
                PressScale(
                  child: OutlinedButton(
                    onPressed: onRetry,
                    child: const Text('重试'),
                  ),
                ),
              ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text, required this.warning});

  final String text;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final sem = AppSemanticColors.of(context);
    final bg = warning ? sem.warningContainer : sem.infoContainer;
    final fg = warning ? sem.onWarningContainer : sem.onInfoContainer;
    final iconColor = warning ? sem.warning : sem.info;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(color: bg, borderRadius: AppThemeTokens.of(context).radii.smAll),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            warning ? PhosphorRegular.warning : PhosphorRegular.info,
            size: 16,
            color: iconColor,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: fg),
            ),
          ),
        ],
      ),
    );
  }
}
