/// 서비스 이름과 화면 문구를 한 곳에 모았습니다. 웹의 lib/brand.ts 와 같은 글을 씁니다.
class Brand {
  static const String name = '제주 한 바퀴';
  static const String tagline = '제주 소품샵 · 공방 · 전시 미리 보기';
}

/// 아래 탭(넓은 화면은 왼쪽 메뉴)의 이름
class NavText {
  static const String preview = '미리 보기';
  static const String places = '실제 가게';
}

/// 소품샵 미리 보기 화면(첫 화면)의 문구
class ShopText {
  // 제목 위에 기울인 세리프로 얹는 영문 장식 글씨 (잡지 표지 느낌)
  static const String kicker = 'little shops of Jeju';
  static const String title = '가기 전에 들여다보는 제주 소품샵 · 공방 · 전시';
  static const String description = '어떤 분위기인지, 무엇을 파는지, 얼마나 머물면 좋은지 미리 보고 마음에 드는 가게를 골라 보세요.';
  // 화면의 가게는 모두 지어낸 예시라는 것을 항상 보여 줍니다 (실제 가게로 오해하지 않게)
  static const String sampleBadge = '학습용 예시 · 가상의 가게';
  static const String sampleNote =
      '이 화면의 가게 이름 · 물건 · 가격은 화면 구성을 연습하려고 지어낸 예시예요. 실제 가게가 아닙니다. 사진은 분위기를 보여 주는 CC0 · 퍼블릭 도메인 사진이에요.';
  static const String searchPlaceholder = '가게나 물건 찾기 (예: 캔들)';
  static const String categoryLabel = '종류';
  static const String areaLabel = '지역';
  static const String moodTitle = '분위기로 고르기';
  static const String emptyTitle = '조건에 맞는 가게가 없어요';
  static const String emptyHint = '분위기 칩을 하나 끄거나 다른 지역을 골라 보세요.';
  static const String loading = '가게를 불러오는 중이에요...';
  static const String errorTitle = '가게를 불러오지 못했어요';
  static const String retry = '다시 시도';
  static const String reset = '조건 모두 지우기';
  static const String photoCredit = '사진';
  static const String photoSource = '원본 보기';
  static String count(int n) => '$n곳';

  // 가게를 누르면 열리는 시트의 소제목
  static const String atmosphere = '들어서면 이런 느낌';
  static const String items = '이런 걸 팔아요';
  static const String stay = '머무는 시간';
  static const String tip = '알고 가면 좋아요';
  static const String close = '닫기';
}

/// 실제 가게 목록 화면의 문구
class PlaceText {
  static const String kicker = 'real shops of Jeju';
  static const String title = '제주 실제 가게 목록';
  static const String description =
      '카카오맵에서 모은 제주의 소품샵 · 기념품샵 · 공방 · 전시 공간이에요. 종류와 지역으로 골라 보고, 영업시간과 길 찾기는 카카오맵에서 확인하세요.';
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
