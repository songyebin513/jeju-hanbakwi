import 'package:flutter/material.dart';

/// 디자인 토큰(docs/design.md). 웹의 globals.css 와 같은 값을 씁니다. 이 한 곳에서만 정의합니다.
/// 맑은 귤 가게 느낌: 흰 바탕 + 선명한 파랑 + 오렌지 · 레몬 · 살구 · 하늘 판 + 짙은 남색 글자.
class AppColors {
  static const primary = Color(0xFF1D86CF); // 선명한 파랑: 큰 제목, 주요 버튼, 선택된 칩
  static const primaryDark = Color(0xFF156AA6); // 버튼 눌림 (짙은 파랑)
  static const secondary = Color(0xFF1D86CF); // 링크
  static const ink = Color(0xFF12324A); // 본문 글자 (짙은 남색)
  static const muted = Color(0xFF4F7390); // 보조 글자 (회청색)
  static const line = Color(0xFFD3E5F4); // 테두리 (옅은 하늘)
  static const sand = Color(0xFFFFFFFF); // 페이지 바탕 (흰색) · 파랑 위 글자
  static const surface = Color(0xFFF5F9FD); // 카드 바탕 (아주 옅은 하늘빛)
  static const tile = Color(0xFFE6F0FA); // 칩·메뉴 호버 판

  // 오렌지 한 방울: 고른 지역 등 작은 강조
  static const sticker = Color(0xFFF58220);
  static const stickerInk = Color(0xFF12324A);

  // 종류별 판 색: 판(바탕)과 그 위 글자·아이콘 색을 한 쌍으로 둡니다. (웹 목록 카드 vivid-* 와 같은 값)
  static const moodSea = Color(0xFFA8D2F2); // 하늘 (전시)
  static const moodSeaInk = Color(0xFF12324A);
  static const moodTangerine = Color(0xFFF79F46); // 오렌지 (소품샵)
  static const moodTangerineInk = Color(0xFF12324A);
  static const moodStone = Color(0xFFFDE7C8); // 연한 크림 오렌지
  static const moodStoneInk = Color(0xFF12324A);
  static const moodForest = Color(0xFFFCC994); // 살구 오렌지 (공방) · 지도 섬
  static const moodForestInk = Color(0xFF12324A);
  static const moodCanola = Color(0xFFF9E289); // 레몬 노랑 (기념품샵)
  static const moodCanolaInk = Color(0xFF12324A);

  // 가게 시트 그림의 비눗방울 파스텔 (웹 jelly-* 토큰과 같은 값)
  static const jellyPink = Color(0xFFF4A6CB);
  static const jellyLavender = Color(0xFFB9A4F2);
  static const jellyAqua = Color(0xFF86D4DD);
  static const jellyRose = Color(0xFFF2A0AD);
  static const jellyPeach = Color(0xFFF9C9A0);

  // 지도 귤 모양 방울 (웹 PlaceAreaMap 과 같은 값)
  static const citrus = Color(0xFFE0640A);
  static const citrusDark = Color(0xFFBF5206);
  static const leaf = Color(0xFF3F8F4A);
}

/// 잡지처럼 각진 판. 버튼·칩만 알약 모양으로 둡니다.
class AppRadius {
  static const double card = 0; // 웹과 같이 각진 카드
  static const double hero = 0; // 머리 그림 · 시트처럼 넓은 판
  static const double pill = 999;
}

/// 제목 옆 기울인 영문 장식 글씨. 추가 글꼴 없이 기기의 기본 세리프를 씁니다.
const TextStyle serifKicker = TextStyle(
  fontFamily: 'serif',
  fontFamilyFallback: ['Georgia', 'Times New Roman'],
  fontStyle: FontStyle.italic,
);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.primary, brightness: Brightness.light).copyWith(
    primary: AppColors.primary,
    onPrimary: AppColors.sand,
    secondary: AppColors.secondary,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    outline: AppColors.line,
  );
  const pill = StadiumBorder();
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.sand,
    // 글꼴은 앱에 함께 넣은 Pretendard 를 씁니다. (pubspec.yaml 의 fonts)
    fontFamily: 'Pretendard',
    // textTheme 은 따로 주지 않습니다. Typography.xxx 를 넣으면 Roboto 가 fontFamily 를 덮어써 한글 너비가 틀어집니다.
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.sand, // 웹 머리띠처럼 바탕과 같은 흰색 + 짙은 남색 글자
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColors.line),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        shape: const WidgetStatePropertyAll(pill),
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.pressed) ? AppColors.primaryDark : AppColors.primary,
        ),
        foregroundColor: const WidgetStatePropertyAll(AppColors.sand),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 20, vertical: 14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        shape: const WidgetStatePropertyAll(pill),
        side: const WidgetStatePropertyAll(BorderSide(color: AppColors.line)),
        foregroundColor: const WidgetStatePropertyAll(AppColors.ink),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 20, vertical: 14)),
      ),
    ),
    chipTheme: const ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero, side: BorderSide(color: AppColors.line)), // 웹 칩처럼 각지게
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.primary, // 웹처럼 고른 칩은 파랑
      // 칩 글자 스타일에는 글꼴과 크기를 꼭 함께 적습니다.
      // 색만 적으면 칩이 기본 글꼴로 너비를 재서, 웹 실행에서 한글이 잘려 보입니다.
      labelStyle: TextStyle(fontFamily: 'Pretendard', fontSize: 14, color: AppColors.ink),
      secondaryLabelStyle: TextStyle(fontFamily: 'Pretendard', fontSize: 14, color: AppColors.sand),
      showCheckmark: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.sand,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.pill), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        borderSide: const BorderSide(color: AppColors.secondary, width: 3),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.primary.withValues(alpha: 0.15),
    ),
  );
}
