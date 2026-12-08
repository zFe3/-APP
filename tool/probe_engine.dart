// 引擎 v2 诊断：只读地跑新求解器，检查 11 个症状是否消失。
// 用法：E:\dev\flutter\bin\cache\dart-sdk\bin\dart.exe run tool\probe_engine.dart
// ignore_for_file: avoid_print
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/models.dart';
import 'package:student_overview/domain/outfit_engine.dart';
import 'package:student_overview/domain/thermal_model.dart';

const _p = ThermalParams();
const _engine = OutfitEngine(_p);

OutfitSolution at(double t,
        {int wind = 2,
        double pop = 0,
        Activity act = Activity.lesson,
        PeVenue? venue}) =>
    _engine.solve(
      wardrobe: demoWardrobe,
      weather: WeatherInput(
        feelsC: t,
        windScale: wind,
        precipProb: pop,
        activity: act,
        peVenue: venue,
      ),
    )!;

String d(OutfitSolution s) =>
    '${s.base.name}/${s.outer?.name ?? "—"}/'
    '${s.bottom?.name ?? "—"}${s.shell != null ? " +${s.shell!.name}" : ""}'
    '${s.accessories.isEmpty ? "" : " 〔${s.accessories.map((a) => a.name).join("·")}〕"}';

String zs(OutfitSolution s) {
  final z = s.zones!;
  return '上${z.byZone(BodyZone.torso)!.actual.toStringAsFixed(2)}'
      '/${z.byZone(BodyZone.torso)!.needLo.toStringAsFixed(2)} '
      '臂${z.byZone(BodyZone.arms)!.actual.toStringAsFixed(2)}'
      '/${z.byZone(BodyZone.arms)!.needLo.toStringAsFixed(2)} '
      '腿${z.byZone(BodyZone.legs)!.actual.toStringAsFixed(2)}'
      '/${z.byZone(BodyZone.legs)!.needLo.toStringAsFixed(2)}';
}

/// 一个粗糙的"保暖总量"，用来看单调性
double mass(OutfitSolution s) =>
    s.garments.fold(0.0, (a, g) => a + g.warmth) +
    s.accessories.fold(0.0, (a, g) => a + g.warmth * 0.5);

void main() {
  print('════════ 1. 温度表（风 2 级） ════════');
  final temps = [for (var t = -20.0; t <= 35.0; t += 2.5) t];
  for (final t in temps) {
    final s = at(t);
    print('${t.toStringAsFixed(1).padLeft(5)}℃ ${d(s).padRight(34)} '
        '${zs(s)}  cov=${s.coverage.toStringAsFixed(2)}');
  }

  print('\n════════ 2. 支配性违规（越冷穿越少） ════════');
  var violations = 0;
  var prev = at(-20.0);
  var prevT = -20.0;
  for (var t = -19.5; t <= 35.0; t += 0.5) {
    final s = at(t);
    if (mass(s) > mass(prev) + 0.001) {
      violations++;
      print('  ${prevT.toStringAsFixed(1)}℃ ${d(prev)}  (m=${mass(prev)})  →  '
          '${t.toStringAsFixed(1)}℃ ${d(s)}  (m=${mass(s)})');
    }
    prev = s;
    prevT = t;
  }
  print('  违规 $violations 处');

  print('\n════════ 3. 15.5–17℃（原来出薄短袖+厚裤） ════════');
  for (final t in [15.0, 15.5, 16.0, 16.5, 17.0, 17.5]) {
    print('  ${t.toStringAsFixed(1)}℃  ${d(at(t))}');
  }

  print('\n════════ 4. 配件是否有温度上限 ════════');
  for (final t in [20.0, 26.0, 30.0]) {
    for (final w in [4, 6]) {
      final s = at(t, wind: w);
      print('  ${t.toStringAsFixed(0)}℃ 风$w → 保暖配件 '
          '[${s.accessories.map((a) => a.name).join("·")}] '
          '可选 [${s.optionalAccessories.map((a) => a.name).join("·")}]');
    }
  }

  print('\n════════ 5. 体育课 ════════');
  for (final t in [-15.0, -5.0, 0.0, 10.0, 15.0]) {
    for (final v in [PeVenue.outdoor, PeVenue.indoor]) {
      final s = at(t, wind: 3, act: Activity.pe, venue: v);
      print('  ${t.toStringAsFixed(0)}℃ ${v.name.padRight(7)} ${d(s)}');
      for (final ph in s.phases) {
        print('      · ${ph.label} [${ph.garmentNames}] → ${ph.action}');
      }
    }
  }

  print('\n════════ 6. 雨：连续判据 ════════');
  for (final t in [5.0, 10.0, 11.5, 12.0, 13.0, 20.0, 30.0]) {
    for (final w in [2, 4]) {
      final s = at(t, wind: w, pop: 0.9);
      print('  ${t.toStringAsFixed(1)}℃ 风$w 雨90% → ${d(s)} '
          '${s.warnings.isEmpty ? "" : "| ${s.warnings.first}"}');
    }
  }

  print('\n════════ 7. 高温段 fit 是否退化 ════════');
  for (final t in [18.0, 22.0, 25.0, 30.0, 33.0]) {
    final s = at(t);
    print('  ${t.toStringAsFixed(0)}℃ ${d(s)}  misfit='
        '${s.misfit.toStringAsFixed(3)} cov=${s.coverage.toStringAsFixed(2)}');
  }

  print('\n════════ 8. 衣柜不够时是否明说 ════════');
  final poor = demoWardrobe
      .where((c) => !['out-down-s', 'out-down-l', 'out-shell'].contains(c.id))
      .toList();
  for (final t in [-15.0, -5.0]) {
    final s = _engine.solve(
        wardrobe: poor,
        weather: WeatherInput(feelsC: t, windScale: 3))!;
    print('  ${t.toStringAsFixed(0)}℃ 无羽绒无冲锋衣 → ${d(s)} '
        'cov=${s.coverage.toStringAsFixed(2)}');
    for (final w in s.warnings) {
      print('      ! $w');
    }
  }
}
