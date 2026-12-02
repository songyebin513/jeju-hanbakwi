import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/brand.dart';
import 'package:jeju_hanbakwi/places.dart';

import 'support.dart';

/// 웹의 lib/places.test.ts 와 같은 규칙을 앱에서도 지키는지 봅니다.
void main() {
  test('koreanDate: YYYY-MM-DD 를 한국어 날짜로, 모양이 다르면 그대로', () {
    expect(koreanDate('2026-12-01'), '2026년 12월 1일');
    expect(koreanDate('2026-12'), '2026-12');
  });

  test('placesQuery: "전체" · 빈 검색어는 보내지 않는다', () {
    expect(placesQuery(category: '전체', area: '전체 지역', q: '  ', page: 1), {'page': '1', 'size': '30'});
  });

  test('placesQuery: 고른 조건과 다듬은 검색어를 보낸다', () {
    expect(placesQuery(category: '공방', area: '제주시 애월읍', q: ' 귤 ', page: 3, size: 10), {
      'category': '공방',
      'area': '제주시 애월읍',
      'q': '귤',
      'page': '3',
      'size': '10',
    });
  });

  test('appendPlaces: 이미 받은 가게가 또 오면 한 번만 둔다', () {
    final merged = appendPlaces([placeOf('1'), placeOf('2')], [placeOf('2'), placeOf('3')]);
    expect(merged.map((p) => p.id), ['1', '2', '3']);
  });

  test('hasMorePlaces', () {
    expect(hasMorePlaces(30, 549), isTrue);
    expect(hasMorePlaces(549, 549), isFalse);
  });

  test('shortAddress: "제주특별자치도" 를 뺀다', () {
    expect(shortAddress('제주특별자치도 제주시 중앙로7길 25'), '제주시 중앙로7길 25');
    expect(shortAddress('서귀포시 안덕면'), '서귀포시 안덕면');
  });

  test('지역 칩은 docs/api.md 의 13개 지역 + 전체 지역', () {
    expect(placeAreas.length, 14);
    expect(placeAreas.first, '전체 지역');
  });

  test('개수 글자는 천 단위 쉼표 (웹의 toLocaleString 과 같게)', () {
    expect(thousands(549), '549');
    expect(thousands(1234567), '1,234,567');
    expect(PlaceText.shown(30, 1200), '1,200곳 중 30곳을 보고 있어요');
  });
}
