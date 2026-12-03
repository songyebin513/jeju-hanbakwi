import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/brand.dart';
import 'package:jeju_hanbakwi/controllers/chat_controller.dart';
import 'package:jeju_hanbakwi/controllers/load_status.dart';
import 'package:jeju_hanbakwi/controllers/location_controller.dart';
import 'package:jeju_hanbakwi/controllers/nearby_controller.dart';
import 'package:jeju_hanbakwi/models/chat.dart';
import 'package:jeju_hanbakwi/models/place.dart';

import '../support.dart';

void main() {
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
