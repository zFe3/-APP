import 'package:material_ui/material_ui.dart';

import '../design_tokens.dart';
import 'mochi_icon_block.dart';

/// Mochi 天气 hero：同心圆角 **28 → 16 → 12**。
///
/// 外包（天气蓝 `--weather-outer`）圆角 28、内边距 16；内卡（白/暗卡
/// `--weather-inner`）圆角 = 28 − 16 = 12；内卡里：kicker（12/600 主色）、
/// 大数字（42/700）、现象/体感说明（11/400）、右侧 48dp 软橙天气图标块。
/// 纯展示，不碰 IO/Provider；调用方负责把数据映射成文案。
class MochiWeatherHero extends StatelessWidget {
  const MochiWeatherHero({
    super.key,
    required this.kicker,
    required this.tempText,
    required this.sub,
    required this.icon,
    this.condition,
    this.kickerKey,
    this.tempKey,
    this.subKey,
    this.footer,
    this.semanticLabel,
  });

  /// 顶部蓝字：`天气 · 晴 · 东北风 3 级`（UI 不强行写风向，调用方给文案）。
  final String kicker;

  /// 42/700 大数字：`-1°`。
  final String tempText;

  /// 现象（12/600 次文）：`晴`。
  final String? condition;

  /// 11/400 次文：`体感 -5° · 早 -3 / 午 4 / 晚 -1`。
  final String sub;

  final IconData icon;
  final Key? kickerKey;
  final Key? tempKey;
  final Key? subKey;

  /// 内卡下方的可选内容（缓存角标/风级/降水/单双源/提示/重试等）。
  final Widget? footer;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppThemeTokens.of(context);
    final mochi = tokens.mochi;
    final inner = Container(
      constraints: const BoxConstraints(minHeight: 86),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: mochi.weatherInner,
        borderRadius: BorderRadius.circular(
          AppRadius.innerOf(28, 16), // 28 − 16 = 12（下限 4）
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  kicker,
                  key: kickerKey,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: mochi.primaryText,
                    letterSpacing: 0.05,
                  ),
                ),
                const SizedBox(height: 1),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Flexible(
                      child: Text(
                        tempText,
                        key: tempKey,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.displayMedium?.copyWith(
                          fontSize: 42,
                          fontWeight: FontWeight.w700,
                          height: 44 / 42,
                          letterSpacing: -1.2,
                          color: mochi.ink,
                        ),
                      ),
                    ),
                    if (condition != null && condition!.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: Transform.translate(
                          offset: const Offset(0, -4),
                          child: Text(
                            condition!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: mochi.ink2,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 1),
                Text(
                  sub,
                  key: subKey,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: mochi.ink2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          MochiIconBlock(
            icon: icon,
            tone: MochiIconTone.orangeSoft,
            size: AppSizes.heroIconBlock,
            iconSize: 28,
            semanticLabel: semanticLabel,
          ),
        ],
      ),
    );

    return Container(
      key: const Key('mochi-weather-hero'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: mochi.weatherOuter,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          inner,
          if (footer != null) ...[
            const SizedBox(height: 10),
            footer!,
          ],
        ],
      ),
    );
  }
}
