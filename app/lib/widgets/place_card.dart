import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../brand.dart';
import '../models/place.dart';
import '../open_link.dart';
import '../places.dart';
import '../theme.dart';
import 'hero_panel.dart';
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

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showPlaceSheet(context, place, api),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (photo != null) ...[
              SizedBox(
                height: 160,
                child: NetworkPhoto(
                  photo: photo,
                  fallback: Container(color: style.panel),
                ),
              ),
              // 라이선스가 요구하는 표시: 찍은 사람 · 라이선스 · 원본 링크
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: AppColors.line)),
                ),
                child: PhotoCredit(
                  photo: photo,
                  label: PlaceText.photoCredit,
                  sourceLabel: PlaceText.photoSource,
                ),
              ),
            ] else
              // 장식용 그림 판: 화면 읽기 프로그램은 건너뜁니다 (종류는 아래 글자로 읽힘)
              ExcludeSemantics(
                child: Container(
                  height: 96,
                  color: style.panel,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Stack(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            style.word,
                            style: serifKicker.copyWith(
                              fontSize: 18,
                              color: style.ink.withValues(alpha: 0.8),
                            ),
                          ),
                          Transform.rotate(
                            angle: -0.1,
                            child: Icon(icon, size: 44, color: style.ink),
                          ),
                        ],
                      ),
                      // 웹 카드처럼 크림 바탕 이름표: 노란 기념품샵 판에서도 보이게
                      const Positioned(
                        left: 0,
                        bottom: 8,
                        child: Sticker(
                          text: PlaceText.noPhoto,
                          fontSize: 10,
                          color: AppColors.sand,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(icon, size: 13, color: AppColors.sand),
                              const SizedBox(width: 4),
                              Text(
                                place.category,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.sand,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          place.area,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                        // 챗봇이 기준점(관광지 · 내 위치)에서 거리를 잰 경우에만
                        if (place.distanceKm != null)
                          Text(
                            formatDistance(place.distanceKm!),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      place.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    if (place.kakaoCategory.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        place.kakaoCategory,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                    if (place.details?.oneLiner.isNotEmpty ?? false) ...[
                      const SizedBox(height: 6),
                      Text(
                        place.details!.oneLiner,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.place_outlined,
                            size: 15,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            shortAddress(place.address),
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                    if (place.kakaoUrl.isNotEmpty) ...[
                      const Spacer(),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.secondary,
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 36),
                          textStyle: const TextStyle(
                            fontFamily: 'Pretendard',
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: () => openLink(context, place.kakaoUrl),
                        iconAlignment: IconAlignment.end,
                        icon: const Icon(Icons.open_in_new, size: 14),
                        label: const Text(PlaceText.openMap),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
