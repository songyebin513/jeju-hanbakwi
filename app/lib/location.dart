// 챗봇 "내 위치 쓰기"의 실제 위치 묻기. geolocator 패키지를 쓰는 곳은 이 파일 하나뿐입니다.
// 화면 · 컨트롤러는 Locate 함수 모양으로만 받으므로 테스트는 가짜 함수를 넣습니다(controllers/location_controller.dart).
import 'package:geolocator/geolocator.dart';

import 'controllers/location_controller.dart';
import 'models/chat.dart';

/// 지금 위치를 한 번 묻습니다. 허용을 묻는 창은 방문객이 버튼을 눌렀을 때만 뜹니다.
/// 근처 가게 거리만 재면 되므로 대략 위치(low)로 충분합니다. 위치는 저장하지 않습니다.
Future<ChatLocation> locateOnce() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    // 폰의 위치(GPS) 기능 자체가 꺼져 있음
    throw const LocationException(LocationProblem.failed);
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
    throw const LocationException(LocationProblem.denied);
  }
  if (permission == LocationPermission.unableToDetermine) {
    throw const LocationException(LocationProblem.unsupported);
  }
  final position = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 15)),
  );
  return ChatLocation(lat: position.latitude, lng: position.longitude);
}
