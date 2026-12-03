// 챗봇의 본인 Gemini 키를 이 기기에만 두는 곳. (웹의 hooks/useOwnKey.ts)
// 서버에는 저장하지 않고, 물을 때마다 X-Gemini-Key 헤더로 보냅니다(서버도 저장하지 않음).
// shared_preferences 는 앱 전용 저장소라 다른 앱은 읽을 수 없지만 암호화하지는 않습니다.
// 그래서 화면에 "공용 기기에서는 다 쓴 뒤 지워 주세요"를 함께 적습니다.

import 'package:shared_preferences/shared_preferences.dart';

abstract class KeyStore {
  Future<String> read();

  /// 빈 글이면 지웁니다.
  Future<void> write(String key);
}

class PrefsKeyStore implements KeyStore {
  static const _name = 'gemini_key';

  @override
  Future<String> read() async {
    try {
      return (await SharedPreferences.getInstance()).getString(_name) ?? '';
    } catch (_) {
      return ''; // 저장소를 못 쓰면 키가 없는 것으로 봅니다(무료 횟수로 동작).
    }
  }

  @override
  Future<void> write(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      key.isEmpty ? await prefs.remove(_name) : await prefs.setString(_name, key);
    } catch (_) {
      // 저장하지 못해도 이번 실행 동안은 컨트롤러가 키를 들고 있어 쓸 수 있습니다.
    }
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
