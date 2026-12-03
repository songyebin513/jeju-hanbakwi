// 구글 로그인의 문. Supabase 는 화면에서 **로그인에만** 씁니다(AGENTS.md).
// "누구인지"는 우리 서버(GET /me)가 토큰을 확인해 알려 주므로, 여기서는 토큰만 넘겨줍니다.
// 컨트롤러는 이 모양(AuthGateway)만 알아서, 테스트에서는 가짜 문을 꽂습니다.

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';

abstract class AuthGateway {
  /// 로그인 토큰이 바뀔 때마다 알려 줍니다. 로그아웃이면 null. 구독하자마자 지금 값을 한 번 줍니다.
  Stream<String?> get tokens;

  /// 로그인 화면(브라우저)을 열었으면 true. 열 수 없으면 false 또는 예외.
  Future<bool> signIn();
  Future<void> signOut();
}

class SupabaseAuthGateway implements AuthGateway {
  SupabaseAuthGateway(this.client);
  final SupabaseClient client;

  // supabase_flutter 는 구독하자마자 initialSession(저장해 둔 로그인)을 먼저 보냅니다.
  // 토큰이 갱신(tokenRefreshed)될 때도 새 토큰이 옵니다.
  @override
  Stream<String?> get tokens => client.auth.onAuthStateChange.map((state) => state.session?.accessToken);

  @override
  Future<bool> signIn() async {
    // 앱: 구글 로그인 뒤 jejuhanbakwi://login-callback 으로 앱에 돌아옵니다(AndroidManifest 의 intent-filter).
    // 웹 빌드: 지금 보던 주소로 돌아옵니다. 두 주소 모두 Supabase 의 Redirect URLs 에 있어야 합니다.
    if (kIsWeb) return _open(LaunchMode.platformDefault, Uri.base.origin);
    // 폰마다 "기본 브라우저"가 없거나 막혀 있으면 바깥 브라우저가 안 열립니다. 그때는 앱 안 탭으로 한 번 더 엽니다.
    try {
      if (await _open(LaunchMode.externalApplication, Config.authRedirect)) return true;
    } catch (_) {}
    return _open(LaunchMode.inAppBrowserView, Config.authRedirect);
  }

  Future<bool> _open(LaunchMode mode, String redirect) =>
      client.auth.signInWithOAuth(OAuthProvider.google, redirectTo: redirect, authScreenLaunchMode: mode);

  @override
  Future<void> signOut() => client.auth.signOut();
}
