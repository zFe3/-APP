import 'package:material_ui/material_ui.dart';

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
        '晴' => Icons.wb_sunny_outlined,
        '多云' => Icons.wb_cloudy_outlined,
        '阴' => Icons.cloud_outlined,
        '雾' => Icons.blur_on,
        '毛毛雨' || '雨' || '阵雨' => Icons.water_drop_outlined,
        '雪' => Icons.ac_unit,
        '雷雨' => Icons.thunderstorm_outlined,
        _ => Icons.cloud_queue,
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
          color: theme.colorScheme.primary,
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
