import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../brand.dart';
import '../controllers/shop_browse_controller.dart';
import '../shops.dart';
import '../theme.dart';
import '../widgets/choice_chips.dart';
import '../widgets/hero_panel.dart';
import '../widgets/shop_card.dart';
import '../widgets/shop_sheet.dart';
import '../widgets/state_views.dart';

/// 첫 화면 = 소품샵 미리 보기: [머리 판(제목 · 검색)] → [종류 칩] [지역 칩] → [분위기 칩] → [가게 카드] → (누르면) 시트
/// 화면은 그리기만 하고, 상태·불러오기는 ShopBrowseController, 서버 호출은 api_client, 거르기는 shops.dart 가 맡습니다.
/// 불러오는 중 · 오류(서버 꺼짐) · 결과 없음 상태를 모두 보여 줍니다.
class ShopsScreen extends StatefulWidget {
  const ShopsScreen({super.key, required this.api});
  final ApiClient api;

  @override
  State<ShopsScreen> createState() => _ShopsScreenState();
}

class _ShopsScreenState extends State<ShopsScreen> {
  late final ShopBrowseController shop = ShopBrowseController(api: widget.api)..load();

  @override
  void dispose() {
    shop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: shop,
      builder: (context, _) {
        final items = shop.items;
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              sliver: SliverToBoxAdapter(
                child: CenteredBody(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      HeroPanel(
                        badge: ShopText.sampleBadge,
                        kicker: ShopText.kicker,
                        title: ShopText.title,
                        description: ShopText.description,
                        searchHint: ShopText.searchPlaceholder,
                        query: shop.q,
                        onQuery: shop.setQuery,
                      ),
                      const SizedBox(height: 20),
                      ChoiceChipRow(
                        label: ShopText.categoryLabel,
                        options: shopCategories,
                        value: shop.category,
                        onChanged: shop.setCategory,
                        counts: shop.status == LoadStatus.ready ? shop.counts : null,
                        icons: true,
                      ),
                      const SizedBox(height: 14),
                      ChoiceChipRow(
                        label: ShopText.areaLabel,
                        options: shopAreas,
                        value: shop.area,
                        onChanged: shop.setArea,
                      ),
                      const SizedBox(height: 24),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Expanded(
                            child: Text(
                              ShopText.moodTitle,
                              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                            ),
                          ),
                          if (shop.status == LoadStatus.ready)
                            Text(ShopText.count(items.length), style: const TextStyle(color: AppColors.muted)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      MoodChips(selected: shop.moods, onToggle: shop.toggleMood),
                      const SizedBox(height: 24),
                      if (shop.status == LoadStatus.loading) const LoadingView(message: ShopText.loading),
                      if (shop.status == LoadStatus.error)
                        MessageBox(
                          error: true,
                          title: ShopText.errorTitle,
                          message: shop.error,
                          actionLabel: ShopText.retry,
                          onAction: shop.load,
                        ),
                      if (shop.status == LoadStatus.ready && items.isEmpty)
                        MessageBox(
                          title: ShopText.emptyTitle,
                          message: ShopText.emptyHint,
                          actionLabel: ShopText.reset,
                          onAction: shop.reset,
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (shop.status == LoadStatus.ready)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: CardGrid(
                  count: items.length,
                  itemBuilder: (context, i) => ShopCard(shop: items[i], onOpen: () => showShopSheet(context, items[i])),
                ),
              ),
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(16, 24, 16, 32),
              sliver: SliverToBoxAdapter(
                child: CenteredBody(
                  child: Text(
                    ShopText.sampleNote,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
