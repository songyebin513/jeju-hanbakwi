import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/models/place.dart';
import 'package:jeju_hanbakwi/models/photo.dart';

import 'support.dart';

void main() {
  test('Place.fromJson: 공개 사진과 출처 칸을 읽는다', () {
    final place = Place.fromJson(placeJson(id: '8229205', name: '포도뮤지엄', category: '전시', photo: true));
    expect(place.name, '포도뮤지엄');
    expect(place.photo!.src, '/place-photos/8229205.jpg');
    expect(place.photo!.license, 'CC BY-SA 4.0');
    expect(place.photo!.sourceUrl, startsWith('https://commons.wikimedia.org/'));
  });

  test('Place.fromJson: 요약(details)의 칸과 가격 · 출처를 읽는다', () {
    final place = Place.fromJson(placeJson(details: true));
    final d = place.details!;
    expect(d.oneLiner, contains('벙커'));
    expect(d.items.first.price, '1만 9천 원 (2026년 기준)');
    expect(d.items.last.price, isEmpty);
    expect(d.checkedAt, '2026-12-01');
    expect(d.sources.single.url, 'https://kr.trip.com/blog/jejubunker');
    expect(d.sources.single.date, '2026-05');
  });

  test('Place.fromJson: 빠진 칸이 있어도 죽지 않고 빈 값이 된다', () {
    final place = Place.fromJson({'id': 'x', 'name': '이름만'});
    expect(place.address, isEmpty);
    expect(place.kakaoUrl, isEmpty);
    expect(place.photo, isNull);
    expect(place.details, isNull);
  });

  test('Photo: 없거나 src 가 비어 있으면 사진 없음으로 본다', () {
    expect(Photo.fromJsonOrNull(null), isNull);
    expect(Photo.fromJsonOrNull({'src': '', 'alt': ''}), isNull);
  });

  test('PlacePage.fromJson: 목록 · 전체 수 · next_cursor 를 읽는다 (null 이면 마지막)', () {
    final page = PlacePage.fromJson({
      'items': [placeJson()],
      'total': 549,
      'next_cursor': 'eyJ4IjoxfQ',
      'size': 30,
    });
    expect(page.items.single.kakaoCategory, '인테리어장식판매');
    expect(page.items.single.photo, isNull);
    expect(page.total, 549);
    expect(page.nextCursor, 'eyJ4IjoxfQ');
    final last = PlacePage.fromJson({'items': [placeJson()], 'total': 1, 'next_cursor': null, 'size': 30});
    expect(last.nextCursor, isNull);
  });
}
