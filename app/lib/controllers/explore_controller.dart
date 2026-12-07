import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../brand.dart';
import 'load_status.dart';
import 'safe_notifier.dart';

/// 첫 화면 EXPLORE JEJU 의 종류별 가게 수. (웹의 hooks/useExplore.ts)
/// 종류마다 GET /places 를 한 장(size 1)만 불러 total 을 씁니다. 서버가 꺼져 있으면 숫자만 숨기고 판은 그대로 둡니다.
class ExploreController extends ChangeNotifier with SafeNotifier {
  ExploreController({required this.api}) {
    load();
  }

  final ApiClient api;

  Map<String, int> counts = {};
  LoadStatus status = LoadStatus.loading;

  Future<void> load() async {
    status = LoadStatus.loading;
    notifyListeners();
    try {
      final kinds = [for (final item in HomeText.explore) item.category];
      final pages = await Future.wait([for (final c in kinds) api.getPlaces(category: c, size: 1)]);
      if (isDisposed) return;
      counts = {for (var i = 0; i < kinds.length; i++) kinds[i]: pages[i].total};
      status = LoadStatus.ready;
    } on ApiException {
      if (isDisposed) return;
      status = LoadStatus.error;
    }
    notifyListeners();
  }
}
