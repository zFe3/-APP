import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:student_overview/data/datasources/geo/city_search_result.dart';
import 'package:student_overview/data/datasources/geo/open_meteo_geocoding_client.dart';

http.Response _jsonResponse(Object body, {int status = 200}) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  group('OpenMeteoGeocodingClient 请求', () {
    test('按城市名请求：name/language=zh/count=8，不带经纬度；中文被 URL 编码', () async {
      final captured = <Uri>[];
      final client = OpenMeteoGeocodingClient(
        client: MockClient((request) async {
          captured.add(request.url);
          return _jsonResponse({'results': []});
        }),
      );

      await client.search(' 大连 ');
      await client.search('dalian');

      expect(captured, hasLength(2));
      final first = captured.first;
      expect(first.host, 'geocoding-api.open-meteo.com');
      expect(first.path, '/v1/search');
      expect(first.queryParameters['name'], '大连', reason: '两端空白应被 trim');
      expect(first.queryParameters['language'], 'zh');
      expect(first.queryParameters['count'], '8');
      expect(
        first.queryParameters.containsKey('latitude'),
        isFalse,
        reason: '只搜城市名，不传经纬度',
      );
      expect(first.queryParameters.containsKey('longitude'), isFalse);
      expect(
        first.query,
        contains('name=%E5%A4%A7%E8%BF%9E'),
        reason: '中文城市名应被 Uri 编码',
      );

      expect(
        captured.last.queryParameters['name'],
        'dalian',
        reason: '拼音城市名也能查',
      );
    });

    test('空 query 不发请求，直接返回空列表', () async {
      var requests = 0;
      final client = OpenMeteoGeocodingClient(
        client: MockClient((_) async {
          requests++;
          return _jsonResponse({'results': []});
        }),
      );

      expect(await client.search(''), isEmpty);
      expect(await client.search('   '), isEmpty);
      expect(requests, 0);
    });
  });

  group('OpenMeteoGeocodingClient 解析', () {
    test('解析城市名/省/国家/坐标/时区/remoteId；同名城市保留省份区分', () async {
      final client = OpenMeteoGeocodingClient(
        client: MockClient(
          (_) async => _jsonResponse({
            'results': [
              {
                'id': 2034937,
                'name': '大连',
                'latitude': 38.9122,
                'longitude': 121.6022,
                'timezone': 'Asia/Shanghai',
                'country': '中国',
                'admin1': '辽宁省',
              },
              {
                'id': 2037886,
                'name': '朝阳',
                'latitude': 41.57,
                'longitude': 120.45,
                'timezone': 'Asia/Shanghai',
                'country': '中国',
                'admin1': '辽宁省',
              },
              {
                'id': 2038122,
                'name': '朝阳',
                'latitude': 39.92,
                'longitude': 116.44,
                'timezone': 'Asia/Shanghai',
                'country': '中国',
                'admin1': '北京市',
              },
            ],
          }),
        ),
      );

      final results = await client.search('朝阳');
      expect(results, hasLength(3));

      final dalian = results[0];
      expect(dalian.name, '大连');
      expect(dalian.admin1, '辽宁省');
      expect(dalian.country, '中国');
      expect(dalian.admArea, '辽宁省 · 中国');
      expect(dalian.latitude, closeTo(38.9122, 1e-9));
      expect(dalian.longitude, closeTo(121.6022, 1e-9));
      expect(dalian.timezone, 'Asia/Shanghai');
      expect(dalian.remoteId, '2034937');

      // 同名城市靠 admin1/country 区分，不会在解析阶段被合并。
      expect(results[1].name, '朝阳');
      expect(results[1].admArea, '辽宁省 · 中国');
      expect(results[2].name, '朝阳');
      expect(results[2].admArea, '北京市 · 中国');
      expect(results[2].remoteId, '2038122');
    });

    test('缺失省份/国家时只拼可得部分；坏条目跳过', () async {
      final client = OpenMeteoGeocodingClient(
        client: MockClient(
          (_) async => _jsonResponse({
            'results': [
              {
                'id': 1,
                'name': '只带国家',
                'latitude': 1.0,
                'longitude': 2.0,
                'country': '中国',
              },
              {
                'id': 2,
                'name': '只带省',
                'latitude': 3.0,
                'longitude': 4.0,
                'admin1': '辽宁省',
              },
              {'id': 3, 'name': '什么都没有', 'latitude': 5.0, 'longitude': 6.0},
              {'id': 4, 'name': '缺坐标'},
              {'id': 5, 'latitude': 7.0, 'longitude': 8.0},
            ],
          }),
        ),
      );

      final results = await client.search('x');
      expect(results, hasLength(3));
      expect(results[0].admArea, '中国');
      expect(results[1].admArea, '辽宁省');
      expect(results[2].admArea, '');
      expect(results[2].admin1, isNull);
      expect(results[2].country, isNull);
      expect(results[0].timezone, isNull);
    });

    test('无 results 字段时返回空列表', () async {
      final client = OpenMeteoGeocodingClient(
        client: MockClient(
          (_) async => _jsonResponse({'generationtime_ms': 0.5}),
        ),
      );
      expect(await client.search('不存在的地方'), isEmpty);
    });
  });

  group('OpenMeteoGeocodingClient 失败', () {
    test('非 200、坏 JSON、非对象响应都抛中文提示的 GeocodingException', () async {
      Future<void> expectFailure(MockClient mock, {int? statusCode}) async {
        final client = OpenMeteoGeocodingClient(client: mock);
        try {
          await client.search('大连');
          fail('应抛出 GeocodingException');
        } on GeocodingException catch (e) {
          expect(e.userMessage, kGeocodingFailureMessage);
          expect(e.userMessage, contains('搜索失败'));
          if (statusCode != null) expect(e.statusCode, statusCode);
        }
      }

      await expectFailure(
        MockClient((_) async => http.Response('', 503)),
        statusCode: 503,
      );
      await expectFailure(
        MockClient((_) async => http.Response('not json', 200)),
      );
      await expectFailure(
        MockClient((_) async => http.Response('[1,2,3]', 200)),
      );
      await expectFailure(
        MockClient((_) async => http.Response('{"results": "oops"}', 200)),
      );
    });

    test('Socket / 超时都转成中文提示的 GeocodingException', () async {
      final socketClient = OpenMeteoGeocodingClient(
        client: MockClient((_) async => throw const SocketException('offline')),
      );
      await expectLater(
        socketClient.search('大连'),
        throwsA(
          isA<GeocodingException>().having(
            (e) => e.userMessage,
            'userMessage',
            kGeocodingFailureMessage,
          ),
        ),
      );

      final timeoutClient = OpenMeteoGeocodingClient(
        client: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 200));
          return _jsonResponse({'results': []});
        }),
        timeout: const Duration(milliseconds: 20),
      );
      await expectLater(
        timeoutClient.search('大连'),
        throwsA(
          isA<GeocodingException>().having(
            (e) => e.userMessage,
            'userMessage',
            kGeocodingFailureMessage,
          ),
        ),
      );
      // 等延迟响应落地，避免测试结束时留下未完成定时器。
      await Future<void>.delayed(const Duration(milliseconds: 250));
    });
  });
}
