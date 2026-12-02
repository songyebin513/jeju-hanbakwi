import 'package:flutter/material.dart';

/// 디자인 토큰(docs/design.md). 웹의 globals.css 와 같은 값을 씁니다. 이 한 곳에서만 정의합니다.
/// 레트로 잡지 느낌: 크림색 종이 + 토마토 빨강 + 짙은 와인빛 검정 + 풀빛 초록 스티커.
class AppColors {
  static const primary = Color(0xFFC22921); // 토마토 빨강: 주요 버튼, 선택된 칩, 머리 판
  static const primaryDark = Color(0xFF9C1F18); // 버튼 눌림
  static const secondary = Color(0xFF3F6B3A); // 풀빛 초록: 링크
  static const ink = Color(0xFF23000B); // 본문 글자 (와인빛 검정)
  static const muted = Color(0xFF6B5A4E); // 보조 글자 (따뜻한 회갈색)
  static const line = Color(0xFFE6DCB0); // 테두리 (진한 크림)
  static const sand = Color(0xFFFFFDDE); // 페이지 바탕 (크림색 종이)
  static const surface = Color(0xFFFFFFF3); // 카드 바탕 (밝은 크림)
  static const tile = Color(0xFFF5EFC6); // 옅은 크림 판

  // 스티커: 사진·제목 위에 비스듬히 붙이는 풀빛 이름표
  static const sticker = Color(0xFFA9BF5C);
  static const stickerInk = Color(0xFF1D2A0A);

  // 분위기 색: 판(바탕)과 그 위 글자·아이콘 색을 한 쌍으로 둡니다.
  static const moodSea = Color(0xFFD3E4DC);
  static const moodSeaInk = Color(0xFF0F4C5C);
  static const moodTangerine = Color(0xFFF8D2B6);
  static const moodTangerineInk = Color(0xFF8A2E12);
  static const moodStone = Color(0xFFE5DED0);
  static const moodStoneInk = Color(0xFF3A2E2A);
  static const moodForest = Color(0xFFD9E4B8);
  static const moodForestInk = Color(0xFF2F4A1E);
  static const moodCanola = Color(0xFFF6E89C);
  static const moodCanolaInk = Color(0xFF5A4500);
}

/// 잡지처럼 각진 판. 버튼·칩만 알약 모양으로 둡니다.
class AppRadius {
  static const double card = 6;
  static const double hero = 8; // 큰 머리 판 · 시트처럼 넓은 판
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
      backgroundColor: AppColors.ink, // 웹의 잡지 머리띠처럼 짙은 와인빛 띠
      foregroundColor: AppColors.sand,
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
      shape: StadiumBorder(side: BorderSide(color: AppColors.line)),
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.ink,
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
