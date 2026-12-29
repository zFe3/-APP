import 'package:material_ui/material_ui.dart';

import '../../../app/design_tokens.dart';
import '../../../app/icons/unipage_icons.dart';
import '../../../domain/weather_condition.dart';

/// R18：当前天气现象行（晴/多云/阴/… + 当前气温/体感）。
///
/// 天气 hero 与穿搭卡共用同一份 [weatherNowOf] 口径；穿搭卡仍用本行展示
/// 「当前天气」，所以两处显示的天气现象、气温与体感逐字一致。
class WeatherNowRow extends StatelessWidget {
  const WeatherNowRow({super.key, required this.now});

  final WeatherNow now;

  /// 现象 → 图标；未识别用云朵兜底（不抛错）。
  static IconData iconFor(String phenomenon) => switch (phenomenon) {
    '晴' => UnipageIcons.sun,
    '多云' => UnipageIcons.partlyCloudy,
    '阴' => UnipageIcons.cloudy,
    '雾' => UnipageIcons.fog,
    '毛毛雨' || '雨' || '阵雨' => UnipageIcons.rain,
    '雪' => UnipageIcons.snow,
    '雷雨' => UnipageIcons.thunder,
    _ => UnipageIcons.cloudy,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          iconFor(now.phenomenon),
          size: 16,
          // 天气现象图标只用语义橙墨色（亮/暗自动切换），不只靠颜色表达状态。
          color: mochi.orangeInk,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            formatWeatherNow(now),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: mochi.ink,
            ),
          ),
        ),
      ],
    );
  }
}
