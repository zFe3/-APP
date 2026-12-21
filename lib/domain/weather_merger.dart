import '../core/constants/enums.dart';
import '../data/datasources/weather/hourly_point.dart';

/// 双源合并结果。`feelsUsed` 是唯一进入算法的温度。
class MergedWeather {
  const MergedWeather({
    required this.hours,
    required this.feelsUsed,
    required this.feelsRef,
    required this.feelsQw,
    required this.sourceDelta,
    required this.tempDelta,
    required this.confidence,
    required this.mode,
    required this.notes,
  });

  /// 逐小时，`feelsC` 已被替换为合并后的值
  final List<HourlyPoint> hours;

  /// 白天 08–18 平均体感（两源均值或主源回退）
  final double feelsUsed;
  final double? feelsRef;
  final double? feelsQw;

  /// 两源体感分歧，同时是"天气不确定性"信号，可直接展示给用户
  final double sourceDelta;

  /// 两源**气温**分歧，是可比性闸门的判据
  final double tempDelta;

  final Confidence confidence;

  /// 双源还是单源。UI 据此决定是否展示"精度可能降低"
  final WeatherSourceMode mode;

  final List<String> notes;

  bool get isDualSource => mode == WeatherSourceMode.dual;
  bool get sourcesDisagree => isDualSource && confidence == Confidence.low;

  /// 供缓存/日志使用的一句话摘要
  String get summary =>
      '体感 ${feelsUsed.toStringAsFixed(1)}℃ · '
      '${mode == WeatherSourceMode.dual ? "双源" : "单源"} · '
      '置信度 ${confidence.name}';
}

/// 合并策略（无 ground truth 时的中立做法）：
/// - 两源气温差 ≤ gate：视为同地可比，体感取均值，置信度高
/// - 气温差 > gate：两源可能落在不同网格/高程，**禁止取均值**（会把两个
///   不同地点的温度平均成一个不存在的地点），回退主源并降置信度
/// - `qw == null`：用户没配和风，单源运行并明确告知精度下降
/// - `qw == []`：配了但取数失败，降级为单源，文案区别对待
///
/// 纯函数，无 IO，可完整单测。
class WeatherMerger {
  const WeatherMerger({
    this.gate = 1.5,
    this.dayStartHour = 8,
    this.dayEndHour = 18,
  });

  /// 可比性闸门（气温差，℃）。
  ///
  /// 实测依据：同一坐标（大连 38.95/121.58）12 月 7 日，
  /// 上午两源气温差 0.06℃，下午变 0.95℃；跨 12 城采样时，
  /// 同城可比的城市差值 0.12–0.39，而网格不一致的北京 1.90、长春 5.75。
  /// 所以 0.5 太紧（真实数据几乎永远触发回退，均值形同废弃），
  /// 1.5 能容纳模式差异、又能挡住"不在同一个点"的情况。
  final double gate;
  final int dayStartHour;
  final int dayEndHour;

  /// 只用参考源（Open-Meteo，无需 Key）。
  ///
  /// [qwUnavailableReason] 为 null 表示"用户没配"（选择），
  /// 非空表示"配了但失败"（故障）——两者给用户的文案不同。
  MergedWeather single({
    required List<HourlyPoint> ref,
    String? qwUnavailableReason,
  }) {
    if (ref.isEmpty) throw StateError('参考源没有数据');
    final feels = _dayAverage(ref) ?? 0;
    return MergedWeather(
      hours: ref,
      feelsUsed: feels,
      feelsRef: feels,
      feelsQw: null,
      sourceDelta: 0,
      tempDelta: 0,
      confidence: Confidence.medium,
      mode: WeatherSourceMode.singleOpenMeteo,
      notes: [
        if (qwUnavailableReason == null)
          '未配置和风天气：当前只用一个数据源，气温精度可能降低'
        else
          '和风天气不可用（$qwUnavailableReason），已回退单源，气温精度可能降低',
        '如需提高精度，可在设置里填入和风天气 API Key（可选，不填也能用）',
      ],
    );
  }

  MergedWeather merge({
    required List<HourlyPoint> ref,
    List<HourlyPoint>? qw,
    String? qwUnavailableReason,
  }) {
    if (qw == null) {
      return single(ref: ref);
    }
    if (qw.isEmpty) {
      if (ref.isEmpty) throw StateError('两源都没有数据');
      return single(
        ref: ref,
        qwUnavailableReason: qwUnavailableReason ?? '返回为空',
      );
    }
    if (ref.isEmpty) {
      final feels = _dayAverage(qw) ?? 0;
      return MergedWeather(
        hours: qw,
        feelsUsed: feels,
        feelsRef: null,
        feelsQw: feels,
        sourceDelta: 0,
        tempDelta: 0,
        confidence: Confidence.low,
        mode: WeatherSourceMode.singleQWeather,
        notes: ['参考源不可用，仅用和风天气，气温精度可能降低'],
      );
    }

    final refByKey = {for (final p in ref) p.key: p};
    final qwByKey = {for (final p in qw) p.key: p};
    final keys = refByKey.keys.where(qwByKey.containsKey).toList()..sort();

    if (keys.isEmpty) {
      return single(ref: ref, qwUnavailableReason: '两源无重叠小时');
    }

    final refDay = _dayAverage(ref, keys: keys);
    final qwDay = _dayAverage(qw, keys: keys);
    final refTemp = _dayTempAverage(refByKey, keys);
    final qwTemp = _dayTempAverage(qwByKey, keys);

    final tempDelta = (refTemp != null && qwTemp != null)
        ? (refTemp - qwTemp).abs()
        : double.infinity;
    final sourceDelta = (refDay != null && qwDay != null)
        ? (refDay - qwDay).abs()
        : 0.0;

    final comparable = tempDelta <= gate;
    final notes = <String>[];

    double feelsUsed;
    Confidence confidence;
    if (comparable && refDay != null && qwDay != null) {
      feelsUsed = (refDay + qwDay) / 2;
      confidence = Confidence.high;
      notes.add('两源气温差 ${tempDelta.toStringAsFixed(1)}℃，取均值');
    } else {
      feelsUsed = qwDay ?? refDay ?? 0;
      confidence = Confidence.low;
      notes.add('两源气温差 ${tempDelta.toStringAsFixed(1)}℃ 超过 '
          '${gate.toStringAsFixed(1)}℃ 闸门，回退和风，不取均值');
    }

    // 逐小时合并：只有气温也接近时才取均值，否则整段沿用主源，
    // 避免同一份数据里出现"一半均值、一半单源"的不一致。
    final hours = <HourlyPoint>[];
    for (final k in keys) {
      final a = refByKey[k]!;
      final b = qwByKey[k]!;
      final hourComparable = (a.tempC - b.tempC).abs() <= gate;
      if (comparable &&
          hourComparable &&
          a.feelsC != null &&
          b.feelsC != null) {
        hours.add(b.copyWith(
          feelsC: (a.feelsC! + b.feelsC!) / 2,
          // 降水概率取较大者：漏报的代价远高于多带一把伞
          precipProbPct: _max(b.precipProbPct, a.precipProbPct),
          // 天气现象跟着逐小时配对走：WMO 码优先参考源，和风文本兜底。
          weatherCode: a.weatherCode ?? b.weatherCode,
          condition: b.condition ?? a.condition,
        ));
      } else {
        hours.add(b.copyWith(
          feelsC: b.feelsC ?? a.feelsC,
          precipProbPct: _max(b.precipProbPct, a.precipProbPct),
          weatherCode: a.weatherCode ?? b.weatherCode,
          condition: b.condition ?? a.condition,
        ));
      }
    }

    if (sourceDelta >= 2.0) {
      notes.add('两源体感分歧 ${sourceDelta.toStringAsFixed(1)}℃，'
          '今天天气偏边界，建议多带一件');
    }

    return MergedWeather(
      hours: hours,
      feelsUsed: feelsUsed,
      feelsRef: refDay,
      feelsQw: qwDay,
      sourceDelta: sourceDelta,
      tempDelta: tempDelta.isFinite ? tempDelta : 0,
      confidence: confidence,
      mode: WeatherSourceMode.dual,
      notes: notes,
    );
  }

  /// 白天窗口平均体感。窗口内没有样本时回退全天平均，而不是返回 null。
  double? _dayAverage(List<HourlyPoint> points, {List<String>? keys}) {
    final selected = <HourlyPoint>[];
    final keySet = keys?.toSet();
    for (final p in points) {
      if (keySet != null && !keySet.contains(p.key)) continue;
      if (p.hour >= dayStartHour && p.hour <= dayEndHour && p.feelsC != null) {
        selected.add(p);
      }
    }
    final pool = selected.isNotEmpty
        ? selected
        : points.where((p) => p.feelsC != null).toList();
    if (pool.isEmpty) return null;
    return pool.map((p) => p.feelsC!).reduce((a, b) => a + b) / pool.length;
  }

  double? _dayTempAverage(Map<String, HourlyPoint> byKey, List<String> keys) {
    final vals = keys
        .map((k) => byKey[k])
        .whereType<HourlyPoint>()
        .where((p) => p.hour >= dayStartHour && p.hour <= dayEndHour)
        .map((p) => p.tempC)
        .toList();
    if (vals.isEmpty) return null;
    return vals.reduce((a, b) => a + b) / vals.length;
  }

  static double _max(double a, double b) => a > b ? a : b;
}
