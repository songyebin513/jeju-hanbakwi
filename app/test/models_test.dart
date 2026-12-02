import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/models/place.dart';
import 'package:jeju_hanbakwi/models/shop.dart';

import 'support.dart';

void main() {
  test('Shop.fromJson: 모든 칸과 사진을 읽는다', () {
    final shop = Shop.fromJson(shopJson(photo: true));
    expect(shop.name, '귤빛 상점');
    expect(shop.oneLiner, isNotEmpty);
    expect(shop.items.single.price, '1만~2만 원');
    expect(shop.photo!.src, '/shops/shop-01.jpg');
    expect(shop.photo!.sourceUrl, 'https://example.com/p');
  });

  test('Shop.fromJson: 빠진 칸이 있어도 죽지 않고 빈 값이 된다', () {
    final shop = Shop.fromJson({'id': 'x', 'name': '이름만'});
    expect(shop.keywords, isEmpty);
    expect(shop.items, isEmpty);
    expect(shop.photo, isNull);
  });

  test('Photo: 없거나 src 가 비어 있으면 사진 없음으로 본다', () {
    expect(Photo.fromJsonOrNull(null), isNull);
    expect(Photo.fromJsonOrNull({'src': '', 'alt': ''}), isNull);
  });

  test('PlacePage.fromJson: 목록 · 전체 수 · 쪽을 읽는다', () {
    final page = PlacePage.fromJson({
      'items': [placeJson()],
      'total': 549,
      'page': 2,
      'size': 30,
    });
    expect(page.items.single.kakaoCategory, '인테리어장식판매');
    expect(page.items.single.photo, isNull);
    expect(page.total, 549);
    expect(page.page, 2);
  });
}
