import 'photo.dart';

/// 카카오맵에서 모은 실제 가게 한 곳(docs/api.md 의 Place).
class Place {
  final String id; // 카카오맵 장소 번호
  final String name;
  final String category; // 소품샵 · 기념품샵 · 공방 · 전시
  final String area; // 읍·면 단위 (예: 제주시 애월읍, 제주시 시내)
  final String kakaoCategory; // 카카오맵 업종 그대로
  final String address;
  final String kakaoUrl;
  final Photo? photo; // 대부분 null. 그때는 종류별 그림 판을 그립니다.

  const Place({
    required this.id,
    required this.name,
    required this.category,
    required this.area,
    required this.kakaoCategory,
    required this.address,
    required this.kakaoUrl,
    this.photo,
  });

  factory Place.fromJson(Map<String, dynamic> json) => Place(
    id: '${json['id'] ?? ''}',
    name: (json['name'] ?? '') as String,
    category: (json['category'] ?? '') as String,
    area: (json['area'] ?? '') as String,
    kakaoCategory: (json['kakao_category'] ?? '') as String,
    address: (json['address'] ?? '') as String,
    kakaoUrl: (json['kakao_url'] ?? '') as String,
    photo: Photo.fromJsonOrNull(json['photo']),
  );
}

/// GET /places 의 응답 한 쪽
class PlacePage {
  final List<Place> items;
  final int total;
  final int page;
  final int size;

  const PlacePage({required this.items, required this.total, required this.page, required this.size});

  factory PlacePage.fromJson(Map<String, dynamic> json) {
    final items = [for (final e in (json['items'] as List? ?? const [])) Place.fromJson(e as Map<String, dynamic>)];
    return PlacePage(
      items: items,
      total: (json['total'] as num?)?.toInt() ?? items.length,
      page: (json['page'] as num?)?.toInt() ?? 1,
      size: (json['size'] as num?)?.toInt() ?? items.length,
    );
  }
}
