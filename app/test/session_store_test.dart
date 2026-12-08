import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/session_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const key = 'sb-abc-auth-token';

  test('세션 이름은 Supabase 기본 이름과 같다', () {
    expect(sessionKeyFor('https://abc.supabase.co'), key);
  });

  test('세션을 암호화 저장소에 저장 · 읽기 · 지우기', () async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final store = SecureSessionStorage(sessionKey: key);
    await store.initialize();

    expect(await store.hasAccessToken(), isFalse);
    await store.persistSession('{"access_token":"t"}');
    expect(await store.hasAccessToken(), isTrue);
    expect(await store.accessToken(), '{"access_token":"t"}');
    await store.removePersistedSession();
    expect(await store.hasAccessToken(), isFalse);
  });

  test('예전 평문 세션은 암호화 저장소로 옮기고 평문은 지운다 (업데이트해도 로그아웃 안 됨)', () async {
    SharedPreferences.setMockInitialValues({key: '{"old":1}'});
    FlutterSecureStorage.setMockInitialValues({});
    final store = SecureSessionStorage(sessionKey: key);
    await store.initialize();

    expect(await store.accessToken(), '{"old":1}');
    expect((await SharedPreferences.getInstance()).getString(key), isNull);
  });

  test('암호화 저장소에 이미 세션이 있으면 예전 평문으로 덮지 않는다', () async {
    SharedPreferences.setMockInitialValues({key: '{"old":1}'});
    FlutterSecureStorage.setMockInitialValues({key: '{"new":2}'});
    final store = SecureSessionStorage(sessionKey: key);
    await store.initialize();

    expect(await store.accessToken(), '{"new":2}');
    expect((await SharedPreferences.getInstance()).getString(key), isNull);
  });
}
