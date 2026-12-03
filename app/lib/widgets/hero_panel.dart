import 'package:flutter/material.dart';

import '../theme.dart';

/// 맨 위 큰 판: 큰 제목 · 설명 · 검색창 · 오른쪽 아래 작은 출처 표시.
/// 웹의 첫 화면 머리 판처럼 빨간 판 위에 크림색 글자를 얹습니다(레트로 잡지 표지 느낌).
class HeroPanel extends StatefulWidget {
  const HeroPanel({
    super.key,
    required this.badge,
    required this.title,
    required this.description,
    required this.searchHint,
    required this.query,
    required this.onQuery,
  });

  final String badge; // 출처 표시 (오른쪽 아래 작은 흰 글씨)
  final String title;
  final String description;
  final String searchHint;
  final String query; // 컨트롤러가 가진 검색어 ("조건 모두 지우기" 로 비워지면 입력창도 비웁니다)
  final ValueChanged<String> onQuery;

  @override
  State<HeroPanel> createState() => _HeroPanelState();
}

class _HeroPanelState extends State<HeroPanel> {
  late final _text = TextEditingController(text: widget.query);

  @override
  void didUpdateWidget(HeroPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.query != _text.text) _text.text = widget.query;
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 768;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(wide ? 40 : 24),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppRadius.hero),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.title,
            style: TextStyle(
              fontSize: wide ? 64 : 36,
              height: 1.1,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: AppColors.sand,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            widget.description,
            style: TextStyle(
              fontSize: wide ? 17 : 15,
              height: 1.5,
              color: AppColors.sand.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 18),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ValueListenableBuilder(
              valueListenable: _text,
              builder: (context, value, _) => TextField(
                controller: _text,
                onChanged: widget.onQuery,
                maxLength: 50,
                textInputAction: TextInputAction.search,
                style: const TextStyle(color: AppColors.ink),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: widget.searchHint,
                  hintStyle: const TextStyle(color: AppColors.muted),
                  prefixIcon: const Icon(Icons.search, color: AppColors.muted),
                  suffixIcon: value.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: '검색어 지우기',
                          icon: const Icon(Icons.close, color: AppColors.muted),
                          onPressed: () {
                            _text.clear();
                            widget.onQuery('');
                          },
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              widget.badge,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.sand.withValues(alpha: 0.9),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 비스듬히 붙인 풀빛 이름표. [angle] 은 라디안(조금만: -0.05 ~ 0.05).
class Sticker extends StatelessWidget {
  const Sticker({
    super.key,
    required this.text,
    this.angle = 0,
    this.fontSize = 12,
  });
  final String text;
  final double angle;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.sticker,
          borderRadius: BorderRadius.circular(2),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            color: AppColors.stickerInk,
          ),
        ),
      ),
    );
  }
}
