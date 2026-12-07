import 'package:flutter/material.dart';

import '../brand.dart';
import '../controllers/load_status.dart';
import '../models/place.dart';
import '../theme.dart';
import 'kind_style.dart';
import 'photo_view.dart';

/// CURATED PICKS: 종류마다 분위기 요약이 있는 실제 가게를 편집숍 룩북처럼 보여 줍니다. (웹의 CuratedPicks.tsx)
/// 고르는 규칙은 places.dart 의 pickCurated. 두 칸(넓은 화면은 세 칸)을 엇갈려 놓고, 누르면 가게 시트가 열립니다.
/// 사진이 없으면 한 줄 소개를 잡지 표지처럼 크게 보여 줍니다.
class CuratedPicks extends StatelessWidget {
  const CuratedPicks({
    super.key,
    required this.status,
    required this.picks,
    required this.onOpen,
    required this.onRetry,
  });
  final LoadStatus status;
  final List<Place> picks;
  final ValueChanged<Place> onOpen;
  final VoidCallback onRetry;

  // 넓은 화면은 칸마다 다른 비율 (너비 / 높이)
  static const _ratios = [5 / 4, 4 / 5, 3 / 4, 3 / 4, 3 / 2, 1.0];

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 768;
    final words = HomeText.curatedTitle.split(' ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 1, thickness: 1, color: AppColors.ink),
        const SizedBox(height: 20),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: '${words[0]} '),
              TextSpan(
                text: words[1].toLowerCase(),
                style: serifKicker.copyWith(color: AppColors.primary, fontWeight: FontWeight.w400),
              ),
            ],
          ),
          style: const TextStyle(
            fontSize: 44,
            height: 0.98,
            fontWeight: FontWeight.w500,
            letterSpacing: -1,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 12),
        const Text(HomeText.curatedLead, style: TextStyle(fontSize: 14, color: AppColors.ink)),
        const SizedBox(height: 4),
        const Text(HomeText.curatedNote, style: TextStyle(fontSize: 12, color: AppColors.muted, height: 1.5)),
        const SizedBox(height: 28),
        if (status == LoadStatus.loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5))),
          )
        else if (status == LoadStatus.error)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: const BoxDecoration(
              border: Border.symmetric(horizontal: BorderSide(color: AppColors.line)),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline, size: 16, color: AppColors.primary),
                const SizedBox(width: 8),
                const Expanded(child: Text(HomeText.curatedError, style: TextStyle(fontSize: 14))),
                OutlinedButton(
                  onPressed: onRetry,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.ink,
                    side: const BorderSide(color: AppColors.ink),
                    shape: const RoundedRectangleBorder(),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                  child: const Text(PlaceText.retry, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          )
        else if (picks.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: const BoxDecoration(
              border: Border.symmetric(horizontal: BorderSide(color: AppColors.line)),
            ),
            child: const Text(PlaceText.emptyTitle, style: TextStyle(fontSize: 14, color: AppColors.muted)),
          )
        else
          _grid(wide ? 3 : 2, wide),
      ],
    );
  }

  // 열 수만큼 세로 줄로 나누어(번갈아 담기) 줄마다 내려 놓는 높이를 달리합니다: 엇갈린 룩북 배치
  Widget _grid(int columns, bool wide) {
    final cols = List.generate(columns, (_) => <int>[]);
    for (var i = 0; i < picks.length; i++) {
      cols[i % columns].add(i);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var c = 0; c < columns; c++) ...[
          if (c > 0) SizedBox(width: wide ? 32 : 16),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: c.isOdd ? 40.0 : 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final i in cols[c]) ...[_tile(i, wide), SizedBox(height: wide ? 56 : 40)],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _tile(int i, bool wide) {
    final place = picks[i];
    final style = placeKindStyle(place.category);
    final photo = place.photo;
    return InkWell(
      onTap: () => onOpen(place),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: wide ? _ratios[i % _ratios.length] : 3 / 4,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (photo != null)
                  NetworkPhoto(
                    photo: photo,
                    fallback: Container(color: style.panel),
                  )
                else
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 40),
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(-0.4, -0.3),
                        radius: 1.2,
                        colors: [style.panel, Color.lerp(style.panel, AppColors.surface, 0.6)!],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ExcludeSemantics(
                          child: Text(
                            style.word,
                            style: serifKicker.copyWith(fontSize: 16, color: style.ink.withValues(alpha: 0.6)),
                          ),
                        ),
                        Text(
                          '“${place.details?.oneLiner ?? ''}”',
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          style: serifKicker.copyWith(
                            fontSize: 16,
                            height: 1.3,
                            fontStyle: FontStyle.normal,
                            color: style.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                Positioned(
                  left: 12,
                  bottom: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    color: AppColors.sand.withValues(alpha: 0.8),
                    child: Text(
                      '${i + 1}'.padLeft(2, '0'),
                      style: const TextStyle(fontSize: 11, letterSpacing: 1.4, color: AppColors.ink),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (photo != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: PhotoCredit(photo: photo, label: PlaceText.photoCredit, sourceLabel: PlaceText.photoSource),
            ),
          const SizedBox(height: 12),
          Text(
            '${place.category} — ${place.area}',
            style: const TextStyle(fontSize: 11, letterSpacing: 0.8, color: AppColors.muted),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(place.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, height: 1.3)),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 4, left: 4),
                child: Icon(Icons.arrow_outward, size: 18, color: AppColors.ink),
              ),
            ],
          ),
          if (photo != null && (place.details?.oneLiner.isNotEmpty ?? false)) ...[
            const SizedBox(height: 4),
            Text(
              place.details!.oneLiner,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, color: AppColors.muted),
            ),
          ],
        ],
      ),
    );
  }
}
