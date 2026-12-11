// 真实接口冒烟：取数 → 解析 → 合并，打印结果摘要。
//
// 用法：dart run tool/weather_smoke.dart [.env 路径]
// 凭据从文件读取，**不经过命令行参数、不打印**。
// ignore_for_file: avoid_print
import 'dart:io';

import 'package:student_overview/data/datasources/weather/weather_clients.dart';
import 'package:student_overview/domain/weather_merger.dart';

Future<void> main(List<String> args) async {
  final envPath =
      args.isNotEmpty ? args.first : r'E:\WorkBuddy\攀登杯\tools\.env';
  final file = File(envPath);
  if (!file.existsSync()) {
    print('找不到凭据文件：$envPath');
    exit(2);
  }

  final env = <String, String>{};
  for (final line in file.readAsLinesSync()) {
    final t = line.trim();
    if (t.isEmpty || t.startsWith('#') || !t.contains('=')) continue;
    final i = t.indexOf('=');
    env[t.substring(0, i).trim()] =
        t.substring(i + 1).trim().replaceAll('"', '').replaceAll("'", '');
  }

  final creds = WeatherCredentials(
    host: env['QW_API_HOST'] ?? '',
    apiKey: env['QW_API_KEY'] ?? '',
  );
  if (!creds.isComplete) {
    print('凭据不完整：QW_API_HOST / QW_API_KEY 需要都填');
    exit(2);
  }

  const lat = 38.95, lon = 121.58;

  print('== 和风 ==');
  final qw = await QWeatherClient(credentials: creds)
      .fetchHourly(latitude: lat, longitude: lon);
  print('小时数 ${qw.length}');
  for (final p in qw.take(3)) {
    print('  $p');
  }

  print('\n== Open-Meteo ==');
  final ref = await OpenMeteoClient().fetchHourly(latitude: lat, longitude: lon);
  print('小时数 ${ref.length}');
  for (final p in ref.take(3)) {
    print('  $p');
  }

  print('\n== 合并 ==');
  final m = const WeatherMerger().merge(ref: ref, qw: qw);
  print('白天体感（合并后）: ${m.feelsUsed.toStringAsFixed(2)}℃');
  print('参考源 ${m.feelsRef?.toStringAsFixed(2)} / 和风 ${m.feelsQw?.toStringAsFixed(2)}');
  print('气温差 ${m.tempDelta.toStringAsFixed(2)}℃ · 体感差 ${m.sourceDelta.toStringAsFixed(2)}℃');
  print('置信度: ${m.confidence.name}');
  for (final n in m.notes) {
    print('  · $n');
  }
  print('配对小时数: ${m.hours.length}');
}
