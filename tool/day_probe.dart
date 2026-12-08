// 一天里的温差：看一条完整时间线长什么样。
// 用法：E:\dev\flutter\bin\cache\dart-sdk\bin\dart.exe run tool\day_probe.dart
// ignore_for_file: avoid_print
import 'package:student_overview/data/datasources/weather/hourly_point.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/outfit_service.dart';
import 'package:student_overview/domain/weather_digest.dart';

HourlyPoint h(int hour, double temp, {int wind = 3, double pop = 20}) => HourlyPoint(
      localTime: DateTime(2026, 12, 7, hour),
      tempC: temp,
      feelsC: temp - 3,
      humidityPct: 40,
      windScale: wind,
      windSpeedMs: 5,
      precipProbPct: pop,
    );

void main() {
  const service = OutfitService();
  // 早 2℃ / 午 14℃ / 晚 0℃ 的冬天
  final hours = <HourlyPoint>[
    h(7, 2), h(8, 3), h(9, 5), h(11, 12), h(13, 14), h(15, 12), h(17, 4), h(18, 0),
  ];
  final digest = WeatherDigest.ofHours(8, hours);
  final rec = service.recommend(digest: digest, wardrobe: demoWardrobe, shoes: demoShoes);
  if (rec == null) {
    print('无解');
    return;
  }
  final s = rec.solution;
  print('体感：早 ${digest.morningFeels?.toStringAsFixed(1)} / '
      '午 ${digest.middayFeels?.toStringAsFixed(1)} / '
      '晚 ${digest.eveningFeels?.toStringAsFixed(1)}  基准 ${digest.commuteFeels.toStringAsFixed(1)}℃');
  print('出门装：${s.base.name} / ${s.outer?.name ?? "—"} / ${s.bottom?.name ?? "—"}'
      '${s.shell != null ? " + ${s.shell!.name}" : ""}');
  print('评价：${rec.fitLabel}    配件：${s.accessories.map((a) => a.name).join("·")}');
  print('时间线：');
  for (final p in rec.timeline) {
    print('  ${p.label}  ${p.garmentNames}');
    print('      → ${p.action}');
  }
  if (rec.timeline.isEmpty) print('  （无）');
}
