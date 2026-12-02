// 소품샵 미리 보기의 선택지와 거르기 순수 함수. 웹의 lib/shops.ts 를 옮겼습니다. 화면 없이 test/shops_test.dart 에서 시험합니다.
import 'models/shop.dart';

/// 종류. "전체" 는 거르지 않음입니다.
const shopCategories = ['전체', '소품샵', '기념품샵', '공방', '책방·문구', '전시'];

/// 지역. "전체 지역" 은 거르지 않음입니다.
const shopAreas = ['전체 지역', '제주시', '애월·한림', '구좌·성산', '서귀포·중문'];

/// 분위기 칩과 한 줄 설명
const shopMoods = [
  (mood: '바다', label: '바다 감성'),
  (mood: '귤빛', label: '귤빛 따뜻함'),
  (mood: '현무암', label: '현무암 빈티지'),
  (mood: '오름', label: '숲 · 오름 아늑함'),
  (mood: '유채', label: '유채 산뜻함'),
];

/// 분위기 이름 → 칩 글자. 모르는 분위기면 이름을 그대로 씁니다.
String moodLabel(String mood) {
  for (final m in shopMoods) {
    if (m.mood == mood) return m.label;
  }
  return mood;
}

/// 종류 · 지역 · 분위기(여러 개 고르면 그중 하나라도 맞으면) · 검색어로 가게를 거릅니다.
/// "전체" / "전체 지역" / 빈 목록은 거르지 않습니다.
List<Shop> findShops(
  List<Shop> shops, {
  String category = '전체',
  String area = '전체 지역',
  List<String> moods = const [],
  String q = '',
}) {
  final word = q.trim().toLowerCase();
  return shops.where((shop) {
    if (category != '전체' && shop.category != category) return false;
    if (area != '전체 지역' && shop.area != area) return false;
    if (moods.isNotEmpty && !moods.contains(shop.mood)) return false;
    if (word.isNotEmpty) {
      // 가게 이름 · 소개 · 분위기 낱말 · 파는 물건 이름에서 찾습니다 ("캔들" 로 찾으면 캔들 파는 가게)
      final text = [
        shop.name,
        shop.oneLiner,
        ...shop.keywords,
        ...shop.items.map((i) => i.name),
      ].join(' ').toLowerCase();
      if (!text.contains(word)) return false;
    }
    return true;
  }).toList();
}

/// 분위기 칩 하나를 켜고 끕니다 (여러 개 고를 수 있음). 원래 목록은 바꾸지 않습니다.
List<String> toggleMood(List<String> moods, String mood) =>
    moods.contains(mood) ? moods.where((m) => m != mood).toList() : [...moods, mood];

/// 종류마다 몇 곳인지 ("전체" 포함)
Map<String, int> countByCategory(List<Shop> shops) {
  final counts = <String, int>{'전체': shops.length};
  for (final shop in shops) {
    counts[shop.category] = (counts[shop.category] ?? 0) + 1;
  }
  return counts;
}
