import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../brand.dart';
import '../models/place.dart';
import '../open_link.dart';
import '../places.dart';
import '../theme.dart';
import 'kind_style.dart';
import 'nearby_places.dart';
import 'place_art.dart';
import 'photo_view.dart';

/// 실제 가게 카드를 누르면 아래에서 올라오는 시트. (웹의 PlaceSheet)
/// [머리 판: 종류 그림 · 종류 · 업종 · 이름 · 주소] → [공개 사진] → 들어서면 이런 느낌 → 이런 걸 팔아요(가격)
/// → 머무는 시간 · 알고 가면 좋아요 → 요약 안내와 출처 → 카카오맵에서 보기 → 이 근처 다른 가게
/// 실제 가게라 웹 자료를 요약한 것임을 항상 밝히고, 모은 날짜와 출처 링크를 함께 보여 줍니다.
/// [api] 는 "이 근처 다른 가게"를 받아 오는 데 씁니다.
Future<void> showPlaceSheet(BuildContext context, Place place, ApiClient api) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    constraints: const BoxConstraints(maxWidth: 560),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.hero)),
    ),
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.4,
      maxChildSize: 1,
      builder: (context, scroll) => PlaceSheetBody(place: place, api: api, scroll: scroll),
    ),
  );
}

/// 시트 내용. "이 근처 다른 가게"를 누르면 시트를 닫지 않고 그 가게로 바꾼 뒤 맨 위로 올립니다.
class PlaceSheetBody extends StatefulWidget {
  const PlaceSheetBody({super.key, required this.place, required this.api, this.scroll});
  final Place place;
  final ApiClient api;
  final ScrollController? scroll;

  @override
  State<PlaceSheetBody> createState() => _PlaceSheetBodyState();
}

class _PlaceSheetBodyState extends State<PlaceSheetBody> {
  late Place place = widget.place;

  void _open(Place next) {
    setState(() => place = next);
    final scroll = widget.scroll;
    if (scroll != null && scroll.hasClients) scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final style = placeKindStyle(place.category);
    final details = place.details;
    final photo = place.photo;

    return ListView(
      controller: widget.scroll,
      padding: EdgeInsets.zero,
      children: [
        // 머리: 종류 색 판(가장자리는 크림빛으로 번짐) 위에 종류별 젤리 그림 · 종류와 업종 · 이름 · 주소 (웹 PlaceSheet 와 같은 배치)
        // 빈 색 판만 있으면 허전해서, 작은 아이콘 대신 그림을 가운데 크게 둡니다.
        Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              radius: 1.1,
              colors: [
                style.panel,
                Color.lerp(style.panel, AppColors.surface, 0.6)!,
              ],
            ),
          ),
          padding: const EdgeInsets.fromLTRB(24, 20, 12, 24),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(child: PlaceArt(category: place.category)),
                    const SizedBox(height: 8),
                    Text(
                      place.kakaoCategory.isEmpty
                          ? place.category
                          : '${place.category} · ${place.kakaoCategory}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: style.ink,
                      ),
                    ),
                    Text(
                      place.name,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.place_outlined,
                            size: 14,
                            color: AppColors.ink.withValues(alpha: 0.7),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            shortAddress(place.address),
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.ink.withValues(alpha: 0.7),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Positioned(
                top: 0,
                right: 0,
                child: IconButton(
                  tooltip: PlaceText.close,
                  onPressed: () => Navigator.of(context).pop(),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.surface.withValues(alpha: 0.7),
                  ),
                  icon: const Icon(Icons.close, color: AppColors.ink),
                ),
              ),
            ],
          ),
        ),

        if (photo != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: AspectRatio(
                    aspectRatio: 4 / 3,
                    child: NetworkPhoto(
                      photo: photo,
                      fallback: Container(color: AppColors.tile),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                // 라이선스가 요구하는 표시: 찍은 사람 · 라이선스 · 원본 링크
                PhotoCredit(
                  photo: photo,
                  label: PlaceText.photoCredit,
                  sourceLabel: PlaceText.photoSource,
                  fontSize: 12,
                ),
              ],
            ),
          ),

        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (details != null)
                ..._details(context, details, style)
              else
                _box(
                  Text(
                    PlaceText.noDetails,
                    style: const TextStyle(fontSize: 14, height: 1.6),
                  ),
                ),
              if (place.kakaoUrl.isNotEmpty) ...[
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () => openLink(context, place.kakaoUrl),
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: const Text(PlaceText.openMap),
                ),
              ],
              const SizedBox(height: 24),
              // 가게가 바뀌면 key 가 바뀌어 근처 목록을 새로 받습니다
              NearbyPlaces(key: ValueKey(place.id), place: place, api: widget.api, onOpen: _open),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _details(
    BuildContext context,
    PlaceDetails d,
    ({Color panel, Color ink, String word}) style,
  ) {
    return [
      _heading(PlaceText.detailsAtmosphere),
      if (d.oneLiner.isNotEmpty)
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: style.panel,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              d.oneLiner,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: style.ink,
              ),
            ),
          ),
        ),
      if (d.atmosphere.isNotEmpty)
        Text(d.atmosphere, style: const TextStyle(fontSize: 15, height: 1.7)),

      if (d.items.isNotEmpty) ...[
        const SizedBox(height: 24),
        _heading(PlaceText.detailsItems),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              for (var i = 0; i < d.items.length; i++)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    border: i == 0
                        ? null
                        : const Border(top: BorderSide(color: AppColors.line)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          d.items[i].name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      // 가격에는 출처 · 시점이 붙어 길 수 있어 오른쪽 칸에서 줄바꿈합니다
                      if (d.items[i].price.isNotEmpty) ...[
                        const SizedBox(width: 12),
                        Flexible(
                          child: Text(
                            d.items[i].price,
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],

      if (d.stay.isNotEmpty) ...[
        const SizedBox(height: 16),
        _labeled(Icons.schedule, PlaceText.detailsStay, d.stay, bold: true),
      ],
      if (d.tip.isNotEmpty) ...[
        const SizedBox(height: 12),
        _labeled(Icons.lightbulb_outline, PlaceText.detailsTip, d.tip),
      ],
      if (d.note.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text(
          '※ ${d.note}',
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.primary,
            height: 1.5,
          ),
        ),
      ],

      // 요약이라는 것 · 모은 날 · 출처: 실제 가게 정보를 오해하지 않게 항상 보여 줍니다
      const SizedBox(height: 24),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.moodCanola,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              PlaceText.detailsSummaryNote(koreanDate(d.checkedAt)),
              style: const TextStyle(
                fontSize: 12,
                height: 1.5,
                color: AppColors.moodCanolaInk,
              ),
            ),
            const SizedBox(height: 8),
            for (final source in d.sources)
              Builder(
                builder: (context) => InkWell(
                  onTap: () => openLink(context, source.url),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      source.date.isEmpty
                          ? source.title
                          : '${source.title} (${source.date})',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.moodCanolaInk,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ];
  }

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.muted,
      ),
    ),
  );

  Widget _box(Widget child) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.sand,
      borderRadius: BorderRadius.circular(16),
    ),
    child: child,
  );

  Widget _labeled(
    IconData icon,
    String label,
    String text, {
    bool bold = false,
  }) => _box(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: AppColors.muted),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          text,
          style: TextStyle(
            fontSize: bold ? 15 : 14,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
            height: 1.5,
          ),
        ),
      ],
    ),
  );
}
