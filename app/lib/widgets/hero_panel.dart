import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// 첫 화면 머리: 아주 큰 파랑 영문 제목(FIND YOUR / JEJU, / FIND YOUR / VIBE 네 줄)이 오른쪽 큰 오라 그림 위로 걸쳐 겹치는 배치.
/// 마지막 단어(VIBE)만 기울인 세리프. 그림 아래에 서브 카피 · 한국어 소개 · 짧은 세로줄 · 출처. (웹 HomeHero.tsx 와 같은 배치)
/// 화면 가장자리까지 닿는 그림이라 바깥 여백 없이 쓰고, 글자 쪽 여백(20)은 이 안에서 줍니다.
class HeroPanel extends StatelessWidget {
  const HeroPanel({
    super.key,
    required this.title,
    required this.script,
    required this.subtitle,
    required this.description,
    required this.badge,
  });

  final String title; // "FIND YOUR JEJU, FIND YOUR VIBE"
  final String script; // 그림 오른쪽 아래의 흰 기울인 글씨
  final String subtitle;
  final String description;
  final String badge; // 출처 표시

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final wide = w >= 768;
        final imgW = w * (wide ? 0.66 : 0.72);
        final imgH = wide
            ? math.min(w * 0.64, 900.0)
            : (w >= 640 ? imgW * 0.8 : imgW * 1.25);
        final titleSize = wide
            ? math.min(w * 0.10, 176.0)
            : (w >= 640 ? w * 0.11 : w * 0.15);
        // "FIND YOUR JEJU, FIND YOUR VIBE" → 쉼표에서 두 줄 → 각 줄의 마지막 단어는 다음 줄로 (항상 네 줄)
        final lines = title.split(RegExp(r'(?<=,)\s+'));
        final style = TextStyle(
          fontSize: titleSize,
          height: 0.88,
          fontWeight: FontWeight.w500,
          letterSpacing: titleSize * 0.02,
          color: AppColors.primary,
        );
        final rows = <Widget>[];
        for (var i = 0; i < lines.length; i++) {
          final words = lines[i].split(' ');
          final last = words.removeLast();
          final isLast = i == lines.length - 1;
          rows.add(
            Text(words.join(' ').toUpperCase(), style: style, softWrap: false),
          );
          rows.add(
            Text(
              isLast ? last : last.toUpperCase(),
              style: isLast
                  ? style
                        .merge(serifKicker)
                        .copyWith(fontWeight: FontWeight.w400, letterSpacing: 0)
                  : style,
              softWrap: false,
            ),
          );
        }
        final headline = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: rows,
        );
        final caption = _Caption(
          subtitle: subtitle,
          description: description,
          badge: badge,
          wide: wide,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: imgH,
              child: Stack(
                children: [
                  // 오른쪽 큰 오라 그림 (글자 없는 장식)
                  Positioned(
                    right: 0,
                    top: 0,
                    width: imgW,
                    height: imgH,
                    child: Stack(
                      children: [
                        const Positioned.fill(child: AuraArt()),
                        Positioned(
                          right: imgW * 0.06,
                          bottom: imgH * 0.05,
                          child: ExcludeSemantics(
                            child: Text(
                              script,
                              style: serifKicker.copyWith(
                                fontSize: wide ? 128 : 60,
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // 왼쪽: 그림 위로 걸치는 네 줄 제목 (넓은 화면은 아래에 서브 카피)
                  Positioned(
                    left: 20,
                    top: wide ? w * 0.08 : 48,
                    // 글꼴이 넓어 제목이 칸을 넘으면 줄어듭니다
                    child: Semantics(
                      header: true,
                      label: title,
                      excludeSemantics: true,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: w - 40),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.topLeft,
                          child: headline,
                        ),
                      ),
                    ),
                  ),
                  if (wide)
                    Positioned(
                      left: 20,
                      bottom: 8,
                      width: w * 0.3,
                      child: caption,
                    ),
                ],
              ),
            ),
            if (!wide)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 32, 20, 0),
                child: caption,
              ),
          ],
        );
      },
    );
  }
}

// 서브 카피(두 줄) → 한국어 소개 → 짧은 세로줄 → 출처
class _Caption extends StatelessWidget {
  const _Caption({
    required this.subtitle,
    required this.description,
    required this.badge,
    required this.wide,
  });
  final String subtitle;
  final String description;
  final String badge;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: wide ? 320 : 256),
          child: Text(
            subtitle,
            style: TextStyle(
              fontSize: wide ? 36 : 24,
              height: 1.15,
              color: AppColors.ink.withValues(alpha: 0.8),
            ),
          ),
        ),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Text(
            description,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: AppColors.muted,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Container(
          width: 1,
          height: 32,
          color: AppColors.ink.withValues(alpha: 0.5),
        ),
        const SizedBox(height: 20),
        Text(
          badge,
          style: const TextStyle(
            fontSize: 11,
            letterSpacing: 1.2,
            color: AppColors.muted,
          ),
        ),
      ],
    );
  }
}

/// 머리 그림: 주황 · 레몬 · 살구가 하늘 바탕 위로 번지는 "오라" (웹 .aura-hero 와 같은 색 · 자리). 글자 없는 장식.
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
          _blob(const Alignment(-0.4, 0.5), AppColors.moodCanola, 0.9),
          _blob(const Alignment(0.5, -0.4), AppColors.sticker, 0.9),
          _blob(const Alignment(0.0, 0.0), AppColors.moodForest, 0.8),
          _blob(const Alignment(-0.6, -0.5), AppColors.moodStone, 0.6),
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
