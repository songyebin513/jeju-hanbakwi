import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/key_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('저장한 키를 암호화 저장소에서 읽고, 빈 글이면 지운다', () async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final keys = SecureKeyStore();

    expect(await keys.read(), '');
    await keys.write('AIzaSyTESTKEY1234');
    expect(await keys.read(), 'AIzaSyTESTKEY1234');
    await keys.write('');
    expect(await keys.read(), '');
  });

  test('예전 평문 키는 암호화 저장소로 옮기고 평문은 지운다', () async {
    SharedPreferences.setMockInitialValues({'gemini_key': 'AIzaOLDKEY0000'});
    FlutterSecureStorage.setMockInitialValues({});
    final keys = SecureKeyStore();

    expect(await keys.read(), 'AIzaOLDKEY0000');
    expect((await SharedPreferences.getInstance()).getString('gemini_key'), isNull);
    expect(await const FlutterSecureStorage().read(key: 'gemini_key'), 'AIzaOLDKEY0000');
  });

  test('암호화 저장소에 이미 키가 있으면 예전 평문 키로 덮지 않고 평문만 지운다', () async {
    SharedPreferences.setMockInitialValues({'gemini_key': 'AIzaOLDKEY0000'});
    FlutterSecureStorage.setMockInitialValues({'gemini_key': 'AIzaNEWKEY9999'});

    expect(await SecureKeyStore().read(), 'AIzaNEWKEY9999');
    expect((await SharedPreferences.getInstance()).getString('gemini_key'), isNull);
  });
}
