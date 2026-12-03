import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/place.dart';
import 'load_status.dart';
import 'safe_notifier.dart';

/// 가게 시트의 "이 근처 다른 가게": 연 가게에서 가까운 가게를 받아 옵니다. (웹의 hooks/useNearbyPlaces.ts)
/// 근처 목록이 실패해도 시트의 나머지는 그대로 보이게 상태를 따로 둡니다.
class NearbyController extends ChangeNotifier with SafeNotifier {
  NearbyController({required this.api, required this.place});

  final ApiClient api;
  final Place place;

  List<Place> items = [];
  LoadStatus status = LoadStatus.loading;
  String error = '';

  Future<void> reload() async {
    status = LoadStatus.loading;
    notifyListeners();
    try {
      final next = await api.getNearbyPlaces(place);
      if (isDisposed) return;
      items = next.items;
      status = LoadStatus.ready;
    } on ApiException catch (e) {
      if (isDisposed) return;
      error = e.message;
      status = LoadStatus.error;
    }
    notifyListeners();
  }
}
