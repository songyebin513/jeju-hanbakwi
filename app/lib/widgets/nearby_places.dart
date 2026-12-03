import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../brand.dart';
import '../controllers/load_status.dart';
import '../controllers/nearby_controller.dart';
import '../models/place.dart';
import '../places.dart';
import '../theme.dart';

/// 가게 시트 맨 아래 "이 근처 다른 가게": 이 가게에서 5km 안의 가게를 가까운 순으로 5곳. (웹의 NearbyPlaces)
/// 누르면 시트가 그 가게로 바뀝니다. 불러오는 중 · 없음 · 좌표 없음 · 오류(다시 시도) 상태를 모두 보여 줍니다.
class NearbyPlaces extends StatefulWidget {
  const NearbyPlaces({super.key, required this.place, required this.api, required this.onOpen});
  final Place place;
  final ApiClient api;
  final ValueChanged<Place> onOpen;

  @override
  State<NearbyPlaces> createState() => _NearbyPlacesState();
}

class _NearbyPlacesState extends State<NearbyPlaces> {
  late final NearbyController nearby = NearbyController(api: widget.api, place: widget.place);

  @override
  void initState() {
    super.initState();
    if (widget.place.hasCoords) nearby.reload();
  }

  @override
  void dispose() {
    nearby.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 24),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.line))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.near_me_outlined, size: 14, color: AppColors.muted),
              SizedBox(width: 6),
              Text(
                PlaceText.nearbyTitle,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (!widget.place.hasCoords)
            const Text(PlaceText.nearbyNoCoords, style: TextStyle(fontSize: 14, color: AppColors.muted))
          else
            ListenableBuilder(listenable: nearby, builder: (context, _) => _body()),
        ],
      ),
    );
  }

  Widget _body() {
    switch (nearby.status) {
      case LoadStatus.loading:
        return const Row(
          children: [
            SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
            SizedBox(width: 8),
            Text(PlaceText.nearbyLoading, style: TextStyle(fontSize: 14, color: AppColors.muted)),
          ],
        );
      case LoadStatus.error:
        return Row(
          children: [
            Expanded(
              child: Text('${PlaceText.nearbyError} — ${nearby.error}', style: const TextStyle(fontSize: 14)),
            ),
            const SizedBox(width: 8),
            OutlinedButton(onPressed: nearby.reload, child: const Text(PlaceText.retry)),
          ],
        );
      case LoadStatus.ready:
        if (nearby.items.isEmpty) {
          return const Text(PlaceText.nearbyEmpty, style: TextStyle(fontSize: 14, color: AppColors.muted));
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.line),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < nearby.items.length; i++)
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => widget.onOpen(nearby.items[i]),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            border: i == 0 ? null : const Border(top: BorderSide(color: AppColors.line)),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      nearby.items[i].name,
                                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                                    ),
                                    Text(
                                      nearby.items[i].category,
                                      style: const TextStyle(fontSize: 12, color: AppColors.muted),
                                    ),
                                  ],
                                ),
                              ),
                              if (nearby.items[i].distanceKm != null)
                                Text(
                                  formatDistance(nearby.items[i].distanceKm!),
                                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              '${PlaceText.nearbyNote} ${PlaceText.coordsCredit}',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ],
        );
    }
  }
}
