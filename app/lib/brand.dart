/// 서비스 이름과 화면 문구를 한 곳에 모았습니다. 웹의 lib/brand.ts 와 같은 글을 씁니다.
class Brand {
  static const String name = '제주 한 바퀴';
  static const String tagline = '제주 소품샵 · 기념품샵 · 공방 · 전시';
}

/// 실제 가게 목록 화면의 문구
class PlaceText {
  static const String kicker = 'real shops of Jeju';
  // 메인 카피: "제주를 찾고, 내 분위기를 찾자" (영문 그대로 크게 씁니다)
  static const String title = 'FIND JEJU, FIND YOUR VIBE';
  static const String description =
      '카카오맵에서 모은 제주의 소품샵 · 기념품샵 · 공방 · 전시 공간에서 내 취향에 맞는 곳을 찾아보세요. 종류와 지역으로 골라 보고, 영업시간과 길 찾기는 카카오맵에서 확인하세요.';
  // 실제 가게라는 것과 정보가 바뀔 수 있다는 것을 항상 보여 줍니다
  static const String sourceBadge = '카카오맵 · 2026년 12월 모음';
  static const String sourceNote =
      '가게 이름 · 주소는 2026년 12월 1일 카카오맵 검색 결과예요. 문을 닫거나 옮긴 곳이 있을 수 있으니 가기 전에 카카오맵에서 확인하세요. 분류는 카카오맵 업종으로 나눠 조금 섞여 있을 수 있어요.';
  static const String searchPlaceholder = '가게 이름 찾기 (예: 귤)';
  static const String categoryLabel = '종류';
  static const String areaLabel = '지역';
  static String count(int total) => '${thousands(total)}곳';
  static String shown(int shown, int total) => '${thousands(total)}곳 중 ${thousands(shown)}곳을 보고 있어요';
  static const String openMap = '카카오맵에서 보기';
  // 그림 판 구석의 작은 스티커: 사진이 아니라 종류 그림이라는 표시 (사진은 카카오맵에서)
  static const String noPhoto = '사진은 카카오맵에서';
  static const String photoCredit = '사진';
  static const String photoSource = '원본';
  static const String loading = '가게를 불러오는 중이에요...';
  static const String errorTitle = '가게를 불러오지 못했어요';
  static const String retry = '다시 시도';
  static const String emptyTitle = '조건에 맞는 가게가 없어요';
  static const String emptyHint = '다른 지역이나 종류를 고르거나 검색어를 지워 보세요.';
  static const String reset = '조건 모두 지우기';
  static const String more = '더 보기';
  static const String moreError = '더 불러오지 못했어요';
  static const String linkError = '링크를 열지 못했어요';

  // 카드를 누르면 열리는 시트 (웹의 PLACE_TEXT 와 같은 글)
  static const String detailsAtmosphere = '들어서면 이런 느낌';
  static const String detailsItems = '이런 걸 팔아요';
  static const String detailsStay = '머무는 시간';
  static const String detailsTip = '알고 가면 좋아요';
  static String detailsSummaryNote(String date) => '$date에 웹 자료를 읽고 요약했어요. 가격·영업시간은 바뀔 수 있으니 가기 전에 확인하세요.';
  static const String noDetails = '아직 분위기 · 파는 것을 정리하지 못한 가게예요. 영업시간과 파는 물건은 카카오맵에서 확인해 주세요.';
  static const String close = '닫기';

  // 지역 칩 아래 "제주 지역 지도" (가게 주소를 좌표로 바꾸지 않은 개략도) — 웹과 같은 글
  static const String areaMapTitle = '지역 지도';
  static const String areaMapNote = '지역마다 가게 수를 보여 주는 개략도예요. 실제 경계 · 거리와 달라요. 지역을 누르면 그 지역 가게만 보여요.';
  static String areaMapLabel(String short, int count, bool active) =>
      '$short ${thousands(count)}곳${active ? ' (선택됨, 다시 누르면 전체 지역)' : ''}';
  static const String areaMapError = '지역별 가게 수를 불러오지 못했어요';
}

/// 1234 → "1,234" (웹의 toLocaleString("ko-KR") 과 같은 모양)
String thousands(int n) {
  final digits = n.abs().toString();
  final out = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return out.toString();
}
