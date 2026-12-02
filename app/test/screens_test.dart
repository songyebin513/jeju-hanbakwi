import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/app.dart';
import 'package:jeju_hanbakwi/brand.dart';
import 'package:jeju_hanbakwi/models/place.dart';
import 'package:jeju_hanbakwi/screens/places_screen.dart';
import 'package:jeju_hanbakwi/widgets/place_card.dart';

import 'support.dart';

/// 폰 폭 또는 넓은 화면으로 앱을 띄웁니다(첫 화면 = 실제 가게 목록). 검색 기다림은 0 으로.
/// 목록은 보이는 줄만 만들기 때문에, 카드까지 한 화면에 들어오게 세로를 길게 잡습니다.
Future<void> pumpApp(WidgetTester tester, FakeApi api, {Size size = const Size(400, 2400)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(JejuApp(api: api, searchDelay: Duration.zero));
  await tester.pumpAndSettle();
}

List<Place> manyPlaces(int n) => [for (var i = 1; i <= n; i++) placeOf('$i')];

void main() {
  testWidgets('첫 화면은 실제 가게 목록이고, 아래 탭(화면 이동)이 없다', (tester) async {
    await pumpApp(tester, FakeApi(places: manyPlaces(3)));
    expect(find.text(PlaceText.title), findsOneWidget);
    expect(find.text(PlaceText.sourceBadge), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('미리 보기'), findsNothing);
  });

  testWidgets('실제 가게: 개수와 카드, 카카오맵 링크, "더 보기" 로 이어 받는다', (tester) async {
    final api = FakeApi(places: manyPlaces(45));
    await pumpApp(tester, api);
    expect(find.text(PlaceText.count(45)), findsOneWidget);
    expect(find.text(PlaceText.shown(30, 45)), findsOneWidget);
    expect(find.text(PlaceText.openMap), findsWidgets);
    expect(find.text('제주시 중앙로7길 25 1층'), findsWidgets); // "제주특별자치도" 를 뺀 주소

    final more = find.text(PlaceText.more);
    // 실제 가게 화면의 세로 목록 (칩 줄의 가로 스크롤과 구별)
    final list = find.descendant(
      of: find.byType(PlacesScreen),
      matching: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down),
    );
    await tester.scrollUntilVisible(more, 400, scrollable: list);
    await tester.drag(list, const Offset(0, -300)); // 버튼이 화면 가장자리에 걸리지 않게 조금 더 올립니다
    await tester.pumpAndSettle();
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(api.placeCalls.last.page, 2);
    expect(find.text(PlaceText.more), findsNothing);
  });

  testWidgets('실제 가게: 종류 칩을 누르면 그 종류로 다시 받는다', (tester) async {
    final api = FakeApi(places: manyPlaces(3));
    await pumpApp(tester, api);
    await tester.tap(find.widgetWithText(ChoiceChip, '공방').last);
    await tester.pumpAndSettle();
    expect(api.placeCalls.last.category, '공방');
  });

  testWidgets('실제 가게: 서버가 꺼져 있으면 오류 상자, 결과가 없으면 안내', (tester) async {
    final api = FakeApi(failPlaces: true);
    await pumpApp(tester, api);
    expect(find.text(PlaceText.errorTitle), findsOneWidget);

    api.failPlaces = false;
    await tester.tap(find.text(PlaceText.retry));
    await tester.pumpAndSettle();
    expect(find.text(PlaceText.emptyTitle), findsOneWidget);
  });

  testWidgets('넓은 화면: 카드가 여러 열로 그려지고 왼쪽 메뉴가 없다', (tester) async {
    await pumpApp(tester, FakeApi(places: manyPlaces(6)), size: const Size(1280, 900));
    expect(find.byType(NavigationRail), findsNothing);
    final cards = find.byType(PlaceCard);
    expect(cards, findsWidgets);
    // 첫 두 카드가 한 줄(같은 높이)에 놓입니다
    expect(tester.getTopLeft(cards.at(0)).dy, tester.getTopLeft(cards.at(1)).dy);
    expect(tester.takeException(), isNull);
  });
}
