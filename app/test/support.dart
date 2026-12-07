import 'dart:async';

import 'package:jeju_hanbakwi/api/api_client.dart';
import 'package:jeju_hanbakwi/auth_gateway.dart';
import 'package:jeju_hanbakwi/controllers/auth_controller.dart';
import 'package:jeju_hanbakwi/legal.dart';
import 'package:jeju_hanbakwi/models/chat.dart';
import 'package:jeju_hanbakwi/models/place.dart';

/// 테스트용 실제 가게 JSON (docs/api.md 의 Place 모양)
Map<String, dynamic> placeJson({
  String id = '1185434720',
  String name = '섬조각',
  String category = '소품샵',
  bool photo = false,
  bool details = false,
  double? lat,
  double? lng,
  double? distanceKm,
}) => {
  'lat': lat,
  'lng': lng,
  if (distanceKm != null) 'distance_km': distanceKm,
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
  'details': details
      ? {
          'one_liner': '옛 통신 벙커 안을 명화 영상으로 채운 몰입형 전시',
          'atmosphere': '벽과 바닥 전체에 명화 영상이 비칩니다.',
          'items': [
            {'name': '입장권 (성인)', 'price': '1만 9천 원 (2026년 기준)'},
            {'name': '반 고흐 전시', 'price': ''},
          ],
          'stay': '1~2시간',
          'tip': '플래시를 끄고 찍어야 합니다.',
          'note': '',
          'checked_at': '2026-12-01',
          'sources': [
            {'title': '빛의 벙커 (트립닷컴 블로그)', 'url': 'https://kr.trip.com/blog/jejubunker', 'date': '2026-05'},
          ],
        }
      : null,
};

Place placeOf(String id, [String? name]) => Place.fromJson(placeJson(id: id, name: name ?? '가게 $id'));

/// 서버 없이 화면·컨트롤러를 시험하는 가짜 ApiClient. 어떤 조건으로 불렸는지 기록합니다.
class FakeApi extends ApiClient {
  FakeApi({this.places = const [], this.failPlaces = false, this.areaCounts = const [], this.failAreas = false})
    : super(baseUrl: 'http://fake');

  // 근처 가게: 어떤 가게 기준으로 불렸는지 기록하고 nearby 를 돌려줍니다.
  List<Place> nearby = [];
  bool failNearby = false;
  final nearbyCalls = <String>[];

  @override
  Future<NearbyList> getNearbyPlaces(Place place) async {
    nearbyCalls.add(place.id);
    if (failNearby) throw offline;
    return NearbyList(items: nearby, total: nearby.length);
  }

  // 챗봇: 보낸 대화 · 위치 · 토큰 · 본인 키를 기록하고 reply 를 돌려줍니다. chatGate 를 넣으면 테스트가 풀어 줄 때까지 기다립니다.
  // chatError 를 넣으면 그 오류를 던집니다(403 무료 끝, 400 틀린 키 등).
  ChatReply reply = const ChatReply(mode: 'ai', reply: '추천해 드릴게요.', freeLeft: 2);
  bool failChat = false;
  ApiException? chatError;
  Completer<void>? chatGate;
  final chatCalls = <({List<ChatTurn> turns, ChatLocation? location, String token, String ownKey})>[];

  @override
  Future<ChatReply> postChat(
    List<ChatTurn> turns, {
    ChatLocation? location,
    String token = '',
    String ownKey = '',
  }) async {
    chatCalls.add((turns: turns, location: location, token: token, ownKey: ownKey));
    if (chatGate != null) await chatGate!.future;
    if (failChat) throw offline;
    if (chatError != null) throw chatError!;
    return reply;
  }

  // 무료 횟수 · 로그인 확인
  ChatQuota quota = const ChatQuota(freeLimit: 3, freeLeft: 3);
  final quotaCalls = <String>[];
  bool failMe = false;

  @override
  Future<ChatQuota> getChatQuota(String token) async {
    quotaCalls.add(token);
    return quota;
  }

  // 계정 삭제
  final deleteCalls = <String>[];
  ApiException? deleteError;

  @override
  Future<void> deleteMe(String token) async {
    deleteCalls.add(token);
    if (deleteError != null) throw deleteError!;
  }

  // 개인정보 동의: 기본은 이미 동의한 상태(기존 챗봇 테스트가 그대로 통과하도록). 동의 전 상태는 consentAgreed = false 로 시험합니다.
  bool consentAgreed = true;
  bool failConsent = false;
  ApiException? putConsentError;
  final consentCalls = <String>[];
  final putConsentCalls = <({String token, String version, bool marketing})>[];

  @override
  Future<Consent> getConsent(String token) async {
    consentCalls.add(token);
    if (failConsent) throw offline;
    return Consent(version: legalVersion, agreed: consentAgreed);
  }

  @override
  Future<Consent> putConsent(String token, String version, {required bool marketing}) async {
    putConsentCalls.add((token: token, version: version, marketing: marketing));
    if (putConsentError != null) throw putConsentError!;
    consentAgreed = true;
    return Consent(version: version, agreed: true, marketing: marketing);
  }

  @override
  Future<Me> getMe(String token) async {
    if (failMe) throw offline;
    return Me(id: 'user-1', email: 'me@example.com');
  }

  List<Place> places; // 서버에 있는 실제 가게 전부(조건과 상관없이 쪽만 나눠 돌려줌)
  bool failPlaces;
  List<AreaCount> areaCounts; // 지역 지도에 돌려줄 지역별 수
  bool failAreas;
  final areaCalls = <({String category, String q})>[];
  final placeCalls = <({String category, String area, String q, String? cursor})>[];

  /// gated 를 켜면 getPlaces 가 테스트가 풀어 줄 때까지 기다립니다(응답 순서 시험용).
  bool gated = false;
  final pending = <Completer<PlacePage>>[];

  static const offline = ApiException('서버에 연결할 수 없어요. 서버가 켜져 있는지 확인해 주세요.');

  @override
  Future<List<AreaCount>> getAreaCounts({String category = '전체', String q = ''}) async {
    areaCalls.add((category: category, q: q));
    if (failAreas) throw offline;
    return areaCounts;
  }

  @override
  Future<PlacePage> getPlaces({
    String category = '전체',
    String area = '전체 지역',
    String q = '',
    String? cursor,
    int size = 30,
  }) async {
    placeCalls.add((category: category, area: area, q: q, cursor: cursor));
    if (gated) {
      final done = Completer<PlacePage>();
      pending.add(done);
      return done.future;
    }
    if (failPlaces) throw offline;
    // 서버 흉내: cursor 는 "지금까지 보낸 수", size 만큼 자르고 더 남았을 때만 next_cursor 를 줍니다.
    final start = cursor == null ? 0 : int.parse(cursor);
    final slice = places.skip(start).take(size).toList();
    final more = start + size < places.length;
    return PlacePage(items: slice, total: places.length, nextCursor: more ? '${start + size}' : null, size: size);
  }
}

/// 구글 대신 끼우는 가짜 로그인 문. emit 으로 토큰(로그인) · null(로그아웃)을 흘려보냅니다.
class FakeAuthGateway implements AuthGateway {
  FakeAuthGateway([this.initial]);
  final String? initial;
  final _controller = StreamController<String?>.broadcast();
  int signInCalls = 0;
  bool opens = true; // false 면 "브라우저를 못 엶"을 흉내 냅니다

  void emit(String? token) => _controller.add(token);

  @override
  Stream<String?> get tokens async* {
    yield initial; // 실제 문처럼 구독하자마자 지금 값을 한 번 줍니다
    yield* _controller.stream;
  }

  @override
  Future<bool> signIn() async {
    signInCalls++;
    return opens;
  }

  @override
  Future<void> signOut() async => emit(null);
}

/// 로그인한(token: tok) 인증 컨트롤러. start 까지 해 둡니다.
AuthController signedInAuth(ApiClient api, [String token = 'tok']) =>
    AuthController(api: api, gateway: FakeAuthGateway(token))..start();
