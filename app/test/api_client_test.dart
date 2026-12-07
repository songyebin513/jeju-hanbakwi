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
  test('getPlaces: 처음엔 cursor 없이, 고른 조건만 쿼리로 보내고 next_cursor 를 읽는다', () async {
    late Uri seen;
    final api = apiWith((req) async {
      seen = req.url;
      return jsonResponse({
        'items': [placeJson()],
        'total': 41,
        'next_cursor': 'abc',
        'size': 30,
      });
    });
    final page = await api.getPlaces(category: '공방');
    expect(seen.path, '/places');
    expect(seen.queryParameters, {'category': '공방', 'size': '30'}); // cursor 도 page 도 없음
    expect(page.total, 41);
    expect(page.nextCursor, 'abc');
    expect(page.items.single.name, '섬조각');
  });

  test('getAreaCounts: 종류 · 이름만 보내고("전체" · 빈 검색어 빼고) 지역별 수를 읽는다', () async {
    final seen = <Uri>[];
    final api = apiWith((req) async {
      seen.add(req.url);
      return jsonResponse({
        'items': [
          {'area': '제주시 애월읍', 'count': 81},
        ],
        'total': 81,
      });
    });
    final counts = await api.getAreaCounts();
    expect(seen.last.path, '/places/areas');
    expect(seen.last.queryParameters, isEmpty);
    expect(counts.single.area, '제주시 애월읍');
    expect(counts.single.count, 81);

    await api.getAreaCounts(category: '공방', q: ' 귤 ');
    expect(seen.last.queryParameters, {'category': '공방', 'q': '귤'});
  });

  test('서버 오류의 detail 을 한국어 메시지로 꺼낸다', () async {
    final api = apiWith((req) async => jsonResponse({'detail': '가게를 찾을 수 없어요'}, 404));
    await expectLater(
      api.getPlaces(),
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
      api.getPlaces(),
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
