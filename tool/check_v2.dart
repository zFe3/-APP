// v2 自检：把 11 个症状变成可复现的判据。
// 用法：E:\dev\flutter\bin\cache\dart-sdk\bin\dart.exe run tool/check_v2.dart
// ignore_for_file: avoid_print
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/models.dart';
import 'package:student_overview/domain/outfit_engine.dart';
import 'package:student_overview/domain/thermal_model.dart';

const engine = OutfitEngine(ThermalParams());

OutfitSolution at(double t,
        {int wind = 2,
        double pop = 0,
        Activity act = Activity.lesson,
        PeVenue? venue}) =>
    engine.solve(
      wardrobe: demoWardrobe,
      weather: WeatherInput(
        feelsC: t,
        windScale: wind,
        precipProb: pop,
        activity: act,
        peVenue: venue,
      ),
    )!;

void main() {
  // ① 分区下装：温度下降，下装保暖不得变薄
  var inversions = <String>[];
  double? prevW;
  var prevT = 0.0;
  for (var t = -20.0; t <= 35.0; t += 0.5) {
    final b = (at(t).bottom?.warmth ?? 0).toDouble();
    if (prevW != null && b > prevW) {
      inversions.add('$prevT℃=${prevW.toStringAsFixed(0)} → '
          '$t℃=${b.toStringAsFixed(0)}');
    }
    prevW = b;
    prevT = t;
  }
  print('① 下装倒挂 ${inversions.length} 处 ${inversions.take(5).toList()}');

  // ② 分区覆盖：任何温度下每个部位都不该欠太多
  var worst = <String>[];
  for (var t = -20.0; t <= 35.0; t += 1.0) {
    final s = at(t);
    for (final z in s.zones!.zones) {
      if (z.isBinding && z.ratio < 0.90) {
        worst.add('$t℃ ${z.kindLabel} ${z.ratio.toStringAsFixed(2)}');
      }
    }
  }
  print('② 分区欠保暖 ${worst.length} 处 ${worst.take(6).toList()}');

  // ③ 配件不再跨季节：≥20℃ 不给保暖配件
  for (final w in [4, 6]) {
    print('③ ${20}℃ 风$w 保暖配件='
        '${at(20, wind: w).accessories.map((a) => a.name).toList()}');
  }

  // ④ 体育课极寒不裸臂
  for (final t in [-15.0, -10.0, -5.0]) {
    final s = at(t, act: Activity.pe, venue: PeVenue.outdoor);
    final arms = s.zones!.byZone(BodyZone.arms)!;
    print('④ PE $t℃ ${s.base.name}/${s.outer?.name ?? "—"} '
        '袖=${s.base.sleeve.name} 臂=${arms.actual.toStringAsFixed(2)}/'
        '${arms.needLo.toStringAsFixed(2)} 配件='
        '${s.accessories.map((a) => a.name).toList()}');
  }

  // ⑤ 降雨连续：8~22℃ 降水 90% 逐步变化，不该 0.5℃ 内翻转
  for (var t = 8.0; t <= 22.0; t += 1.0) {
    final s = at(t, pop: 0.9, wind: 4);
    print('⑤ $t℃ 雨90% → ${s.outer?.name ?? "—"} '
        '${s.reasons.any((r) => r.contains("挡雨")) ? "(挡雨)" : ""}');
  }
  // 热天大雨：不该逼出防水外壳
  for (final t in [25.0, 30.0]) {
    final s = at(t, pop: 0.96, wind: 2);
    print('⑤ $t℃ 雨96% → ${s.outer?.name ?? "—"}');
  }

  // ⑥ 高温不再假「偏厚」
  for (final t in [22.0, 25.0, 28.0, 32.0]) {
    final s = at(t);
    final b = s.zones!.binding;
    print('⑥ $t℃ binding=${b.kindLabel} '
        '${b.actual.toStringAsFixed(2)}/${b.needLo.toStringAsFixed(2)} '
        'excess=${b.excess.toStringAsFixed(3)}');
  }

  // ⑦ 抖动：±0.5℃ 方案翻转次数
  var flips = 0;
  var prev = at(-15).garmentSignature;
  for (var t = -15.0; t <= 35.0; t += 0.5) {
    final sig = at(t).garmentSignature;
    if (sig != prev) {
      flips++;
      prev = sig;
    }
  }
  print('⑦ −15~35℃ 换装段数 $flips（v1: 15）');

  // ⑧ 残缺衣柜：不给凑数解，明确说不够
  final noDown = demoWardrobe
      .where((c) => !c.name.contains('羽绒') && c.role != LayerRole.shell)
      .toList();
  final s = OutfitEngine(const ThermalParams()).solve(
    wardrobe: noDown,
    weather: const WeatherInput(feelsC: -15, windScale: 2),
  )!;
  print('⑧ 无羽绒无壳 −15℃ ${s.base.name}/${s.outer?.name ?? "—"} '
      'cov=${s.coverage.toStringAsFixed(2)} 警告=${s.warnings}');
}
