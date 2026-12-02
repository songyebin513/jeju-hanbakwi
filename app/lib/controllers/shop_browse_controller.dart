import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/shop.dart';
import '../shops.dart' as rules;
import 'safe_notifier.dart';

enum LoadStatus { loading, error, ready }

/// 소품샵 미리 보기 화면의 상태: 불러오기 · 종류 · 지역 · 분위기 · 검색어. (웹의 hooks/useShopBrowse.ts)
/// 가게 20곳을 서버에서 한 번 받아 오고, 거르기는 shops.dart 의 순수 함수에 맡깁니다.
class ShopBrowseController extends ChangeNotifier with SafeNotifier {
  ShopBrowseController({required this.api});

  final ApiClient api;

  LoadStatus status = LoadStatus.loading;
  String error = '';
  List<Shop> _shops = [];

  String category = '전체';
  String area = '전체 지역';
  List<String> moods = [];
  String q = '';

  /// 고른 조건에 맞는 가게
  List<Shop> get items => rules.findShops(_shops, category: category, area: area, moods: moods, q: q);

  /// 종류 칩 옆 숫자
  Map<String, int> get counts => rules.countByCategory(_shops);

  Future<void> load() async {
    status = LoadStatus.loading;
    notifyListeners();
    try {
      final shops = await api.getShops();
      if (isDisposed) return;
      _shops = shops;
      status = LoadStatus.ready;
    } on ApiException catch (e) {
      if (isDisposed) return;
      // 서버가 꺼져 있어도 화면이 죽지 않고 오류 상자와 "다시 시도" 를 보여 줍니다
      error = e.message;
      status = LoadStatus.error;
    }
    notifyListeners();
  }

  void setCategory(String value) {
    category = value;
    notifyListeners();
  }

  void setArea(String value) {
    area = value;
    notifyListeners();
  }

  void toggleMood(String mood) {
    moods = rules.toggleMood(moods, mood);
    notifyListeners();
  }

  void setQuery(String value) {
    q = value;
    notifyListeners();
  }

  void reset() {
    category = '전체';
    area = '전체 지역';
    moods = [];
    q = '';
    notifyListeners();
  }
}
