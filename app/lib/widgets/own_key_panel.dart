import 'package:flutter/material.dart';

import '../brand.dart';
import '../chat.dart';
import '../open_link.dart';
import '../theme.dart';

/// 챗봇의 "내 Gemini API 키" 칸. (웹의 components/chat/OwnKeyPanel.tsx)
/// 무료 3번을 다 쓰면 열리고, "내 API 키" 버튼으로도 엽니다. 키를 두는 곳은 ChatController(→ KeyStore)입니다.
class OwnKeyPanel extends StatefulWidget {
  const OwnKeyPanel({super.key, required this.savedKey, required this.onSave});
  final String savedKey;
  final ValueChanged<String> onSave; // "" 이면 지우기

  @override
  State<OwnKeyPanel> createState() => _OwnKeyPanelState();
}

class _OwnKeyPanelState extends State<OwnKeyPanel> {
  final input = TextEditingController();
  bool invalid = false;

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void _save() {
    final key = cleanKey(input.text);
    setState(() => invalid = key.isEmpty);
    if (key.isEmpty) return;
    widget.onSave(key);
    input.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.key, size: 18, color: AppColors.primary),
              SizedBox(width: 8),
              Text(ChatText.keyTitle, style: TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 8),
          const Text(ChatText.keyBody, style: TextStyle(fontSize: 13, height: 1.5, color: AppColors.muted)),
          TextButton.icon(
            onPressed: () => openLink(context, ChatText.keyGetUrl),
            icon: const Icon(Icons.open_in_new, size: 14),
            label: const Text(ChatText.keyGetLink),
          ),
          if (widget.savedKey.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('${ChatText.keySaved}: ${maskKey(widget.savedKey)}', style: const TextStyle(fontSize: 13)),
                OutlinedButton(onPressed: () => widget.onSave(''), child: const Text(ChatText.keyRemove)),
                const Text(ChatText.keyShared, style: TextStyle(fontSize: 11, color: AppColors.muted)),
              ],
            )
          else
            ListenableBuilder(
              listenable: input,
              builder: (context, _) => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    // 가린 칸: 옆 사람이 화면으로 키를 읽지 못하게
                    child: TextField(
                      controller: input,
                      obscureText: true,
                      autocorrect: false,
                      enableSuggestions: false,
                      maxLength: ownKeyMax + 20,
                      onSubmitted: (_) => _save(),
                      decoration: InputDecoration(
                        hintText: ChatText.keyPlaceholder,
                        labelText: ChatText.keyTitle,
                        floatingLabelBehavior: FloatingLabelBehavior.never,
                        counterText: '',
                        isDense: true,
                        errorText: invalid ? ChatText.keyInvalid : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: input.text.trim().isEmpty ? null : _save,
                    child: const Text(ChatText.keySave),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
