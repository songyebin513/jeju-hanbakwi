import 'package:flutter/material.dart';

import '../brand.dart';
import '../consent.dart';
import '../legal.dart';
import '../screens/legal_screen.dart';
import '../theme.dart';

/// 로그인 직후 동의 안 한 사람에게 보여 주는 동의 체크 화면. (웹의 components/chat/ConsentPanel.tsx)
/// 필수는 모두 체크해야 "동의하고 시작하기"가 켜집니다. 저장은 [onAgree](선택 동의 여부)가 합니다.
/// 동의하지 않으면 챗봇만 막히고 가게 둘러보기는 그대로입니다.
class ConsentPanel extends StatefulWidget {
  const ConsentPanel({
    super.key,
    required this.saving,
    required this.error,
    required this.onAgree,
  });
  final bool saving;
  final String error;
  final ValueChanged<bool> onAgree;

  @override
  State<ConsentPanel> createState() => _ConsentPanelState();
}

class _ConsentPanelState extends State<ConsentPanel> {
  final checked = <String, bool>{};
  bool declined = false;

  void _open(LegalDoc doc) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => LegalScreen(doc: doc)));

  @override
  Widget build(BuildContext context) {
    final allowed = canAgree(consentItems, checked);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            legalNotice,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            ConsentText.title,
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            ConsentText.body,
            style: TextStyle(fontSize: 13, color: AppColors.muted, height: 1.5),
          ),
          const SizedBox(height: 12),
          for (final item in consentItems) _itemTile(item),
          Wrap(
            children: [
              TextButton(
                onPressed: () => _open(privacyPolicy),
                child: const Text(
                  '${ConsentText.policyLink} ${ConsentText.readMore}',
                ),
              ),
              TextButton(
                onPressed: () => _open(consentDoc),
                child: const Text(
                  '${ConsentText.consentLink} ${ConsentText.readMore}',
                ),
              ),
            ],
          ),
          if (widget.error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${ConsentText.saveFailed} — ${widget.error}',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          if (declined)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                ConsentText.declined,
                style: TextStyle(fontSize: 13, height: 1.5),
              ),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton(
                onPressed: allowed && !widget.saving
                    ? () => widget.onAgree(checked['marketing'] == true)
                    : null,
                child: Text(
                  widget.saving ? ConsentText.agreeing : ConsentText.agree,
                ),
              ),
              // 동의하지 않음: 저장하지 않고 챗봇만 막힌 채로 둡니다. 가게 둘러보기로 가는 길을 함께 보여 줍니다.
              OutlinedButton(
                onPressed: widget.saving
                    ? null
                    : () => setState(() => declined = true),
                child: const Text(ConsentText.decline),
              ),
              if (declined)
                TextButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  child: const Text(ConsentText.backHome),
                ),
            ],
          ),
          if (!allowed)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                ConsentText.needRequired,
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ),
        ],
      ),
    );
  }

  Widget _itemTile(ConsentItem item) {
    final on = checked[item.id] == true;
    // ListTile 의 눌림 효과가 보이도록 배경색 상자 대신 Material 에 색과 테두리를 줍니다.
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.sand,
        shape: Border.all(color: AppColors.line),
        child: CheckboxListTile(
        value: on,
        onChanged: widget.saving
            ? null
            : (value) => setState(() => checked[item.id] = value ?? false),
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
        title: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text:
                    '${item.required ? ConsentText.requiredTag : ConsentText.optionalTag}  ',
                style: TextStyle(
                  color: item.required ? AppColors.primary : AppColors.muted,
                  fontWeight: FontWeight.w800,
                ),
              ),
              TextSpan(text: item.title),
            ],
          ),
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            item.summary.join('\n'),
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.muted,
              height: 1.5,
            ),
          ),
        ),
        ),
      ),
    );
  }
}
