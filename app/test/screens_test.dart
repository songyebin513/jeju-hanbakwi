import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/app.dart';
import 'package:jeju_hanbakwi/brand.dart';
import 'package:jeju_hanbakwi/models/place.dart';
import 'package:jeju_hanbakwi/models/shop.dart';
import 'package:jeju_hanbakwi/screens/places_screen.dart';
import 'package:jeju_hanbakwi/widgets/place_card.dart';
import 'package:jeju_hanbakwi/widgets/shop_card.dart';

import 'support.dart';

/// 폰 폭(하단 탭) 또는 넓은 화면(왼쪽 메뉴)으로 앱을 띄웁니다. 검색 기다림은 0 으로.
/// 목록은 보이는 줄만 만들기 때문에, 카드까지 한 화면에 들어오게 세로를 길게 잡습니다.
Future<void> pumpApp(WidgetTester tester, FakeApi api, {Size size = const Size(400, 2400)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(JejuApp(api: api, searchDelay: Duration.zero));
  await tester.pumpAndSettle();
}

final sampleShops = [
  Shop.fromJson(shopJson(id: 'a', name: '귤빛 상점', category: '소품샵', mood: '귤빛', items: ['귤껍질 향 캔들', '귤 비누'])),
  Shop.fromJson(shopJson(id: 'b', name: '파도 공방', category: '공방', mood: '바다', items: ['유리 컵'])),
];

List<Place> manyPlaces(int n) => [for (var i = 1; i <= n; i++) placeOf('$i')];

Future<void> openPlacesTab(WidgetTester tester) async {
  await tester.tap(find.text(NavText.places));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('미리 보기: 가게 카드와 학습용 표시가 보이고, 분위기 칩으로 거른다', (tester) async {
    await pumpApp(tester, FakeApi(shops: sampleShops));
    expect(find.text(ShopText.sampleBadge), findsOneWidget);
    expect(find.byType(ShopCard), findsNWidgets(2));
    expect(find.text('2곳'), findsOneWidget);

    await tester.tap(find.text('바다 감성'));
    await tester.pumpAndSettle();
    expect(find.byType(ShopCard), findsOneWidget);
    expect(find.text('파도 공방'), findsOneWidget);
  });

  testWidgets('미리 보기: 카드를 누르면 시트에 파는 물건 · 가격 · 머무는 시간이 나오고 닫힌다', (tester) async {
    await pumpApp(tester, FakeApi(shops: sampleShops));
    await tester.tap(find.text('귤빛 상점'));
    await tester.pumpAndSettle();
    expect(find.text(ShopText.items), findsOneWidget);
    expect(find.text('1만~2만 원'), findsWidgets);
    expect(find.text('20분쯤'), findsOneWidget);

    await tester.tap(find.byTooltip(ShopText.close));
    await tester.pumpAndSettle();
    expect(find.text(ShopText.items), findsNothing);
  });

  testWidgets('미리 보기: 결과가 없으면 안내와 "조건 모두 지우기"', (tester) async {
    await pumpApp(tester, FakeApi(shops: sampleShops));
    await tester.enterText(find.byType(TextField).first, '없는물건');
    await tester.pumpAndSettle();
    expect(find.text(ShopText.emptyTitle), findsOneWidget);

    await tester.tap(find.text(ShopText.reset));
    await tester.pumpAndSettle();
    expect(find.byType(ShopCard), findsNWidgets(2));
  });

  testWidgets('미리 보기: 서버가 꺼져 있어도 죽지 않고 오류 상자, 다시 시도하면 카드', (tester) async {
    final api = FakeApi(shops: sampleShops, failShops: true);
    await pumpApp(tester, api);
    expect(find.text(ShopText.errorTitle), findsOneWidget);
    expect(find.textContaining('서버에 연결할 수 없어요'), findsOneWidget);

    api.failShops = false;
    await tester.tap(find.text(ShopText.retry));
    await tester.pumpAndSettle();
    expect(find.byType(ShopCard), findsNWidgets(2));
  });

  testWidgets('실제 가게: 개수와 카드, 카카오맵 링크, "더 보기" 로 이어 받는다', (tester) async {
    final api = FakeApi(places: manyPlaces(45));
    await pumpApp(tester, api);
    await openPlacesTab(tester);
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
    await tester.drag(list, const Offset(0, -300)); // 아래 탭 막대에 가리지 않게 조금 더 올립니다
    await tester.pumpAndSettle();
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(api.placeCalls.last.page, 2);
    expect(find.text(PlaceText.more), findsNothing);
  });

  testWidgets('실제 가게: 종류 칩을 누르면 그 종류로 다시 받는다', (tester) async {
    final api = FakeApi(places: manyPlaces(3));
    await pumpApp(tester, api);
    await openPlacesTab(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, '공방').last);
    await tester.pumpAndSettle();
    expect(api.placeCalls.last.category, '공방');
  });

  testWidgets('실제 가게: 서버가 꺼져 있으면 오류 상자, 결과가 없으면 안내', (tester) async {
    final api = FakeApi(failPlaces: true);
    await pumpApp(tester, api);
    await openPlacesTab(tester);
    expect(find.text(PlaceText.errorTitle), findsOneWidget);

    api.failPlaces = false;
    await tester.tap(find.text(PlaceText.retry));
    await tester.pumpAndSettle();
    expect(find.text(PlaceText.emptyTitle), findsOneWidget);
  });

  testWidgets('넓은 화면: 왼쪽 메뉴와 카드 여러 열로 그려진다', (tester) async {
    await pumpApp(
      tester,
      FakeApi(shops: sampleShops, places: manyPlaces(6)),
      size: const Size(1280, 900),
    );
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(ShopCard), findsNWidgets(2));
    // 두 카드가 한 줄(같은 높이)에 놓입니다
    expect(tester.getTopLeft(find.byType(ShopCard).first).dy, tester.getTopLeft(find.byType(ShopCard).last).dy);

    await openPlacesTab(tester);
    expect(find.byType(PlaceCard), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
