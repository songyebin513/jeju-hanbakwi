/// 소품샵 미리 보기의 가게 한 곳(docs/api.md 의 Shop). 지금 DB 의 가게는 모두 학습용으로 지어낸 "가상의 가게"입니다.
class Shop {
  final String id;
  final String name;
  final String category; // 소품샵 · 기념품샵 · 공방 · 책방·문구 · 전시
  final String area; // 제주시 · 애월·한림 · 구좌·성산 · 서귀포·중문
  final String mood; // 바다 · 귤빛 · 현무암 · 오름 · 유채
  final String oneLiner;
  final String atmosphere; // 들어서면 어떤 느낌인지
  final List<String> keywords;
  final List<ShopItem> items; // 무엇을 파는지 (가격은 대강의 예시 글자)
  final String stay; // 머무는 시간
  final String tip;
  final Photo? photo;

  const Shop({
    required this.id,
    required this.name,
    required this.category,
    required this.area,
    required this.mood,
    required this.oneLiner,
    required this.atmosphere,
    required this.keywords,
    required this.items,
    required this.stay,
    required this.tip,
    this.photo,
  });

  // 서버가 빈 값을 보내도 앱이 죽지 않게 모든 칸에 기본값을 둡니다.
  factory Shop.fromJson(Map<String, dynamic> json) => Shop(
    id: '${json['id'] ?? ''}',
    name: (json['name'] ?? '') as String,
    category: (json['category'] ?? '') as String,
    area: (json['area'] ?? '') as String,
    mood: (json['mood'] ?? '') as String,
    oneLiner: (json['one_liner'] ?? '') as String,
    atmosphere: (json['atmosphere'] ?? '') as String,
    keywords: [for (final k in (json['keywords'] as List? ?? const [])) '$k'],
    items: [for (final i in (json['items'] as List? ?? const [])) ShopItem.fromJson(i as Map<String, dynamic>)],
    stay: (json['stay'] ?? '') as String,
    tip: (json['tip'] ?? '') as String,
    photo: Photo.fromJsonOrNull(json['photo']),
  );
}

class ShopItem {
  final String name;
  final String price;
  const ShopItem({required this.name, required this.price});

  factory ShopItem.fromJson(Map<String, dynamic> json) =>
      ShopItem(name: (json['name'] ?? '') as String, price: (json['price'] ?? '') as String);
}

/// 자유 이용 사진(CC0 · 퍼블릭 도메인 · CC BY-SA 등). 사진 아래에 찍은 사람 · 라이선스 · 원본 링크를 반드시 보여 줍니다.
class Photo {
  final String src; // 웹의 public/ 아래 경로, 예: /shops/shop-01.jpg (앱은 config.dart 의 photoUrl 로 주소를 만듭니다)
  final String alt;
  final String credit;
  final String license;
  final String sourceUrl;

  const Photo({
    required this.src,
    required this.alt,
    required this.credit,
    required this.license,
    required this.sourceUrl,
  });

  /// 사진이 없거나(null) 경로가 비어 있으면 null — 화면은 색 판을 그립니다.
  static Photo? fromJsonOrNull(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final src = (json['src'] ?? '') as String;
    if (src.isEmpty) return null;
    return Photo(
      src: src,
      alt: (json['alt'] ?? '') as String,
      credit: (json['credit'] ?? '') as String,
      license: (json['license'] ?? '') as String,
      sourceUrl: (json['source_url'] ?? '') as String,
    );
  }
}
