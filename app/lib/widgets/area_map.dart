import 'package:flutter/material.dart';

import '../area_map.dart';
import '../brand.dart';
import '../controllers/area_counts_controller.dart';
import '../controllers/load_status.dart';
import '../theme.dart';

/// 지역 칩 아래 "제주 지역 지도"(개략도): 섬 그림 위 13개 지역 자리에 가게 수 동그라미 + 이름표. (웹의 PlaceAreaMap)
/// 지역을 누르면 지역 칩과 같이 그 지역으로 거르고, 고른 지역을 다시 누르면 "전체 지역"으로 돌아갑니다.
/// 지도 패키지 · 키 없이 CustomPaint 하나로 그립니다.
class AreaMap extends StatelessWidget {
  const AreaMap({
    super.key,
    required this.counts,
    required this.area,
    required this.onSelect,
  });
  final AreaCountsController counts;
  final String area; // 지금 고른 지역 ("전체 지역" 이면 아무것도 안 고름)
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: counts,
      builder: (context, _) {
        final ready = counts.status == LoadStatus.ready;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              PlaceText.areaMapTitle,
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            const SizedBox(height: 8),
            // 넓은 화면에서 지도가 너무 커지지 않게 폭을 760 까지만 씁니다
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: AspectRatio(
                aspectRatio: mapWidth / mapHeight,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.hero),
                  child: LayoutBuilder(
                    builder: (context, box) {
                      // 좁은 화면에서는 동그라미 · 이름표를 조금 작게 (웹과 같이 0.8배)
                      final scale = box.maxWidth < 600 ? 0.8 : 1.0;
                      return Stack(
                        children: [
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                // 바다: 섬 주변은 하늘색, 가장자리는 크림빛으로 번지는 그라데이션 (웹의 .map-sea)
                                gradient: RadialGradient(
                                  center: const Alignment(-0.1, 0),
                                  radius: 0.95,
                                  colors: [
                                    Color.lerp(
                                      AppColors.surface,
                                      AppColors.moodSea,
                                      0.85,
                                    )!,
                                    Color.lerp(
                                      AppColors.surface,
                                      AppColors.moodSea,
                                      0.55,
                                    )!,
                                  ],
                                ),
                                border: Border.all(color: AppColors.line),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.hero,
                                ),
                              ),
                              child: const ExcludeSemantics(
                                child: CustomPaint(painter: _IslandPainter()),
                              ),
                            ),
                          ),
                          for (final spot in areaSpots)
                            _spotButton(spot, box.biggest, scale, ready),
                          if (counts.status == LoadStatus.error)
                            Positioned(
                              left: 12,
                              right: 12,
                              bottom: 12,
                              child: _errorBar(),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              PlaceText.areaMapNote,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.muted,
                height: 1.5,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _spotButton(
    ({String area, String short, double lat, double lng}) spot,
    Size size,
    double scale,
    bool ready,
  ) {
    final count = counts.countOf(spot.area);
    final active = area == spot.area;
    final at = spotFraction(spot.lat, spot.lng);
    final diameter = (ready ? bubbleSize(count, counts.maxCount) : 14) * scale;
    // 동그라미 가운데가 지역 자리에 오도록, 버튼의 왼쪽 위를 계산합니다 (이름표는 그 아래)
    final width = 80.0 * scale;
    final left = at.left * size.width - width / 2;
    final top = at.top * size.height - diameter / 2;
    // 웹처럼 고른 지역은 파랑, 가게가 있는 지역은 진한 주황(귤), 가게 없는 지역은 흐린 흰색
    final bubbleColor = active
        ? AppColors.primary
        : (count > 0
              ? AppColors.citrus
              : AppColors.surface.withValues(alpha: 0.8));
    final bubbleInk = active || count > 0 ? AppColors.sand : AppColors.muted;
    final bubbleEdge = active ? AppColors.surface : AppColors.citrusDark;
    // 귤 모양: 위가 조금 넓고 아래가 살짝 눌린 타원 (웹 PlaceAreaMap 과 같은 비율)
    final tangerine = BorderRadius.vertical(
      top: Radius.elliptical(diameter * 0.5, diameter * 0.54),
      bottom: Radius.elliptical(diameter * 0.46, diameter * 0.46),
    );

    return Positioned(
      left: left,
      top: top,
      width: width,
      child: Semantics(
        button: true,
        selected: active,
        label: PlaceText.areaMapLabel(spot.short, count, active),
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: ready ? () => onSelect(active ? '전체 지역' : spot.area) : null,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              // 우도 섬: 동그라미만 감싸게 작게 깔고 이름표는 아래에 둡니다 (웹과 같은 크기)
              if (spot.area == udoArea)
                Positioned(
                  left: (width - (diameter + 14 * scale)) / 2,
                  top: -7 * scale,
                  width: diameter + 14 * scale,
                  height: diameter + 14 * scale,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.moodForest.withValues(alpha: 0.8),
                      shape: BoxShape.rectangle,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppColors.moodForestInk.withValues(alpha: 0.4),
                        width: 1,
                      ),
                    ),
                  ),
                ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: diameter,
                        height: diameter,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: bubbleColor,
                          borderRadius: tangerine,
                          border: Border.all(color: bubbleEdge, width: 2),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x33000000),
                              blurRadius: 3,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                        child: ready && count > 0
                            ? FittedBox(
                                child: Padding(
                                  padding: const EdgeInsets.all(3),
                                  child: Text(
                                    '$count',
                                    style: TextStyle(
                                      fontSize: 11 * scale + 1,
                                      fontWeight: FontWeight.w700,
                                      color: bubbleInk,
                                    ),
                                  ),
                                ),
                              )
                            : null,
                      ),
                      // 꼭지와 잎 (가게가 있는 지역만)
                      if (ready && count > 0 && !active) ...[
                        Positioned(
                          top: -4,
                          child: Container(
                            width: 3,
                            height: 6,
                            decoration: BoxDecoration(
                              color: AppColors.leaf,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        Positioned(
                          top: -5,
                          left: diameter / 2 + 1,
                          child: Container(
                            width: 8,
                            height: 5,
                            decoration: const BoxDecoration(
                              color: AppColors.leaf,
                              borderRadius: BorderRadius.only(
                                topLeft: Radius.circular(8),
                                bottomRight: Radius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  // 이름표는 글자 폭만큼만 (alignment 를 주면 버튼 폭 전체로 늘어나 옆 지역을 가립니다)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 1 * scale,
                    ),
                    decoration: BoxDecoration(
                      color: active
                          ? AppColors.sticker
                          : AppColors.surface.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Text(
                      spot.short,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 11 * scale,
                        fontWeight: FontWeight.w700,
                        color: active ? AppColors.stickerInk : AppColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _errorBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, size: 14, color: AppColors.primary),
          const SizedBox(width: 6),
          const Expanded(
            child: Text(PlaceText.areaMapError, style: TextStyle(fontSize: 12)),
          ),
          TextButton(
            onPressed: counts.reload,
            child: const Text(PlaceText.retry),
          ),
        ],
      ),
    );
  }
}

/// 섬(해안선) · 우도 · 한라산 표시를 그리는 붓. 지도 그림 크기(880×520)를 화면 크기에 맞춰 늘립니다.
class _IslandPainter extends CustomPainter {
  const _IslandPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / mapWidth;
    final sy = size.height / mapHeight;
    Offset at(double lat, double lng) {
      final p = toMap(lat, lng);
      return Offset(p.x * sx, p.y * sy);
    }

    final line = Paint()
      ..color = AppColors.moodForestInk.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeJoin = StrokeJoin.round;

    final island = Path()
      ..addPolygon([for (final (lat, lng) in coast) at(lat, lng)], true);
    // 번진 코랄 빛 → 가운데는 코랄, 가장자리는 살구로 옅어지는 섬 (웹과 같게)
    canvas.drawPath(
      island,
      Paint()
        ..color = AppColors.moodForest.withValues(alpha: 0.55)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 16 * sx),
    );
    canvas.drawPath(
      island,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, 0.04),
          radius: 0.62,
          colors: [AppColors.moodForest, AppColors.moodStone],
        ).createShader(island.getBounds()),
    );
    canvas.drawPath(island, line);

    final top = at(hallasan.lat, hallasan.lng);
    final mountain = Path()
      ..moveTo(top.dx - 22 * sx, top.dy + 12 * sy)
      ..lineTo(top.dx, top.dy - 14 * sy)
      ..lineTo(top.dx + 22 * sx, top.dy + 12 * sy)
      ..close();
    canvas.drawPath(
      mountain,
      Paint()..color = AppColors.moodForestInk.withValues(alpha: 0.25),
    );
  }

  @override
  bool shouldRepaint(covariant _IslandPainter oldDelegate) => false;
}
