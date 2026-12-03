import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/app.dart';
import 'package:jeju_hanbakwi/brand.dart';
import 'package:jeju_hanbakwi/controllers/location_controller.dart';
import 'package:jeju_hanbakwi/models/chat.dart';
import 'package:jeju_hanbakwi/models/place.dart';

import 'support.dart';

/// 폰 폭으로 앱을 띄웁니다. locate 를 넣으면 챗봇에 "내 위치 쓰기" 버튼이 생깁니다.
Future<void> pumpApp(WidgetTester tester, FakeApi api, {Locate? locate}) async {
  tester.view.physicalSize = const Size(400, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(JejuApp(api: api, searchDelay: Duration.zero, locate: locate));
  await tester.pumpAndSettle();
}

Future<void> openChat(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, ChatText.navLink));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('챗봇: 머리띠 버튼으로 열고, 예시 질문을 누르면 답 · 기준점 칩 · 거리 붙은 카드가 나온다', (tester) async {
    final api = FakeApi()
      ..reply = ChatReply(
        mode: 'ai',
        reply: '성산일출봉 앞 이쁜선물가게를 추천해요.',
        near: const ChatNear(name: '성산일출봉', kind: 'landmark'),
        places: [Place.fromJson(placeJson(id: '7', name: '이쁜선물가게', distanceKm: 0.6))],
      );
    await pumpApp(tester, api);
    await openChat(tester);
    expect(find.text(ChatText.greeting), findsOneWidget);
    expect(find.text(ChatText.locationOff), findsNothing); // 위치를 못 쓰는 환경이면 버튼을 숨김

    await tester.tap(find.text(ChatText.examples.last));
    await tester.pumpAndSettle();
    expect(api.chatCalls.single.turns.single.text, ChatText.examples.last);
    expect(find.text('성산일출봉 앞 이쁜선물가게를 추천해요.'), findsOneWidget);
    expect(find.text('성산일출봉 기준'), findsOneWidget);
    expect(find.text('이쁜선물가게'), findsOneWidget);
    expect(find.text('600m'), findsOneWidget);
    expect(find.text(ChatText.examples.first), findsNothing); // 대화가 시작되면 예시는 숨김
    expect(tester.takeException(), isNull);

    // 뒤로 가면 가게 목록
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text(PlaceText.title), findsOneWidget);
  });

  testWidgets('챗봇: 입력칸에 쓰고 보내기, 간단 추천 스티커, 처음부터', (tester) async {
    final api = FakeApi()..reply = const ChatReply(mode: 'rule', reply: '애월의 공방 1곳을 골라 봤어요.');
    await pumpApp(tester, api);
    await openChat(tester);
    await tester.enterText(find.byType(TextField), '애월에서 만들기 체험');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, ChatText.send));
    await tester.pumpAndSettle();
    expect(find.text(ChatText.ruleBadge), findsOneWidget);
    expect(find.text('애월의 공방 1곳을 골라 봤어요.'), findsOneWidget);

    await tester.tap(find.byTooltip(ChatText.reset));
    await tester.pumpAndSettle();
    expect(find.text(ChatText.examples.first), findsOneWidget);
  });

  testWidgets('챗봇: 서버가 꺼져 있으면 오류와 다시 보내기', (tester) async {
    final api = FakeApi()..failChat = true;
    await pumpApp(tester, api);
    await openChat(tester);
    await tester.tap(find.text(ChatText.examples.first));
    await tester.pumpAndSettle();
    expect(find.textContaining(ChatText.errorTitle), findsOneWidget);

    api.failChat = false;
    await tester.tap(find.text(ChatText.resend));
    await tester.pumpAndSettle();
    expect(find.text('추천해 드릴게요.'), findsOneWidget);
    expect(find.textContaining(ChatText.errorTitle), findsNothing);
  });

  testWidgets('챗봇: 내 위치 쓰기를 켜면 다음 말과 함께 위치를 보내고, 끌 수 있다', (tester) async {
    final api = FakeApi();
    await pumpApp(tester, api, locate: () async => const ChatLocation(lat: 33.4996, lng: 126.5312));
    await openChat(tester);
    await tester.tap(find.text(ChatText.locationOff));
    await tester.pumpAndSettle();
    expect(find.text(ChatText.locationOn), findsOneWidget);

    await tester.tap(find.text(ChatText.examples.first));
    await tester.pumpAndSettle();
    expect(api.chatCalls.single.location!.lat, 33.4996);

    await tester.tap(find.text(ChatText.locationOn));
    await tester.pumpAndSettle();
    expect(find.text(ChatText.locationOff), findsOneWidget);
  });

  testWidgets('챗봇: 위치를 거절하면 안내 문구', (tester) async {
    await pumpApp(tester, FakeApi(), locate: () async => throw const LocationException(LocationProblem.denied));
    await openChat(tester);
    await tester.tap(find.text(ChatText.locationOff));
    await tester.pumpAndSettle();
    expect(find.text(ChatText.locationDenied), findsOneWidget);
  });

  testWidgets('시트: 이 근처 다른 가게를 보여 주고, 누르면 그 가게로 바뀐다', (tester) async {
    final here = Place.fromJson(placeJson(id: '1', name: '섬조각', lat: 33.51, lng: 126.52));
    final api = FakeApi(places: [here])
      ..nearby = [Place.fromJson(placeJson(id: '2', name: '바로옆가게', category: '공방', lat: 33.511, lng: 126.52, distanceKm: 0.1))];
    await pumpApp(tester, api);
    await tester.tap(find.text('섬조각'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('바로옆가게'), 200, scrollable: find.byType(Scrollable).last);
    expect(find.text(PlaceText.nearbyTitle), findsOneWidget);
    expect(find.text('100m'), findsOneWidget);
    expect(api.nearbyCalls, ['1']);

    await tester.tap(find.text('바로옆가게'));
    await tester.pumpAndSettle();
    expect(api.nearbyCalls, ['1', '2']); // 바뀐 가게 기준으로 다시 받음
    expect(find.text('바로옆가게'), findsWidgets); // 시트 제목
  });

  testWidgets('시트: 좌표가 없는 가게는 근처를 찾지 않고 안내', (tester) async {
    final api = FakeApi(places: [placeOf('9', '바이즘')]);
    await pumpApp(tester, api);
    await tester.tap(find.text('바이즘'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text(PlaceText.nearbyNoCoords), 200, scrollable: find.byType(Scrollable).last);
    expect(api.nearbyCalls, isEmpty);
  });

  testWidgets('시트: 근처를 못 받으면 오류, 다시 시도로 받는다', (tester) async {
    final withCoords = Place.fromJson(placeJson(id: '3', name: '좌표가게', lat: 33.5, lng: 126.5));
    final failing = FakeApi(places: [withCoords])..failNearby = true;
    await pumpApp(tester, failing);
    await tester.tap(find.text('좌표가게'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.textContaining(PlaceText.nearbyError), 200, scrollable: find.byType(Scrollable).last);
    failing
      ..failNearby = false
      ..nearby = [Place.fromJson(placeJson(id: '4', name: '옆집', distanceKm: 0.3))];
    final retry = find.widgetWithText(OutlinedButton, PlaceText.retry);
    await tester.ensureVisible(retry);
    await tester.pumpAndSettle();
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(find.text('300m'), findsOneWidget);
  });
}
