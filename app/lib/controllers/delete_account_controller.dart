import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import 'safe_notifier.dart';

/// idle: 평소 / confirm: "정말 지울까요?" / deleting / error
enum DeleteStep { idle, confirm, deleting, error }

/// 계정 삭제 흐름: 누르기 → 확인 → 지우는 중 → (성공이면 onDeleted) / 오류. (웹의 hooks/useDeleteAccount.ts)
/// 지운 뒤 로그아웃 · 기기에 둔 키 정리는 화면이 넘겨 준 [onDeleted] 가 합니다.
class DeleteAccountController extends ChangeNotifier with SafeNotifier {
  DeleteAccountController({required this.api});

  final ApiClient api;

  DeleteStep step = DeleteStep.idle;
  String error = '';

  void ask() {
    step = DeleteStep.confirm;
    notifyListeners();
  }

  void cancel() {
    step = DeleteStep.idle;
    error = '';
    notifyListeners();
  }

  Future<void> confirm(String token, Future<void> Function() onDeleted) async {
    if (token.isEmpty || step == DeleteStep.deleting) return;
    step = DeleteStep.deleting;
    error = '';
    notifyListeners();
    try {
      await api.deleteMe(token);
      await onDeleted();
      if (isDisposed) return;
      step = DeleteStep.idle;
    } on ApiException catch (e) {
      if (isDisposed) return;
      error = e.message;
      step = DeleteStep.error;
    }
    notifyListeners();
  }
}
