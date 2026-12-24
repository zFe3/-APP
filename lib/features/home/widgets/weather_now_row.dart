import 'package:material_ui/material_ui.dart';
import '../../../app/icons/phosphor_icons.dart';

import '../../../domain/weather_condition.dart';

/// R18：当前天气现象行（晴/多云/阴/… + 当前气温/体感）。
///
/// 天气卡与穿搭卡共用这一个组件与 [formatWeatherNow]，所以两处显示的
/// 天气现象、当前气温与体感逐字一致；数据由同一个 `weatherNowOf` 取。
class WeatherNowRow extends StatelessWidget {
  const WeatherNowRow({super.key, required this.now});

  final WeatherNow now;

  /// 现象 → 图标；未识别用云朵兜底（不抛错）。
  static IconData iconFor(String phenomenon) => switch (phenomenon) {
        '晴' => PhosphorRegular.sun,
        '多云' => PhosphorRegular.cloudSun,
        '阴' => PhosphorRegular.cloud,
        '雾' => PhosphorRegular.cloudFog,
        '毛毛雨' || '雨' || '阵雨' => PhosphorRegular.cloudRain,
        '雪' => PhosphorRegular.cloudSnow,
        '雷雨' => PhosphorRegular.cloudLightning,
        _ => PhosphorRegular.cloud,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          iconFor(now.phenomenon),
          size: 16,
          // B 晨光青绿：天气现象图标用琥珀 tertiary（暖色点缀；与穿搭卡/天气卡共用）。
          color: theme.colorScheme.tertiary,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            formatWeatherNow(now),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
