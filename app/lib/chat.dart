// 가게 추천 챗봇의 순수 함수. 웹의 lib/chat.ts 를 옮겼습니다. 화면 없이 test/chat_test.dart 에서 시험합니다.
import 'models/chat.dart';

// 서버의 약속: 말은 1~20개, 한 말은 1~500자
const chatMaxTurns = 20;
const chatMaxText = 500;

/// 입력칸의 글 → 보낼 글. 앞뒤 빈칸을 지우고 500자로 자릅니다. 빈 글이면 ""
String cleanInput(String text) {
  final trimmed = text.trim();
  return trimmed.length > chatMaxText ? trimmed.substring(0, chatMaxText) : trimmed;
}

/// 쌓인 대화 → 서버에 보낼 본문. 최근 20개만 보내고(서버 한도), 첫 말이 방문객이 되도록 앞쪽 챗봇 말은 뺍니다.
/// 가게 카드는 화면용이라 보내지 않습니다. 내 위치를 켰을 때만 location 을 붙입니다.
Map<String, dynamic> chatPayload(List<ChatTurn> turns, [ChatLocation? location]) {
  var recent = turns.length > chatMaxTurns ? turns.sublist(turns.length - chatMaxTurns) : turns;
  while (recent.isNotEmpty && !recent.first.isUser) {
    recent = recent.sublist(1);
  }
  return {
    'messages': [
      for (final t in recent) {'role': t.role, 'text': t.text.length > chatMaxText ? t.text.substring(0, chatMaxText) : t.text},
    ],
    if (location != null) 'location': location.toJson(),
  };
}

/// 기준점 칩 글: 관광지면 "성산일출봉 기준", 내 위치면 "내 위치 기준"
String nearLabel(ChatNear near) => '${near.name} 기준';
