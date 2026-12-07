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
  final PlaceDetails?
  details; // 웹 자료를 읽고 요약한 분위기 · 파는 것 · 가격 (출처 포함). 자료가 없는 곳은 null.
  final double? lat; // 브이월드(국토교통부) 지오코더로 주소를 바꾼 건물 위치. 없으면 null.
  final double? lng;
  final double? distanceKm; // 근처 찾기 · 챗봇 기준점에서의 직선 거리(km). 그 밖의 목록에는 없음.

  const Place({
    required this.id,
    required this.name,
    required this.category,
    required this.area,
    required this.kakaoCategory,
    required this.address,
    required this.kakaoUrl,
    this.photo,
    this.details,
    this.lat,
    this.lng,
    this.distanceKm,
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
    details: PlaceDetails.fromJsonOrNull(json['details']),
    lat: (json['lat'] as num?)?.toDouble(),
    lng: (json['lng'] as num?)?.toDouble(),
    distanceKm: (json['distance_km'] as num?)?.toDouble(),
  );

  bool get hasCoords => lat != null && lng != null;
}

/// 웹 자료를 직접 읽고 요약한 분위기 · 파는 것 · 가격(docs/api.md 의 Place.details).
/// 실제 가게라 지어내지 않고, 모르는 칸은 비어 있습니다. 화면은 요약이라는 것과 모은 날 · 출처를 함께 보여 줍니다.
class PlaceDetails {
  final String oneLiner;
  final String atmosphere;
  final List<PlaceItem> items; // 가격은 출처에 나온 경우에만
  final String stay;
  final String tip;
  final String note; // 출처가 오래됐거나 확인하지 못한 점
  final String checkedAt; // 자료를 모은 날 (YYYY-MM-DD)
  final List<PlaceSource> sources;

  const PlaceDetails({
    required this.oneLiner,
    required this.atmosphere,
    required this.items,
    required this.stay,
    required this.tip,
    required this.note,
    required this.checkedAt,
    required this.sources,
  });

  /// 없으면(null) null — 화면은 "아직 정리하지 못한 가게" 안내를 보여 줍니다.
  static PlaceDetails? fromJsonOrNull(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    String text(String key) => (json[key] ?? '') as String;
    return PlaceDetails(
      oneLiner: text('one_liner'),
      atmosphere: text('atmosphere'),
      items: [
        for (final i in (json['items'] as List? ?? const []))
          PlaceItem.fromJson(i as Map<String, dynamic>),
      ],
      stay: text('stay'),
      tip: text('tip'),
      note: text('note'),
      checkedAt: text('checked_at'),
      sources: [
        for (final s in (json['sources'] as List? ?? const []))
          PlaceSource.fromJson(s as Map<String, dynamic>),
      ],
    );
  }
}

class PlaceItem {
  final String name;
  final String price; // 예: "1만 5천 원 (2026년 기준)", 모르면 ""
  const PlaceItem({required this.name, required this.price});

  factory PlaceItem.fromJson(Map<String, dynamic> json) => PlaceItem(
    name: (json['name'] ?? '') as String,
    price: (json['price'] ?? '') as String,
  );
}

class PlaceSource {
  final String title;
  final String url;
  final String date; // 출처 글의 날짜 (YYYY-MM, 모르면 "")
  const PlaceSource({
    required this.title,
    required this.url,
    required this.date,
  });

  factory PlaceSource.fromJson(Map<String, dynamic> json) => PlaceSource(
    title: (json['title'] ?? '') as String,
    url: (json['url'] ?? '') as String,
    date: (json['date'] ?? '') as String,
  );
}

/// GET /places 의 응답 한 묶음. nextCursor 가 null 이면 마지막입니다(값이 있으면 그대로 cursor 로 보내 이어 받음).
class PlacePage {
  final List<Place> items;
  final int total;
  final String? nextCursor;
  final int size;

  const PlacePage({
    required this.items,
    required this.total,
    required this.nextCursor,
    required this.size,
  });

  factory PlacePage.fromJson(Map<String, dynamic> json) {
    final items = [
      for (final e in (json['items'] as List? ?? const []))
        Place.fromJson(e as Map<String, dynamic>),
    ];
    return PlacePage(
      items: items,
      total: (json['total'] as num?)?.toInt() ?? items.length,
      nextCursor: json['next_cursor'] as String?,
      size: (json['size'] as num?)?.toInt() ?? items.length,
    );
  }
}

/// 지역 지도의 한 지역: 이름과 가게 수 (GET /places/areas 의 items 하나)
class AreaCount {
  final String area;
  final int count;
  const AreaCount({required this.area, required this.count});

  factory AreaCount.fromJson(Map<String, dynamic> json) =>
      AreaCount(area: (json['area'] ?? '') as String, count: (json['count'] as num?)?.toInt() ?? 0);
}

/// GET /places/nearby 의 응답 (total: 반경 안 전체 수)
class NearbyList {
  final List<Place> items;
  final int total;
  const NearbyList({required this.items, required this.total});

  factory NearbyList.fromJson(Map<String, dynamic> json) {
    final items = [for (final e in (json['items'] as List? ?? const [])) Place.fromJson(e as Map<String, dynamic>)];
    return NearbyList(items: items, total: (json['total'] as num?)?.toInt() ?? items.length);
  }
}
