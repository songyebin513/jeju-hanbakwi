import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/app.dart';
import 'package:jeju_hanbakwi/brand.dart';
import 'package:jeju_hanbakwi/models/place.dart';
import 'package:jeju_hanbakwi/screens/places_screen.dart';
import 'package:jeju_hanbakwi/widgets/place_art.dart';
import 'package:jeju_hanbakwi/widgets/place_card.dart';
import 'package:jeju_hanbakwi/widgets/state_views.dart';

import 'support.dart';

/// 폰 폭 또는 넓은 화면으로 앱을 띄웁니다(첫 화면 = 실제 가게 목록). 검색 기다림은 0 으로.
/// 목록은 보이는 줄만 만들기 때문에, 카드까지 한 화면에 들어오게 세로를 길게 잡습니다.
Future<void> pumpApp(WidgetTester tester, FakeApi api, {Size size = const Size(400, 5200)}) async {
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
    expect(find.bySemanticsLabel(PlaceText.title), findsOneWidget); // 큰 제목은 네 줄로 나뉘어 그려져 읽기 라벨로 확인
    expect(find.text(PlaceText.sourceBadge), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('미리 보기'), findsNothing);
  });

  testWidgets('머리띠: 로고와 검색 · 메뉴 아이콘이 있고, 메뉴 판에 종류 메뉴가 열렸다 닫힌다', (tester) async {
    await pumpApp(tester, FakeApi(places: manyPlaces(3)));
    expect(find.byTooltip(NavText.search), findsOneWidget);
    await tester.tap(find.byTooltip(NavText.openMenu));
    await tester.pumpAndSettle();
    for (final item in NavText.menu) {
      expect(find.text(item.label), findsWidgets); // 메뉴 판 + (SHOP · EXHIBITION 은) EXPLORE 판에도 있음
    }
    await tester.tap(find.text('CRAFT')); // 종류를 고르고 판이 닫힘
    await tester.pumpAndSettle();
    expect(find.byTooltip(NavText.closeMenu), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('머리띠 메뉴 판에 "관리자" 가 있고, 눌러도 앱이 죽지 않는다', (tester) async {
    await pumpApp(tester, FakeApi(places: manyPlaces(3)));
    await tester.tap(find.byTooltip(NavText.openMenu));
    await tester.pumpAndSettle();
    final button = find.text(AdminText.navLink);
    expect(button, findsOneWidget);
    await tester.tap(button); // 테스트에는 브라우저가 없어 못 열립니다
    await tester.pumpAndSettle(const Duration(seconds: 6));
    expect(tester.takeException(), isNull); // 못 열어도 오류로 죽지 않음
  });

  testWidgets('실제 가게: 개수와 카드, 카카오맵 링크, "더 보기" 로 이어 받는다', (tester) async {
    final api = FakeApi(places: manyPlaces(45));
    await pumpApp(tester, api);
    expect(find.text(PlaceText.count(45)), findsOneWidget);
    expect(find.text(PlaceText.shown(30, 45)), findsOneWidget);
    expect(find.text(PlaceText.openMap), findsNothing);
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
    expect(api.placeCalls.last.cursor, isNotNull); // 받아 둔 next_cursor 로 이어 받음
    expect(find.text(PlaceText.more), findsNothing); // 이번 응답의 next_cursor 가 null 이라 단추가 사라짐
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
    // 추천 구역에도 같은 "다시 시도" 가 있어, 목록의 오류 상자 안에서 누릅니다
    await tester.tap(find.descendant(of: find.byType(MessageBox), matching: find.text(PlaceText.retry)));
    await tester.pumpAndSettle();
    expect(find.text(PlaceText.emptyTitle), findsWidgets); // 목록과 추천 구역 둘 다 비었다고 안내
  });

  testWidgets('실제 가게: 요약이 있는 카드는 한 줄 소개, 누르면 시트에 분위기 · 가격 · 출처가 나오고 닫힌다', (tester) async {
    final withDetails = Place.fromJson(placeJson(id: '1682547680', name: '빛의 벙커', category: '전시', details: true));
    await pumpApp(tester, FakeApi(places: [withDetails]));
    expect(find.text('옛 통신 벙커 안을 명화 영상으로 채운 몰입형 전시'), findsOneWidget); // 카드의 한 줄 소개

    // 같은 가게가 추천 구역에도 있어, 목록 카드 안의 이름을 누릅니다
    await tester.tap(find.descendant(of: find.byType(PlaceCard), matching: find.text('빛의 벙커')));
    await tester.pumpAndSettle();
    expect(find.text(PlaceText.detailsAtmosphere), findsOneWidget);
    // 시트 머리에는 종류(전시)에 맞는 젤리 그림
    expect(find.byWidgetPredicate((w) => w is PlaceArt && w.category == '전시'), findsOneWidget);
    expect(find.text(PlaceText.detailsItems), findsOneWidget);
    expect(find.text('1만 9천 원 (2026년 기준)'), findsOneWidget);
    expect(find.text('1~2시간'), findsOneWidget);
    expect(find.text(PlaceText.detailsSummaryNote('2026년 12월 1일')), findsOneWidget);
    expect(find.text('빛의 벙커 (트립닷컴 블로그) (2026-05)'), findsOneWidget);

    await tester.tap(find.byTooltip(PlaceText.close));
    await tester.pumpAndSettle();
    expect(find.text(PlaceText.detailsItems), findsNothing);
  });

  testWidgets('실제 가게: 요약이 없는 가게는 시트에 "아직 정리하지 못한 가게" 안내와 카카오맵 버튼', (tester) async {
    await pumpApp(tester, FakeApi(places: [placeOf('9', '바이즘')]));
    await tester.tap(find.text('바이즘'));
    await tester.pumpAndSettle();
    expect(find.text(PlaceText.noDetails), findsOneWidget);
    expect(find.widgetWithText(FilledButton, PlaceText.openMap), findsOneWidget);
    expect(find.text(PlaceText.detailsItems), findsNothing);
  });

  testWidgets('지역 지도: 지역별 수를 보여 주고, 지역을 누르면 그 지역으로 거르고 다시 누르면 전체 지역', (tester) async {
    final api = FakeApi(
      places: manyPlaces(3),
      areaCounts: const [
        AreaCount(area: '제주시 시내', count: 116),
        AreaCount(area: '제주시 애월읍', count: 81),
      ],
    );
    await pumpApp(tester, api);
    expect(find.text(PlaceText.areaMapTitle), findsOneWidget);
    expect(find.bySemanticsLabel(PlaceText.areaMapLabel('애월', 81, false)), findsOneWidget);
    expect(find.text('116'), findsOneWidget); // 동그라미 안의 수

    await tester.tap(find.text('애월'));
    await tester.pumpAndSettle();
    expect(api.placeCalls.last.area, '제주시 애월읍');
    expect(find.bySemanticsLabel(PlaceText.areaMapLabel('애월', 81, true)), findsOneWidget);

    await tester.tap(find.text('애월'));
    await tester.pumpAndSettle();
    expect(api.placeCalls.last.area, '전체 지역');
  });

  testWidgets('지역 지도: 지역을 누르면 ALL PLACES 로 내려가고, 다시 눌러 풀 때는 그 자리에 둔다', (tester) async {
    final api = FakeApi(
      places: manyPlaces(20),
      areaCounts: const [AreaCount(area: '제주시 애월읍', count: 81)],
    );
    await pumpApp(tester, api);
    // 기본 화면은 5200px 로 길어 내려갈 데가 없으니, 실제 폰 높이로 줄여 스크롤이 생기게 합니다
    tester.view.physicalSize = const Size(400, 800);
    await tester.pumpAndSettle();
    // 화면 전체를 세로로 미는 Scrollable (가로로 미는 칩 줄 등은 뺌)
    double offset() => tester
        .stateList<ScrollableState>(find.byType(Scrollable))
        .firstWhere((s) => s.position.axis == Axis.vertical)
        .position
        .pixels;
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -1400)); // 지도가 보이는 자리까지 내려옴
    await tester.pumpAndSettle();
    final before = offset();

    await tester.tap(find.text('애월'));
    await tester.pump(); // 내려가기 예약(다음 그림 뒤)
    await tester.pump(const Duration(milliseconds: 500)); // 목록을 다시 불러온 뒤 내려가려고 기다리는 400ms
    await tester.pumpAndSettle();
    final after = offset();
    expect(after, greaterThan(before)); // 지도 아래 가게 목록으로 내려옴

    await tester.drag(find.byType(CustomScrollView), const Offset(0, 700)); // 지도가 보이게 도로 올림
    await tester.pumpAndSettle();
    final mapSpot = offset();
    await tester.tap(find.text('애월')); // 이미 고른 지역을 다시 눌러 "전체 지역"
    await tester.pump(); // 내려가기 예약(다음 그림 뒤)
    await tester.pump(const Duration(milliseconds: 500)); // 목록을 다시 불러온 뒤 내려가려고 기다리는 400ms
    await tester.pumpAndSettle();
    expect(api.placeCalls.last.area, '전체 지역');
    expect(offset(), mapSpot); // 더 내려가지 않음
  });

  testWidgets('지역 지도: 종류 칩을 바꾸면 그 종류로 지역별 수를 다시 받는다', (tester) async {
    final api = FakeApi(places: manyPlaces(3));
    await pumpApp(tester, api);
    await tester.tap(find.widgetWithText(ChoiceChip, '공방').last);
    await tester.pumpAndSettle();
    expect(api.areaCalls.last.category, '공방');
  });

  testWidgets('지역 지도: 서버가 꺼져 있어도 지도 칸에만 오류가 나고 목록은 그대로', (tester) async {
    await pumpApp(tester, FakeApi(places: manyPlaces(3), failAreas: true));
    expect(find.text(PlaceText.areaMapError), findsOneWidget);
    expect(find.text(PlaceText.count(3)), findsOneWidget);
  });

  testWidgets('넓은 화면: 카드가 여러 열로 그려지고 왼쪽 메뉴가 없다', (tester) async {
    await pumpApp(tester, FakeApi(places: manyPlaces(6)), size: const Size(1280, 3600));
    expect(find.byType(NavigationRail), findsNothing);
    // 지역 지도 아래에 있는 카드까지 내려 봅니다 (머리 그림 · 큰 제목이 높아 넉넉히)
    final list = find.descendant(
      of: find.byType(PlacesScreen),
      matching: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down),
    );
    await tester.drag(list, const Offset(0, -1400));
    await tester.pumpAndSettle();
    final cards = find.byType(PlaceCard);
    expect(cards, findsWidgets);
    // 첫 두 카드가 한 줄(같은 높이)에 놓입니다
    expect(tester.getTopLeft(cards.at(0)).dy, tester.getTopLeft(cards.at(1)).dy);
    expect(tester.takeException(), isNull);
  });
}
