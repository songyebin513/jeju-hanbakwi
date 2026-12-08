// 챗봇의 본인 Gemini 키를 이 기기에만 두는 곳. (웹의 hooks/useOwnKey.ts)
// 서버에는 저장하지 않고, 물을 때마다 X-Gemini-Key 헤더로 보냅니다(서버도 저장하지 않음).
// 왜 암호화 저장소인가: shared_preferences 는 평문 파일이라 루팅된 폰이나 백업 파일에서 키를 그대로 읽을 수 있습니다.
// flutter_secure_storage 는 안드로이드 Keystore · iOS Keychain 으로 암호화해 둡니다.

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class KeyStore {
  Future<String> read();

  /// 빈 글이면 지웁니다.
  Future<void> write(String key);
}

class SecureKeyStore implements KeyStore {
  SecureKeyStore([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  static const _name = 'gemini_key';
  final FlutterSecureStorage _storage;

  @override
  Future<String> read() async {
    try {
      await _moveOldPlainKey();
      return await _storage.read(key: _name) ?? '';
    } catch (_) {
      return ''; // 저장소를 못 쓰면 키가 없는 것으로 봅니다(무료 횟수로 동작).
    }
  }

  @override
  Future<void> write(String key) async {
    try {
      key.isEmpty ? await _storage.delete(key: _name) : await _storage.write(key: _name, value: key);
    } catch (_) {
      // 저장하지 못해도 이번 실행 동안은 컨트롤러가 키를 들고 있어 쓸 수 있습니다.
    }
  }

  /// 예전 버전이 shared_preferences 에 평문으로 둔 키를 암호화 저장소로 옮기고, 평문은 지웁니다.
  Future<void> _moveOldPlainKey() async {
    final prefs = await SharedPreferences.getInstance();
    final old = prefs.getString(_name);
    if (old == null) return;
    if (old.isNotEmpty && await _storage.read(key: _name) == null) {
      await _storage.write(key: _name, value: old);
    }
    await prefs.remove(_name);
  }
}

/// 메모리에만 두는 저장소. 테스트와, 저장소를 넣지 않은 화면에서 씁니다.
class MemoryKeyStore implements KeyStore {
  MemoryKeyStore([this.value = '']);
  String value;

  @override
  Future<String> read() async => value;

  @override
  Future<void> write(String key) async => value = key;
}
