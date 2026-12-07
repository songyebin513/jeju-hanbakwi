// 실제 가게 목록의 선택지와 순수 함수. 웹의 lib/places.ts 를 옮겼습니다. 화면 없이 test/places_test.dart 에서 시험합니다.
import 'models/place.dart';

/// 종류 칩. "전체" 는 거르지 않음입니다.
const placeCategories = ['전체', '소품샵', '기념품샵', '공방', '전시'];

/// 지역 칩. 서버의 area 값과 글자가 똑같아야 합니다(docs/api.md). "전체 지역" 은 거르지 않음입니다.
const placeAreas = [
  '전체 지역',
  '제주시 시내',
  '제주시 애월읍',
  '제주시 한림읍',
  '제주시 한경면',
  '제주시 조천읍',
  '제주시 구좌읍',
  '제주시 우도면',
  '서귀포시 시내',
  '서귀포시 대정읍',
  '서귀포시 안덕면',
  '서귀포시 남원읍',
  '서귀포시 표선면',
  '서귀포시 성산읍',
];

/// 한 번에 받아 오는 개수. "더 보기" 를 누를 때마다 이만큼 더 받습니다.
const placePageSize = 30;

/// 서버가 받는 size 의 상한(docs/api.md). 이보다 크게 보내면 서버가 422 로 거절합니다.
const placeMaxPageSize = 50;

/// 고른 조건으로 GET /places 의 쿼리를 만듭니다. "전체" · 빈 검색어는 보내지 않습니다.
/// cursor: 처음 요청은 null(보내지 않음), 이어 받을 때는 앞 응답의 next_cursor 를 그대로. size 는 1~50 으로 맞춥니다.
Map<String, String> placesQuery({
  required String category,
  required String area,
  required String q,
  String? cursor,
  int size = placePageSize,
}) {
  final word = q.trim();
  return {
    if (category.isNotEmpty && category != '전체') 'category': category,
    if (area.isNotEmpty && area != '전체 지역') 'area': area,
    if (word.isNotEmpty) 'q': word,
    if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
    'size': '${size.clamp(1, placeMaxPageSize)}',
  };
}

/// "더 보기" 로 받은 쪽을 이어 붙입니다. 그 사이 목록이 바뀌어 같은 가게가 또 오면 한 번만 둡니다.
List<Place> appendPlaces(List<Place> prev, List<Place> next) {
  final seen = {for (final p in prev) p.id};
  return [...prev, ...next.where((p) => !seen.contains(p.id))];
}

/// 아직 받아 오지 않은 가게가 남았는지: 서버가 next_cursor 를 줬을 때만입니다(null 이면 "더 보기" 를 숨깁니다).
bool hasMorePlaces(String? nextCursor) => nextCursor != null && nextCursor.isNotEmpty;

/// "제주특별자치도 " 는 모든 주소에 붙어 있어 화면에서는 뺍니다.
String shortAddress(String address) => address.replaceFirst(RegExp(r'^제주특별자치도\s*'), '');

/// "2026-12-01" → "2026년 12월 1일" (요약을 언제 모았는지 보여 줄 때). 모양이 다르면 그대로 둡니다. (웹의 koreanDate)
String koreanDate(String iso) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(iso);
  if (match == null) return iso;
  return '${match[1]}년 ${int.parse(match[2]!)}월 ${int.parse(match[3]!)}일';
}

/// 시트의 "이 근처 다른 가게": 이 반경(km) 안에서 가까운 순으로 이만큼
const nearbyRadiusKm = 5;
const nearbyLimit = 5;

/// 가게 기준 근처 찾기 쿼리. 좌표가 없는 가게면 null (찾지 않음)
Map<String, String>? nearbyQuery(Place place, {num radiusKm = nearbyRadiusKm, int limit = nearbyLimit}) {
  if (!place.hasCoords) return null;
  return {
    'lat': '${place.lat}',
    'lng': '${place.lng}',
    'exclude': place.id,
    'radius_km': '$radiusKm',
    'limit': '$limit',
  };
}

/// 0.2 → "200m", 1.25 → "1.3km" (서버가 소수 첫째 자리로 줍니다. 웹의 formatDistance 와 같음)
String formatDistance(double km) => km < 1 ? '${(km * 1000).round()}m' : '${km.toStringAsFixed(1)}km';

/// CURATED PICKS: 받아 온 가게 중 분위기 요약(details.oneLiner)이 있는 곳만, 사진이 있는 곳을 먼저, 그다음 이름 순으로 count 곳.
/// 지어낸 가게 없이 서버가 준 목록 안에서만 고릅니다. (웹의 pickCurated)
List<Place> pickCurated(List<Place> items, int count) {
  final list = items.where((p) => p.details?.oneLiner.isNotEmpty ?? false).toList()
    ..sort((a, b) {
      final photo = (b.photo != null ? 1 : 0) - (a.photo != null ? 1 : 0);
      return photo != 0 ? photo : a.name.compareTo(b.name);
    });
  return list.take(count).toList();
}
