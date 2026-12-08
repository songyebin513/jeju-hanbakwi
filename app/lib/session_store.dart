// 구글 로그인 세션(토큰)을 두는 곳. Supabase 가 로그인 상태를 기억하려고 씁니다.
// 왜 바꾸나: supabase_flutter 는 기본으로 shared_preferences(평문 파일)에 토큰을 둡니다.
// 루팅된 폰이나 백업 파일에서 그 토큰을 꺼내면 그 사람인 척 로그인할 수 있어,
// 본인 키(key_store.dart)처럼 암호화 저장소(안드로이드 Keystore · iOS Keychain)에 둡니다.

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase 가 기본으로 쓰는 이름과 같게 만듭니다("sb-<프로젝트>-auth-token"). 예전 평문 세션을 찾아 옮기려고 맞춥니다.
String sessionKeyFor(String supabaseUrl) => 'sb-${Uri.parse(supabaseUrl).host.split('.').first}-auth-token';

class SecureSessionStorage extends LocalStorage {
  SecureSessionStorage({required this.sessionKey, FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final String sessionKey;
  final FlutterSecureStorage _storage;

  @override
  Future<void> initialize() async {
    // 예전 버전이 평문으로 둔 세션을 옮기고 평문은 지웁니다. 옮기지 않으면 업데이트 뒤 한 번 로그아웃됩니다.
    try {
      final prefs = await SharedPreferences.getInstance();
      final old = prefs.getString(sessionKey);
      if (old == null) return;
      if (old.isNotEmpty && await _storage.read(key: sessionKey) == null) {
        await _storage.write(key: sessionKey, value: old);
      }
      await prefs.remove(sessionKey);
    } catch (_) {
      // 옮기지 못하면 다시 로그인하면 됩니다. 앱이 멈추지 않게 넘어갑니다.
    }
  }

  @override
  Future<bool> hasAccessToken() async => await accessToken() != null;

  @override
  Future<String?> accessToken() async {
    try {
      return await _storage.read(key: sessionKey);
    } catch (_) {
      return null; // 못 읽으면 로그인 안 된 것으로 봅니다.
    }
  }

  @override
  Future<void> removePersistedSession() async {
    try {
      await _storage.delete(key: sessionKey);
    } catch (_) {}
  }

  @override
  Future<void> persistSession(String persistSessionString) async {
    try {
      await _storage.write(key: sessionKey, value: persistSessionString);
    } catch (_) {
      // 저장하지 못해도 이번 실행 동안은 로그인 상태가 유지됩니다.
    }
  }
}
