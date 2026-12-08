import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/api/api_client.dart';
import 'package:jeju_hanbakwi/app.dart';
import 'package:jeju_hanbakwi/brand.dart';
import 'package:jeju_hanbakwi/controllers/auth_controller.dart';
import 'package:jeju_hanbakwi/controllers/location_controller.dart';
import 'package:jeju_hanbakwi/key_store.dart';
import 'package:jeju_hanbakwi/models/chat.dart';
import 'package:jeju_hanbakwi/models/place.dart';

import 'support.dart';

/// 폰 폭으로 앱을 띄웁니다. locate 를 넣으면 챗봇에 "내 위치 쓰기" 버튼이 생깁니다.
/// auth 를 넣지 않으면 로그인한 상태(토큰 tok)입니다. keys 는 본인 키를 두는 곳(기본: 비어 있는 메모리).
Future<void> pumpApp(WidgetTester tester, FakeApi api, {Locate? locate, AuthController? auth, KeyStore? keys}) async {
  tester.view.physicalSize = const Size(400, 5200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    JejuApp(
      api: api,
      searchDelay: Duration.zero,
      locate: locate,
      auth: auth ?? signedInAuth(api),
      keys: keys ?? MemoryKeyStore(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> openChat(WidgetTester tester) async {
    await tester.tap(find.byTooltip(NavText.openMenu)); // 폰 폭에서는 챗봇 링크가 메뉴 판 안에 있습니다
  await tester.pumpAndSettle();
  await tester.tap(find.text('${ChatText.navLink} ↗'));
  await tester.pumpAndSettle();
}

void main() {
  loginTests();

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
    expect(find.bySemanticsLabel(PlaceText.title), findsOneWidget);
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

void loginTests() {
  testWidgets('챗봇 로그인: 로그인 창(브라우저)을 열지 못하면 아무 일 없는 것처럼 두지 않고 안내한다', (tester) async {
    final api = FakeApi();
    final gateway = FakeAuthGateway()..opens = false;
    await pumpApp(tester, api, auth: AuthController(api: api, gateway: gateway)..start());
    await openChat(tester);
    expect(find.text(ChatText.loginOpenFailed), findsNothing);
    await tester.tap(find.text(ChatText.signIn));
    await tester.pumpAndSettle();
    expect(find.text(ChatText.loginOpenFailed), findsOneWidget);
  });

  testWidgets('챗봇 로그인: 로그인 전에는 입력칸 대신 안내, 예시는 눌리지 않고, 로그인 버튼은 구글 로그인을 부른다', (tester) async {
    final api = FakeApi();
    final gateway = FakeAuthGateway();
    await pumpApp(tester, api, auth: AuthController(api: api, gateway: gateway)..start());
    await openChat(tester);
    expect(find.text(ChatText.loginTitle), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text(ChatText.examples.first));
    await tester.pumpAndSettle();
    expect(api.chatCalls, isEmpty);

    await tester.tap(find.text(ChatText.signIn));
    expect(gateway.signInCalls, 1);

    gateway.emit('new-token'); // 구글에서 돌아옴
    await tester.pumpAndSettle();
    expect(find.text(ChatText.loginTitle), findsNothing);
    expect(find.text('무료 3번 남음'), findsOneWidget);
    expect(api.quotaCalls, ['new-token']);
  });

  testWidgets('챗봇 로그인: 설정이 없으면 안내만', (tester) async {
    await pumpApp(tester, FakeApi(), auth: AuthController(api: FakeApi()));
    await openChat(tester);
    expect(find.text(ChatText.loginDisabled), findsOneWidget);
  });

  testWidgets('챗봇 로그인: 서버가 토큰을 확인하지 못하면 안내만 (화면은 죽지 않음)', (tester) async {
    final down = FakeApi()..failMe = true;
    await pumpApp(tester, down, auth: signedInAuth(down));
    await openChat(tester);
    expect(find.text(ChatText.loginServerError), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('챗봇 로그인: 로그아웃 버튼을 누르면 다시 로그인 안내', (tester) async {
    await pumpApp(tester, FakeApi());
    await openChat(tester);
    await tester.tap(find.byTooltip(ChatText.signOut));
    await tester.pumpAndSettle();
    expect(find.text(ChatText.loginTitle), findsOneWidget);
  });

  testWidgets('챗봇 로그인: 로그아웃하면 이 기기에 둔 본인 Gemini 키도 지운다 (다음 사람이 쓰지 않게)', (tester) async {
    final keys = MemoryKeyStore('my-test-key');
    await pumpApp(tester, FakeApi(), keys: keys);
    await openChat(tester);
    await tester.tap(find.byTooltip(ChatText.signOut));
    await tester.pumpAndSettle();
    expect(keys.value, '');
    expect(find.text(ChatText.loginTitle), findsOneWidget);
  });

  testWidgets('챗봇 무료 3번: 답마다 남은 횟수, 다 쓰면(403) 키 칸이 열리고 키를 넣어 다시 보내면 본인 키로 묻는다', (tester) async {
    final api = FakeApi()..reply = const ChatReply(mode: 'ai', reply: '추천해요.', freeLeft: 0);
    final keys = MemoryKeyStore();
    await pumpApp(tester, api, keys: keys);
    await openChat(tester);
    await tester.tap(find.text(ChatText.examples.first));
    await tester.pumpAndSettle();
    expect(api.chatCalls.single.token, 'tok');
    expect(find.text('무료를 모두 썼어요'), findsOneWidget);

    api.chatError = const ApiException('무료 3번을 모두 썼어요. 본인 Gemini API 키를 넣으면 계속 쓸 수 있어요.', statusCode: 403);
    await tester.enterText(find.byType(TextField), '애월 소품');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, ChatText.send));
    await tester.pumpAndSettle();
    expect(find.text(ChatText.keyTitle), findsWidgets); // 키 칸이 저절로 열림

    final keyField = find.widgetWithText(TextField, ChatText.keyTitle);
    await tester.enterText(keyField, ' AIzaSyTESTKEY1234 ');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, ChatText.keySave));
    await tester.pumpAndSettle();
    expect(keys.value, 'AIzaSyTESTKEY1234');
    expect(find.text('${ChatText.keySaved}: AIza…1234'), findsOneWidget);
    expect(find.text('내 Gemini 키로 묻는 중'), findsOneWidget);

    api.chatError = null;
    await tester.tap(find.text(ChatText.resend));
    await tester.pumpAndSettle();
    expect(api.chatCalls.last.ownKey, 'AIzaSyTESTKEY1234');
    expect(find.text(ChatText.keyTitle), findsNothing); // 성공하면 다시 닫힘

    // 지우기: 내 API 키 버튼으로 열고 지우면 저장소도 비워짐
    await tester.tap(find.text(ChatText.keyButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ChatText.keyRemove));
    await tester.pumpAndSettle();
    expect(keys.value, '');
  });
}
