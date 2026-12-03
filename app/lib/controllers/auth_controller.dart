import 'dart:async';

import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../auth_gateway.dart';
import 'safe_notifier.dart';

/// disabled: 로그인 설정(env.json 의 SUPABASE_*)이 없음 / checking: 확인 중 / signedOut / signedIn
/// serverError: 구글 로그인은 됐지만 우리 서버가 토큰을 확인하지 못함(서버 꺼짐 등)
enum AuthStatus { disabled, checking, signedOut, signedIn, serverError }

/// 구글 로그인 상태. (웹의 hooks/useAuth.ts)
/// 토큰이 오면 서버(GET /me)에 "이 토큰이 누구인지" 물어보고, 확인된 때만 signedIn 으로 봅니다.
class AuthController extends ChangeNotifier with SafeNotifier {
  AuthController({required this.api, this.gateway})
    : status = gateway == null ? AuthStatus.disabled : AuthStatus.checking;

  final ApiClient api;
  final AuthGateway? gateway;

  AuthStatus status;

  /// 로그인이 필요한 주소(챗봇)에 보낼 토큰. 서버가 확인해 준 때만 있습니다.
  String? token;
  String? email;

  StreamSubscription<String?>? _sub;
  int _latest = 0; // 토큰이 연달아 바뀌면 마지막 것만 반영합니다.

  /// 앱이 켜질 때 한 번 부릅니다. 저장해 둔 로그인이 있으면 바로 확인합니다.
  void start() {
    _sub ??= gateway?.tokens.listen(_apply);
  }

  Future<void> _apply(String? next) async {
    final id = ++_latest;
    if (next == null || next.isEmpty) {
      token = null;
      email = null;
      status = AuthStatus.signedOut;
      notifyListeners();
      return;
    }
    try {
      final me = await api.getMe(next);
      if (isDisposed || id != _latest) return;
      token = next;
      email = me.email;
      status = AuthStatus.signedIn;
    } on ApiException {
      if (isDisposed || id != _latest) return;
      // 서버가 꺼져 있거나 토큰을 거절해도 앱은 죽지 않고 안내만 보여 줍니다.
      token = null;
      email = null;
      status = AuthStatus.serverError;
    }
    notifyListeners();
  }

  /// 로그인 창을 열지 못했을 때 true. 화면이 안내 문구를 보여 줍니다(눌러도 아무 일 없는 것처럼 보이지 않게).
  bool openFailed = false;

  Future<void> signIn() async {
    if (gateway == null) return;
    openFailed = false;
    notifyListeners();
    bool opened;
    try {
      opened = await gateway!.signIn();
    } catch (_) {
      opened = false;
    }
    if (isDisposed) return;
    openFailed = !opened;
    notifyListeners();
  }

  Future<void> signOut() async => gateway?.signOut();

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
