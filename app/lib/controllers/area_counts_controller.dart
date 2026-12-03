import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/place.dart';
import 'load_status.dart';
import 'safe_notifier.dart';

/// 지역 지도의 상태: 목록과 같은 종류 · 검색어로 13개 지역의 가게 수를 받아 옵니다(지역은 거르지 않음).
/// (웹의 hooks/useAreaCounts.ts) 지도가 실패해도 목록은 그대로 쓸 수 있게 목록 컨트롤러와 따로 둡니다.
class AreaCountsController extends ChangeNotifier with SafeNotifier {
  AreaCountsController({required this.api});

  final ApiClient api;

  List<AreaCount> counts = [];
  LoadStatus status = LoadStatus.loading;
  String error = '';

  String? _category;
  String? _q;
  int _latest = 0; // 조건을 빨리 바꾸면 예전 응답이 늦게 올 수 있어, 가장 최근 요청의 응답만 씁니다.

  /// 지역 → 가게 수 (없는 지역은 0)
  int countOf(String area) {
    for (final c in counts) {
      if (c.area == area) return c.count;
    }
    return 0;
  }

  /// 가장 많은 지역의 수 (동그라미 크기 기준)
  int get maxCount => counts.fold(0, (m, c) => c.count > m ? c.count : m);

  /// 목록의 종류 · 검색어가 바뀌었을 때만 다시 셉니다. (목록 컨트롤러가 알릴 때마다 불러도 됩니다)
  void follow({required String category, required String q}) {
    if (category == _category && q == _q) return;
    _category = category;
    _q = q;
    reload();
  }

  Future<void> reload() async {
    final id = ++_latest;
    status = LoadStatus.loading;
    notifyListeners();
    try {
      final next = await api.getAreaCounts(
        category: _category ?? '전체',
        q: _q ?? '',
      );
      if (isDisposed || id != _latest) return;
      counts = next;
      status = LoadStatus.ready;
    } on ApiException catch (e) {
      if (isDisposed || id != _latest) return;
      error = e.message;
      status = LoadStatus.error;
    }
    notifyListeners();
  }
}
