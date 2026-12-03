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

// 서버의 약속: 본인 키는 100자까지 (Gemini 키는 39자)
const ownKeyMax = 100;

/// 입력칸의 본인 키 → 저장할 키. 키 안에는 빈칸이 없으므로 모든 빈칸을 지웁니다. 너무 길면 "" (키가 아님)
String cleanKey(String text) {
  final key = text.replaceAll(RegExp(r'\s'), '');
  return key.length > ownKeyMax ? '' : key;
}

/// 저장한 본인 키를 화면에 보여 줄 때: 앞 4자 + … + 뒤 4자. (화면을 보는 다른 사람이 키를 읽지 못하게)
String maskKey(String key) {
  if (key.length <= 8) return '•' * key.length;
  return '${key.substring(0, 4)}…${key.substring(key.length - 4)}';
}

/// 입력칸 위 사용량 글. 본인 키가 있으면 그 키로, 없으면 남은 무료 횟수. 아직 모르면 ""
String quotaLabel(int? freeLeft, {required bool hasOwnKey}) {
  if (hasOwnKey) return '내 Gemini 키로 묻는 중';
  if (freeLeft == null) return '';
  return freeLeft > 0 ? '무료 $freeLeft번 남음' : '무료를 모두 썼어요';
}
