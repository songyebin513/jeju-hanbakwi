import 'package:flutter/material.dart';

import '../brand.dart';
import '../theme.dart';
import 'kind_style.dart';

/// EXPLORE JEJU: SHOP · SOUVENIR · STUDIO · EXHIBITION 네 판. 누르면 그 종류로 걸러 아래 가게 목록으로 내려갑니다. (웹의 ExploreJeju.tsx)
/// 가게 사진은 쓰지 않기로 해서(저작권) 종류별 색 판 + 아이콘 + 기울인 세리프 낱말로 그립니다.
/// 개수는 서버에서 받은 종류별 total (받기 전 · 실패 때는 숫자를 숨김).
/// 좁은 화면은 가로로 밀어 보고, 넓은 화면(768↑)은 네 칸을 계단처럼 내려 놓습니다.
class ExploreJeju extends StatelessWidget {
  const ExploreJeju({
    super.key,
    required this.counts,
    required this.onPick,
    required this.onAll,
  });
  final Map<String, int> counts;
  final ValueChanged<String> onPick;
  final VoidCallback onAll;

  static const _offsets = [0.0, 80.0, 32.0, 96.0]; // 넓은 화면에서 판마다 내려 놓는 높이

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 768;
    final words = HomeText.exploreTitle.split(' ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // 좁은 화면에서 제목이 넘치지 않게 줄어듭니다
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final word in words)
                        Text(
                          word,
                          style: const TextStyle(
                            fontSize: 48,
                            height: 0.9,
                            fontWeight: FontWeight.w500,
                            letterSpacing: -1.5,
                            color: AppColors.ink,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: onAll,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.ink,
                  padding: EdgeInsets.zero,
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      HomeText.exploreMore,
                      style: TextStyle(fontSize: 11, letterSpacing: 1.4),
                    ),
                    SizedBox(width: 8),
                    Icon(Icons.arrow_forward, size: 14),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Text(
            HomeText.exploreLead,
            style: TextStyle(fontSize: 14, color: AppColors.muted),
          ),
        ),
        if (wide)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < HomeText.explore.length; i++) ...[
                  if (i > 0) const SizedBox(width: 24),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(top: _offsets[i]),
                      child: _tile(HomeText.explore[i]),
                    ),
                  ),
                ],
              ],
            ),
          )
        else
          SizedBox(
            // 판(4:5) 높이 + 아래 글줄
            height: MediaQuery.sizeOf(context).width * 0.72 * 1.25 + 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                for (final item in HomeText.explore)
                  Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: SizedBox(
                      width: MediaQuery.sizeOf(context).width * 0.72,
                      child: _tile(item),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _tile(({String label, String category, String note}) item) {
    final style = placeKindStyle(item.category);
    final count = counts[item.category];
    return Semantics(
      button: true,
      label: HomeText.exploreGo(item.category),
      excludeSemantics: true,
      child: InkWell(
        onTap: () => onPick(item.category),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 4 / 5,
              child: Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(-0.4, -0.3),
                    radius: 1.2,
                    colors: [
                      style.panel,
                      Color.lerp(style.panel, AppColors.surface, 0.6)!,
                    ],
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      left: 20,
                      right: 20,
                      top: 20,
                      child: Text(
                        style.word,
                        style: serifKicker.copyWith(
                          fontSize: 30,
                          height: 1.1,
                          color: style.ink.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                    Center(
                      child: Icon(
                        categoryIcon(item.category),
                        size: 110,
                        color: style.ink.withValues(alpha: 0.7),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.sand.withValues(alpha: 0.7),
                          border: Border(
                            top: BorderSide(
                              color: AppColors.ink.withValues(alpha: 0.15),
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              item.label,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.8,
                                color: AppColors.ink,
                              ),
                            ),
                            const Icon(
                              Icons.arrow_outward,
                              size: 20,
                              color: AppColors.ink,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    '${item.category} · ${item.note}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.muted,
                    ),
                  ),
                ),
                if (count != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    HomeText.exploreCount(count),
                    style: const TextStyle(
                      fontSize: 11,
                      letterSpacing: 1.2,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
