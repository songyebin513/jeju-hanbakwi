import 'package:flutter/material.dart';

import '../theme.dart';

/// 구역 제목: 위에 짙은 가로줄 → 아주 큰 대문자 제목 → 한 줄 설명. (웹의 SectionLabel · headline)
/// [sup] 을 주면 제목 오른쪽 위에 기울인 파랑 작은 글씨(예: "549곳")를 붙입니다.
class SectionHeading extends StatelessWidget {
  const SectionHeading({super.key, required this.title, this.lead, this.sup});
  final String title;
  final String? lead;
  final String? sup;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 1, thickness: 1, color: AppColors.ink),
        const SizedBox(height: 20),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: title.toUpperCase()),
              if (sup != null)
                WidgetSpan(
                  alignment: PlaceholderAlignment.top,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: Text(sup!, style: serifKicker.copyWith(fontSize: 22, color: AppColors.primary)),
                  ),
                ),
            ],
          ),
          style: const TextStyle(
            fontSize: 44,
            height: 0.98,
            fontWeight: FontWeight.w500,
            letterSpacing: -1,
            color: AppColors.ink,
          ),
        ),
        if (lead != null) ...[
          const SizedBox(height: 10),
          Text(lead!, style: const TextStyle(fontSize: 14, color: AppColors.muted)),
        ],
      ],
    );
  }
}
