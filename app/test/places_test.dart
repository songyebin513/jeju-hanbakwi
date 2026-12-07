import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/brand.dart';
import 'package:jeju_hanbakwi/models/place.dart';
import 'package:jeju_hanbakwi/places.dart';

import 'support.dart';

/// 웹의 lib/places.test.ts 와 같은 규칙을 앱에서도 지키는지 봅니다.
void main() {
  test('koreanDate: YYYY-MM-DD 를 한국어 날짜로, 모양이 다르면 그대로', () {
    expect(koreanDate('2026-12-01'), '2026년 12월 1일');
    expect(koreanDate('2026-12'), '2026-12');
  });

  test('placesQuery: "전체" · 빈 검색어는 보내지 않는다', () {
    expect(placesQuery(category: '전체', area: '전체 지역', q: '  '), {'size': '30'}); // cursor 도 page 도 없음
  });

  test('placesQuery: 고른 조건과 다듬은 검색어를 보낸다', () {
    expect(placesQuery(category: '공방', area: '제주시 애월읍', q: ' 귤 ', cursor: 'abc_-', size: 10), {
      'category': '공방',
      'area': '제주시 애월읍',
      'q': '귤',
      'cursor': 'abc_-',
      'size': '10',
    });
  });

  test('placesQuery: size 는 서버 상한 1~50 안으로 맞춰 보낸다', () {
    String size(int n) => placesQuery(category: '전체', area: '전체 지역', q: '', size: n)['size']!;
    expect(size(500), '50');
    expect(size(0), '1');
    expect(size(-3), '1');
    expect(size(30), '30');
    expect(placeMaxPageSize, 50);
  });

  test('appendPlaces: 이미 받은 가게가 또 오면 한 번만 둔다', () {
    final merged = appendPlaces([placeOf('1'), placeOf('2')], [placeOf('2'), placeOf('3')]);
    expect(merged.map((p) => p.id), ['1', '2', '3']);
  });

  test('hasMorePlaces: 서버가 next_cursor 를 줬을 때만 더 있다', () {
    expect(hasMorePlaces('eyJ4IjoxfQ'), isTrue);
    expect(hasMorePlaces(null), isFalse);
    expect(hasMorePlaces(''), isFalse);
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

  test('pickCurated: 분위기 요약이 있는 가게만, 사진 있는 곳 먼저, 그다음 이름 순으로 count 곳', () {
    final items = [
      Place.fromJson(placeJson(id: '1', name: '나', details: true)),
      Place.fromJson(placeJson(id: '2', name: '가')), // 요약 없음 → 뺌
      Place.fromJson(placeJson(id: '3', name: '다', details: true, photo: true)),
      Place.fromJson(placeJson(id: '4', name: '가', details: true)),
    ];
    expect(pickCurated(items, 5).map((p) => p.id), ['3', '4', '1']); // 사진(다) → 이름 순(가, 나)
    expect(pickCurated(items, 2).length, 2);
    expect(pickCurated([], 2), isEmpty);
  });
}
