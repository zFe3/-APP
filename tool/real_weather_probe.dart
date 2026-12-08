// 诊断脚本：给人和终端看的，不接日志框架。
// ignore_for_file: avoid_print
// 用真实天气跑一遍 app 的穿搭链路，看看手机里会显示什么。
// 跑法： dart run tool/real_weather_probe.dart [纬度] [经度]
import 'dart:convert';
import 'dart:io';

import 'package:student_overview/data/datasources/weather/open_meteo_mapper.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/outfit_service.dart';
import 'package:student_overview/domain/weather_digest.dart';

Future<void> main(List<String> args) async {
  final lat = args.isNotEmpty ? double.parse(args[0]) : 38.95;
  final lon = args.length > 1 ? double.parse(args[1]) : 121.58;

  final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
    'latitude': lat.toStringAsFixed(2),
    'longitude': lon.toStringAsFixed(2),
    'timezone': 'Asia/Shanghai',
    'forecast_days': '2',
    'wind_speed_unit': 'ms',
    'hourly': 'temperature_2m,apparent_temperature,wind_speed_10m,'
        'precipitation_probability,relative_humidity_2m',
  });

  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  final resp = await (await client.getUrl(uri)).close();
  final body = await resp.transform(utf8.decoder).join();
  if (resp.statusCode != 200) {
    stderr.writeln('HTTP ${resp.statusCode}: $body');
    exit(1);
  }

  final all =
      const OpenMeteoMapper().parse(jsonDecode(body) as Map<String, dynamic>);
  final today = DateTime.now();
  final hours = all
      .where((h) =>
          h.localTime.year == today.year &&
          h.localTime.month == today.month &&
          h.localTime.day == today.day)
      .toList();
  if (hours.isEmpty) {
    stderr.writeln('今天没有逐时数据');
    exit(1);
  }

  // 与 app 一致：先算 8–18 窗口的体感均值，再喂给 digest
  final window = hours.where((h) => h.hour >= 8 && h.hour <= 18).toList();
  final pool = window.isEmpty ? hours : window;
  final feels =
      pool.fold<double>(0, (s, h) => s + (h.feelsC ?? h.tempC)) / pool.length;

  final digest = WeatherDigest.ofHours(feels, hours);

  print('=== 天气（$lat, $lon）===');
  print('气温 ${digest.tempLow?.toStringAsFixed(1)}~${digest.tempHigh?.toStringAsFixed(1)}℃'
      ' · 体感日均 ${digest.feels.toStringAsFixed(1)}℃'
      ' · 风 ${digest.windScale} 级 · 降水 ${digest.precipProb.toStringAsFixed(0)}%');
  print('时段体感：早 ${_f(digest.morningFeels)} / 午 ${_f(digest.middayFeels)}'
      ' / 晚 ${_f(digest.eveningFeels)} · 温差 ${digest.swing.toStringAsFixed(1)}℃');
  print('求解基准 commuteFeels = ${digest.commuteFeels.toStringAsFixed(1)}℃');

  final rec = const OutfitService().recommend(
    digest: digest,
    wardrobe: demoWardrobe,
    shoes: demoShoes,
  );

  if (rec == null) {
    print('\n[A] 无解');
    return;
  }

  final s = rec.solution;
  print('\n=== 推荐 ===');
  print('上身：${s.base.name}');
  print('外层：${s.outer?.name ?? '—'}');
  print('外壳：${s.shell?.name ?? '—'}');
  print('下装：${s.bottom?.name ?? '—'}');
  print('鞋：${rec.shoes.shoe?.name ?? '—'}');
  print('保暖配件：${s.accessories.map((e) => e.name).join('、')}');
  print('可选配件：${s.optionalAccessories.map((e) => e.name).join('、')}');
  print('体感标签：${rec.fitLabel}  coverage=${s.coverage.toStringAsFixed(2)}');
  final zones = s.zones;
  if (zones != null) {
    for (final z in zones.zones) {
      print('  ${z.kindLabel}: 实际 ${z.actual.toStringAsFixed(2)}'
          ' / 需求 ${z.needLo.toStringAsFixed(2)}'
          ' （带 ${z.needHi.toStringAsFixed(2)}）');
    }
  }
  if (rec.timeline.isNotEmpty) {
    print('时间线：');
    for (final p in rec.timeline) {
      print('  ${p.label}：${p.garmentNames} — ${p.action}');
    }
  }
  print('理由：${s.reasons.join('；')}');
  if (rec.warnings.isNotEmpty) print('提示：${rec.warnings.join('；')}');
  if (rec.gaps.isNotEmpty) print('缺口：${rec.gaps.join('；')}');

  client.close();
}

String _f(double? v) => v == null ? '—' : v.toStringAsFixed(1);
