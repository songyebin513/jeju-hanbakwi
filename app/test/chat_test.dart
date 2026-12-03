import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/api/api_client.dart';
import 'package:jeju_hanbakwi/chat.dart';
import 'package:jeju_hanbakwi/models/chat.dart';
import 'package:jeju_hanbakwi/models/place.dart';
import 'package:jeju_hanbakwi/places.dart';

import 'api_client_test.dart' show apiWith, jsonResponse;
import 'support.dart';

/// 챗봇 · 근처 찾기의 순수 함수와 서버 호출 (웹의 lib/chat.test.ts · places.test.ts 와 같은 약속)
void main() {
  keyTests();

  group('챗봇 순수 함수', () {
    test('cleanInput: 앞뒤 빈칸을 지우고 500자로 자른다', () {
      expect(cleanInput('  애월 소품  '), '애월 소품');
      expect(cleanInput('   '), '');
      expect(cleanInput('가' * 600), hasLength(chatMaxText));
    });

    test('chatPayload: role · text 만, 최근 20개, 첫 말은 방문객', () {
      final turns = [
        const ChatTurn(role: 'model', text: '인사'),
        const ChatTurn(role: 'user', text: '애월'),
        ChatTurn(role: 'model', text: '공방이요', mode: 'ai', places: [placeOf('1')]),
      ];
      expect(chatPayload(turns), {
        'messages': [
          {'role': 'user', 'text': '애월'},
          {'role': 'model', 'text': '공방이요'},
        ],
      });
      final many = [for (var i = 0; i < 25; i++) ChatTurn(role: i.isEven ? 'user' : 'model', text: '$i')];
      final sent = chatPayload(many)['messages'] as List;
      expect(sent.length, lessThanOrEqualTo(chatMaxTurns));
      expect((sent.first as Map)['role'], 'user');
    });

    test('chatPayload: 내 위치를 켰을 때만 location 을 붙인다', () {
      const turns = [ChatTurn(role: 'user', text: '근처 소품샵')];
      expect(chatPayload(turns).containsKey('location'), isFalse);
      expect(chatPayload(turns, const ChatLocation(lat: 33.5, lng: 126.5))['location'], {'lat': 33.5, 'lng': 126.5});
    });

    test('nearLabel: 기준점 칩 글', () {
      expect(nearLabel(const ChatNear(name: '성산일출봉', kind: 'landmark')), '성산일출봉 기준');
      expect(nearLabel(const ChatNear(name: '내 위치', kind: 'location')), '내 위치 기준');
    });

    test('ChatReply: near · 거리가 붙은 가게를 읽고, 없으면 null', () {
      final reply = ChatReply.fromJson({
        'mode': 'ai',
        'reply': '추천해요',
        'near': {'name': '성산일출봉', 'kind': 'landmark'},
        'places': [placeJson(lat: 33.46, lng: 126.93, distanceKm: 0.6)],
      });
      expect(reply.near!.name, '성산일출봉');
      expect(reply.places.single.distanceKm, 0.6);
      expect(ChatReply.fromJson({'mode': 'rule', 'reply': 'x', 'places': []}).near, isNull);
    });
  });

  group('근처 찾기 순수 함수', () {
    test('formatDistance: 1km 아래는 m, 그 위는 km', () {
      expect(formatDistance(0.2), '200m');
      expect(formatDistance(0), '0m');
      expect(formatDistance(1), '1.0km');
      expect(formatDistance(12.34), '12.3km');
    });

    test('nearbyQuery: 좌표 · 자기 자신 제외 · 반경 · 개수, 좌표가 없으면 null', () {
      final place = Place.fromJson(placeJson(id: '101', lat: 33.46, lng: 126.31));
      expect(nearbyQuery(place), {'lat': '33.46', 'lng': '126.31', 'exclude': '101', 'radius_km': '5', 'limit': '5'});
      expect(nearbyQuery(placeOf('1')), isNull);
    });
  });

  group('서버 호출', () {
    test('postChat: 대화와 위치를 JSON 으로 POST 하고 답을 읽는다', () async {
      late String method;
      late Map<String, dynamic> body;
      late Uri url;
      final api = apiWith((req) async {
        method = req.method;
        url = req.url;
        body = jsonDecode(utf8.decode(req.bodyBytes)) as Map<String, dynamic>;
        return jsonResponse({
          'mode': 'ai',
          'reply': '지금 계신 곳에서 가까운 공방이에요.',
          'near': {'name': '내 위치', 'kind': 'location'},
          'places': [placeJson(distanceKm: 0.2)],
        });
      });
      final reply = await api.postChat(
        const [ChatTurn(role: 'user', text: '근처 만들기 체험')],
        location: const ChatLocation(lat: 33.4996, lng: 126.5312),
      );
      expect(method, 'POST');
      expect(url.path, '/chat');
      expect(body, {
        'messages': [
          {'role': 'user', 'text': '근처 만들기 체험'},
        ],
        'location': {'lat': 33.4996, 'lng': 126.5312},
      });
      expect(reply.near!.kind, 'location');
      expect(reply.places.single.distanceKm, 0.2);
    });

    test('postChat: 토큰은 Authorization, 본인 키는 X-Gemini-Key 헤더로만 보낸다', () async {
      late Map<String, String> headers;
      late String raw;
      late Uri url;
      final api = apiWith((req) async {
        headers = req.headers;
        raw = utf8.decode(req.bodyBytes);
        url = req.url;
        return jsonResponse({'mode': 'ai', 'reply': '', 'places': [], 'free_left': 0});
      });
      final reply = await api.postChat(const [ChatTurn(role: 'user', text: '안녕')], token: 'tok', ownKey: 'AIzaMyKey');
      expect(headers['Authorization'], 'Bearer tok');
      expect(headers['X-Gemini-Key'], 'AIzaMyKey');
      expect(raw.contains('AIzaMyKey') || url.toString().contains('AIzaMyKey'), isFalse);
      expect(reply.freeLeft, 0);

      await api.postChat(const [ChatTurn(role: 'user', text: '안녕')], token: 'tok');
      expect(headers.containsKey('X-Gemini-Key'), isFalse); // 본인 키가 없으면 보내지 않음
    });

    test('getChatQuota · getMe: 토큰을 보내고 읽는다', () async {
      final seen = <String>[];
      final api = apiWith((req) async {
        seen.add('${req.url.path} ${req.headers['Authorization']}');
        return req.url.path == '/me'
            ? jsonResponse({'id': 'u1', 'email': 'a@b.c'})
            : jsonResponse({'free_limit': 3, 'free_left': 1});
      });
      final quota = await api.getChatQuota('tok');
      final me = await api.getMe('tok');
      expect(quota.freeLeft, 1);
      expect(me.email, 'a@b.c');
      expect(seen, ['/chat/quota Bearer tok', '/me Bearer tok']);
    });

    test('postChat: 서버 오류(503)의 문구를 그대로 쓴다', () async {
      final api = apiWith((req) async => jsonResponse({'detail': '가게 목록을 불러오지 못했어요.'}, 503));
      await expectLater(
        api.postChat(const [ChatTurn(role: 'user', text: '안녕')]),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 503)),
      );
    });

    test('getNearbyPlaces: 가게 좌표로 부르고, 좌표가 없으면 서버를 부르지 않는다', () async {
      final seen = <Uri>[];
      final api = apiWith((req) async {
        seen.add(req.url);
        return jsonResponse({
          'items': [placeJson(id: '2', distanceKm: 0.1)],
          'total': 1,
        });
      });
      final list = await api.getNearbyPlaces(Place.fromJson(placeJson(id: '101', lat: 33.46, lng: 126.31)));
      expect(seen.single.path, '/places/nearby');
      expect(seen.single.queryParameters['exclude'], '101');
      expect(list.items.single.distanceKm, 0.1);

      final none = await api.getNearbyPlaces(placeOf('1'));
      expect(none.items, isEmpty);
      expect(seen, hasLength(1));
    });
  });
}

void keyTests() {
  group('본인 키 · 무료 횟수 글', () {
    test('cleanKey: 빈칸 · 줄바꿈을 지우고, 100자를 넘으면 키가 아니다', () {
      expect(cleanKey('  AIza abc\n '), 'AIzaabc');
      expect(cleanKey('   '), '');
      expect(cleanKey('k' * 101), '');
    });

    test('maskKey: 앞뒤 4자만 보인다', () {
      expect(maskKey('AIzaSyABCDEFGH1234'), 'AIza…1234');
      expect(maskKey('short'), '•••••');
    });

    test('quotaLabel: 본인 키 > 남은 무료 > 모름', () {
      expect(quotaLabel(2, hasOwnKey: false), '무료 2번 남음');
      expect(quotaLabel(0, hasOwnKey: false), '무료를 모두 썼어요');
      expect(quotaLabel(0, hasOwnKey: true), '내 Gemini 키로 묻는 중');
      expect(quotaLabel(null, hasOwnKey: false), '');
    });
  });
}
