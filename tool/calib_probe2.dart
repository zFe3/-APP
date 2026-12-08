// 第二轮试穿清单：换一批场景（大风、雨、体育课、极寒、缺衣柜、早晚温差）。
// ignore_for_file: avoid_print
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/outfit_service.dart';
import 'package:student_overview/domain/weather_digest.dart';

WeatherDigest _d(
  double feels, {
  int wind = 2,
  double pop = 0,
  double? morning,
  double? midday,
}) =>
    WeatherDigest(
      feels: feels,
      windScale: wind,
      precipProb: pop * 100,
      tempLow: feels - 2,
      tempHigh: feels + 2,
      morningFeels: morning,
      middayFeels: midday,
    );

void _show(int i, String label, OutfitRecommendation? rec) {
  if (rec == null) {
    print('$i. $label -> 无解');
    return;
  }
  final so = rec.solution;
  final upper = [
    so.base.name,
    if (so.mid != null) so.mid!.name,
    if (so.outer != null) so.outer!.name,
    if (so.shell != null) so.shell!.name,
  ].join(' + ');
  final lower = [if (so.bottomInner != null) so.bottomInner!.name, so.bottom?.name ?? '—']
      .join(' + ');
  final acc = so.accessories.map((a) => a.name).join('、');
  final shoe = rec.shoes.shoe?.name ?? '—';
  final phase = so.phases.isEmpty
      ? ''
      : ' ｜ 分阶段：${so.phases.map((p) => '${p.label}=${p.garmentNames}').join(' / ')}';
  final timeline = rec.timeline.isEmpty
      ? ''
      : ' ｜ 一天：${rec.timeline.map((p) => '${p.label}=${p.garmentNames}（${p.action}）').join(' / ')}';
  final gaps = rec.gaps.isEmpty ? '' : ' ｜ 缺口：${rec.gaps.join('；')}';
  print('$i. $label ｜ 上：$upper ｜ 下：$lower ｜ 鞋：$shoe'
      '${acc.isEmpty ? '' : ' ｜ 配件：$acc'} ｜ ${rec.fitLabel}$phase$timeline$gaps');
}

void main() {
  const s = OutfitService();

  _show(
    1,
    '−5℃ 大风 6 级 干燥',
    s.recommend(
      digest: _d(-5, wind: 6),
      wardrobe: demoWardrobe,
      shoes: demoShoes,
    ),
  );
  _show(
    2,
    '10℃ 中雨 风3',
    s.recommend(
      digest: _d(10, wind: 3, pop: 0.85),
      wardrobe: demoWardrobe,
      shoes: demoShoes,
    ),
  );
  _show(
    3,
    '体育课 25℃ 室外 风2',
    s.recommend(
      digest: _d(25),
      wardrobe: demoWardrobe,
      shoes: demoShoes,
      activity: Activity.pe,
      peVenue: PeVenue.outdoor,
    ),
  );
  _show(
    4,
    '−20℃ 极寒 晴 风2',
    s.recommend(
      digest: _d(-20),
      wardrobe: demoWardrobe,
      shoes: demoShoes,
    ),
  );

  // 5. 衣柜只剩三件：薄长袖、薄外套、牛仔裤
  final thin = demoWardrobe
      .where((c) => const ['top-long', 'out-light', 'bot-jeans'].contains(c.id))
      .toList();
  _show(
    5,
    '衣柜只剩三件（薄长袖/薄外套/牛仔裤） 14℃',
    s.recommend(digest: _d(14), wardrobe: thin, shoes: demoShoes),
  );

  // 6. 早晚温差：早 8℃、中午 20℃，白天均 14℃
  _show(
    6,
    '早晚温差：早 8℃ → 中午 20℃',
    s.recommend(
      digest: _d(14, morning: 8, midday: 20),
      wardrobe: demoWardrobe,
      shoes: demoShoes,
    ),
  );
}
