// 동의 화면의 순수 계산. 화면 없이 테스트합니다. (웹의 lib/consent.ts)
import 'controllers/auth_controller.dart';
import 'controllers/consent_controller.dart';
import 'legal.dart';

/// 챗봇 화면이 지금 보여 줄 것: 로그인 안내 · 확인 중 · 동의 받기 · 동의 확인 실패 · 입력칸(사용 가능) · 로그인 설정/서버 문제
enum ChatGate { login, checking, consent, consentError, ready, authProblem }

ChatGate chatGate(AuthStatus auth, ConsentStatus consent) {
  if (auth == AuthStatus.checking) return ChatGate.checking;
  if (auth == AuthStatus.signedOut) return ChatGate.login;
  if (auth != AuthStatus.signedIn) {
    return ChatGate.authProblem; // disabled · serverError
  }
  switch (consent) {
    case ConsentStatus.agreed:
      return ChatGate.ready;
    case ConsentStatus.needed:
      return ChatGate.consent;
    case ConsentStatus.error:
      return ChatGate.consentError;
    case ConsentStatus.idle:
    case ConsentStatus.loading:
      return ChatGate.checking;
  }
}

/// 필수 항목을 모두 체크했을 때만 동의할 수 있습니다. [checked]: 항목 id → 체크 여부
bool canAgree(List<ConsentItem> items, Map<String, bool> checked) => items
    .where((item) => item.required)
    .every((item) => checked[item.id] == true);
