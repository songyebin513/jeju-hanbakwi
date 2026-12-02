import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/config.dart';

/// 서버 · 웹 주소 고르기 — 같은 env.json 으로 크롬과 에뮬레이터가 모두 연결되어야 합니다.
void main() {
  group('resolveApiUrl', () {
    test('비어 있으면 크롬은 localhost, 에뮬레이터는 10.0.2.2', () {
      expect(resolveApiUrl('', isWeb: true), 'http://localhost:8000');
      expect(resolveApiUrl('', isWeb: false), 'http://10.0.2.2:8000');
    });
    test('크롬인데 에뮬레이터 주소가 적혀 있으면 localhost 로 바꾼다', () {
      expect(resolveApiUrl('http://10.0.2.2:8000', isWeb: true), 'http://localhost:8000');
    });
    test('배포 주소는 그대로 쓰고 끝의 / 는 뗀다', () {
      const deployed = 'https://jeju-hanbakwi-api-eta.vercel.app';
      expect(resolveApiUrl('$deployed/', isWeb: false), deployed);
    });
  });

  test('resolveWebUrl: 비어 있으면 크롬은 localhost:3000, 에뮬레이터는 10.0.2.2:3000', () {
    expect(resolveWebUrl('', isWeb: true), 'http://localhost:3000');
    expect(resolveWebUrl('', isWeb: false), 'http://10.0.2.2:3000');
  });

  group('photoUrl (가게 사진은 웹이 내줍니다)', () {
    test('웹 public/ 경로면 웹 주소를 앞에 붙인다', () {
      expect(
        photoUrl('/place-photos/8229205.jpg', webUrl: 'http://localhost:3000'),
        'http://localhost:3000/place-photos/8229205.jpg',
      );
      expect(photoUrl('place-photos/8229205.jpg', webUrl: 'http://localhost:3000'), 'http://localhost:3000/place-photos/8229205.jpg');
    });
    test('이미 완성된 주소면 그대로 쓴다', () {
      expect(
        photoUrl('https://cdn.example.com/a.jpg', webUrl: 'http://localhost:3000'),
        'https://cdn.example.com/a.jpg',
      );
    });
  });
}
