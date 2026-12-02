import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jeju_hanbakwi/api/api_client.dart';

import 'support.dart';

/// 한글이 깨지지 않도록 UTF-8 로 응답을 만들어 주는 도우미.
http.Response jsonResponse(Object body, [int status = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

ApiClient apiWith(Future<http.Response> Function(http.Request req) handler) =>
    ApiClient(baseUrl: 'http://fake', client: MockClient(handler));

void main() {
  test('getShops: GET /shops 의 items 를 가게 목록으로 바꾼다', () async {
    late Uri seen;
    final api = apiWith((req) async {
      seen = req.url;
      return jsonResponse({
        'items': [shopJson(), shopJson(id: 'shop-02', name: '바다 공방')],
        'total': 2,
      });
    });
    final shops = await api.getShops();
    expect(seen.path, '/shops');
    expect(shops.map((s) => s.name), ['귤빛 상점', '바다 공방']);
  });

  test('getPlaces: 고른 조건만 쿼리로 보내고 쪽을 읽는다', () async {
    late Uri seen;
    final api = apiWith((req) async {
      seen = req.url;
      return jsonResponse({
        'items': [placeJson()],
        'total': 41,
        'page': 2,
        'size': 30,
      });
    });
    final page = await api.getPlaces(category: '공방', page: 2);
    expect(seen.path, '/places');
    expect(seen.queryParameters, {'category': '공방', 'page': '2', 'size': '30'});
    expect(page.total, 41);
    expect(page.items.single.name, '섬조각');
  });

  test('서버 오류의 detail 을 한국어 메시지로 꺼낸다', () async {
    final api = apiWith((req) async => jsonResponse({'detail': '가게를 찾을 수 없어요'}, 404));
    await expectLater(
      api.getShops(),
      throwsA(
        isA<ApiException>()
            .having((e) => e.message, 'message', '가게를 찾을 수 없어요')
            .having((e) => e.statusCode, 'status', 404),
      ),
    );
  });

  test('본문이 JSON 이 아니면 기본 문구', () async {
    final api = apiWith((req) async => http.Response('oops', 500));
    await expectLater(
      api.getShops(),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', '요청에 실패했어요 (500)')),
    );
  });

  test('서버에 닿지 못하면 앱이 죽지 않고 연결 안내를 던진다', () async {
    final api = apiWith((req) async => throw http.ClientException('끊김'));
    await expectLater(
      api.getPlaces(),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'status', isNull)
            .having((e) => e.message, 'message', contains('서버에 연결할 수 없어요')),
      ),
    );
  });
}
