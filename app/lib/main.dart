import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'api/api_client.dart';
import 'app.dart';
import 'auth_gateway.dart';
import 'config.dart';
import 'controllers/auth_controller.dart';
import 'key_store.dart';
import 'location.dart';
import 'session_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 한글 글꼴을 먼저 다 불러온 뒤 화면을 그립니다.
  // 글꼴이 늦게 오면 첫 화면의 칩·버튼 너비가 잘못 계산되어 글자가 잘립니다(웹 실행에서 발생).
  await _loadFonts();

  // 서버 주소는 env.json 의 API_URL (config.dart)
  // 챗봇 "내 위치 쓰기"는 실제 위치 묻기(location.dart)를 씁니다.
  final api = ApiClient();

  // 구글 로그인(챗봇용): env.json 에 SUPABASE_URL · SUPABASE_ANON_KEY 가 있을 때만 켭니다.
  // 로그인 설정이 없어도 앱은 뜨고, 챗봇 화면만 "로그인 설정이 없어요"를 보여 줍니다.
  AuthGateway? gateway;
  if (Config.loginConfigured) {
    try {
      await Supabase.initialize(
        url: Config.supabaseUrl,
        anonKey: Config.supabaseAnonKey,
        // 로그인 토큰을 평문 대신 암호화 저장소에 둡니다 (session_store.dart)
        authOptions: FlutterAuthClientOptions(
          localStorage: SecureSessionStorage(sessionKey: sessionKeyFor(Config.supabaseUrl)),
        ),
      );
      gateway = SupabaseAuthGateway(Supabase.instance.client);
    } catch (_) {
      gateway = null;
    }
  }
  final auth = AuthController(api: api, gateway: gateway)..start();

  runApp(JejuApp(api: api, locate: locateOnce, auth: auth, keys: SecureKeyStore()));
}

Future<void> _loadFonts() async {
  final loader = FontLoader('Pretendard')
    ..addFont(rootBundle.load('assets/fonts/Pretendard-Regular.otf'))
    ..addFont(rootBundle.load('assets/fonts/Pretendard-Bold.otf'));
  await loader.load();
}
