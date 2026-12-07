import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../brand.dart';
import '../models/place.dart';
import '../places.dart';
import 'load_status.dart';
import 'safe_notifier.dart';

/// 첫 화면 EXPLORE JEJU(종류별 가게 수)와 CURATED PICKS(종류별 추천 공간)에 쓰는 자료. (웹의 hooks/useExplore.ts)
/// 종류마다 GET /places 를 한 번씩 불러, total 은 개수로, 받은 목록은 pickCurated 로 골라 추천에 씁니다.
/// 서버가 꺼져 있으면 숫자와 추천만 비우고 판은 그대로 둡니다.
class ExploreController extends ChangeNotifier with SafeNotifier {
  ExploreController({required this.api}) {
    load();
  }

  final ApiClient api;

  Map<String, int> counts = {};
  List<Place> picks = [];
  LoadStatus status = LoadStatus.loading;

  Future<void> load() async {
    status = LoadStatus.loading;
    notifyListeners();
    try {
      final kinds = [for (final item in HomeText.explore) item.category];
      final pages = await Future.wait([for (final c in kinds) api.getPlaces(category: c, size: placeMaxPageSize)]);
      if (isDisposed) return;
      counts = {for (var i = 0; i < kinds.length; i++) kinds[i]: pages[i].total};
      // 종류를 번갈아 놓아(소품샵 → 기념품샵 → 공방 → 전시 → 소품샵 …) 한 종류만 몰리지 않게
      const perKind = 2;
      final lists = [for (final page in pages) pickCurated(page.items, perKind)];
      picks = [
        for (var i = 0; i < perKind; i++)
          for (final list in lists)
            if (i < list.length) list[i],
      ];
      status = LoadStatus.ready;
    } on ApiException {
      if (isDisposed) return;
      status = LoadStatus.error;
    }
    notifyListeners();
  }
}
