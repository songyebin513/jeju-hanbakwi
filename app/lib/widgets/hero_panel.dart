import 'package:flutter/material.dart';

import '../theme.dart';

/// 첫 화면 머리: 큰 오라 그림 → 작은 출처 → 아주 큰 코랄 대문자 제목(마지막 단어만 기울인 세리프) → 설명 → 밑줄 검색 → 얇은 줄.
/// 웹 첫 화면(app/page.tsx)과 같은 배치입니다.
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
    // 제목의 마지막 단어만 기울인 세리프로 (웹과 같이 "FIND JEJU, FIND YOUR" + "VIBE")
    final words = widget.title.split(' ');
    final head = words.length > 1
        ? '${words.sublist(0, words.length - 1).join(' ')} '
        : '';
    final last = words.last;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: wide ? 416 : 256,
          width: double.infinity,
          child: const AuraArt(),
        ),
        const SizedBox(height: 12),
        Text(
          widget.badge,
          style: const TextStyle(fontSize: 13, color: AppColors.ink),
        ),
        const SizedBox(height: 4),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: head.toUpperCase()),
              TextSpan(text: last, style: serifKicker),
            ],
          ),
          style: TextStyle(
            fontSize: wide ? 96 : 46,
            height: 0.98,
            fontWeight: FontWeight.w500,
            letterSpacing: wide ? -2 : -1,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          widget.description,
          style: const TextStyle(
            fontSize: 14,
            height: 1.5,
            color: AppColors.muted,
          ),
        ),
        const SizedBox(height: 8),
        // 알약 대신 밑줄만 있는 검색창 (웹과 같이)
        ValueListenableBuilder(
          valueListenable: _text,
          builder: (context, value, _) => TextField(
            controller: _text,
            onChanged: widget.onQuery,
            maxLength: 50,
            textInputAction: TextInputAction.search,
            style: const TextStyle(color: AppColors.ink),
            decoration: InputDecoration(
              counterText: '',
              filled: false,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: const UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.ink),
              ),
              enabledBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.ink),
              ),
              focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.primary, width: 2),
              ),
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
        const SizedBox(height: 16),
        const Divider(height: 1, color: AppColors.line),
      ],
    );
  }
}

/// 머리 그림: 노랑 · 옅은 코랄 · 살구 · 분홍이 하늘 바탕 위로 번지는 "오라" (웹 .aura-hero 와 같은 색 · 자리). 글자 없는 장식.
class AuraArt extends StatelessWidget {
  const AuraArt({super.key});

  static Widget _blob(Alignment center, Color color, double radius) =>
      Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: center,
              radius: radius,
              colors: [color, color.withValues(alpha: 0)],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Stack(
        children: [
          const Positioned.fill(child: ColoredBox(color: AppColors.moodSea)),
          _blob(const Alignment(-0.4, -0.2), AppColors.moodCanola, 0.9),
          _blob(const Alignment(0.1, 0.2), AppColors.moodForest, 0.9),
          _blob(const Alignment(0.5, -0.3), AppColors.moodStone, 0.8),
          _blob(const Alignment(0.2, 0.6), AppColors.moodTangerine, 0.8),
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
    this.color = AppColors.sticker,
  });
  final String text;
  final double angle;
  final double fontSize;
  final Color color; // 바탕이 노란 판이면 같은 색에 묻히므로 다른 색을 넘깁니다

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: color,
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
