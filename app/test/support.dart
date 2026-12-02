import 'dart:async';

import 'package:jeju_hanbakwi/api/api_client.dart';
import 'package:jeju_hanbakwi/models/place.dart';

/// 테스트용 실제 가게 JSON (docs/api.md 의 Place 모양)
Map<String, dynamic> placeJson({
  String id = '1185434720',
  String name = '섬조각',
  String category = '소품샵',
  bool photo = false,
}) => {
  'id': id,
  'name': name,
  'category': category,
  'area': '제주시 시내',
  'kakao_category': '인테리어장식판매',
  'address': '제주특별자치도 제주시 중앙로7길 25 1층',
  'kakao_url': 'https://place.map.kakao.com/$id',
  'photo': photo
      ? {
          'src': '/place-photos/$id.jpg',
          'alt': '건물 앞모습',
          'credit': '찍은 사람',
          'license': 'CC BY-SA 4.0',
          'source_url': 'https://commons.wikimedia.org/wiki/File:x.jpg',
        }
      : null,
};

Place placeOf(String id, [String? name]) => Place.fromJson(placeJson(id: id, name: name ?? '가게 $id'));

/// 서버 없이 화면·컨트롤러를 시험하는 가짜 ApiClient. 어떤 조건으로 불렸는지 기록합니다.
class FakeApi extends ApiClient {
  FakeApi({this.places = const [], this.failPlaces = false})
    : super(baseUrl: 'http://fake');

  List<Place> places; // 서버에 있는 실제 가게 전부(조건과 상관없이 쪽만 나눠 돌려줌)
  bool failPlaces;
  final placeCalls = <({String category, String area, String q, int page})>[];

  /// gated 를 켜면 getPlaces 가 테스트가 풀어 줄 때까지 기다립니다(응답 순서 시험용).
  bool gated = false;
  final pending = <Completer<PlacePage>>[];

  static const offline = ApiException('서버에 연결할 수 없어요. 서버가 켜져 있는지 확인해 주세요.');

  @override
  Future<PlacePage> getPlaces({
    String category = '전체',
    String area = '전체 지역',
    String q = '',
    int page = 1,
    int size = 30,
  }) async {
    placeCalls.add((category: category, area: area, q: q, page: page));
    if (gated) {
      final done = Completer<PlacePage>();
      pending.add(done);
      return done.future;
    }
    if (failPlaces) throw offline;
    final slice = places.skip((page - 1) * size).take(size).toList();
    return PlacePage(items: slice, total: places.length, page: page, size: size);
  }
}
