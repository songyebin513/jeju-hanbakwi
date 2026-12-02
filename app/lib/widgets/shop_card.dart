import 'package:flutter/material.dart';

import '../models/shop.dart';
import '../theme.dart';
import 'kind_style.dart';
import 'photo_view.dart';

/// 가게 카드: 위쪽은 분위기 사진(없으면 분위기 색 판) 위에 "진열대"처럼 파는 물건 이름표를 쌓아 두고,
/// 아래쪽은 종류 · 지역 · 이름 · 한 줄 소개 · 분위기 낱말. (웹의 ShopCard)
class ShopCard extends StatelessWidget {
  const ShopCard({super.key, required this.shop, required this.onOpen});
  final Shop shop;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = moodColors(shop.mood);
    final icon = categoryIcon(shop.category);
    final panel = Container(color: colors.panel);

    return Card(
      child: InkWell(
        onTap: onOpen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 176,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (shop.photo != null) ...[
                    NetworkPhoto(photo: shop.photo!, fallback: panel),
                    // 사진 위 이름표가 잘 읽히도록 아래쪽을 살짝 어둡게
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.center,
                          colors: [AppColors.ink.withValues(alpha: 0.5), Colors.transparent],
                        ),
                      ),
                    ),
                    Positioned(
                      right: 12,
                      top: 12,
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.surface.withValues(alpha: 0.85),
                        child: Icon(icon, size: 18, color: colors.ink),
                      ),
                    ),
                  ] else ...[
                    panel,
                    Positioned(
                      right: -16,
                      top: -16,
                      child: CircleAvatar(
                        radius: 56,
                        backgroundColor: AppColors.surface.withValues(alpha: 0.5),
                        child: Icon(icon, size: 40, color: colors.ink),
                      ),
                    ),
                  ],
                  // 파는 물건 이름표 세 장을 조금씩 비스듬히 (진열대에 꽂힌 느낌)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < shop.items.length && i < 3; i++)
                          Padding(
                            padding: EdgeInsets.only(top: i == 0 ? 0 : 6, left: i == 1 ? 12 : (i == 2 ? 4 : 0)),
                            child: _ItemTag(text: shop.items[i].name, angle: i == 1 ? -0.02 : (i == 2 ? 0.02 : 0)),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${shop.category} · ${shop.area}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.muted),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    shop.name,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -0.3),
                  ),
                  const SizedBox(height: 6),
                  Text(shop.oneLiner, style: const TextStyle(fontSize: 14, color: AppColors.muted, height: 1.4)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final word in shop.keywords)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: AppColors.sand, borderRadius: BorderRadius.circular(8)),
                          child: Text('#$word', style: const TextStyle(fontSize: 12)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ItemTag extends StatelessWidget {
  const _ItemTag({required this.text, required this.angle});
  final String text;
  final double angle;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.sticker,
          borderRadius: BorderRadius.circular(2),
          boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 2, offset: Offset(0, 1))],
        ),
        child: Text(
          text,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.stickerInk),
        ),
      ),
    );
  }
}
