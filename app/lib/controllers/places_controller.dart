import 'dart:async';

import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/place.dart';
import '../places.dart';
import 'safe_notifier.dart';
import 'load_status.dart';

/// 실제 가게 목록 화면의 상태: 종류 · 지역 · 검색어 · 받아 온 가게 · 불러오기 상태. (웹의 hooks/usePlaces.ts)
/// 가게가 549곳이라 서버가 거르고 쪽을 나눕니다. 조건이 바뀌면 첫 쪽부터 다시 받고, "더 보기" 는 다음 쪽을 이어 붙입니다.
class PlacesController extends ChangeNotifier with SafeNotifier {
  PlacesController({required this.api, this.searchDelay = const Duration(milliseconds: 300)});

  final ApiClient api;

  /// 글자를 칠 때마다 서버를 부르지 않도록, 입력이 멈추고 이만큼 지나면 찾습니다.
  final Duration searchDelay;

  String category = '전체';
  String area = '전체 지역';
  String q = ''; // 입력창에 보이는 글자
  String _searchQ = ''; // 실제로 서버에 보내는 글자 (입력이 멈춘 뒤)

  /// 지역 지도도 목록과 같은 검색어(입력이 멈춘 뒤의 값)로 셉니다.
  String get searchQ => _searchQ;

  List<Place> items = [];
  int total = 0;
  int _page = 1;
  LoadStatus status = LoadStatus.loading;
  String error = '';
  bool loadingMore = false;
  String moreError = '';

  bool get hasMore => hasMorePlaces(items.length, total);

  // 조건을 빨리 바꾸면 예전 응답이 늦게 올 수 있습니다. 가장 최근 요청의 응답만 화면에 씁니다.
  int _latest = 0;
  Timer? _timer;

  /// 첫 쪽부터 다시 받습니다. 처음 열 때와 "다시 시도" 에 씁니다.
  Future<void> reload() async {
    final id = ++_latest;
    status = LoadStatus.loading;
    loadingMore = false; // 버려질 "더 보기" 가 로딩 표시를 남기지 않게
    moreError = '';
    notifyListeners();
    try {
      final body = await api.getPlaces(category: category, area: area, q: _searchQ, page: 1);
      if (isDisposed || id != _latest) return;
      items = body.items;
      total = body.total;
      _page = 1;
      status = LoadStatus.ready;
    } on ApiException catch (e) {
      if (isDisposed || id != _latest) return;
      error = e.message;
      status = LoadStatus.error;
    }
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (loadingMore || !hasMore) return;
    final id = _latest; // 더 보기 도중 조건이 바뀌면 이 응답은 버립니다
    loadingMore = true;
    moreError = '';
    notifyListeners();
    try {
      final body = await api.getPlaces(category: category, area: area, q: _searchQ, page: _page + 1);
      if (isDisposed || id != _latest) return;
      items = appendPlaces(items, body.items);
      total = body.total;
      _page += 1;
    } on ApiException catch (e) {
      if (isDisposed || id != _latest) return;
      moreError = e.message;
    }
    loadingMore = false;
    notifyListeners();
  }

  Future<void> setCategory(String value) {
    category = value;
    return reload();
  }

  Future<void> setArea(String value) {
    area = value;
    return reload();
  }

  /// 입력창 글자. 입력이 [searchDelay] 동안 멈추면 그때 서버에 찾습니다.
  void setQuery(String value) {
    q = value;
    notifyListeners();
    _timer?.cancel();
    _timer = Timer(searchDelay, () {
      if (isDisposed || _searchQ == q) return;
      _searchQ = q;
      reload();
    });
  }

  Future<void> reset() {
    _timer?.cancel();
    category = '전체';
    area = '전체 지역';
    q = '';
    _searchQ = '';
    return reload();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
