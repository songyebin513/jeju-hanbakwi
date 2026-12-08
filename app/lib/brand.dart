/// 서비스 이름과 화면 문구를 한 곳에 모았습니다. 웹의 lib/brand.ts 와 같은 글을 씁니다.
class Brand {
  static const String name = 'JEJU EDIT';
  static const String tagline = '제주 소품샵 · 기념품샵 · 공방 · 전시';
}

/// 머리띠 메뉴 (웹의 NAV_TEXT). category 를 누르면 그 종류만 걸러 목록으로 내려갑니다.
class NavText {
  static const List<({String label, String? category})> menu = [
    (label: 'SHOP', category: '소품샵'),
    (label: 'CRAFT', category: '공방'),
    (label: 'EXHIBITION', category: '전시'),
    (label: 'EDITORIAL', category: null), // 종류가 아니라 CURATED PICKS 구역으로
  ];
  static const String search = '검색';
  static const String openMenu = '메뉴 열기';
  static const String closeMenu = '메뉴 닫기';
}

/// 첫 화면 구역 제목 (웹의 HOME_TEXT 와 같은 글)
class HomeText {
  static const String heroScript = 'Jeju';
  static const String exploreTitle = 'EXPLORE JEJU';
  static const String exploreLead = '제주에서 만날 수 있는 공간';
  static const String exploreMore = 'VIEW ALL';
  // EXPLORE 판(네 종류 모두): 영문 이름 → 실제 종류(서버 category 값)
  static const List<({String label, String category, String note})> explore = [
    (label: 'SHOP', category: '소품샵', note: '작은 물건이 모인 가게'),
    (label: 'SOUVENIR', category: '기념품샵', note: '제주 기념품을 파는 곳'),
    (label: 'STUDIO', category: '공방', note: '직접 만들어 보는 곳'),
    (label: 'EXHIBITION', category: '전시', note: '보고 머무는 공간'),
  ];
  static String exploreCount(int n) => '${thousands(n)} PLACES';
  static String exploreGo(String category) => '$category 가게만 보기';
  static const String searchTitle = 'SEARCH & FILTER';
  static const String searchLead = '이름 · 종류 · 지역으로 골라 보기';
  static const String mapTitle = 'JEJU MAP';
  static const String mapLead = 'Find the places that match your taste.';
  static const String listTitle = 'ALL PLACES';
  static const String curatedTitle = 'CURATED PICKS';
  static const String curatedLead = '종류마다 분위기 · 파는 것을 정리해 둔 곳부터 골랐어요';
  static const String curatedNote = '고른 기준: 종류마다 분위기 요약이 있는 가게 중 사진이 있는 곳을 먼저, 그다음 이름 순. 광고나 제휴가 아니에요.';
  static const String curatedError = '추천 공간을 불러오지 못했어요';
}

/// 실제 가게 목록 화면의 문구
class PlaceText {
  // 메인 카피: "제주를 찾고, 내 분위기를 찾자" (영문 그대로 크게 씁니다)
  static const String title = 'FIND YOUR JEJU, FIND YOUR VIBE';
  static const String subtitle = 'Discover your taste in Jeju.';
  static const String description = '소품샵부터 기념품샵, 공방, 전시까지 제주의 다양한 공간을 한눈에';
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
  static const String detailsAtmosphere = '어떤 곳?';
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

  // 시트 아래 "이 근처 다른 가게" (가게 주소를 브이월드로 바꾼 좌표 사이의 직선 거리) — 웹과 같은 글
  static const String nearbyTitle = '이 근처 다른 가게';
  static const String nearbyLoading = '가까운 가게를 찾는 중이에요...';
  static const String nearbyEmpty = '5km 안에 다른 가게가 없어요.';
  static const String nearbyNoCoords = '이 가게는 위치 정보가 없어 근처 가게를 찾을 수 없어요.';
  static const String nearbyError = '근처 가게를 불러오지 못했어요';
  static const String nearbyNote = '거리는 직선 거리예요. 걷거나 차로 가는 길은 더 길 수 있어요.';
  static const String coordsCredit = '위치: 브이월드(국토교통부) 주소 좌표';
}

/// 머리띠의 "관리자" 버튼 문구. 관리자 화면은 웹에만 있어서 누르면 웹의 /admin 을 브라우저로 엽니다.
class AdminText {
  static const String navLink = '관리자';
}

/// 가게 추천 챗봇 화면의 문구 (웹의 CHAT_TEXT 와 같은 글)
class ChatText {
  static const String navLink = '챗봇에게 묻기';
  static const String title = '어디 갈지 물어보세요';
  static const String description = '원하는 분위기, 사고 싶은 것, 만들어 보고 싶은 것, 보고 싶은 것, 가려는 곳을 말하면 그 근처의 추천지를 알려 드려요.';
  static const String greeting = '안녕하세요! 제주 소품샵 · 기념품샵 · 공방 · 전시를 골라 드리는 챗봇이에요. 어떤 하루를 보내고 싶으세요?';
  // 처음 화면에서 눌러 바로 보낼 수 있는 예시 질문 (분위기 · 사기 · 만들기 · 보기 · 근처)
  static const List<String> examples = [
    '바다 느낌 나는 조용한 소품샵 추천해 주세요',
    '부모님 선물로 살 제주 기념품 어디가 좋아요?',
    '애월에서 향수나 도자기 만들기 체험하고 싶어요',
    '비 오는 날 볼 만한 전시 알려 주세요',
    '성산일출봉 가는데 근처에 들를 만한 곳 있어요?',
  ];
  static const String placeholder = '예: 협재해수욕장 근처에서 귤 소품 사고 싶어요';
  static const String inputLabel = '챗봇에게 보낼 말';
  static const String send = '보내기';
  static const String sending = '가게를 고르는 중이에요...';
  static const String ruleBadge = '간단 추천';
  static const String ruleHint = 'AI 를 쓸 수 없어 낱말로만 고른 추천이에요.';
  static const String errorTitle = '답을 받지 못했어요';
  static const String resend = '다시 보내기';
  static const String reset = '처음부터';
  // "내 위치 쓰기": 켜면 관광지 이름 없이 "근처"라고만 해도 지금 있는 곳 기준으로 골라요
  static const String locationOff = '내 위치 쓰기';
  static const String locationAsking = '위치를 확인하는 중...';
  static const String locationOn = '내 위치 기준 켜짐';
  static const String locationTurnOff = '내 위치 끄기';
  static const String locationHint = '위치는 거리를 재는 데만 쓰고 저장하지 않아요. 제주 밖이면 쓰지 않아요.';
  static const String locationDenied = '위치 사용을 허용하지 않았어요. 설정에서 허용하거나 가려는 곳 이름을 말해 주세요.';
  static const String locationFailed = '위치를 확인하지 못했어요. 잠시 뒤 다시 눌러 주세요.';
  static const String locationUnsupported = '이 기기는 위치 확인을 지원하지 않아요.';
  static const String distanceNote = '거리는 직선 거리예요.';
  static const String note = '추천은 카카오맵에서 모은 가게 549곳 안에서만 해요. 가격 · 영업시간은 바뀔 수 있으니 가기 전에 카카오맵에서 확인하세요.';
  // 로그인 · 무료 3번 · 본인 키 (AI 요금과 마구잡이 호출을 막으려고)
  static const String loginTitle = '로그인하면 챗봇을 쓸 수 있어요';
  static const String loginBody = '처음 3번은 무료예요. 그 뒤에는 본인 Gemini API 키를 넣으면 계속 쓸 수 있어요.';
  static const String signIn = '구글로 로그인';
  static const String signOut = '로그아웃';
  static const String loginOpenFailed = '로그인 창을 열지 못했어요. 폰에 크롬 같은 브라우저가 있는지 확인하고 다시 눌러 주세요.';
  static const String loginChecking = '로그인을 확인하는 중이에요...';
  static const String loginDisabled = '로그인 설정이 없어 챗봇을 쓸 수 없어요.';
  static const String loginServerError = '서버가 로그인을 확인하지 못했어요. 서버가 켜져 있는지 확인하고 다시 로그인해 주세요.';
  static const String keyButton = '내 API 키';
  static const String keyTitle = '내 Gemini API 키';
  static const String keyBody = '무료 3번을 다 쓴 뒤에는 본인 키로 물어요. 키는 이 기기에만 저장하고, 서버는 답을 받는 데만 쓰고 저장하지 않아요.';
  static const String keyGetLink = 'Google AI Studio 에서 키 만들기';
  static const String keyGetUrl = 'https://aistudio.google.com/apikey';
  static const String keyPlaceholder = 'AIza 로 시작하는 키';
  static const String keySave = '저장';
  static const String keyRemove = '지우기';
  static const String keySaved = '저장된 키';
  static const String keyInvalid = '키 모양이 아니에요. 다시 확인해 주세요.';
  static const String keyShared = '로그아웃하면 이 기기의 키도 함께 지워져요.';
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

/// 개인정보 동의 화면 · 문서 링크의 문구 (문서 본문은 legal.dart). 웹 brand.ts 의 CONSENT_TEXT 와 같습니다.
class ConsentText {
  static const String policyLink = '개인정보 처리방침';
  static const String consentLink = '수집·이용 동의서';
  static const String title = '개인정보 동의가 필요해요';
  static const String body = '챗봇을 쓰려면 아래 내용을 읽고 동의해 주세요. 동의하지 않아도 가게 둘러보기는 그대로 쓸 수 있어요.';
  static const String requiredTag = '필수';
  static const String optionalTag = '선택';
  static const String readMore = '전문 보기';
  static const String agree = '동의하고 시작하기';
  static const String agreeing = '저장하는 중...';
  static const String decline = '동의하지 않고 둘러보기';
  static const String declined = '동의하지 않으면 챗봇을 쓸 수 없어요. 가게 둘러보기는 그대로 쓸 수 있어요.';
  static const String needRequired = '필수 항목에 모두 체크해야 동의할 수 있어요.';
  static const String checking = '동의 상태를 확인하는 중이에요...';
  static const String checkFailed = '동의 상태를 불러오지 못했어요';
  static const String retry = '다시 시도';
  static const String saveFailed = '동의를 저장하지 못했어요';
  static const String backHome = '가게 둘러보기로 가기';
  static String docVersion(String version) => '문서 버전 $version';
  // 동의 전에는 입력칸 대신 이 안내를 보여 줍니다
  static const String composerNeedConsent = '위 내용에 동의하면 챗봇을 쓸 수 있어요.';
}

/// 계정 삭제 문구 (웹 brand.ts 의 DELETE_TEXT 와 같음)
class DeleteText {
  static const String button = '계정 삭제';
  static const String title = '계정을 삭제할까요?';
  static const String body =
      '이메일, 챗봇 사용 기록, 동의 기록이 모두 지워지고 되돌릴 수 없어요. 이 기기에 저장한 내 Gemini 키도 함께 지워요. 가게 둘러보기는 로그인 없이 계속 쓸 수 있어요.';
  static const String confirm = '삭제하기';
  static const String deleting = '지우는 중...';
  static const String cancel = '취소';
  static const String failed = '삭제 실패';
}
