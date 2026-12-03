import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/brand.dart';
import 'package:jeju_hanbakwi/api/api_client.dart';
import 'package:jeju_hanbakwi/controllers/auth_controller.dart';
import 'package:jeju_hanbakwi/controllers/chat_controller.dart';
import 'package:jeju_hanbakwi/key_store.dart';
import 'package:jeju_hanbakwi/controllers/load_status.dart';
import 'package:jeju_hanbakwi/controllers/location_controller.dart';
import 'package:jeju_hanbakwi/controllers/nearby_controller.dart';
import 'package:jeju_hanbakwi/models/chat.dart';
import 'package:jeju_hanbakwi/models/place.dart';

import '../support.dart';

void main() {
  quotaTests();

  group('ChatController', () {
    test('보내면 방문객 말 → 챗봇 답(가게 · 방식 · 기준점)이 쌓인다', () async {
      final api = FakeApi()
        ..reply = ChatReply(
          mode: 'ai',
          reply: '성산일출봉 근처예요.',
          near: const ChatNear(name: '성산일출봉', kind: 'landmark'),
          places: [placeOf('1')],
        );
      final c = ChatController(api: api);
      expect(c.send('  성산 근처 소품샵  '), isTrue);
      expect(c.sending, isTrue);
      await pumpEventQueue();
      expect(c.sending, isFalse);
      expect(c.turns.map((t) => t.role), ['user', 'model']);
      expect(c.turns.first.text, '성산 근처 소품샵');
      expect(c.turns.last.near!.name, '성산일출봉');
      expect(c.turns.last.places.single.id, '1');
    });

    test('빈 말 · 답을 기다리는 중에는 보내지 않는다', () async {
      final api = FakeApi()..chatGate = Completer<void>();
      final c = ChatController(api: api);
      expect(c.send('   '), isFalse);
      expect(c.send('애월'), isTrue);
      expect(c.send('또'), isFalse);
      api.chatGate!.complete();
      await pumpEventQueue();
      expect(api.chatCalls, hasLength(1));
    });

    test('켜진 위치를 함께 보낸다', () async {
      final api = FakeApi();
      final c = ChatController(api: api)..location = const ChatLocation(lat: 33.5, lng: 126.5);
      c.send('근처 공방');
      await pumpEventQueue();
      expect(api.chatCalls.single.location!.lat, 33.5);
    });

    test('실패하면 말은 남기고 오류, 다시 보내기 · 새 말은 실패한 말을 바꾼다', () async {
      final api = FakeApi()..failChat = true;
      final c = ChatController(api: api);
      c.send('애월');
      await pumpEventQueue();
      expect(c.error, isNotEmpty);
      expect(c.turns.single.text, '애월');

      api.failChat = false;
      c.send('구좌');
      await pumpEventQueue();
      expect(c.error, isEmpty);
      expect(c.turns.map((t) => t.text), ['구좌', '추천해 드릴게요.']);
    });

    test('처음부터를 누르면 늦게 온 답을 버린다', () async {
      final api = FakeApi()..chatGate = Completer<void>();
      final c = ChatController(api: api);
      c.send('애월');
      c.reset();
      api.chatGate!.complete();
      await pumpEventQueue();
      expect(c.turns, isEmpty);
      expect(c.sending, isFalse);
    });
  });

  group('LocationController', () {
    test('켜면 위치를 받고, 끄면 지운다', () async {
      final c = LocationController(locate: () async => const ChatLocation(lat: 33.49, lng: 126.53));
      final turning = c.turnOn();
      expect(c.status, LocationStatus.asking);
      await turning;
      expect(c.status, LocationStatus.on);
      expect(c.location!.lng, 126.53);
      c.turnOff();
      expect(c.status, LocationStatus.off);
      expect(c.location, isNull);
    });

    test('거절 · 못 잡음 · 지원 안 함을 문구로 바꾼다', () async {
      Future<void> check(Object error, String message) async {
        final c = LocationController(locate: () async => throw error);
        await c.turnOn();
        expect(c.status, LocationStatus.error);
        expect(c.error, message);
        expect(c.location, isNull);
      }

      await check(const LocationException(LocationProblem.denied), ChatText.locationDenied);
      await check(const LocationException(LocationProblem.unsupported), ChatText.locationUnsupported);
      await check(const LocationException(LocationProblem.failed), ChatText.locationFailed);
      await check(TimeoutException('늦음'), ChatText.locationFailed);
    });
  });

  group('NearbyController', () {
    test('가게 기준으로 받아 오고, 실패하면 오류', () async {
      final api = FakeApi()..nearby = [placeOf('2')];
      final place = Place.fromJson(placeJson(id: '1', lat: 33.5, lng: 126.5));
      final c = NearbyController(api: api, place: place);
      await c.reload();
      expect(api.nearbyCalls, ['1']);
      expect(c.status, LoadStatus.ready);
      expect(c.items.single.id, '2');

      api.failNearby = true;
      await c.reload();
      expect(c.status, LoadStatus.error);
      expect(c.error, isNotEmpty);
    });
  });
}

void quotaTests() {
  group('ChatController 무료 횟수 · 본인 키', () {
    test('토큰 · 본인 키를 함께 보내고, 답의 남은 횟수를 든다', () async {
      final api = FakeApi();
      final c = ChatController(api: api)
        ..token = 'tok'
        ..ownKey = 'my-key';
      c.send('애월');
      await pumpEventQueue();
      expect(api.chatCalls.single.token, 'tok');
      expect(api.chatCalls.single.ownKey, 'my-key');
      expect(c.freeLeft, 2);
    });

    test('403 이면 키가 필요하고 남은 무료는 0, 400(틀린 키)도 키가 필요', () async {
      final api = FakeApi()..chatError = const ApiException('무료 끝', statusCode: 403);
      final c = ChatController(api: api);
      c.send('애월');
      await pumpEventQueue();
      expect(c.needKey, isTrue);
      expect(c.freeLeft, 0);
      expect(c.error, '무료 끝');

      api.chatError = const ApiException('키가 올바르지 않아요', statusCode: 400);
      final d = ChatController(api: api);
      d.send('애월');
      await pumpEventQueue();
      expect(d.needKey, isTrue);
      expect(d.freeLeft, isNull);

      api.chatError = const ApiException('너무 자주', statusCode: 429);
      final e = ChatController(api: api);
      e.send('애월');
      await pumpEventQueue();
      expect(e.needKey, isFalse); // 1분 제한은 키와 상관없음
    });

    test('loadQuota 는 토큰이 있을 때만, loadKey · saveKey 는 저장소를 쓴다', () async {
      final api = FakeApi()..quota = const ChatQuota(freeLimit: 3, freeLeft: 1);
      final keys = MemoryKeyStore('saved');
      final c = ChatController(api: api, keys: keys);
      await c.loadQuota();
      expect(api.quotaCalls, isEmpty);
      c.token = 'tok';
      await c.loadQuota();
      expect(c.freeLeft, 1);

      await c.loadKey();
      expect(c.ownKey, 'saved');
      await c.saveKey('');
      expect(keys.value, '');
      expect(c.ownKey, '');
    });
  });

  group('AuthController', () {
    test('설정이 없으면 disabled', () {
      expect(AuthController(api: FakeApi()).status, AuthStatus.disabled);
    });

    test('토큰이 오면 서버(/me)로 확인한 뒤 signedIn, 로그아웃하면 signedOut', () async {
      final gateway = FakeAuthGateway('tok');
      final auth = AuthController(api: FakeApi(), gateway: gateway);
      expect(auth.status, AuthStatus.checking);
      auth.start();
      await pumpEventQueue();
      expect(auth.status, AuthStatus.signedIn);
      expect(auth.token, 'tok');
      expect(auth.email, 'me@example.com');

      await auth.signOut();
      await pumpEventQueue();
      expect(auth.status, AuthStatus.signedOut);
      expect(auth.token, isNull);
    });

    test('서버가 토큰을 확인하지 못하면 serverError (토큰을 쓰지 않음)', () async {
      final auth = AuthController(api: FakeApi()..failMe = true, gateway: FakeAuthGateway('tok'))..start();
      await pumpEventQueue();
      expect(auth.status, AuthStatus.serverError);
      expect(auth.token, isNull);
    });
  });
}
