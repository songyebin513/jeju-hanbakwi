import 'package:flutter/material.dart';

import '../brand.dart';
import '../models/shop.dart';
import '../shops.dart';
import '../theme.dart';
import 'kind_style.dart';
import 'photo_view.dart';

/// 가게를 누르면 아래에서 올라오는 시트. (웹의 ShopSheet: 넓은 화면은 오른쪽 옆 시트)
/// 분위기 · 파는 것과 가격대 · 머무는 시간 · 팁을 보여 주고, 학습용 예시라는 안내를 항상 붙입니다.
Future<void> showShopSheet(BuildContext context, Shop shop) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    constraints: const BoxConstraints(maxWidth: 560),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.hero))),
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.9,
      minChildSize: 0.4,
      maxChildSize: 1,
      builder: (context, scroll) => ShopSheetBody(shop: shop, scroll: scroll),
    ),
  );
}

class ShopSheetBody extends StatelessWidget {
  const ShopSheetBody({super.key, required this.shop, this.scroll});
  final Shop shop;
  final ScrollController? scroll;

  @override
  Widget build(BuildContext context) {
    final colors = moodColors(shop.mood);
    return ListView(
      controller: scroll,
      padding: EdgeInsets.zero,
      children: [
        // 머리: 분위기 색 판 위에 아이콘 · 종류와 분위기 · 이름 · 지역
        Container(
          color: colors.panel,
          padding: const EdgeInsets.fromLTRB(24, 20, 12, 24),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppColors.surface.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(categoryIcon(shop.category), size: 28, color: colors.ink),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${shop.category} · ${moodLabel(shop.mood)}',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: colors.ink),
                    ),
                    Text(shop.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.place_outlined, size: 14, color: AppColors.ink.withValues(alpha: 0.7)),
                        const SizedBox(width: 4),
                        Text(shop.area, style: TextStyle(fontSize: 14, color: AppColors.ink.withValues(alpha: 0.7))),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: ShopText.close,
                style: IconButton.styleFrom(backgroundColor: AppColors.surface.withValues(alpha: 0.7)),
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.close, color: AppColors.ink),
              ),
            ],
          ),
        ),

        if (shop.photo != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: AspectRatio(
                    aspectRatio: 4 / 3,
                    child: NetworkPhoto(
                      photo: shop.photo!,
                      fallback: Container(color: AppColors.tile),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                // 무료 사진이라도 누가 찍었는지와 원본을 밝혀 둡니다
                PhotoCredit(
                  photo: shop.photo!,
                  label: ShopText.photoCredit,
                  sourceLabel: ShopText.photoSource,
                  fontSize: 12,
                ),
              ],
            ),
          ),

        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SectionTitle(ShopText.atmosphere),
              Text(shop.atmosphere, style: const TextStyle(height: 1.75)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final word in shop.keywords)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: colors.panel, borderRadius: BorderRadius.circular(8)),
                      child: Text(
                        '#$word',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: colors.ink),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              const _SectionTitle(ShopText.items),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.line),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < shop.items.length; i++) ...[
                      if (i > 0) const Divider(height: 1, color: AppColors.line),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(shop.items[i].name, style: const TextStyle(fontWeight: FontWeight.w700)),
                            ),
                            const SizedBox(width: 12),
                            Text(shop.items[i].price, style: const TextStyle(color: AppColors.muted)),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _InfoBox(icon: Icons.schedule, title: ShopText.stay, body: shop.stay, bold: true),
              const SizedBox(height: 12),
              _InfoBox(icon: Icons.lightbulb_outline, title: ShopText.tip, body: shop.tip),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: AppColors.moodCanola, borderRadius: BorderRadius.circular(16)),
                child: const Text(
                  ShopText.sampleNote,
                  style: TextStyle(fontSize: 12, height: 1.6, color: AppColors.moodCanolaInk),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.muted),
    ),
  );
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({required this.icon, required this.title, required this.body, this.bold = false});
  final IconData icon;
  final String title;
  final String body;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.sand, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: AppColors.muted),
              const SizedBox(width: 6),
              Text(
                title,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: TextStyle(fontSize: bold ? 15 : 14, fontWeight: bold ? FontWeight.w700 : FontWeight.w400),
          ),
        ],
      ),
    );
  }
}
