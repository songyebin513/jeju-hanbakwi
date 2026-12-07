// 서비스 이름과 문구를 한 곳에 모았습니다. 브랜드를 바꾸려면 여기만 고치세요.
export const BRAND = {
  name: "JEJU EDIT",
  tagline: "제주 소품샵 · 기념품샵 · 공방 · 전시",
  description: "FIND JEJU, FIND YOUR VIBE — 카카오맵에서 모은 제주 소품샵 · 기념품샵 · 공방 · 전시 공간을 종류와 지역으로 골라 보고, 분위기와 파는 것을 미리 보세요.",
};

// 실제 가게 목록 화면(첫 화면)의 문구
export const PLACE_TEXT = {
  // 메인 카피: "제주를 찾고, 내 분위기를 찾자" (영문 그대로 크게 씁니다. 마지막 단어만 기울인 세리프)
  title: "FIND YOUR JEJU, FIND YOUR VIBE",
  subtitle: "Discover your taste in Jeju.",
  description: "소품샵부터 기념품샵, 공방, 전시까지 제주의 다양한 공간을 한눈에",
  // 실제 가게라는 것과 정보가 바뀔 수 있다는 것을 항상 보여 줍니다
  sourceBadge: "카카오맵 · 2026년 12월 모음",
  sourceNote: "가게 이름 · 주소는 2026년 12월 1일 카카오맵 검색 결과예요. 문을 닫거나 옮긴 곳이 있을 수 있으니 가기 전에 카카오맵에서 확인하세요. 분류는 카카오맵 업종으로 나눠 조금 섞여 있을 수 있어요.",
  searchPlaceholder: "가게 이름 찾기 (예: 귤)",
  categoryLabel: "종류",
  areaLabel: "지역",
  count: (total: number) => `${total.toLocaleString("ko-KR")}곳`,
  shown: (shown: number, total: number) => `${total.toLocaleString("ko-KR")}곳 중 ${shown.toLocaleString("ko-KR")}곳을 보고 있어요`,
  openMap: "카카오맵에서 보기",
  // 그림 판 구석의 작은 스티커: 사진이 아니라 종류 그림이라는 표시 (사진은 카카오맵에서)
  noPhoto: "사진은 카카오맵에서",
  // 공개 사진 아래 출처 줄 ("사진: 찍은 사람 · 라이선스 · 원본")
  photoCredit: "사진",
  photoSource: "원본",
  // 카드를 누르면 열리는 시트의 제목들
  detailsAtmosphere: "어떤 곳?",
  detailsItems: "이런 걸 팔아요",
  detailsStay: "머무는 시간",
  detailsTip: "알고 가면 좋아요",
  detailsSummaryNote: (date: string) => `${date}에 웹 자료를 읽고 요약했어요. 가격·영업시간은 바뀔 수 있으니 가기 전에 확인하세요.`,
  // 요약 자료를 찾지 못한 가게의 시트
  noDetails: "아직 분위기 · 파는 것을 정리하지 못한 가게예요. 영업시간과 파는 물건은 카카오맵에서 확인해 주세요.",
  // 시트 아래 "이 근처 다른 가게" (가게 주소를 브이월드로 바꾼 좌표 사이의 직선 거리)
  nearbyTitle: "이 근처 다른 가게",
  nearbyLoading: "가까운 가게를 찾는 중이에요...",
  nearbyEmpty: "5km 안에 다른 가게가 없어요.",
  nearbyNoCoords: "이 가게는 위치 정보가 없어 근처 가게를 찾을 수 없어요.",
  nearbyError: "근처 가게를 불러오지 못했어요",
  nearbyNote: "거리는 직선 거리예요. 걷거나 차로 가는 길은 더 길 수 있어요.",
  coordsCredit: "위치: 브이월드(국토교통부) 주소 좌표",
  // 지역 칩 아래 "제주 지역 지도" (가게 주소를 좌표로 바꾸지 않은 개략도)
  areaMapTitle: "지역 지도",
  areaMapNote: "지역마다 가게 수를 보여 주는 개략도예요. 실제 경계 · 거리와 달라요. 지역을 누르면 그 지역 가게만 보여요.",
  areaMapLabel: (short: string, count: number, active: boolean) =>
    `${short} ${count.toLocaleString("ko-KR")}곳${active ? " (선택됨, 다시 누르면 전체 지역)" : ""}`,
  areaMapError: "지역별 가게 수를 불러오지 못했어요",
  loading: "가게를 불러오는 중이에요...",
  errorTitle: "가게를 불러오지 못했어요",
  retry: "다시 시도",
  emptyTitle: "조건에 맞는 가게가 없어요",
  emptyHint: "다른 지역이나 종류를 고르거나 검색어를 지워 보세요.",
  reset: "조건 모두 지우기",
  more: "더 보기",
  loadingMore: "더 불러오는 중...",
  moreError: "더 불러오지 못했어요",
};

// 머리띠 메뉴 · 첫 화면 섹션 제목 (영문 제목 + 한글 한 줄)
export const NAV_TEXT = {
  // type 값은 lib/places.ts 의 categoryFromParam 과 같아야 합니다
  menu: [
    { label: "SHOP", href: "/?type=shop#places" },
    { label: "CRAFT", href: "/?type=craft#places" },
    { label: "EXHIBITION", href: "/?type=exhibition#places" },
    { label: "EDITORIAL", href: "/#curated" },
  ],
  search: "검색",
  searchHref: "/#search",
  openMenu: "메뉴 열기",
  closeMenu: "메뉴 닫기",
};

export const HOME_TEXT = {
  heroScript: "Jeju",
  // 머리 사진 3장: 위키미디어 공용에서 라이선스를 확인한 사진 (docs/photo-credits.md). 바꾸지 않고 크기만 줄인 것
  heroPhotos: [
    {
      src: "/hero/seongsan-ilchulbong.jpg",
      alt: "하늘에서 본 성산일출봉과 바다",
      credit: "Korea.net / Korean Culture and Information Service",
      license: "CC BY-SA 2.0",
      source_url: "https://commons.wikimedia.org/wiki/File:Seongsan_Ilchulbong_from_the_air.jpg",
    },
    {
      src: "/hero/hamdeok-beach.jpg",
      alt: "함덕해수욕장의 에메랄드빛 바다와 야자수",
      credit: "Hong Da Hyeon",
      license: "CC0",
      source_url: "https://commons.wikimedia.org/wiki/File:Hamdeok_Beach.jpg",
    },
    {
      src: "/hero/saebyeol-oreum.jpg",
      alt: "흐린 날 풀밭 너머로 보이는 새별오름",
      credit: "Grapesurgeon",
      license: "CC BY-SA 4.0",
      source_url: "https://commons.wikimedia.org/wiki/File:Saebyeol_Oreum_03.jpg",
    },
  ],
  heroIndex: ["01", "02", "03"],
  heroSlide: (n: number) => `${n}번째 사진 보기`,
  exploreTitle: "EXPLORE JEJU",
  exploreLead: "제주에서 만날 수 있는 공간",
  exploreMore: "VIEW ALL",
  // EXPLORE 판(네 종류 모두): 영문 이름 → 실제 종류(서버 category 값). 개수는 서버 GET /places 의 total
  explore: [
    { label: "SHOP", category: "소품샵", note: "작은 물건이 모인 가게" },
    { label: "SOUVENIR", category: "기념품샵", note: "제주 기념품을 파는 곳" },
    { label: "STUDIO", category: "공방", note: "직접 만들어 보는 곳" },
    { label: "EXHIBITION", category: "전시", note: "보고 머무는 공간" },
  ],
  exploreCount: (n: number) => `${n.toLocaleString("ko-KR")} PLACES`,
  exploreGo: (label: string) => `${label} 가게만 보기`,
  searchTitle: "SEARCH & FILTER",
  searchLead: "이름 · 종류 · 지역으로 골라 보기",
  mapTitle: "JEJU MAP",
  mapLead: "Find the places that match your taste.",
  curatedTitle: "CURATED PICKS",
  curatedLead: "종류마다 분위기 · 파는 것을 정리해 둔 곳부터 골랐어요",
  curatedNote: "고른 기준: 종류마다 분위기 요약이 있는 가게 중 사진이 있는 곳을 먼저, 그다음 이름 순. 광고나 제휴가 아니에요.",
  curatedError: "추천 공간을 불러오지 못했어요",
  listTitle: "ALL PLACES",
};

// 머리띠의 구글 로그인 문구
export const AUTH_TEXT = {
  signIn: "구글로 로그인",
  signOut: "로그아웃",
  checking: "로그인 확인 중",
  // 공개 키가 없으면 버튼 대신 이 문구를 작게 보여 줍니다 (화면이 죽지 않게)
  notConfigured: "로그인 준비 중",
  notConfiguredHint: "web/.env.local 에 NEXT_PUBLIC_SUPABASE_URL 과 NEXT_PUBLIC_SUPABASE_ANON_KEY 를 넣으면 로그인할 수 있어요.",
  // 구글 로그인은 됐는데 우리 서버가 토큰을 확인하지 못했을 때
  serverCheckFailed: "서버 확인 실패",
};

// 가게 추천 챗봇 화면(/chat)의 문구
export const CHAT_TEXT = {
  navLink: "챗봇에게 묻기",
  title: "어디 갈지 물어보세요",
  description: "원하는 분위기, 사고 싶은 것, 만들어 보고 싶은 것, 보고 싶은 것, 가려는 곳을 말하면 그 근처의 추천지를 알려 드려요.",
  greeting: "안녕하세요! 제주 소품샵 · 기념품샵 · 공방 · 전시를 골라 드리는 챗봇이에요. 어떤 하루를 보내고 싶으세요?",
  // 처음 화면에서 눌러 바로 보낼 수 있는 예시 질문 (분위기 · 사기 · 만들기 · 보기 · 근처)
  examples: [
    "바다 느낌 나는 조용한 소품샵 추천해 주세요",
    "부모님 선물로 살 제주 기념품 어디가 좋아요?",
    "애월에서 향수나 도자기 만들기 체험하고 싶어요",
    "비 오는 날 볼 만한 전시 알려 주세요",
    "성산일출봉 가는데 근처에 들를 만한 곳 있어요?",
  ],
  placeholder: "예: 협재해수욕장 근처에서 귤 소품 사고 싶어요",
  send: "보내기",
  sending: "가게를 고르는 중이에요...",
  ruleBadge: "간단 추천",
  ruleHint: "AI 를 쓸 수 없어 낱말로만 고른 추천이에요.",
  errorTitle: "답을 받지 못했어요",
  resend: "다시 보내기",
  reset: "처음부터",
  // "내 위치 쓰기": 켜면 관광지 이름 없이 "근처"라고만 해도 지금 있는 곳 기준으로 골라요
  locationOff: "내 위치 쓰기",
  locationAsking: "위치를 확인하는 중...",
  locationOn: "내 위치 기준 켜짐",
  locationTurnOff: "내 위치 끄기",
  locationHint: "위치는 거리를 재는 데만 쓰고 저장하지 않아요. 제주 밖이면 쓰지 않아요.",
  locationDenied: "위치 사용을 허용하지 않았어요. 브라우저 설정에서 허용하거나 가려는 곳 이름을 말해 주세요.",
  locationFailed: "위치를 확인하지 못했어요. 잠시 뒤 다시 눌러 주세요.",
  locationUnsupported: "이 브라우저는 위치 확인을 지원하지 않아요.",
  distanceNote: "거리는 직선 거리예요.",
  note: "추천은 카카오맵에서 모은 가게 549곳 안에서만 해요. 가격 · 영업시간은 바뀔 수 있으니 가기 전에 카카오맵에서 확인하세요.",
  // 로그인 · 무료 3번 · 본인 키 (AI 요금과 마구잡이 호출을 막으려고)
  loginTitle: "로그인하면 챗봇을 쓸 수 있어요",
  loginBody: "처음 3번은 무료예요. 그 뒤에는 본인 Gemini API 키를 넣으면 계속 쓸 수 있어요.",
  loginChecking: "로그인을 확인하는 중이에요...",
  loginDisabled: "로그인 설정이 없어 챗봇을 쓸 수 없어요.",
  loginServerError: "서버가 로그인을 확인하지 못했어요. 서버가 켜져 있는지 확인하고 다시 로그인해 주세요.",
  keyButton: "내 API 키",
  keyTitle: "내 Gemini API 키",
  keyBody: "무료 3번을 다 쓴 뒤에는 본인 키로 물어요. 키는 이 브라우저에만 저장하고, 서버는 답을 받는 데만 쓰고 저장하지 않아요.",
  keyGetLink: "Google AI Studio 에서 키 만들기",
  keyGetUrl: "https://aistudio.google.com/apikey",
  keyPlaceholder: "AIza 로 시작하는 키",
  keySave: "저장",
  keyRemove: "지우기",
  keySaved: "저장된 키",
  keyInvalid: "키 모양이 아니에요. 다시 확인해 주세요.",
  keyShared: "공용 PC 에서는 다 쓴 뒤 지워 주세요.",
};

// 개인정보 동의 화면 · 문서 링크의 문구 (문서 본문은 legal.ts)
export const CONSENT_TEXT = {
  policyLink: "개인정보 처리방침",
  consentLink: "수집·이용 동의서",
  footerNote: "법률 검토 전 초안",
  title: "개인정보 동의가 필요해요",
  body: "챗봇을 쓰려면 아래 내용을 읽고 동의해 주세요. 동의하지 않아도 가게 둘러보기는 그대로 쓸 수 있어요.",
  requiredTag: "필수",
  optionalTag: "선택",
  readMore: "전문 보기",
  agree: "동의하고 시작하기",
  agreeing: "저장하는 중...",
  decline: "동의하지 않고 둘러보기",
  declined: "동의하지 않으면 챗봇을 쓸 수 없어요. 가게 둘러보기는 그대로 쓸 수 있어요.",
  needRequired: "필수 항목에 모두 체크해야 동의할 수 있어요.",
  checking: "동의 상태를 확인하는 중이에요...",
  checkFailed: "동의 상태를 불러오지 못했어요",
  retry: "다시 시도",
  saveFailed: "동의를 저장하지 못했어요",
  backHome: "가게 둘러보기로 가기",
  docVersion: (version: string) => `문서 버전 ${version}`,
};

// 관리자 화면(/admin) 문구
export const ADMIN_TEXT = {
  navLink: "관리자", // 머리띠 오른쪽 위 버튼
  title: "가게 관리",
  description: "가게를 찾고, 새로 넣고, 고치고, 숨길 수 있어요. 숨긴 가게는 지워지지 않고 언제든 다시 보이게 할 수 있어요. 저장하면 바로 첫 화면에 반영돼요.",
  login: "관리자 계정으로 로그인해 주세요.",
  forbidden: "관리자만 쓸 수 있는 화면이에요.",
  searchPlaceholder: "가게 이름 찾기",
  add: "가게 추가",
  edit: "고치기",
  hide: "숨기기",
  unhide: "보이기",
  hiddenBadge: "숨김",
  hiding: "처리 중...",
  hideFailed: "숨김 처리 실패",
  count: (total: number) => `${total.toLocaleString("ko-KR")}곳`,
  empty: "조건에 맞는 가게가 없어요.",
  loading: "불러오는 중이에요...",
  errorTitle: "가게를 불러오지 못했어요",
  retry: "다시 시도",
  prev: "이전",
  next: "다음",
  pageOf: (page: number, pages: number) => `${page} / ${pages}쪽`,
  formAdd: "새 가게 추가",
  formEdit: "가게 고치기",
  save: "저장",
  saving: "저장하는 중...",
  cancel: "취소",
  saveFailed: "저장 실패",
  fields: {
    name: "가게 이름",
    category: "종류",
    area: "지역",
    address: "주소",
    kakao_url: "카카오맵 주소",
    lat: "위도",
    lng: "경도",
    one_liner: "한 줄 소개",
    atmosphere: "어떤 곳?",
    stay: "머무는 시간",
    tip: "알고 가면 좋아요",
    note: "확인하지 못한 점",
  },
};

// 관리자 AI 도우미(/admin 의 "AI 에게 시키기") 문구 — AI 는 제안만 하고, 관리자가 "적용"을 눌러야 바뀝니다
export const ADMIN_AI_TEXT = {
  title: "AI 에게 시키기",
  description: "말로 시키면 AI 가 가게(와 파는 물품)를 추가 · 고치기 · 숨기는 안을 만들어요. '중복 가게 정리해줘'처럼 한꺼번에 점검도 시킬 수 있어요(안은 10개씩). 바로 바뀌지 않고, 아래 안을 확인한 뒤 '적용'을 눌러야 반영돼요.",
  placeholder: "예) 공방 '바람공방' 애월읍 애월로 1 추가해줘 / 귤빛소품 한 줄 소개를 '귤 향 가득한 소품샵'으로 고쳐줘 / 귤빛소품에 귤 컵 1만 원 물품 추가해줘 / 중복 가게 찾아서 정리해줘 / 문 닫은 바다상점 숨겨줘",
  ask: "안 만들기",
  asking: "AI 가 생각하는 중...",
  failedTitle: "AI 안을 받지 못했어요",
  retry: "다시 시도",
  noActions: "만들어진 안이 없어요. 무엇을 할지 조금 더 알려 주세요.",
  proposalTitle: "AI 가 만든 안",
  problemLabel: "적용할 수 없어요",
  warningLabel: "확인해 주세요",
  apply: (n: number) => `선택한 ${n}개 적용`,
  applying: "적용하는 중...",
  nothingSelected: "적용할 안을 골라 주세요.",
  newAsk: "새로 시키기",
  resultTitle: "적용 결과",
  okLabel: "적용됨",
  failLabel: "실패",
  noCoords: "※ 좌표는 AI 가 만들지 않아요. 새 가게의 위치가 필요하면 '고치기'에서 넣어 주세요.",
};

// 관리자 사용자 관리(/admin/users) 문구 — 사용자는 지우지 않고 이용 정지 · 해제만 합니다
export const ADMIN_USER_TEXT = {
  navPlaces: "가게",
  navUsers: "사용자",
  title: "사용자 관리",
  description: "사용자를 지우지 않고 이용을 정지하거나 풀 수 있어요. 정지된 사용자는 로그인은 되지만 챗봇 등을 쓸 수 없어요.",
  searchPlaceholder: "이메일 찾기",
  suspendedOnly: "정지된 사용자만",
  count: (total: number) => `${total.toLocaleString("ko-KR")}명`,
  empty: "조건에 맞는 사용자가 없어요.",
  joined: "가입",
  lastSignIn: "마지막 로그인",
  suspend: "이용 정지",
  unsuspend: "정지 해제",
  suspendedBadge: "정지됨",
  working: "처리 중...",
  failed: "처리 실패",
  dialogTitle: (email: string) => `${email} 의 이용을 정지할까요?`,
  dialogBody: "정지해도 계정과 기록은 그대로 남고, 언제든 해제할 수 있어요.",
  reasonLabel: "사유 (선택, 200자까지)",
  confirm: "정지하기",
  cancel: "취소",
  reasonShown: (reason: string) => `사유: ${reason}`,
};

// 계정 삭제 문구
export const DELETE_TEXT = {
  button: "계정 삭제",
  title: "계정을 삭제할까요?",
  body: "이메일, 챗봇 사용 기록, 동의 기록이 모두 지워지고 되돌릴 수 없어요. 이 기기에 저장한 내 Gemini 키도 함께 지워요. 가게 둘러보기는 로그인 없이 계속 쓸 수 있어요.",
  confirm: "삭제하기",
  deleting: "지우는 중...",
  cancel: "취소",
  failed: "삭제 실패",
};