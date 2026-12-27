import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/fitting.dart';
import 'package:student_overview/domain/models.dart';
import 'package:student_overview/domain/outfit_engine.dart';
import 'package:student_overview/domain/outfit_service.dart';
import 'package:student_overview/domain/outfit_view.dart';
import 'package:student_overview/domain/thermal_model.dart';
import 'package:student_overview/domain/weather_context.dart';
import 'package:student_overview/domain/weather_digest.dart';

/// R27 W1：穿衣标准 −0.06 clo（`ThermalParams.demandOffsetClo`）。
///
/// 口径：只降**躯干/上肢/下肢**的总需求，先加风再减偏移、最后与 0 取大；
/// 头颈/手/脚、配件触发阈值、舒适带常量、惩罚权重、风/雨/PE/安全上限、
/// rBias 与 `OutfitEngine`/`OutfitService`/`evaluateFitting` 公式全部不动。
/// `demandOffsetClo: 0` 必须逐项回到 R26 旧口径（用旧常量做回归锚）。
void main() {
  const p = ThermalParams();
  const p0 = ThermalParams(demandOffsetClo: 0);
  const offset = -0.06;

  const temps = [-30.0, -10.0, 0.0, 10.0, 20.0, 26.0];
  const windStresses = [0.0, 1.0, 2.0, 3.0, 5.0];
  const zones = [BodyZone.torso, BodyZone.arms, BodyZone.legs];

  double oldTorso(double t, double w) =>
      p.torsoThermal(t) + p.torsoWindBonus * w;
  double oldArms(double t) => p.armsThermal(t);
  double oldLegs(double t) => p.legsThermal(t);

  double bandHiRef(double need) =>
      math.max(p.bandFloor, need * p.bandScale + p.bandSlack);
  double legBandHiRef(double need) =>
      math.max(p.bandFloor, need * p.legBandScale + p.legBandSlack);

  // 固定夹具：仅用 demoWardrobe 里的真实 item id，方便与引擎/评估对齐。
  const longtee = ClothingItem(
      id: 'top-longtee', name: '薄长袖', role: LayerRole.base, warmth: 4);
  const thickPants = ClothingItem(
      id: 'bot-thick', name: '厚裤子', role: LayerRole.bottom, warmth: 7);

  OutfitPartView part(String id, OutfitPartSlot slot) =>
      outfitPartFromClothing(
          demoWardrobe.firstWhere((c) => c.id == id), slot);

  OutfitView viewOf(List<OutfitPartView> parts) => OutfitView(
        parts: parts,
        fitLabel: '',
        windScale: 2,
        precipProb: 0,
        feels: 0,
        showFeels: false,
        isPe: false,
      );

  final ctx = FittingContext(wardrobe: demoWardrobe, shoes: demoShoes);

  // ── 热学需求 ──────────────────────────────────────────────────────────

  group('穿衣标准 −0.06 clo：需求偏移', () {
    test('默认 demandOffsetClo = −0.06：躯干/上肢/下肢在 offset=0 基础上各减 0.06（含风与无风）', () {
      expect(p.demandOffsetClo, -0.06, reason: '默认口径 A：−0.06 clo');
      expect(p0.demandOffsetClo, 0.0);

      // −30/−10/0/10℃ × 风压力 0/1/2/3/5：三部位旧需求都 ≥ 0.06，不触发下限。
      for (final t in [-30.0, -10.0, 0.0, 10.0]) {
        for (final w in windStresses) {
          for (final z in zones) {
            final old = p0.needLo(z, t, w);
            final now = p.needLo(z, t, w);
            expect(old, greaterThanOrEqualTo(0.06),
                reason: '$t℃ windStress=$w $z 旧需求应 ≥ 0.06');
            expect(now, closeTo(old + offset, 1e-12),
                reason: '$t℃ windStress=$w $z 应恰减 0.06');
            expect(old - now, closeTo(0.06, 1e-12),
                reason: '$t℃ windStress=$w $z 降幅应恰为 0.06');
          }
        }
      }

      // 显式锚：无风/有风、冷/凉四档。
      expect(p.needLo(BodyZone.torso, 10, 0), closeTo(0.36, 1e-12));
      expect(p.needLo(BodyZone.torso, 10, 2), closeTo(0.44, 1e-12));
      expect(p.needLo(BodyZone.torso, 10, 5), closeTo(0.56, 1e-12));
      expect(p.needLo(BodyZone.arms, 10, 2), closeTo(0.094, 1e-12));
      expect(p.needLo(BodyZone.legs, 10, 2), closeTo(0.185, 1e-12));
      expect(p.needLo(BodyZone.torso, -10, 3), closeTo(0.68, 1e-12));
    });

    test('风叠加顺序：躯干先加风再减 offset，最后夹到 0（26℃/24℃ 边界可区分）', () {
      // 26℃：热需求 0。先加风（0.04×stress）再减 0.06 时，windStress=1 的
      // 0.04 会被夹到 0；若先减 offset 再夹 0 再加风，会得到 0.04。
      expect(p.needLo(BodyZone.torso, 26, 0), 0.0);
      expect(p.needLo(BodyZone.torso, 26, 1), 0.0,
          reason: '0 + 0.04 − 0.06 应夹到 0，而不是 0.04');
      expect(p.needLo(BodyZone.torso, 26, 2), closeTo(0.02, 1e-12));
      expect(p.needLo(BodyZone.torso, 26, 3), closeTo(0.06, 1e-12));
      expect(p.needLo(BodyZone.torso, 26, 5), closeTo(0.14, 1e-12));
      // 旧口径（offset=0）：26℃ 风 2 仍是 0.08，证明差值来自 offset 而非改风常量。
      expect(p0.needLo(BodyZone.torso, 26, 2), closeTo(0.08, 1e-12));

      // 24℃：热需求 0.05（22→26 段 smoothstep 中点）。
      expect(p.needLo(BodyZone.torso, 24, 0), 0.0, reason: '0.05 − 0.06 → 0');
      expect(p.needLo(BodyZone.torso, 24, 1), closeTo(0.03, 1e-12));
      expect(p.needLo(BodyZone.torso, 24, 2), closeTo(0.07, 1e-12));
      expect(p.needLo(BodyZone.torso, 24, 3), closeTo(0.11, 1e-12));
      expect(p.needLo(BodyZone.torso, 24, 5), closeTo(0.19, 1e-12));

      // 10℃：torso = 0.42 + 0.04×windStress − 0.06（风项不被 offset 影响）。
      for (final w in windStresses) {
        expect(p.needLo(BodyZone.torso, 10, w),
            closeTo(0.42 + 0.04 * w - 0.06, 1e-12),
            reason: '10℃ windStress=$w 应先风后 offset');
      }
    });

    test('低温/深冬不触 0：−30/−20/−15/−10/0℃ 各部位仍为正，且恰为旧值 −0.06', () {
      // −30℃ 深冬锚。
      expect(p.needLo(BodyZone.torso, -30, 0), closeTo(0.75, 1e-12));
      expect(p.needLo(BodyZone.arms, -30, 0), closeTo(0.54, 1e-12));
      expect(p.needLo(BodyZone.legs, -30, 0), closeTo(0.43, 1e-12));
      expect(p.needLo(BodyZone.torso, -30, 5), closeTo(0.95, 1e-12));

      // −10℃ / 0℃ 锚。
      expect(p.needLo(BodyZone.torso, -10, 0), closeTo(0.56, 1e-12));
      expect(p.needLo(BodyZone.arms, -10, 0), closeTo(0.374, 1e-12));
      expect(p.needLo(BodyZone.legs, -10, 0), closeTo(0.28, 1e-12));
      expect(p.needLo(BodyZone.torso, 0, 0), closeTo(0.43, 1e-12));
      expect(p.needLo(BodyZone.arms, 0, 0), closeTo(0.234, 1e-12));
      expect(p.needLo(BodyZone.legs, 0, 0), closeTo(0.26, 1e-12));

      for (final t in [-20.0, -15.0, -10.0, 0.0]) {
        for (final w in [0.0, 5.0]) {
          for (final z in zones) {
            final old = p0.needLo(z, t, w);
            final now = p.needLo(z, t, w);
            expect(now, greaterThan(0.2),
                reason: '$t℃ windStress=$w $z 深冬不应触 0（实际 $now）');
            expect(now, closeTo(old + offset, 1e-12),
                reason: '$t℃ windStress=$w $z 深冬仍应只减 0.06');
          }
        }
      }
    });

    test('高温夹到 0：arms/legs/torso 高温段 offset 后不为负，逐点等于 max(0, 旧值−0.06)', () {
      // 夹 0 触发点（旧值 > 0 但 offset 后 ≤ 0）。
      expect(p0.needLo(BodyZone.arms, 20, 0), closeTo(0.014, 1e-12));
      expect(p.needLo(BodyZone.arms, 20, 0), 0.0, reason: '0.014 − 0.06 → 0');
      expect(p.needLo(BodyZone.arms, 21, 0), 0.0);
      expect(p0.needLo(BodyZone.torso, 24, 0), closeTo(0.05, 1e-12));
      expect(p.needLo(BodyZone.torso, 24, 0), 0.0);
      expect(p0.needLo(BodyZone.legs, 25, 0), closeTo(0.0203125, 1e-12));
      expect(p.needLo(BodyZone.legs, 25, 0), 0.0);
      expect(p0.needLo(BodyZone.torso, 26, 1), closeTo(0.04, 1e-12));
      expect(p.needLo(BodyZone.torso, 26, 1), 0.0);
      // 未触 0 但接近：legs 24℃ = 0.065 − 0.06 = 0.005。
      expect(p.needLo(BodyZone.legs, 24, 0), closeTo(0.005, 1e-12));
      // 高温 + 大风仍由风推回正值：torso 30℃ windStress=2 → 0.08 − 0.06 = 0.02。
      expect(p.needLo(BodyZone.torso, 30, 2), closeTo(0.02, 1e-12));

      // 全范围扫描：−30~40℃ × 风压力 0/1/2/3/5，三部位永不为负，且恒等于
      // max(0, 旧值 − 0.06)；上限不超过旧值。
      for (var t = -30.0; t <= 40.0; t += 1.0) {
        for (final w in windStresses) {
          for (final z in zones) {
            final old = p0.needLo(z, t, w);
            final now = p.needLo(z, t, w);
            expect(now, greaterThanOrEqualTo(0.0),
                reason: '$t℃ windStress=$w $z 需求为负');
            expect(now, closeTo(math.max(0.0, old + offset), 1e-12),
                reason: '$t℃ windStress=$w $z 应夹到 max(0, 旧值−0.06)');
            expect(now, lessThanOrEqualTo(old + 1e-12));
          }
        }
      }
    });

    test('头/手/脚需求与 offset 无关：与 offset=0 完全相等', () {
      for (final t in [-30.0, -10.0, 0.0, 10.0, 20.0, 26.0, 30.0]) {
        for (final w in windStresses) {
          expect(p.needLo(BodyZone.head, t, w), p0.needLo(BodyZone.head, t, w),
              reason: '$t℃ windStress=$w 头颈需求不应变');
          expect(p.needLo(BodyZone.hands, t, w), p0.needLo(BodyZone.hands, t, w),
              reason: '$t℃ windStress=$w 手需求不应变');
          expect(p.needLo(BodyZone.feet, t, w), 0.0);
          expect(p0.needLo(BodyZone.feet, t, w), 0.0);
          // 与旧函数逐项一致。
          expect(p.needLo(BodyZone.head, t, w),
              closeTo(p.headThermal(t, w), 1e-15));
          expect(p.needLo(BodyZone.hands, t, w),
              closeTo(p.handsThermal(t, w), 1e-15));
        }
      }

      // 自定义偏移同样不碰头/手/脚。
      for (final custom in [-0.10, 0.02]) {
        final q = ThermalParams(demandOffsetClo: custom);
        expect(q.needLo(BodyZone.head, -10, 3), p0.needLo(BodyZone.head, -10, 3));
        expect(q.needLo(BodyZone.hands, -10, 3), p0.needLo(BodyZone.hands, -10, 3));
        expect(q.needLo(BodyZone.feet, -10, 3), 0.0);
      }
    });

    test('配件触发阈值常量不变；头/手需求锚与 offset=0 一致', () {
      expect(p.headAccessoryTrigger, 0.075);
      expect(p.beanieTrigger, 0.095);
      expect(p.gloveTrigger, 0.06);
      expect(p0.headAccessoryTrigger, 0.075);
      expect(p0.beanieTrigger, 0.095);
      expect(p0.gloveTrigger, 0.06);

      // 头/手需求显式锚：0℃ 无风头部 0.144 → 已过棉帽/围巾阈值；
      // −10℃ 头部 0.18（帽/围巾）、手 0.16（手套），与旧口径完全一样。
      expect(p.needLo(BodyZone.head, 0, 0), closeTo(0.144, 1e-12));
      expect(p.needLo(BodyZone.hands, 0, 0), closeTo(0.1, 1e-12));
      expect(p.needLo(BodyZone.head, -10, 0), closeTo(0.18, 1e-12));
      expect(p.needLo(BodyZone.hands, -10, 0), closeTo(0.16, 1e-12));
      expect(p.needLo(BodyZone.head, 10, 5), closeTo(0.099, 1e-12));
      expect(p.needLo(BodyZone.hands, 10, 5), closeTo(0.06, 1e-12));

      expect(p.needLo(BodyZone.head, -10, 3), p0.needLo(BodyZone.head, -10, 3));
      expect(p.needLo(BodyZone.hands, -10, 3), p0.needLo(BodyZone.hands, -10, 3));
    });

    test('bandHi/bandHiFor 随新 needLo 由同一公式派生（腿用 legBandScale/legBandSlack）', () {
      for (final t in temps) {
        for (final w in [0.0, 2.0]) {
          for (final z in zones) {
            final need = p.needLo(z, t, w);
            final expected = z == BodyZone.legs
                ? legBandHiRef(need)
                : bandHiRef(need);
            expect(p.bandHiFor(z, need), closeTo(expected, 1e-12),
                reason: '$t℃ windStress=$w $z bandHiFor');
            expect(p.bandHiFor(z, need), greaterThanOrEqualTo(p.bandFloor));
            if (z != BodyZone.legs) {
              expect(p.bandHi(need), closeTo(expected, 1e-12));
            }
          }
        }
      }

      // 默认标准下 10℃/风压力 2 的显式锚：0.36→0.526；0.094→0.1669；
      // legs 0.185→max(0.12, 0.185×1.15+0.03)=0.24275。
      expect(p.needLo(BodyZone.torso, 10, 2), closeTo(0.44, 1e-12));
      expect(p.bandHi(p.needLo(BodyZone.torso, 10, 2)), closeTo(0.634, 1e-12));
      expect(p.bandHi(p.needLo(BodyZone.arms, 10, 2)),
          closeTo(0.1669, 1e-12));
      expect(p.bandHiFor(BodyZone.legs, p.needLo(BodyZone.legs, 10, 2)),
          closeTo(0.24275, 1e-12));
      // 高温需求为 0 时 bandFloor 兜底。
      expect(p.bandHi(p.needLo(BodyZone.torso, 26, 0)), 0.12);
      expect(p.bandHiFor(BodyZone.legs, p.needLo(BodyZone.legs, 26, 0)), 0.12);
      // 同一公式对 offset=0 的旧需求也成立（bandHi 本身未被改动）。
      expect(p.bandHi(p0.needLo(BodyZone.torso, 10, 2)),
          closeTo(0.715, 1e-12));

      // 引擎体检单里的 needHi 必须与新 needLo 同源。
      final report = const OutfitEngine(ThermalParams()).inspect(
        garments: const [longtee, thickPants],
        weather: const WeatherInput(feelsC: 10, windScale: 2),
      );
      for (final f in report.zones) {
        expect(f.needHi, closeTo(p.bandHiFor(f.zone, f.needLo), 1e-12),
            reason: '${f.zone} needHi 应由同一公式派生');
      }
      expect(report.byZone(BodyZone.torso)!.needLo, closeTo(0.36, 1e-12));
      expect(report.byZone(BodyZone.torso)!.needHi, closeTo(0.526, 1e-12));
      expect(report.byZone(BodyZone.arms)!.needHi, closeTo(0.1669, 1e-12));
      expect(report.byZone(BodyZone.legs)!.needHi, closeTo(0.24275, 1e-12));
    });

    test('offset=0 与旧公式逐项一致（−30/−10/0/10/20/26℃ × 风 0/1/2/3/5 全矩阵回归锚）', () {
      for (final t in temps) {
        for (final w in windStresses) {
          expect(p0.needLo(BodyZone.torso, t, w), closeTo(oldTorso(t, w), 1e-12),
              reason: '$t℃ windStress=$w torso 旧公式');
          expect(p0.needLo(BodyZone.arms, t, w), closeTo(oldArms(t), 1e-12),
              reason: '$t℃ arms 旧公式');
          expect(p0.needLo(BodyZone.legs, t, w), closeTo(oldLegs(t), 1e-12),
              reason: '$t℃ legs 旧公式');
          expect(p0.needLo(BodyZone.head, t, w),
              closeTo(p.headThermal(t, w), 1e-15));
          expect(p0.needLo(BodyZone.hands, t, w),
              closeTo(p.handsThermal(t, w), 1e-15));
          expect(p0.needLo(BodyZone.feet, t, w), 0.0);
          // 默认参数 = 旧公式 + offset（未触 0 处）；触 0 处已由夹 0 用例覆盖。
          expect(p.needLo(BodyZone.torso, t, w),
              closeTo(math.max(0.0, oldTorso(t, w) + offset), 1e-12));
          expect(p.needLo(BodyZone.arms, t, w),
              closeTo(math.max(0.0, oldArms(t) + offset), 1e-12));
          expect(p.needLo(BodyZone.legs, t, w),
              closeTo(math.max(0.0, oldLegs(t) + offset), 1e-12));
        }
      }

      // 旧值字面锚（−30/−10/0/10/20/26℃）。
      expect(p0.needLo(BodyZone.torso, -30, 0), closeTo(0.81, 1e-12));
      expect(p0.needLo(BodyZone.arms, -30, 0), closeTo(0.6, 1e-12));
      expect(p0.needLo(BodyZone.legs, -30, 0), closeTo(0.49, 1e-12));
      expect(p0.needLo(BodyZone.torso, -10, 3), closeTo(0.74, 1e-12));
      expect(p0.needLo(BodyZone.torso, 0, 0), closeTo(0.49, 1e-12));
      expect(p0.needLo(BodyZone.arms, 0, 0), closeTo(0.294, 1e-12));
      expect(p0.needLo(BodyZone.legs, 0, 0), closeTo(0.32, 1e-12));
      expect(p0.needLo(BodyZone.torso, 10, 2), closeTo(0.5, 1e-12));
      expect(p0.needLo(BodyZone.legs, 10, 2), closeTo(0.245, 1e-12));
      expect(p0.needLo(BodyZone.torso, 20, 3), closeTo(0.28, 1e-12));
      expect(p0.needLo(BodyZone.arms, 20, 3), closeTo(0.014, 1e-12));
      expect(p0.needLo(BodyZone.legs, 20, 3), closeTo(0.165, 1e-12));
      expect(p0.needLo(BodyZone.torso, 26, 0), 0.0);
      expect(p0.needLo(BodyZone.arms, 26, 0), 0.0);
      expect(p0.needLo(BodyZone.legs, 26, 0), 0.0);
    });

    test('自定义 offset 可按公式注入（−0.10 / +0.02）；头/手不变、照常夹 0', () {
      const minus = ThermalParams(demandOffsetClo: -0.10);
      const plus = ThermalParams(demandOffsetClo: 0.02);

      // 10℃ windStress=2：旧需求 torso 0.50 / arms 0.154 / legs 0.245。
      expect(minus.needLo(BodyZone.torso, 10, 2), closeTo(0.40, 1e-12));
      expect(minus.needLo(BodyZone.arms, 10, 2), closeTo(0.054, 1e-12));
      expect(minus.needLo(BodyZone.legs, 10, 2), closeTo(0.145, 1e-12));
      expect(plus.needLo(BodyZone.torso, 10, 2), closeTo(0.52, 1e-12));
      expect(plus.needLo(BodyZone.arms, 10, 2), closeTo(0.174, 1e-12));
      expect(plus.needLo(BodyZone.legs, 10, 2), closeTo(0.265, 1e-12));

      // 夹 0 仍在下限处生效：26℃ 风压力 2（旧 torso 0.08）−0.10 → 0；+0.02 → 0.10。
      expect(minus.needLo(BodyZone.torso, 26, 2), 0.0);
      expect(plus.needLo(BodyZone.torso, 26, 2), closeTo(0.10, 1e-12));
      expect(minus.needLo(BodyZone.legs, 25, 0), 0.0);
      expect(minus.needLo(BodyZone.torso, 24, 0), 0.0);
      expect(plus.needLo(BodyZone.torso, 24, 0), closeTo(0.07, 1e-12));
      expect(minus.needLo(BodyZone.arms, 20, 0), 0.0);
      expect(plus.needLo(BodyZone.arms, 20, 0), closeTo(0.034, 1e-12));

      // 通用公式校验 + 头/手不变。
      for (final t in temps) {
        for (final w in windStresses) {
          expect(minus.needLo(BodyZone.torso, t, w),
              closeTo(math.max(0.0, oldTorso(t, w) - 0.10), 1e-12));
          expect(minus.needLo(BodyZone.arms, t, w),
              closeTo(math.max(0.0, oldArms(t) - 0.10), 1e-12));
          expect(minus.needLo(BodyZone.legs, t, w),
              closeTo(math.max(0.0, oldLegs(t) - 0.10), 1e-12));
          expect(plus.needLo(BodyZone.torso, t, w),
              closeTo(math.max(0.0, oldTorso(t, w) + 0.02), 1e-12));
          expect(plus.needLo(BodyZone.arms, t, w),
              closeTo(math.max(0.0, oldArms(t) + 0.02), 1e-12));
          expect(plus.needLo(BodyZone.legs, t, w),
              closeTo(math.max(0.0, oldLegs(t) + 0.02), 1e-12));
        }
      }
      for (final q in [minus, plus]) {
        for (final t in [-10.0, 0.0, 10.0, 26.0]) {
          expect(q.needLo(BodyZone.head, t, 2),
              closeTo(p.headThermal(t, 2), 1e-15));
          expect(q.needLo(BodyZone.hands, t, 2),
              closeTo(p.handsThermal(t, 2), 1e-15));
          expect(q.needLo(BodyZone.feet, t, 2), 0.0);
        }
      }
    });

    test('其余常量与折线锚不变：−0.06 是唯一改动', () {
      // 中性温度 / 每度斜率 / 上限。
      expect(p.tNeutralTorso, 24.0);
      expect(p.rPerDegreeTorso, 0.017);
      expect(p.maxTorsoThermal, 1.10);
      expect(p.tNeutralArms, 21.0);
      expect(p.rPerDegreeArms, 0.014);
      expect(p.maxArmsThermal, 0.60);
      expect(p.tNeutralLegs, 22.0);
      expect(p.rPerDegreeLegs, 0.0125);
      expect(p.maxLegsThermal, 0.47);
      expect(p.tNeutralHead, 12.0);
      expect(p.rPerDegreeHead, 0.012);
      expect(p.maxHeadThermal, 0.18);
      expect(p.headWindBonus, 0.015);
      expect(p.tNeutralHands, 10.0);
      expect(p.rPerDegreeHands, 0.010);
      expect(p.maxHandsThermal, 0.16);
      expect(p.handsWindBonus, 0.012);
      expect(p.torsoWindBonus, 0.04);
      // 舒适带 / 惩罚权重 / 风 / 雨 / PE / 安全上限。
      expect(p.bandScale, 1.35);
      expect(p.bandSlack, 0.04);
      expect(p.bandFloor, 0.12);
      expect(p.legBandScale, 1.15);
      expect(p.legBandSlack, 0.03);
      expect(p.wCold, 3.0);
      expect(p.wHot, 1.0);
      expect(p.wArmsHot, 0.15);
      expect(p.wTorso, 1.0);
      expect(p.wArms, 0.7);
      expect(p.wLegs, 0.9);
      expect(p.windPenetration, 0.18);
      expect(p.windPenetrationFrom, 3);
      expect(p.windStrong, 5);
      expect(p.peMetabolicBonus, 6.0);
      expect(p.peIndoorFloorC, 18.0);
      expect(p.peOutdoorDefaultBelowC, 5.0);
      expect(p.peActiveWeight, 0.65);
      expect(p.outerForbiddenAbove, 27.0);
      expect(p.insulationForbiddenAbove, 20.0);
      expect(p.shellForbiddenAbove, 24.0);
      expect(p.shellLayerMaxTemp, 4.0);
      expect(p.peShellOverInsulationMaxC, 12.0);
      expect(p.maxPieces, 5);
      expect(p.midLayerMaxTemp, 18.0);
      expect(p.bottomInnerMaxTemp, 6.0);
      expect(p.coatMidMaxTemp, 8.0);
      expect(p.tieEpsilon, 0.0015);
      expect(p.windReward, 0.03);
      expect(p.piecePenalty, 0.0006);
      expect(p.wRain, 0.30);

      // 需求函数本体锚（offset=0 时直接暴露旧折线/线性值）。
      expect(p0.needLo(BodyZone.torso, -30, 0), closeTo(0.81, 1e-12));
      expect(p0.needLo(BodyZone.torso, -20, 0), closeTo(0.77, 1e-12));
      expect(p0.needLo(BodyZone.torso, -15, 0), closeTo(0.72, 1e-12));
      expect(p0.needLo(BodyZone.torso, -10, 0), closeTo(0.62, 1e-12));
      expect(p0.needLo(BodyZone.torso, 0, 0), closeTo(0.49, 1e-12));
      expect(p0.needLo(BodyZone.torso, 10, 0), closeTo(0.42, 1e-12));
      expect(p0.needLo(BodyZone.torso, 20, 0), closeTo(0.16, 1e-12));
      expect(p0.needLo(BodyZone.torso, 26, 0), 0.0);
      expect(p0.needLo(BodyZone.legs, -30, 0), closeTo(0.49, 1e-12));
      expect(p0.needLo(BodyZone.legs, -10, 0), closeTo(0.34, 1e-12));
      expect(p0.needLo(BodyZone.legs, 10, 0), closeTo(0.245, 1e-12));
      expect(p0.needLo(BodyZone.legs, 20, 0), closeTo(0.165, 1e-12));
      expect(p0.needLo(BodyZone.legs, 26, 0), 0.0);
      expect(p.armsThermal(-30), closeTo(0.60, 1e-12));
      expect(p.armsThermal(10), closeTo(0.154, 1e-12));
      expect(p.armsThermal(20), closeTo(0.014, 1e-12));
      expect(p.armsThermal(21), 0.0);
    });
  });

  // ── 引擎 / 服务 / 评估 同参口径 ────────────────────────────────────────

  group('同参口径：OutfitEngine / OutfitService / evaluateFitting', () {
    test('OutfitEngine.inspect：needLo 含 offset，rBias 在其上叠加；arms 不吃 rBias', () {
      const garments = [longtee, thickPants];
      const weather = WeatherInput(feelsC: 10, windScale: 2); // windStress = 0

      final report = const OutfitEngine(ThermalParams())
          .inspect(garments: garments, weather: weather);
      expect(report.binding.zone, BodyZone.torso);
      expect(report.binding.needLo, closeTo(0.36, 1e-12)); // 0.42 − 0.06
      expect(report.byZone(BodyZone.arms)!.needLo, closeTo(0.094, 1e-12));
      expect(report.byZone(BodyZone.legs)!.needLo, closeTo(0.185, 1e-12));

      // rBias 叠加在「新需求」之上：0.36 + 0.10 = 0.46（不是 0.42 + 0.10）。
      final biased = const OutfitEngine(ThermalParams(), rBias: 0.10)
          .inspect(garments: garments, weather: weather);
      expect(biased.binding.zone, BodyZone.torso);
      expect(biased.binding.needLo, closeTo(0.46, 1e-12));
      expect(biased.binding.needLo, closeTo(report.binding.needLo + 0.10, 1e-12));
      expect(biased.binding.actual, closeTo(report.binding.actual, 1e-12),
          reason: 'rBias 只改需求、不改供给');
      expect(biased.byZone(BodyZone.legs)!.needLo, closeTo(0.285, 1e-12));
      expect(biased.byZone(BodyZone.arms)!.needLo, closeTo(0.094, 1e-12),
          reason: 'rBias 只作用躯干/腿，不逼人戴手套');

      final lowered = const OutfitEngine(ThermalParams(), rBias: -0.05)
          .inspect(garments: garments, weather: weather);
      expect(lowered.binding.needLo, closeTo(0.31, 1e-12));

      // offset=0 + rBias：旧口径下仍是旧需求 + rBias，差恰为 0.06。
      final oldBiased =
          const OutfitEngine(ThermalParams(demandOffsetClo: 0), rBias: 0.10)
              .inspect(garments: garments, weather: weather);
      expect(oldBiased.binding.needLo, closeTo(0.52, 1e-12));
      expect(oldBiased.binding.needLo - biased.binding.needLo,
          closeTo(0.06, 1e-12));

      // 有风时：先风后 offset，再叠 rBias（10℃ windScale 3 → windStress 0.15625）。
      const wind3 = WeatherInput(feelsC: 10, windScale: 3);
      final ws = WeatherContext.of(wind3).windStress;
      expect(ws, closeTo(0.15625, 1e-12));
      final windy = const OutfitEngine(ThermalParams(), rBias: 0.10)
          .inspect(garments: garments, weather: wind3);
      expect(windy.binding.zone, BodyZone.torso);
      expect(windy.binding.needLo,
          closeTo(0.42 + 0.04 * ws - 0.06 + 0.10, 1e-12));
      expect(windy.binding.needLo, closeTo(0.46625, 1e-12));
    });

    test('OutfitService：默认与 offset=0 的 rNeed 差 −0.06；rBias 仍叠加', () {
      const plainSvc = OutfitService();
      const oldSvc = OutfitService(params: ThermalParams(demandOffsetClo: 0));
      const d10 = WeatherDigest(feels: 10, windScale: 3, precipProb: 20);

      final rec = plainSvc.recommend(
          digest: d10, wardrobe: demoWardrobe, shoes: demoShoes)!;
      final recOld = oldSvc.recommend(
          digest: d10, wardrobe: demoWardrobe, shoes: demoShoes)!;
      // 10℃/windScale 3 这套的吃紧部位是胳膊（见下），需求 = armsThermal − offset。
      expect(rec.solution.zones!.binding.zone, BodyZone.arms);
      expect(recOld.solution.zones!.binding.zone, BodyZone.arms);
      expect(rec.solution.rNeed,
          closeTo(p.armsThermal(10) - 0.06, 1e-12));
      expect(recOld.solution.rNeed, closeTo(p.armsThermal(10), 1e-12));
      expect(recOld.solution.rNeed - rec.solution.rNeed, closeTo(0.06, 1e-12),
          reason: '默认标准比旧口径低 0.06');

      // rBias：20℃/windScale 3/降水 20% 时绑定躯干，默认标准下 +0.10 精确叠加。
      const d20 = WeatherDigest(feels: 20, windScale: 3, precipProb: 20);
      final ws3 = WeatherContext.of(const WeatherInput(feelsC: 20, windScale: 3))
          .windStress;
      expect(ws3, closeTo(0.15625, 1e-12));
      final bias0 = plainSvc.recommend(
          digest: d20, wardrobe: demoWardrobe, shoes: demoShoes)!;
      final bias1 = plainSvc.recommend(
          digest: d20,
          wardrobe: demoWardrobe,
          shoes: demoShoes,
          rBias: 0.10)!;
      expect(bias0.solution.zones!.binding.zone, BodyZone.torso);
      expect(bias1.solution.zones!.binding.zone, BodyZone.torso);
      expect(bias0.solution.rNeed,
          closeTo(p.torsoThermal(20) + p.torsoWindBonus * ws3 - 0.06, 1e-12));
      expect(bias0.solution.rNeed, closeTo(0.10625, 1e-12));
      expect(bias1.solution.rNeed, closeTo(0.20625, 1e-12));
      expect(bias1.solution.rNeed - bias0.solution.rNeed,
          closeTo(0.10, 1e-12),
          reason: 'rBias 叠加在 −0.06 之后，不改 offset 口径');
    });

    test('evaluateFitting 与 OutfitEngine.inspect 同一默认参数；offset=0 回到旧口径', () {
      final view = viewOf([
        part('top-longtee', OutfitPartSlot.upperInner),
        part('bot-thick', OutfitPartSlot.lowerOuter),
      ]);
      const weather = WeatherInput(feelsC: 10, windScale: 2);
      const garments = [longtee, thickPants];

      final ev = evaluateFitting(view: view, context: ctx, weather: weather);
      final eng = const OutfitEngine(ThermalParams())
          .inspect(garments: garments, weather: weather);
      expect(ev.rNeed, closeTo(eng.binding.needLo, 1e-12));
      expect(ev.rNeed, closeTo(0.36, 1e-12));
      expect(ev.rWear, closeTo(eng.binding.actual, 1e-12));
      expect(ev.rWear, closeTo(0.159, 1e-12));

      final old = evaluateFitting(
          view: view,
          context: ctx,
          weather: weather,
          params: const ThermalParams(demandOffsetClo: 0));
      final engOld = const OutfitEngine(ThermalParams(demandOffsetClo: 0))
          .inspect(garments: garments, weather: weather);
      expect(old.rNeed, closeTo(engOld.binding.needLo, 1e-12));
      expect(old.rNeed, closeTo(0.42, 1e-12),
          reason: 'offset=0 应逐项等同旧口径（0.42）');
      expect(old.rNeed - ev.rNeed, closeTo(0.06, 1e-12));
      expect(old.rWear, closeTo(ev.rWear, 1e-12),
          reason: '−0.06 只降需求、不改供给');

      final biased = evaluateFitting(
          view: view, context: ctx, weather: weather, rBias: 0.10);
      final engBiased = const OutfitEngine(ThermalParams(), rBias: 0.10)
          .inspect(garments: garments, weather: weather);
      expect(biased.rNeed, closeTo(engBiased.binding.needLo, 1e-12));
      expect(biased.rNeed, closeTo(0.46, 1e-12));
      expect(biased.rNeed, closeTo(ev.rNeed + 0.10, 1e-12));
    });

    test('同一套衣服：OutfitService / OutfitEngine / evaluateFitting 默认同参，offset=0 差 −0.06', () {
      const d10 = WeatherDigest(feels: 10, windScale: 3, precipProb: 20);
      final weather = fittingWeatherInput(
          commuteFeels: d10.commuteFeels,
          windScale: d10.windScale,
          precipProbPct: d10.precipProb);
      const plainSvc = OutfitService();
      const oldSvc = OutfitService(params: ThermalParams(demandOffsetClo: 0));

      // 默认服务：推荐套的 rNeed 与 evaluateFitting/OutfitEngine 同参一致。
      final rec = plainSvc.recommend(
          digest: d10, wardrobe: demoWardrobe, shoes: demoShoes)!;
      final view = OutfitView.fromRecommendation(rec);
      final ev = evaluateFitting(view: view, context: ctx, weather: weather);
      final eng = const OutfitEngine(ThermalParams())
          .inspect(garments: rec.solution.garments, weather: weather);
      expect(ev.rNeed, closeTo(rec.solution.rNeed, 1e-12));
      expect(ev.rNeed, closeTo(eng.binding.needLo, 1e-12));
      expect(ev.rNeed, closeTo(0.094, 1e-12));
      expect(ev.rWear, closeTo(rec.solution.rWear, 1e-12));

      // 旧口径服务：同一套衣服在 offset=0 下 rNeed = 0.154，默认评估 = 0.094。
      final recOld = oldSvc.recommend(
          digest: d10, wardrobe: demoWardrobe, shoes: demoShoes)!;
      final viewOld = OutfitView.fromRecommendation(recOld);
      final evOld = evaluateFitting(
          view: viewOld,
          context: ctx,
          weather: weather,
          params: const ThermalParams(demandOffsetClo: 0));
      final evDefaultOnOld = evaluateFitting(
          view: viewOld, context: ctx, weather: weather);
      final engOld = const OutfitEngine(ThermalParams(demandOffsetClo: 0))
          .inspect(garments: recOld.solution.garments, weather: weather);
      final engDefaultOnOld = const OutfitEngine(ThermalParams())
          .inspect(garments: recOld.solution.garments, weather: weather);
      expect(evOld.rNeed, closeTo(recOld.solution.rNeed, 1e-12));
      expect(evOld.rNeed, closeTo(engOld.binding.needLo, 1e-12));
      expect(evOld.rNeed, closeTo(0.154, 1e-12));
      expect(evDefaultOnOld.rNeed, closeTo(engDefaultOnOld.binding.needLo, 1e-12));
      expect(evDefaultOnOld.rNeed, closeTo(0.094, 1e-12));
      expect(evOld.rNeed - evDefaultOnOld.rNeed, closeTo(0.06, 1e-12),
          reason: '同一套衣服默认标准低 0.06');
      expect(evOld.rWear, closeTo(evDefaultOnOld.rWear, 1e-12),
          reason: '供给不随穿衣标准变');
    });

    test('冷热结论随新需求重算：20℃ 大风下同一套由「上身偏薄」变「下身略厚」', () {
      // 保暖秋衣 + 牛仔裤 + 运动鞋，20℃、6 级风（windStress=1）：
      // 旧需求 torso 0.20 / legs 0.165 → 上身缺 0.043 → 偏薄；
      // 新需求 torso 0.14 / legs 0.105 → 腿超带沿 0.041 → 略厚。
      final view = viewOf([
        part('top-thermal', OutfitPartSlot.upperInner),
        part('bot-jeans', OutfitPartSlot.lowerOuter),
        outfitPartFromShoe(demoShoes[0]),
      ]);
      const weather = WeatherInput(feelsC: 20, windScale: 6);
      expect(WeatherContext.of(weather).windStress, closeTo(1.0, 1e-12));

      final now = evaluateFitting(view: view, context: ctx, weather: weather);
      final old = evaluateFitting(
          view: view,
          context: ctx,
          weather: weather,
          params: const ThermalParams(demandOffsetClo: 0));

      // 默认标准：绑定腿（0.165 − 0.06 = 0.105），供给 0.192 → 超带沿 0.041。
      expect(now.rNeed, closeTo(0.105, 1e-12));
      expect(now.rWear, closeTo(0.192, 1e-12));
      expect(now.detailLabel, '下身略厚');
      expect(now.conclusion, FittingConclusion.hot);
      expect(now.conclusionLabel, '可能偏热');
      expect(now.suggestion, contains('略厚'));

      // 旧口径：绑定躯干（0.16 + 0.04×1.0 = 0.20），供给 0.15744 → 缺 0.043。
      expect(old.rNeed, closeTo(0.2, 1e-12));
      expect(old.rWear, closeTo(0.15744, 1e-9));
      expect(old.detailLabel, '上身偏薄，建议加一件');
      expect(old.conclusion, FittingConclusion.cold);
      expect(old.conclusionLabel, '可能偏冷');
      expect(old.suggestion, '上身偏薄，建议加一件');
    });
  });
}
