// 快速对照表：干燥天 vs 降水天，各温度下给什么。
// ignore_for_file: avoid_print
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/datasources/weather/hourly_point.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/outfit_service.dart';
import 'package:student_overview/domain/weather_digest.dart';

WeatherDigest _digest(double feels, {int wind = 2, double popPct = 10}) =>
    WeatherDigest.ofHours(feels, [
      HourlyPoint(
        localTime: DateTime(2026, 12, 7, 10),
        tempC: feels + 2,
        feelsC: feels,
        humidityPct: 40,
        windScale: wind,
        windSpeedMs: 4,
        precipProbPct: popPct,
      ),
    ]);

void main() {
  const service = OutfitService();

  void show(String label, double feels, {int wind = 2, double pop = 10}) {
    final rec = service.recommend(
      digest: _digest(feels, wind: wind, popPct: pop),
      wardrobe: demoWardrobe,
      shoes: demoShoes,
    );
    if (rec == null) {
      print('$label ${feels.toStringAsFixed(0)}℃ -> 无解');
      return;
    }
    final s = rec.solution;
    final top = [
      s.base.name,
      if (s.mid != null) s.mid!.name,
      if (s.outer != null) s.outer!.name,
      if (s.shell != null) s.shell!.name,
    ];
    final low = [
      if (s.bottomInner != null) s.bottomInner!.name,
      s.bottom?.name ?? '—',
    ];
    print('$label ${feels.toStringAsFixed(0)}℃ 风$wind 降水${pop.toStringAsFixed(0)}% -> '
        '${top.join(' + ')} / ${low.join(' + ')} / ${rec.shoes.shoe?.name ?? '—'}'
        '  [${rec.fitLabel}]${rec.rainNeedsGear ? ' 需挡雨' : ''}');
  }

  print('== 干燥（降水 10%）==');
  for (final t in [-10.0, -5.0, 0.0, 5.0, 10.0, 15.0, 18.0, 22.0, 26.0, 30.0]) {
    show('干', t);
  }
  print('\n== 降水 90% ==');
  for (final t in [-10.0, -5.0, 0.0, 5.0, 10.0, 15.0, 20.0, 25.0, 30.0]) {
    show('雨', t, pop: 90);
  }
  print('\n== 大风（风 6 级、干燥）==');
  for (final t in [-5.0, 5.0, 15.0]) {
    show('风', t, wind: 6);
  }
  print('\n== 体育课（室外、风 3）==');
  for (final t in [-5.0, 10.0, 15.0]) {
    final rec = service.recommend(
      digest: _digest(t, wind: 3),
      wardrobe: demoWardrobe,
      shoes: demoShoes,
      activity: Activity.pe,
      peVenue: PeVenue.outdoor,
    );
    final s = rec!.solution;
    print('PE ${t.toStringAsFixed(0)}℃ -> ${s.base.name} / ${s.outer?.name ?? '—'} / ${s.bottom?.name ?? '—'}，'
        '阶段 ${s.phases.length}：${s.phases.map((p) => '${p.label}[${p.garmentNames}]').join(' | ')}');
  }
}
