import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../legal.dart';
import 'safe_notifier.dart';

/// idle: 로그인 전이라 아직 묻지 않음 / loading / needed: 동의 안 함 / agreed / error: 서버에서 못 읽음
enum ConsentStatus { idle, loading, needed, agreed, error }

/// 개인정보 동의 상태. (웹의 hooks/useConsent.ts)
/// 로그인한 사람이 지금 문서 버전에 동의했는지 묻고, 동의를 저장합니다. 어떤 화면을 보일지는 consent.dart 가 정합니다.
class ConsentController extends ChangeNotifier with SafeNotifier {
  ConsentController({required this.api});

  final ApiClient api;

  ConsentStatus status = ConsentStatus.idle;
  String error = '';
  bool saving = false;

  String _token = '';
  int _latest = 0; // 토큰이 바뀌거나 다시 시도하면 늦게 온 옛 응답은 버립니다.

  /// 로그인 토큰을 알려 줍니다. 없으면 처음 상태로 돌아가고(다음 사람에게 이전 동의가 남지 않게), 바뀌면 새로 묻습니다.
  Future<void> setToken(String? token) async {
    final next = token ?? '';
    if (next == _token) return;
    _token = next;
    if (next.isEmpty) {
      _latest++;
      status = ConsentStatus.idle;
      error = '';
      saving = false;
      notifyListeners();
      return;
    }
    await load();
  }

  Future<void> load() async {
    if (_token.isEmpty) return;
    final id = ++_latest;
    status = ConsentStatus.loading;
    error = '';
    notifyListeners();
    try {
      final consent = await api.getConsent(_token);
      if (isDisposed || id != _latest) return;
      status = consent.agreed ? ConsentStatus.agreed : ConsentStatus.needed;
    } on ApiException catch (e) {
      if (isDisposed || id != _latest) return;
      error = e.message;
      status = ConsentStatus.error;
    }
    notifyListeners();
  }

  /// 필수 동의에 체크한 뒤 저장합니다. [marketing]: 선택 동의
  Future<void> agree({required bool marketing}) async {
    if (_token.isEmpty || saving) return;
    final id = _latest;
    saving = true;
    error = '';
    notifyListeners();
    try {
      final consent = await api.putConsent(
        _token,
        legalVersion,
        marketing: marketing,
      );
      if (isDisposed || id != _latest) return;
      status = consent.agreed ? ConsentStatus.agreed : ConsentStatus.needed;
    } on ApiException catch (e) {
      if (isDisposed || id != _latest) return;
      error = e.message;
    }
    saving = false;
    notifyListeners();
  }

  Future<void> retry() => load();
}
