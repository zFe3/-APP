import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:student_overview/data/datasources/geo/reverse_geocoder.dart';

http.Response _jsonResponse(Object body, {int status = 200}) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  group('BigDataCloudReverseGeocoder 请求', () {
    test('请求参数：latitude/longitude/localityLanguage=zh-Hans；默认总超时 4s', () async {
      late Uri captured;
      final client = BigDataCloudReverseGeocoder(
        client: MockClient((request) async {
          captured = request.url;
          return _jsonResponse({'city': '大连市', 'locality': '中山区'});
        }),
      );
      expect(
        client.timeout,
        const Duration(seconds: 4),
        reason: 'R18 要求逆地理总超时 ≤4s',
      );

      await client.lookup(38.914, 121.614);

      expect(captured.host, 'api.bigdatacloud.net');
      expect(captured.path, '/data/reverse-geocode-client');
      expect(
        double.parse(captured.queryParameters['latitude']!),
        closeTo(38.914, 1e-9),
      );
      expect(
        double.parse(captured.queryParameters['longitude']!),
        closeTo(121.614, 1e-9),
      );
      expect(
        captured.queryParameters['localityLanguage'],
        'zh-Hans',
        reason: 'zh 对大连返回繁体「大連市」；zh-Hans 返回简体，接口其余不变',
      );
    });
  });

  group('BigDataCloudReverseGeocoder 解析', () {
    test('优先 city，拼 admArea=省 · 国家', () async {
      final client = BigDataCloudReverseGeocoder(
        client: MockClient(
          (_) async => _jsonResponse({
            'city': ' 大连市 ',
            'locality': '中山区',
            'principalSubdivision': '辽宁省',
            'countryName': '中国',
          }),
        ),
      );

      final result = await client.lookup(38.914, 121.614);
      expect(result.name, '大连市', reason: 'city 优先于 locality，且去空白');
      expect(result.admin1, '辽宁省');
      expect(result.country, '中国');
      expect(result.admArea, '辽宁省 · 中国');
      expect(result.timezone, isNull);
      expect(result.remoteId, isNull);
    });

    test('国家名「中华人民共和国」缩写为「中国」，不出现长国名', () async {
      final client = BigDataCloudReverseGeocoder(
        client: MockClient(
          (_) async => _jsonResponse({
            'city': '大连市',
            'principalSubdivision': '辽宁省',
            'countryName': '中华人民共和国',
          }),
        ),
      );
      final result = await client.lookup(38.914, 121.614);
      expect(result.country, '中国');
      expect(result.admArea, '辽宁省 · 中国');
    });

    test('city 为空时回退 locality；省份/国家缺失只拼可得部分', () async {
      final client = BigDataCloudReverseGeocoder(
        client: MockClient(
          (_) async => _jsonResponse({
            'city': '  ',
            'locality': ' 中山区 ',
            'principalSubdivision': '辽宁省',
          }),
        ),
      );

      final result = await client.lookup(38.914, 121.614);
      expect(result.name, '中山区');
      expect(result.admArea, '辽宁省');

      final client2 = BigDataCloudReverseGeocoder(
        client: MockClient(
          (_) async => _jsonResponse({'locality': '中山区', 'countryName': '中国'}),
        ),
      );
      final result2 = await client2.lookup(38.914, 121.614);
      expect(result2.name, '中山区');
      expect(result2.admArea, '中国');
    });
  });

  group('BigDataCloudReverseGeocoder 失败', () {
    test('城市名与 locality 都为空 → empty 异常', () async {
      final client = BigDataCloudReverseGeocoder(
        client: MockClient(
          (_) async => _jsonResponse({
            'city': '',
            'locality': '  ',
            'principalSubdivision': '辽宁省',
          }),
        ),
      );
      await expectLater(
        client.lookup(38.914, 121.614),
        throwsA(
          isA<ReverseGeocodeException>().having(
            (e) => e.kind,
            'kind',
            ReverseGeocodeFailure.empty,
          ),
        ),
      );
    });

    test('非 200 / 坏 JSON / 网络错误分别抛对应类型', () async {
      await expectLater(
        BigDataCloudReverseGeocoder(
          client: MockClient((_) async => http.Response('', 500)),
        ).lookup(1, 2),
        throwsA(
          isA<ReverseGeocodeException>().having(
            (e) => e.kind,
            'kind',
            ReverseGeocodeFailure.http,
          ),
        ),
      );
      await expectLater(
        BigDataCloudReverseGeocoder(
          client: MockClient((_) async => http.Response('not json', 200)),
        ).lookup(1, 2),
        throwsA(
          isA<ReverseGeocodeException>().having(
            (e) => e.kind,
            'kind',
            ReverseGeocodeFailure.parse,
          ),
        ),
      );
      await expectLater(
        BigDataCloudReverseGeocoder(
          client: MockClient(
            (_) async => throw const SocketException('offline'),
          ),
        ).lookup(1, 2),
        throwsA(
          isA<ReverseGeocodeException>().having(
            (e) => e.kind,
            'kind',
            ReverseGeocodeFailure.network,
          ),
        ),
      );
    });

    test('超时（注入短超时，不真等 4 秒）→ timeout 异常', () async {
      final client = BigDataCloudReverseGeocoder(
        client: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 200));
          return _jsonResponse({'city': '大连市'});
        }),
        timeout: const Duration(milliseconds: 20),
      );

      await expectLater(
        client.lookup(38.914, 121.614),
        throwsA(
          isA<ReverseGeocodeException>().having(
            (e) => e.kind,
            'kind',
            ReverseGeocodeFailure.timeout,
          ),
        ),
      );
      // 等延迟响应落地，避免测试结束时留下未完成定时器。
      await Future<void>.delayed(const Duration(milliseconds: 250));
    });
  });
}
