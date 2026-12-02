import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/shops.dart';

import 'support.dart';

/// 웹의 lib/shops.test.ts 와 같은 규칙을 앱에서도 지키는지 봅니다.
void main() {
  final shops = [
    shopOf(id: 'a', name: '귤빛 상점', category: '소품샵', area: '구좌·성산', mood: '귤빛', items: ['귤껍질 향 캔들']),
    shopOf(id: 'b', name: '파도 공방', category: '공방', area: '애월·한림', mood: '바다', items: ['유리 컵']),
    shopOf(id: 'c', name: '돌담 책방', category: '책방·문구', area: '제주시', mood: '현무암', items: ['엽서']),
  ];

  test('조건이 없으면 모두 돌려준다', () {
    expect(findShops(shops).length, 3);
  });

  test('종류 · 지역으로 거른다', () {
    expect(findShops(shops, category: '공방').map((s) => s.id), ['b']);
    expect(findShops(shops, area: '제주시').map((s) => s.id), ['c']);
  });

  test('분위기는 여러 개 중 하나라도 맞으면 남긴다', () {
    expect(findShops(shops, moods: ['바다', '현무암']).map((s) => s.id), ['b', 'c']);
  });

  test('검색어는 파는 물건 이름에서도 찾고 앞뒤 공백을 무시한다', () {
    expect(findShops(shops, q: ' 캔들 ').map((s) => s.id), ['a']);
    expect(findShops(shops, q: '없는말'), isEmpty);
  });

  test('toggleMood: 켜고 끄며 원래 목록은 바꾸지 않는다', () {
    final before = ['바다'];
    expect(toggleMood(before, '귤빛'), ['바다', '귤빛']);
    expect(toggleMood(before, '바다'), isEmpty);
    expect(before, ['바다']);
  });

  test('countByCategory: 전체와 종류마다 개수', () {
    expect(countByCategory(shops), {'전체': 3, '소품샵': 1, '공방': 1, '책방·문구': 1});
  });

  test('moodLabel: 칩 글자, 모르는 분위기는 그대로', () {
    expect(moodLabel('오름'), '숲 · 오름 아늑함');
    expect(moodLabel('눈'), '눈');
  });
}
