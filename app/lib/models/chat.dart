import 'place.dart';

/// 방문객이 켠 "내 위치". 서버는 거리를 재는 데만 쓰고 저장하지 않습니다(docs/api.md 의 POST /chat).
class ChatLocation {
  final double lat;
  final double lng;
  const ChatLocation({required this.lat, required this.lng});

  Map<String, double> toJson() => {'lat': lat, 'lng': lng};
}

/// 챗봇이 거리를 잰 기준점: 말 속 관광지(landmark) 또는 내 위치(location)
class ChatNear {
  final String name;
  final String kind;
  const ChatNear({required this.name, required this.kind});

  static ChatNear? fromJsonOrNull(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    return ChatNear(name: (json['name'] ?? '') as String, kind: (json['kind'] ?? '') as String);
  }
}

/// 화면에 쌓이는 말 한 개. role 은 user(방문객) · model(챗봇, Gemini 의 이름 그대로).
/// 챗봇의 말에는 추천 가게 · 방식(ai · rule) · 기준점이 붙습니다.
class ChatTurn {
  final String role;
  final String text;
  final List<Place> places;
  final String? mode;
  final ChatNear? near;
  const ChatTurn({required this.role, required this.text, this.places = const [], this.mode, this.near});

  bool get isUser => role == 'user';
}

/// POST /chat 의 응답
class ChatReply {
  final String mode; // ai: Gemini 가 고름, rule: AI 를 못 써 낱말로 고름
  final String reply;
  final ChatNear? near;
  final List<Place> places;
  final int freeLeft; // 서버 키로 쓸 수 있는 남은 무료 횟수
  const ChatReply({required this.mode, required this.reply, this.near, this.places = const [], this.freeLeft = 0});

  factory ChatReply.fromJson(Map<String, dynamic> json) => ChatReply(
    mode: (json['mode'] ?? 'rule') as String,
    reply: (json['reply'] ?? '') as String,
    near: ChatNear.fromJsonOrNull(json['near']),
    places: [for (final e in (json['places'] as List? ?? const [])) Place.fromJson(e as Map<String, dynamic>)],
    freeLeft: (json['free_left'] as num? ?? 0).toInt(),
  );
}

/// GET /chat/quota: 챗봇 무료 횟수
class ChatQuota {
  final int freeLimit;
  final int freeLeft;
  const ChatQuota({required this.freeLimit, required this.freeLeft});

  factory ChatQuota.fromJson(Map<String, dynamic> json) =>
      ChatQuota(freeLimit: (json['free_limit'] as num? ?? 0).toInt(), freeLeft: (json['free_left'] as num? ?? 0).toInt());
}

/// GET · PUT /me/consent: 개인정보 동의 상태 (docs/api.md)
class Consent {
  final String version;
  final bool agreed; // 지금 version 의 필수 동의를 했는가
  final bool marketing; // 선택 동의(소식 안내 수신)
  final String? agreedAt;
  const Consent({required this.version, required this.agreed, this.marketing = false, this.agreedAt});

  factory Consent.fromJson(Map<String, dynamic> json) => Consent(
    version: (json['version'] ?? '') as String,
    agreed: json['agreed'] == true,
    marketing: json['marketing'] == true,
    agreedAt: json['agreed_at'] as String?,
  );
}

/// GET /me: 서버가 토큰을 확인해 준 사용자
class Me {
  final String id;
  final String? email;
  const Me({required this.id, this.email});

  factory Me.fromJson(Map<String, dynamic> json) => Me(id: (json['id'] ?? '') as String, email: json['email'] as String?);
}
