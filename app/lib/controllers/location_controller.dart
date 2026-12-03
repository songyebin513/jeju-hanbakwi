import 'package:flutter/foundation.dart';

import '../brand.dart';
import '../models/chat.dart';
import 'safe_notifier.dart';

/// 위치를 못 얻었을 때의 까닭. 화면에 보여 줄 문구를 고르는 데 씁니다.
enum LocationProblem { denied, unsupported, failed }

class LocationException implements Exception {
  final LocationProblem problem;
  const LocationException(this.problem);
}

/// 지금 위치를 한 번 묻는 함수. 실제 앱은 location.dart, 테스트는 가짜를 넣습니다.
typedef Locate = Future<ChatLocation> Function();

enum LocationStatus { off, asking, on, error }

/// 챗봇의 "내 위치 쓰기" (웹의 hooks/useMyLocation.ts). 방문객이 버튼을 눌렀을 때만 위치를 묻습니다.
/// 위치는 이 컨트롤러의 메모리에만 두고 저장하지 않습니다. 끄거나 화면을 닫으면 사라집니다.
class LocationController extends ChangeNotifier with SafeNotifier {
  LocationController({required this.locate});

  final Locate locate;

  ChatLocation? location;
  LocationStatus status = LocationStatus.off;
  String error = '';

  Future<void> turnOn() async {
    status = LocationStatus.asking;
    notifyListeners();
    try {
      final found = await locate();
      if (isDisposed) return;
      location = found;
      status = LocationStatus.on;
      error = '';
    } on LocationException catch (e) {
      if (isDisposed) return;
      error = switch (e.problem) {
        LocationProblem.denied => ChatText.locationDenied,
        LocationProblem.unsupported => ChatText.locationUnsupported,
        LocationProblem.failed => ChatText.locationFailed,
      };
      status = LocationStatus.error;
    } catch (_) {
      if (isDisposed) return;
      error = ChatText.locationFailed;
      status = LocationStatus.error;
    }
    notifyListeners();
  }

  void turnOff() {
    location = null;
    status = LocationStatus.off;
    error = '';
    notifyListeners();
  }
}
