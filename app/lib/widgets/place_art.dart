import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme.dart';

/// 가게 시트 머리에 넣는 "투명한 젤리" 종류별 그림. 웹의 components/place/PlaceArt.tsx 와 같은 모양 · 색입니다.
/// 실제 물건 대신 어울리는 추상 형태로: 소품샵 = 방울 송이, 기념품샵 = 무지갯빛 캡슐, 공방 = 말랑한 가지, 전시 = 엉킨 리본.
/// 젤리처럼 보이게: 가운데는 옅고 투명하게 · 가장자리는 진하게 · 위쪽 흰 반사 · 아래쪽 빛 고임.
/// 그림 파일 · 패키지 없이 CustomPainter 로 그리고, 색은 AppColors 만 섞어 씁니다.
/// 장식이라 화면 읽기 프로그램은 건너뜁니다(종류 이름은 옆 글자로 읽힘).
class PlaceArt extends StatelessWidget {
  const PlaceArt({super.key, required this.category, this.size = 150});
  final String category;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: PlaceArtPainter(category)),
      ),
    );
  }
}

/// 웹의 color-mix(in srgb, a p%, b) 와 같은 섞기: [b] 에서 [a] 쪽으로 p 만큼.
Color _mix(Color a, Color b, double aPart) => Color.lerp(b, a, aPart)!;
Color _a(Color color, double opacity) => color.withValues(alpha: opacity);

class PlaceArtPainter extends CustomPainter {
  PlaceArtPainter(this.category);
  final String category;

  @override
  void paint(Canvas canvas, Size size) {
    // 모든 좌표는 웹 SVG 와 같은 160 × 160 판 기준
    canvas.scale(size.width / 160, size.height / 160);
    _shadow(canvas);
    switch (category) {
      case '기념품샵':
        _capsule(canvas);
      case '공방':
        _branch(canvas);
      case '전시':
        _tangle(canvas);
      default: // 소품샵 · 모르는 종류
        _bubbles(canvas);
    }
  }

  @override
  bool shouldRepaint(PlaceArtPainter oldDelegate) =>
      oldDelegate.category != category;

  static final _soft = MaskFilter.blur(BlurStyle.normal, 2);
  static final _glow = MaskFilter.blur(BlurStyle.normal, 5);

  void _shadow(Canvas canvas) {
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(80, 150), width: 88, height: 10),
      Paint()
        ..color = _a(AppColors.ink, 0.14)
        ..maskFilter = _soft,
    );
  }

  /// 젤리 공 하나: 몸통(가운데 투명 → 가장자리 진하게) · 가장자리 빛 · 아래 빛 고임 · 위 반사
  void _ball(Canvas canvas, double x, double y, double r, Color base) {
    final rect = Rect.fromCircle(center: Offset(x, y), radius: r);
    canvas.drawCircle(
      Offset(x, y),
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.1, -0.16),
          focal: const Alignment(-0.24, -0.36),
          radius: 0.6,
          colors: [
            _a(AppColors.surface, 0.5),
            _a(base, 0.5),
            _a(_mix(AppColors.primary, base, 0.25), 0.85),
            _mix(AppColors.primaryDark, base, 0.55),
          ],
          stops: const [0, 0.5, 0.82, 1],
        ).createShader(rect),
    );
    canvas.drawCircle(
      Offset(x, y),
      r - 0.8,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = _a(AppColors.surface, 0.5),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(x + r * 0.25, y + r * 0.45),
        width: r * 0.8,
        height: r * 0.4,
      ),
      Paint()
        ..color = _a(AppColors.surface, 0.45)
        ..maskFilter = _soft,
    );
    _rotatedOval(
      canvas,
      Offset(x - r * 0.35, y - r * 0.45),
      r * 0.6,
      r * 0.26,
      -30,
      _a(AppColors.surface, 0.9),
    );
    canvas.drawCircle(
      Offset(x + r * 0.05, y - r * 0.6),
      r * 0.06,
      Paint()..color = _a(AppColors.surface, 0.9),
    );
  }

  void _rotatedOval(
    Canvas canvas,
    Offset center,
    double width,
    double height,
    double degrees,
    Color color,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(degrees * math.pi / 180);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: width, height: height),
      Paint()..color = color,
    );
    canvas.restore();
  }

  /// 굵은 선을 젤리 관처럼: 진한 테두리 → 투명한 몸 → 흐린 흰 속빛 → 위쪽 흰 반사선, 네 겹
  void _tube(Canvas canvas, Path path, Color base, double width) {
    Paint stroke(Color color, double w) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = w
      ..color = color;
    canvas.drawPath(
      path,
      stroke(_a(_mix(AppColors.primaryDark, base, 0.55), 0.75), width + 4),
    );
    canvas.drawPath(
      path,
      stroke(_a(_mix(AppColors.primary, base, 0.2), 0.7), width),
    );
    canvas.drawPath(
      path,
      stroke(_a(AppColors.surface, 0.3), width * 0.4)..maskFilter = _soft,
    );
    canvas.drawPath(
      path.shift(const Offset(-2, -2.5)),
      stroke(_a(AppColors.surface, 0.8), math.max(1.5, width * 0.12)),
    );
  }

  // 소품샵: 크고 작은 젤리 방울이 모인 송이
  void _bubbles(Canvas canvas) {
    const pink = AppColors.moodTangerine;
    _ball(canvas, 92, 42, 18, pink);
    _ball(canvas, 60, 66, 30, pink);
    _ball(canvas, 104, 74, 26, pink);
    _ball(canvas, 112, 112, 18, AppColors.sticker);
    _ball(canvas, 52, 110, 20, pink);
    _ball(canvas, 82, 104, 30, pink);
    _ball(canvas, 78, 78, 11, AppColors.primary);
  }

  // 기념품샵: 비스듬히 누운 무지갯빛 젤리 캡슐
  void _capsule(Canvas canvas) {
    canvas.save();
    canvas.translate(80, 80);
    canvas.rotate(-28 * math.pi / 180);
    canvas.translate(-80, -80);
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(50, 18, 60, 124),
      const Radius.circular(30),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _a(AppColors.sticker, 0.85),
            _a(AppColors.moodTangerine, 0.7),
            _a(AppColors.moodSea, 0.75),
            _a(_mix(AppColors.primary, AppColors.sticker, 0.4), 0.9),
          ],
          stops: const [0, 0.35, 0.65, 1],
        ).createShader(body.outerRect),
    );
    // 가장자리를 진하게: 안쪽으로 흐린 테두리 (캡슐 밖으로 번지지 않게 잘라 냄)
    canvas.save();
    canvas.clipRRect(body);
    canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..color = _a(AppColors.primaryDark, 0.4)
        ..maskFilter = _glow,
    );
    canvas.restore();
    canvas.drawRRect(
      body.deflate(1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = _a(AppColors.surface, 0.55),
    );
    // 안쪽으로 비치는 빛 고임 · 왼쪽 긴 반사 · 작은 점
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(88, 112), width: 24, height: 44),
      Paint()
        ..color = _a(AppColors.surface, 0.6)
        ..maskFilter = _glow,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(60, 34, 8, 70),
        const Radius.circular(4),
      ),
      Paint()
        ..color = _a(AppColors.surface, 0.85)
        ..maskFilter = _soft,
    );
    canvas.drawCircle(
      const Offset(66, 116),
      2.5,
      Paint()..color = _a(AppColors.surface, 0.9),
    );
    canvas.restore();
  }

  // 공방: 손으로 빚은 듯 말랑한 가지 (끝마다 작은 방울)
  void _branch(Canvas canvas) {
    final path = Path()
      ..moveTo(80, 140)
      ..cubicTo(80, 118, 78, 100, 80, 82)
      ..cubicTo(80, 66, 78, 54, 80, 38)
      ..moveTo(80, 104)
      ..cubicTo(70, 92, 58, 88, 50, 72)
      ..cubicTo(46, 62, 48, 52, 44, 42)
      ..moveTo(50, 72)
      ..cubicTo(58, 64, 60, 54, 64, 46)
      ..moveTo(80, 84)
      ..cubicTo(84, 68, 92, 58, 104, 52)
      ..cubicTo(108, 42, 106, 34, 110, 26)
      ..moveTo(104, 52)
      ..cubicTo(116, 52, 120, 46, 126, 40)
      ..moveTo(80, 118)
      ..cubicTo(92, 112, 100, 112, 112, 104);
    _tube(canvas, path, AppColors.moodForest, 12);
    _ball(canvas, 80, 36, 7, AppColors.sticker);
    _ball(canvas, 44, 40, 6, AppColors.sticker);
    _ball(canvas, 110, 24, 6, AppColors.sticker);
    _ball(canvas, 127, 39, 5, AppColors.sticker);
  }

  // 전시: 투명한 리본이 엉킨 덩어리
  void _tangle(Canvas canvas) {
    Path loop(double cx, double cy, double rx, double ry, double degrees) {
      final oval = Path()
        ..addOval(
          Rect.fromCenter(
            center: Offset(cx, cy),
            width: rx * 2,
            height: ry * 2,
          ),
        );
      // (cx, cy) 를 축으로 돌리는 행렬 (열 우선 4 × 4)
      final t = degrees * math.pi / 180;
      final cos = math.cos(t), sin = math.sin(t);
      final matrix = Float64List.fromList([
        cos, sin, 0, 0, //
        -sin, cos, 0, 0, //
        0, 0, 1, 0, //
        cx - cos * cx + sin * cy, cy - sin * cx - cos * cy, 0, 1,
      ]);
      return oval.transform(matrix);
    }

    final path = Path()
      ..addPath(loop(80, 80, 46, 22, 28), Offset.zero)
      ..addPath(loop(78, 82, 42, 20, -38), Offset.zero)
      ..addPath(loop(82, 78, 38, 17, 92), Offset.zero)
      ..moveTo(40, 104)
      ..cubicTo(58, 86, 70, 120, 88, 100)
      ..cubicTo(104, 82, 114, 112, 128, 94);
    _tube(canvas, path, AppColors.moodSea, 11);
    _ball(canvas, 116, 40, 8, AppColors.sticker);
  }
}
