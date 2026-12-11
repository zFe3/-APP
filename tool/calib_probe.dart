// 试穿清单：给用户逐条打分用的场景表。只打印，不改任何东西。
// ignore_for_file: avoid_print
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/outfit_service.dart';
import 'package:student_overview/domain/weather_digest.dart';

WeatherDigest _d(double feels, {int wind = 2, double pop = 0}) =>
    WeatherDigest(
      feels: feels,
      windScale: wind,
      precipProb: pop * 100,
      tempLow: feels - 2,
      tempHigh: feels + 2,
    );

void main() {
  const s = OutfitService();
  final rows = <(String, double, int, double, Activity, PeVenue?)>[
    ('5℃ 阴 风2', 5, 2, 0, Activity.lesson, null),
    ('10℃ 阴 风2', 10, 2, 0, Activity.lesson, null),
    ('15℃ 晴 风2', 15, 2, 0, Activity.lesson, null),
    ('20℃ 阴 风2', 20, 2, 0, Activity.lesson, null),
    ('−10℃ 晴 风2', -10, 2, 0, Activity.lesson, null),
    ('10℃ 中雨 风3', 10, 3, 0.7, Activity.lesson, null),
    ('26℃ 晴 风2', 26, 2, 0, Activity.lesson, null),
    ('−15℃ 晴 风3', -15, 3, 0, Activity.lesson, null),
    ('体育课 15℃ 室外 风3', 15, 3, 0, Activity.pe, PeVenue.outdoor),
    ('体育课 0℃ 室外 风2', 0, 2, 0, Activity.pe, PeVenue.outdoor),
  ];

  for (var i = 0; i < rows.length; i++) {
    final (label, t, wind, pop, act, venue) = rows[i];
    final rec = s.recommend(
      digest: _d(t, wind: wind, pop: pop),
      wardrobe: demoWardrobe,
      shoes: demoShoes,
      activity: act,
      peVenue: venue,
    );
    if (rec == null) {
      print('${i + 1}. $label -> 无解');
      continue;
    }
    final so = rec.solution;
    final upper = [so.base.name, if (so.mid != null) so.mid!.name, if (so.outer != null) so.outer!.name, if (so.shell != null) so.shell!.name].join(' + ');
    final lower = [if (so.bottomInner != null) so.bottomInner!.name, so.bottom?.name ?? '—'].join(' + ');
    final acc = so.accessories.map((a) => a.name).join('、');
    final shoe = rec.shoes.shoe?.name ?? '—';
    final phase = so.phases.isEmpty
        ? ''
        : ' ｜ 分阶段：${so.phases.map((p) => '${p.label}=${p.garmentNames}').join(' / ')}';
    print('${i + 1}. $label ｜ 上：$upper ｜ 下：$lower ｜ 鞋：$shoe'
        '${acc.isEmpty ? '' : ' ｜ 配件：$acc'} ｜ ${rec.fitLabel}$phase');
  }
}
