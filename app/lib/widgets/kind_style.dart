import 'package:flutter/material.dart';

import '../theme.dart';

/// 판(바탕) 색과 그 위 글자·아이콘 색 한 쌍. 값은 theme.dart 의 분위기 색만 빌려 씁니다(새 색을 만들지 않음).
typedef PanelColors = ({Color panel, Color ink});

const _sea = (panel: AppColors.moodSea, ink: AppColors.moodSeaInk);
const _tangerine = (panel: AppColors.moodTangerine, ink: AppColors.moodTangerineInk);
const _stone = (panel: AppColors.moodStone, ink: AppColors.moodStoneInk);
const _forest = (panel: AppColors.moodForest, ink: AppColors.moodForestInk);
const _canola = (panel: AppColors.moodCanola, ink: AppColors.moodCanolaInk);

/// 분위기 → 색. 모르는 분위기가 와도 화면이 죽지 않게 현무암 색을 씁니다. (웹의 shopStyle.ts)
PanelColors moodColors(String mood) => switch (mood) {
  '바다' => _sea,
  '귤빛' => _tangerine,
  '오름' => _forest,
  '유채' => _canola,
  _ => _stone,
};

/// 종류 → 아이콘
IconData categoryIcon(String category) => switch (category) {
  '전체' => Icons.grid_view_rounded,
  '소품샵' => Icons.shopping_bag_outlined,
  '기념품샵' => Icons.card_giftcard,
  '공방' => Icons.palette_outlined,
  '책방·문구' => Icons.menu_book_outlined,
  '전시' => Icons.filter_frames_outlined,
  _ => Icons.storefront_outlined,
};

/// 실제 가게 카드의 사진 자리에 넣는 "종류별 그림 판". (웹의 placeStyle.ts)
/// 카카오맵 사진은 올린 사람에게 저작권이 있어 가져오지 않고, 종류마다 다른 색 판 + 아이콘 + 영문 낱말로 구별합니다.
({Color panel, Color ink, String word}) placeKindStyle(String category) {
  final (colors, word) = switch (category) {
    '기념품샵' => (_canola, 'souvenirs'),
    '공방' => (_forest, 'handmade'),
    '전시' => (_sea, 'gallery'),
    _ => (_tangerine, 'small things'), // 소품샵, 그리고 모르는 종류
  };
  return (panel: colors.panel, ink: colors.ink, word: word);
}
