import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../brand.dart';
import '../controllers/area_counts_controller.dart';
import '../controllers/explore_controller.dart';
import '../controllers/places_controller.dart';
import '../controllers/load_status.dart';
import '../places.dart';
import '../theme.dart';
import '../widgets/area_map.dart';
import '../widgets/choice_chips.dart';
import '../widgets/curated_picks.dart';
import '../widgets/explore_jeju.dart';
import '../widgets/hero_panel.dart';
import '../widgets/place_card.dart';
import '../widgets/place_sheet.dart';
import '../widgets/search_field.dart';
import '../widgets/section_heading.dart';
import '../widgets/state_views.dart';

/// 머리띠 메뉴가 목록 화면에 보내는 요청: 종류를 바꾸고 목록으로 내려가거나(category), 맨 위 검색으로 올라갑니다(top).
/// 같은 요청을 다시 보내도 알아채도록 매번 새 객체를 만듭니다.
class PlacesJump {
  PlacesJump({this.category, this.top = false, this.curated = false});
  final String? category;
  final bool top;
  final bool curated; // EDITORIAL: CURATED PICKS 구역으로
}

/// 실제 가게 목록 화면: [머리 판(제목 · 출처 · 검색)] → [종류 칩] [지역 칩] → [지역 지도] → [개수] → [가게 카드] → [더 보기]
/// 화면은 그리기만 하고, 상태·불러오기는 PlacesController, 서버 호출은 api_client, 계산은 places.dart 가 맡습니다.
/// 불러오는 중 · 오류(서버 꺼짐) · 결과 없음 · 더 불러오기 실패 상태를 모두 보여 줍니다.
class PlacesScreen extends StatefulWidget {
  const PlacesScreen({super.key, required this.api, this.searchDelay = const Duration(milliseconds: 300), this.jump});
  final ValueNotifier<PlacesJump?>? jump; // 머리띠 메뉴의 요청 (없으면 무시)
  final ApiClient api;
  final Duration searchDelay;

  @override
  State<PlacesScreen> createState() => _PlacesScreenState();
}

class _PlacesScreenState extends State<PlacesScreen> {
  late final PlacesController place = PlacesController(api: widget.api, searchDelay: widget.searchDelay)..reload();
  late final AreaCountsController areaCounts = AreaCountsController(api: widget.api);
  late final ExploreController explore = ExploreController(api: widget.api);

  final scroll = ScrollController();
  final listKey = GlobalKey(); // ALL PLACES 제목 자리 (메뉴에서 종류를 고르면 여기로 내려옴)

  final curatedKey = GlobalKey(); // CURATED PICKS 자리 (메뉴 EDITORIAL)
  final searchKey = GlobalKey(); // SEARCH & FILTER 자리 (머리띠 검색 아이콘이 여기로 올라옴)

  void _onJump() {
    final jump = widget.jump?.value;
    if (jump == null) return;
    if (jump.category != null) place.setCategory(jump.category!);
    _scrollTo(jump.curated ? curatedKey : (jump.top ? searchKey : listKey), wait: jump.category != null);
  }

  // EXPLORE 판 · VIEW ALL: 종류를 고르고(또는 모두 풀고) 가게 목록으로 내려갑니다
  void _goList(String? category) {
    if (category != null) {
      place.setCategory(category);
    } else {
      place.reset();
    }
    _scrollTo(listKey, wait: true);
  }

  // 지도에서 지역을 누르면 고르고 가게 목록으로 내려갑니다(고른 걸 다시 눌러 "전체 지역"으로 풀 때는 그 자리에 둠 — 웹 pickArea 와 같음)
  void _pickArea(String area) {
    place.setArea(area);
    if (area != '전체 지역') _scrollTo(listKey, wait: true);
  }

  void _scrollTo(GlobalKey key, {required bool wait}) {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!scroll.hasClients) return;
      // 목록이 새로 불러와져 제목이 그려질 때까지 잠깐 기다렸다가 내려갑니다
      if (wait) await Future<void>.delayed(const Duration(milliseconds: 400));
      final ctx = key.currentContext;
      if (ctx != null && ctx.mounted) {
        Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    widget.jump?.addListener(_onJump);
    // 목록의 종류 · 검색어가 바뀌면 지역 지도도 다시 셉니다 (같으면 다시 부르지 않음)
    _followPlace();
    place.addListener(_followPlace);
  }

  void _followPlace() => areaCounts.follow(category: place.category, q: place.searchQ);

  @override
  void dispose() {
    widget.jump?.removeListener(_onJump);
    scroll.dispose();
    place.removeListener(_followPlace);
    place.dispose();
    areaCounts.dispose();
    explore.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: place,
      builder: (context, _) {
        final ready = place.status == LoadStatus.ready && place.items.isNotEmpty;
        return CustomScrollView(
          controller: scroll,
          slivers: [
            // 머리(큰 제목 + 오라 그림) · EXPLORE JEJU: 화면 가장자리까지 닿는 칸
            SliverToBoxAdapter(
              child: CenteredBody(
                maxWidth: 1400,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    const HeroPanel(
                      title: PlaceText.title,
                      script: HomeText.heroScript,
                      subtitle: PlaceText.subtitle,
                      description: PlaceText.description,
                      badge: PlaceText.sourceBadge,
                    ),
                    const SizedBox(height: 80),
                    ListenableBuilder(
                      listenable: explore,
                      builder: (context, _) =>
                          ExploreJeju(counts: explore.counts, onPick: _goList, onAll: () => _goList(null)),
                    ),
                    const SizedBox(height: 72),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
              sliver: SliverToBoxAdapter(
                child: CenteredBody(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionHeading(key: searchKey, title: HomeText.searchTitle, lead: HomeText.searchLead),
                      const SizedBox(height: 20),
                      SearchField(hint: PlaceText.searchPlaceholder, query: place.q, onQuery: place.setQuery),
                      const SizedBox(height: 24),
                      ChoiceChipRow(
                        label: PlaceText.categoryLabel,
                        options: placeCategories,
                        value: place.category,
                        onChanged: place.setCategory,
                        icons: true,
                      ),
                      const SizedBox(height: 14),
                      ChoiceChipRow(
                        label: PlaceText.areaLabel,
                        options: placeAreas,
                        value: place.area,
                        onChanged: place.setArea,
                      ),
                      const SizedBox(height: 48),
                      const SectionHeading(title: HomeText.mapTitle, lead: HomeText.mapLead),
                      const SizedBox(height: 20),
                      // 지역 아래 지도(개략도): 지역마다 가게 수, 누르면 지역 칩과 같이 그 지역으로 거릅니다
                      AreaMap(counts: areaCounts, area: place.area, onSelect: _pickArea),
                      const SizedBox(height: 48),
                      // 지도 아래 추천 공간 (종류마다 분위기 요약이 있는 가게)
                      ListenableBuilder(
                        listenable: explore,
                        builder: (context, _) => CuratedPicks(
                          key: curatedKey,
                          status: explore.status,
                          picks: explore.picks,
                          onOpen: (picked) => showPlaceSheet(context, picked, widget.api),
                          onRetry: explore.load,
                        ),
                      ),
                      const SizedBox(height: 48),
                      if (place.status == LoadStatus.loading) const LoadingView(message: PlaceText.loading),
                      if (place.status == LoadStatus.error)
                        MessageBox(
                          error: true,
                          title: PlaceText.errorTitle,
                          message: place.error,
                          actionLabel: PlaceText.retry,
                          onAction: place.reload,
                        ),
                      if (place.status == LoadStatus.ready && place.items.isEmpty)
                        MessageBox(
                          title: PlaceText.emptyTitle,
                          message: PlaceText.emptyHint,
                          actionLabel: PlaceText.reset,
                          onAction: place.reset,
                        ),
                      if (ready) ...[
                        SectionHeading(key: listKey, title: HomeText.listTitle, sup: PlaceText.count(place.total)),
                        const SizedBox(height: 8),
                        Text(
                          PlaceText.shown(place.items.length, place.total),
                          style: const TextStyle(fontSize: 13, color: AppColors.muted),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (ready)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: CardGrid(
                  count: place.items.length,
                  itemBuilder: (context, i) => PlaceCard(place: place.items[i], api: widget.api),
                ),
              ),
            if (ready && place.hasMore) SliverToBoxAdapter(child: _MoreButton(place: place)),
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(16, 24, 16, 32),
              sliver: SliverToBoxAdapter(
                child: CenteredBody(
                  child: Text(
                    PlaceText.sourceNote,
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

/// "더 보기" 버튼. 실패하면 목록은 그대로 두고 위에 오류 문구, 버튼은 "다시 시도" 가 됩니다.
class _MoreButton extends StatelessWidget {
  const _MoreButton({required this.place});
  final PlacesController place;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        children: [
          if (place.moreError.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '${PlaceText.moreError} — ${place.moreError}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppColors.primary),
              ),
            ),
          place.loadingMore
              ? const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2.5))
              : FilledButton(
                  onPressed: place.loadMore,
                  child: Text(place.moreError.isNotEmpty ? PlaceText.retry : PlaceText.more),
                ),
        ],
      ),
    );
  }
}
