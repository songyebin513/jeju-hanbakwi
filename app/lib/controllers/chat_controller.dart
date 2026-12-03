import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../chat.dart';
import '../models/chat.dart';
import 'safe_notifier.dart';

/// 챗봇 대화의 상태: 쌓인 말, 답을 기다리는 중인지, 오류. (웹의 hooks/useChat.ts)
/// 서버는 대화를 저장하지 않으므로 대화 전체를 여기서 들고 있다가 매번 보냅니다(화면을 닫으면 처음부터).
class ChatController extends ChangeNotifier with SafeNotifier {
  ChatController({required this.api});

  final ApiClient api;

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
      final body = await api.postChat(next, location: location);
      if (isDisposed || id != _latest) return;
      turns = [...next, ChatTurn(role: 'model', text: body.reply, places: body.places, mode: body.mode, near: body.near)];
    } on ApiException catch (e) {
      if (isDisposed || id != _latest) return;
      // 보낸 말은 화면에 남기고 오류와 "다시 보내기"를 보여 줍니다.
      error = e.message;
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

  void reset() {
    _latest++;
    turns = [];
    sending = false;
    error = '';
    notifyListeners();
  }
}
