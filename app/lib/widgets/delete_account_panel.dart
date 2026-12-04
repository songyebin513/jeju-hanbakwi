import 'package:flutter/material.dart';

import '../brand.dart';
import '../controllers/delete_account_controller.dart';
import '../theme.dart';

/// 로그인한 사람이 "계정 삭제"를 누르면 한 번 더 묻고 지웁니다. (웹의 components/chat/DeleteAccountPanel.tsx, 스토어 필수 조건)
/// 챗봇 화면 맨 아래에 두어, 동의 전에도 · 동의를 거절한 뒤에도 로그인했다면 항상 보입니다.
class DeleteAccountPanel extends StatelessWidget {
  const DeleteAccountPanel({super.key, required this.controller, required this.token, required this.onDeleted});
  final DeleteAccountController controller;
  final String token;
  final Future<void> Function() onDeleted;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (controller.step == DeleteStep.idle) {
          return Center(
            child: TextButton(
              onPressed: controller.ask,
              child: const Text(DeleteText.button, style: TextStyle(fontSize: 12, color: AppColors.muted)),
            ),
          );
        }
        final deleting = controller.step == DeleteStep.deleting;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.primary),
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(DeleteText.title, style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              const Text(DeleteText.body, style: TextStyle(fontSize: 13, height: 1.5)),
              if (controller.step == DeleteStep.error) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.error_outline, size: 18, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text('${DeleteText.failed} — ${controller.error}', style: const TextStyle(fontSize: 13)),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  FilledButton(
                    onPressed: deleting ? null : () => controller.confirm(token, onDeleted),
                    child: Text(deleting ? DeleteText.deleting : DeleteText.confirm),
                  ),
                  OutlinedButton(onPressed: deleting ? null : controller.cancel, child: const Text(DeleteText.cancel)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
