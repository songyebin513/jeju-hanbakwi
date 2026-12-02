// 서비스 이름과 문구를 한 곳에 모았습니다. 브랜드를 바꾸려면 여기만 고치세요.
export const BRAND = {
  name: "제주 한 바퀴",
  tagline: "제주 소품샵 · 기념품샵 · 공방 · 전시",
  description: "FIND JEJU, FIND YOUR VIBE — 카카오맵에서 모은 제주 소품샵 · 기념품샵 · 공방 · 전시 공간을 종류와 지역으로 골라 보고, 분위기와 파는 것을 미리 보세요.",
};

// 실제 가게 목록 화면(첫 화면)의 문구
export const PLACE_TEXT = {
  kicker: "real shops of Jeju",
  // 메인 카피: "제주를 찾고, 내 분위기를 찾자" (영문 그대로 크게 씁니다)
  title: "FIND JEJU, FIND YOUR VIBE",
  description: "카카오맵에서 모은 제주의 소품샵 · 기념품샵 · 공방 · 전시 공간에서 내 취향에 맞는 곳을 찾아보세요. 종류와 지역으로 골라 보고, 영업시간과 길 찾기는 카카오맵에서 확인하세요.",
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
  detailsAtmosphere: "들어서면 이런 느낌",
  detailsItems: "이런 걸 팔아요",
  detailsStay: "머무는 시간",
  detailsTip: "알고 가면 좋아요",
  detailsSummaryNote: (date: string) => `${date}에 웹 자료를 읽고 요약했어요. 가격·영업시간은 바뀔 수 있으니 가기 전에 확인하세요.`,
  // 요약 자료를 찾지 못한 가게의 시트
  noDetails: "아직 분위기 · 파는 것을 정리하지 못한 가게예요. 영업시간과 파는 물건은 카카오맵에서 확인해 주세요.",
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
