import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../chat.dart';
import '../key_store.dart';
import '../models/chat.dart';
import 'safe_notifier.dart';

/// 챗봇 대화의 상태: 쌓인 말, 답을 기다리는 중인지, 오류. (웹의 hooks/useChat.ts)
/// 서버는 대화를 저장하지 않으므로 대화 전체를 여기서 들고 있다가 매번 보냅니다(화면을 닫으면 처음부터).
/// 로그인 토큰은 화면이 인증 컨트롤러에서 받아 넣고, 본인 키는 [keys](이 기기)에 둡니다.
class ChatController extends ChangeNotifier with SafeNotifier {
  ChatController({required this.api, KeyStore? keys}) : keys = keys ?? MemoryKeyStore();

  final ApiClient api;
  final KeyStore keys;

  /// 로그인 토큰(챗봇은 로그인이 필요). 없으면 "" → 서버가 401.
  String token = '';

  /// 본인 Gemini 키(없으면 "" → 서버 키로 무료 3번)
  String ownKey = '';

  /// 남은 무료 횟수(모르면 null)와 "본인 키를 넣어야 함"(무료를 다 썼거나 키가 틀림)
  int? freeLeft;
  bool needKey = false;

  List<ChatTurn> turns = [];
  bool sending = false;
  String error = '';

  /// "내 위치"를 켰으면 그 좌표. 화면이 위치 컨트롤러에서 받아 넣고, 말을 보낼 때마다 함께 보냅니다.
  ChatLocation? location;

  // 답을 기다리는 동안 "처음부터"를 누르면 늦게 온 답을 버립니다.
  int _latest = 0;

  Future<void> _ask(List<ChatTurn> next) async {
    final id = ++_latest;
    turns = next;
    sending = true;
    error = '';
    notifyListeners();
    try {
      final body = await api.postChat(next, location: location, token: token, ownKey: ownKey);
      if (isDisposed || id != _latest) return;
      turns = [...next, ChatTurn(role: 'model', text: body.reply, places: body.places, mode: body.mode, near: body.near)];
      freeLeft = body.freeLeft;
      needKey = false;
    } on ApiException catch (e) {
      if (isDisposed || id != _latest) return;
      // 보낸 말은 화면에 남기고 오류와 "다시 보내기"를 보여 줍니다.
      error = e.message;
      // 403: 무료를 다 씀, 400: 본인 키가 틀림 → 키 칸을 엽니다. (키를 넣고 "다시 보내기")
      if (e.statusCode == 403 || e.statusCode == 400) needKey = true;
      if (e.statusCode == 403) freeLeft = 0;
    }
    sending = false;
    notifyListeners();
  }

  /// 새 말 보내기. 앞선 말이 실패했으면 그 말은 버리고 새 말로 바꿉니다. 보냈으면 true.
  bool send(String text) {
    final clean = cleanInput(text);
    if (clean.isEmpty || sending) return false;
    final base = error.isNotEmpty ? turns.sublist(0, turns.length - 1) : turns;
    _ask([...base, ChatTurn(role: 'user', text: clean)]);
    return true;
  }

  /// 실패한 마지막 말을 그대로 다시 보냅니다.
  Future<void> retry() => _ask(turns);

  /// 이 기기에 저장해 둔 본인 키를 읽어 옵니다. (화면이 열릴 때 한 번)
  Future<void> loadKey() async {
    final saved = await keys.read();
    if (isDisposed) return;
    ownKey = saved;
    notifyListeners();
  }

  /// 본인 키 저장. "" 이면 지웁니다.
  Future<void> saveKey(String key) async {
    ownKey = key;
    notifyListeners();
    await keys.write(key);
  }

  /// 로그인하면 남은 무료 횟수를 한 번 물어봅니다. 실패해도 챗봇은 쓸 수 있으니 조용히 넘어갑니다.
  Future<void> loadQuota() async {
    if (token.isEmpty) return;
    try {
      final quota = await api.getChatQuota(token);
      if (isDisposed) return;
      freeLeft = quota.freeLeft;
      notifyListeners();
    } on ApiException {
      // 무료 횟수를 몰라도 보내 보면 서버가 알려 줍니다.
    }
  }

  void reset() {
    _latest++;
    turns = [];
    sending = false;
    error = '';
    notifyListeners();
  }
}
