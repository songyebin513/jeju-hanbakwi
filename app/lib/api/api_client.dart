// 서버와 통하는 유일한 문: 화면과 컨트롤러는 http 를 직접 부르지 않고 여기 메서드만 씁니다.
// 새 서버 주소를 쓰려면 docs/api.md 를 먼저 고치고 이 파일에 메서드를 하나 더하세요.

import 'dart:convert';

import 'package:http/http.dart' as http;

import '../chat.dart';
import '../config.dart';
import '../models/chat.dart';
import '../models/place.dart';
import '../places.dart';

/// 서버가 돌려준 오류(또는 서버에 닿지 못한 상황)를 한국어 메시지로 담습니다.
class ApiException implements Exception {
  final String message;
  final int? statusCode; // 서버에 닿지 못했으면 null

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// 서버(FastAPI)와 통하는 **유일한 문**. docs/api.md 의 주소를 하나씩 메서드로 만들었습니다.
/// 서버 오류는 모두 한국어 메시지를 담은 [ApiException] 으로 바뀌어 나옵니다.
/// [client] 를 밖에서 넣을 수 있게 해 두면 테스트에서 가짜 서버를 꽂을 수 있습니다.
class ApiClient {
  final http.Client _client;
  final String baseUrl;

  ApiClient({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      baseUrl = baseUrl ?? Config.apiUrl;

  /// 카카오맵에서 모은 실제 가게. 549곳이라 서버가 거르고 커서 방식으로 나눠 줍니다. cursor 는 처음엔 null, 이어 받을 때는 앞 응답의 next_cursor.
  Future<PlacePage> getPlaces({
    String category = '전체',
    String area = '전체 지역',
    String q = '',
    String? cursor,
    int size = placePageSize,
  }) async {
    final query = placesQuery(category: category, area: area, q: q, cursor: cursor, size: size);
    return PlacePage.fromJson(await _get('/places', query: query) as Map<String, dynamic>);
  }

  /// 지역 지도: 13개 지역의 가게 수(0곳 포함). 종류 · 이름 조건만 쓰고 지역은 거르지 않습니다. (GET /places/areas)
  Future<List<AreaCount>> getAreaCounts({String category = '전체', String q = ''}) async {
    final word = q.trim();
    final query = {
      if (category.isNotEmpty && category != '전체') 'category': category,
      if (word.isNotEmpty) 'q': word,
    };
    final json = await _get('/places/areas', query: query) as Map<String, dynamic>;
    return [for (final e in (json['items'] as List? ?? const [])) AreaCount.fromJson(e as Map<String, dynamic>)];
  }

  /// 이 가게에서 가까운 다른 가게(직선 거리 순). 좌표가 없는 가게면 서버를 부르지 않고 빈 목록. (GET /places/nearby)
  Future<NearbyList> getNearbyPlaces(Place place) async {
    final query = nearbyQuery(place);
    if (query == null) return const NearbyList(items: [], total: 0);
    return NearbyList.fromJson(await _get('/places/nearby', query: query) as Map<String, dynamic>);
  }

  /// 가게 추천 챗봇(로그인 필요). 대화 전체(+ 켰으면 내 위치)를 보내면 답 글과 DB 에 있는 가게 0~5곳이 옵니다.
  /// 서버는 대화도 위치도 저장하지 않습니다. (POST /chat)
  /// [ownKey]: 무료 3번을 다 쓴 뒤 쓰는 본인 Gemini 키. 있을 때만 X-Gemini-Key 헤더로 보냅니다.
  /// 오류: 401 로그인 필요, 403 무료를 다 씀(본인 키 필요), 400 본인 키가 틀림, 429 너무 자주 보냄.
  Future<ChatReply> postChat(List<ChatTurn> turns, {ChatLocation? location, String token = '', String ownKey = ''}) async {
    final body = jsonEncode(chatPayload(turns, location));
    final headers = {..._auth(token), if (ownKey.isNotEmpty) 'X-Gemini-Key': ownKey};
    return ChatReply.fromJson(await _post('/chat', body, headers: headers) as Map<String, dynamic>);
  }

  /// 챗봇 무료 횟수가 몇 번 남았는지(로그인 필요). (GET /chat/quota)
  Future<ChatQuota> getChatQuota(String token) async {
    return ChatQuota.fromJson(await _get('/chat/quota', headers: _auth(token)) as Map<String, dynamic>);
  }

  /// 로그인한 나. 틀리거나 만료된 토큰이면 401 ApiException. (GET /me)
  Future<Me> getMe(String token) async {
    return Me.fromJson(await _get('/me', headers: _auth(token)) as Map<String, dynamic>);
  }

  /// 개인정보 동의 상태(로그인 필요). 서버가 요구하는 문서 버전에 동의했는지 알려 줍니다. (GET /me/consent)
  Future<Consent> getConsent(String token) async {
    return Consent.fromJson(await _get('/me/consent', headers: _auth(token)) as Map<String, dynamic>);
  }

  /// 필수 동의에 체크한 뒤 동의를 저장합니다(로그인 필요). [version] 은 화면이 보여 준 문서 버전(legal.dart)입니다.
  /// 오류: 401 로그인 필요, 409 문서 버전이 서버와 다름(앱을 새로 열어야 함). (PUT /me/consent)
  Future<Consent> putConsent(String token, String version, {required bool marketing}) async {
    final body = jsonEncode({'version': version, 'marketing': marketing});
    return Consent.fromJson(await _put('/me/consent', body, headers: _auth(token)) as Map<String, dynamic>);
  }

  /// 계정 삭제(로그인 필요). 성공하면 204 라 돌려주는 것이 없습니다. 사용 기록 · 동의 기록도 함께 지워지고 되돌릴 수 없습니다.
  /// 오류: 401 로그인 필요, 503 로그인 서비스가 지우지 못함. (DELETE /me)
  Future<void> deleteMe(String token) async {
    final uri = Uri.parse('$baseUrl/me');
    await _send(() => _client.delete(uri, headers: {'Accept': 'application/json', ..._auth(token)}));
  }

  Map<String, String> _auth(String token) => token.isEmpty ? const {} : {'Authorization': 'Bearer $token'};

  // ---- 공통 처리 ----

  Future<dynamic> _get(String path, {Map<String, String>? query, Map<String, String> headers = const {}}) {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: (query == null || query.isEmpty) ? null : query);
    return _send(() => _client.get(uri, headers: {'Accept': 'application/json', ...headers}));
  }

  Future<dynamic> _post(String path, String body, {Map<String, String> headers = const {}}) {
    final uri = Uri.parse('$baseUrl$path');
    final all = {'Accept': 'application/json', 'Content-Type': 'application/json; charset=utf-8', ...headers};
    return _send(() => _client.post(uri, headers: all, body: body));
  }

  Future<dynamic> _put(String path, String body, {Map<String, String> headers = const {}}) {
    final uri = Uri.parse('$baseUrl$path');
    final all = {'Accept': 'application/json', 'Content-Type': 'application/json; charset=utf-8', ...headers};
    return _send(() => _client.put(uri, headers: all, body: body));
  }

  /// 모든 요청이 지나가는 한 곳. 오류 처리를 여기서 한 번만 합니다.
  Future<dynamic> _send(Future<http.Response> Function() call) async {
    final http.Response response;
    try {
      // 챗봇은 AI 가 바쁘면 한 번 더 물어 오래 걸릴 수 있어 넉넉히 기다립니다.
      response = await call().timeout(const Duration(seconds: 45));
    } catch (_) {
      // 서버가 꺼져 있거나 주소가 틀린 경우. 앱이 죽지 않고 안내 문구를 보여 주게 합니다.
      throw const ApiException('서버에 연결할 수 없어요. 서버가 켜져 있는지 확인해 주세요.');
    }

    // 한글이 깨지지 않도록 바이트를 직접 UTF-8 로 풉니다.
    final text = utf8.decode(response.bodyBytes);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return text.isEmpty ? null : jsonDecode(text);
    }
    throw ApiException(_detailOf(text, response.statusCode), statusCode: response.statusCode);
  }

  /// 오류 본문 `{detail: "..."}` 에서 설명을 꺼냅니다. 모양이 다르면 기본 문구.
  String _detailOf(String text, int status) {
    try {
      final json = jsonDecode(text);
      if (json is Map && json['detail'] is String) return json['detail'] as String;
    } catch (_) {}
    if (status == 404) return '찾을 수 없어요.';
    return '요청에 실패했어요 ($status)';
  }

  void close() => _client.close();
}
