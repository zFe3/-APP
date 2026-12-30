import 'package:material_ui/material_ui.dart';

import '../../../app/design_tokens.dart';
import '../../../app/icons/unipage_icons.dart';
import '../../../app/widgets/app_widgets.dart';
import '../../../data/repositories/weather_repository.dart';
import '../../../domain/weather_condition.dart';
import '../../../domain/weather_digest.dart';
import 'weather_now_row.dart';

/// 天气 hero（Mochi）。**纯展示组件**：只吃一个 [WeatherLoadResult]，
/// 不碰 IO、不碰 Provider，所以五种状态都能用 widget test 直接验。
///
/// 映射口径（与样张一致）：
/// - kicker：`大连 · 天气 · 雨 · 3 级风`（`cityName` 为空时省前缀；`weather-now`
///   Key 保留在 kicker 上）；
/// - 大数字：当前整点气温（缺当前气温时退回白天体感）`-5°`；右侧现象 `雨`；
/// - 副文：`体感 -10°` + 早/午/晚体感（缺则退回 `气温 x ~ y ℃`）；
/// - footer：缓存角标 / 降水 / 单双源 / 提示 / 刷新。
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

  /// "当前"时钟（测试可注入；默认本机时间）。只影响当前天气现象/气温行。
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final mochi = AppThemeTokens.of(context).mochi;
    if (!result.hasData) {
      return _EmptyState(result: result, onRetry: onRetry);
    }

    final weather = result.weather!;
    // 与穿搭算法共用同一份聚合，避免"天气卡写 6 级风、推荐却说无风"
    final digest = WeatherDigest.ofHours(weather.feelsUsed, weather.hours);
    final tempLow = digest.tempLow;
    final tempHigh = digest.tempHigh;
    final peakWind = weather.hours.isEmpty ? null : digest.windScale;
    final peakPop = weather.hours.isEmpty ? null : digest.precipProb;
    // 当前整点天气现象 + 当前气温/体感（与穿搭卡同一口径、同一组件）。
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

    final city = cityName.trim();
    final wind = peakWind ?? 0;
    final kicker = <String>[
      if (city.isNotEmpty) city,
      '天气',
      if (nowWeather != null) nowWeather.phenomenon,
      wind == 0 ? '无风' : '$wind 级风',
    ].join(' · ');

    final temp = nowWeather?.tempC ?? weather.feelsUsed;
    final tempText = '${formatWeatherTemp(temp)}°';
    final condition = nowWeather?.phenomenon;

    // 副文：先体感，再「早 / 午 / 晚」；没有分时段时退回当日气温范围。
    final periodFeels = <double?>[
      digest.morningFeels,
      digest.middayFeels,
      digest.eveningFeels,
    ];
    final hasPeriodFeels = periodFeels.every((v) => v != null);
    final sub = StringBuffer('体感 ${formatWeatherTemp(weather.feelsUsed)}°');
    if (hasPeriodFeels) {
      sub.write(
        ' · 早 ${formatWeatherTemp(digest.morningFeels!)}'
        ' / 午 ${formatWeatherTemp(digest.middayFeels!)}'
        ' / 晚 ${formatWeatherTemp(digest.eveningFeels!)}',
      );
    } else if (tempLow != null && tempHigh != null) {
      sub.write(
        ' · 气温 ${formatWeatherTemp(tempLow)} ~ ${formatWeatherTemp(tempHigh)} ℃',
      );
    }

    final heroIcon = nowWeather == null
        ? UnipageIcons.weatherUnknown
        : WeatherNowRow.iconFor(nowWeather.phenomenon);

    final footer = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (showBadge)
              AppBadge(
                label: result.badge,
                tone: alerting ? AppBadgeTone.warning : AppBadgeTone.neutral,
                icon: UnipageIcons.clock,
              ),
            if (peakPop != null)
              AppBadge(
                label: '降水 ${peakPop.toStringAsFixed(0)}%',
                icon: UnipageIcons.humidity,
                tone: AppBadgeTone.neutral,
              ),
            AppBadge(
              label: weather.isDualSource ? '双源校验' : '单源',
              icon: weather.isDualSource
                  ? UnipageIcons.sealCheck
                  : UnipageIcons.info,
              // 单源是常态（没填和风 Key 也能用），不做警告色；双源才用成功色。
              tone: weather.isDualSource
                  ? AppBadgeTone.success
                  : AppBadgeTone.neutral,
            ),
            if (onRetry != null && result.status != WeatherLoadStatus.fresh)
              TextButton.icon(
                onPressed: onRetry,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, AppSizes.touchTarget),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  foregroundColor: mochi.primaryText,
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(UnipageIcons.refresh, size: 16),
                label: const Text('刷新'),
              ),
          ],
        ),
        if (result.userMessage != null) ...[
          const SizedBox(height: AppSpacing.sm),
          AppReveal(
            child: MochiNotice(
              text: result.userMessage!,
              icon: alerting ? UnipageIcons.warning : UnipageIcons.info,
              tone: alerting ? MochiNoticeTone.warning : MochiNoticeTone.info,
            ),
          ),
        ],
      ],
    );

    return MochiWeatherHero(
      kicker: kicker,
      kickerKey: const Key('weather-now'),
      tempText: tempText,
      condition: condition,
      sub: sub.toString(),
      icon: heroIcon,
      footer: footer,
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
      WeatherLoadStatus.quotaExhausted => (UnipageIcons.timer, '今日查询次数已用完'),
      WeatherLoadStatus.failed => (UnipageIcons.weatherUnknown, '天气获取失败'),
      _ => (UnipageIcons.info, '暂无天气数据'),
    };

    return MochiGroupCard(
      padding: EdgeInsets.zero,
      child: MochiErrorState(
        icon: icon,
        title: title,
        message: result.userMessage,
        compact: true,
        onRetry: onRetry,
      ),
    );
  }
}
