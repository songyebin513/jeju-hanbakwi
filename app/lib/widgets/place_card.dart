import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../brand.dart';
import '../models/place.dart';

import '../places.dart';
import '../theme.dart';
import 'kind_style.dart';
import 'photo_view.dart';
import 'place_sheet.dart';

/// 실제 가게 한 곳: [사진 또는 종류별 그림 판] → 종류 · 지역 → 이름 → 카카오맵 업종 → 한 줄 소개 → 주소 → "카카오맵에서 보기". (웹의 PlaceCard)
/// 카드를 누르면 분위기 · 파는 것 · 가격 · 출처가 담긴 시트(place_sheet.dart)가 올라옵니다.
/// 사진은 자유 이용 라이선스를 확인한 공개 사진만 쓰고 출처를 바로 아래에 보여 줍니다.
/// 사진이 없으면 종류별 색 판 + 아이콘을 그립니다(카카오맵 사진은 저작권 때문에 가져오지 않음).
class PlaceCard extends StatelessWidget {
  const PlaceCard({super.key, required this.place, required this.api});
  final Place place;
  final ApiClient api; // 시트의 "이 근처 다른 가게"를 받아 오는 데 씁니다

  @override
  Widget build(BuildContext context) {
    final style = placeKindStyle(place.category);
    final icon = categoryIcon(place.category);
    final photo = place.photo;

    // 웹 카드처럼 테두리 상자 없이: [그림 판] → 종류 — 지역 → 이름 → 업종 → 한 줄 소개 → 주소 → 아래 가는 줄
    return InkWell(
      onTap: () => showPlaceSheet(context, place, api),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (photo != null) ...[
            AspectRatio(
              aspectRatio: 3 / 2,
              child: NetworkPhoto(
                photo: photo,
                fallback: Container(color: style.panel),
              ),
            ),
            // 라이선스가 요구하는 표시: 찍은 사람 · 라이선스 · 원본 링크
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: PhotoCredit(
                photo: photo,
                label: PlaceText.photoCredit,
                sourceLabel: PlaceText.photoSource,
              ),
            ),
          ] else
            // 장식용 그림 판: 화면 읽기 프로그램은 건너뜁니다 (종류는 아래 글자로 읽힘)
            ExcludeSemantics(
              child: AspectRatio(
                aspectRatio: 3 / 2,
                child: Container(
                  color: style.panel,
                  padding: const EdgeInsets.all(12),
                  child: Stack(
                    children: [
                      Align(
                        alignment: Alignment.topLeft,
                        child: Text(
                          style.word,
                          style: serifKicker.copyWith(
                            fontSize: 16,
                            color: style.ink.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                      Center(
                        child: Icon(
                          icon,
                          size: 44,
                          color: style.ink.withValues(alpha: 0.6),
                        ),
                      ),
                      Align(
                        alignment: Alignment.bottomLeft,
                        child: Text(
                          PlaceText.noPhoto,
                          style: TextStyle(
                            fontSize: 10,
                            color: style.ink.withValues(alpha: 0.75),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.only(top: 12, bottom: 20),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.line)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    children: [
                      Text(
                        place.category,
                        style: const TextStyle(
                          fontSize: 11,
                          letterSpacing: 0.6,
                          color: AppColors.primary,
                        ),
                      ),
                      const Text(
                        '—',
                        style: TextStyle(fontSize: 11, color: AppColors.muted),
                      ),
                      Text(
                        place.area,
                        style: const TextStyle(
                          fontSize: 11,
                          letterSpacing: 0.6,
                          color: AppColors.muted,
                        ),
                      ),
                      // 챗봇이 기준점(관광지 · 내 위치)에서 거리를 잰 경우에만
                      if (place.distanceKm != null)
                        Text(
                          formatDistance(place.distanceKm!),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    place.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                      letterSpacing: -0.3,
                    ),
                  ),
                  if (place.kakaoCategory.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      place.kakaoCategory,
                      style: const TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                  ],
                  if (place.details?.oneLiner.isNotEmpty ?? false) ...[
                    const SizedBox(height: 6),
                    Text(
                      place.details!.oneLiner,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(Icons.place_outlined, size: 13, color: AppColors.muted),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          shortAddress(place.address),
                          style: const TextStyle(fontSize: 12, color: AppColors.muted),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
